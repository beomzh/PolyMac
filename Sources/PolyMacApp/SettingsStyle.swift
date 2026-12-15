import PolyMacCore
import SwiftUI

/// 설정 탭과 기능의 묶음 — 묶음마다 색 하나. 색을 더 늘리면 알록달록해져 오히려 찾기 어렵다.
enum SettingsGroup: String, CaseIterable, Identifiable {
    case general, screen, files, input
    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: return L("일반", "General")
        case .screen: return L("화면", "Screen")
        case .files: return L("파일과 앱", "Files and Apps")
        case .input: return L("입력", "Input")
        }
    }

    /// 흰 아이콘이 라이트·다크 모두에서 잘 보이는 진하기
    var color: Color {
        switch self {
        case .general: return Color(red: 0.42, green: 0.45, blue: 0.50)
        case .screen: return Color(red: 0.15, green: 0.39, blue: 0.92)
        case .files: return Color(red: 0.05, green: 0.52, blue: 0.40)
        case .input: return Color(red: 0.43, green: 0.34, blue: 0.82)
        }
    }

    var tabs: [SettingsWindow.Tab] { SettingsWindow.Tab.allCases.filter { $0.group == self } }

    /// 기능(모듈)이 속한 묶음. 탭 이름이 모듈 id와 같고, 탭이 없는 것은 캡처뿐이다.
    static func of(module id: String) -> SettingsGroup {
        if id == "capture" { return .screen }
        return SettingsWindow.Tab(rawValue: id)?.group ?? .general
    }

    static func symbol(module id: String) -> String {
        if id == "capture" { return "camera.viewfinder" }
        return SettingsWindow.Tab(rawValue: id)?.symbol ?? "puzzlepiece"
    }
}

/// 색 배경에 흰 아이콘
struct IconTile: View {
    let symbol: String
    let color: Color
    var size: CGFloat = 20

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.25, style: .continuous)
            .fill(color)
            .frame(width: size, height: size)
            .overlay(Image(systemName: symbol).font(.system(size: size * 0.52, weight: .medium)).foregroundStyle(.white))
            .accessibilityHidden(true)
    }
}

/// 탭 맨 위: 큰 아이콘 · 이름 · 한 줄 설명
struct SettingsHeader: View {
    let tab: SettingsWindow.Tab
    let detail: String

    var body: some View {
        HStack(spacing: 12) {
            IconTile(symbol: tab.symbol, color: tab.group.color, size: 38)
            VStack(alignment: .leading, spacing: 2) {
                Text(tab.title).font(.title2.weight(.semibold))
                // 줄 수를 정하지 않으면 최소 크기를 잴 때 한 글자씩 줄바꿈한 높이를 요구해 탭이 창 밖으로 넘친다
                Text(detail).font(.callout).foregroundStyle(.secondary).lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 8)
        .accessibilityElement(children: .combine)
    }
}
