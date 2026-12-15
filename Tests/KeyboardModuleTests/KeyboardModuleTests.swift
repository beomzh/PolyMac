import Foundation
import Testing
@testable import KeyboardModule

private let caps = HIDKey.capsLock, f17 = HIDKey.f17, esc = HIDKey.key(0x29)

@Test func findsKeysByTypedName() {
    #expect(KeyCatalog.find("f17") == f17)
    #expect(KeyCatalog.find(" F17 ") == f17)
    #expect(KeyCatalog.find("F1") == .key(0x3A))
    #expect(KeyCatalog.find("f13") == .key(0x68))
    #expect(KeyCatalog.find("Page Up") == .key(0x4B))
    #expect(KeyCatalog.find("caps_lock") == caps)
    #expect(KeyCatalog.find("0x6C") == f17)
    #expect(KeyCatalog.find("한/영") == .inputSource)
    #expect(KeyCatalog.find("-") == .key(0x2D))
    for bad in ["", "F99", "0x", "0xFFFF", "0x01", "없는키"] { #expect(KeyCatalog.find(bad) == nil) }
}

@Test func everyCatalogKeyCanBeTypedByItsTitle() {
    #expect(Set(KeyCatalog.all).count == KeyCatalog.all.count)
    for key in KeyCatalog.all { #expect(KeyCatalog.find(key.title) == key, "\(key.title)") }
}

@Test func macBookRowsLineUp() {
    for row in 0..<MacBookLayout.rowCount {
        let right = MacBookLayout.caps.filter { $0.row == row }.map { $0.x + $0.width }.max()
        #expect(right == MacBookLayout.columns)
    }
    #expect(MacBookLayout.keys.count == MacBookLayout.caps.count - 1) // Touch ID만 키가 없고, 겹치는 키가 없다
    #expect(MacBookLayout.keys.isSubset(of: Set(KeyCatalog.all)))
}

@Test func storesPerKeyboardAndOverridesAll() throws {
    let suite = "keymap-test-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let store = KeyMapStore(defaults: defaults)
    store.set(caps, to: .inputSource, keyboard: KeyMapStore.allKeyboards)
    store.set(caps, to: esc, keyboard: "1:2")
    store.set(caps, to: caps, keyboard: "builtin") // 이 키보드만 원래대로
    #expect(store.effective(keyboard: "9:9") == [caps: .inputSource])
    #expect(store.effective(keyboard: "1:2") == [caps: esc])
    #expect(store.effective(keyboard: "builtin").isEmpty)
    store.set(caps, to: nil, keyboard: "1:2")
    #expect(store.effective(keyboard: "1:2") == [caps: .inputSource])
    store.reset(keyboard: KeyMapStore.allKeyboards)
    #expect(store.effective(keyboard: "9:9").isEmpty)
}

@Test func keepsMappingsFromOtherTools() {
    let foreign = KeyPair(from: 1, to: 2), old = KeyPair(from: 3, to: 4), new = KeyPair(from: 3, to: 5)
    #expect(KeyPair.merged(current: [foreign, old], ours: [old], new: [new]) == [foreign, new])
    #expect(KeyPair.merged(current: [foreign, old], ours: [old], new: []) == [foreign])
    #expect(KeyPair(storage: old.storage) == old)
    #expect(KeyPair(property: old.property) == old)
}

@Test func readsTheInputSourceShortcut() {
    func hotkeys(_ enabled: Bool, _ code: Int, _ flags: Int) -> [String: Any] {
        ["61": ["enabled": enabled, "value": ["parameters": [65535, code, flags], "type": "standard"]]]
    }
    #expect(InputSourceKey.find(in: hotkeys(true, 64, 0x80_0000)) == f17)
    #expect(InputSourceKey.find(in: hotkeys(false, 64, 0x80_0000)) == nil)
    #expect(InputSourceKey.find(in: hotkeys(true, 49, 0x4_0000)) == nil) // ⌃Space
    #expect(InputSourceKey.find(in: [:]) == nil)
}
