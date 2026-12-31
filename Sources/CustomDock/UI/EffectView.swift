import SwiftUI

/// Ticks a few times a second while an effect is showing. Shared by the back and front layers of every dock.
/// A plain timer, not the display link: effects want a low, steady rate, and the dock itself must not redraw for them.
final class EffectClock: ObservableObject {
    static let shared = EffectClock()
    @Published private(set) var seconds: Double = 0
    private var timer: Timer?
    private var users = 0

    func retain() {
        users += 1
        guard timer == nil else { return }
        let t = Timer(timeInterval: Tokens.Effects.frame, repeats: true) { [weak self] _ in
            self?.seconds = Date().timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 86_400)
        }
        t.tolerance = Tokens.Effects.frame / 4
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func release() {
        users = max(0, users - 1)
        if users == 0 { timer?.invalidate(); timer = nil }
    }
}

/// One layer of a design's animation: either behind the icons or in front of them.
struct EffectLayer: View {
    @ObservedObject var model: DockModel
    @ObservedObject var panel: PanelState
    var front: Bool

    var body: some View {
        let effect = model.activeEffect
        if effect.isEmpty {
            Color.clear
        } else if model.reduceMotion || panel.offscreen {
            // Reduce Motion, or a dock that has slid away: one still picture and no clock.
            EffectFrame(effect: effect, front: front, seconds: 40, model: model, panel: panel)
        } else {
            EffectAnimated(effect: effect, front: front, model: model, panel: panel)
        }
    }
}

private struct EffectAnimated: View {
    let effect: String
    let front: Bool
    let model: DockModel
    let panel: PanelState
    @ObservedObject private var clock = EffectClock.shared

    var body: some View {
        EffectFrame(effect: effect, front: front, seconds: clock.seconds, model: model, panel: panel)
            .onAppear { clock.retain() }
            .onDisappear { clock.release() }
    }
}

private struct EffectFrame: View {
    let effect: String
    let front: Bool
    let seconds: Double
    let model: DockModel
    let panel: PanelState

    var body: some View {
        Canvas(rendersAsynchronously: true) { ctx, _ in
            EffectRenderer(effect: effect, front: front, t: seconds, model: model, panel: panel).draw(&ctx)
        }
        .allowsHitTesting(false)
    }
}

/// Draws a frame of an effect. Nothing is remembered between frames: every position follows from the time,
/// so the animation costs no memory and can be frozen or resumed at any moment.
struct EffectRenderer {
    let effect: String
    let front: Bool
    let t: Double
    let model: DockModel
    let panel: PanelState

    private var u: CGFloat { Tokens.Effects.unit }
    /// Every pixel of a frame is collected here by colour, then drawn with one fill per colour.
    private let batch = Batch()

    private final class Batch {
        var paths: [UInt32: (color: Color, path: Path)] = [:]

        func add(_ rect: CGRect, _ color: RGB, _ opacity: Double) {
            guard opacity > 0.02 else { return }
            let o = UInt32((min(1, opacity) * 10).rounded())
            let key = UInt32(color.r * 255) << 24 | UInt32(color.g * 255) << 16 | UInt32(color.b * 255) << 8 | o
            if paths[key] == nil { paths[key] = (color.color.opacity(Double(o) / 10), Path()) }
            paths[key]?.path.addRect(rect)
        }
    }

    // The space to draw in, worked out once per frame.
    private struct Stage {
        var left: CGFloat, right: CGFloat      // the shelf's edges
        var iconsLeft: CGFloat, iconsRight: CGFloat
        var floor: CGFloat                     // where icons stand
        var lip: CGFloat                       // the front edge of the shelf's top face
        var iconTop: CGFloat
        var width: CGFloat { right - left }
    }

