import Foundation

/// The four seasons. Each is drawn in four passes: scenery and motion behind the icons, then scenery and motion in front.
extension EffectRenderer {
    func scene(_ s: Stage) {
        switch effect {
        case "winter": winter(s)
        case "spring": spring(s)
        case "summer": summer(s)
        case "autumn": autumn(s)
        default: holiday(s)
        }
    }

    /// Where things beside the icons stand: a little back from the front edge.
    func ground(_ s: Stage) -> CGFloat { s.lip - Tokens.Shelf.px * 2 }
    /// The far ends of the shelf, outside the two spots.
    func farLeft(_ s: Stage) -> CGFloat { s.left + 26 }
    func farRight(_ s: Stage) -> CGFloat { s.right - 26 }

    /// A line of snow lying along the back edge of the shelf.
    func snowLine(_ s: Stage) {
        var x = s.left + 18
        var i = 0
        while x < s.right - 18 {
            if rnd(i, 21) < 0.8 { cell(x, s.back, 0, 0, EffectArt.snow[i % 2]) }
            if rnd(i, 22) < 0.25 { cell(x, s.back, 0, 1, EffectArt.snow[0]) }
            x += u
            i += 1
        }
    }

    // MARK: Winter

    private func winter(_ s: Stage) {
        switch (front, moving) {
        case (false, false):
            snowLine(s)
            gaps(s, every: 2) { x, i in
                let tall = s.tall(9 + i % 4, unit: u)
                if i % 4 != 2 { pine(x, s.back, tall: tall + 3, seed: i, snow: true) } else { bareTree(x, s.back, tall: tall, seed: i, snow: true) }
            }
        case (false, true):
            stars(s, count: 14, every: 11)
            falling(s, count: 90, colors: EffectArt.snow, sway: 6, slow: 5, fast: 11)
        case (true, false):
            gaps(s, every: 1) { x, i in mound(x, s.lip, wide: 3 + i % 3, high: 2 + i % 2, seed: i, colors: EffectArt.snow) }
        case (true, true):
            falling(s, count: 90, colors: EffectArt.snow, sway: 6, slow: 5, fast: 11)
            snowballFight(s)
            // A snowman waddles along the front of the shelf and back.
            walker(EffectArt.snowman, s, period: 46, offset: 0.2, steps: 3)
        }
    }

    /// One throws, the ball arcs over the icons, then the other throws back.
    private func snowballFight(_ s: Stage) {
        let a = leftSpot(s), b = rightSpot(s)
        let round = 3.2
        let turn = Int((t / round).rounded(.down))
        let p = frac(t / round)
        let leftThrows = turn % 2 == 0
        stand(leftThrows && p < 0.18 ? EffectArt.kidThrow : EffectArt.kid, at: a, base: ground(s))
        stand(!leftThrows && p < 0.18 ? EffectArt.kid2Throw : EffectArt.kid2, at: b, base: ground(s))
        let from = leftThrows ? a : b, to = leftThrows ? b : a
        let handY = ground(s) - height(EffectArt.kid) + 2
        if p < 0.75 {
            let q = p / 0.75
            dot(from + (to - from) * CGFloat(q), handY - CGFloat(sin(.pi * q)) * (s.floor - s.iconTop + 14), RGB(1, 1, 1), size: 1.5)
        } else if p < 0.9 {
            let spread = CGFloat((p - 0.75) / 0.15) * 7
            for k in 0..<5 {
                let angle = Double(k) / 5 * 2 * .pi
                dot(to + CGFloat(cos(angle)) * spread, handY + 4 + CGFloat(sin(angle)) * spread, RGB(1, 1, 1), opacity: 1 - (p - 0.75) / 0.15)
            }
        }
    }

    // MARK: Spring

