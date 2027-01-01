import Foundation

/// Moving extras shared by several scenes: stars, things that walk the front of the shelf, the dragon and the surf.
extension EffectRenderer {
    /// A night sky: small stars that drift slowly and glimmer, and now and then a shooting star. Behind the icons only.
    func stars(_ s: Stage, count: Int = 22, color: RGB = RGB(hex: "#fff6d8"), every: Double = 7) {
        guard !front else { return }
        let sky = max(20, s.iconTop - 8)
        for i in 0..<count {
            let drift = frac(t / (90 + 60 * rnd(i, 1)) + rnd(i, 2))
            let x = s.left + CGFloat(drift) * s.width
            let y = 3 + CGFloat(rnd(i, 3)) * sky
            let glow = 0.45 + 0.55 * abs(sin(t * (0.8 + rnd(i, 4)) + Double(i)))
            dot(x, y, color, size: i % 5 == 0 ? 1 : 0.67, opacity: glow)
        }
        // One streak at a time, from a new place on each pass.
        let turn = Int((t / every).rounded(.down))
        let p = frac(t / every) / 0.22
        guard p < 1 else { return }
        let startX = s.left + CGFloat(0.1 + 0.7 * rnd(turn, 5)) * s.width
        let startY = 2 + CGFloat(rnd(turn, 6)) * sky * 0.3
        let way: CGFloat = turn % 2 == 0 ? 1 : -1
        for k in 0..<7 {
            let q = CGFloat(p) - CGFloat(k) * 0.035
            guard q > 0 else { continue }
            dot(startX + way * q * 120, startY + q * 46, k == 0 ? RGB(1, 1, 1) : color, size: k == 0 ? 1 : 0.67,
                opacity: (1 - Double(k) / 7) * (1 - p * 0.6))
        }
    }

    /// Something that walks along the front edge of the shelf, in front of the icons, and turns round at each end.
    /// `turnsTo` says which way the picture faces as drawn: true for right.
    func walker(_ rows: [String], _ s: Stage, period: Double, offset: Double = 0, hop: CGFloat = 0, steps: Double = 4, facesRight: Bool = true,
                tint: RGB? = nil, alt: [String]? = nil) {
        guard front else { return }
        let p = frac(t / period + offset)
        let out = p < 0.5
        let q = out ? p * 2 : (1 - p) * 2
        let x = s.iconsLeft + (s.iconsRight - s.iconsLeft) * CGFloat(q)
        let beat = abs(sin(t * steps + offset * 9))
        let picture = (alt != nil && beat > 0.5) ? alt! : rows
        stand(picture, at: x, base: s.lip, lift: hop > 0 ? CGFloat(beat) * hop : (beat > 0.5 ? u : 0), tint: tint, flip: out != facesRight)
    }

    /// A long dragon that flies the length of the shelf, weaving behind some icons and in front of others.
    func dragon(_ s: Stage) {
        let period = 20.0
        let length = 44
        let spacing: CGFloat = 2 * u
        let travel = s.width + CGFloat(length) * spacing + 120
        let headX = s.left - 60 + CGFloat(frac(t / period)) * travel
        let middle = s.iconTop + (s.floor - s.iconTop) * 0.3
        let red = RGB(hex: "#e8362a"), gold = RGB(hex: "#ffd24a"), dark = RGB(hex: "#8a1410"), green = RGB(hex: "#2f9f4e")
        for i in (0..<length).reversed() {
            let x = headX - CGFloat(i) * spacing
            guard x > s.left - 40, x < s.right + 40 else { continue }
            // The wave runs along the body. Where it comes toward you the body is in front of the icons.
            let phase = Double(x) / 24 - t * 1.6
            let y = middle + CGFloat(sin(phase)) * 18
            guard (cos(phase) > 0) == front else { continue }
            if i == 0 {
                art(EffectArt.dragonHead, x: x - u, y: y - 3 * u)
                continue
            }
            // Thick in the middle, thinning to the tail.
            let rows = i > length - 6 ? 2 : (i > length - 12 || i < 3 ? 3 : 4)
            for col in 0..<2 {
                let cx = x + CGFloat(col) * u
                for row in 0..<rows {
                    let color: RGB = row == 0 ? dark : (row == rows - 1 ? gold : ((i * 2 + col + row) % 4 == 0 ? dark : red))
                    dot(cx, y + CGFloat(row - rows / 2) * u, color)
                }
            }
            // A crest of spines along the back, and two pairs of legs.
            if i % 3 == 1 { dot(x, y - CGFloat(rows / 2 + 1) * u, i % 2 == 0 ? gold : green) }
            if i == length / 4 || i == length * 2 / 3 {
                dot(x, y + CGFloat(rows - rows / 2) * u, dark)
                dot(x - u, y + CGFloat(rows - rows / 2 + 1) * u, gold)
            }
            if i == length - 1 { dot(x - u, y, gold); dot(x - 2 * u, y - u, gold) }
        }
    }