    func draw(_ ctx: inout GraphicsContext) {
        let tiles = panel.arranged(model.tiles)
        let m = model.metrics(maxWidth: panel.maxWidth, scale: panel.scale, tiles: tiles)
        let layout = DockLayout.compute(dividers: tiles.map { $0.kind == .divider }, metrics: m, mouseX: nil, strength: 0)
        let s = Stage(left: layout.shelfMinX, right: layout.shelfMaxX, iconsLeft: layout.restMinX, iconsRight: layout.restMaxX,
                      floor: m.footY, lip: m.shelfTopY + CGFloat(Tokens.Shelf.topRows - 1) * Tokens.Shelf.px,
                      iconTop: m.footY - m.icon)
        switch effect {
        case "winter": winter(&ctx, s)
        case "christmas": christmas(&ctx, s)
        case "newyear": newYear(&ctx, s)
        case "valentines": rising(&ctx, s, count: 12, art: EffectArt.heart, colors: EffectArt.hearts)
        case "anniversary":
            rising(&ctx, s, count: 9, art: EffectArt.heart, colors: EffectArt.hearts)
            twinkles(&ctx, s, count: 10)
        case "stpatricks": stPatricks(&ctx, s)
        case "easter": easter(&ctx, s)
        case "spring": spring(&ctx, s)
        case "summer": fireflies(&ctx, s, count: 14)
        case "autumn": falling(&ctx, s, count: 16, art: EffectArt.leaf, colors: EffectArt.leaves, sway: 10, slow: 5, fast: 9)
        case "halloween": halloween(&ctx, s)
        case "birthday": birthday(&ctx, s)
        default: break
        }
        for item in batch.paths.values { ctx.fill(item.path, with: .color(item.color)) }
    }

    // MARK: Building blocks

    /// A steady number from 0 to 1 for particle `i`. The same inputs always give the same number.
    private func rnd(_ i: Int, _ salt: Int) -> Double {
        var x = UInt64(truncatingIfNeeded: (i &+ 1) &* 73_856_093 ^ (salt &+ 7) &* 19_349_663)
        x ^= x >> 13
        x = x &* 0x9E37_79B9_7F4A_7C15
        x ^= x >> 29
        return Double(x % 10_000) / 10_000
    }

    private func frac(_ v: Double) -> Double { v - v.rounded(.down) }

    /// Particles alternate between the layers, with two behind for each one in front.
    private func mine(_ i: Int) -> Bool { (i % 3 == 0) == front }

    private func dot(_ ctx: inout GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ color: RGB, size: CGFloat = 1, opacity: Double = 1) {
        let side = u * size
        batch.add(CGRect(x: (x / u).rounded() * u, y: (y / u).rounded() * u, width: side, height: side), color, opacity)
    }

    /// Draws a picture with its top left corner at `x`, `y`. `tint` replaces the letters h, e, l and x-neighbours' base colour.
    private func art(_ ctx: inout GraphicsContext, _ rows: [String], x: CGFloat, y: CGFloat, tint: RGB? = nil,
                     opacity: Double = 1, flip: Bool = false) {
        let ox = (x / u).rounded() * u, oy = (y / u).rounded() * u
        for (r, row) in rows.enumerated() {
            let chars = flip ? Array(row.reversed()) : Array(row)
            for (c, ch) in chars.enumerated() where ch != " " {
                let color: RGB
                switch ch {
                case "h", "e", "l": color = tint ?? RGB(1, 1, 1)
                case "x": color = RGB(1, 1, 1)
                default: color = EffectArt.ink[ch] ?? RGB(1, 1, 1)
                }
                batch.add(CGRect(x: ox + CGFloat(c) * u, y: oy + CGFloat(r) * u, width: u, height: u), color, opacity)
            }
        }
    }

    private func width(_ rows: [String]) -> CGFloat { CGFloat(rows.map(\.count).max() ?? 0) * u }
    private func height(_ rows: [String]) -> CGFloat { CGFloat(rows.count) * u }

    /// Stands a picture on the shelf with its feet on the floor, centred on `x`.
    private func stand(_ ctx: inout GraphicsContext, _ rows: [String], at x: CGFloat, _ s: Stage, lift: CGFloat = 0,
                       tint: RGB? = nil, flip: Bool = false) {
        art(&ctx, rows, x: x - width(rows) / 2, y: s.floor - height(rows) - lift, tint: tint, flip: flip)
    }

    /// The two spots beside the icons where little scenes stand.
    private func leftSpot(_ s: Stage) -> CGFloat { s.iconsLeft - Tokens.Effects.propGap - 6 }
    private func rightSpot(_ s: Stage) -> CGFloat { s.iconsRight + Tokens.Effects.propGap + 6 }

