import AppKit
import PolyMacL10n
import Testing
@testable import PolyMacCore

/// 캡처 편집 화면을 실제 키·마우스 이벤트로 움직여 본다
@MainActor
private final class Capture {
    let view: SelectionView
    let window: NSWindow
    var finished = false
    var outcome: SelectionView.Outcome?

    /// 실제 설정을 건드리지 않게 따로 쓰는 저장소
    let defaults: UserDefaults

    init(defaults: UserDefaults? = nil) throws {
        _ = NSApplication.shared
        self.defaults = try defaults ?? #require(UserDefaults(suiteName: "polymac-test-\(UUID().uuidString)"))
        let ctx = try #require(CGContext(data: nil, width: 1200, height: 800, bitsPerComponent: 8, bytesPerRow: 0,
                                         space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        ctx.setFillColor(NSColor.lightGray.cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: 1200, height: 800))
        let image = try #require(ctx.makeImage())
        let frame = NSRect(x: 0, y: 0, width: 1200, height: 800)
        view = SelectionView(frame: frame, image: image, scale: 1, editing: true, windowRects: [], defaults: self.defaults)
        window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = view
        view.onFinish = { [unowned self] in finished = true; outcome = $0 }
        drag(from: NSPoint(x: 300, y: 200), to: NSPoint(x: 900, y: 600)) // 영역 고르기
    }

    var toolbar: AnnotationToolbar { view.subviews.compactMap { $0 as? AnnotationToolbar }.first! }
    var input: NSTextView? { view.subviews.compactMap { $0 as? NSTextView }.first }

    func mouse(_ type: NSEvent.EventType, _ p: NSPoint, _ flags: NSEvent.ModifierFlags = []) -> NSEvent {
        NSEvent.mouseEvent(with: type, location: p, modifierFlags: flags, timestamp: 0, windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
    }

    func click(_ p: NSPoint) {
        view.mouseDown(with: mouse(.leftMouseDown, p))
        view.mouseUp(with: mouse(.leftMouseUp, p))
    }

    func drag(from a: NSPoint, to b: NSPoint, _ flags: NSEvent.ModifierFlags = []) {
        view.mouseDown(with: mouse(.leftMouseDown, a, flags))
        view.mouseDragged(with: mouse(.leftMouseDragged, b, flags))
        view.mouseUp(with: mouse(.leftMouseUp, b, flags))
    }

    func event(_ characters: String, _ code: UInt16, _ flags: NSEvent.ModifierFlags = []) -> NSEvent {
        NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: window.windowNumber, context: nil,
                         characters: characters, charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code)!
    }

    func key(_ characters: String, _ code: UInt16, _ flags: NSEvent.ModifierFlags = []) { view.keyDown(with: event(characters, code, flags)) }
    func escape() { key("\u{1b}", 53) }

    /// 복사로 끝내고 그린 표시를 돌려받는다
    func finish() -> [Annotation] {
        key("c", 8, .command)
        return outcome?.annotations ?? []
    }
}

@MainActor @Test(arguments: [("r", UInt16(15), AnnotationTool.rectangle), ("o", 31, .ellipse), ("c", 8, .arrow), ("p", 35, .pen)])
func escapeTurnsOffToolBeforeClosing(key: String, code: UInt16, tool: AnnotationTool) throws {
    let capture = try Capture()
    capture.key(key, code)
    #expect(capture.toolbar.selectedTool == tool)
    capture.escape()
    #expect(capture.toolbar.selectedTool == nil)
    #expect(!capture.finished)
    capture.escape()
    #expect(capture.finished)
    #expect(capture.outcome == nil)
}