    /// Surf: a wave runs up the sand from the sea, breaks at the front of the shelf and throws spray up over the icons, then slides back.
    func surf(_ s: Stage) {
        guard front else { return }
        let period = 6.5
        let turn = Int((t / period).rounded(.down))
        let p = frac(t / period)
        let blue = RGB(hex: "#4fc3ff"), deep = RGB(hex: "#2f9fe8"), white = RGB(1, 1, 1)
        let reach = s.lip - s.back
        // In for the first half, a pause at the top, then back out more slowly.
        let run = p < 0.45 ? p / 0.45 : (p < 0.6 ? 1 : max(0, 1 - (p - 0.6) / 0.4))
        let strength = p < 0.6 ? 1.0 : 0.55
        var x = s.left + 20
        var i = 0
        while x < s.right - 20 {
            let wobble = sin(Double(i) * 0.35 + Double(turn) * 1.7) * 0.12 + sin(Double(i) * 0.9 + t * 2) * 0.05
            let edge = s.back + reach * CGFloat(min(1, max(0, run * (0.85 + wobble))))
            // Nearer the back the wave is still out in the sea strip, behind the icons.
            if edge > s.floor + u {
                dot(x, edge, white, opacity: strength)
                dot(x, edge - u, i % 3 == 0 ? white : blue, opacity: 0.8 * strength)
                dot(x, edge - 2 * u, deep, opacity: 0.55 * strength)
            }
            x += u
            i += 1
        }
        // The break: spray leaps from between the icons and falls back.
        let q = (p - 0.42) / 0.36
        guard q > 0, q < 1 else { return }
        for (g, gx) in s.gaps.enumerated() where (g + turn) % 2 == 0 {
            for k in 0..<7 {
                let spread = CGFloat(rnd(g * 11 + k, turn) - 0.5) * 64
                let power = 0.55 + 0.45 * rnd(g * 7 + k, turn + 3)
                let height = (s.lip - s.iconTop) * CGFloat(power) * 1.1
                let dx = gx + spread * CGFloat(q)
                let dy = s.lip - u - CGFloat(4 * q * (1 - q)) * height
                dot(dx, dy, k % 3 == 0 ? blue : white, size: k % 4 == 0 ? 1.5 : 1, opacity: 1 - q * 0.5)
            }
        }
    }

    /// Bats that swoop low, across the faces of the icons.
    func lowBats(_ s: Stage, count: Int) {
        guard front else { return }
        for i in 0..<count {
            let period = 11 + Double(i) * 3.5
            let p = frac(t / period + Double(i) * 0.41)
            let x = s.left - 30 + (s.width + 60) * CGFloat(i % 2 == 0 ? p : 1 - p)
            let y = s.iconTop + 6 + CGFloat(i) * 7 + CGFloat(sin(p * .pi * 6 + Double(i))) * 14
            let up = Int((t * 9 + Double(i) * 2).rounded(.down)) % 2 == 0
            art(up ? EffectArt.batUp : EffectArt.batDown, x: x, y: y)
        }
    }

    // MARK: Things that weave between the icons, as the dragon does

    /// Carries a line of things along the shelf on a wave. Where the wave comes toward you they are in front of the icons,
    /// elsewhere behind. Call it from both moving passes. `body` gets the place in the line and where to draw.
    func weave(_ s: Stage, period: Double, count: Int, spacing: CGFloat, swing: CGFloat = 16, wave: Double = 26, speed: Double = 1.4,
               height: CGFloat = 0.3, offset: Double = 0, leftward: Bool = false, _ body: (Int, CGFloat, CGFloat) -> Void) {
        let travel = s.width + CGFloat(count) * spacing + 120
        let gone = CGFloat(frac(t / period + offset)) * travel
        let middle = s.iconTop + (s.floor - s.iconTop) * height
        for i in (0..<count).reversed() {
            let x = leftward ? s.right + 60 - gone + CGFloat(i) * spacing : s.left - 60 + gone - CGFloat(i) * spacing
            guard x > s.left - 30, x < s.right + 30 else { continue }
            let phase = Double(x) / wave - t * speed
            guard (cos(phase) > 0) == front else { continue }
            body(i, x, middle + CGFloat(sin(phase)) * swing)
        }
    }

    /// A long ribbon in bands of colour that threads through the icons.
    func ribbon(_ s: Stage, colors: [RGB], period: Double = 17, offset: Double = 0, leftward: Bool = false) {
        weave(s, period: period, count: 70, spacing: u, swing: 14, wave: 30, speed: 1.2, offset: offset, leftward: leftward) { i, x, y in
            let color = colors[(i / 5) % colors.count]
            dot(x, y, color)
            dot(x, y + u, i % 5 == 0 ? color.mix(RGB(0, 0, 0), 0.25) : color)
            if i == 69 { dot(x - u, y - u, color); dot(x - u, y + 2 * u, color) }
        }
    }

