import SwiftUI

/// Ticks a few times a second while an effect is showing. Shared by every dock.
/// A plain timer, not the display link: effects want a low, steady rate, and the dock itself must not redraw for them.
final class EffectClock: ObservableObject {
    static let shared = EffectClock()
    /// Starts part way in, so a still picture shows a scene in full swing.
    @Published private(set) var seconds: Double = 31.7
    private var timer: Timer?
    private var users = 0
    /// Docks that have slid out of sight. With every dock hidden the clock stops.
    private var hidden = Set<ObjectIdentifier>()
    private var docks = Set<ObjectIdentifier>()

    /// Pictures that must keep moving even when every dock is hidden, such as the gallery in Settings.
    private var viewers = 0
    /// For test pictures: shows the scenes as they are at a chosen moment.
    func freeze(at moment: Double) { seconds = moment }
    func retain() { users += 1; update() }
    func watch() { viewers += 1; update() }
    func unwatch() { viewers = max(0, viewers - 1); update() }
    func release() { users = max(0, users - 1); update() }

    func set(_ dock: AnyObject, hidden isHidden: Bool) {
        let id = ObjectIdentifier(dock)
        docks.insert(id)
        if isHidden { hidden.insert(id) } else { hidden.remove(id) }
        update()
    }

    private func update() {
        let wanted = viewers > 0 || (users > 0 && (docks.isEmpty || hidden.count < docks.count))
        if wanted, timer == nil {
            let t = Timer(timeInterval: Tokens.Effects.frame, repeats: true) { [weak self] _ in
                self?.seconds = Date().timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 86_400)
            }
            t.tolerance = Tokens.Effects.frame / 4
            RunLoop.main.add(t, forMode: .common)
            timer = t
        } else if !wanted, let t = timer {
            t.invalidate()
            timer = nil
        }
    }
}

/// One layer of a design's scene. Each side of the icons has two: the scenery, drawn once, and the moving parts, drawn on the clock.
/// It watches the model only. The pointer moving over the dock must not redraw scenery.
struct EffectLayer: View {
    @ObservedObject var model: DockModel
    let panel: PanelState
    var front: Bool
    var moving: Bool

    var body: some View {
        let effect = model.activeEffect
        if effect.isEmpty {
            Color.clear
        } else if !moving || model.reduceMotion {
            EffectFrame(effect: effect, front: front, moving: moving, seconds: 31.7, model: model, panel: panel)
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
        EffectFrame(effect: effect, front: front, moving: true, seconds: clock.seconds, model: model, panel: panel)
            .onAppear { clock.retain() }
            .onDisappear { clock.release() }
    }
}

private struct EffectFrame: View {
    let effect: String
    let front: Bool
    let moving: Bool
    let seconds: Double
    let model: DockModel
    let panel: PanelState

    var body: some View {
        Canvas(rendersAsynchronously: true) { ctx, _ in
            EffectRenderer(effect: effect, front: front, moving: moving, t: seconds, model: model, panel: panel).draw(&ctx)
        }
        .allowsHitTesting(false)
    }
}

/// Draws one layer of a scene. Nothing is remembered between frames: every position follows from the time,
/// so the animation costs no memory and can be frozen or resumed at any moment.
struct EffectRenderer {
    let effect: String
    /// In front of the icons, or behind them.
    let front: Bool
    /// The moving parts, or the scenery that stands still.
    let moving: Bool
    let t: Double
    let model: DockModel
    let panel: PanelState

    var u: CGFloat { Tokens.Effects.unit }
    /// Every pixel of a frame is collected here by colour, then drawn with one fill per colour.
    private let batch = Batch()

    private final class Batch {
        var order: [UInt32] = []
        var paths: [UInt32: (color: Color, path: Path)] = [:]

        func add(_ rect: CGRect, _ color: RGB, _ opacity: Double) {
            guard opacity > 0.02 else { return }
            let o = UInt32((min(1, opacity) * 10).rounded())
            let key = UInt32(color.r * 255) << 24 | UInt32(color.g * 255) << 16 | UInt32(color.b * 255) << 8 | o
            if paths[key] == nil {
                paths[key] = (color.color.opacity(Double(o) / 10), Path())
                order.append(key)
            }
            paths[key]?.path.addRect(rect)
        }
    }

    /// The space to draw in, worked out once per frame.
    struct Stage {
        var left: CGFloat, right: CGFloat      // the shelf's edges
        var iconsLeft: CGFloat, iconsRight: CGFloat
        var floor: CGFloat                     // where icons stand
        var back: CGFloat                      // the back edge of the shelf, where trees stand
        var lip: CGFloat                       // the front edge of the shelf, where small plants stand
        var iconTop: CGFloat
        /// The middle of each gap between two icons.
        var gaps: [CGFloat]
        var width: CGFloat { right - left }
        /// How tall something behind the icons must be, in effect pixels, for its top to clear them by `rise`.
        func tall(_ rise: Int, unit: CGFloat) -> Int { Int(((back - iconTop) / unit).rounded()) + rise }
    }

