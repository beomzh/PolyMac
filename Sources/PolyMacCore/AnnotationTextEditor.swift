import AppKit
import PolyMacL10n

extension Annotation {
    /// 글자 크기를 끌어 바꿀 수 있는 범위 (포인트)
    static let textSizes: ClosedRange<CGFloat> = 10...160

    /// 누른 점을 첫 줄의 세로 가운데로 — I자 커서가 가리키는 자리에 글자가 놓인다. 돌려주는 값은 첫 줄의 왼쪽 위.
    public static func textOrigin(click: CGPoint, fontSize: CGFloat) -> CGPoint {
        CGPoint(x: click.x, y: click.y + AnnotationRenderer.lineHeight(fontSize) / 2)
    }

    public mutating func offset(dx: CGFloat, dy: CGFloat) {
        points = points.map { CGPoint(x: $0.x + dx, y: $0.y + dy) }
    }

    /// 글자의 corner 모서리를 point로 끌었을 때. 맞은편 모서리는 그대로 두고 글자 크기를 바꾼다.
    func textResized(from corner: AnnotationTextEditor.Corner, to point: CGPoint) -> Annotation {
        let box = AnnotationRenderer.textBounds(self)
        let anchor = CGPoint(x: corner.isLeft ? box.maxX : box.minX, y: corner.isTop ? box.minY : box.maxY)
        let factor = max(abs(point.x - anchor.x) / max(box.width, 1), abs(point.y - anchor.y) / max(box.height, 1))
        let size = min(max((fontSize * factor).rounded(), Self.textSizes.lowerBound), Self.textSizes.upperBound)
        var result = self
        result.fontSize = size
        let scaled = AnnotationRenderer.textBounds(result)
        let top = CGPoint(x: corner.isLeft ? anchor.x - scaled.width : anchor.x,
                          y: corner.isTop ? anchor.y + scaled.height : anchor.y)
        result.points = [top, top]
        return result
    }

    /// 사각형·모자이크처럼 상자 모양인 표시
    public var isBox: Bool { tool == .rectangle || tool == .mosaic }

    /// 상자의 handle 손잡이를 point로 끌었을 때. 손잡이가 붙은 변만 움직이고, 맞은편을 넘어가면 뒤집힌다.
    func boxResized(from handle: AnnotationTextEditor.BoxHandle, to point: CGPoint) -> Annotation {
        let box = rect
        var minX = box.minX, maxX = box.maxX, minY = box.minY, maxY = box.maxY
        if handle.movesLeft { minX = point.x }
        if handle.movesRight { maxX = point.x }
        if handle.movesBottom { minY = point.y }
        if handle.movesTop { maxY = point.y }
        var result = self
        result.points = [CGPoint(x: min(minX, maxX), y: min(minY, maxY)), CGPoint(x: max(minX, maxX), y: max(minY, maxY))]
        return result
    }
}

/// 캡처·핀에서 같이 쓰는 표시 편집: 표시를 고르고, 옮기고, 색을 바꾸고, 지우고, 되돌린다.
/// 글자(놓을 자리 미리 보기, 고쳐 쓰기)와 상자(사각형·모자이크)는 크기도 바꾼다.
/// 사각형은 테두리를, 화살표·펜은 선을, 모자이크·번호는 안쪽을 눌러 고른다.
/// 좌표는 표시 좌표(annotation). 화면 좌표로 바꾸는 일과 표시 목록은 쓰는 쪽이 넘겨준다.
@MainActor
public final class AnnotationTextEditor {
    public enum Corner: CaseIterable {
        case topLeft, topRight, bottomLeft, bottomRight
        var isLeft: Bool { self == .topLeft || self == .bottomLeft }
        var isTop: Bool { self == .topLeft || self == .topRight }
    }

    /// 상자의 손잡이: 모서리 넷, 변 가운데 넷
    public enum BoxHandle: CaseIterable {
        case topLeft, top, topRight, right, bottomRight, bottom, bottomLeft, left
        var movesLeft: Bool { self == .topLeft || self == .left || self == .bottomLeft }
        var movesRight: Bool { self == .topRight || self == .right || self == .bottomRight }
        var movesTop: Bool { self == .topLeft || self == .top || self == .topRight }
        var movesBottom: Bool { self == .bottomLeft || self == .bottom || self == .bottomRight }

