import Foundation

/// Trees, bushes, flowers and other scenery, drawn pixel by pixel from a few numbers so each one differs a little.
extension EffectRenderer {
    struct Leaves {
        var main: RGB, light: RGB, dark: RGB
        /// How much of the crown is filled. Below 1 leaves holes, for a tree that is not in full leaf.
        var fill: Double = 1
        /// Extra colours dotted through the crown, such as blossom, and how often.
        var extras: [RGB] = []
        var chance: Double = 0
        /// Leaf colours mixed evenly, for an autumn tree. Empty for one colour.
        var mixed: [RGB] = []

        static let summer = Leaves(main: RGB(hex: "#3f9f3a"), light: RGB(hex: "#6fd04a"), dark: RGB(hex: "#2a6f2e"))
        static let spring = Leaves(main: RGB(hex: "#7fcf5a"), light: RGB(hex: "#b6ee8a"), dark: RGB(hex: "#4f9a44"), fill: 0.62,
                                   extras: [RGB(hex: "#ffb7d5"), RGB(hex: "#ffffff")], chance: 0.16)
        static let autumn = Leaves(main: RGB(hex: "#e8622a"), light: RGB(hex: "#ffb347"), dark: RGB(hex: "#a8401c"), fill: 0.9,
                                   mixed: ["#e8622a", "#ffb347", "#c0392b", "#f2c94c", "#d9822b"].map { RGB(hex: $0) })
        static let lateAutumn = Leaves(main: RGB(hex: "#c0592b"), light: RGB(hex: "#e8a04a"), dark: RGB(hex: "#7a3a1c"), fill: 0.45,
                                       mixed: ["#c0592b", "#e8a04a", "#8a4a22"].map { RGB(hex: $0) })
        static let rose = Leaves(main: RGB(hex: "#3f8f4a"), light: RGB(hex: "#63b56a"), dark: RGB(hex: "#2a6a36"),
                                 extras: [RGB(hex: "#e8362a"), RGB(hex: "#ff8fb8")], chance: 0.2)
    }

    private var bark: RGB { RGB(hex: "#7a4a22") }
    private var barkDark: RGB { RGB(hex: "#553016") }
    private var snowWhite: RGB { RGB(1, 1, 1) }

    private func trunk(_ x: CGFloat, _ base: CGFloat, height: Int) {
        for gy in 0..<max(1, height) {
            cell(x, base, -1, gy, bark)
            cell(x, base, 0, gy, barkDark)
        }
    }

    /// A tree with a round crown, `tall` pixels high in all.
    func roundTree(_ x: CGFloat, _ base: CGFloat, tall: Int, seed: Int, leaves: Leaves, snow: Bool = false) {
        let rx = 7 + seed % 3, ry = 5 + (seed / 2) % 2
        let trunkHeight = max(2, tall - ry * 2)
        trunk(x, base, height: trunkHeight + 2)
        let cy = trunkHeight + ry
        for dy in -ry...ry {
            let w = Int((Double(rx) * (1 - pow(Double(dy) / Double(ry + 1), 2)).squareRoot()).rounded())
            for dx in -w...w {
                let k = seed &* 131 &+ dx &* 17 &+ dy &* 7
                guard rnd(k, 1) < leaves.fill else { continue }
                var color = leaves.main
                if !leaves.mixed.isEmpty {
                    color = leaves.mixed[Int(rnd(k, 2) * Double(leaves.mixed.count)) % leaves.mixed.count]
                } else if dy > 0 && dx < 1 && rnd(k, 3) < 0.6 {
                    color = leaves.light
                } else if dy < -ry / 2 || dx >= w - 1 {
                    color = leaves.dark
                }
                if leaves.chance > 0, rnd(k, 4) < leaves.chance { color = leaves.extras[Int(rnd(k, 5) * Double(leaves.extras.count)) % leaves.extras.count] }
                if snow, dy >= ry - 1 || (dy == ry - 2 && rnd(k, 6) < 0.5) { color = snowWhite }
                cell(x, base, dx - 1, cy + dy, color)
            }
        }
    }

