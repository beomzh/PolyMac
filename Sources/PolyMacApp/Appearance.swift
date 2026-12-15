import AppKit
import PolyMacCore
import SwiftUI

struct AppearancePane: View {
    @ObservedObject private var theme = AppTheme.shared

    private static let palettes: [(title: () -> String, colors: CustomColors)] = [
        ({ L("크림", "Cream") }, .cream), ({ L("하늘", "Sky") }, .sky), ({ L("민트", "Mint") }, .mint),
        ({ L("라벤더", "Lavender") }, .lavender), ({ L("밤", "Night") }, .night),
    ]

    var body: some View {
        Form {
            Section {
                HStack(spacing: 14) {
                    ForEach(AppearanceMode.allCases) { mode in choice(mode) }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            } footer: {
                Text(L("PolyMac 창에만 바로 적용됩니다. macOS와 다른 앱의 모드는 바뀌지 않습니다.",
                       "Applies right away to PolyMac windows only. macOS and other apps don't change."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            if theme.mode == .custom {
                Section {
                    LabeledContent(L("색 조합", "Palettes")) {
                        HStack(spacing: 10) {
                            ForEach(Self.palettes, id: \.colors.background) { palette in
                                Button { theme.custom = palette.colors } label: {
                                    VStack(spacing: 4) {
                                        PaletteChip(colors: palette.colors, selected: theme.custom == palette.colors)
                                        Text(palette.title()).font(.caption)
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    picker(L("배경색", "Background"), \.background)
                    picker(L("왼쪽 목록 색", "Sidebar"), \.sidebar)
                    picker(L("강조색 (스위치·버튼)", "Accent (switches and buttons)"), \.accent)
                } header: {
                    Text(L("직접 고르기", "Custom"))
                } footer: {
                    Text(L("글자색은 배경 밝기에 맞춰 자동으로 바뀝니다.", "Text color adjusts automatically to the background."))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
    }

    private func choice(_ mode: AppearanceMode) -> some View {
        let selected = theme.mode == mode
        return Button { theme.mode = mode } label: {
            VStack(spacing: 8) {
                AppearanceThumbnail(mode: mode, custom: theme.custom)
                    .overlay(RoundedRectangle(cornerRadius: 11).stroke(Color.accentColor, lineWidth: selected ? 3 : 0).padding(-4))
                Text(mode.title).font(.callout).fontWeight(selected ? .semibold : .regular).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(width: 112)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(mode.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func picker(_ title: String, _ key: WritableKeyPath<CustomColors, String>) -> some View {
        LabeledContent(title) {
            ColorPicker("", selection: Binding(
                get: { Color(nsColor: ToastStyle.color(hex: theme.custom[keyPath: key]) ?? .white) },
                set: { if let hex = ToastStyle.hex(NSColor($0)) { theme.custom[keyPath: key] = hex } }
            ), supportsOpacity: false)
            .labelsHidden()
            .accessibilityLabel(title)
        }
    }
}

private struct PaletteChip: View {
    let colors: CustomColors
    let selected: Bool

    var body: some View {
        HStack(spacing: 0) {
            ForEach([colors.sidebar, colors.background, colors.accent], id: \.self) { hex in
                Color(nsColor: ToastStyle.color(hex: hex) ?? .clear)
            }
        }
        .frame(width: 48, height: 22)
        .clipShape(RoundedRectangle(cornerRadius: 5))
        .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.primary.opacity(0.25), lineWidth: 1))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.accentColor, lineWidth: selected ? 2 : 0).padding(-3))
    }
}

/// 작은 창 그림: 왼쪽 목록 + 본문. "시스템"은 반은 밝게 반은 어둡게.
private struct AppearanceThumbnail: View {
    let mode: AppearanceMode
    let custom: CustomColors

    var body: some View {
        HStack(spacing: 0) {
            switch mode {
            case .system:
                panel("#F1F5FC", "#FFFFFF", "#2563EB", line: 0.8)
                panel("#2A2A2C", "#1C1C1E", "#2563EB", line: 0.42)
            case .light: panel("#F1F5FC", "#FFFFFF", "#2563EB", line: 0.8)
            case .gray: panel("#DCDEE0", "#ECEDEF", "#2563EB", line: 0.7)
            case .dark: panel("#2A2A2C", "#1C1C1E", "#2563EB", line: 0.42)
            case .custom: panel(custom.sidebar, custom.background, custom.accent, line: 0.65)
            }
        }
        .frame(width: 100, height: 66)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.primary.opacity(0.2), lineWidth: 1))
    }

    private func panel(_ side: String, _ body: String, _ accent: String, line: Double) -> some View {
        func color(_ hex: String) -> Color { Color(nsColor: ToastStyle.color(hex: hex) ?? .white) }
        return HStack(spacing: 0) {
            color(side).frame(maxWidth: 24)
            VStack(alignment: .leading, spacing: 6) {
                Capsule().fill(color(accent)).frame(width: 18, height: 6)
                Capsule().fill(Color(white: line)).frame(height: 4)
                Capsule().fill(Color(white: line)).frame(width: 16, height: 4)
                Spacer(minLength: 0)
            }
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(color(body))
        }
    }
}