@MainActor @Test func escapeKeepsDrawnMarksAndDropsHalfDrawnOne() throws {
    let capture = try Capture()
    capture.key("c", 8)
    capture.drag(from: NSPoint(x: 400, y: 300), to: NSPoint(x: 600, y: 400))
    capture.view.mouseDown(with: capture.mouse(.leftMouseDown, NSPoint(x: 400, y: 500)))
    capture.view.mouseDragged(with: capture.mouse(.leftMouseDragged, NSPoint(x: 700, y: 500)))
    capture.escape()
    capture.view.mouseUp(with: capture.mouse(.leftMouseUp, NSPoint(x: 700, y: 500)))
    #expect(!capture.finished)
    #expect(capture.finish().count == 1)
}

@MainActor @Test func colorChangesTheMarkJustDrawn() throws {
    for (key, code) in [("r", UInt16(15)), ("c", 8)] {
        let capture = try Capture()
        capture.key(key, code)
        capture.drag(from: NSPoint(x: 400, y: 300), to: NSPoint(x: 600, y: 400))
        capture.key("5", 23)
        capture.drag(from: NSPoint(x: 400, y: 450), to: NSPoint(x: 600, y: 550))
        let marks = capture.finish()
        #expect(marks.map(\.color) == [.systemBlue, .systemBlue]) // 다음에 그리는 것도 그 색
    }
}

@MainActor @Test func olderArrowIsPickedWithoutToolAndRecolored() throws {
    let capture = try Capture()
    capture.key("c", 8)
    capture.drag(from: NSPoint(x: 400, y: 300), to: NSPoint(x: 600, y: 300))
    capture.drag(from: NSPoint(x: 400, y: 500), to: NSPoint(x: 600, y: 500))
    capture.escape()
    capture.click(NSPoint(x: 500, y: 302))
    capture.key("4", 21)
    #expect(capture.toolbar.selectedTool == nil) // 색만 바뀌고 도구는 켜지지 않는다
    capture.key("z", 6, .command)
    capture.click(NSPoint(x: 500, y: 302))
    capture.key("6", 22)
    #expect(capture.finish().map(\.color) == [.systemPurple, .systemRed])
}

@MainActor @Test func colorChangesWhileTyping() throws {
    let capture = try Capture()
    capture.key("e", 14)
    capture.click(NSPoint(x: 400, y: 400))
    let input = try #require(capture.input)
    input.insertText("메모", replacementRange: NSRange(location: 0, length: 0))
    capture.toolbar.selectColor(4)
    #expect(capture.input === input) // 입력이 끊기지 않는다
    #expect(input.string == "메모")
    #expect(input.textStorage?.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor == .systemBlue)
    #expect(input.performKeyEquivalent(with: capture.event("4", 21, .command)))
    input.insertText("장", replacementRange: NSRange(location: 2, length: 0))
    #expect(input.textStorage?.attribute(.foregroundColor, at: 2, effectiveRange: nil) as? NSColor == .systemGreen)
    let marks = capture.finish()
    #expect(marks.map(\.text) == ["메모장"])
    #expect(marks.map(\.color) == [.systemGreen])
}

@MainActor private extension Capture {
    /// 글자 도구로 text를 입력하는 중인 상태
    func type(_ text: String) throws -> NSTextView {
        key("e", 14)
        click(NSPoint(x: 400, y: 400))
        let input = try #require(self.input)
        input.insertText(text, replacementRange: NSRange(location: 0, length: 0))
        return input
    }
}

@MainActor @Test func stylesApplyOnlyToSelectedText() throws {
    let capture = try Capture()
    let input = try capture.type("보통 굵게 취소 파랑")
    input.setSelectedRange(NSRange(location: 3, length: 2))
    #expect(input.performKeyEquivalent(with: capture.event("b", 11, .command)))
    #expect(input.selectedRange() == NSRange(location: 3, length: 2)) // 이어서 다른 꾸밈도 줄 수 있게
    input.setSelectedRange(NSRange(location: 6, length: 2))
    #expect(input.performKeyEquivalent(with: capture.event("x", 7, [.command, .shift])))
    input.setSelectedRange(NSRange(location: 9, length: 2))
    capture.toolbar.selectColor(4)
    let mark = try #require(capture.finish().first)
    #expect(mark.text == "보통 굵게 취소 파랑")
    #expect(mark.color == .systemRed)
    #expect(mark.spans == [
        AnnotationTextSpan(range: NSRange(location: 3, length: 2), bold: true),
        AnnotationTextSpan(range: NSRange(location: 6, length: 2), strikethrough: true),
        AnnotationTextSpan(range: NSRange(location: 9, length: 2), color: .systemBlue),
    ])
}