    private func spring(_ s: Stage) {
        // A shower passes every so often.
        let cycle = 36.0
        let wet = frac(t / cycle) < 0.3
        switch (front, moving) {
        case (false, false):
            gaps(s, every: 3) { x, i in roundTree(x, s.back, tall: s.tall(10 + i % 3, unit: u), seed: i, leaves: .spring) }
            bush(farLeft(s), ground(s), wide: 5, high: 4, seed: 5, leaves: .rose)
            bush(farRight(s), ground(s), wide: 5, high: 4, seed: 9, leaves: .rose)
        case (false, true):
            falling(s, count: 18, art: EffectArt.petal, colors: [RGB(1, 1, 1)], sway: 10, slow: 6, fast: 11)
            if wet { rain(s) }
        case (true, false):
            gaps(s, every: 1) { x, i in
                let color = EffectArt.blooms[i % EffectArt.blooms.count]
                if i % 3 == 2 { grass(x, s.lip) } else { flower(x, s.lip, tall: 2 + i % 3, color: color, cup: i % 2 == 0) }
            }
            flower(leftSpot(s), ground(s), tall: 5, color: EffectArt.blooms[0], cup: true)
            flower(leftSpot(s) + 10, ground(s), tall: 3, color: EffectArt.blooms[1])
            flower(rightSpot(s), ground(s), tall: 5, color: EffectArt.blooms[3], cup: true)
            flower(rightSpot(s) - 10, ground(s), tall: 3, color: EffectArt.blooms[4])
        case (true, true):
            butterflies(s, count: 3)
            falling(s, count: 18, art: EffectArt.petal, colors: [RGB(1, 1, 1)], sway: 10, slow: 6, fast: 11)
            if wet { rain(s) }
        }
    }

    /// Clouds drift over and rain falls on a slant.
    func rain(_ s: Stage) {
        if !front {
            for c in 0..<4 {
                let p = frac(t / 30 + Double(c) * 0.25)
                cloud(s.left + s.width * CGFloat(p), 2 + CGFloat(c % 2) * 8, color: RGB(hex: "#e6edf5"), shade: RGB(hex: "#9fb0c4"))
            }
        }
        for i in 0..<70 where (i % 3 == 0) == front {
            let p = frac(t / (0.9 + 0.5 * rnd(i, 1)) + rnd(i, 2))
            let x = s.left + CGFloat(rnd(i, 3)) * s.width - CGFloat(p) * 14
            let y = 12 + CGFloat(p) * (s.floor - 12)
            dot(x, y, RGB(hex: "#8ec5ff"), size: 0.67, opacity: 0.8)
            dot(x + 1.5, y - u, RGB(hex: "#8ec5ff"), size: 0.67, opacity: 0.5)
        }
    }

    func butterflies(_ s: Stage, count: Int) {
        for i in 0..<count {
            let p = frac(t / (14 + Double(i) * 5) + Double(i) * 0.4)
            let x = s.left + s.width * CGFloat(i % 2 == 0 ? p : 1 - p)
            let y = s.iconTop - 6 + CGFloat(sin(t * 2.2 + Double(i) * 3)) * 12
            let open = Int((t * 7 + Double(i)).rounded(.down)) % 2 == 0
            art(open ? EffectArt.butterflyOpen : EffectArt.butterflyShut, x: x, y: y, tint: EffectArt.party[(i * 2 + 3) % 6])
        }
    }

    // MARK: Summer

