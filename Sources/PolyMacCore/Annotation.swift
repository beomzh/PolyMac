import AppKit
import PolyMacL10n

/// 캡처 위에 그리는 표시 도구.
public enum AnnotationTool: String, CaseIterable, Sendable {
    case rectangle, ellipse, arrow, pen, text, mosaic, number

    var symbol: String {
        switch self {
        case .rectangle: return "rectangle"
        case .ellipse: return "circle"
        case .arrow: return "arrow.up.right"
        case .pen: return "scribble"
        case .text: return "textformat"
        case .mosaic: return "checkerboard.rectangle"
        case .number: return "1.circle"
        }
    }

    var title: String {
        switch self {
        case .rectangle: return L("사각형 (R) — 드래그해 그리기 (⇧ 정사각형). 테두리를 끌어 옮기고, 손잡이로 크기 조절, ⌫ 지우기", "Rectangle (R) — drag to draw (⇧ for a square). Drag the border to move, handles to resize, ⌫ to delete")
        case .ellipse: return L("원 (O) — 드래그해 그리기 (⇧ 정원). 테두리를 끌어 옮기고, 손잡이로 크기 조절, ⌫ 지우기", "Ellipse (O) — drag to draw (⇧ for a circle). Drag the border to move, handles to resize, ⌫ to delete")
        case .arrow: return L("화살표 (C) — 드래그해 그리기. 양 끝의 손잡이로 길이·방향 바꾸기. 도구를 끄고 누르면 다시 골라 고치기, ⌫ 지우기", "Arrow (C) — drag to draw. Drag either end to change its length or direction. With no tool, click it to edit it again, ⌫ to delete")
        case .pen: return L("펜 (P)", "Pen (P)")
        case .text: return L("글자 (E) — 누른 곳에 입력. 글자를 끌어 옮기고, 모서리로 크기 조절, 두 번 눌러 고치기, ⌫ 지우기", "Text (E) — click to type. Drag to move, corners to resize, double-click to edit, ⌫ to delete")
        case .mosaic: return L("모자이크 (M) — 가릴 곳을 드래그. 끌어 옮기고, 손잡이로 크기 조절, ⌫ 지우기", "Mosaic (M) — drag over what to hide. Drag to move, handles to resize, ⌫ to delete")
        case .number: return L("번호 (N) — 클릭할 때마다 1, 2, 3… 끌어 옮기고, 모서리로 크기 조절, ⌫ 지우기", "Number (N) — each click adds 1, 2, 3… Drag to move, corners to resize, ⌫ to delete")
        }
    }

    /// 이 도구를 든 채로 이미 그린 표시를 고를 수 있는지 (도구 없음·글자·사각형·원·모자이크·번호).
    /// 화살표·펜은 겹쳐 그리는 일이 많아, 도구를 든 채로는 고르지 않고 새로 그린다 (화살표는 방금 그린 것의 양 끝만 잡힌다).
    public static func editsMarks(_ tool: AnnotationTool?) -> Bool {
        tool == nil || tool == .text || tool == .rectangle || tool == .ellipse || tool == .mosaic || tool == .number || tool == .arrow
    }

    /// 드래그하지 않고 클릭 한 번으로 놓는 도구
    public var placesOnClick: Bool { self == .text || self == .number }
}

/// 표시 하나. 좌표는 캡처 영역 왼쪽 아래 기준 포인트 — 이미지에 굽지 않고 따로 들고 있어 나중에 다시 고칠 수 있다.
public struct Annotation {
    public var tool: AnnotationTool
    /// 사각형·원·화살표: [시작, 끝], 펜: 지나간 점들
    public var points: [CGPoint]
    public var color: NSColor
    public var lineWidth: CGFloat
    /// 글자 도구의 내용 (points[0]이 첫 줄의 왼쪽 위)
    public var text: String?
    /// 글자 도구의 크기 (포인트)
    public var fontSize: CGFloat = AnnotationRenderer.fontSize
    /// 글자 도구의 글꼴 모음 이름. nil이면 시스템 글꼴
    public var fontFamily: String?
    /// 글자 일부의 볼드·취소선·색
    public var spans: [AnnotationTextSpan] = []
    /// 번호 도구의 숫자 (points[0]이 동그라미 가운데)
    public var number: Int?
    /// 번호 동그라미의 반지름 (포인트)
    public var numberRadius: CGFloat = AnnotationRenderer.numberRadius