@MainActor @Test func boldWithoutSelectionAppliesToWhatIsTypedNext() throws {
    let capture = try Capture()
    let input = try capture.type("가나")
    _ = input.performKeyEquivalent(with: capture.event("b", 11, .command))
    input.insertText("다라", replacementRange: NSRange(location: 2, length: 0))
    _ = input.performKeyEquivalent(with: capture.event("b", 11, .command))
    input.insertText("마", replacementRange: NSRange(location: 4, length: 0))
    #expect(capture.finish().first?.spans == [AnnotationTextSpan(range: NSRange(location: 2, length: 2), bold: true)])
}

@MainActor @Test func sizeAndFontApplyToWholeTextAndAreRemembered() throws {
    let capture = try Capture()
    let input = try capture.type("크게")
    for _ in 0..<5 { _ = input.performKeyEquivalent(with: capture.event("=", 24, .command)) }
    #expect(capture.toolbar.onTextChange?(.family("Helvetica")) == .whole)
    let mark = try #require(capture.finish().first)
    #expect(mark.fontSize == 30)
    #expect(mark.fontFamily == "Helvetica")
    #expect(mark.spans.isEmpty)
    let next = try Capture(defaults: capture.defaults)
    _ = try next.type("다음")
    #expect(next.finish().first?.fontSize == 30)
}

@MainActor @Test func placedTextIsStyledAsAWholeAndUndone() throws {
    let capture = try Capture()
    _ = try capture.type("메모")
    capture.click(NSPoint(x: 800, y: 550)) // 확정 → 골라진 상태
    capture.key("b", 11, .command)
    capture.key("=", 24, .command)
    capture.key("z", 6, .command)
    let mark = try #require(capture.finish().first)
    #expect(mark.fontSize == 20)
    #expect(mark.spans == [AnnotationTextSpan(range: NSRange(location: 0, length: 2), bold: true)])
}

@MainActor @Test func textRowShowsOnlyForText() throws {
    let capture = try Capture()
    let short = capture.toolbar.frame.height
    capture.key("e", 14)
    #expect(capture.toolbar.frame.height > short + 20)
    capture.key("r", 15)
    #expect(capture.toolbar.frame.height == short)
}

@MainActor @Test func recolorKeepsPartialColorsUnlessNothingElseIsLeft() {
    var mark = Annotation(tool: .text, start: .zero, color: .systemRed)
    mark.text = "가나다"
    mark.updateRuns(in: NSRange(location: 1, length: 1)) { $0.color = .systemBlue }
    mark.recolor(.systemGreen)
    #expect(mark.color == .systemGreen)
    #expect(mark.spans == [AnnotationTextSpan(range: NSRange(location: 1, length: 1), color: .systemBlue)])
    mark.updateRuns(in: NSRange(location: 0, length: 3)) { $0.color = .systemBlue }
    mark.recolor(.systemOrange)
    #expect(mark.spans.isEmpty)
}

@MainActor @Test func koreanFontsComeFirstInKorean() {
    let (main, others) = L10n.$override.withValue(.ko) { AnnotationFonts.families() }
    #expect(main.contains("Apple SD Gothic Neo"))
    #expect(!main.contains("Helvetica"))
    #expect(others.contains("Helvetica"))
}

