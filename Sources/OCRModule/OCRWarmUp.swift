import AppKit
import PolyMacCore
import os

/// 앱이 뜨고 조금 지나 뒤에서 글자 인식 모델을 한 번 준비해 둔다.
///
/// macOS는 Vision 인식 모델을 처음 쓸 때 준비하는데, 그게 첫 번째 읽기 약 17초 + 두 번째 읽기 약 16초 걸린다
/// (2026-12-08 측정). 준비된 뒤에는 0.1~0.2초. 새로 빌드한 실행 파일에서는 매번 그랬고, 같은 인증서로 서명한 앱을
/// 같은 자리에 다시 설치했을 때는 준비된 채였다 — 언제 다시 준비해야 하는지는 macOS가 정하고 알 길이 없다.
/// 그래서 앱이 뜰 때마다 작은 이미지를 일꾼에게 한 번 읽힌다: 준비돼 있으면 1초도 안 걸리고, 일꾼은 60초 뒤 끝나 메모리가 돌아간다.
/// 첫 캡처가 이 준비 시간을 다 기다리지 않게 하려는 것.
enum OCRWarmUp {
    /// 앱이 뜨자마자 다른 준비와 겹치지 않게 조금 기다린다
    static let delaySeconds: Double = 20
    /// 이보다 오래 걸렸으면 macOS가 모델을 새로 준비한 것 — 기록해 둔다
    static let slowSeconds: Double = 5
    private static let logger = Logger(subsystem: "dev.polymac", category: "ocr-warmup")

    /// 정식 앱(일꾼을 쓰는 앱 번들)에서만. 측정용 사본(dev.polymac.budget 등)은 건너뛴다.
    @MainActor
    static func schedule() {
        guard Bundle.main.bundleURL.pathExtension == "app", AppIdentity.separateID == nil else { return }
        Task.detached(priority: .utility) {
            try? await Task.sleep(for: .seconds(delaySeconds))
            guard let image = image() else { return }
            let start = Date()
            do {
                try await OCRWorker.shared.warmUp(image)
                let seconds = Date().timeIntervalSince(start)
                if seconds >= slowSeconds {
                    logger.notice("ocr models prepared in \(seconds, format: .fixed(precision: 1), privacy: .public) s")
                } else {
                    logger.info("ocr models already prepared (\(seconds, format: .fixed(precision: 1), privacy: .public) s)")
                }
            } catch {
                logger.error("ocr warm-up failed: \(String(describing: error), privacy: .public)")
            }
        }
    }

    /// 영어 한 줄 — 한국어가 분명하지 않아 두 번째 읽기(일본어·중국어 모델)까지 준비된다
    static func image() -> CGImage? {
        let size = NSSize(width: 600, height: 80)
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width), pixelsHigh: Int(size.height),
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
              let context = NSGraphicsContext(bitmapImageRep: rep)
        else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        NSColor.white.setFill()
        NSRect(origin: .zero, size: size).fill()
        let attributes: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 32), .foregroundColor: NSColor.black]
        ("PolyMac reads text" as NSString).draw(at: NSPoint(x: 20, y: 20), withAttributes: attributes)
        NSGraphicsContext.restoreGraphicsState()
        return rep.cgImage
    }
}
