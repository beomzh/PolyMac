/// MacBook 키보드(ANSI) 모양. 폭 1 = 글자 키 하나, 줄마다 합이 14.5.
public enum MacBookLayout {
    public struct Cap: Identifiable, Sendable {
        /// nil = 바꿀 수 없는 자리 (Touch ID)
        public let key: HIDKey?
        public let legend: String
        public let x: Double, width: Double
        public let row: Int
        /// 세로 위치와 높이 (줄 안에서 0~1) — 화살표 키는 반 높이
        public let top: Double, height: Double
        public var id: String { "\(row)-\(x)-\(top)" }
    }

    public static let columns = 14.5
    public static let rowCount = 6

    public static let caps: [Cap] = {
        var result: [Cap] = []
        func row(_ index: Int, _ keys: [(UInt64, String, Double)]) {
            var x = 0.0
            for (code, legend, width) in keys {
                let key: HIDKey? = code == 0 ? nil : code == 0xFF ? .fn : .key(code)
                result.append(Cap(key: key, legend: legend, x: x, width: width, row: index, top: 0, height: 1))
                x += width
            }
        }
        func run(_ legends: String, _ codes: [UInt64]) -> [(UInt64, String, Double)] {
            zip(codes, legends).map { ($0, String($1), 1) }
        }
        func letters(_ text: String) -> [(UInt64, String, Double)] {
            text.map { (0x04 + UInt64($0.asciiValue! - 65), String($0), 1) }
        }
        row(0, [(0x29, "esc", 1.5)] + (0..<12).map { (0x3A + UInt64($0), "F\($0 + 1)", 1) } + [(0, "Touch ID", 1)])
        row(1, run("`1234567890-=", [0x35] + Array(0x1E...0x27) + [0x2D, 0x2E]) + [(0x2A, "delete", 1.5)])
        row(2, [(0x2B, "tab", 1.5)] + letters("QWERTYUIOP") + run("[]\\", [0x2F, 0x30, 0x31]))
        row(3, [(0x39, "caps lock", 1.75)] + letters("ASDFGHJKL") + run(";'", [0x33, 0x34]) + [(0x28, "return", 1.75)])
        row(4, [(0xE1, "shift", 2.25)] + letters("ZXCVBNM") + run(",./", [0x36, 0x37, 0x38]) + [(0xE5, "shift", 2.25)])
        row(5, [(0xFF, "fn", 1), (0xE0, "⌃", 1), (0xE2, "⌥", 1), (0xE3, "⌘", 1.25), (0x2C, "", 5), (0xE7, "⌘", 1.25), (0xE6, "⌥", 1)])
        for (code, legend, x, top) in [(0x50, "←", 11.5, 0.5), (0x52, "↑", 12.5, 0), (0x51, "↓", 12.5, 0.5), (0x4F, "→", 13.5, 0.5)] as [(UInt64, String, Double, Double)] {
            result.append(Cap(key: .key(code), legend: legend, x: x, width: 1, row: 5, top: top, height: 0.5))
        }
        return result
    }()

    public static let keys = Set(caps.compactMap(\.key))

    /// 두벌식 자모 (한국어 화면에서 글자 키에 함께 보인다)
    public static let hangul: [String: String] = [
        "Q": "ㅂ", "W": "ㅈ", "E": "ㄷ", "R": "ㄱ", "T": "ㅅ", "Y": "ㅛ", "U": "ㅕ", "I": "ㅑ", "O": "ㅐ", "P": "ㅔ",
        "A": "ㅁ", "S": "ㄴ", "D": "ㅇ", "F": "ㄹ", "G": "ㅎ", "H": "ㅗ", "J": "ㅓ", "K": "ㅏ", "L": "ㅣ",
        "Z": "ㅋ", "X": "ㅌ", "C": "ㅊ", "V": "ㅍ", "B": "ㅠ", "N": "ㅜ", "M": "ㅡ",
    ]
}
