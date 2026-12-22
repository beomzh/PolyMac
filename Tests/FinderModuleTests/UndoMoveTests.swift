import AppKit
import PolyMacCore
import Testing
@testable import FinderModule

/// 실제 알림 단추와 메뉴 항목을 눌러 확인한다. 클라우드로 올라가지 않게 임시 폴더만 쓴다.
@MainActor @Suite(.serialized) struct UndoMoveTests {
    private let root = FileManager.default.temporaryDirectory.appendingPathComponent("polymac-undo-ui-\(UUID().uuidString)")
    private var original: URL { root.appendingPathComponent("src/a.txt") }
    private var moved: URL { root.appendingPathComponent("dst/a.txt") }

    private func exists(_ url: URL) -> Bool { FileManager.default.fileExists(atPath: url.path) }

    private func waitUntil(_ condition: () -> Bool) async throws -> Bool {
        for _ in 0..<100 {
            if condition() { return true }
            try await Task.sleep(for: .milliseconds(50))
        }
        return condition()
    }

    private func undoItem(_ module: FinderModule) -> NSMenuItem? {
        module.menuItems().first { $0.action == #selector(FinderModule.undoLastMove) }
    }

    private func undoButton() -> NSButton? {
        NSApp.windows.filter { $0 is NSPanel && $0.isVisible }.flatMap { $0.contentView?.subviews ?? [] }.compactMap { $0 as? NSButton }.first
    }

    private func moveOne() async throws -> FinderModule {
        _ = NSApplication.shared
        for name in ["src", "dst"] {
            try FileManager.default.createDirectory(at: root.appendingPathComponent(name), withIntermediateDirectories: true)
        }
        try Data("1".utf8).write(to: original)
        let module = FinderModule(context: ModuleContext(moduleID: "finder"))
        #expect(undoItem(module) == nil) // 옮긴 게 없으면 메뉴에 없다
        module.moveDirectly([original], into: moved.deletingLastPathComponent())
        #expect(try await waitUntil { undoItem(module) != nil })
        #expect(exists(moved) && !exists(original))
        return module
    }

    @Test func noticeButtonPutsFileBack() async throws {
        defer { Toast.hide(); try? FileManager.default.removeItem(at: root) }
        let module = try await moveOne()
        let button = try #require(undoButton())
        button.performClick(nil)
        #expect(try await waitUntil { exists(original) })
        #expect(!exists(moved))
        #expect(undoItem(module) == nil) // 같은 이동을 두 번 되돌리지 않는다
    }

    @Test func menuItemPutsFileBack() async throws {
        defer { Toast.hide(); try? FileManager.default.removeItem(at: root) }
        let module = try await moveOne()
        Toast.hide() // 알림을 놓친 경우
        let item = try #require(undoItem(module))
        #expect(NSApp.sendAction(try #require(item.action), to: item.target, from: item))
        #expect(try await waitUntil { exists(original) })
        #expect(!exists(moved))
        #expect(undoItem(module) == nil)
    }
}