    /// A pine in three or more tiers, with snow on each if asked.
    func pine(_ x: CGFloat, _ base: CGFloat, tall: Int, seed: Int, snow: Bool = false, lights: Bool = false) {
        let green = RGB(hex: "#1f6b3a"), light = RGB(hex: "#2f8f4e"), dark = RGB(hex: "#134a28")
        trunk(x, base, height: 3)
        let tiers = max(3, (tall - 3) / 3)
        var y = 2
        for tier in 0..<tiers {
            let half = max(3, 3 + (tiers - tier))
            for j in 0..<4 {
                let w = half - j
                guard w >= 0 else { continue }
                for dx in -w...w {
                    let k = seed &* 53 &+ tier &* 29 &+ dx &* 11 &+ j
                    var color = dx < 0 ? (rnd(k, 1) < 0.4 ? light : green) : (dx == w ? dark : green)
                    if snow, j == 3 || (abs(dx) == w && j > 0) || rnd(k, 2) < 0.08 { color = snowWhite }
                    if lights, rnd(k, 3) < 0.09 { color = EffectArt.party[Int(rnd(k, 4) * 6) % 6] }
                    cell(x, base, dx - 1, y + j, color)
                }
            }
            y += 3
        }
        cell(x, base, -1, y + 1, snow ? snowWhite : green)
    }

    /// A tree with no leaves: a trunk and branches, with snow lying on them if asked.
    func bareTree(_ x: CGFloat, _ base: CGFloat, tall: Int, seed: Int, snow: Bool = false) {
        trunk(x, base, height: tall - 3)
        for gy in (tall - 3)..<tall { cell(x, base, -1, gy, barkDark) }
        // Each branch climbs away from the trunk, and some fork.
        let starts = stride(from: max(3, tall / 3), to: tall - 2, by: 3)
        for (n, start) in starts.enumerated() {
            let dir = (n + seed) % 2 == 0 ? -1 : 1
            let length = 3 + Int(rnd(seed &+ n, 7) * 3)
            for k in 0..<length {
                let gx = dir * (1 + k) + (dir < 0 ? -1 : 0)
                cell(x, base, gx, start + k, k % 2 == 0 ? bark : barkDark)
                if snow, k % 2 == 1 || k == length - 1 { cell(x, base, gx, start + k + 1, snowWhite) }
                if k == length - 2 { cell(x, base, gx - dir, start + k + 2, bark) }
            }
        }
        if snow { cell(x, base, -1, tall, snowWhite) }
    }

    /// A palm that leans, with five fronds and two coconuts.
    func palm(_ x: CGFloat, _ base: CGFloat, tall: Int, seed: Int) {
        let lean = seed % 2 == 0 ? 1 : -1
        let trunkHeight = max(6, tall - 3)
        var top = 0
        for gy in 0..<trunkHeight {
            top = lean * (gy * gy) / (trunkHeight * 3)
            cell(x, base, top, gy, gy % 3 == 0 ? RGB(hex: "#8a5a2b") : RGB(hex: "#a8733a"))
            cell(x, base, top - 1, gy, RGB(hex: "#6a4320"))
        }
        let green = RGB(hex: "#2f9f4e"), light = RGB(hex: "#6fd04a")
        let fronds: [[(Int, Int)]] = [
            [(-1, 0), (-2, 0), (-3, -1), (-4, -1), (-5, -2), (-6, -3)],
            [(1, 0), (2, 0), (3, -1), (4, -1), (5, -2), (6, -3)],
            [(-1, 1), (-2, 2), (-3, 2), (-4, 2), (-5, 1), (-6, 0)],
            [(1, 1), (2, 2), (3, 2), (4, 2), (5, 1), (6, 0)],
            [(0, 1), (0, 2), (-1, 3), (1, 3)],
        ]
        for (f, frond) in fronds.enumerated() {
            for (k, p) in frond.enumerated() { cell(x, base, top + p.0, trunkHeight + p.1, (k + f) % 3 == 0 ? light : green) }
        }
        cell(x, base, top - 1, trunkHeight - 1, RGB(hex: "#553016"))
        cell(x, base, top + 1, trunkHeight - 1, RGB(hex: "#553016"))
    }

