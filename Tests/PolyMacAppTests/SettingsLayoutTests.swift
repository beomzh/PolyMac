import AppKit
import PolyMacCore
import SwiftUI
import Testing
@testable import PolyMacApp

@MainActor
private final class FakeHost: SettingsHost {
    /// 설명이 긴 기능 — 제목 영역이 가장 높아지는 경우
    var descriptors: [ModuleDescriptor] {
        SettingsWindow.Tab.allCases.map {
            ModuleDescriptor(id: $0.rawValue, displayName: ("기능", "Feature"),
                             summary: (String(repeating: "긴 설명 ", count: 14), String(repeating: "long summary ", count: 8)), permissions: [])
        }
    }
    func isActive(_ id: String) -> Bool { true }
    func setEnabled(_ id: String, _ on: Bool) -> String? { nil }
    func languageChanged() {}
    func openUninstaller(leftovers: Bool) {}
}

/// 탭 내용이 창보다 큰 높이를 요구하면 넘친 만큼 위와 아래가 잘린다 (자동 정리 탭에서 있었던 일)
@MainActor
@Test func everyTabFitsTheSmallestWindow() throws {
    _ = NSApplication.shared
    let host = FakeHost()
    for tab in SettingsWindow.Tab.allCases {
        let model = SettingsModel(host: host)
        model.tab = tab
        defer { model.stopWatching() }
        let hosting = NSHostingController(rootView: SettingsView(model: model))
        hosting.sizingOptions = [.minSize]
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 900, height: 620), styleMask: [.titled, .resizable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentViewController = hosting
        window.setContentSize(NSSize(width: 870, height: 540))
        window.contentView?.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))
        window.contentView?.layoutSubtreeIfNeeded()
        let content = try #require(window.contentView)
        let split = try #require(content.subviews.first)
        #expect(content.frame.height == 540, "\(tab)")
        #expect(split.frame.height <= content.frame.height, "\(tab): \(split.frame.height)")
    }
}
