import Carbon.HIToolbox
import Foundation

/// 한/영 전환에 쓸 F키. 앱이 입력 소스를 직접 바꾸면 한글 입력기가 따라오지 않는 일이 있어,
/// macOS 입력 소스 단축키(시스템 설정 › 키보드 › 키보드 단축키 › 입력 소스)가 받는 키를 보낸다.
public enum InputSourceKey {
    /// 단축키가 F키 하나로 잡혀 있으면 그 키, 아니면 nil (사용자가 시스템 설정에서 정해야 한다)
    public static func current() -> HIDKey? {
        let domain = "com.apple.symbolichotkeys" as CFString
        CFPreferencesAppSynchronize(domain)
        return find(in: CFPreferencesCopyAppValue("AppleSymbolicHotKeys" as CFString, domain) as? [String: Any] ?? [:])
    }

    /// 61 = 다음 입력 소스, 60 = 이전 입력 소스
    static func find(in hotkeys: [String: Any]) -> HIDKey? {
        for id in ["61", "60"] {
            guard let entry = hotkeys[id] as? [String: Any], (entry["enabled"] as? NSNumber)?.boolValue == true,
                  let parameters = (entry["value"] as? [String: Any])?["parameters"] as? [NSNumber], parameters.count == 3,
                  // F키에는 fn 표시가 늘 붙는다. 그 밖의 ⌘⌃⌥⇧가 있으면 키 하나로 보낼 수 없다
                  parameters[2].intValue & ~0x80_0000 == 0,
                  let index = functionCodes.firstIndex(of: parameters[1].intValue)
            else { continue }
            return KeyCatalog.functionKeys[index]
        }
        return nil
    }

    private static let functionCodes = [
        kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10, kVK_F11, kVK_F12,
        kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20,
    ]
}