    public init(tool: AnnotationTool, start: CGPoint, color: NSColor, lineWidth: CGFloat = 3) {
        self.tool = tool
        self.points = [start, start]
        self.color = color
        self.lineWidth = lineWidth
    }

    /// 새로 놓을 번호 표시 — 숫자는 다음 번호, 크기는 마지막 번호와 같게
    public static func nextNumberMark(at point: CGPoint, color: NSColor, after annotations: [Annotation]) -> Annotation {
        var mark = Annotation(tool: .number, start: point, color: color)
        mark.number = nextNumber(after: annotations)
        if let last = annotations.last(where: { $0.tool == .number }) { mark.numberRadius = last.numberRadius }
        return mark
    }

    /// 다음 번호 — 이미 놓인 번호 중 가장 큰 것 + 1
    public static func nextNumber(after annotations: [Annotation]) -> Int {
        (annotations.compactMap(\.number).max() ?? 0) + 1
    }

    /// square: 사각형·원을 정사각형·정원으로 (⇧). limit: 그때 넘지 않을 영역
    public mutating func extend(to point: CGPoint, square: Bool = false, within limit: CGRect? = nil) {
        switch tool {
        case .rectangle where square, .ellipse where square:
            points[1] = Self.squared(from: points[0], to: point, within: limit)
        case .pen: points.append(point)
        case .text, .number: points = [point, point] // 누른 채 끌면 놓을 자리를 옮긴다
        default: points[1] = point
        }
    }

    /// 긴 쪽에 맞춰 가로세로가 같아지는 맞은편 모서리. limit을 넘으면 그 안에 들어갈 만큼 줄인다.
    static func squared(from anchor: CGPoint, to point: CGPoint, within limit: CGRect? = nil) -> CGPoint {
        let dx = point.x - anchor.x, dy = point.y - anchor.y
        var side = max(abs(dx), abs(dy))
        if let limit {
            side = min(side, dx < 0 ? anchor.x - limit.minX : limit.maxX - anchor.x, dy < 0 ? anchor.y - limit.minY : limit.maxY - anchor.y)
            side = max(side, 0)
        }
        return CGPoint(x: anchor.x + (dx < 0 ? -side : side), y: anchor.y + (dy < 0 ? -side : side))
    }

    /// 클릭만 하고 끌지 않은 표시는 버린다 (글자·번호는 클릭으로 놓는다)
    public var isMeaningful: Bool {
        guard let first = points.first, let last = points.last else { return false }
        switch tool {
        case .pen: return points.count > 2
        case .text: return !(text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .number: return number != nil
        default: return hypot(last.x - first.x, last.y - first.y) > 3
        }
    }

    /// 그린 직후 골라 둘 표시인지 — 손잡이로 고치거나 바로 색을 바꾸게.
    /// 펜은 이어서 여러 획을 그리므로 고르지 않는다.
    public var staysSelected: Bool { isBox || tool == .arrow || tool == .number }

    /// 표시가 차지하는 영역 (고른 표시의 테두리)
    var bounds: CGRect {
        switch tool {
        case .text: return AnnotationRenderer.textBounds(self)
        case .rectangle, .ellipse, .mosaic: return rect
        case .number:
            let radius = numberRadius + Self.numberPadding
            return CGRect(x: points[0].x - radius, y: points[0].y - radius, width: radius * 2, height: radius * 2)
        case .arrow, .pen:
            let xs = points.map(\.x), ys = points.map(\.y)
            let minX = xs.min() ?? 0, maxX = xs.max() ?? 0, minY = ys.min() ?? 0, maxY = ys.max() ?? 0
            return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY).insetBy(dx: -8, dy: -8)
        }
    }