    func draw(_ ctx: inout GraphicsContext) {
        let tiles = panel.arranged(model.tiles)
        let m = model.metrics(maxWidth: panel.maxWidth, scale: panel.scale, tiles: tiles)
        let layout = DockLayout.compute(dividers: tiles.map { $0.kind == .divider }, metrics: m, mouseX: nil, strength: 0)
        var gaps: [CGFloat] = []
        for (a, b) in zip(layout.slots, layout.slots.dropFirst()) { gaps.append((a.x + a.size + b.x) / 2) }
        let px = Tokens.Shelf.px
        let s = Stage(left: layout.shelfMinX, right: layout.shelfMaxX, iconsLeft: layout.restMinX, iconsRight: layout.restMaxX,
                      floor: m.footY, back: m.shelfTopY + px, lip: m.shelfTopY + CGFloat(Tokens.Shelf.topRows) * px,
                      iconTop: m.footY - m.icon, gaps: gaps)
        draw(&ctx, on: s)
    }

    /// Draws this layer on a stage worked out elsewhere, such as a small picture in Settings.
    func draw(_ ctx: inout GraphicsContext, on s: Stage) {
        scene(s)
        // Colours are drawn in the order they were first used, so later pixels of a scene sit on earlier ones.
        for key in batch.order { if let item = batch.paths[key] { ctx.fill(item.path, with: .color(item.color)) } }
    }

    // MARK: Building blocks

    /// A steady number from 0 to 1. The same inputs always give the same number.
    func rnd(_ i: Int, _ salt: Int) -> Double {
        var x = UInt64(truncatingIfNeeded: (i &+ 1) &* 73_856_093 ^ (salt &+ 7) &* 19_349_663)
        x ^= x >> 13
        x = x &* 0x9E37_79B9_7F4A_7C15
        x ^= x >> 29
        return Double(x % 10_000) / 10_000
    }

    func frac(_ v: Double) -> Double { v - v.rounded(.down) }

    func dot(_ x: CGFloat, _ y: CGFloat, _ color: RGB, size: CGFloat = 1, opacity: Double = 1) {
        let side = u * size
        batch.add(CGRect(x: (x / u).rounded() * u, y: (y / u).rounded() * u, width: side, height: side), color, opacity)
    }

    /// One effect pixel, counted from a spot on the ground: `gx` to the right, `gy` upward.
    func cell(_ x: CGFloat, _ base: CGFloat, _ gx: Int, _ gy: Int, _ color: RGB, opacity: Double = 1) {
        let ox = (x / u).rounded() * u, oy = (base / u).rounded() * u
        batch.add(CGRect(x: ox + CGFloat(gx) * u, y: oy - CGFloat(gy + 1) * u, width: u, height: u), color, opacity)
    }

