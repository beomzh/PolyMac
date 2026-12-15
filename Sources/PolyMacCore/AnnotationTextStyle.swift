import AppKit
import PolyMacL10n

/// 글자 전체의 글꼴·크기와, 지금 켜진 볼드·취소선 (도구 막대가 보여 주는 값)
public struct AnnotationTextStyle: Equatable {
    /// 글꼴 모음 이름. nil이면 시스템 글꼴
    public var family: String?
    public var size: CGFloat = AnnotationRenderer.fontSize
    public var bold = false
    public var strikethrough = false

    public init() {}

    /// 도구 막대에서 고를 수 있는 크기. 모서리를 끌거나 ⌘+ ⌘−로는 그 사이 크기도 된다.
    static let sizes: [CGFloat] = [12, 14, 16, 18, 20, 24, 28, 32, 40, 48, 64, 80, 96]

    static func clamped(_ size: CGFloat) -> CGFloat {
        min(max(size, Annotation.textSizes.lowerBound), Annotation.textSizes.upperBound)
    }

    private enum Key {
        static let family = "capture.textFont", size = "capture.textSize"
    }

    /// 마지막에 고른 글꼴·크기 (볼드·취소선은 기억하지 않는다). 지워진 글꼴이면 시스템 글꼴.
    static func load(from defaults: UserDefaults) -> AnnotationTextStyle {
        var style = AnnotationTextStyle()
        if let family = defaults.string(forKey: Key.family), NSFontManager.shared.availableMembers(ofFontFamily: family) != nil {
            style.family = family
        }
        if defaults.object(forKey: Key.size) != nil { style.size = clamped(defaults.double(forKey: Key.size)) }
        return style
    }

    func save(to defaults: UserDefaults) {
        defaults.set(family, forKey: Key.family)
        defaults.set(Double(size), forKey: Key.size)
    }
}

/// 꾸밈을 적용한 곳: 없음(다음에 쓸 글자), 고른 일부, 글자 전체
public enum AnnotationTextTarget {
    case none, part, whole
}

public enum AnnotationTextChange: Equatable {
    case bold, strikethrough
    case size(CGFloat)
    case family(String?)
}

/// 글자 일부의 꾸밈. color·size·family가 nil이면 글자 전체의 값(Annotation)을 따른다.
public struct AnnotationTextSpan: Equatable {
    public var range: NSRange
    public var bold = false
    public var strikethrough = false
    public var color: NSColor?
    public var size: CGFloat?
    /// 빈 문자열이면 시스템 글꼴
    public var family: String?

    public init(range: NSRange, bold: Bool = false, strikethrough: Bool = false, color: NSColor? = nil, size: CGFloat? = nil, family: String? = nil) {
        self.range = range
        self.bold = bold
        self.strikethrough = strikethrough
        self.color = color
        self.size = size
        self.family = family
    }

    var isPlain: Bool { !bold && !strikethrough && color == nil && size == nil && family == nil }

    func sameLook(as other: AnnotationTextSpan) -> Bool {
        bold == other.bold && strikethrough == other.strikethrough && color == other.color
            && size == other.size && family == other.family
    }
}

extension Annotation {
    private var textLength: Int { ((text ?? "") as NSString).length }

    /// 글자 전체를 빈틈없이 덮는 구간들 (꾸밈이 없는 곳도 포함)
    var textRuns: [AnnotationTextSpan] {
        get {
            var runs: [AnnotationTextSpan] = [], next = 0
            let length = textLength
            for span in spans.sorted(by: { $0.range.location < $1.range.location }) {
                let start = max(span.range.location, next), end = min(NSMaxRange(span.range), length)
                guard end > start else { continue }
                if start > next { runs.append(AnnotationTextSpan(range: NSRange(location: next, length: start - next))) }
                var run = span
                run.range = NSRange(location: start, length: end - start)
                runs.append(run)
                next = end
            }
            if next < length { runs.append(AnnotationTextSpan(range: NSRange(location: next, length: length - next))) }
            return runs
        }
        set {
            spans = newValue.reduce(into: []) { result, run in
                guard !run.isPlain, run.range.length > 0 else { return }
                if let last = result.last, last.sameLook(as: run), NSMaxRange(last.range) == run.range.location {
                    result[result.count - 1].range.length += run.range.length
                } else {
                    result.append(run)
                }
            }
        }
    }

