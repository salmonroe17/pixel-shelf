import SwiftUI

/// A small picture of the dock wearing one design, for the gallery in Settings. It moves on the effects clock.
struct DesignPicture: View {
    let style: String
    let effect: String
    let moving: Bool
    let dark: Bool
    let model: DockModel
    let panel: PanelState

    var body: some View {
        if moving {
            Moving(picture: self)
        } else {
            frame(at: 31.7)
        }
    }

    private struct Moving: View {
        let picture: DesignPicture
        @ObservedObject private var clock = EffectClock.shared

        var body: some View {
            picture.frame(at: clock.seconds)
                .onAppear { clock.watch() }
                .onDisappear { clock.unwatch() }
        }
    }

    fileprivate func frame(at seconds: Double) -> some View {
        Canvas(rendersAsynchronously: true) { ctx, size in draw(&ctx, size, seconds) }
            .allowsHitTesting(false)
    }

    private func draw(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double) {
        let colors = ShelfColors.resolve(style: style, dark: dark)
        let px = Tokens.Shelf.px
        let icon = Tokens.Settings.galleryIcon
        let count = Tokens.Settings.galleryIcons
        // The shelf: a top face that narrows toward the back, a bright front edge, and the front face.
        let front = CGFloat(Tokens.Shelf.frontRows) * px
        let lipY = size.height - Tokens.Shelf.bottomMargin - front
        let topY = lipY - CGFloat(Tokens.Shelf.topRows) * px
        let left: CGFloat = 6, right = size.width - 6
        for row in 0..<Tokens.Shelf.topRows {
            let inset = CGFloat(Tokens.Shelf.topRows - row) * px
            ctx.fill(Path(CGRect(x: left + inset, y: topY + CGFloat(row) * px, width: right - left - inset * 2, height: px)),
                     with: .color((row == 0 ? colors.back : colors.top).color))
        }
        ctx.fill(Path(CGRect(x: left, y: lipY, width: right - left, height: px)), with: .color(colors.lip.color))
        ctx.fill(Path(CGRect(x: left, y: lipY + px, width: right - left, height: front - px)), with: .color(colors.front.color))

        // A few of the dock's own icons stand on it, so what is behind and what is in front can be told apart.
        let floor = topY + CGFloat(Tokens.Shelf.footRow) * px
        let gap: CGFloat = 8
        let iconsWidth = CGFloat(count) * icon + CGFloat(count - 1) * gap
        let iconsLeft = ((size.width - iconsWidth) / 2).rounded()
        var gaps: [CGFloat] = []
        for i in 1..<count { gaps.append(iconsLeft + CGFloat(i) * (icon + gap) - gap / 2) }
        let stage = EffectRenderer.Stage(left: left, right: right, iconsLeft: iconsLeft, iconsRight: iconsLeft + iconsWidth,
                                         floor: floor, back: topY + px, lip: lipY, iconTop: floor - icon, gaps: gaps)
        func layer(front: Bool, moving: Bool) {
            EffectRenderer(effect: effect, front: front, moving: moving, t: t, model: model, panel: panel).draw(&ctx, on: stage)
        }
        layer(front: false, moving: false)
        layer(front: false, moving: true)
        let apps = model.tiles.filter { $0.kind == .app || $0.kind == .group }.prefix(count)
        for i in 0..<count {
            let rect = CGRect(x: iconsLeft + CGFloat(i) * (icon + gap), y: floor - icon, width: icon, height: icon)
            if i < apps.count, let image = model.icon(for: apps[apps.startIndex + i], colors: colors, design: style) {
                ctx.draw(Image(decorative: image, scale: 1).interpolation(model.settings.pixelated ? .none : .high), in: rect)
            } else {
                ctx.fill(Path(roundedRect: rect.insetBy(dx: 2, dy: 2), cornerRadius: 10), with: .color(colors.lip.color.opacity(0.5)))
            }
        }
        layer(front: true, moving: false)
        layer(front: true, moving: true)
    }
}
