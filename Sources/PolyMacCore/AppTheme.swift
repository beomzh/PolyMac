import AppKit
import PolyMacL10n
import SwiftUI

/// PolyMac 창의 밝기와 색
public enum AppearanceMode: String, CaseIterable, Identifiable, Sendable {
    case system, light, gray, dark, custom
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .system: return L("시스템 설정 따르기", "Use system setting")
        case .light: return L("라이트", "Light")
        case .gray: return L("그레이", "Gray")
        case .dark: return L("다크", "Dark")
        case .custom: return L("커스텀", "Custom")
        }
    }
}

/// 직접 고른 색 (#RRGGBB)
public struct CustomColors: Codable, Equatable, Sendable {
    public var background: String
    public var sidebar: String
    public var accent: String

    public init(background: String, sidebar: String, accent: String) {
        self.background = background
        self.sidebar = sidebar
        self.accent = accent
    }

    public static let cream = CustomColors(background: "#FFFBF2", sidebar: "#F9EEDB", accent: "#C2661B")
    public static let sky = CustomColors(background: "#F7FBFF", sidebar: "#E1EFFC", accent: "#1D6FD1")
    public static let mint = CustomColors(background: "#F6FCF9", sidebar: "#DDF2E7", accent: "#0B8060")
    public static let lavender = CustomColors(background: "#FBF9FF", sidebar: "#EBE4FB", accent: "#6D4FC9")
    public static let night = CustomColors(background: "#161B2B", sidebar: "#0F1320", accent: "#6C9BFF")
}

@MainActor
public final class AppTheme: ObservableObject {
    public static let shared = AppTheme()
    static let modeKey = "app.appearance"
    static let customKey = "app.appearance.custom"

    @Published public var mode: AppearanceMode { didSet { if mode != oldValue { changed() } } }
    @Published public var custom: CustomColors { didSet { if custom != oldValue { changed() } } }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        mode = AppearanceMode(rawValue: defaults.string(forKey: Self.modeKey) ?? "") ?? .system
        custom = defaults.data(forKey: Self.customKey).flatMap { try? JSONDecoder().decode(CustomColors.self, from: $0) } ?? .cream
    }

    private func changed() {
        defaults.set(mode.rawValue, forKey: Self.modeKey)
        if let data = try? JSONEncoder().encode(custom) { defaults.set(data, forKey: Self.customKey) }
        if self === Self.shared { apply() }
    }

    /// 앱 전체의 밝기와 열려 있는 창의 바탕색을 바꾼다
    public func apply() {
        NSApp.appearance = nsAppearance
        NSApp.windows.compactMap { $0 as? ClosableWindow }.forEach(style)
    }

    func style(_ window: ClosableWindow) {
        let color = windowBackground
        window.titlebarAppearsTransparent = color != nil
        window.backgroundColor = color ?? .windowBackgroundColor
    }

    /// nil이면 macOS를 따른다. 커스텀은 배경 밝기에 맞춰 글자가 읽히는 쪽을 고른다.
    public var nsAppearance: NSAppearance? {
        switch mode {
        case .system: return nil
        case .light, .gray: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        case .custom: return NSAppearance(named: Self.needsLightText(custom.background) ? .darkAqua : .aqua)
        }
    }

    /// 흰 글자가 검은 글자보다 잘 읽히는 배경인지 (WCAG 상대 휘도)
    static func needsLightText(_ hex: String) -> Bool {
        guard let c = ToastStyle.color(hex: hex)?.usingColorSpace(.sRGB) else { return false }
        func linear(_ v: CGFloat) -> CGFloat { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(c.redComponent) + 0.7152 * linear(c.greenComponent) + 0.0722 * linear(c.blueComponent) < 0.179
    }

    static let lightBackground = NSColor.white
    static let lightSidebar = NSColor(srgbRed: 0.945, green: 0.961, blue: 0.988, alpha: 1)

    /// nil이면 macOS 기본 바탕 (그레이·다크)
    func background(dark: Bool) -> NSColor? {
        switch mode {
        case .system: return dark ? nil : Self.lightBackground
        case .light: return Self.lightBackground
        case .gray, .dark: return nil
        case .custom: return ToastStyle.color(hex: custom.background)
        }
    }

    func sidebar(dark: Bool) -> NSColor? {
        switch mode {
        case .system: return dark ? nil : Self.lightSidebar
        case .light: return Self.lightSidebar
        case .gray, .dark: return nil
        case .custom: return ToastStyle.color(hex: custom.sidebar)
        }
    }

    /// 시스템을 따를 때는 macOS 모드가 바뀌면 함께 바뀌는 색
    private var windowBackground: NSColor? {
        guard mode == .system else { return background(dark: false) }
        return NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .windowBackgroundColor : Self.lightBackground }
    }

    /// nil이면 macOS 강조색
    var accent: Color? { mode == .custom ? ToastStyle.color(hex: custom.accent).map(Color.init(nsColor:)) : nil }

    /// 커스텀에서 왼쪽 목록만 배경과 밝기가 다를 때도 글자가 읽히게
    func sidebarScheme(_ current: ColorScheme) -> ColorScheme {
        mode == .custom ? (Self.needsLightText(custom.sidebar) ? .dark : .light) : current
    }
}

private struct ThemedContent: ViewModifier {
    @ObservedObject private var theme = AppTheme.shared
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let color = theme.background(dark: scheme == .dark)
        content
            .scrollContentBackground(color == nil ? .automatic : .hidden)
            .background { if let color { Color(nsColor: color).ignoresSafeArea() } }
            .tint(theme.accent)
    }
}

private struct ThemedSidebar: ViewModifier {
    @ObservedObject private var theme = AppTheme.shared
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let color = theme.sidebar(dark: scheme == .dark)
        content
            .scrollContentBackground(color == nil ? .automatic : .hidden)
            .background { if let color { Color(nsColor: color).ignoresSafeArea() } }
            .tint(theme.accent)
            .environment(\.colorScheme, theme.sidebarScheme(scheme))
    }
}

public extension View {
    /// PolyMac 일반 창의 본문 바탕과 강조색
    func themedContent() -> some View { modifier(ThemedContent()) }
    /// 왼쪽 목록의 바탕
    func themedSidebar() -> some View { modifier(ThemedSidebar()) }
}
