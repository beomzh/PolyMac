import AppKit
import PolyMacCore
import Vision
import os

/// 인식 설정. 기본값이 앱에서 쓰는 값이고, 측정 도구(scripts/ocr-bench.sh)가 바꿔 가며 비교한다.
/// 측정 결과(합성 샘플 14개, docs/OCR-BENCH.md): 예전 설정 글자 오류율 1.58% → 지금 0.93%, 정확히 맞힌 샘플 9 → 11개.
public struct OCROptions: Sendable {
    /// 한국어가 앞이어야 한다 — 영어를 앞에 두면 한글을 거의 못 읽는다 (오류율 62%)
    public var languages = ["ko-KR", "en-US"]
    /// 한글이 하나도 안 나오면 이 언어들로 한 번 더 읽는다 (언어 자동 판별). Vision은 첫 번째 언어 모델로 읽어서
    /// 한국어가 앞이면 일본어·중국어를 아예 못 읽고, 일본어가 앞이거나 자동 판별이면 한글·영어 섞인 글을 망친다 —
    /// 그래서 두 번에 나눈다. 빈 배열이면 한 번만 읽는다.
    public var fallbackLanguages = ["ja-JP", "zh-Hans", "zh-Hant", "en-US"]
    public var languageCorrection = true
    /// 이미지를 이만큼 키워서 읽는다. 줄 첫 글자를 빠뜨리거나 기호를 잘못 읽는 일이 줄었다 (1 = 그대로).
    /// 이미 큰 캡처(upscaleMaxPixels 넘음)는 키우지 않는다 — 큰 글자엔 도움이 없고 시간만 든다 (2000×1870에서 +0.24초).
    public var upscale: CGFloat = 2
    public var upscaleMaxPixels = 2_000_000
    /// 흔한 기호 오인식 고치기 (OCRCleanup)
    public var cleanup = true
    /// "보이는 줄 그대로"에서 줄 앞 들여쓰기를 공백으로 살린다 (코드·YAML·목록)
    public var preserveIndent = true

    public init() {}
}