@MainActor @Test func sizeAndFontApplyToSelectedPart() throws {
    let capture = try Capture()
    let input = try capture.type("작게 크게 명조")
    input.setSelectedRange(NSRange(location: 3, length: 2))
    for _ in 0..<10 { _ = input.performKeyEquivalent(with: capture.event("=", 24, .command)) }
    input.setSelectedRange(NSRange(location: 6, length: 2))
    #expect(capture.toolbar.onTextChange?(.family("AppleMyungjo")) == .part)
    #expect(input.string == "작게 크게 명조")
    let typed = input.frame.size
    let mark = try #require(capture.finish().first)
    #expect(mark.fontSize == 20)
    #expect(mark.fontFamily == nil)
    #expect(mark.spans == [
        AnnotationTextSpan(range: NSRange(location: 3, length: 2), size: 40),
        AnnotationTextSpan(range: NSRange(location: 6, length: 2), family: "AppleMyungjo"),
    ])
    let box = AnnotationRenderer.textBounds(mark)
    #expect(abs(box.height - AnnotationRenderer.lineHeight(40)) <= 2) // 줄은 가장 큰 글자에 맞는다
    #expect(abs(typed.height - box.height) <= 1)
    // 일부만 키운 것은 다음 글자에 남기지 않는다
    let next = try Capture(defaults: capture.defaults)
    _ = try next.type("다음")
    #expect(next.finish().first?.fontSize == 20)
    // 전체 크기를 바꾸면 같은 비율로
    var scaled = mark
    scaled.apply(.size(40))
    #expect(scaled.spans.first?.size == 80)
}

@MainActor @Test func outlineFollowsPerceivedBrightness() {
    #expect(OutlinedLayoutManager.outline(for: .systemRed).whiteComponent == 1)
    #expect(OutlinedLayoutManager.outline(for: .systemBlue).whiteComponent == 1)
    #expect(OutlinedLayoutManager.outline(for: .systemYellow).whiteComponent == 0)
    #expect(OutlinedLayoutManager.outline(for: .white).whiteComponent == 0)
}

@MainActor @Test func boldUsesAHeavierFaceWhenTheFontHasOne() {
    #expect(AnnotationRenderer.textFont(20, family: "Helvetica", bold: true).fontName == "Helvetica-Bold")
    #expect(AnnotationRenderer.textFont(20, family: "AppleMyungjo", bold: true).familyName == "AppleMyungjo") // 굵은 모양이 없으면 그리면서 굵게
}

@MainActor @Test func ellipseIsDrawnResizedAndRecolored() throws {
    let capture = try Capture()
    capture.key("o", 31)
    capture.drag(from: NSPoint(x: 400, y: 300), to: NSPoint(x: 500, y: 360))
    capture.drag(from: NSPoint(x: 500, y: 360), to: NSPoint(x: 520, y: 400)) // 방금 그린 것이 골라져 있어 손잡이가 잡힌다
    capture.key("5", 23)
    let marks = capture.finish()
    #expect(marks.count == 1)
    #expect(marks.first?.tool == .ellipse)
    #expect(marks.first?.rect == CGRect(x: 100, y: 100, width: 120, height: 100))
    #expect(marks.first?.color == .systemBlue)
}

@MainActor @Test(arguments: [("r", UInt16(15)), ("o", 31)])
func shiftKeepsSidesEqual(key: String, code: UInt16) throws {
    let capture = try Capture()
    capture.key(key, code)
    capture.drag(from: NSPoint(x: 400, y: 300), to: NSPoint(x: 480, y: 330), .shift)
    capture.escape()
    capture.key(key, code)
    capture.drag(from: NSPoint(x: 600, y: 560), to: NSPoint(x: 800, y: 580), .shift) // 위로 40밖에 없으니 영역 안에서 멈춘다
    let marks = capture.finish()
    #expect(marks.map(\.rect.size) == [CGSize(width: 80, height: 80), CGSize(width: 40, height: 40)])
}