    private func falling(_ ctx: inout GraphicsContext, _ s: Stage, count: Int, art rows: [String]? = nil, colors: [RGB],
                         sway: CGFloat, slow: Double, fast: Double) {
        for i in 0..<count where mine(i) {
            let period = slow + (fast - slow) * rnd(i, 1)
            let p = frac(t / period + rnd(i, 2))
            let x = s.left + CGFloat(rnd(i, 3)) * s.width + CGFloat(sin(t * (0.6 + rnd(i, 4)) + Double(i))) * sway
            let y = -8 + CGFloat(p) * (s.floor + 4)
            let color = colors[i % colors.count]
            // Fade out just above the shelf so nothing pops.
            let fade = min(1, (1 - p) * 6)
            if let rows {
                art(&ctx, rows, x: x, y: y, tint: color, opacity: fade)
            } else {
                dot(&ctx, x, y, color, size: i % 4 == 0 ? 1.5 : 1, opacity: fade)
            }
        }
    }

    private func rising(_ ctx: inout GraphicsContext, _ s: Stage, count: Int, art rows: [String], colors: [RGB]) {
        for i in 0..<count where mine(i) {
            let period = 5 + 5 * rnd(i, 1)
            let p = frac(t / period + rnd(i, 2))
            let x = s.left + CGFloat(rnd(i, 3)) * s.width + CGFloat(sin(t * 0.8 + Double(i))) * 6
            let y = s.floor - 6 - CGFloat(p) * (s.floor + 4)
            art(&ctx, rows, x: x, y: y, tint: colors[i % colors.count], opacity: min(1, p * 5) * (1 - p))
        }
    }

    private func twinkles(_ ctx: inout GraphicsContext, _ s: Stage, count: Int) {
        for i in 0..<count where mine(i) {
            // Each one shines for a moment, then moves somewhere else.
            let period = 1.6 + 1.6 * rnd(i, 1)
            let turn = Int((t / period + rnd(i, 2)).rounded(.down))
            let glow = sin(.pi * frac(t / period + rnd(i, 2)))
            let x = s.left + CGFloat(rnd(i &+ turn &* 31, 3)) * s.width
            let y = 4 + CGFloat(rnd(i &+ turn &* 17, 4)) * (s.floor - 14)
            art(&ctx, EffectArt.sparkle, x: x, y: y, opacity: glow)
        }
    }

    private func confetti(_ ctx: inout GraphicsContext, _ s: Stage, count: Int) {
        falling(&ctx, s, count: count, colors: EffectArt.party, sway: 5, slow: 3, fast: 6)
    }

    // MARK: Scenes

    private func winter(_ ctx: inout GraphicsContext, _ s: Stage) {
        falling(&ctx, s, count: 26, colors: [RGB(1, 1, 1), RGB(hex: "#dff3ff")], sway: 5, slow: 5, fast: 10)
        guard front else { return }
        // A snowball fight: one throws, the ball arcs over the icons, then the other throws back.
        let a = leftSpot(s), b = rightSpot(s)
        let round = 3.2
        let turn = Int((t / round).rounded(.down))
        let p = frac(t / round)
        let leftThrows = turn % 2 == 0
        stand(&ctx, leftThrows && p < 0.18 ? EffectArt.kidThrow : EffectArt.kid, at: a, s)
        stand(&ctx, !leftThrows && p < 0.18 ? EffectArt.kid2Throw : EffectArt.kid2, at: b, s)
        let from = leftThrows ? a : b, to = leftThrows ? b : a
        let handY = s.floor - height(EffectArt.kid) + 2
        if p < 0.75 {
            let q = p / 0.75
            let x = from + (to - from) * CGFloat(q)
            let y = handY - CGFloat(sin(.pi * q)) * (s.floor - s.iconTop + 14)
            dot(&ctx, x, y, RGB(1, 1, 1), size: 1.5)
        } else if p < 0.9 {
            // The splat.
            let spread = CGFloat((p - 0.75) / 0.15) * 7
            for k in 0..<5 {
                let angle = Double(k) / 5 * 2 * .pi
                dot(&ctx, to + CGFloat(cos(angle)) * spread, handY + 4 + CGFloat(sin(angle)) * spread, RGB(1, 1, 1), opacity: 1 - (p - 0.75) / 0.15)
            }
        }
    }

