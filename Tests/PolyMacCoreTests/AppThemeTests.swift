import AppKit
import Testing
@testable import PolyMacCore

@MainActor
@Suite(.serialized) struct AppThemeTests {
    private func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
        let name = "polymac.tests.theme"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        defer { defaults.removePersistentDomain(forName: name) }
        try body(defaults)
    }

    @Test func choiceAndColorsAreSaved() throws {
        try withDefaults { defaults in
            let theme = AppTheme(defaults: defaults)
            #expect(theme.mode == .system)
            theme.mode = .custom
            theme.custom = .night
            let again = AppTheme(defaults: defaults)
            #expect(again.mode == .custom)
            #expect(again.custom == .night)
        }
    }

    @Test func unknownSavedModeFollowsTheSystem() throws {
        try withDefaults { defaults in
            defaults.set("sepia", forKey: AppTheme.modeKey)
            #expect(AppTheme(defaults: defaults).mode == .system)
        }
    }

    /// 라이트는 흰 바탕, 그레이와 다크는 macOS 기본 바탕
    @Test func lightIsWhiteAndGrayKeepsTheMacOSBackground() throws {
        try withDefaults { defaults in
            let theme = AppTheme(defaults: defaults)
            theme.mode = .light
            #expect(theme.background(dark: false) == AppTheme.lightBackground)
            #expect(theme.nsAppearance?.name == .aqua)
            theme.mode = .gray
            #expect(theme.background(dark: false) == nil)
            #expect(theme.nsAppearance?.name == .aqua)
            theme.mode = .dark
            #expect(theme.nsAppearance?.name == .darkAqua)
            theme.mode = .system
            #expect(theme.nsAppearance == nil)
            #expect(theme.background(dark: false) == AppTheme.lightBackground)
            #expect(theme.background(dark: true) == nil)
        }
    }

    /// 어떤 배경을 골라도 글자가 읽히는 쪽
    @Test func customTextFollowsTheBackground() throws {
        for (hex, light) in [("#FFFFFF", false), ("#FFD60A", false), ("#000000", true), ("#161B2B", true), ("#1D4ED8", true)] {
            #expect(AppTheme.needsLightText(hex) == light, "\(hex)")
        }
        try withDefaults { defaults in
            let theme = AppTheme(defaults: defaults)
            theme.mode = .custom
            theme.custom = .night
            #expect(theme.nsAppearance?.name == .darkAqua)
            #expect(theme.accent != nil)
            theme.custom = .cream
            #expect(theme.nsAppearance?.name == .aqua)
            theme.mode = .light
            #expect(theme.accent == nil)
        }
    }
}