    /// 선(화살표·펜)에서 point까지의 거리
    func distanceToLine(_ point: CGPoint) -> CGFloat {
        zip(points, points.dropFirst()).map { a, b in
            let dx = b.x - a.x, dy = b.y - a.y, length = dx * dx + dy * dy
            let t = length == 0 ? 0 : min(max(((point.x - a.x) * dx + (point.y - a.y) * dy) / length, 0), 1)
            return hypot(point.x - a.x - t * dx, point.y - a.y - t * dy)
        }.min() ?? .infinity
    }

    /// 사각형·원·모자이크의 영역
    var rect: CGRect {
        let a = points[0], b = points[points.count - 1]
        return CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(b.x - a.x), height: abs(b.y - a.y))
    }
}

private extension NSColor {
    /// 밝기 0~1 (시스템 색처럼 HSB로 바로 못 읽는 색도)
    var brightness: CGFloat { usingColorSpace(.sRGB)?.brightnessComponent ?? 0 }
}

public enum AnnotationRenderer {
    /// 글자 크기 (포인트)
    public static let fontSize: CGFloat = 20
    /// 번호 동그라미의 처음 반지름 (포인트)
    public static let numberRadius: CGFloat = 13

    /// 모자이크가 가릴 원본 그림: 표시 좌표 (0,0)이 그림의 어디(포인트, 왼쪽 아래 기준)에 해당하는지
    public struct Source {
        public let image: CGImage
        public let scale: CGFloat
        public let origin: CGPoint
        public init(image: CGImage, scale: CGFloat, origin: CGPoint = .zero) {
            self.image = image
            self.scale = scale
            self.origin = origin
        }
    }

    public static func draw(_ annotations: [Annotation], in ctx: CGContext, source: Source? = nil) {
        for a in annotations where a.points.count >= 2 {
            ctx.saveGState()
            ctx.setStrokeColor(a.color.cgColor)
            ctx.setFillColor(a.color.cgColor)
            ctx.setLineWidth(a.lineWidth)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            let start = a.points[0], end = a.points[a.points.count - 1]
            switch a.tool {
            case .rectangle:
                ctx.stroke(a.rect)
            case .ellipse:
                ctx.strokeEllipse(in: a.rect)
            case .arrow:
                let angle = atan2(end.y - start.y, end.x - start.x)
                let head = max(14, a.lineWidth * 4.5)
                let spread: CGFloat = .pi / 7
                // 선이 화살촉 끝을 뚫고 나오지 않게 조금 짧게
                ctx.move(to: start)
                ctx.addLine(to: CGPoint(x: end.x - cos(angle) * head * 0.7, y: end.y - sin(angle) * head * 0.7))
                ctx.strokePath()
                ctx.move(to: end)
                ctx.addLine(to: CGPoint(x: end.x - cos(angle - spread) * head, y: end.y - sin(angle - spread) * head))
                ctx.addLine(to: CGPoint(x: end.x - cos(angle + spread) * head, y: end.y - sin(angle + spread) * head))
                ctx.closePath()
                ctx.fillPath()
            case .pen:
                ctx.addLines(between: a.points)
                ctx.strokePath()
            case .mosaic:
                drawMosaic(a.rect, source: source, in: ctx)
            case .text:
                drawText(a, in: ctx)
            case .number:
                drawNumber(a.number ?? 0, at: start, radius: a.numberRadius, color: a.color, in: ctx)
            }
            ctx.restoreGState()
        }
    }