    /// A low rounded bush.
    func bush(_ x: CGFloat, _ base: CGFloat, wide: Int, high: Int, seed: Int, leaves: Leaves, snow: Bool = false) {
        for gy in 0..<high {
            let w = Int((Double(wide) * (1 - pow(Double(gy) / Double(high), 2)).squareRoot()).rounded())
            for dx in -w...w {
                let k = seed &* 71 &+ dx &* 13 &+ gy &* 5
                guard rnd(k, 1) < max(leaves.fill, 0.8) else { continue }
                var color = leaves.mixed.isEmpty ? (gy >= high - 2 && dx < 1 ? leaves.light : (gy == 0 ? leaves.dark : leaves.main))
                    : leaves.mixed[Int(rnd(k, 2) * Double(leaves.mixed.count)) % leaves.mixed.count]
                if leaves.chance > 0, rnd(k, 4) < leaves.chance { color = leaves.extras[Int(rnd(k, 5) * Double(leaves.extras.count)) % leaves.extras.count] }
                if snow, gy >= high - 1 { color = snowWhite }
                cell(x, base, dx, gy, color)
            }
        }
    }

    /// A flower on a stem. `cup` draws a tulip, otherwise petals round a middle.
    func flower(_ x: CGFloat, _ base: CGFloat, tall: Int, color: RGB, cup: Bool = false, middle: RGB = RGB(hex: "#ffd24a")) {
        let green = RGB(hex: "#3f9f3a")
        for gy in 0..<tall { cell(x, base, 0, gy, green) }
        if tall > 2 { cell(x, base, 1, 1, RGB(hex: "#6fd04a")) }
        if cup {
            for dx in -1...1 { cell(x, base, dx, tall, color) }
            cell(x, base, -1, tall + 1, color)
            cell(x, base, 1, tall + 1, color)
        } else {
            cell(x, base, 0, tall, middle)
            cell(x, base, -1, tall, color)
            cell(x, base, 1, tall, color)
            cell(x, base, 0, tall + 1, color)
            cell(x, base, 0, tall - 1, color)
        }
    }

    func grass(_ x: CGFloat, _ base: CGFloat, color: RGB = RGB(hex: "#6fd04a")) {
        cell(x, base, -1, 0, color)
        cell(x, base, 0, 0, color)
        cell(x, base, 0, 1, color)
        cell(x, base, 1, 0, color)
        cell(x, base, 2, 1, color)
    }

    /// A low heap: a snow drift, a pile of leaves, a dune.
    func mound(_ x: CGFloat, _ base: CGFloat, wide: Int, high: Int, seed: Int, colors: [RGB]) {
        for gy in 0..<high {
            let w = Int((Double(wide) * (1 - pow(Double(gy) / Double(high), 2)).squareRoot()).rounded())
            for dx in -w...w {
                let k = seed &* 37 &+ dx &* 19 &+ gy &* 3
                cell(x, base, dx, gy, colors[Int(rnd(k, 1) * Double(colors.count)) % colors.count])
            }
        }
    }

    /// A round disc: the sun or the moon.
    func disc(_ x: CGFloat, _ y: CGFloat, radius: Int, color: RGB, edge: RGB, spots: RGB? = nil, seed: Int = 0) {
        for dy in -radius...radius {
            for dx in -radius...radius {
                let d = Double(dx * dx + dy * dy).squareRoot()
                guard d <= Double(radius) + 0.3 else { continue }
                var c = d > Double(radius) - 0.8 ? edge : color
                if let spots, rnd(seed &+ dx &* 7 &+ dy &* 13, 1) < 0.12 { c = spots }
                dot(x + CGFloat(dx) * u, y + CGFloat(dy) * u, c)
            }
        }
    }

    func cloud(_ x: CGFloat, _ y: CGFloat, color: RGB = RGB(1, 1, 1), shade: RGB = RGB(hex: "#cfd8e3")) {
        let rows: [(Int, Int)] = [(-2, 1), (-4, 5), (-6, 7), (-6, 7)]
        for (r, span) in rows.enumerated() {
            for dx in span.0...span.1 { dot(x + CGFloat(dx) * u, y + CGFloat(r) * u, r == rows.count - 1 ? shade : color, opacity: 0.95) }
        }
    }
}