    private func christmas(_ ctx: inout GraphicsContext, _ s: Stage) {
        falling(&ctx, s, count: 20, colors: [RGB(1, 1, 1)], sway: 5, slow: 5, fast: 10)
        guard front else { return }
        stand(&ctx, EffectArt.tree, at: leftSpot(s), s)
        stand(&ctx, EffectArt.gift, at: rightSpot(s), s)
        // A string of lights along the front edge of the shelf, chasing and blinking.
        let step: CGFloat = 14
        let beat = Int((t * 2.5).rounded(.down))
        var i = 0
        var x = s.left + 8
        while x < s.right - 8 {
            let color = EffectArt.party[(i + beat / 2) % 4]
            let lit = (i + beat) % 3 != 0
            dot(&ctx, x, s.lip + 1, lit ? color : color.mix(RGB(0, 0, 0), 0.6), size: 1.5)
            x += step
            i += 1
        }
    }

    private func newYear(_ ctx: inout GraphicsContext, _ s: Stage) {
        if front {
            confetti(&ctx, s, count: 24)
            return
        }
        // Fireworks behind the icons: a rocket climbs, then bursts and falls away.
        let cycle = 2.6
        for k in 0..<3 {
            let clock = t + Double(k) * cycle / 3
            let shot = Int((clock / cycle).rounded(.down)) &* 3 &+ k
            let age = frac(clock / cycle)
            let cx = s.left + 20 + CGFloat(rnd(shot, 1)) * (s.width - 40)
            let cy = 10 + CGFloat(rnd(shot, 2)) * (s.iconTop - 14)
            let color = EffectArt.party[Int(rnd(shot, 3) * 6) % 6]
            if age < 0.22 {
                let q = age / 0.22
                dot(&ctx, cx, s.floor - (s.floor - cy) * CGFloat(q), RGB(hex: "#fff6c8"))
            } else {
                let q = (age - 0.22) / 0.78
                let reach = CGFloat(1 - pow(1 - q, 3)) * (16 + CGFloat(rnd(shot, 4)) * 10)
                for j in 0..<14 {
                    let angle = Double(j) / 14 * 2 * .pi
                    dot(&ctx, cx + CGFloat(cos(angle)) * reach, cy + CGFloat(sin(angle)) * reach + CGFloat(q * q) * 8,
                        j % 2 == 0 ? color : RGB(hex: "#fff6c8"), opacity: 1 - q)
                }
            }
        }
    }

    private func stPatricks(_ ctx: inout GraphicsContext, _ s: Stage) {
        falling(&ctx, s, count: 12, art: EffectArt.clover, colors: [RGB(1, 1, 1)], sway: 8, slow: 6, fast: 10)
        guard front else { return }
        let x = rightSpot(s)
        stand(&ctx, EffectArt.pot, at: x, s)
        // Gold glinting above the pot.
        for i in 0..<3 {
            let glow = max(0, sin(t * 3 + Double(i) * 2.1))
            art(&ctx, EffectArt.sparkle, x: x - 8 + CGFloat(i) * 6, y: s.floor - height(EffectArt.pot) - 8 - CGFloat(i % 2) * 4, opacity: glow)
        }
    }

    private func easter(_ ctx: inout GraphicsContext, _ s: Stage) {
        falling(&ctx, s, count: 8, art: EffectArt.petal, colors: [RGB(1, 1, 1)], sway: 9, slow: 6, fast: 10)
        if front {
            // Painted eggs at both ends of the shelf.
            for i in 0..<3 {
                stand(&ctx, EffectArt.egg, at: leftSpot(s) - 8 + CGFloat(i) * 9, s, tint: EffectArt.eggs[i])
                stand(&ctx, EffectArt.egg, at: rightSpot(s) - 8 + CGFloat(i) * 9, s, tint: EffectArt.eggs[i + 2])
            }
        } else {
            // A bunny hops across behind the icons, rests, and goes again.
            let round = 12.0
            let p = frac(t / round)
            guard p < 0.7 else { return }
            let q = p / 0.7
            let x = s.left + 10 + (s.width - 20) * CGFloat(q)
            let hop = abs(sin(q * .pi * 14)) * 7
            stand(&ctx, EffectArt.bunny, at: x, s, lift: CGFloat(hop))
        }
    }

