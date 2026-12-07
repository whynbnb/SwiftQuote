import AppKit
import CoreText

/// Tints color glyphs using the system emoji artwork, without changing the stored text.
@MainActor
enum MonochromeEmoji {
    private static let attachments: NSCache<NSString, NSTextAttachment> = {
        let cache = NSCache<NSString, NSTextAttachment>()
        cache.totalCostLimit = 512 * 1024
        cache.countLimit = 128
        return cache
    }()

    static func tint(_ text: NSAttributedString) -> NSAttributedString {
        // Most date titles have no emoji, even with the option enabled.
        guard text.string.unicodeScalars.contains(where: {
            ($0.value >= 0x80 && $0.properties.isEmoji) || $0.value == 0x20E3
        }) else { return text }

        let original = text.string as NSString
        var replacements: [(NSRange, NSAttributedString)] = []
        let line = CTLineCreateWithAttributedString(text)
        for run in CTLineGetGlyphRuns(line) as? [CTRun] ?? [] {
            let attributes = CTRunGetAttributes(run) as NSDictionary
            // Core Text resolves the actual fallback font, including text-style variation selectors.
            guard let fontAttribute = attributes[kCTFontAttributeName] else { continue }
            let font = fontAttribute as! CTFont
            guard CTFontGetSymbolicTraits(font).contains(.traitColorGlyphs) else { continue }
            let runRange = CTRunGetStringRange(run)
            let end = runRange.location + runRange.length
            var index = runRange.location
            while index < end {
                let range = original.rangeOfComposedCharacterSequence(at: index)
                index = NSMaxRange(range)
                guard range.location >= runRange.location, index <= end else { continue }
                let styling = text.attributes(at: range.location, effectiveRange: nil)
                let tracking = CGFloat((styling[.kern] as? NSNumber)?.doubleValue ?? 0)
                guard let color = (styling[.foregroundColor] as? NSColor)?.usingColorSpace(.sRGB),
                      let attachment = attachment(for: original.substring(with: range), font: font,
                                                  color: color, tracking: tracking)
                else { continue }
                let replacement = NSMutableAttributedString(attachment: attachment)
                replacement.addAttributes(styling, range: NSRange(location: 0, length: 1))
                replacements.append((range, replacement))
            }
        }
        guard !replacements.isEmpty else { return text }
        let result = NSMutableAttributedString(attributedString: text)
        result.beginEditing()
        for (range, replacement) in replacements.sorted(by: { $0.0.location > $1.0.location }) {
            result.replaceCharacters(in: range, with: replacement)
        }
        result.endEditing()
        return result
    }

    private static func attachment(for emoji: String, font: CTFont,
                                   color: NSColor, tracking: CGFloat) -> NSTextAttachment? {
        let key = "\(CTFontCopyPostScriptName(font)):\(CTFontGetSize(font)):\(tracking):\(color.hexString):\(emoji)" as NSString
        if let cached = attachments.object(forKey: key) { return cached }

        let line = CTLineCreateWithAttributedString(NSAttributedString(string: emoji, attributes: [.font: font]))
        var ascent: CGFloat = 0
        var descent: CGFloat = 0
        let width = CTLineGetTypographicBounds(line, &ascent, &descent, nil)
        let height = ascent + descent
        guard width > 0, height > 0 else { return nil }
        let scale: CGFloat = 2
        let pixelWidth = Int(ceil(width * scale))
        let pixelHeight = Int(ceil(height * scale))
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: pixelWidth, height: pixelHeight, bitsPerComponent: 8,
                                bytesPerRow: 0, space: colorSpace,
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                                    | CGBitmapInfo.byteOrder32Big.rawValue),
              let data = context.data else { return nil }
        context.scaleBy(x: scale, y: scale)
        context.textPosition = CGPoint(x: 0, y: descent)
        CTLineDraw(line, context)

        // Keep the glyph's light/dark detail using different opacities of the same tint.
        let dataBytes = data.assumingMemoryBound(to: UInt8.self)
        let red = color.redComponent
        let green = color.greenComponent
        let blue = color.blueComponent
        let lightTint = 0.2126 * red + 0.7152 * green + 0.0722 * blue > 0.5
        for row in 0..<pixelHeight {
            for column in 0..<pixelWidth {
                let pixel = dataBytes.advanced(by: row * context.bytesPerRow + column * 4)
                let alpha = Double(pixel[3])
                guard alpha > 0 else { continue }
                let luminance = 0.2126 * Double(pixel[0]) + 0.7152 * Double(pixel[1]) + 0.0722 * Double(pixel[2])
                let strength = lightTint ? luminance : alpha - luminance
                let tintedAlpha = (0.28 * alpha + 0.72 * max(0, strength)) * color.alphaComponent
                pixel[0] = UInt8((red * tintedAlpha).rounded())
                pixel[1] = UInt8((green * tintedAlpha).rounded())
                pixel[2] = UInt8((blue * tintedAlpha).rounded())
                pixel[3] = UInt8(tintedAlpha.rounded())
            }
        }
        guard let raster = context.makeImage() else { return nil }

        // AppKit measures attachment bounds directly; it doesn't apply .kern to their width.
        let advance = max(0, width + tracking)
        let attachment = NSTextAttachment()
        attachment.image = NSImage(size: CGSize(width: advance, height: height), flipped: false) { _ in
            guard let graphics = NSGraphicsContext.current else { return false }
            graphics.cgContext.draw(raster, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        attachment.bounds = CGRect(x: 0, y: -descent, width: advance, height: height)
        attachments.setObject(attachment, forKey: key, cost: context.bytesPerRow * pixelHeight)
        return attachment
    }
}