/// Apple Vision 온디바이스 OCR. 네트워크를 쓰지 않는다.
public enum TextRecognizer {
    /// QR·바코드 내용이 있으면 먼저, 그 뒤에 인식한 글자를 줄 단위로.
    public static func recognize(_ image: CGImage, options: OCROptions = OCROptions(),
                                 lineMode: OCRLineMode = .current) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let barcodeRequest = VNDetectBarcodesRequest()
                let factor = image.width * image.height <= options.upscaleMaxPixels ? options.upscale : 1
                let input = scaled(image, by: factor)
                let handler = VNImageRequestHandler(cgImage: input, options: [:])
                do {
                    let first = textRequest(options.languages, automatic: false, options: options)
                    try handler.perform([first, barcodeRequest])
                    var observations = first.results ?? []
                    if !options.fallbackLanguages.isEmpty, !clearlyKorean(observations) {
                        let second = textRequest(options.fallbackLanguages, automatic: true, options: options)
                        // 새 핸들러로 — 같은 핸들러에 자동 판별 요청을 이어 보내면 Vision 안에서 멈춘 적이 있다
                        try VNImageRequestHandler(cgImage: input, options: [:]).perform([second])
                        if let better = second.results, prefersSecondPass(first: observations, second: better) { observations = better }
                    }
                    let codes = (barcodeRequest.results ?? []).compactMap(\.payloadStringValue)
                    // 기호 정리는 줄을 잇기 전에 — 이은 뒤에 하면 줄 맨 앞 글머리표가 줄 가운데로 와서 가운뎃점이 된다
                    let lines = observations.compactMap { observation in
                        observation.topCandidates(1).first.map {
                            LineJoiner.Line(text: options.cleanup ? OCRCleanup.fixLine($0.string) : $0.string, box: observation.boundingBox)
                        }
                    }
                    var parts = codes
                    if !lines.isEmpty { parts.append(LineJoiner.join(lines, mode: lineMode, indent: options.preserveIndent)) }
                    continuation.resume(returning: parts.joined(separator: "\n"))
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private static func textRequest(_ languages: [String], automatic: Bool, options: OCROptions) -> VNRecognizeTextRequest {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = languages
        request.automaticallyDetectsLanguage = automatic
        request.usesLanguageCorrection = options.languageCorrection
        return request
    }

    /// 한국어 글이 확실해서 두 번째 읽기가 필요 없는지: 한글이 20자 넘고, 글자의 절반 이상이며, 확신도가 낮지 않다.
    /// 일본어·중국어를 한국어 모델로 읽으면 "B##+ㅊ피Z뽑치to"처럼 한글 찌꺼기가 조금 섞여 나와서 한글이 있다는 것만으로는 부족하다.
    static func clearlyKorean(_ observations: [VNRecognizedTextObservation]) -> Bool {
        let text = joined(observations)
        let hangul = count(text, isHangul)
        return hangul >= 20 && hangul * 2 >= letters(text) && confidence(observations) >= 0.5
    }

    /// 두 번째 읽기(일본어·중국어)를 쓸지: 가나·한자가 첫 번째 읽기의 한글보다 많고, 글자의 4분의 1 이상
    /// (코드 한 줄에 한자 하나가 잘못 끼는 정도로는 바꾸지 않는다)
    static func prefersSecondPass(first: [VNRecognizedTextObservation], second: [VNRecognizedTextObservation]) -> Bool {
        let secondText = joined(second)
        let kanaOrHan = count(secondText, isKanaOrHan)
        return kanaOrHan > count(joined(first), isHangul) && kanaOrHan * 4 >= letters(secondText)
    }

    private static func joined(_ observations: [VNRecognizedTextObservation]) -> String {
        observations.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    }

    /// 글자 수로 가중한 평균 확신도
    private static func confidence(_ observations: [VNRecognizedTextObservation]) -> Float {
        let candidates = observations.compactMap { $0.topCandidates(1).first }
        let total = candidates.reduce(0) { $0 + $1.string.count }
        guard total > 0 else { return 0 }
        return candidates.reduce(Float(0)) { $0 + $1.confidence * Float($1.string.count) } / Float(total)
    }

    private static func count(_ text: String, _ match: (UInt32) -> Bool) -> Int {
        text.unicodeScalars.reduce(0) { $0 + (match($1.value) ? 1 : 0) }
    }

    private static func letters(_ text: String) -> Int {
        text.unicodeScalars.reduce(0) { $0 + (CharacterSet.letters.contains($1) ? 1 : 0) }
    }

    static func isHangul(_ v: UInt32) -> Bool { (0xAC00...0xD7A3).contains(v) || (0x3131...0x318E).contains(v) }

    /// 가나(일본어) 또는 한자(중국어·일본어)
    static func isKanaOrHan(_ v: UInt32) -> Bool {
        (0x3040...0x30FF).contains(v) || (0x4E00...0x9FFF).contains(v) || (0x3400...0x4DBF).contains(v)
    }

    /// 고품질 보간으로 키운다
    static func scaled(_ image: CGImage, by factor: CGFloat) -> CGImage {
        guard factor > 1 else { return image }
        let width = Int(CGFloat(image.width) * factor), height = Int(CGFloat(image.height) * factor)
        guard let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return image }
        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return ctx.makeImage() ?? image
    }
}

