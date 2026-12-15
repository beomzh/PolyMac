import PolyMacCore

/// 키 하나. usage는 macOS가 키 변경에 쓰는 값: HID 사용 페이지(상위 32비트) + 사용 번호.
public struct HIDKey: Hashable, Sendable, Identifiable {
    public let usage: UInt64
    public var id: UInt64 { usage }

    public init(usage: UInt64) { self.usage = usage }

    /// 일반 키보드 페이지(0x07)의 키
    static func key(_ code: UInt64) -> HIDKey { HIDKey(usage: 0x7_0000_0000 | code) }

    /// 실제 키가 아니라 "한/영 전환" 동작. 적용할 때 macOS 입력 소스 단축키로 잡힌 F키로 바꾼다 (InputSourceKey).
    public static let inputSource = HIDKey(usage: 0)
    public static let capsLock = key(0x39)
    public static let f17 = key(0x6C)
    /// Fn(🌐) 키는 Apple 전용 페이지에 있다
    static let fn = HIDKey(usage: 0xFF_0000_0003)

    /// 화면에 보일 이름
    public var title: String {
        switch self {
        case .inputSource: return L("한/영 전환", "Switch input source")
        case .key(0x2C): return L("스페이스", "Space")
        case .key(0xE0): return L("왼쪽 ⌃", "Left ⌃")
        case .key(0xE1): return L("왼쪽 ⇧", "Left ⇧")
        case .key(0xE2): return L("왼쪽 ⌥", "Left ⌥")
        case .key(0xE3): return L("왼쪽 ⌘", "Left ⌘")
        case .key(0xE4): return L("오른쪽 ⌃", "Right ⌃")
        case .key(0xE5): return L("오른쪽 ⇧", "Right ⇧")
        case .key(0xE6): return L("오른쪽 ⌥", "Right ⌥")
        case .key(0xE7): return L("오른쪽 ⌘", "Right ⌘")
        default: return KeyCatalog.names[usage] ?? "0x" + String(usage & 0xFFFF_FFFF, radix: 16, uppercase: true)
        }
    }
}

/// 고르거나 이름으로 적을 수 있는 키 목록
public enum KeyCatalog {
    public static let letters = (0..<26).map { HIDKey.key(0x04 + UInt64($0)) }
    public static let digits = (0..<10).map { HIDKey.key(0x1E + UInt64($0)) }
    /// F1~F12, F13~F20 — 사용 번호가 둘로 떨어져 있다. F21부터는 macOS가 쓰지 않는다.
    public static let functionKeys = (0..<12).map { HIDKey.key(0x3A + UInt64($0)) } + (0..<8).map { HIDKey.key(0x68 + UInt64($0)) }
    public static let modifiers = [HIDKey.capsLock, .fn] + (0..<8).map { HIDKey.key(0xE0 + UInt64($0)) }
    public static let editing = [0x29, 0x2B, 0x28, 0x2A, 0x4C, 0x2C].map { HIDKey.key($0) }
    public static let navigation = [0x50, 0x4F, 0x52, 0x51, 0x4A, 0x4D, 0x4B, 0x4E].map { HIDKey.key($0) }
    /// 다른 키보드에만 있는 키
    public static let others = [0x49, 0x46, 0x47, 0x48, 0x65, 0x90, 0x91].map { HIDKey.key($0) }
    public static let keypad = [0x62, 0x59, 0x5A, 0x5B, 0x5C, 0x5D, 0x5E, 0x5F, 0x60, 0x61, 0x63, 0x58, 0x57, 0x56, 0x55, 0x54, 0x53].map { HIDKey.key($0) }
    static let symbols = [0x35, 0x2D, 0x2E, 0x2F, 0x30, 0x31, 0x33, 0x34, 0x36, 0x37, 0x38].map { HIDKey.key($0) }

    public static let all = functionKeys + modifiers + editing + navigation + letters + digits + symbols + others + keypad

