import AppKit
import PolyMacL10n

extension Annotation {
    /// 글자 크기를 끌어 바꿀 수 있는 범위 (포인트)
    static let textSizes: ClosedRange<CGFloat> = 10...160

    /// 누른 점을 첫 줄의 세로 가운데로 — I자 커서가 가리키는 자리에 글자가 놓인다. 돌려주는 값은 첫 줄의 왼쪽 위.
    public static func textOrigin(click: CGPoint, fontSize: CGFloat, family: String? = nil) -> CGPoint {
        CGPoint(x: click.x, y: click.y + AnnotationRenderer.lineHeight(fontSize, family: family) / 2)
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
        result.apply(.size(size))
        let scaled = AnnotationRenderer.textBounds(result)
        let top = CGPoint(x: corner.isLeft ? anchor.x - scaled.width : anchor.x,
                          y: corner.isTop ? anchor.y + scaled.height : anchor.y)
        result.points = [top, top]
        return result
    }

    /// 번호 크기를 끌어 바꿀 수 있는 범위 (반지름, 포인트)
    static let numberRadii: ClosedRange<CGFloat> = 8...100
    /// 번호 동그라미와 고른 테두리 사이
    static let numberPadding: CGFloat = 3

    /// 번호의 모서리를 point로 끌었을 때. 가리키는 자리가 어긋나지 않게 가운데는 그대로 둔다.
    func numberResized(to point: CGPoint) -> Annotation {
        let radius = max(abs(point.x - points[0].x), abs(point.y - points[0].y)) - Self.numberPadding
        var result = self
        result.numberRadius = min(max(radius.rounded(), Self.numberRadii.lowerBound), Self.numberRadii.upperBound)
        return result
    }

    /// 모서리 넷을 끌어 크기를 바꾸는 표시 (가로세로 비율은 그대로)
    var resizesByCorner: Bool { tool == .text || tool == .number }

    /// 사각형·원·모자이크처럼 상자 모양인 표시
    public var isBox: Bool { tool == .rectangle || tool == .ellipse || tool == .mosaic }

    /// 상자의 handle 손잡이를 point로 끌었을 때. 손잡이가 붙은 변만 움직이고, 맞은편을 넘어가면 뒤집힌다.
    /// square: 모서리 손잡이로 사각형·원을 정사각형·정원으로 (⇧)
    func boxResized(from handle: AnnotationTextEditor.BoxHandle, to point: CGPoint, square: Bool = false) -> Annotation {
        let box = rect
        var point = point
        if square, tool != .mosaic, handle.isCorner {
            let anchor = CGPoint(x: handle.movesLeft ? box.maxX : box.minX, y: handle.movesBottom ? box.maxY : box.minY)
            point = Self.squared(from: anchor, to: point)
        }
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
/// 글자(놓을 자리 미리 보기, 고쳐 쓰기)와 번호·상자(사각형·원·모자이크)는 크기도 바꾼다.
/// 사각형·원은 테두리를, 화살표·펜은 선을, 모자이크·번호는 안쪽을 눌러 고른다.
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

        var isCorner: Bool { (movesLeft || movesRight) && (movesTop || movesBottom) }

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
        /// 화살표의 끝: 0 시작, 1 화살촉
        case moveEnd(Annotation, Int)
    }

    private weak var view: NSView?
    private let get: () -> [Annotation]
    private let set: ([Annotation]) -> Void
    private let toView: (CGPoint) -> NSPoint
    private let zoom: () -> CGFloat

    public private(set) var selected: Int? { didSet { onTextTarget?(textTarget) } }
    private var grab: Grab?
    private var moved = false
    private var history: [[Annotation]] = []
    private var input: AnnotationTextInput?
    private var hover: (point: CGPoint, color: NSColor, style: AnnotationTextStyle)?
    /// 글자 입력 중 ⌘1~8 (0부터) — 숫자만 누르면 글자로 들어가므로 ⌘와 함께
    public var onColorKey: ((Int) -> Void)?
    /// 글자 입력 중 꾸밈 단축키 (⌘B 등). 처리했으면 true
    public var onTextKey: ((NSEvent) -> Bool)?
    /// 입력 중이거나 고른 글자의 모양이 바뀔 때마다 (없으면 nil)
    public var onTextTarget: ((AnnotationTextStyle?) -> Void)?

