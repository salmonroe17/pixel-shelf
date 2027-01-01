import AppKit

/// Turns any icon into a small hard-edged pixel image.
enum PixelIcon {
    /// Shrinks `image` to a `grid` by `grid` bitmap: trims the empty margin, removes soft edges
    /// and cuts the colours down to a few steps per channel.
    static func pixelate(_ image: NSImage, grid: Int) -> CGImage? {
        let source = Tokens.Icon.sourceSize
        var rect = CGRect(x: 0, y: 0, width: source, height: source)
        guard let cg = image.cgImage(forProposedRect: &rect, context: nil, hints: nil),
              let big = bitmap(source, source) else { return nil }
        big.interpolationQuality = .high
        big.draw(cg, in: CGRect(x: 0, y: 0, width: source, height: source))
        guard let bigData = big.data, let bigImage = big.makeImage() else { return nil }

        let crop = opaqueSquare(bigData.assumingMemoryBound(to: UInt8.self), size: source)
        guard let cropped = bigImage.cropping(to: crop), let small = bitmap(grid, grid) else { return nil }
        small.interpolationQuality = .high
        small.draw(cropped, in: CGRect(x: 0, y: 0, width: grid, height: grid))
        guard let data = small.data else { return nil }

        let p = data.assumingMemoryBound(to: UInt8.self)
        let steps = Double(Tokens.Icon.colorLevels - 1)
        for i in 0..<(grid * grid) {
            let o = i * 4
            let a = p[o + 3]
            if a < Tokens.Icon.alphaCutoff {
                p[o] = 0; p[o + 1] = 0; p[o + 2] = 0; p[o + 3] = 0
                continue
            }
            for c in 0..<3 {
                let straight = min(1, Double(p[o + c]) / Double(a))
                p[o + c] = UInt8((straight * steps).rounded() / steps * 255)
            }
            p[o + 3] = 255
        }
        return small.makeImage()
    }

    /// The icon at full quality, with only the empty margin trimmed. Used when pixelating is off.
    static func smooth(_ image: NSImage) -> CGImage? {
        let source = Tokens.Icon.sourceSize
        var rect = CGRect(x: 0, y: 0, width: source, height: source)
        guard let cg = image.cgImage(forProposedRect: &rect, context: nil, hints: nil),
              let big = bitmap(source, source) else { return nil }
        big.interpolationQuality = .high
        big.draw(cg, in: CGRect(x: 0, y: 0, width: source, height: source))
        guard let data = big.data, let bigImage = big.makeImage(),
              let cropped = bigImage.cropping(to: opaqueSquare(data.assumingMemoryBound(to: UInt8.self), size: source)),
              let out = bitmap(Tokens.Icon.smoothSize, Tokens.Icon.smoothSize) else { return nil }
        out.interpolationQuality = .high
        out.draw(cropped, in: CGRect(x: 0, y: 0, width: Tokens.Icon.smoothSize, height: Tokens.Icon.smoothSize))
        return out.makeImage()
    }

    /// The same picture in black, white and greys.
    static func gray(_ image: CGImage) -> CGImage? {
        guard let ctx = bitmap(image.width, image.height) else { return nil }
        ctx.interpolationQuality = .none
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        guard let data = ctx.data else { return nil }
        let p = data.assumingMemoryBound(to: UInt8.self)
        for i in 0..<(image.width * image.height) {
            let o = i * 4
            // Colours here are already multiplied by alpha, so the weighted sum stays correct.
            let luma = UInt8(min(255, 0.299 * Double(p[o]) + 0.587 * Double(p[o + 1]) + 0.114 * Double(p[o + 2])))
            p[o] = luma; p[o + 1] = luma; p[o + 2] = luma
        }
        return ctx.makeImage()
    }