    /// range 안의 글자만 바꾼다 (경계에서 구간을 나눈다)
    mutating func updateRuns(in range: NSRange, _ change: (inout AnnotationTextSpan) -> Void) {
        textRuns = textRuns.flatMap { run -> [AnnotationTextSpan] in
            let inside = NSIntersectionRange(run.range, range)
            guard inside.length > 0 else { return [run] }
            var before = run, middle = run, after = run
            before.range.length = inside.location - run.range.location
            middle.range = inside
            after.range = NSRange(location: NSMaxRange(inside), length: NSMaxRange(run.range) - NSMaxRange(inside))
            change(&middle)
            return [before, middle, after].filter { $0.range.length > 0 }
        }
    }

    /// 글자 전체의 색을 바꾼다. 따로 색을 준 글자는 그대로 두되, 남은 글자가 없으면 모두 바꾼다.
    mutating func recolor(_ new: NSColor) {
        color = new
        guard tool == .text, textRuns.allSatisfy({ $0.color != nil }) else { return }
        updateRuns(in: NSRange(location: 0, length: textLength)) { $0.color = nil }
    }

    var textStyle: AnnotationTextStyle {
        var style = AnnotationTextStyle()
        style.family = fontFamily
        style.size = fontSize
        let runs = textRuns
        style.bold = !runs.isEmpty && runs.allSatisfy(\.bold)
        style.strikethrough = !runs.isEmpty && runs.allSatisfy(\.strikethrough)
        return style
    }

    /// 글자 전체에 적용한다
    mutating func apply(_ change: AnnotationTextChange) {
        let all = NSRange(location: 0, length: textLength), now = textStyle
        switch change {
        case .bold: updateRuns(in: all) { $0.bold = !now.bold }
        case .strikethrough: updateRuns(in: all) { $0.strikethrough = !now.strikethrough }
        case .size(let new):
            // 크기를 따로 준 글자도 같은 비율로
            let size = AnnotationTextStyle.clamped(new), ratio = size / fontSize
            fontSize = size
            updateRuns(in: all) { run in
                guard let old = run.size else { return }
                let scaled = AnnotationTextStyle.clamped((old * ratio).rounded())
                run.size = scaled == size ? nil : scaled
            }
        case .family(let family):
            fontFamily = family
            updateRuns(in: all) { $0.family = nil }
        }
    }

    func sameText(as other: Annotation) -> Bool {
        text == other.text && color == other.color && fontSize == other.fontSize && fontFamily == other.fontFamily && spans == other.spans
    }
}

/// 글꼴 메뉴에 넣을 글꼴 — 화면 언어의 글자가 들어 있는 글꼴을 앞에 둔다
@MainActor
enum AnnotationFonts {
    private static var cache: (language: AppLanguage, main: [String], others: [String])?

    static func families() -> (main: [String], others: [String]) {
        let language = L10n.resolved
        if let cache, cache.language == language { return (cache.main, cache.others) }
        let all = NSFontManager.shared.availableFontFamilies.filter { !$0.hasPrefix(".") }
        let main: [String]
        if let sample = sample(language) {
            main = all.filter { covers(sample, family: $0) }
        } else {
            let common: Set = ["Arial", "Avenir Next", "Courier New", "Georgia", "Helvetica Neue", "Marker Felt", "Menlo", "Noteworthy", "Times New Roman", "Verdana"]
            main = all.filter(common.contains)
        }
        let others = all.filter { !main.contains($0) }
        cache = (language, main, others)
        return (main, others)
    }

    private static func sample(_ language: AppLanguage) -> String? {
        switch language {
        case .ko: return "가힣"
        case .ja: return "あ漢"
        case .zhHans: return "汉这"
        case .zhHant: return "漢這"
        default: return nil
        }
    }

    static func covers(_ sample: String, family: String) -> Bool {
        guard let font = NSFontManager.shared.font(withFamily: family, traits: [], weight: 5, size: 12) else { return false }
        return covers(sample, font: font)
    }

    private static func covers(_ sample: String, font: NSFont) -> Bool {
        let characters = Array(sample.utf16)
        var glyphs = [CGGlyph](repeating: 0, count: characters.count)
        return CTFontGetGlyphsForCharacters(font, characters, &glyphs, characters.count)
    }

    static func title(_ family: String?) -> String {
        guard let family else { return L("시스템 글꼴", "System Font") }
        return NSFontManager.shared.localizedName(forFamily: family, face: nil)
    }
}