        func point(in box: CGRect) -> CGPoint {
            CGPoint(x: movesLeft ? box.minX : movesRight ? box.maxX : box.midX,
                    y: movesBottom ? box.minY : movesTop ? box.maxY : box.midY)
        }
    }

    public enum Press {
        case none, grabbed, edit
    }

    private enum Grab {
        case move(Annotation, from: CGPoint)
        case resize(Annotation, Corner)
        case resizeBox(Annotation, BoxHandle)
    }

    private weak var view: NSView?
    private let get: () -> [Annotation]
    private let set: ([Annotation]) -> Void
    private let toView: (CGPoint) -> NSPoint
    private let zoom: () -> CGFloat

    public private(set) var selected: Int?
    private var grab: Grab?
    private var moved = false
    private var history: [[Annotation]] = []
    private var input: AnnotationTextInput?
    private var hover: (point: CGPoint, color: NSColor)?
    /// 글자 입력 중 ⌘1~8 (0부터) — 숫자만 누르면 글자로 들어가므로 ⌘와 함께
    public var onColorKey: ((Int) -> Void)?

    /// toView: 표시 좌표 → view 좌표, zoom: 화면에 보이는 배율
    public init(view: NSView, get: @escaping () -> [Annotation], set: @escaping ([Annotation]) -> Void,
                toView: @escaping (CGPoint) -> NSPoint, zoom: @escaping () -> CGFloat = { 1 }) {
        self.view = view
        self.get = get
        self.set = set
        self.toView = toView
        self.zoom = zoom
    }

    private var handleSize: CGFloat { 8 / zoom() }

    public var isTyping: Bool { input?.isActive == true }

    /// 입력 중이던 글자를 확정한다. 입력 중이었으면 true.
    @discardableResult
    public func commitInput() -> Bool {
        guard let input, input.isActive else { return false }
        input.commit()
        return true
    }

    /// 입력 중인 글자나 고른 표시의 색을 바꾸고 true. 대상이 없으면(모자이크 포함) false.
    public func recolor(_ color: NSColor) -> Bool {
        if let input, input.isActive {
            input.setColor(color)
            return true
        }
        guard let selected, let a = selectedAnnotation, a.tool != .mosaic else { return false }
        guard a.color != color else { return true }
        willChange()
        var annotations = get()
        annotations[selected].color = color
        set(annotations)
        view?.needsDisplay = true
        return true
    }

    public func reset() {
        selected = nil
        grab = nil
        hover = nil
        history.removeAll()
    }

    public func select(_ index: Int?) {
        selected = index
        view?.needsDisplay = true
    }

    /// 표시 목록을 바꾸기 직전에 부른다 (⌘Z로 돌아갈 자리)
    public func willChange() {
        history.append(get())
    }

    /// 되돌렸으면 true. 이 편집기가 모르는 이전 표시뿐이면 false.
    public func undo() -> Bool {
        guard let last = history.popLast() else { return false }
        set(last)
        selected = nil
        view?.needsDisplay = true
        return true
    }

    /// 표시 좌표계 자체가 옮겨졌을 때 (영역 이동)
    public func shift(dx: CGFloat, dy: CGFloat) {
        history = history.map { $0.map { var a = $0; a.offset(dx: dx, dy: dy); return a } }
    }

    // MARK: - 찾기

    /// 맨 위에 있는 글자부터
    static func hitText(_ annotations: [Annotation], at point: CGPoint) -> Int? {
        annotations.indices.last { annotations[$0].tool == .text && AnnotationRenderer.textBounds(annotations[$0]).insetBy(dx: -4, dy: -4).contains(point) }
    }

    /// tool 도구를 들고 있을 때 고를 수 있는 표시인지: 도구 없음 = 전부, 글자 도구 = 글자, 사각형·모자이크 도구 = 같은 종류
    static func editable(_ annotation: Annotation, with tool: AnnotationTool?) -> Bool {
        switch tool {
        case nil: return true
        case .text?, .rectangle?, .mosaic?: return annotation.tool == tool
        default: return false
        }
    }