    /// The icon redrawn in shades of one colour: dark where it was dark, the colour in the middle, near white where it was bright.
    static func tinted(_ image: CGImage, color: RGB) -> CGImage? {
        guard let ctx = bitmap(image.width, image.height) else { return nil }
        ctx.interpolationQuality = .none
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        guard let data = ctx.data else { return nil }
        let p = data.assumingMemoryBound(to: UInt8.self)
        let dark = color.mix(RGB(0, 0, 0), 0.75), light = color.mix(RGB(1, 1, 1), 0.85)
        for i in 0..<(image.width * image.height) {
            let o = i * 4
            let a = Double(p[o + 3]) / 255
            guard a > 0 else { continue }
            let luma = min(1, (0.299 * Double(p[o]) + 0.587 * Double(p[o + 1]) + 0.114 * Double(p[o + 2])) / 255 / a)
            let c = luma < 0.5 ? dark.mix(color, luma * 2) : color.mix(light, (luma - 0.5) * 2)
            p[o] = UInt8(c.r * a * 255); p[o + 1] = UInt8(c.g * a * 255); p[o + 2] = UInt8(c.b * a * 255)
        }
        return ctx.makeImage()
    }

    /// The colour that stands out most in an icon: its vivid pixels count for more than its greys.
    static func dominantColor(_ image: CGImage) -> RGB {
        let n = 24
        guard let ctx = bitmap(n, n) else { return RGB(hex: "#5a6a80") }
        ctx.interpolationQuality = .medium
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: n, height: n))
        guard let data = ctx.data else { return RGB(hex: "#5a6a80") }
        let p = data.assumingMemoryBound(to: UInt8.self)
        var r = 0.0, g = 0.0, b = 0.0, total = 0.0
        for i in 0..<(n * n) {
            let o = i * 4
            let a = Double(p[o + 3]) / 255
            guard a > 0.5 else { continue }
            let pr = Double(p[o]) / 255 / a, pg = Double(p[o + 1]) / 255 / a, pb = Double(p[o + 2]) / 255 / a
            let hi = max(pr, pg, pb), lo = min(pr, pg, pb)
            let weight = 0.02 + (hi - lo) * (hi - lo)
            r += pr * weight; g += pg * weight; b += pb * weight; total += weight
        }
        return total > 0 ? RGB(min(1, r / total), min(1, g / total), min(1, b / total)) : RGB(hex: "#5a6a80")
    }

    /// A coloured plate with two letters in the Gummy pixel font, and optionally a small copy of the icon above them.
    static func letters(_ text: String, color: RGB, glyphs: [Character: [String]], small: CGImage?) -> CGImage? {
        let n = Tokens.Icon.letterGrid
        guard let ctx = bitmap(n, n), let data = ctx.data else { return nil }
        let p = data.assumingMemoryBound(to: UInt8.self)
        func set(_ x: Int, _ y: Int, _ c: RGB) {
            guard x >= 0, y >= 0, x < n, y < n else { return }
            let o = (y * n + x) * 4
            p[o] = UInt8(c.r * 255); p[o + 1] = UInt8(c.g * 255); p[o + 2] = UInt8(c.b * 255); p[o + 3] = 255
        }
        // The plate: clipped corners, a lighter top row and a darker foot, so it reads as a solid block.
        let corner = 3
        for y in 0..<n {
            for x in 0..<n {
                let dx = min(x, n - 1 - x), dy = min(y, n - 1 - y)
                if dx + dy < corner { continue }
                let shade = y < 2 ? color.mix(RGB(1, 1, 1), 0.3) : (y >= n - 3 ? color.mix(RGB(0, 0, 0), 0.35) : color)
                set(x, y, shade)
            }
        }
        let luma = 0.299 * color.r + 0.587 * color.g + 0.114 * color.b
        let ink = luma > 0.62 ? RGB(hex: "#1f1f24") : RGB(1, 1, 1)
        if let small, let sctx = bitmap(16, 16), let sdata = { () -> UnsafeMutableRawPointer? in
            sctx.interpolationQuality = .medium
            sctx.draw(small, in: CGRect(x: 0, y: 0, width: 16, height: 16))
            return sctx.data
        }() {
            let sp = sdata.assumingMemoryBound(to: UInt8.self)
            for y in 0..<16 {
                for x in 0..<16 {
                    let o = (y * 16 + x) * 4
                    let a = Double(sp[o + 3])
                    guard a > 127 else { continue }
                    set(8 + x, 2 + y, RGB(Double(sp[o]) / a, Double(sp[o + 1]) / a, Double(sp[o + 2]) / a))
                }
            }
        }
        let chars = Array(text.prefix(2)).filter { glyphs[$0] != nil }
        let widths = chars.map { glyphs[$0]?.first?.count ?? 0 }
        let total = widths.reduce(0, +) + max(0, chars.count - 1)
        var x0 = (n - total) / 2
        let y0 = small == nil ? (n - GummyData.body) / 2 : 19
        for (i, ch) in chars.enumerated() {
            for (y, row) in (glyphs[ch] ?? []).enumerated() {
                for (x, cell) in row.enumerated() where cell == "#" { set(x0 + x, y0 + y, ink) }
            }
            x0 += widths[i] + 1
        }
        return ctx.makeImage()
    }

    /// Four small icons on a plate: the look of a folder with no icon of its own.
    /// `across` is how many icons sit side by side: 2 for four apps, 3 for nine, 1 for a single large one.
    static func groupIcon(members: [CGImage], grid: Int, plate: RGB, rim: RGB, smooth: Bool = false, across: Int = 2) -> CGImage? {
        guard let ctx = bitmap(grid, grid) else { return nil }
        ctx.interpolationQuality = smooth ? .high : .none
        let g = CGFloat(grid)
        ctx.setFillColor(rim.cgColor)
        ctx.fill(CGRect(x: 1, y: 0, width: g - 2, height: g))
        ctx.fill(CGRect(x: 0, y: 1, width: g, height: g - 2))
        ctx.setFillColor(plate.cgColor)
        ctx.fill(CGRect(x: 2, y: 1, width: g - 4, height: g - 2))
        ctx.fill(CGRect(x: 1, y: 2, width: g - 2, height: g - 4))
        let inset = CGFloat(max(2, grid / 10))
        let gap = CGFloat(max(1, grid / 16))
        let n = CGFloat(max(1, across))
        let cell = ((g - inset * 2 - gap * (n - 1)) / n).rounded(.down)
        for (i, member) in members.prefix(across * across).enumerated() {
            let col = CGFloat(i % across), row = CGFloat(i / across)
            // CoreGraphics counts rows from the bottom, so the first row goes on top.
            let y = g - inset - cell - row * (cell + gap)
            ctx.draw(member, in: CGRect(x: inset + col * (cell + gap), y: y, width: cell, height: cell))
        }
        return ctx.makeImage()
    }

    /// Loads a replacement image as is. Its own pixels are kept.
    static func load(_ url: URL) -> CGImage? {
        guard let image = NSImage(contentsOf: url) else { return nil }
        var rect = CGRect(origin: .zero, size: image.size)
        return image.cgImage(forProposedRect: &rect, context: nil, hints: nil)
    }

    private static func bitmap(_ w: Int, _ h: Int) -> CGContext? {
        CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    }

    /// The smallest square holding everything that is not see-through.
    private static func opaqueSquare(_ p: UnsafeMutablePointer<UInt8>, size: Int) -> CGRect {
        var minX = size, minY = size, maxX = -1, maxY = -1
        for y in 0..<size {
            for x in 0..<size where p[(y * size + x) * 4 + 3] > 40 {
                minX = min(minX, x); maxX = max(maxX, x)
                minY = min(minY, y); maxY = max(maxY, y)
            }
        }
        guard maxX >= minX, maxY >= minY else { return CGRect(x: 0, y: 0, width: size, height: size) }
        let side = max(maxX - minX, maxY - minY) + 1
        let cx = (minX + maxX + 1) / 2, cy = (minY + maxY + 1) / 2
        let x = min(max(0, cx - side / 2), size - side)
        let y = min(max(0, cy - side / 2), size - side)
        return CGRect(x: x, y: y, width: side, height: side)
    }
}
