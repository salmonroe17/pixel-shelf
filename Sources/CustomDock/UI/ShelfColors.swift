import SwiftUI

extension RGB {
    var color: Color { Color(.sRGB, red: r, green: g, blue: b, opacity: 1) }
}

/// A Pixel Type palette.
struct Palette {
    var id: String, name: String
    var bg: RGB, fill: RGB, fill2: RGB, hi: RGB, shade: RGB, shadow: RGB, outline: RGB

    static let all: [Palette] = PaletteData.all.map { p in
        Palette(id: p[0], name: p[1], bg: RGB(hex: p[2]), fill: RGB(hex: p[3]), fill2: RGB(hex: p[4]),
                hi: RGB(hex: p[5]), shade: RGB(hex: p[6]), shadow: RGB(hex: p[7]), outline: RGB(hex: p[8]))
    }

    /// The seasonal designs and extra colour schemes, in the same shape.
    static let designs: [Palette] = Designs.all.map { d in
        Palette(id: d.id, name: d.name, bg: RGB(hex: d.colors[0]), fill: RGB(hex: d.colors[1]), fill2: RGB(hex: d.colors[2]),
                hi: RGB(hex: d.colors[3]), shade: RGB(hex: d.colors[4]), shadow: RGB(hex: d.colors[5]), outline: RGB(hex: d.colors[6]))
    }

    static func named(_ id: String) -> Palette {
        all.first { $0.id == id } ?? designs.first { $0.id == id } ?? all.first { $0.id == "slate" }!
    }
}

/// The colours of one shelf style.
struct ShelfColors {
    var top: RGB, dither: RGB, back: RGB, lip: RGB
    var front: RGB, frontTop: RGB, frontBottom: RGB
    var dot: RGB, text: RGB, groove: RGB
    var panel: RGB, panelRim: RGB, panelText: RGB, accent: RGB

    static func resolve(style: String, dark: Bool) -> ShelfColors {
        let p = Palette.named(style)
        if p.id == "slate" {
            // The default: a dark slab with a lighter top face. Light mode swaps to a pale slab.
            if dark {
                return ShelfColors(top: p.outline.mix(p.shade, 0.45), dither: p.outline.mix(p.shade, 0.75),
                                   back: p.outline, lip: p.fill2,
                                   front: p.bg, frontTop: p.outline, frontBottom: p.shadow,
                                   dot: p.hi, text: p.fill, groove: p.bg,
                                   panel: p.bg, panelRim: p.fill2, panelText: p.hi, accent: p.fill)
            }
            return ShelfColors(top: p.fill, dither: p.hi, back: p.fill2, lip: p.hi,
                               front: p.fill2, frontTop: p.fill2.mix(p.fill, 0.5), frontBottom: p.shade,
                               dot: p.bg, text: p.bg, groove: p.fill2,
                               panel: p.fill.mix(p.hi, 0.5), panelRim: p.shade, panelText: p.bg, accent: p.outline)
        }
        return ShelfColors(top: p.shade, dither: p.shade.mix(p.fill2, 0.45), back: p.shade.mix(p.shadow, 0.35), lip: p.fill,
                           front: p.bg.mix(p.shade, 0.25), frontTop: p.bg.mix(p.shade, 0.5), frontBottom: p.shadow,
                           dot: p.hi, text: p.hi, groove: p.shade.mix(p.shadow, 0.5),
                           panel: p.bg, panelRim: p.fill, panelText: p.hi, accent: p.fill)
    }
}
