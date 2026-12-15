import Carbon.HIToolbox
import Testing
@testable import PolyMacCore

/// F키 이름은 키 코드 순서가 아니라 번호대로 (F1이 "F19"로 보이던 문제)
@Test func functionKeysShowTheirOwnNumber() {
    let codes = [kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10, kVK_F11, kVK_F12,
                 kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20]
    for (i, code) in codes.enumerated() {
        #expect(KeyCombo(code, []).display == "F\(i + 1)")
        #expect(KeyCombo(code, []).isUsableAsGlobalHotkey)
    }
}