    private func summer(_ s: Stage) {
        let sunX = s.right - 70, sunY: CGFloat = 20
        switch (front, moving) {
        case (false, false):
            disc(sunX, sunY, radius: 4, color: RGB(hex: "#ffd24a"), edge: RGB(hex: "#ffb01f"))
            sea(s, crests: false)
            gaps(s, every: 3, from: 1) { x, i in palm(x, s.back, tall: s.tall(9 + i % 4, unit: u), seed: i) }
        case (false, true):
            // The sun's rays breathe in and out.
            let long = Int((t * 1.5).rounded(.down)) % 2 == 0
            for k in 0..<8 {
                let angle = Double(k) / 8 * 2 * .pi
                let reach = CGFloat(k % 2 == 0 ? (long ? 7 : 6) : (long ? 6 : 7)) * u
                dot(sunX + CGFloat(cos(angle)) * reach, sunY + CGFloat(sin(angle)) * reach, RGB(hex: "#ffd24a"))
            }
            sea(s, crests: true)
            dolphins(s)
            for i in 0..<2 {
                let p = frac(t / (18 + Double(i) * 7) + Double(i) * 0.5)
                let up = Int((t * 5 + Double(i)).rounded(.down)) % 2 == 0
                art(up ? EffectArt.gullUp : EffectArt.gullDown, x: s.left + s.width * CGFloat(i == 0 ? p : 1 - p), y: 10 + CGFloat(i) * 14 + CGFloat(sin(t + Double(i))) * 4)
            }
        case (true, false):
            stand(EffectArt.umbrella, at: leftSpot(s) - 10, base: ground(s))
            stand(EffectArt.chair, at: leftSpot(s) + 8, base: s.lip)
            stand(EffectArt.ball, at: rightSpot(s), base: ground(s))
            gaps(s, every: 5, from: 2) { x, i in mound(x, s.lip, wide: 2, high: 1, seed: i, colors: [RGB(hex: "#f2dba8"), RGB(hex: "#e8c98a")]) }
            gaps(s, every: 7, from: 4) { x, i in flower(x, s.lip, tall: 2, color: EffectArt.blooms[i % 3]) }
        case (true, true):
            dolphins(s)
            // Water slides up the two ends of the shelf and back.
            let reach = 16 + CGFloat(sin(t * 0.9)) * 12
            for row in 0..<3 {
                let y = s.lip - CGFloat(row + 1) * u
                var x: CGFloat = 0
                while x < reach - CGFloat(row) * 4 {
                    let foam = x + u >= reach - CGFloat(row) * 4
                    dot(s.right - 14 - x, y, foam ? RGB(1, 1, 1) : RGB(hex: "#4fc3ff"), opacity: 0.85)
                    dot(s.left + 14 + x, y, foam ? RGB(1, 1, 1) : RGB(hex: "#4fc3ff"), opacity: 0.85)
                    x += u
                }
            }
            surf(s)
            // A crab walks along the front and back again.
            let p = frac(t / 40)
            let walk = p < 0.5 ? p * 2 : (1 - p) * 2
            let step = Int((t * 6).rounded(.down)) % 2 == 0
            stand(step ? EffectArt.crab : EffectArt.crabStep, at: s.iconsLeft + (s.iconsRight - s.iconsLeft) * CGFloat(walk), base: s.lip)
        }
    }

    /// A strip of sea along the back of the shelf, with crests that travel.
    func sea(_ s: Stage, crests: Bool) {
        let blues = [RGB(hex: "#1f7ae0"), RGB(hex: "#2f9fe8"), RGB(hex: "#4fc3ff")]
        var x = s.left + 24
        var i = 0
        while x < s.right - 24 {
            if crests {
                let wave = sin(Double(i) * 0.5 - t * 1.6)
                if wave > 0.82 { cell(x, s.back, 0, 2, RGB(1, 1, 1)) }
                if sin(Double(i) * 0.31 + t * 1.1) > 0.9 { cell(x, s.back, 0, 1, RGB(hex: "#dff3ff")) }
            } else {
                for row in 0..<3 { cell(x, s.back, 0, row, blues[row]) }
            }
            x += u
            i += 1
        }
    }

    // MARK: Autumn

    private func autumn(_ s: Stage) {
        switch (front, moving) {
        case (false, false):
            gaps(s, every: 2) { x, i in
                let tall = s.tall(10 + i % 4, unit: u)
                if i % 6 == 4 { bareTree(x, s.back, tall: tall, seed: i) } else { roundTree(x, s.back, tall: tall, seed: i, leaves: i % 4 == 2 ? .lateAutumn : .autumn) }
            }
            bush(farLeft(s), ground(s), wide: 4, high: 4, seed: 3, leaves: .autumn)
            bush(farRight(s), ground(s), wide: 5, high: 3, seed: 8, leaves: .autumn)
        case (false, true):
            falling(s, count: 54, art: EffectArt.leaf, colors: EffectArt.leaves, sway: 12, slow: 5, fast: 10)
            geese(s)
        case (true, false):
            gaps(s, every: 1) { x, i in
                if i % 3 == 1 { stand(EffectArt.acorn, at: x, base: s.lip) } else { mound(x, s.lip, wide: 3 + i % 3, high: 2 + i % 2, seed: i, colors: EffectArt.leaves) }
            }
            stand(EffectArt.pumpkinPlain, at: rightSpot(s), base: ground(s))
            mound(leftSpot(s), ground(s), wide: 4, high: 3, seed: 77, colors: EffectArt.leaves)
        case (true, true):
            falling(s, count: 54, art: EffectArt.leaf, colors: EffectArt.leaves, sway: 12, slow: 5, fast: 10)
            geese(s)
        }
    }
}