@MainActor @Test func numberIsResizedAroundItsCenterAndNextOneMatches() throws {
    let capture = try Capture()
    capture.key("n", 45)
    capture.click(NSPoint(x: 400, y: 400))
    capture.drag(from: NSPoint(x: 416, y: 416), to: NSPoint(x: 433, y: 430)) // 방금 놓은 번호의 모서리
    capture.click(NSPoint(x: 600, y: 400))
    capture.click(NSPoint(x: 600, y: 400)) // 이미 있는 번호를 누르면 겹쳐 놓지 않고 고른다
    var marks = capture.view.annotations
    #expect(marks.map(\.number) == [1, 2])
    #expect(marks.map(\.numberRadius) == [30, 30])
    #expect(marks.first?.points.first == CGPoint(x: 100, y: 200))
    capture.drag(from: NSPoint(x: 633, y: 433), to: NSPoint(x: 601, y: 401)) // 너무 작아지지 않는다
    #expect(capture.view.annotations.last?.numberRadius == 8)
    capture.key("z", 6, .command)
    marks = capture.finish()
    #expect(marks.last?.numberRadius == 30)
}

@MainActor @Test func wasdMovesAreaAndSelectedMarkLikeArrowKeys() throws {
    let capture = try Capture() // (300,200)에서 시작하는 영역
    capture.key("d", 2); capture.key("w", 13); capture.key("w", 13)
    capture.key("a", 0); capture.key("a", 0); capture.key("s", 1)
    #expect(capture.toolbar.selectedTool == nil)
    capture.key("\u{F703}", 124, .shift); capture.key("W", 13, .shift); capture.key("\u{F701}", 125, .shift)
    capture.key("ㅈ", 13) // 한글 입력 상태에서도
    capture.key("n", 45)
    capture.click(NSPoint(x: 400, y: 400))
    let start = try #require(capture.view.annotations.first?.points.first)
    #expect(start == CGPoint(x: 91, y: 198)) // 영역이 (309, 202)로 옮겨졌다
    capture.key("d", 2); capture.key("s", 1); capture.key("s", 1)
    #expect(capture.view.annotations.first?.points.first == CGPoint(x: 92, y: 196)) // 고른 번호만 움직인다
}

@MainActor @Test func arrowEndsCanBeDragged() throws {
    let capture = try Capture()
    capture.key("c", 8)
    capture.drag(from: NSPoint(x: 400, y: 300), to: NSPoint(x: 600, y: 300))
    // 도구를 든 채로도 방금 그린 화살표의 끝은 잡힌다
    capture.drag(from: NSPoint(x: 600, y: 300), to: NSPoint(x: 650, y: 400))
    #expect(capture.view.annotations.map(\.points) == [[CGPoint(x: 100, y: 100), CGPoint(x: 350, y: 200)]])
    // 다른 곳에서 끌면 새로 그린다
    capture.drag(from: NSPoint(x: 400, y: 500), to: NSPoint(x: 600, y: 500))
    #expect(capture.view.annotations.count == 2)
    // 도구를 끄고 먼저 그린 것을 다시 골라 시작점을 옮긴다
    capture.escape()
    capture.click(NSPoint(x: 525, y: 350))
    capture.drag(from: NSPoint(x: 400, y: 300), to: NSPoint(x: 420, y: 260))
    #expect(capture.view.annotations.first?.points == [CGPoint(x: 120, y: 60), CGPoint(x: 350, y: 200)])
    // 가운데를 끌면 전처럼 옮기기만 한다
    capture.drag(from: NSPoint(x: 535, y: 330), to: NSPoint(x: 545, y: 330))
    #expect(capture.view.annotations.first?.points == [CGPoint(x: 130, y: 60), CGPoint(x: 360, y: 200)])
    capture.key("z", 6, .command)
    capture.key("z", 6, .command)
    #expect(capture.finish().first?.points == [CGPoint(x: 100, y: 100), CGPoint(x: 350, y: 200)])
}
