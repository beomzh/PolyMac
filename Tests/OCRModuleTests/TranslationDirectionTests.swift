import Testing
@testable import OCRModule

@Suite struct TranslationDirectionTests {
    @Test func detectsLanguage() {
        #expect(TranslationDirection.source(of: "이 문서는 화면의 글자를 읽어 클립보드에 복사하는 방법을 설명합니다.") == "ko")
        #expect(TranslationDirection.source(of: "This document explains how to read text on the screen and copy it.") == "en")
    }

    @Test func mixedHangulIsKorean() {
        #expect(TranslationDirection.source(of: "자세한 내용은 https://github.com/beomzh/PolyMac 또는 help@example.com 으로 문의하세요.") == "ko")
        #expect(TranslationDirection.source(of: "Swift로 macOS 앱을 만들고 GitHub에 올립니다") == "ko")
    }

    /// 판별기는 가나 없는 번체 글을 일본어로 보곤 한다 — 가나가 있으면 일본어, 없으면 간체·번체 중에서
    @Test func detectsJapaneseAndChinese() {
        #expect(TranslationDirection.source(of: "今日はとても良い天気です。公園を散歩しました。") == "ja")
        #expect(TranslationDirection.source(of: "PolyMac 1.1 は macOS 14 以降で動作します。") == "ja")
        #expect(TranslationDirection.source(of: "剪贴板历史会加密保存。可以随时在设置中清除。") == "zh-Hans")
        #expect(TranslationDirection.source(of: "剪貼簿歷史會加密儲存。可以隨時在設定中清除。") == "zh-Hant")
        #expect(TranslationDirection.source(of: "台北今天天氣晴朗，最高溫度二十度。") == "zh-Hant")
        #expect(TranslationDirection.source(of: "PolyMac 1.1 支援 macOS 14 以上版本。詳情請參閱 GitHub 上的 README。") == "zh-Hant")
    }

    @Test func shortEnglishStaysEnglish() {
        #expect(TranslationDirection.source(of: "Settings") == "en")
        #expect(TranslationDirection.source(of: "Open Menu") == "en")
    }

    @Test func emptyFallsBack() {
        #expect(TranslationDirection.source(of: "12345") == "en")
    }

    @Test func foreignTextGoesToMyLanguage() {
        #expect(TranslationDirection.target(source: "en", preferred: "ko") == "ko")
        #expect(TranslationDirection.target(source: "ja", preferred: "ko") == "ko")
    }

    @Test func myLanguageGoesToEnglish() {
        #expect(TranslationDirection.target(source: "ko", preferred: "ko") == "en")
        #expect(TranslationDirection.target(source: "en", preferred: "en") == "ko")
        #expect(TranslationDirection.target(source: "ko", preferred: "ko-KR") == "en")
    }

    @Test func chineseKeepsItsScript() {
        #expect(TranslationDirection.language(of: "zh-Hant-TW") == "zh-Hant")
        #expect(TranslationDirection.language(of: "zh-TW") == "zh-Hant")
        #expect(TranslationDirection.language(of: "zh-Hans-CN") == "zh-Hans")
        #expect(TranslationDirection.language(of: "ja-JP") == "ja")
        #expect(TranslationDirection.target(source: "en", preferred: "zh-Hant") == "zh-Hant")
        #expect(TranslationDirection.target(source: "zh-Hans", preferred: "zh-Hant") == "en")
    }
}