    /// Draws a picture with its top left corner at `x`, `y`. `tint` colours the letters h, e and l.
    func art(_ rows: [String], x: CGFloat, y: CGFloat, tint: RGB? = nil, opacity: Double = 1, flip: Bool = false) {
        let ox = (x / u).rounded() * u, oy = (y / u).rounded() * u
        let wide = rows.map(\.count).max() ?? 0
        for (r, row) in rows.enumerated() {
            var chars = Array(row)
            if flip { chars = Array((chars + Array(repeating: " ", count: wide - chars.count)).reversed()) }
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

    func width(_ rows: [String]) -> CGFloat { CGFloat(rows.map(\.count).max() ?? 0) * u }
    func height(_ rows: [String]) -> CGFloat { CGFloat(rows.count) * u }

    /// Stands a picture on the ground at `base`, centred on `x`.
    func stand(_ rows: [String], at x: CGFloat, base: CGFloat, lift: CGFloat = 0, tint: RGB? = nil, flip: Bool = false, opacity: Double = 1) {
        art(rows, x: x - width(rows) / 2, y: base - height(rows) - lift, tint: tint, opacity: opacity, flip: flip)
    }

    /// The two spots beside the icons where little scenes stand.
    func leftSpot(_ s: Stage) -> CGFloat { s.iconsLeft - Tokens.Effects.propGap - 8 }
    func rightSpot(_ s: Stage) -> CGFloat { s.iconsRight + Tokens.Effects.propGap + 8 }

    /// Calls `body` for some of the gaps between icons, with the gap's middle and a steady number for it.
    func gaps(_ s: Stage, every step: Int, from start: Int = 0, _ body: (CGFloat, Int) -> Void) {
        var i = start
        while i < s.gaps.count {
            body(s.gaps[i], i)
            i += max(1, step)
        }
    }

    // MARK: Things that fall, rise and twinkle

    func falling(_ s: Stage, count: Int, art rows: [String]? = nil, colors: [RGB], sway: CGFloat, slow: Double, fast: Double,
                 split: Int = 3, big: Int = 4) {
        for i in 0..<count where (i % split == 0) == front {
            let period = slow + (fast - slow) * rnd(i, 1)
            let p = frac(t / period + rnd(i, 2))
            let x = s.left + CGFloat(rnd(i, 3)) * s.width + CGFloat(sin(t * (0.6 + rnd(i, 4)) + Double(i))) * sway
            let y = -8 + CGFloat(p) * (s.floor + 4)
            let color = colors[i % colors.count]
            // Fade out just above the shelf so nothing pops.
            let fade = min(1, (1 - p) * 6)
            if let rows {
                art(rows, x: x, y: y, tint: color, opacity: fade)
            } else {
                dot(x, y, color, size: i % big == 0 ? 1.5 : 1, opacity: fade)
            }
        }
    }

    func rising(_ s: Stage, count: Int, art rows: [String], colors: [RGB]) {
        for i in 0..<count where (i % 3 == 0) == front {
            let period = 5 + 5 * rnd(i, 1)
            let p = frac(t / period + rnd(i, 2))
            let x = s.left + CGFloat(rnd(i, 3)) * s.width + CGFloat(sin(t * 0.8 + Double(i))) * 6
            let y = s.floor - 6 - CGFloat(p) * (s.floor + 4)
            art(rows, x: x, y: y, tint: colors[i % colors.count], opacity: min(1, p * 5) * (1 - p))
        }
    }

    func twinkles(_ s: Stage, count: Int, color: RGB = RGB(hex: "#fff2cc"), below: CGFloat? = nil) {
        for i in 0..<count where (i % 3 == 0) == front {
            // Each one shines for a moment, then moves somewhere else.
            let period = 1.6 + 1.6 * rnd(i, 1)
            let turn = Int((t / period + rnd(i, 2)).rounded(.down))
            let glow = sin(.pi * frac(t / period + rnd(i, 2)))
            let x = s.left + CGFloat(rnd(i &+ turn &* 31, 3)) * s.width
            let y = 4 + CGFloat(rnd(i &+ turn &* 17, 4)) * ((below ?? s.floor) - 14)
            art(EffectArt.sparkle, x: x, y: y, tint: color, opacity: glow)
        }
    }

    func confetti(_ s: Stage, count: Int) {
        falling(s, count: count, colors: EffectArt.party, sway: 5, slow: 3, fast: 6)
    }

    /// Rockets that climb behind the icons, burst and fall away.
    func fireworks(_ s: Stage, count: Int, colors: [RGB]) {
        let cycle = 2.6
        for k in 0..<count {
            let clock = t + Double(k) * cycle / Double(count)
            let shot = Int((clock / cycle).rounded(.down)) &* count &+ k
            let age = frac(clock / cycle)
            let cx = s.left + 20 + CGFloat(rnd(shot, 1)) * (s.width - 40)
            let cy = 10 + CGFloat(rnd(shot, 2)) * (s.iconTop - 14)
            let color = colors[Int(rnd(shot, 3) * Double(colors.count)) % colors.count]
            if age < 0.22 {
                dot(cx, s.floor - (s.floor - cy) * CGFloat(age / 0.22), RGB(hex: "#fff6c8"))
            } else {
                let q = (age - 0.22) / 0.78
                let reach = CGFloat(1 - pow(1 - q, 3)) * (16 + CGFloat(rnd(shot, 4)) * 12)
                for j in 0..<16 {
                    let angle = Double(j) / 16 * 2 * .pi
                    dot(cx + CGFloat(cos(angle)) * reach, cy + CGFloat(sin(angle)) * reach + CGFloat(q * q) * 8,
                        j % 2 == 0 ? color : RGB(hex: "#fff6c8"), opacity: 1 - q)
                    if j % 4 == 0 {
                        dot(cx + CGFloat(cos(angle)) * reach * 0.55, cy + CGFloat(sin(angle)) * reach * 0.55 + CGFloat(q * q) * 8, color, opacity: (1 - q) * 0.7)
                    }
                }
            }
        }
    }

    /// A flame of three pixels that flickers on its own beat.
    func flame(_ x: CGFloat, _ y: CGFloat, _ i: Int) {
        let phase = Int((t * 11 + Double(i) * 1.7).rounded(.down)) % 3
        dot(x, y - u, RGB(hex: "#ff8a1f"))
        dot(x + (phase == 1 ? u * 0.5 : 0), y - u * 2, RGB(hex: "#ffd24a"))
        if phase != 2 { dot(x, y - u * 3, RGB(hex: "#fff6c8"), opacity: 0.9) }
    }

    /// A string along the shelf with something hanging at each step: lights, flags or lanterns.
    func string(_ s: Stage, y: CGFloat, step: CGFloat, sag: CGFloat, line: RGB, _ hang: (CGFloat, CGFloat, Int) -> Void) {
        var i = 0
        var x = s.left + 10
        while x < s.right - 10 {
            let along = Double((x - s.left) / step)
            let drop = CGFloat(sin(.pi * frac(along / 4))) * sag
            dot(x, y + drop, line, size: 0.67, opacity: 0.8)
            if i % 2 == 0 { hang(x, y + drop, i / 2) }
            x += step / 2
            i += 1
        }
    }
}