    /// 원본을 큰 칸으로 줄였다 늘려 알아볼 수 없게. 원본이 없으면 회색으로 덮는다.
    private static func drawMosaic(_ rect: CGRect, source: Source?, in ctx: CGContext) {
        guard rect.width >= 1, rect.height >= 1 else { return }
        guard let source else {
            ctx.setFillColor(NSColor.gray.cgColor)
            ctx.fill(rect)
            return
        }
        let s = source.scale
        let pixel = CGRect(x: (rect.minX + source.origin.x) * s,
                           y: CGFloat(source.image.height) - (rect.maxY + source.origin.y) * s,
                           width: rect.width * s, height: rect.height * s).integral
        guard let piece = source.image.cropping(to: pixel) else { return }
        let block: CGFloat = 10 // 칸 하나의 크기 (포인트)
        let w = max(1, Int(rect.width / block)), h = max(1, Int(rect.height / block))
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let small = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                    space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return }
        small.interpolationQuality = .medium
        small.draw(piece, in: CGRect(x: 0, y: 0, width: w, height: h))
        guard let tiles = small.makeImage() else { return }
        ctx.saveGState()
        ctx.interpolationQuality = .none
        ctx.draw(tiles, in: rect)
        ctx.restoreGState()
    }

    /// 여러 줄 글자 — 입력 칸과 같은 방법으로 그린다 (AnnotationTextLayout)
    private static func drawText(_ annotation: Annotation, in ctx: CGContext) {
        AnnotationTextLayout(attributedText(annotation)).draw(at: annotation.points[0], in: ctx)
    }

    /// 꾸밈까지 넣은 글자. zoom: 입력 칸을 확대해서 보여 줄 때
    static func attributedText(_ annotation: Annotation, zoom: CGFloat = 1) -> NSAttributedString {
        let result = NSMutableAttributedString(string: annotation.text ?? "")
        for run in annotation.textRuns {
            result.setAttributes(textAttributes(size: run.size ?? annotation.fontSize, zoom: zoom, color: run.color ?? annotation.color,
                                                family: run.family ?? annotation.fontFamily, bold: run.bold, strikethrough: run.strikethrough), range: run.range)
        }
        fitLineHeights(result, zoom: zoom)
        return result
    }

    /// 줄마다 높이를 그 줄에서 가장 큰 글자에 맞춘다. 한글·영문이 섞여도 줄이 들썩이지 않게 높이를 정해 둔다.
    static func fitLineHeights(_ text: NSMutableAttributedString, zoom: CGFloat) {
        let string = text.string as NSString
        var start = 0
        while start < string.length {
            let line = string.paragraphRange(for: NSRange(location: start, length: 0))
            var height: CGFloat = 0
            text.enumerateAttributes(in: line) { attributes, _, _ in
                guard let size = attributes[.polymacSize] as? CGFloat else { return }
                height = max(height, lineHeight(size * zoom, family: attributes[.polymacFamily] as? String))
            }
            if height > 0, (text.attribute(.paragraphStyle, at: line.location, effectiveRange: nil) as? NSParagraphStyle)?.minimumLineHeight != height {
                text.addAttribute(.paragraphStyle, value: paragraph(height), range: line)
            }
            start = NSMaxRange(line)
        }
    }

    private static func paragraph(_ height: CGFloat) -> NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.minimumLineHeight = height
        style.maximumLineHeight = height
        return style
    }

    /// family: nil이나 빈 문자열이면 시스템 글꼴. 굵은 모양이 없는 글꼴이면 볼드도 같은 글꼴을 돌려준다 (OutlinedLayoutManager가 굵게 그린다).
    static func textFont(_ size: CGFloat, family: String? = nil, bold: Bool = false) -> NSFont {
        let system = NSFont.systemFont(ofSize: size, weight: bold ? .heavy : .medium)
        guard let family, !family.isEmpty else { return system }
        let manager = NSFontManager.shared
        return (bold ? boldest(family).flatMap { NSFont(name: $0, size: size) } : nil)
            ?? manager.font(withFamily: family, traits: [], weight: 5, size: size)
            ?? manager.availableMembers(ofFontFamily: family)?.first.flatMap { $0.first as? String }.flatMap { NSFont(name: $0, size: size) }
            ?? system
    }

    /// 보통 글자와 확실히 구별되게 Bold(9)보다 굵은 것까지(ExtraBold) 있으면 그것. 기울인 것은 뺀다.
    private static func boldest(_ family: String) -> String? {
        (NSFontManager.shared.availableMembers(ofFontFamily: family) ?? []).compactMap { member -> (name: String, weight: Int)? in
            guard member.count >= 4, let name = member[0] as? String, let weight = member[2] as? Int, let traits = member[3] as? UInt,
                  (8...11).contains(weight), !NSFontTraitMask(rawValue: traits).contains(.italicFontMask) else { return nil }
            return (name, weight)
        }.max { $0.weight < $1.weight }?.name
    }

    /// 줄 하나의 높이
    static func lineHeight(_ size: CGFloat, family: String? = nil) -> CGFloat {
        let font = textFont(size, family: family)
        return ceil(font.ascender - font.descender + font.leading + 2)
    }

    static func textAttributes(size: CGFloat, zoom: CGFloat = 1, color: NSColor, family: String? = nil, bold: Bool = false, strikethrough: Bool = false) -> [NSAttributedString.Key: Any] {
        var attributes: [NSAttributedString.Key: Any] = [
            .font: textFont(size * zoom, family: family, bold: bold), .foregroundColor: color,
            .paragraphStyle: paragraph(lineHeight(size * zoom, family: family)),
            .polymacSize: size, .polymacFamily: family ?? "", .polymacBold: bold,
        ]
        if strikethrough {
            attributes[.strikethroughStyle] = NSUnderlineStyle.single.rawValue
            attributes[.strikethroughColor] = color
        }
        return attributes
    }

    /// 글자가 차지하는 영역 (표시 좌표)
    public static func textBounds(_ annotation: Annotation) -> CGRect {
        let size = AnnotationTextLayout(attributedText(annotation)).size, top = annotation.points[0]
        return CGRect(x: top.x, y: top.y - ceil(size.height), width: ceil(size.width), height: ceil(size.height))
    }

    /// 색 동그라미 안의 흰 숫자
    private static func drawNumber(_ number: Int, at center: CGPoint, radius: CGFloat, color: NSColor, in ctx: CGContext) {
        let scale = radius / numberRadius
        ctx.setFillColor(color.cgColor)
        ctx.fillEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        ctx.setStrokeColor(NSColor.white.cgColor)
        ctx.setLineWidth(2 * scale)
        ctx.strokeEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        let textColor = color.brightness > 0.75 ? NSColor.black : NSColor.white
        let attributed = NSAttributedString(string: "\(number)", attributes: [
            .font: NSFont.systemFont(ofSize: 15 * scale, weight: .bold), .foregroundColor: textColor,
        ])
        let line = CTLineCreateWithAttributedString(attributed)
        // 글자 영역은 현재 글자 위치 기준으로 재므로, 앞 표시가 옮겨 둔 위치를 먼저 원점으로 돌린다
        ctx.textPosition = .zero
        let bounds = CTLineGetImageBounds(line, ctx)
        // 가로는 잉크 영역이 아니라 글꼴이 정한 글자 폭의 가운데로 — 1은 세로획이 오른쪽에 있어 잉크 영역으로 맞추면 쏠려 보인다.
        // 1만 있는 번호는 그래도 조금 남아서 더 옮긴다.
        let width = CTLineGetTypographicBounds(line, nil, nil, nil)
        let nudge = String(number).allSatisfy { $0 == "1" } ? radius * 0.035 : 0
        ctx.textPosition = CGPoint(x: center.x - width / 2 - nudge, y: center.y - bounds.height / 2 - bounds.minY)
        CTLineDraw(line, ctx)
    }

    /// 픽셀 이미지 위에 표시를 합성한 새 이미지. 표시가 없으면 원본 그대로.
    public static func composite(_ image: CGImage, scale: CGFloat, annotations: [Annotation]) -> CGImage {
        guard !annotations.isEmpty,
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return image }
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        ctx.scaleBy(x: scale, y: scale)
        draw(annotations, in: ctx, source: Source(image: image, scale: scale))
        return ctx.makeImage() ?? image
    }
}

