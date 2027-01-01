import SwiftUI

struct DockView: View {
    @ObservedObject var model: DockModel
    @ObservedObject var panel: PanelState
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        // Back to front: the shelf, scenery and motion behind the icons, the icons, scenery and motion in front of them.
        ZStack {
            Canvas(rendersAsynchronously: false) { ctx, _ in
                DockRenderer(model: model, panel: panel, dark: scheme == .dark, shelfOnly: true).draw(&ctx)
            }
            EffectLayer(model: model, panel: panel, front: false, moving: false)
            EffectLayer(model: model, panel: panel, front: false, moving: true)
            Canvas(rendersAsynchronously: false) { ctx, _ in
                DockRenderer(model: model, panel: panel, dark: scheme == .dark).draw(&ctx)
            }
            EffectLayer(model: model, panel: panel, front: true, moving: false)
            EffectLayer(model: model, panel: panel, front: true, moving: true)
        }
    }
}

/// Draws the shelf and everything standing on it.
struct DockRenderer {
    let model: DockModel
    let panel: PanelState
    let dark: Bool
    /// Draws just the shelf, or just what stands on it.
    var shelfOnly = false

    func draw(_ ctx: inout GraphicsContext) {
        let tiles = panel.arranged(model.tiles)
        let m = model.metrics(maxWidth: panel.maxWidth, scale: panel.scale, tiles: tiles)
        let layout = DockLayout.compute(dividers: tiles.map { $0.kind == .divider }, metrics: m,
                                        mouseX: panel.drag == nil ? panel.mouseX : nil, strength: panel.strength)
        let colors = ShelfColors.resolve(style: model.activeStyle, dark: dark)
        if shelfOnly {
            drawShelf(&ctx, layout: layout, m: m, colors: colors)
            return
        }

        let px = Tokens.Shelf.px
        let frontY = m.shelfTopY + CGFloat(Tokens.Shelf.topRows) * px
        // The numbers on the right end of the front edge: the dock's own memory, the whole Mac's, or both.
        var endX = layout.shelfMaxX - px * 3
        for number in model.endNumbers.reversed() {
            let t = Tokens.Tiny.px
            let w = PixelFont.tiny.width(number.text, px: t)
            let origin = CGPoint(x: ((endX - w) / t).rounded() * t,
                                 y: frontY + ((CGFloat(Tokens.Shelf.frontRows) * px - 5 * t) / 2 / t).rounded() * t)
            ctx.fill(PixelFont.tiny.path(number.text, origin: origin, px: t), with: .color(number.color.color))
            endX = origin.x - Tokens.Memory.endGap * t
        }
        if model.dayName != nil {
            // The mark that names the day: a small "i" on the left end of the front edge.
            let r = Self.dayMark(layout: layout, m: m)
            let t = Tokens.Tiny.px
            var mark = Path()
            mark.addRect(CGRect(x: r.midX - t / 2, y: r.minY, width: t, height: t))
            mark.addRect(CGRect(x: r.midX - t / 2, y: r.minY + t * 2, width: t, height: t * 3))
            mark.addRect(CGRect(x: r.midX - t * 1.5, y: r.maxY - t, width: t * 3, height: t))
            ctx.fill(mark, with: .color(colors.dot.color.opacity(panel.dayHover ? 1 : Tokens.DayMark.restOpacity)))
        }
        var dragged: (Tile, DockSlot)?
        let now = CACurrentMediaTime()
        for slot in layout.slots {
            let tile = tiles[slot.index]
            // While tiles slide aside for a drag they are drawn at their gliding position.
            let x = panel.slideX[tile.id] ?? slot.x
            let midX = x + slot.size / 2
            if tile.kind == .divider {
                let dx = ((midX - px / 2) / px).rounded() * px
                ctx.fill(Path(CGRect(x: dx, y: m.shelfTopY + px, width: px, height: CGFloat(Tokens.Shelf.topRows - 2) * px)),
                         with: .color(colors.groove.color))
                continue
            }
            if tile.id == panel.drag?.tileID { dragged = (tile, slot); continue }
            if tile.running {
                let dot = Tokens.Tile.dotSize
                ctx.fill(Path(CGRect(x: (midX - dot.width / 2).rounded(), y: m.shelfTopY + CGFloat(Tokens.Shelf.topRows - 2) * px,
                                     width: dot.width, height: dot.height)),
                         with: .color(colors.dot.color))
            }
            if let text = model.memoryText(for: tile) {
                let t = Tokens.Tiny.px
                let w = PixelFont.tiny.width(text, px: t)
                let origin = CGPoint(x: ((midX - w / 2) / t).rounded() * t,
                                     y: frontY + ((CGFloat(Tokens.Shelf.frontRows) * px - 5 * t) / 2 / t).rounded() * t)
                ctx.fill(PixelFont.tiny.path(text, origin: origin, px: t), with: .color(model.memoryColor(text).color))
            }
            let lift = slot.lift + panel.bounceLift(tile.id, now: now)
            var rect = CGRect(x: x, y: m.footY - slot.size - lift, width: slot.size, height: slot.size)
            if panel.pressedID == tile.id, panel.press > 0 {
                // A pressed icon shrinks toward its feet and springs back on release.
                let k = 1 - Tokens.Motion.pressShrink * panel.press
                rect = CGRect(x: rect.midX - rect.width * k / 2, y: rect.maxY - rect.height * k, width: rect.width * k, height: rect.height * k)
            }
            if panel.drag?.intoID == tile.id {
                // The folder swells to show the app will land in it.
                let k = 1 + Tokens.Motion.dropGrow
                rect = CGRect(x: rect.midX - rect.width * k / 2, y: rect.maxY - rect.height * k, width: rect.width * k, height: rect.height * k)
            }
            drawIcon(&ctx, tile: tile, rect: rect, maxSide: m.maxIcon, colors: colors)
            if let badge = model.badge(for: tile) { drawBadge(&ctx, text: badge, iconRect: rect) }
        }

        if let (tile, slot) = dragged, let drag = panel.drag {
            let rect = CGRect(x: drag.point.x - slot.size / 2, y: drag.point.y - slot.size / 2,
                              width: slot.size, height: slot.size)
            ctx.opacity = drag.toIndex == nil || drag.intoID != nil ? 0.5 : 1
            drawIcon(&ctx, tile: tile, rect: rect, maxSide: m.maxIcon, colors: colors)
            ctx.opacity = 1
        } else if panel.dayHover, let name = model.dayName {
            let r = Self.dayMark(layout: layout, m: m)
            drawLabel(&ctx, text: name, midX: r.midX, above: m.shelfTopY, m: m, colors: colors)
        } else if let id = panel.labelID, panel.labelAlpha > 0,
                  let slot = layout.slots.first(where: { tiles[$0.index].id == id }) {
            ctx.opacity = Double(panel.labelAlpha)
            drawLabel(&ctx, text: tiles[slot.index].name, midX: slot.midX, above: m.footY - slot.size - slot.lift, m: m, colors: colors)
            ctx.opacity = 1
        }
    }

