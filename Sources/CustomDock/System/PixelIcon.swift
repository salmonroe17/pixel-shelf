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

    /// Four small icons on a plate: the look of an app group.
    static func groupIcon(members: [CGImage], grid: Int, plate: RGB, rim: RGB) -> CGImage? {
        guard let ctx = bitmap(grid, grid) else { return nil }
        ctx.interpolationQuality = .none
        let g = CGFloat(grid)
        ctx.setFillColor(rim.cgColor)
        ctx.fill(CGRect(x: 1, y: 0, width: g - 2, height: g))
        ctx.fill(CGRect(x: 0, y: 1, width: g, height: g - 2))
        ctx.setFillColor(plate.cgColor)
        ctx.fill(CGRect(x: 2, y: 1, width: g - 4, height: g - 2))
        ctx.fill(CGRect(x: 1, y: 2, width: g - 2, height: g - 4))
        let inset = CGFloat(max(2, grid / 10))
        let gap = CGFloat(max(1, grid / 16))
        let cell = ((g - inset * 2 - gap) / 2).rounded(.down)
        for (i, member) in members.prefix(4).enumerated() {
            let col = CGFloat(i % 2), row = CGFloat(i / 2)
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