    /// 맨 위에 있는 표시부터. 사각형은 테두리 근처, 화살표·펜은 선 근처, 모자이크·번호는 안쪽, 글자는 글자 영역.
    static func hit(_ annotations: [Annotation], at point: CGPoint, tool: AnnotationTool?, tolerance: CGFloat = 5) -> Int? {
        annotations.indices.last { index in
            let a = annotations[index]
            guard editable(a, with: tool) else { return false }
            switch a.tool {
            case .text:
                return AnnotationRenderer.textBounds(a).insetBy(dx: -4, dy: -4).contains(point)
            case .rectangle:
                let band = a.lineWidth / 2 + tolerance
                return a.rect.insetBy(dx: -band, dy: -band).contains(point) && !a.rect.insetBy(dx: band, dy: band).contains(point)
            case .mosaic:
                return a.rect.contains(point)
            case .arrow, .pen:
                return a.distanceToLine(point) <= a.lineWidth / 2 + tolerance
            case .number:
                return hypot(point.x - a.points[0].x, point.y - a.points[0].y) <= AnnotationRenderer.numberRadius + 2
            }
        }
    }

    static func boxHandle(of box: CGRect, at point: CGPoint, tolerance: CGFloat) -> BoxHandle? {
        // 작은 상자에서는 모서리가 변보다 먼저
        let ordered: [BoxHandle] = [.topLeft, .topRight, .bottomRight, .bottomLeft, .top, .right, .bottom, .left]
        return ordered.first { handle in
            let p = handle.point(in: box)
            return abs(point.x - p.x) <= tolerance && abs(point.y - p.y) <= tolerance
        }
    }

    static func corner(of box: CGRect, at point: CGPoint, tolerance: CGFloat) -> Corner? {
        Corner.allCases.first { corner in
            let x = corner.isLeft ? box.minX : box.maxX, y = corner.isTop ? box.maxY : box.minY
            return abs(point.x - x) <= tolerance && abs(point.y - y) <= tolerance
        }
    }

    private var selectedAnnotation: Annotation? {
        let annotations = get()
        guard let selected, annotations.indices.contains(selected) else { return nil }
        return annotations[selected]
    }

    private var selectedBox: CGRect? {
        selectedAnnotation?.bounds
    }

    /// 고른 상자의 손잡이 (글자면 nil)
    private func boxHandle(at point: CGPoint) -> BoxHandle? {
        guard let a = selectedAnnotation, a.isBox else { return nil }
        return Self.boxHandle(of: a.rect, at: point, tolerance: handleSize)
    }