    private func drawIcon(_ ctx: inout GraphicsContext, tile: Tile, rect: CGRect, maxSide: CGFloat, colors: ShelfColors) {
        guard let image = model.icon(for: tile, colors: colors) else { return }
        let d = model.drawable(image, side: rect.width, maxSide: maxSide, scale: panel.scale)
        ctx.draw(Image(decorative: d.image, scale: 1).interpolation(d.smooth ? .high : .none), in: rect)
    }

    private func drawShelf(_ ctx: inout GraphicsContext, layout: DockLayout, m: DockMetrics, colors: ShelfColors) {
        let px = Tokens.Shelf.px
        let left = layout.shelfMinX, right = layout.shelfMaxX
        let rows = Tokens.Shelf.topRows
        var dither = Path()
        for r in 0..<rows {
            let inset = CGFloat((rows - 1 - r) * Tokens.Shelf.slant) * px
            let y = m.shelfTopY + CGFloat(r) * px
            let color = r == 0 ? colors.back : (r == rows - 1 ? colors.lip : colors.top)
            ctx.fill(Path(CGRect(x: left + inset, y: y, width: right - left - inset * 2, height: px)), with: .color(color.color))
            guard r > 0, r < rows - 1 else { continue }
            let first = Int(((left + inset) / px).rounded()), last = Int(((right - inset) / px).rounded())
            for col in first..<last where (col + r * 2) % Tokens.Shelf.ditherStep == 0 {
                dither.addRect(CGRect(x: CGFloat(col) * px, y: y, width: px, height: px))
            }
        }
        ctx.fill(dither, with: .color(colors.dither.color))

        let frontY = m.shelfTopY + CGFloat(rows) * px
        let frontRows = Tokens.Shelf.frontRows
        for k in 0..<frontRows {
            let last = k == frontRows - 1
            let color = k == 0 ? colors.frontTop : (last ? colors.frontBottom : colors.front)
            let inset = last ? px : 0
            ctx.fill(Path(CGRect(x: left + inset, y: frontY + CGFloat(k) * px, width: right - left - inset * 2, height: px)),
                     with: .color(color.color))
        }
    }