@MainActor
public enum OCRRunner {
    /// 인식 → NFC 정규화 → 클립보드 → 미리보기 안내
    /// 돌려주는 값: 클립보드에 넣었는지 (단축어에 성공·실패를 알릴 때 쓴다)
    @discardableResult
    public static func recognizeAndCopy(_ image: CGImage) async -> Bool {
        do {
            let text = try await withProgress { try await OCRWorker.shared.recognizeText(image) }.precomposedStringWithCanonicalMapping
            guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                Toast.show(L("글자를 찾지 못했습니다", "No text found"))
                return false
            }
            PasteboardWriter.copy(text, origin: .ocr)
            let preview = text.count > 120 ? String(text.prefix(120)) + "…" : text
            Toast.show(L("텍스트를 클립보드에 복사했습니다", "Text copied to the clipboard"), content: preview, duration: 3,
                       actions: linkActions(text))
            return true
        } catch {
            Toast.show(L("텍스트 추출 실패: \(error.localizedDescription)", "Text recognition failed: \(error.localizedDescription)"))
            return false
        }
    }

    /// 인식이 1초 넘게 걸리면 "읽는 중" 안내를 띄우고, 끝나면 그 안내만 닫는다.
    /// 업데이트 직후처럼 macOS가 인식 모델을 준비하는 동안(수십 초) 멈춘 것처럼 보이지 않게.
    static func withProgress<T>(_ work: () async throws -> T) async throws -> T {
        let shown = ProgressFlag()
        let notice = Task { @MainActor in
            try await Task.sleep(for: .seconds(1))
            shown.value = true
            Toast.show(L("글자를 읽는 중…", "Reading text…"), duration: OCRWorker.timeoutSeconds)
        }
        defer {
            notice.cancel()
            if shown.value { Toast.hide() }
        }
        return try await work()
    }

    private final class ProgressFlag { var value = false }

    /// 글 속 웹 주소마다 "열기" 단추 (누를 때만 기본 브라우저로 연다)
    static func linkActions(_ text: String) -> [Toast.Action] {
        let logger = Logger(subsystem: "dev.polymac", category: "ocr")
        let links = LinkDetector.links(in: text)
        logger.info("ocr result chars=\(text.count) links=\(links.count)")
        return links.map { url in
            Toast.Action(LinkDetector.title(url)) {
                logger.notice("open link from OCR result host=\(url.host ?? "", privacy: .public)")
                NSWorkspace.shared.open(url)
            }
        }
    }

    /// 표 인식 → 표 형식에 따라 TSV(+ 서식 앱용 HTML 표) 또는 Markdown. 표가 없으면 일반 텍스트로.
    @discardableResult
    public static func recognizeTableAndCopy(_ image: CGImage, format: TableFormat = .current) async -> Bool {
        guard TableRecognizer.isAvailable else {
            Toast.show(L("표 인식은 macOS 26 이상에서 됩니다 — 일반 텍스트로 복사합니다", "Table recognition needs macOS 26 or later — copying as plain text"))
            return await recognizeAndCopy(image)
        }
        do {
            let tables = try await withProgress { try await OCRWorker.shared.recognizeTables(image) }
            guard !tables.isEmpty else {
                Toast.show(L("표를 찾지 못해 일반 텍스트로 복사합니다", "No table found — copying as plain text"))
                return await recognizeAndCopy(image)
            }
            let text = tables.map { $0.text(format) }.joined(separator: "\n\n")
            if format == .tsv {
                PasteboardWriter.copy(text, html: tables.map(\.html).joined(separator: "<br>"), origin: .ocr)
            } else {
                PasteboardWriter.copy(text, origin: .ocr)
            }
            let shape = tables.map { "\($0.rows.count)×\($0.columnCount)" }.joined(separator: ", ")
            let title = format == .tsv
                ? L("표(\(shape))를 복사했습니다 — 엑셀·Numbers·구글 시트에 붙여넣기", "Copied the table (\(shape)) — paste into Excel, Numbers or Sheets")
                : L("표(\(shape))를 Markdown으로 복사했습니다", "Copied the table (\(shape)) as Markdown")
            Toast.show(title, content: text.count > 160 ? String(text.prefix(160)) + "…" : text, duration: 3)
            return true
        } catch {
            Toast.show(L("표 인식 실패: \(error.localizedDescription)", "Table recognition failed: \(error.localizedDescription)"))
            return false
        }
    }
}