    public func cursor(at point: CGPoint, tool: AnnotationTool? = nil) -> NSCursor? {
        if case .some = grab { return .closedHand }
        if let handle = boxHandle(at: point) {
            switch handle {
            case .left, .right: return .resizeLeftRight
            case .top, .bottom: return .resizeUpDown
            default:
                if #available(macOS 15.0, *) {
                    let position: NSCursor.FrameResizePosition
                    switch handle {
                    case .topLeft: position = .topLeft
                    case .topRight: position = .topRight
                    case .bottomLeft: position = .bottomLeft
                    default: position = .bottomRight
                    }
                    return .frameResize(position: position, directions: .all)
                }
                return .crosshair
            }
        }
        if let box = selectedBox, selectedAnnotation?.tool == .text, let corner = Self.corner(of: box, at: point, tolerance: handleSize) {
            if #available(macOS 15.0, *) {
                let position: NSCursor.FrameResizePosition
                switch corner {
                case .topLeft: position = .topLeft
                case .topRight: position = .topRight
                case .bottomLeft: position = .bottomLeft
                case .bottomRight: position = .bottomRight
                }
                return .frameResize(position: position, directions: .all)
            }
            return .crosshair
        }
        return Self.hit(get(), at: point, tool: tool, tolerance: handleSize) == nil ? nil : .openHand
    }

    /// 글자 도구로 눌렀을 때 글자가 놓일 자리를 흐리게 보여 준다. nil이면 지운다.
    public func updateHover(at point: CGPoint?, color: NSColor) {
        let next = point.flatMap { Self.hitText(get(), at: $0) == nil ? (point: $0, color: color) : nil }
        guard next != nil || hover != nil else { return }
        hover = next
        view?.needsDisplay = true
    }

    // MARK: - 마우스 · 키

    /// tool: 지금 들고 있는 도구 — 그 도구로 고칠 수 있는 표시만 잡는다 (editable)
    public func press(at point: CGPoint, clickCount: Int, tool: AnnotationTool? = nil) -> Press {
        hover = nil
        if let a = selectedAnnotation, let selected, Self.editable(a, with: tool) {
            if let handle = boxHandle(at: point) {
                begin(.resizeBox(get()[selected], handle))
                return .grabbed
            }
            if a.tool == .text, let box = selectedBox, let corner = Self.corner(of: box, at: point, tolerance: handleSize) {
                begin(.resize(get()[selected], corner))
                return .grabbed
            }
        }
        guard let hit = Self.hit(get(), at: point, tool: tool, tolerance: handleSize) else {
            select(nil)
            return .none
        }
        select(hit)
        if clickCount >= 2, get()[hit].tool == .text { return .edit }
        begin(.move(get()[hit], from: point))
        return .grabbed
    }

    private func begin(_ next: Grab) {
        willChange()
        grab = next
        moved = false
        NSCursor.closedHand.set()
    }

    public func dragged(to point: CGPoint) {
        guard let selected, let grab else { return }
        var annotations = get()
        guard annotations.indices.contains(selected) else { return }
        switch grab {
        case .move(var start, let from):
            start.offset(dx: point.x - from.x, dy: point.y - from.y)
            annotations[selected] = start
        case .resize(let start, let corner):
            annotations[selected] = start.textResized(from: corner, to: point)
        case .resizeBox(let start, let handle):
            annotations[selected] = start.boxResized(from: handle, to: point)
        }
        moved = true
        set(annotations)
        view?.needsDisplay = true
    }

    public func released() {
        guard grab != nil else { return }
        grab = nil
        if !moved { history.removeLast() }
    }

    /// 고른 표시가 있으면 지우고 true
    public func deleteSelected() -> Bool {
        var annotations = get()
        guard let selected, annotations.indices.contains(selected) else { return false }
        willChange()
        annotations.remove(at: selected)
        set(annotations)
        select(nil)
        return true
    }

    /// 고른 표시가 있으면 옮기고 true
    public func nudge(dx: CGFloat, dy: CGFloat) -> Bool {
        var annotations = get()
        guard let selected, annotations.indices.contains(selected) else { return false }
        willChange()
        annotations[selected].offset(dx: dx, dy: dy)
        set(annotations)
        view?.needsDisplay = true
        return true
    }

    // MARK: - 입력

    /// click 자리에 새 글자. 확정하면 골라 둔 상태가 되어 바로 옮기거나 크기를 바꿀 수 있다.
    public func beginText(at click: CGPoint, color: NSColor) {
        let top = Annotation.textOrigin(click: click, fontSize: AnnotationRenderer.fontSize)
        openInput(at: top, text: "", color: color, fontSize: AnnotationRenderer.fontSize) { [weak self] text, color in
            guard let self else { return }
            var a = Annotation(tool: .text, start: top, color: color)
            a.text = text
            guard a.isMeaningful else { return }
            self.willChange()
            self.set(self.get() + [a])
            self.selected = self.get().count - 1
        }
    }

    /// 고른 글자를 입력 칸으로 되돌린다. 비우고 확정하면 지워지고, Esc면 그대로.
    public func editSelected() {
        var annotations = get()
        guard let index = selected, annotations.indices.contains(index) else { return }
        let original = annotations[index]
        let before = annotations
        annotations.remove(at: index)
        set(annotations)
        selected = nil
        openInput(at: original.points[0], text: original.text ?? "", color: original.color, fontSize: original.fontSize) { [weak self] text, color in
            guard let self else { return }
            guard text != original.text || color != original.color else {
                self.set(before)
                self.selected = index
                return
            }
            self.history.append(before)
            var edited = original
            edited.text = text
            edited.color = color
            guard edited.isMeaningful else { return }
            var current = self.get()
            current.insert(edited, at: min(index, current.count))
            self.set(current)
            self.selected = index
        }
    }

    private func openInput(at top: CGPoint, text: String, color: NSColor, fontSize: CGFloat, onCommit: @escaping (String, NSColor) -> Void) {
        guard let view else { return }
        input = AnnotationTextInput(in: view, at: toView(top), text: text, color: color, fontSize: fontSize, zoom: zoom()) { [weak self] result, color in
            guard let self else { return }
            onCommit(result, color)
            self.input = nil
            self.view?.window?.makeFirstResponder(self.view)
            self.view?.needsDisplay = true
        }
        input?.onColorKey = { [weak self] in self?.onColorKey?($0) }
    }

    // MARK: - 그리기

    /// 표시 좌표 그대로인 ctx에 고른 표시의 테두리와 손잡이, 놓일 자리 미리 보기를 그린다
    public func draw(in ctx: CGContext) {
        if let hover {
            var ghost = Annotation(tool: .text, start: Annotation.textOrigin(click: hover.point, fontSize: AnnotationRenderer.fontSize), color: hover.color.withAlphaComponent(0.55))
            ghost.text = L("글자", "Text")
            AnnotationRenderer.draw([ghost], in: ctx)
        }
        guard let box = selectedBox, let annotation = selectedAnnotation else { return }
        let width = 1 / zoom(), size = handleSize
        ctx.saveGState()
        ctx.setLineWidth(width)
        ctx.setStrokeColor(NSColor.systemBlue.cgColor)
        ctx.setLineDash(phase: 0, lengths: [4 * width, 3 * width])
        ctx.stroke(box)
        ctx.setLineDash(phase: 0, lengths: [])
        let points: [CGPoint]
        if annotation.isBox {
            points = BoxHandle.allCases.map { $0.point(in: box) }
        } else if annotation.tool == .text {
            points = Corner.allCases.map { CGPoint(x: $0.isLeft ? box.minX : box.maxX, y: $0.isTop ? box.maxY : box.minY) }
        } else {
            points = [] // 화살표·펜·번호는 크기를 바꾸지 않는다
        }
        for p in points {
            let handle = CGRect(x: p.x - size / 2, y: p.y - size / 2, width: size, height: size)
            ctx.setFillColor(NSColor.white.cgColor)
            ctx.fill(handle)
            ctx.stroke(handle)
        }
        ctx.restoreGState()
    }
}