    /// Where the day mark sits, in the window's own coordinates. The pointer counts as on it a little way round.
    static func dayMark(layout: DockLayout, m: DockMetrics) -> CGRect {
        let px = Tokens.Shelf.px, t = Tokens.Tiny.px
        let frontY = m.shelfTopY + CGFloat(Tokens.Shelf.topRows) * px
        return CGRect(x: ((layout.shelfMinX + px * 3) / t).rounded() * t,
                      y: frontY + ((CGFloat(Tokens.Shelf.frontRows) * px - 6 * t) / 2 / t).rounded() * t, width: t * 3, height: t * 6)
    }

    private func drawLabel(_ ctx: inout GraphicsContext, text: String, midX: CGFloat, above: CGFloat, m: DockMetrics, colors: ShelfColors) {
        let font = PixelFont.gummy
        let clean = font.clean(text)
        guard !clean.isEmpty else { return }
        let px = Tokens.Label.px
        let w = font.width(clean, px: px) + Tokens.Label.padX * 2
        let h = CGFloat(GummyData.body) * px + Tokens.Label.padY * 2
        var x = ((midX - w / 2) / px).rounded() * px
        x = min(max(2, x), m.panelWidth - w - 2)
        let y = max(0, above - Tokens.Label.gapAbove - h)
        var plate = Path()
        plate.addRect(CGRect(x: x + px, y: y, width: w - px * 2, height: h))
        plate.addRect(CGRect(x: x, y: y + px, width: w, height: h - px * 2))
        ctx.fill(plate, with: .color(colors.panel.color))
        ctx.fill(font.path(clean, origin: CGPoint(x: x + Tokens.Label.padX, y: y + Tokens.Label.padY), px: px),
                 with: .color(colors.panelText.color))
    }

    private func drawBadge(_ ctx: inout GraphicsContext, text: String, iconRect: CGRect) {
        BadgeArt.draw(&ctx, text: text, style: model.settings.badgeStyle, iconRect: iconRect)
    }
}

/// The red notification mark on an icon, on the dock and in a drawer.
enum BadgeArt {
    static func draw(_ ctx: inout GraphicsContext, text: String, style: String, iconRect: CGRect) {
        let t = Tokens.Tiny.px
        let red = RGB(hex: Tokens.Badge.color).color
        let shown = style == "dot" ? "" : String(text.filter { PixelFont.tiny.glyphs[$0] != nil }.prefix(3))
        if shown.isEmpty {
            // A pixel circle: rows that widen toward the middle.
            let n = Tokens.Badge.dotSide
            let x = iconRect.maxX - CGFloat(n) * t + t * 2, y = iconRect.minY - t * 2
            var circle = Path()
            for row in 0..<n {
                let edge = min(row, n - 1 - row)
                let inset = edge == 0 ? 2 : (edge == 1 ? 1 : 0)
                circle.addRect(CGRect(x: x + CGFloat(inset) * t, y: y + CGFloat(row) * t, width: CGFloat(n - inset * 2) * t, height: t))
            }
            ctx.fill(circle, with: .color(red))
            return
        }
        let w = max(PixelFont.tiny.width(shown, px: t), t * 3) + t * 4
        let h = t * 9
        let x = iconRect.maxX - w + t * 2, y = iconRect.minY - t * 2
        var plate = Path()
        plate.addRect(CGRect(x: x + t, y: y, width: w - t * 2, height: h))
        plate.addRect(CGRect(x: x, y: y + t, width: w, height: h - t * 2))
        ctx.fill(plate, with: .color(red))
        ctx.fill(PixelFont.tiny.path(shown, origin: CGPoint(x: x + t * 2, y: y + t * 2), px: t), with: .color(.white))
    }
}