    /// Geese in a V, flying through.
    func geese(_ s: Stage, period: Double = 24, leftward: Bool = true) {
        let travel = s.width + 200
        let gone = CGFloat(frac(t / period)) * travel
        let middle = s.iconTop + (s.floor - s.iconTop) * 0.15
        for i in 0..<7 {
            let rank = CGFloat((i + 1) / 2), side: CGFloat = i % 2 == 0 ? -1 : 1
            let x = leftward ? s.right + 60 - gone + rank * 12 : s.left - 60 + gone - rank * 12
            let phase = Double(x) / 46 - t * 0.8
            guard (cos(phase) > 0) == front else { continue }
            let up = Int((t * 5 + Double(i) * 0.6).rounded(.down)) % 2 == 0
            art(up ? EffectArt.gooseUp : EffectArt.gooseDown, x: x, y: middle + CGFloat(sin(phase)) * 12 + side * rank * 5, flip: leftward)
        }
    }

    /// Dolphins that leap from the sea behind the icons, over them, and dive in front with a splash.
    func dolphins(_ s: Stage, count: Int = 3) {
        for i in 0..<count {
            let cycle = 5.5 + Double(i) * 1.3
            let turn = Int((t / cycle + Double(i) * 0.37).rounded(.down))
            let p = frac(t / cycle + Double(i) * 0.37) / 0.42
            guard p < 1.25 else { continue }
            let right = (turn + i) % 2 == 0
            let from = s.iconsLeft + CGFloat(rnd(turn, 40 + i)) * (s.iconsRight - s.iconsLeft - 90)
            let reach: CGFloat = 90
            let q = min(p, 1)
            let x = right ? from + reach * CGFloat(q) : from + reach * CGFloat(1 - q)
            let base = s.back + (s.lip - s.back) * CGFloat(q)
            let y = base - CGFloat(sin(.pi * q)) * (s.back - s.iconTop + 22)
            // Up behind the icons, down in front of them.
            if p < 1, (q > 0.5) == front {
                art(EffectArt.dolphin, x: x - width(EffectArt.dolphin) / 2, y: y - height(EffectArt.dolphin), flip: !right)
            }
            if front, p >= 1 {
                let fade = (p - 1) / 0.25
                for k in 0..<6 {
                    let angle = Double(k) / 5 * .pi
                    dot(x + CGFloat(cos(angle)) * CGFloat(fade) * 14, s.lip - u - CGFloat(sin(angle)) * CGFloat(fade) * 12, k % 2 == 0 ? RGB(1, 1, 1) : RGB(hex: "#4fc3ff"), opacity: 1 - fade)
                }
            }
        }
    }

    /// A kite that swoops about the sky with a long tail, passing behind the icons and in front of them.
    func kite(_ s: Stage) {
        func place(_ time: Double) -> (CGFloat, CGFloat, Bool) {
            let a = time * 0.45
            let x = s.left + s.width * CGFloat(0.5 + 0.38 * sin(a * 0.6))
            let y = s.iconTop - 8 + CGFloat(sin(a * 1.7)) * 24
            return (x, y, cos(a * 1.7) > 0)
        }
        for k in (1..<22).reversed() {
            let (x, y, near) = place(t - Double(k) * 0.09)
            guard near == front else { continue }
            let drop = CGFloat(k) * 1.0 + CGFloat(sin(t * 5 + Double(k) * 0.7)) * 1.5
            dot(x, y + 7 * u + drop, k % 4 == 0 ? RGB(hex: "#4fa3ff") : (k % 4 == 2 ? RGB(hex: "#ffd24a") : RGB(1, 1, 1)), size: k % 4 == 0 ? 1 : 0.67)
        }
        let (x, y, near) = place(t)
        if near == front { art(EffectArt.kite, x: x - width(EffectArt.kite) / 2, y: y) }
    }

    /// Hot air balloons that drift across, some behind the icons and some in front.
    func hotAir(_ s: Stage, count: Int = 3) {
        for i in 0..<count {
            let p = frac(t / (46 + Double(i) * 11) + Double(i) * 0.31)
            let x = s.left - 30 + (s.width + 60) * CGFloat(i % 2 == 0 ? p : 1 - p)
            let phase = t * 0.35 + Double(i) * 2.1
            guard (cos(phase) > 0) == front else { continue }
            art(EffectArt.hotAir, x: x, y: s.iconTop - 26 + CGFloat(sin(phase)) * 16 + CGFloat(i) * 6, tint: EffectArt.party[(i * 2) % 6])
        }
    }
}