/// 도구 막대의 글자 줄: 글꼴, 크기, 볼드, 취소선
@MainActor
final class AnnotationTextBar: NSStackView, NSMenuDelegate {
    var onChange: ((AnnotationTextChange) -> Void)?
    private(set) var style = AnnotationTextStyle()

    private let fontButton = FirstClickPopUpButton(frame: .zero, pullsDown: false)
    private let sizeButton = FirstClickPopUpButton(frame: .zero, pullsDown: false)
    private let boldButton: NSButton
    private let strikeButton: NSButton

    init(button: (String, String, Selector) -> NSButton) {
        boldButton = button("bold", L("볼드 (⌘B)", "Bold (⌘B)"), #selector(boldTapped))
        strikeButton = button("strikethrough", L("취소선 (⌘⇧X)", "Strikethrough (⌘⇧X)"), #selector(strikeTapped))
        super.init(frame: .zero)
        orientation = .horizontal
        spacing = 4
        for b in [boldButton, strikeButton] {
            b.setButtonType(.pushOnPushOff)
            b.target = self
            b.refusesFirstResponder = true // 입력하는 중에 눌러도 고른 글자가 풀리지 않게
        }
        for (popUp, width, tip) in [(fontButton, 170, L("글꼴", "Font")), (sizeButton, 76, L("글자 크기 (⌘+ ⌘−)", "Text size (⌘+ ⌘−)"))] {
            popUp.refusesFirstResponder = true
            popUp.toolTip = tip
            popUp.setAccessibilityLabel(tip)
            popUp.widthAnchor.constraint(equalToConstant: CGFloat(width)).isActive = true
            popUp.menu?.delegate = self
        }
        [fontButton, sizeButton, boldButton, strikeButton].forEach(addArrangedSubview)
        show(style)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func show(_ new: AnnotationTextStyle) {
        style = new
        boldButton.state = new.bold ? .on : .off
        strikeButton.state = new.strikethrough ? .on : .off
        // 글꼴 목록은 메뉴를 열 때 만든다 — 여기서는 고른 것 하나만
        fontButton.menu?.items = [item(AnnotationFonts.title(new.family), nil)]
        sizeButton.menu?.items = [item("\(Int(new.size)) pt", nil)]
    }

    private func item(_ title: String, _ action: Selector?, _ value: Any? = nil, checked: Bool = false) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        item.representedObject = value
        item.state = checked ? .on : .off
        return item
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        if menu === sizeButton.menu {
            menu.items = Set(AnnotationTextStyle.sizes + [style.size]).sorted().map {
                item("\(Int($0)) pt", #selector(sizePicked(_:)), $0, checked: $0 == style.size)
            }
            sizeButton.selectItem(at: menu.items.firstIndex { $0.state == .on } ?? 0)
        } else if menu === fontButton.menu {
            let (main, others) = AnnotationFonts.families()
            func entry(_ family: String) -> NSMenuItem {
                item(AnnotationFonts.title(family), #selector(fontPicked(_:)), family, checked: family == style.family)
            }
            var items = [item(AnnotationFonts.title(nil), #selector(fontPicked(_:)), checked: style.family == nil), .separator()]
            items += main.map { family in
                let item = entry(family)
                if let font = NSFontManager.shared.font(withFamily: family, traits: [], weight: 5, size: 13) {
                    item.attributedTitle = NSAttributedString(string: item.title, attributes: [.font: font])
                }
                return item
            }
            if !others.isEmpty {
                let more = item(L("다른 글꼴", "More Fonts"), nil)
                let sub = NSMenu()
                sub.items = others.map(entry)
                more.submenu = sub
                items += [.separator(), more]
            }
            menu.items = items
            fontButton.selectItem(at: items.firstIndex { $0.state == .on } ?? 0)
        }
    }

    func menuDidClose(_ menu: NSMenu) {
        // 고른 항목의 동작이 먼저 실행되도록 한 박자 뒤에 닫힌 모양으로
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.show(self.style)
        }
    }

    @objc private func boldTapped() { onChange?(.bold) }
    @objc private func strikeTapped() { onChange?(.strikethrough) }
    @objc private func sizePicked(_ sender: NSMenuItem) {
        if let size = sender.representedObject as? CGFloat { onChange?(.size(size)) }
    }
    @objc private func fontPicked(_ sender: NSMenuItem) { onChange?(.family(sender.representedObject as? String)) }
}

private final class FirstClickPopUpButton: NSPopUpButton {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