/// ⌘1~8을 색 고르기로 넘기는 입력 칸
private final class ColorKeyTextView: NSTextView {
    var onColorKey: ((Int) -> Void)?

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if window?.firstResponder === self,
           event.modifierFlags.intersection([.command, .shift, .option, .control]) == .command,
           let key = event.latinKey, let n = Int(key), (1...AnnotationToolbar.palette.count).contains(n) {
            onColorKey?(n - 1)
            return true
        }
        return super.performKeyEquivalent(with: event)
    }
}

/// 글자 도구의 입력 칸 — 놓일 자리에 마지막 모양 그대로 보여 준다. ↩ 확정, ⇧↩ 줄바꿈, Esc 취소, 다른 곳을 누르면 확정
@MainActor
final class AnnotationTextInput: NSObject, NSTextViewDelegate {
    private let textView: ColorKeyTextView
    private let hint: NSTextField
    private let initial: String
    private let zoom: CGFloat
    private let initialColor: NSColor
    private let size: CGFloat
    private(set) var color: NSColor
    private var onCommit: ((String, NSColor) -> Void)?
    private var finished = false
    private let top: NSPoint

    /// point: view 좌표의 첫 줄 왼쪽 위, zoom: 화면에 보이는 배율(핀 확대 등)
    init(in view: NSView, at point: NSPoint, text: String, color: NSColor, fontSize: CGFloat, zoom: CGFloat, onCommit: @escaping (String, NSColor) -> Void) {
        initial = text
        initialColor = color
        self.color = color
        self.zoom = zoom
        top = point
        self.onCommit = onCommit
        let size = fontSize * zoom
        self.size = size
        textView = ColorKeyTextView(frame: NSRect(x: point.x, y: point.y - AnnotationRenderer.lineHeight(size), width: 40, height: AnnotationRenderer.lineHeight(size)))
        hint = NSTextField(labelWithString: L("↩ 확정 · ⇧↩ 줄바꿈 · ⌘1~8 색 · Esc 취소", "↩ done · ⇧↩ new line · ⌘1–8 color · Esc cancel"))
        super.init()
        textView.drawsBackground = false
        textView.textContainerInset = .zero
        textView.textContainer?.lineFragmentPadding = 0
        textView.textContainer?.widthTracksTextView = false
        textView.textContainer?.containerSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.isHorizontallyResizable = true
        textView.isVerticallyResizable = true
        textView.isRichText = false
        textView.allowsUndo = true
        textView.insertionPointColor = color
        let attributes = AnnotationRenderer.textAttributes(size: size, color: color)
        textView.typingAttributes = attributes
        textView.string = text
        textView.textStorage?.setAttributes(attributes, range: NSRange(location: 0, length: textView.textStorage?.length ?? 0))
        textView.delegate = self
        textView.wantsLayer = true
        textView.layer?.borderWidth = 1
        textView.layer?.borderColor = NSColor.systemBlue.cgColor
        hint.font = .systemFont(ofSize: 11)
        hint.textColor = .white
        hint.drawsBackground = true
        hint.backgroundColor = NSColor.black.withAlphaComponent(0.65)
        view.addSubview(textView)
        view.addSubview(hint)
        layout()
        view.window?.makeFirstResponder(textView)
        textView.selectAll(nil)
    }