    private func spring(_ ctx: inout GraphicsContext, _ s: Stage) {
        falling(&ctx, s, count: 14, art: EffectArt.petal, colors: [RGB(1, 1, 1)], sway: 10, slow: 6, fast: 11)
        guard front else { return }
        // Two butterflies wander over the icons.
        for i in 0..<2 {
            let p = frac(t / (14 + Double(i) * 5) + Double(i) * 0.4)
            let x = s.left + s.width * CGFloat(i == 0 ? p : 1 - p)
            let y = s.iconTop - 14 + CGFloat(sin(t * 2.2 + Double(i) * 3)) * 9
            let open = Int((t * 7).rounded(.down)) % 2 == 0
            art(&ctx, open ? EffectArt.butterflyOpen : EffectArt.butterflyShut, x: x, y: y, tint: EffectArt.party[i == 0 ? 5 : 3])
        }
    }

    private func fireflies(_ ctx: inout GraphicsContext, _ s: Stage, count: Int) {
        for i in 0..<count where mine(i) {
            let x = s.left + CGFloat(rnd(i, 1)) * s.width + CGFloat(sin(t * (0.3 + rnd(i, 2) * 0.4) + Double(i))) * 16
            let y = 8 + CGFloat(rnd(i, 3)) * (s.floor - 16) + CGFloat(cos(t * (0.4 + rnd(i, 4) * 0.4) + Double(i) * 2)) * 8
            let glow = 0.25 + 0.75 * max(0, sin(t * (1.2 + rnd(i, 5)) + Double(i) * 1.7))
            dot(&ctx, x, y, RGB(hex: "#fff2a0"), opacity: glow)
        }
    }

    private func halloween(_ ctx: inout GraphicsContext, _ s: Stage) {
        if front {
            // Pumpkins whose faces flicker like candles.
            let flicker = 0.75 + 0.25 * sin(t * 9) * sin(t * 5.3)
            for x in [leftSpot(s), rightSpot(s)] {
                stand(&ctx, EffectArt.pumpkin, at: x, s)
                dot(&ctx, x - 5, s.floor - 8, RGB(hex: "#fff2a0"), opacity: flicker * 0.6)
                dot(&ctx, x + 3, s.floor - 8, RGB(hex: "#fff2a0"), opacity: flicker * 0.6)
            }
        } else {
            // Bats cross behind the icons.
            for i in 0..<3 {
                let period = 9 + Double(i) * 3.5
                let p = frac(t / period + Double(i) * 0.37)
                let x = s.left - 14 + (s.width + 28) * CGFloat(i == 1 ? 1 - p : p)
                let y = 8 + CGFloat(i) * 12 + CGFloat(sin(t * 3 + Double(i))) * 5
                let up = Int((t * 8 + Double(i)).rounded(.down)) % 2 == 0
                art(&ctx, up ? EffectArt.batUp : EffectArt.batDown, x: x, y: y)
            }
        }
    }

    private func birthday(_ ctx: inout GraphicsContext, _ s: Stage) {
        if front {
            confetti(&ctx, s, count: 20)
            // A cake with three candles. Each flame flickers on its own.
            let x = rightSpot(s) + 4
            stand(&ctx, EffectArt.cake, at: x, s)
            let top = s.floor - height(EffectArt.cake)
            let leftEdge = x - width(EffectArt.cake) / 2
            for i in 0..<3 {
                let cx = leftEdge + CGFloat(1 + i * 4) * u
                let phase = Int((t * 11 + Double(i) * 1.7).rounded(.down)) % 3
                dot(&ctx, cx, top - u, RGB(hex: "#ff8a1f"))
                dot(&ctx, cx + (phase == 1 ? u * 0.5 : 0), top - u * 2, RGB(hex: "#ffd24a"))
                if phase != 2 { dot(&ctx, cx, top - u * 3, RGB(hex: "#fff6c8"), opacity: 0.9) }
            }
        } else {
            // Balloons drift up behind the icons.
            for i in 0..<6 {
                let period = 7 + 4 * rnd(i, 1)
                let p = frac(t / period + rnd(i, 2))
                let x = s.left + CGFloat(rnd(i, 3)) * s.width + CGFloat(sin(t * 0.7 + Double(i))) * 5
                let y = s.floor - CGFloat(p) * (s.floor + 20)
                art(&ctx, EffectArt.balloon, x: x, y: y, tint: EffectArt.party[i % 6])
            }
        }
    }
}
