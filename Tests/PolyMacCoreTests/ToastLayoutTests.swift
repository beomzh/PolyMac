import AppKit
import Testing
@testable import PolyMacCore

/// 좁은 폭에서도 두 줄째 이후가 잘리지 않아야 한다 (줄임표 설정 때문에 높이를 한 줄로 재던 문제)
@MainActor @Test func narrowToastShowsEveryLine() throws {
    _ = NSApplication.shared
    var style = ToastStyle()
    style.maxWidth = 240
    let message = "이 폴더에는 파일을 넣을 수 없습니다 (읽기 전용)\nGoogle Drive는 \"내 드라이브\"나 공유 드라이브 안의 폴더에 붙여넣으세요"
    Toast.show(message, duration: 0.1, style: style)
    let panel = try #require(NSApp.windows.first { $0 is NSPanel && $0.isVisible && $0.contentView?.subviews.contains { $0 is NSTextField } == true })
    let labels = panel.contentView?.subviews.compactMap { $0 as? NSTextField } ?? []
    #expect(labels.count == 2)
    for label in labels {
        // 글꼴만 넣고 줄바꿈해서 잰다 (라벨의 문단 설정은 줄임표라 한 줄로 잰다)
        let needed = (label.stringValue as NSString).boundingRect(with: NSSize(width: label.frame.width, height: 10_000), options: [.usesLineFragmentOrigin], attributes: [.font: label.font as Any]).height
        #expect(label.frame.height + 1 >= needed, "\(label.stringValue.prefix(10)): \(label.frame.height) < \(needed)")
    }
    panel.orderOut(nil)
}
