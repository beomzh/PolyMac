import AppKit
import PolyMacCore

/// 도움말 메뉴의 검색 결과 한 줄 — 고르면 환경 설정의 그 탭이 열린다
final class HelpTopic: NSObject {
    let tab: SettingsWindow.Tab
    let title: String
    /// 화면 언어와 상관없이 찾을 수 있게 — 한국어·영어 이름, 흔히 쓰는 말, 다른 앱 이름
    let keywords: [String]

    init(_ tab: SettingsWindow.Tab, _ title: String, _ keywords: [String] = []) {
        self.tab = tab
        self.title = title
        self.keywords = keywords
    }

    /// 빈칸으로 나눈 낱말이 모두 들어 있어야 한다
    func matches(_ query: String) -> Bool {
        let words = query.split(whereSeparator: \.isWhitespace)
        let text = ([title, tab.title] + keywords).joined(separator: "\n")
        return !words.isEmpty && words.allSatisfy {
            text.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive]) != nil
        }
    }

    /// 언어를 바꾸면 문구도 바뀌므로 찾을 때마다 만든다
    static var all: [HelpTopic] {
        [
            HelpTopic(.features, L("기능 켜기 / 끄기", "Turn features on or off"), ["기능 켜기 끄기", "features", "turn on off", "활성화", "비활성화", "enable", "disable"]),
            HelpTopic(.features, L("로그인 시 자동 실행", "Open at login"), ["로그인 시 자동 실행", "open at login", "시작 프로그램", "부팅", "startup", "launch"]),
            HelpTopic(.features, L("업데이트 확인…", "Check for Updates…"), ["업데이트 확인", "check for updates", "새 버전", "version", "upgrade"]),
            HelpTopic(.language, L("화면 언어", "Display language"), ["화면 언어", "한국어", "영어", "English", "日本語", "中文", "language"]),
            HelpTopic(.appearance, L("라이트 모드와 다크 모드", "Light and dark mode"), ["모양", "라이트 모드", "다크 모드", "light mode", "dark mode", "테마", "그레이", "회색", "커스텀", "배경색", "custom color", "gray", "background", "어둡게", "밝게", "화면 모드", "theme", "appearance"]),
            HelpTopic(.notifications, L("알림 위치·색·크기", "Notification position, colors and size"), ["알림 위치 색 크기", "notifications", "position color size", "토스트", "메시지", "toast", "message"]),
            HelpTopic(.permissions, L("권한 허용과 문제 해결", "Allow permissions and fix problems"),
                      ["권한 허용", "문제 해결", "permissions", "troubleshooting", "손쉬운 사용", "화면 녹음", "자동화", "동작하지 않음", "accessibility", "screen recording", "automation"]),
            HelpTopic(.window, L("창을 반쪽·사분면으로 배치", "Arrange windows in halves and quarters"), ["창 분할", "반쪽", "사분면", "window layout", "halves", "quarters", "창 나누기", "스냅", "최대화", "snap", "split", "Rectangle", "Spectacle", "Magnet"]),
            HelpTopic(.window, L("가장자리로 끌어 배치", "Snap by dragging to edges"), ["가장자리로 끌어 배치", "edge", "드래그", "drag"]),
            HelpTopic(.ocr, L("화면의 글자 복사와 번역", "Copy and translate text on screen"), ["텍스트 추출", "글자 복사", "text recognition", "copy text", "OCR", "QR", "번역", "인식", "translate", "recognize", "TRex"]),
            HelpTopic(.shortcuts, L("화면 캡처 단축키", "Screen capture shortcuts"), ["화면 캡처 단축키", "capture", "shortcut", "스크린샷", "핀", "screenshot", "pin"]),
            HelpTopic(.finder, L("Finder에서 잘라내기·터미널·에디터 열기", "Cut files and open Terminal or an editor in Finder"), ["잘라내기", "터미널", "에디터", "Finder", "terminal", "editor", "우클릭", "경로 복사", "cut", "path"]),
            HelpTopic(.normalize, L("풀어진 한글 파일명 고치기", "Fix decomposed Korean filenames"), ["한글 파일명", "Korean filename", "자소분리", "자모", "NFD", "NFC", "ㅎㅏㄴㄱㅡㄹ"]),
            HelpTopic(.organize, L("다운로드 폴더 정리 규칙", "Rules for the Downloads folder"), ["다운로드 폴더 정리 규칙", "auto-organize", "downloads", "rules", "자동 정리", "파일 이동", "이름 바꾸기", "move", "rename"]),
            HelpTopic(.uninstaller, L("앱과 남은 파일 지우기", "Remove an app and its leftovers"), ["앱 완전 삭제", "지우기", "app uninstaller", "leftovers", "remove", "삭제", "제거", "흔적", "uninstall", "delete", "AppCleaner"]),
            HelpTopic(.clipboard, L("복사한 내용 다시 쓰기", "Use copied items again"), ["클립보드", "복사", "clipboard", "copy", "붙여넣기", "기록", "히스토리", "paste", "history", "Maccy"]),
            HelpTopic(.keyboard, L("키를 다른 키로 바꾸기", "Change a key to another key"), ["키보드", "키 변경", "키 바꾸기", "keyboard", "change key", "한영 전환", "한/영", "Caps Lock", "F17", "remap", "Karabiner"]),
            HelpTopic(.shortcuts, L("단축키 바꾸기·지우기", "Change or remove shortcuts"), ["단축키 바꾸기 지우기", "change remove shortcuts", "핫키", "hotkey", "shortcut"]),
        ]
    }
}

/// macOS 도움말 메뉴의 검색 칸에 환경 설정 항목을 함께 보여 준다 (메뉴 항목은 macOS가 알아서 찾는다)
final class HelpSearch: NSObject, NSUserInterfaceItemSearching {
    private let open: @MainActor (SettingsWindow.Tab) -> Void

    init(open: @escaping @MainActor (SettingsWindow.Tab) -> Void) {
        self.open = open
    }

    func searchForItems(withSearch searchString: String, resultLimit: Int, matchedItemHandler handleMatchedItems: @escaping ([Any]) -> Void) {
        handleMatchedItems(Array(HelpTopic.all.filter { $0.matches(searchString) }.prefix(resultLimit)))
    }

    func localizedTitles(forItem item: Any) -> [String] {
        guard let topic = item as? HelpTopic else { return [] }
        return [topic.tab.title, topic.title]
    }

    func performAction(forItem item: Any) {
        guard let tab = (item as? HelpTopic)?.tab else { return }
        DispatchQueue.main.async { [open] in open(tab) }
    }
}