    /// 언어와 상관없이 같은 이름
    static let names: [UInt64: String] = {
        var n: [UInt64: String] = [
            HIDKey.capsLock.usage: "Caps Lock", HIDKey.fn.usage: "Fn 🌐",
        ]
        func set(_ code: UInt64, _ name: String) { n[HIDKey.key(code).usage] = name }
        for (i, key) in letters.enumerated() { n[key.usage] = String(UnicodeScalar(UInt8(65 + i))) }
        for (i, key) in digits.enumerated() { n[key.usage] = "\((i + 1) % 10)" }
        for (i, key) in functionKeys.enumerated() { n[key.usage] = "F\(i + 1)" }
        let fixed: [(UInt64, String)] = [
            (0x29, "Esc"), (0x2B, "Tab"), (0x28, "Return"), (0x2A, "Delete ⌫"), (0x4C, "Forward Delete ⌦"),
            (0x50, "←"), (0x4F, "→"), (0x52, "↑"), (0x51, "↓"),
            (0x4A, "Home"), (0x4D, "End"), (0x4B, "Page Up"), (0x4E, "Page Down"),
            (0x35, "`"), (0x2D, "-"), (0x2E, "="), (0x2F, "["), (0x30, "]"), (0x31, "\\"), (0x33, ";"), (0x34, "'"),
            (0x36, ","), (0x37, "."), (0x38, "/"),
            (0x49, "Insert"), (0x46, "Print Screen"), (0x47, "Scroll Lock"), (0x48, "Pause"), (0x65, "Menu"),
            (0x90, "Lang 1 (한/영)"), (0x91, "Lang 2 (한자)"),
            (0x53, "Num Lock"), (0x54, "Keypad /"), (0x55, "Keypad *"), (0x56, "Keypad -"), (0x57, "Keypad +"),
            (0x58, "Keypad Enter"), (0x63, "Keypad ."), (0x62, "Keypad 0"),
        ]
        fixed.forEach { set($0.0, $0.1) }
        for i in 1...9 { set(0x58 + UInt64(i), "Keypad \(i)") }
        return n
    }()

    /// 적은 글로 키 찾기: "f17", "page up", "pgup", "capslock", "0x6C"(HID 키 번호). 모르면 nil.
    public static func find(_ text: String) -> HIDKey? {
        let query = simplified(text)
        guard !query.isEmpty else { return nil }
        if query.hasPrefix("0x") {
            guard let code = UInt64(query.dropFirst(2), radix: 16), (0x04...0xE7).contains(code) else { return nil }
            return .key(code)
        }
        if let code = aliases[query] { return HIDKey(usage: code) }
        return all.first { simplified($0.title) == query || simplified(names[$0.usage] ?? "") == query }
    }

    private static func simplified(_ text: String) -> String {
        let lower = text.lowercased().filter { !$0.isWhitespace }
        // "-"·"_" 한 글자는 그 키 자체
        return lower.count > 1 ? lower.filter { $0 != "-" && $0 != "_" } : lower
    }

    private static let aliases: [String: UInt64] = {
        func k(_ code: UInt64) -> UInt64 { HIDKey.key(code).usage }
        return [
            "한영": 0, "한/영": 0, "한영전환": 0, "한/영전환": 0, "caps": k(0x39), "fn": HIDKey.fn.usage, "globe": HIDKey.fn.usage,
            "escape": k(0x29), "enter": k(0x28), "delete": k(0x2A), "backspace": k(0x2A), "del": k(0x4C), "forwarddelete": k(0x4C),
            "space": k(0x2C), "spacebar": k(0x2C), "left": k(0x50), "right": k(0x4F), "up": k(0x52), "down": k(0x51),
            "pgup": k(0x4B), "pgdn": k(0x4E), "pagedn": k(0x4E), "ins": k(0x49), "help": k(0x49), "prtsc": k(0x46),
            "printscreen": k(0x46), "한자": k(0x91), "lang1": k(0x90), "lang2": k(0x91),
            "ctrl": k(0xE0), "control": k(0xE0), "leftcontrol": k(0xE0), "leftshift": k(0xE1), "shift": k(0xE1),
            "option": k(0xE2), "alt": k(0xE2), "leftoption": k(0xE2), "command": k(0xE3), "cmd": k(0xE3), "leftcommand": k(0xE3),
            "rightcontrol": k(0xE4), "rightshift": k(0xE5), "rightoption": k(0xE6), "rightalt": k(0xE6),
            "rightcommand": k(0xE7), "rightcmd": k(0xE7),
        ]
    }()
}
