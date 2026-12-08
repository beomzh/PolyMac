import Testing
@testable import OCRModule

@Suite struct OCRWarmUpTests {
    /// 준비용 이미지는 실제로 읽히는 글이어야 모델이 준비된다 — 한국어가 아니어서 두 번째 읽기까지 돈다
    @Test func warmUpImageHasReadableText() async throws {
        let image = try #require(OCRWarmUp.image())
        let text = try await TextRecognizer.recognize(image, lineMode: .keep)
        #expect(text.contains("PolyMac"))
    }
}
