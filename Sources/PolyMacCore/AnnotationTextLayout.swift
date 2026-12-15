import AppKit

extension NSAttributedString.Key {
    // 한글은 글꼴이 저절로 바뀌어 .font만 보고는 고른 모양을 알 수 없어, 고른 값을 따로 적어 둔다
    static let polymacBold = NSAttributedString.Key("dev.polymac.bold")
    /// 확대하기 전의 글자 크기 (CGFloat)
    static let polymacSize = NSAttributedString.Key("dev.polymac.size")
    /// 글꼴 모음 이름. 시스템 글꼴은 빈 문자열
    static let polymacFamily = NSAttributedString.Key("dev.polymac.family")
}

/// 글자 뒤에 반대색 테두리를 깔고 그 위에 글자를 그린다 — 어떤 바탕에서도 보이면서 글자의 색과 획은 그대로 남는다.
/// 입력 칸과 확정한 글자가 함께 써서, 확정해도 글자가 움직이거나 달라지지 않는다.
final class OutlinedLayoutManager: NSLayoutManager {
    private var drawsOutline = false

    override func drawGlyphs(forGlyphRange glyphsToShow: NSRange, at origin: NSPoint) {
        // 테두리를 전부 깐 다음 글자를 그린다 (옆 글자의 테두리가 글자를 덮지 않게)
        drawsOutline = true
        super.drawGlyphs(forGlyphRange: glyphsToShow, at: origin)
        drawsOutline = false
        super.drawGlyphs(forGlyphRange: glyphsToShow, at: origin)
    }

    override func showCGGlyphs(_ glyphs: UnsafePointer<CGGlyph>, positions: UnsafePointer<CGPoint>, count glyphCount: Int, font: NSFont,
                               textMatrix: CGAffineTransform, attributes: [NSAttributedString.Key: Any] = [:], in context: CGContext) {
        let color = attributes[.foregroundColor] as? NSColor ?? .black
        // 볼드인데 (대신 쓰인) 글꼴에 굵은 모양이 없으면 글자색 테두리로 굵게
        let thickens = attributes[.polymacBold] as? Bool == true && !font.fontDescriptor.symbolicTraits.contains(.bold)
        let extra = thickens ? font.pointSize * 0.05 : 0
        context.saveGState()
        context.setLineJoin(.round)
        if drawsOutline {
            context.setTextDrawingMode(.stroke)
            context.setStrokeColor(Self.outline(for: color).cgColor)
            context.setLineWidth(font.pointSize * 0.11 + extra)
        } else if thickens {
            context.setTextDrawingMode(.fillStroke)
            context.setStrokeColor(color.cgColor)
            context.setLineWidth(extra)
        }
        super.showCGGlyphs(glyphs, positions: positions, count: glyphCount, font: font, textMatrix: textMatrix, attributes: attributes, in: context)
        context.restoreGState()
    }

    /// 눈에 보이는 밝기로 고른다 — 빨강·파랑은 흰색, 노랑·흰색은 검정
    static func outline(for color: NSColor) -> NSColor {
        guard let c = color.usingColorSpace(.sRGB) else { return .white }
        let luminance = 0.299 * c.redComponent + 0.587 * c.greenComponent + 0.114 * c.blueComponent
        return (luminance > 0.65 ? NSColor.black : .white).withAlphaComponent(0.9 * c.alphaComponent)
    }
}

/// 꾸민 글자의 자리 잡기
struct AnnotationTextLayout {
    let storage: NSTextStorage
    let manager = OutlinedLayoutManager()
    let container = NSTextContainer(size: NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude))

    init(_ text: NSAttributedString) {
        storage = NSTextStorage(attributedString: text)
        container.lineFragmentPadding = 0
        manager.addTextContainer(container)
        storage.addLayoutManager(manager)
    }

    var size: CGSize {
        manager.ensureLayout(for: container)
        return manager.usedRect(for: container).size
    }

    /// topLeft: 위로 갈수록 커지는 좌표의 첫 줄 왼쪽 위
    func draw(at topLeft: CGPoint, in ctx: CGContext) {
        ctx.saveGState()
        ctx.translateBy(x: topLeft.x, y: topLeft.y)
        ctx.scaleBy(x: 1, y: -1)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
        manager.drawGlyphs(forGlyphRange: manager.glyphRange(for: container), at: .zero)
        NSGraphicsContext.restoreGraphicsState()
        ctx.restoreGState()
    }
}
