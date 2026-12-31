import CoreGraphics
import Foundation

/// The sizes that follow from the settings and the space on screen.
struct DockMetrics: Equatable {
    var icon: CGFloat
    var maxIcon: CGFloat
    /// Size step for stepped hover. Zero means smooth.
    var quantum: CGFloat
    var liftMax: CGFloat
    var panelWidth: CGFloat
    var panelHeight: CGFloat
    /// Where the icons stand, measured from the top of the panel.
    var footY: CGFloat
    var shelfTopY: CGFloat
    var radius: CGFloat { icon * Tokens.Tile.hoverRadiusFactor }

    static func shelfSide() -> CGFloat { Tokens.Shelf.sidePad + CGFloat(Tokens.Shelf.topRows * Tokens.Shelf.slant) * Tokens.Shelf.px }

    static func restWidth(icons: Int, dividers: Int, size: CGFloat) -> CGFloat {
        let count = icons + dividers
        return CGFloat(icons) * size + CGFloat(dividers) * Tokens.Tile.dividerWidth
            + CGFloat(max(0, count - 1)) * Tokens.Tile.gap
    }

    static func make(settings: DockSettings, icons: Int, dividers: Int, maxWidth: CGFloat,
                     scale: CGFloat, reduceMotion: Bool) -> DockMetrics {
        // One icon pixel must cover a whole number of screen pixels, or the art goes uneven.
        let step = CGFloat(settings.pixelGrid) / max(1, scale)
        var size = max(step, (CGFloat(settings.iconSize) / step).rounded() * step)
        while size > step, restWidth(icons: icons, dividers: dividers, size: size) + shelfSide() * 2 + 8 > maxWidth {
            size -= step
        }
        let stepped = settings.hoverStyle != "smooth"
        var maxIcon = size * CGFloat(settings.magnification)
        if stepped { maxIcon = (maxIcon / step).rounded(.down) * step }
        maxIcon = max(size, maxIcon)
        var lift = Tokens.Tile.liftMax
        if reduceMotion { maxIcon = size; lift = 0 }

        let label = CGFloat(GummyData.height) * Tokens.Label.px + Tokens.Label.padY * 2 + Tokens.Label.gapAbove
        let below = Tokens.Shelf.bottomMargin
            + CGFloat(Tokens.Shelf.frontRows + Tokens.Shelf.topRows - Tokens.Shelf.footRow) * Tokens.Shelf.px
        let height = (label + lift + maxIcon + below).rounded(.up)
        let rest = restWidth(icons: icons, dividers: dividers, size: size)
        let width = min(maxWidth, rest + shelfSide() * 2 + (maxIcon - size) * 6 + 24).rounded(.up)
        let foot = height - below
        return DockMetrics(icon: size, maxIcon: maxIcon, quantum: stepped ? step : 0, liftMax: lift,
                           panelWidth: width, panelHeight: height, footY: foot,
                           shelfTopY: foot - CGFloat(Tokens.Shelf.footRow) * Tokens.Shelf.px)
    }
}

struct DockSlot {
    var index: Int
    var isDivider: Bool
    var x: CGFloat
    var size: CGFloat
    var lift: CGFloat
    var midX: CGFloat { x + size / 2 }
}

/// Where every tile sits for a given pointer position.
struct DockLayout {
    var slots: [DockSlot] = []
    var minX: CGFloat = 0
    var maxX: CGFloat = 0
    var restMinX: CGFloat = 0
    var restMaxX: CGFloat = 0

    /// The shelf's widest edges.
    var shelfMinX: CGFloat { ((minX - DockMetrics.shelfSide()) / Tokens.Shelf.px).rounded(.down) * Tokens.Shelf.px }
    var shelfMaxX: CGFloat { ((maxX + DockMetrics.shelfSide()) / Tokens.Shelf.px).rounded(.up) * Tokens.Shelf.px }

    func slot(at x: CGFloat) -> DockSlot? {
        let half = Tokens.Tile.gap / 2
        return slots.first { x >= $0.x - half && x < $0.x + $0.size + half }
    }

    /// The position in the row where something dropped at `x` would land.
    func insertionIndex(at x: CGFloat) -> Int {
        for (i, slot) in slots.enumerated() where x < slot.midX { return i }
        return slots.count
    }

    static func compute(dividers: [Bool], metrics m: DockMetrics, mouseX: CGFloat?, strength: CGFloat) -> DockLayout {
        var layout = DockLayout()
        guard !dividers.isEmpty else {
            layout.minX = m.panelWidth / 2; layout.maxX = m.panelWidth / 2
            layout.restMinX = layout.minX; layout.restMaxX = layout.maxX
            return layout
        }
        let gap = Tokens.Tile.gap
        let restSizes = dividers.map { $0 ? Tokens.Tile.dividerWidth : m.icon }
        let restWidth = restSizes.reduce(0, +) + gap * CGFloat(dividers.count - 1)
        let restStart = ((m.panelWidth - restWidth) / 2).rounded()
        layout.restMinX = restStart
        layout.restMaxX = restStart + restWidth

        var sizes = restSizes
        var lifts = [CGFloat](repeating: 0, count: dividers.count)
        if let mouseX, strength > 0, m.maxIcon > m.icon || m.liftMax > 0 {
            var x = restStart
            for i in dividers.indices {
                let center = x + restSizes[i] / 2
                x += restSizes[i] + gap
                guard !dividers[i] else { continue }
                let t = min(1, abs(mouseX - center) / m.radius)
                let pull = 0.5 * (1 + cos(.pi * t)) * strength
                var size = m.icon + (m.maxIcon - m.icon) * pull
                var lift = m.liftMax * pull
                if m.quantum > 0 {
                    size = (size / m.quantum).rounded() * m.quantum
                    lift = (lift / Tokens.Label.px).rounded() * Tokens.Label.px
                } else {
                    // Whole screen pixels, so nothing shimmers between frames.
                    size = (size * 2).rounded() / 2
                    lift = (lift * 2).rounded() / 2
                }
                sizes[i] = size
                lifts[i] = lift
            }
        }
        let width = sizes.reduce(0, +) + gap * CGFloat(dividers.count - 1)
        var start = restStart
        if let mouseX, width != restWidth {
            // Grow around the pointer so the icon under it stays under it.
            let fraction = min(1, max(0, (mouseX - restStart) / max(1, restWidth)))
            start = ((restStart - (width - restWidth) * fraction) * 2).rounded() / 2
        }
        var x = start
        for i in dividers.indices {
            layout.slots.append(DockSlot(index: i, isDivider: dividers[i], x: x, size: sizes[i], lift: lifts[i]))
            x += sizes[i] + gap
        }
        layout.minX = start
        layout.maxX = start + width
        return layout
    }
}