    var isActive: Bool { !finished }

    var onColorKey: ((Int) -> Void)? {
        get { textView.onColorKey }
        set { textView.onColorKey = newValue }
    }

    /// 입력하던 글자까지 모두 새 색으로
    func setColor(_ new: NSColor) {
        guard !finished else { return }
        color = new
        let attributes = AnnotationRenderer.textAttributes(size: size, color: new)
        textView.insertionPointColor = new
        textView.textStorage?.addAttributes(attributes, range: NSRange(location: 0, length: textView.textStorage?.length ?? 0))
        textView.typingAttributes = attributes
        textView.needsDisplay = true
    }

    /// 입력 중인 내용을 확정하고 칸을 닫는다
    func commit() {
        guard !finished else { return }
        finished = true
        let text = textView.string
        textView.removeFromSuperview()
        hint.removeFromSuperview()
        let callback = onCommit
        onCommit = nil
        callback?(text, color)
    }

    private func cancel() {
        guard !finished else { return }
        textView.string = initial
        color = initialColor
        commit()
    }

    func textView(_ textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        switch selector {
        case #selector(NSResponder.insertNewline(_:)):
            if NSApp.currentEvent?.modifierFlags.contains(.shift) == true {
                textView.insertNewlineIgnoringFieldEditor(nil)
            } else {
                commit()
            }
            return true
        case #selector(NSResponder.cancelOperation(_:)):
            cancel()
            return true
        default:
            return false
        }
    }

    func textDidChange(_ notification: Notification) {
        layout()
    }

    /// 글자 수에 맞춰 칸을 키운다. 첫 줄 왼쪽 위는 그대로.
    private func layout() {
        guard let manager = textView.layoutManager, let container = textView.textContainer else { return }
        manager.ensureLayout(for: container)
        let used = manager.usedRect(for: container)
        let line = textView.typingAttributes[.paragraphStyle].flatMap { ($0 as? NSParagraphStyle)?.minimumLineHeight } ?? 24
        let size = NSSize(width: max(ceil(used.width) + 4, 40), height: max(ceil(used.height), line))
        textView.frame = NSRect(x: top.x, y: top.y - size.height, width: size.width, height: size.height)
        hint.sizeToFit()
        hint.setFrameOrigin(NSPoint(x: top.x, y: textView.frame.minY - hint.frame.height - 3))
    }
}