/// 캡처 편집·핀 편집에서 같이 쓰는 도구 막대.
@MainActor
public final class AnnotationToolbar: NSView {
    public enum Action: Equatable {
        case tool(AnnotationTool?)
        case undo
        case ocr, table, translate, pin, save, copy, cancel
        case done
    }

    /// 1~8 키로도 고른다. 첫 번째(빨강)가 기본값.
    public static var palette: [(name: String, color: NSColor)] { [
        (L("빨강", "Red"), .systemRed), (L("주황", "Orange"), .systemOrange), (L("노랑", "Yellow"), .systemYellow), (L("초록", "Green"), .systemGreen),
        (L("파랑", "Blue"), .systemBlue), (L("보라", "Purple"), .systemPurple), (L("검정", "Black"), .black), (L("흰색", "White"), .white),
    ] }

    public var onAction: ((Action) -> Void)?
    /// 색을 골랐을 때. 입력 중이거나 고른 표시에 적용했으면 true — 그때는 도구를 바꾸지 않는다.
    public var onColor: ((NSColor) -> Bool)?
    public private(set) var selectedTool: AnnotationTool?
    public private(set) var color: NSColor = AnnotationToolbar.palette[0].color

    /// 글자 줄(글꼴·크기·볼드·취소선)에서 고쳤을 때. 어디에 적용했는지 돌려준다.
    public var onTextChange: ((AnnotationTextChange) -> AnnotationTextTarget)?
    /// 글자 줄이 나타나거나 사라져 막대 크기가 바뀌었을 때
    public var onResize: (() -> Void)?
    /// 새로 넣을 글자의 모양
    public private(set) var textStyle: AnnotationTextStyle
    /// 입력 중이거나 고른 글자의 모양 (없으면 nil)
    private var targetStyle: AnnotationTextStyle?
    private let defaults: UserDefaults
    private var textBar: AnnotationTextBar!
    private let rows = NSStackView()