    private var textTarget: AnnotationTextStyle? {
        if let input, input.isActive { return input.style }
        guard let a = selectedAnnotation, a.tool == .text else { return nil }
        return a.textStyle
    }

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
        guard a.color != color || !a.spans.isEmpty else { return true }
        willChange()
        var annotations = get()
        annotations[selected].recolor(color)
        set(annotations)
        view?.needsDisplay = true
        return true
    }

    /// 입력 중이면 고른 글자에, 이미 넣은 글자를 골랐으면 그 전체에 적용한다.
    public func applyText(_ change: AnnotationTextChange) -> AnnotationTextTarget {
        if let input, input.isActive {
            return input.apply(change)
        }
        guard let selected, selectedAnnotation?.tool == .text else { return .none }
        willChange()
        var annotations = get()
        annotations[selected].apply(change)
        set(annotations)
        onTextTarget?(textTarget)
        view?.needsDisplay = true
        return .whole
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

    /// tool 도구를 들고 있을 때 고를 수 있는 표시인지: 도구 없음 = 전부, 글자 도구 = 글자, 사각형·원·모자이크·번호 도구 = 같은 종류
    static func editable(_ annotation: Annotation, with tool: AnnotationTool?) -> Bool {
        switch tool {
        case nil: return true
        case .text?, .rectangle?, .ellipse?, .mosaic?, .number?: return annotation.tool == tool
        default: return false
        }
    }

    /// 맨 위에 있는 표시부터. 사각형·원은 테두리 근처, 화살표·펜은 선 근처, 모자이크·번호는 안쪽, 글자는 글자 영역.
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
            case .ellipse:
                let band = a.lineWidth / 2 + tolerance
                return Self.ellipse(a.rect.insetBy(dx: -band, dy: -band), contains: point) && !Self.ellipse(a.rect.insetBy(dx: band, dy: band), contains: point)
            case .mosaic:
                return a.rect.contains(point)
            case .arrow, .pen:
                return a.distanceToLine(point) <= a.lineWidth / 2 + tolerance
            case .number:
                return hypot(point.x - a.points[0].x, point.y - a.points[0].y) <= a.numberRadius + 2
            }
        }
    }

    /// 너무 납작해 안쪽이 없는 타원(null·빈 영역)이면 false
    private static func ellipse(_ box: CGRect, contains point: CGPoint) -> Bool {
        guard !box.isNull, box.width > 0, box.height > 0 else { return false }
        let x = (point.x - box.midX) / (box.width / 2), y = (point.y - box.midY) / (box.height / 2)
        return x * x + y * y <= 1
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

    /// 고른 화살표에서 point에 있는 끝 (0 시작, 1 화살촉). 짧아서 겹치면 가까운 쪽.
    private func arrowEnd(at point: CGPoint) -> Int? {
        guard let a = selectedAnnotation, a.tool == .arrow else { return nil }
        let distances = a.points.prefix(2).map { hypot(point.x - $0.x, point.y - $0.y) }
        guard let nearest = distances.min(), nearest <= handleSize else { return nil }
        return distances.lastIndex(of: nearest)
    }

    public func cursor(at point: CGPoint, tool: AnnotationTool? = nil) -> NSCursor? {
        if case .some = grab { return .closedHand }
        if arrowEnd(at: point) != nil { return .openHand }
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
        if let box = selectedBox, selectedAnnotation?.resizesByCorner == true, let corner = Self.corner(of: box, at: point, tolerance: handleSize) {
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
    public func updateHover(at point: CGPoint?, color: NSColor, style: AnnotationTextStyle = AnnotationTextStyle()) {
        let next = point.flatMap { Self.hitText(get(), at: $0) == nil ? (point: $0, color: color, style: style) : nil }
        guard next != nil || hover != nil else { return }
        hover = next
        view?.needsDisplay = true
    }

    // MARK: - 마우스 · 키

    /// tool: 지금 들고 있는 도구 — 그 도구로 고칠 수 있는 표시만 잡는다 (editable)
    public func press(at point: CGPoint, clickCount: Int, tool: AnnotationTool? = nil) -> Press {
        hover = nil
        if tool == nil || tool == .arrow, let end = arrowEnd(at: point), let a = selectedAnnotation {
            begin(.moveEnd(a, end))
            return .grabbed
        }
        if let a = selectedAnnotation, let selected, Self.editable(a, with: tool) {
            if let handle = boxHandle(at: point) {
                begin(.resizeBox(get()[selected], handle))
                return .grabbed
            }
            if a.resizesByCorner, let box = selectedBox, let corner = Self.corner(of: box, at: point, tolerance: handleSize) {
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

    /// square: ⇧를 누른 채 끌 때 (사각형·원의 가로세로를 같게)
    public func dragged(to point: CGPoint, square: Bool = false) {
        guard let selected, let grab else { return }
        var annotations = get()
        guard annotations.indices.contains(selected) else { return }
        switch grab {
        case .move(var start, let from):
            start.offset(dx: point.x - from.x, dy: point.y - from.y)
            annotations[selected] = start
        case .resize(let start, let corner):
            annotations[selected] = start.tool == .number ? start.numberResized(to: point) : start.textResized(from: corner, to: point)
        case .resizeBox(let start, let handle):
            annotations[selected] = start.boxResized(from: handle, to: point, square: square)
        case .moveEnd(var start, let end):
            start.points[end] = point
            annotations[selected] = start
        }
        moved = true
        set(annotations)
        if case .resize = grab { onTextTarget?(textTarget) } // 크기 표시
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

    private static func newText(at click: CGPoint, color: NSColor, style: AnnotationTextStyle) -> Annotation {
        var a = Annotation(tool: .text, start: Annotation.textOrigin(click: click, fontSize: style.size, family: style.family), color: color)
        a.fontSize = style.size
        a.fontFamily = style.family
        return a
    }

    /// click 자리에 새 글자. 확정하면 골라 둔 상태가 되어 바로 옮기거나 크기를 바꿀 수 있다.
    public func beginText(at click: CGPoint, color: NSColor, style: AnnotationTextStyle = AnnotationTextStyle()) {
        openInput(Self.newText(at: click, color: color, style: style), typing: style) { [weak self] a in
            guard let self, a.isMeaningful else { return }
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
        openInput(original) { [weak self] edited in
            guard let self else { return }
            guard !edited.sameText(as: original) else {
                self.set(before)
                self.selected = index
                return
            }
            self.history.append(before)
            guard edited.isMeaningful else { return }
            var current = self.get()
            current.insert(edited, at: min(index, current.count))
            self.set(current)
            self.selected = index
        }
    }

    /// typing: 빈 칸에서 처음 쓰는 글자의 볼드·취소선
    private func openInput(_ mark: Annotation, typing: AnnotationTextStyle? = nil, onCommit: @escaping (Annotation) -> Void) {
        guard let view else { return }
        let input = AnnotationTextInput(in: view, at: toView(mark.points[0]), mark: mark, zoom: zoom(), typing: typing) { [weak self] result in
            guard let self else { return }
            self.input = nil
            onCommit(result)
            self.onTextTarget?(self.textTarget)
            self.view?.window?.makeFirstResponder(self.view)
            self.view?.needsDisplay = true
        }
        input.onColorKey = { [weak self] in self?.onColorKey?($0) }
        input.onTextKey = { [weak self] in self?.onTextKey?($0) ?? false }
        input.onStyle = { [weak self] in
            guard let self else { return }
            self.onTextTarget?(self.textTarget)
        }
        self.input = input
        onTextTarget?(textTarget)
    }

    // MARK: - 그리기

    /// 표시 좌표 그대로인 ctx에 고른 표시의 테두리와 손잡이, 놓일 자리 미리 보기를 그린다
    public func draw(in ctx: CGContext) {
        if let hover {
            var ghost = Self.newText(at: hover.point, color: hover.color.withAlphaComponent(0.55), style: hover.style)
            ghost.text = L("글자", "Text")
            AnnotationRenderer.draw([ghost], in: ctx)
        }
        guard let box = selectedBox, let annotation = selectedAnnotation else { return }
        let width = 1 / zoom(), size = handleSize
        ctx.saveGState()
        ctx.setLineWidth(width)
        ctx.setStrokeColor(NSColor.systemBlue.cgColor)
        ctx.setLineDash(phase: 0, lengths: [4 * width, 3 * width])
        if annotation.tool != .arrow { ctx.stroke(box) } // 화살표는 양 끝의 손잡이만
        ctx.setLineDash(phase: 0, lengths: [])
        let points: [CGPoint]
        if annotation.isBox {
            points = BoxHandle.allCases.map { $0.point(in: box) }
        } else if annotation.resizesByCorner {
            points = Corner.allCases.map { CGPoint(x: $0.isLeft ? box.minX : box.maxX, y: $0.isTop ? box.maxY : box.minY) }
        } else if annotation.tool == .arrow {
            points = Array(annotation.points.prefix(2))
        } else {
            points = [] // 펜은 크기를 바꾸지 않는다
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

/// 색·꾸밈 단축키를 도구 막대로 넘기는 입력 칸. 붙여넣는 글은 꾸밈 없이 글자만 받는다.
private final class StyledInputTextView: NSTextView {
    var onColorKey: ((Int) -> Void)?
    var onTextKey: ((NSEvent) -> Bool)?

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard window?.firstResponder === self else { return super.performKeyEquivalent(with: event) }
        if event.modifierFlags.intersection([.command, .shift, .option, .control]) == .command,
           let key = event.latinKey, let n = Int(key), (1...AnnotationToolbar.palette.count).contains(n) {
            onColorKey?(n - 1)
            return true
        }
        return onTextKey?(event) == true || super.performKeyEquivalent(with: event)
    }

    override func paste(_ sender: Any?) { pasteAsPlainText(sender) }
}

/// 글자 도구의 입력 칸 — 놓일 자리에 마지막 모양 그대로 보여 준다. ↩ 확정, ⇧↩ 줄바꿈, Esc 취소, 다른 곳을 누르면 확정.
/// 꾸밈은 고른 글자에만 적용한다. 고른 글자가 없으면 볼드·취소선은 이어서 쓰는 글자에, 색·크기·글꼴은 전체에.
@MainActor
final class AnnotationTextInput: NSObject, NSTextViewDelegate {
    private let textView: StyledInputTextView
    private let hint: TypingHint
    private let layoutParts: AnnotationTextLayout
    private let original: Annotation
    /// 글꼴·크기·바탕색. 글자와 꾸밈은 textView에 있다 (current)
    private var base: Annotation
    private let zoom: CGFloat
    private var onCommit: ((Annotation) -> Void)?
    private var finished = false
    private let top: NSPoint
    /// 꾸밈이 바뀌었거나 커서가 움직였을 때
    var onStyle: (() -> Void)?

    /// point: view 좌표의 첫 줄 왼쪽 위, zoom: 화면에 보이는 배율(핀 확대 등)
    init(in view: NSView, at point: NSPoint, mark: Annotation, zoom: CGFloat, typing: AnnotationTextStyle? = nil, onCommit: @escaping (Annotation) -> Void) {
        original = mark
        base = mark
        self.zoom = zoom
        top = point
        self.onCommit = onCommit
        layoutParts = AnnotationTextLayout(AnnotationRenderer.attributedText(mark, zoom: zoom))
        textView = StyledInputTextView(frame: NSRect(x: point.x, y: point.y - 24, width: 40, height: 24), textContainer: layoutParts.container)
        hint = TypingHint()
        super.init()
        textView.drawsBackground = false
        textView.textContainerInset = .zero
        textView.textContainer?.widthTracksTextView = false
        textView.textContainer?.containerSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        // 고른 글자도 제 색으로 보이게 바탕만 바꾼다
        textView.selectedTextAttributes = [.backgroundColor: NSColor.selectedTextBackgroundColor.withAlphaComponent(0.55)]
        textView.isHorizontallyResizable = true
        textView.isVerticallyResizable = true
        textView.isRichText = true // 일부만 꾸밀 수 있게
        textView.importsGraphics = false
        textView.usesFontPanel = false
        textView.allowsUndo = true
        textView.insertionPointColor = mark.color
        if mark.textRuns.isEmpty {
            textView.typingAttributes = attributes(Look(bold: typing?.bold ?? false, strikethrough: typing?.strikethrough ?? false,
                                                        color: mark.color, size: mark.fontSize, family: mark.fontFamily ?? ""))
        }
        textView.delegate = self
        textView.wantsLayer = true
        textView.layer?.borderWidth = 1
        textView.layer?.borderColor = NSColor.systemBlue.cgColor
        view.addSubview(textView)
        view.addSubview(hint)
        layout()
        view.window?.makeFirstResponder(textView)
        if !textView.string.isEmpty { textView.selectAll(nil) }
    }

    var isActive: Bool { !finished }

    var onColorKey: ((Int) -> Void)? {
        get { textView.onColorKey }
        set { textView.onColorKey = newValue }
    }

    var onTextKey: ((NSEvent) -> Bool)? {
        get { textView.onTextKey }
        set { textView.onTextKey = newValue }
    }

    private struct Look {
        var bold: Bool, strikethrough: Bool, color: NSColor, size: CGFloat, family: String
    }

    private func attributes(_ look: Look) -> [NSAttributedString.Key: Any] {
        AnnotationRenderer.textAttributes(size: look.size, zoom: zoom, color: look.color, family: look.family, bold: look.bold, strikethrough: look.strikethrough)
    }

    private func look(_ attributes: [NSAttributedString.Key: Any]) -> Look {
        Look(bold: attributes[.polymacBold] as? Bool == true, strikethrough: (attributes[.strikethroughStyle] as? Int ?? 0) != 0,
             color: attributes[.foregroundColor] as? NSColor ?? base.color, size: attributes[.polymacSize] as? CGFloat ?? base.fontSize,
             family: attributes[.polymacFamily] as? String ?? base.fontFamily ?? "")
    }

    /// 지금 칸에 있는 글자와 꾸밈
    private var current: Annotation {
        var mark = base
        mark.text = textView.string
        mark.spans = []
        guard let storage = textView.textStorage else { return mark }
        var runs: [AnnotationTextSpan] = []
        storage.enumerateAttributes(in: NSRange(location: 0, length: storage.length)) { attributes, range, _ in
            let look = look(attributes)
            runs.append(AnnotationTextSpan(range: range, bold: look.bold, strikethrough: look.strikethrough,
                                           color: look.color == base.color ? nil : look.color,
                                           size: look.size == base.fontSize ? nil : look.size,
                                           family: look.family == base.fontFamily ?? "" ? nil : look.family))
        }
        mark.textRuns = runs
        return mark
    }

    private var selection: NSRange { textView.selectedRange() }

    /// 고른 글자가 전체가 아니라 일부인지
    private var selectsPart: Bool { selection.length > 0 && selection.length < (textView.string as NSString).length }

    /// 고른 글자(없으면 이어서 쓸 글자)의 모양. 크기·글꼴이 섞여 있으면 첫 글자의 것.
    var style: AnnotationTextStyle {
        var style = AnnotationTextStyle(), first = look(textView.typingAttributes)
        if selection.length > 0, let storage = textView.textStorage {
            first = look(storage.attributes(at: selection.location, effectiveRange: nil))
            storage.enumerateAttributes(in: selection) { attributes, _, _ in
                let look = look(attributes)
                first.bold = first.bold && look.bold
                first.strikethrough = first.strikethrough && look.strikethrough
            }
        }
        style.bold = first.bold
        style.strikethrough = first.strikethrough
        style.size = first.size
        style.family = first.family.isEmpty ? nil : first.family
        return style
    }

    /// 바뀐 꾸밈을 칸에 그대로 옮긴다. 글자와 고른 범위는 그대로 둔다.
    private func show(_ mark: Annotation, typing: Look) {
        guard let storage = textView.textStorage else { return }
        base.fontSize = mark.fontSize
        base.fontFamily = mark.fontFamily
        base.color = mark.color
        let styled = AnnotationRenderer.attributedText(mark, zoom: zoom)
        storage.beginEditing()
        styled.enumerateAttributes(in: NSRange(location: 0, length: styled.length)) { attributes, range, _ in
            storage.setAttributes(attributes, range: range)
        }
        storage.endEditing()
        textView.typingAttributes = attributes(typing)
        textView.insertionPointColor = mark.color
        layout()
        textView.needsDisplay = true
        onStyle?()
    }

    /// 고른 글자가 일부면 그 글자만, 아니면 전체의 색
    func setColor(_ new: NSColor) {
        guard !finished else { return }
        var mark = current, typing = look(textView.typingAttributes)
        typing.color = new
        if selectsPart {
            let baseColor = mark.color
            mark.updateRuns(in: selection) { $0.color = new == baseColor ? nil : new }
        } else {
            if selection.length > 0 { mark.updateRuns(in: selection) { $0.color = nil } }
            mark.recolor(new)
        }
        show(mark, typing: typing)
    }

    func apply(_ change: AnnotationTextChange) -> AnnotationTextTarget {
        guard !finished else { return .none }
        var mark = current, typing = look(textView.typingAttributes)
        let now = style, part = selectsPart, range = selection
        switch change {
        case .bold:
            mark.updateRuns(in: range) { $0.bold = !now.bold }
            typing.bold = !now.bold
        case .strikethrough:
            mark.updateRuns(in: range) { $0.strikethrough = !now.strikethrough }
            typing.strikethrough = !now.strikethrough
        case .size(let value):
            let size = AnnotationTextStyle.clamped(value)
            if part {
                let baseSize = mark.fontSize
                mark.updateRuns(in: range) { $0.size = size == baseSize ? nil : size }
            } else if range.length > 0 {
                mark.updateRuns(in: range) { $0.size = nil }
                mark.fontSize = size
            } else {
                // 커서 자리 글자가 고른 크기가 되도록 전체를 같은 비율로
                mark.apply(.size((mark.fontSize * size / typing.size).rounded()))
            }
            typing.size = size
        case .family(let family):
            if part {
                let baseFamily = mark.fontFamily ?? ""
                mark.updateRuns(in: range) { $0.family = (family ?? "") == baseFamily ? nil : family ?? "" }
            } else {
                mark.apply(change)
            }
            typing.family = family ?? ""
        }
        show(mark, typing: typing)
        return part ? .part : .whole
    }

    /// 입력 중인 내용을 확정하고 칸을 닫는다
    func commit() { close(with: current) }

    private func cancel() { close(with: original) }

    private func close(with result: Annotation) {
        guard !finished else { return }
        finished = true
        textView.removeFromSuperview()
        hint.removeFromSuperview()
        let callback = onCommit
        onCommit = nil
        callback?(result)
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
        // 큰 글자를 쓰거나 지우면 그 줄의 높이가 달라진다
        if let storage = textView.textStorage { AnnotationRenderer.fitLineHeights(storage, zoom: zoom) }
        layout()
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        if !finished { onStyle?() }
    }

    /// 글자 수에 맞춰 칸을 키운다. 첫 줄 왼쪽 위는 그대로.
    private func layout() {
        guard let manager = textView.layoutManager, let container = textView.textContainer else { return }
        manager.ensureLayout(for: container)
        let used = manager.usedRect(for: container)
        let look = look(textView.typingAttributes)
        let line = textView.string.isEmpty ? AnnotationRenderer.lineHeight(look.size * zoom, family: look.family) : 0
        let size = NSSize(width: max(ceil(used.width) + 4, 40), height: max(ceil(used.height), line))
        textView.frame = NSRect(x: top.x, y: top.y - size.height, width: size.width, height: size.height)
        placeHint()
    }

    /// 입력 칸 아래에. 화면 밖으로 나가거나 도구 막대를 가리면 위에.
    private func placeHint() {
        guard let view = textView.superview else { return }
        let size = hint.frame.size, gap: CGFloat = 8
        let x = max(min(top.x, view.bounds.maxX - size.width - 8), min(8, top.x))
        let below = NSRect(x: x, y: textView.frame.minY - gap - size.height, width: size.width, height: size.height)
        let covers = view.subviews.contains { $0 !== textView && $0 !== hint && $0.frame.intersects(below) }
        hint.setFrameOrigin(below.minY < 4 || covers ? NSPoint(x: x, y: textView.frame.maxY + gap) : below.origin)
    }
}

/// 입력 칸 아래의 안내
private final class TypingHint: NSView {
    init() {
        super.init(frame: .zero)
        let keys = NSTextField(labelWithString: L("↩ 완료    ⇧↩ 줄바꿈    Esc 취소", "↩ done    ⇧↩ new line    Esc cancel"))
        keys.font = .systemFont(ofSize: 15, weight: .semibold)
        keys.textColor = .white
        let tip = NSTextField(labelWithString: L("글자 일부를 드래그해 고르면 그 부분만 꾸밀 수 있습니다", "Drag over part of the text to style only that part"))
        tip.font = .systemFont(ofSize: 14)
        tip.textColor = NSColor.white.withAlphaComponent(0.85)
        let stack = NSStackView(views: [keys, tip])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 4
        stack.edgeInsets = NSEdgeInsets(top: 9, left: 12, bottom: 9, right: 12)
        addSubview(stack)
        // 세로로 쌓으면 오른쪽 여백(edgeInsets)이 지켜지지 않는다
        tip.trailingAnchor.constraint(lessThanOrEqualTo: stack.trailingAnchor, constant: -12).isActive = true
        keys.trailingAnchor.constraint(lessThanOrEqualTo: stack.trailingAnchor, constant: -12).isActive = true
        stack.setFrameSize(stack.fittingSize)
        setFrameSize(stack.frame.size)
        wantsLayer = true
        layer?.cornerRadius = 9
        layer?.backgroundColor = NSColor.black.withAlphaComponent(0.8).cgColor
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// 안내는 클릭을 가로채지 않는다
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
