import AppKit
import Testing
@testable import PolyMacCore

/// 캡처 편집 화면을 실제 키·마우스 이벤트로 움직여 본다
@MainActor
private final class Capture {
    let view: SelectionView
    let window: NSWindow
    var finished = false
    var outcome: SelectionView.Outcome?

    init() throws {
        _ = NSApplication.shared
        let ctx = try #require(CGContext(data: nil, width: 1200, height: 800, bitsPerComponent: 8, bytesPerRow: 0,
                                         space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        ctx.setFillColor(NSColor.lightGray.cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: 1200, height: 800))
        let image = try #require(ctx.makeImage())
        let frame = NSRect(x: 0, y: 0, width: 1200, height: 800)
        view = SelectionView(frame: frame, image: image, scale: 1, editing: true, windowRects: [])
        window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = view
        view.onFinish = { [unowned self] in finished = true; outcome = $0 }
        drag(from: NSPoint(x: 300, y: 200), to: NSPoint(x: 900, y: 600)) // 영역 고르기
    }

    var toolbar: AnnotationToolbar { view.subviews.compactMap { $0 as? AnnotationToolbar }.first! }
    var input: NSTextView? { view.subviews.compactMap { $0 as? NSTextView }.first }

    func mouse(_ type: NSEvent.EventType, _ p: NSPoint) -> NSEvent {
        NSEvent.mouseEvent(with: type, location: p, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
    }

    func click(_ p: NSPoint) {
        view.mouseDown(with: mouse(.leftMouseDown, p))
        view.mouseUp(with: mouse(.leftMouseUp, p))
    }

    func drag(from a: NSPoint, to b: NSPoint) {
        view.mouseDown(with: mouse(.leftMouseDown, a))
        view.mouseDragged(with: mouse(.leftMouseDragged, b))
        view.mouseUp(with: mouse(.leftMouseUp, b))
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

@MainActor @Test(arguments: [("r", UInt16(15), AnnotationTool.rectangle), ("a", 0, .arrow), ("p", 35, .pen)])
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
    capture.key("a", 0)
    capture.drag(from: NSPoint(x: 400, y: 300), to: NSPoint(x: 600, y: 400))
    capture.view.mouseDown(with: capture.mouse(.leftMouseDown, NSPoint(x: 400, y: 500)))
    capture.view.mouseDragged(with: capture.mouse(.leftMouseDragged, NSPoint(x: 700, y: 500)))
    capture.escape()
    capture.view.mouseUp(with: capture.mouse(.leftMouseUp, NSPoint(x: 700, y: 500)))
    #expect(!capture.finished)
    #expect(capture.finish().count == 1)
}

@MainActor @Test func colorChangesTheMarkJustDrawn() throws {
    for (key, code) in [("r", UInt16(15)), ("a", 0)] {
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
    capture.key("a", 0)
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