    private var toolButtons: [AnnotationTool: NSButton] = [:]
    private var swatches: [SwatchButton] = []

    /// output: 캡처 직후(텍스트 추출·핀·저장·복사·취소) / false면 핀 편집용(완료만)
    public init(output: Bool, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        textStyle = .load(from: defaults)
        super.init(frame: .zero)
        let background = NSVisualEffectView()
        background.material = .hudWindow
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 8
        background.translatesAutoresizingMaskIntoConstraints = false
        addSubview(background)

        let stack = NSStackView()
        stack.orientation = .horizontal
        stack.spacing = 2
        textBar = AnnotationTextBar(button: { [unowned self] in button($0, $1, $2) })
        textBar.onChange = { [weak self] in self?.changeText($0) }
        textBar.isHidden = true
        rows.orientation = .vertical
        rows.alignment = .leading
        rows.spacing = 4
        rows.edgeInsets = NSEdgeInsets(top: 5, left: 8, bottom: 5, right: 8)
        rows.translatesAutoresizingMaskIntoConstraints = false
        rows.addArrangedSubview(stack)
        rows.addArrangedSubview(textBar)
        addSubview(rows)

        for tool in AnnotationTool.allCases {
            let b = button(tool.symbol, tool.title, #selector(toolTapped(_:)))
            b.setButtonType(.pushOnPushOff)
            b.tag = AnnotationTool.allCases.firstIndex(of: tool)!
            toolButtons[tool] = b
            stack.addArrangedSubview(b)
        }
        stack.addArrangedSubview(separator())
        for (i, entry) in Self.palette.enumerated() {
            let swatch = SwatchButton(color: entry.color)
            swatch.target = self
            swatch.action = #selector(swatchTapped(_:))
            swatch.tag = i
            swatch.refusesFirstResponder = true // 글자를 입력하는 중에 눌러도 입력 칸이 그대로 있게
            swatch.toolTip = "\(entry.name) (\(i + 1))"
            swatch.isChosen = i == 0
            swatches.append(swatch)
            stack.addArrangedSubview(swatch)
        }
        stack.addArrangedSubview(separator())
        stack.addArrangedSubview(button("arrow.uturn.backward", L("되돌리기 (⌘Z)", "Undo (⌘Z)"), #selector(undoTapped)))
        stack.addArrangedSubview(separator())

        if output {
            stack.addArrangedSubview(button("text.viewfinder", L("텍스트 추출 (T)", "Extract text (T)"), #selector(ocrTapped)))
            stack.addArrangedSubview(button("tablecells", L("표 추출 (G)", "Extract table (G)"), #selector(tableTapped)))
            if #available(macOS 15.0, *) {
                stack.addArrangedSubview(button("translate", L("번역 (L)", "Translate (L)"), #selector(translateTapped)))
            }
            stack.addArrangedSubview(button("pin", L("화면에 고정 (F)", "Pin to screen (F)"), #selector(pinTapped)))
            stack.addArrangedSubview(button("square.and.arrow.down", L("저장… (⌘S)", "Save… (⌘S)"), #selector(saveTapped)))
            stack.addArrangedSubview(separator())
            stack.addArrangedSubview(button("xmark", L("취소 (Esc)", "Cancel (Esc)"), #selector(cancelTapped)))
            let copy = button("checkmark", L("복사하고 닫기 (↩︎ 또는 ⌘C)", "Copy and close (↩︎ or ⌘C)"), #selector(copyTapped))
            copy.contentTintColor = .systemGreen
            stack.addArrangedSubview(copy)
        } else {
            let done = button("checkmark", L("편집 완료", "Done editing"), #selector(doneTapped))
            done.contentTintColor = .systemGreen
            stack.addArrangedSubview(done)
        }

        NSLayoutConstraint.activate([
            background.leadingAnchor.constraint(equalTo: leadingAnchor),
            background.trailingAnchor.constraint(equalTo: trailingAnchor),
            background.topAnchor.constraint(equalTo: topAnchor),
            background.bottomAnchor.constraint(equalTo: bottomAnchor),
            rows.leadingAnchor.constraint(equalTo: leadingAnchor),
            rows.trailingAnchor.constraint(equalTo: trailingAnchor),
            rows.topAnchor.constraint(equalTo: topAnchor),
            rows.bottomAnchor.constraint(equalTo: bottomAnchor),
            // 세로로 쌓으면 오른쪽 여백(edgeInsets)이 지켜지지 않는다
            stack.trailingAnchor.constraint(equalTo: rows.trailingAnchor, constant: -8),
        ])
        setFrameSize(fittingSize)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    public func select(_ tool: AnnotationTool?) {
        selectedTool = tool
        for (t, b) in toolButtons { b.state = t == tool ? .on : .off }
        updateTextBar()
    }

    /// 입력 중이거나 고른 글자가 바뀔 때마다 부른다
    public func showText(_ style: AnnotationTextStyle?) {
        targetStyle = style
        updateTextBar()
    }

    /// 글자 줄은 글자를 다룰 때만 보인다
    private func updateTextBar() {
        textBar.show(targetStyle ?? textStyle)
        let hidden = targetStyle == nil && selectedTool != .text
        guard textBar.isHidden != hidden else { return }
        textBar.isHidden = hidden
        setFrameSize(fittingSize)
        onResize?()
    }

    private func changeText(_ change: AnnotationTextChange) {
        let target = onTextChange?(change) ?? .none
        switch change {
        case .bold: if target == .none { textStyle.bold.toggle() }
        case .strikethrough: if target == .none { textStyle.strikethrough.toggle() }
        // 글꼴·크기는 다음 글자와 다음 캡처에도 쓴다. 일부만 바꾼 것은 강조라서 기억하지 않는다.
        case .size, .family:
            guard target != .part else { break }
            if case .size(let size) = change { textStyle.size = AnnotationTextStyle.clamped(size) }
            if case .family(let family) = change { textStyle.family = family }
            textStyle.save(to: defaults)
        }
        updateTextBar()
    }

    /// ⌘B 볼드, ⌘⇧X 취소선, ⌘+ ⌘− 크기. 글자 줄이 보일 때만 처리하고 true.
    public func handleTextKey(_ event: NSEvent) -> Bool {
        guard !textBar.isHidden else { return false }
        let flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
        let size = (targetStyle ?? textStyle).size
        switch (event.latinKey, flags) {
        case ("b", .command): changeText(.bold)
        case ("x", [.command, .shift]): changeText(.strikethrough)
        case ("=", .command), ("+", .command), ("=", [.command, .shift]), ("+", [.command, .shift]): changeText(.size(size + 2))
        case ("-", .command): changeText(.size(size - 2))
        default: return false
        }
        return true
    }

    private func button(_ symbol: String, _ tip: String, _ action: Selector) -> NSButton {
        let config = NSImage.SymbolConfiguration(pointSize: 15, weight: .medium)
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: tip)?.withSymbolConfiguration(config) ?? NSImage()
        let b = FirstClickButton(image: image, target: self, action: action)
        b.bezelStyle = .accessoryBarAction
        b.isBordered = true
        b.toolTip = tip
        b.widthAnchor.constraint(equalToConstant: 36).isActive = true
        b.heightAnchor.constraint(equalToConstant: 32).isActive = true
        return b
    }

    private func separator() -> NSView {
        let v = NSBox()
        v.boxType = .separator
        v.widthAnchor.constraint(equalToConstant: 8).isActive = true
        return v
    }

    @objc private func toolTapped(_ sender: NSButton) {
        let tool = AnnotationTool.allCases[sender.tag]
        select(selectedTool == tool ? nil : tool)
        onAction?(.tool(selectedTool))
    }

    /// 0부터. 키보드 1~8에서도 부른다.
    public func selectColor(_ index: Int) {
        guard Self.palette.indices.contains(index) else { return }
        color = Self.palette[index].color
        for (i, s) in swatches.enumerated() { s.isChosen = i == index }
        if onColor?(color) == true { return }
        // 색을 고르면 바로 그릴 수 있게, 도구가 없으면 사각형
        if selectedTool == nil {
            select(.rectangle)
            onAction?(.tool(.rectangle))
        }
    }

    @objc private func swatchTapped(_ sender: NSButton) {
        selectColor(sender.tag)
    }

    @objc private func undoTapped() { onAction?(.undo) }
    @objc private func ocrTapped() { onAction?(.ocr) }
    @objc private func tableTapped() { onAction?(.table) }
    @objc private func translateTapped() { onAction?(.translate) }
    @objc private func pinTapped() { onAction?(.pin) }
    @objc private func saveTapped() { onAction?(.save) }
    @objc private func copyTapped() { onAction?(.copy) }
    @objc private func cancelTapped() { onAction?(.cancel) }
    @objc private func doneTapped() { onAction?(.done) }
}

/// 도구 막대는 앞으로 오지 않는 패널에 있어 첫 클릭이 "창 앞으로"에 쓰이지 않게
/// 앞으로 나오지 않는 패널(도구 막대·알림)에서도 첫 클릭에 눌리는 단추
final class FirstClickButton: NSButton {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// 색상 동그라미 버튼 (고른 색은 흰 테두리)
private final class SwatchButton: NSButton {
    private let swatch: NSColor
    var isChosen = false { didSet { needsDisplay = true } }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    init(color: NSColor) {
        swatch = color
        super.init(frame: NSRect(x: 0, y: 0, width: 22, height: 22))
        isBordered = false
        title = ""
        widthAnchor.constraint(equalToConstant: 22).isActive = true
        heightAnchor.constraint(equalToConstant: 32).isActive = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func draw(_ dirtyRect: NSRect) {
        let size: CGFloat = isChosen ? 18 : 14
        let dot = NSRect(x: bounds.midX - size / 2, y: bounds.midY - size / 2, width: size, height: size)
        if isChosen {
            NSColor.white.setStroke()
            let ring = NSBezierPath(ovalIn: dot.insetBy(dx: -2, dy: -2))
            ring.lineWidth = 2
            ring.stroke()
        }
        swatch.setFill()
        NSBezierPath(ovalIn: dot).fill()
        NSColor.black.withAlphaComponent(0.3).setStroke()
        NSBezierPath(ovalIn: dot).stroke()
    }
}
