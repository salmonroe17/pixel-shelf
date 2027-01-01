import SwiftUI

/// A font made of text grids, the same format the Pixel Type library uses.
struct PixelFont {
    var height: Int
    var spacing: Int
    var space: Int
    var glyphs: [Character: [String]]

    static let gummy = PixelFont(height: GummyData.height, spacing: GummyData.spacing,
                                 space: GummyData.space, glyphs: GummyData.glyphs)

    /// 3 by 5 digits for the memory number. Drawn for the dock, in the Pixel Type grid format.
    static let tiny = PixelFont(height: 5, spacing: 1, space: 2, glyphs: [
        "0": ["###", "#.#", "#.#", "#.#", "###"],
        "1": [".#.", "##.", ".#.", ".#.", "###"],
        "2": ["###", "..#", "###", "#..", "###"],
        "3": ["###", "..#", "###", "..#", "###"],
        "4": ["#.#", "#.#", "###", "..#", "..#"],
        "5": ["###", "#..", "###", "..#", "###"],
        "6": ["###", "#..", "###", "#.#", "###"],
        "7": ["###", "..#", "..#", "..#", "..#"],
        "8": ["###", "#.#", "###", "#.#", "###"],
        "9": ["###", "#.#", "###", "..#", "###"],
        ".": [".", ".", ".", ".", "#"],
        "G": ["###", "#..", "#.#", "#.#", "###"],
        "M": ["#.#", "###", "###", "#.#", "#.#"],
        "K": ["#.#", "#.#", "##.", "#.#", "#.#"],
        "/": ["..#", "..#", ".#.", "#..", "#.."],
    ])

    /// Drops accents and any character the font has no drawing for.
    func clean(_ text: String) -> String {
        let folded = text.applyingTransform(.stripDiacritics, reverse: false) ?? text
        return String(folded.filter { $0 == " " || glyphs[$0] != nil })
    }

    func width(_ text: String, px: CGFloat) -> CGFloat {
        var cells = 0
        for (i, ch) in text.enumerated() {
            if i > 0 { cells += spacing }
            cells += ch == " " ? space : (glyphs[ch]?.first?.count ?? 0)
        }
        return CGFloat(cells) * px
    }

    func lineHeight(px: CGFloat) -> CGFloat { CGFloat(height) * px }

    /// One path holding every lit pixel, with `origin` at the top left.
    func path(_ text: String, origin: CGPoint, px: CGFloat) -> Path {
        var path = Path()
        var column = 0
        for (i, ch) in text.enumerated() {
            if i > 0 { column += spacing }
            if ch == " " { column += space; continue }
            guard let rows = glyphs[ch] else { continue }
            for (y, row) in rows.enumerated() {
                var runStart: Int?
                let chars = Array(row)
                for x in 0...chars.count {
                    let lit = x < chars.count && chars[x] == "#"
                    if lit, runStart == nil { runStart = x }
                    if !lit, let start = runStart {
                        path.addRect(CGRect(x: origin.x + CGFloat(column + start) * px,
                                            y: origin.y + CGFloat(y) * px,
                                            width: CGFloat(x - start) * px, height: px))
                        runStart = nil
                    }
                }
            }
            column += rows.first?.count ?? 0
        }
        return path
    }
}

/// Shows a line of pixel text as a view.
struct PixelLabel: View {
    var text: String
    var px: CGFloat = Tokens.Label.px
    var color: Color = .white
    var font: PixelFont = .gummy

    var body: some View {
        let clean = font.clean(text)
        Canvas { ctx, _ in
            ctx.fill(font.path(clean, origin: .zero, px: px), with: .color(color))
        }
        .frame(width: max(1, font.width(clean, px: px)), height: font.lineHeight(px: px))
        .accessibilityLabel(text)
    }
}
