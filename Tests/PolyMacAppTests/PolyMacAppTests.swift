import Foundation
import PolyMacCore
import Testing
@testable import PolyMacApp

@MainActor
@Suite(.serialized) struct PermissionTests {
    @Test func automationStatesMapToPermissionStates() {
        #expect(PermissionState(.granted) == .granted)
        #expect(PermissionState(.denied) == .missing)
        #expect(PermissionState(.notAsked) == .notAsked)
        #expect(PermissionState(.unavailable) == .unknown)
    }

    /// 한 번 허용됐다가 꺼진 권한만, 켜진 기능이 쓸 때만 "풀린 권한"으로 알린다
    @Test func lostPermissionsNeedPriorGrantAndAUser() {
        PermissionMemory.forget()
        defer { PermissionMemory.forget() }
        let needed: Set<Permission> = [.accessibility, .screenRecording]

        // 허용된 적 없음 → 알리지 않는다 (처음 설치한 사람)
        #expect(PermissionMemory.lost([.accessibility: .missing, .screenRecording: .missing], needed: needed).isEmpty)

        PermissionMemory.note([.accessibility: .granted, .screenRecording: .missing])
        let lost = PermissionMemory.lost([.accessibility: .missing, .screenRecording: .missing], needed: needed)
        #expect(lost == [.accessibility])

        // 그 권한을 쓰는 기능이 모두 꺼져 있으면 알리지 않는다
        #expect(PermissionMemory.lost([.accessibility: .missing], needed: [.screenRecording]).isEmpty)
        // 다시 허용되면 알리지 않는다
        #expect(PermissionMemory.lost([.accessibility: .granted], needed: needed).isEmpty)

        PermissionMemory.forget()
        #expect(PermissionMemory.lost([.accessibility: .missing], needed: needed).isEmpty)
    }
}

@MainActor
@Suite struct SettingsTabTests {
    @Test func everyTabHasItsOwnTitleAndIcon() {
        let tabs = SettingsWindow.Tab.allCases
        #expect(Set(tabs.map(\.title)).count == tabs.count)
        #expect(Set(tabs.map(\.symbol)).count == tabs.count)
        #expect(tabs.allSatisfy { !$0.title.isEmpty && !$0.symbol.isEmpty })
    }

    /// 모듈이 이름으로 탭을 열어 달라고 한다 (SettingsRequest.open, 예: 자동 정리 › 규칙 편집…)
    @Test func tabsOpenByName() {
        for name in ["organize", "permissions", "clipboard", "window", "ocr", "finder", "normalize", "uninstaller", "appearance", "shortcuts"] {
            #expect(SettingsWindow.Tab(rawValue: name) != nil, "\(name)")
        }
    }
}

@MainActor
@Suite struct SettingsGroupTests {
    @Test func everyTabAppearsOnceInTheSidebar() {
        let shown = SettingsGroup.allCases.flatMap(\.tabs)
        #expect(shown.count == SettingsWindow.Tab.allCases.count)
        #expect(Set(shown) == Set(SettingsWindow.Tab.allCases))
    }

    /// 탭이 없는 캡처도 화면 묶음에 나온다
    @Test func modulesHaveAGroupAndAnIcon() {
        for id in ["window", "capture", "ocr", "clipboard", "finder", "normalize", "organize", "keyboard", "uninstaller"] {
            #expect(SettingsGroup.of(module: id) != .general, "\(id)")
            #expect(SettingsGroup.symbol(module: id) != "puzzlepiece", "\(id)")
        }
    }
}

@Suite struct HelpSearchTests {
    private func tabs(_ query: String) -> [SettingsWindow.Tab] {
        HelpTopic.all.filter { $0.matches(query) }.map(\.tab)
    }

    /// 화면 언어와 상관없이 한국어·영어로 찾는다
    @Test func findsTheTabInKoreanAndEnglish() {
        for (query, tab) in [("다크", SettingsWindow.Tab.appearance), ("DARK", .appearance), ("한영 전환", .keyboard), ("caps lock", .keyboard),
                             ("AppCleaner", .uninstaller), ("번역", .ocr), ("maccy", .clipboard), ("NFD", .normalize),
                             ("창 분할", .window), ("window layout", .window), ("권한", .permissions), ("permissions", .permissions),
                             ("클립보드", .clipboard), ("uninstall", .uninstaller), ("업데이트", .features), ("언어", .language),
                             ("알림", .notifications), ("단축키", .shortcuts), ("다운로드", .organize), ("터미널", .finder)] {
            #expect(tabs(query).contains(tab), "\(query)")
        }
    }

    @Test func noMatchForBlankOrUnknownText() {
        #expect(tabs("").isEmpty)
        #expect(tabs("   ").isEmpty)
        #expect(tabs("zzqqxx").isEmpty)
    }

    @Test func everyTabCanBeFound() {
        #expect(Set(HelpTopic.all.map(\.tab)) == Set(SettingsWindow.Tab.allCases))
    }

    @Test func resultsRespectTheLimit() {
        var found: [Any] = []
        HelpSearch { _ in }.searchForItems(withSearch: "단축키", resultLimit: 1) { found = $0 }
        #expect(found.count == 1)
    }

    /// 결과를 고르면 그 탭을 열어 달라고 한다
    @MainActor
    @Test func choosingAResultOpensItsTab() async throws {
        var opened: SettingsWindow.Tab?
        let search = HelpSearch { opened = $0 }
        let topic = try #require(HelpTopic.all.first { $0.matches("caps lock") })
        #expect(search.localizedTitles(forItem: topic) == [topic.tab.title, topic.title])
        search.performAction(forItem: topic)
        for _ in 0..<50 where opened == nil { try await Task.sleep(for: .milliseconds(10)) }
        #expect(opened == .keyboard)
    }
}
