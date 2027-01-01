import Foundation

/// More days of the year, mostly Canadian and American ones. Same four passes as the seasons.
extension EffectRenderer {
    func moreDays(_ s: Stage) {
        switch effect {
        case "familyday": familyDay(s)
        case "victoriaday": victoriaDay(s)
        case "fathersday": fathersDay(s)
        case "cincodemayo": cincoDeMayo(s)
        case "labourday": labourDay(s)
        case "columbus": columbus(s)
        case "blackfriday": blackFriday(s)
        default: break
        }
    }

    // MARK: Family Day: everyone out in the snow

    private func familyDay(_ s: Stage) {
        switch (front, moving) {
        case (false, false):
            snowLine(s)
            gaps(s, every: 2) { x, i in pine(x, s.back, tall: s.tall(10 + i % 4, unit: u), seed: i, snow: true) }
        case (false, true):
            stars(s, count: 12, every: 12)
            falling(s, count: 60, colors: EffectArt.snow, sway: 6, slow: 5, fast: 11)
        case (true, false):
            gaps(s, every: 2) { x, i in mound(x, s.lip, wide: 3 + i % 2, high: 2, seed: i, colors: EffectArt.snow) }
            stand(EffectArt.dad, at: leftSpot(s) - 9, base: ground(s))
            stand(EffectArt.mum, at: leftSpot(s) + 9, base: ground(s))
            stand(EffectArt.snowman, at: rightSpot(s) + 2, base: ground(s))
        case (true, true):
            falling(s, count: 60, colors: EffectArt.snow, sway: 6, slow: 5, fast: 11)
            // One child rides the sled, two more run after it.
            walker(EffectArt.sled, s, period: 22, steps: 0)
            walker(EffectArt.kid, s, period: 22, offset: -0.04, hop: 3, steps: 8)
            walker(EffectArt.kid2, s, period: 22, offset: -0.075, hop: 3, steps: 8)
        }
    }

    // MARK: Victoria Day: fireworks and tulips

    private func victoriaDay(_ s: Stage) {
        let gold = RGB(hex: "#ffd24a"), purple = RGB(hex: "#b98cff")
        switch (front, moving) {
        case (false, false):
            gaps(s, every: 3) { x, i in roundTree(x, s.back, tall: s.tall(10 + i % 3, unit: u), seed: i, leaves: .spring) }
        case (false, true):
            stars(s, count: 14, every: 10)
            fireworks(s, count: 6, colors: [gold, purple, RGB(1, 1, 1), RGB(hex: "#e8362a")])
            ribbon(s, colors: [purple, gold])
        case (true, false):
            let tulips = [RGB(hex: "#e8362a"), gold, purple, RGB(hex: "#ff8fb8")]
            gaps(s, every: 1) { x, i in flower(x, s.lip, tall: 2 + i % 3, color: tulips[i % 4], cup: true) }
            stand(EffectArt.crown, at: leftSpot(s), base: ground(s))
            stand(EffectArt.canada, at: rightSpot(s), base: ground(s))
        case (true, true):
            twinkles(s, count: 14, color: gold)
            ribbon(s, colors: [purple, gold])
        }
    }

    // MARK: Father's Day: a game of catch and a kite

    private func fathersDay(_ s: Stage) {
        switch (front, moving) {
        case (false, false):
            gaps(s, every: 3) { x, i in roundTree(x, s.back, tall: s.tall(10 + i % 3, unit: u), seed: i, leaves: .summer) }
        case (false, true):
            for c in 0..<2 { cloud(s.left + s.width * CGFloat(frac(t / 70 + Double(c) * 0.5)), 4 + CGFloat(c) * 9) }
            kite(s)
        case (true, false):
            gaps(s, every: 1) { x, i in
                if i % 3 == 0 { flower(x, s.lip, tall: 2, color: EffectArt.blooms[i % 3]) } else { grass(x, s.lip) }
            }
        case (true, true):
            kite(s)
            // Dad throws, the ball arcs over the icons, and it comes back.
            let a = leftSpot(s), b = rightSpot(s)
            let round = 3.4
            let p = frac(t / round)
            let dadThrows = Int((t / round).rounded(.down)) % 2 == 0
            stand(dadThrows && p < 0.18 ? EffectArt.dadThrow : EffectArt.dad, at: a, base: ground(s))
            stand(!dadThrows && p < 0.18 ? EffectArt.kid2Throw : EffectArt.kid2, at: b, base: ground(s))
            if p < 0.8 {
                let q = p / 0.8
                let from = dadThrows ? a : b, to = dadThrows ? b : a
                dot(from + (to - from) * CGFloat(q), ground(s) - 20 - CGFloat(sin(.pi * q)) * (s.floor - s.iconTop + 12), RGB(1, 1, 1), size: 1.5)
            }
        }
    }

    // MARK: Cinco de Mayo

    private func cincoDeMayo(_ s: Stage) {
        let flag = [RGB(hex: "#2f9f4e"), RGB(1, 1, 1), RGB(hex: "#e8362a")]
        switch (front, moving) {
        case (false, false):
            disc(s.right - 70, 20, radius: 4, color: RGB(hex: "#ffd24a"), edge: RGB(hex: "#ffb01f"))
            gaps(s, every: 2) { x, i in cactus(x, s.back, tall: s.tall(7 + i % 4, unit: u), seed: i) }
        case (false, true):
            // Cut paper flags on a string, fluttering.
            string(s, y: max(4, s.iconTop - 30), step: 22, sag: 5, line: RGB(1, 1, 1)) { x, y, i in
                let color = EffectArt.party[i % 6]
                let flutter = Int((t * 3 + Double(i)).rounded(.down)) % 2 == 0 ? 0 : u
                for row in 0..<3 { for col in -1...1 where !(row == 1 && col == 0) { dot(x + CGFloat(col) * u + (row == 2 ? flutter : 0), y + CGFloat(row + 1) * u, color) } }
            }
            // A pinata swings on its cord.
            let swing = CGFloat(sin(t * 1.8)) * 7
            let px = leftSpot(s), top = max(2, s.iconTop - 24)
            for k in 0..<4 { dot(px + swing * CGFloat(k) / 4, top - CGFloat(4 - k) * u * 2, RGB(1, 1, 1), size: 0.67) }
            art(EffectArt.pinata, x: px + swing - width(EffectArt.pinata) / 2, y: top)
            ribbon(s, colors: flag)
        case (true, false):
            stand(EffectArt.sombrero, at: rightSpot(s) + 2, base: ground(s))
            gaps(s, every: 1) { x, i in
                switch i % 3 {
                case 0: stand(EffectArt.maraca, at: x, base: s.lip, flip: i % 2 == 0)
                case 1: flower(x, s.lip, tall: 2, color: EffectArt.blooms[i % EffectArt.blooms.count])
                default: grass(x, s.lip)
                }
            }
        case (true, true):
            confetti(s, count: 30)
            ribbon(s, colors: flag)
        }
    }

    /// A tall cactus with two arms.
    private func cactus(_ x: CGFloat, _ base: CGFloat, tall: Int, seed: Int) {
        let green = RGB(hex: "#2f9f4e"), light = RGB(hex: "#6fd62a"), dark = RGB(hex: "#1f7a3a")
        for row in 0..<tall {
            cell(x, base, -1, row, dark)
            cell(x, base, 0, row, row % 3 == 1 ? light : green)
            cell(x, base, 1, row, green)
        }
        cell(x, base, 0, tall, green)
        let left = tall / 2 + seed % 2, right = tall / 2 + 2 - seed % 2
        for k in 0..<4 {
            for col in 0..<2 {
                cell(x, base, -4 + col, left + k, col == 0 ? dark : green)
                cell(x, base, 3 + col, right + k, col == 0 ? green : dark)
            }
        }
        for col in -3...(-2) { cell(x, base, col, left, green) }
        for col in 2...3 { cell(x, base, col, right, green) }
        if seed % 3 == 0 { for col in -1...1 { cell(x, base, col, tall + (col == 0 ? 1 : 0), RGB(hex: "#ff8fb8")) } }
    }

    // MARK: Labour Day: a cookout under hot air balloons

    private func labourDay(_ s: Stage) {
        switch (front, moving) {
        case (false, false):
            gaps(s, every: 2) { x, i in roundTree(x, s.back, tall: s.tall(10 + i % 4, unit: u), seed: i, leaves: i % 3 == 0 ? .autumn : .summer) }
        case (false, true):
            for c in 0..<2 { cloud(s.left + s.width * CGFloat(frac(t / 80 + Double(c) * 0.5)), 3 + CGFloat(c) * 10) }
            hotAir(s)
        case (true, false):
            stand(EffectArt.grill, at: leftSpot(s), base: ground(s))
            stand(EffectArt.basket, at: rightSpot(s), base: ground(s))
            gaps(s, every: 1) { x, i in
                if i % 3 == 1 { flower(x, s.lip, tall: 2, color: EffectArt.blooms[i % 3]) } else { grass(x, s.lip) }
            }
        case (true, true):
            hotAir(s)
            // Smoke curls up from the grill.
            for k in 0..<6 {
                let p = frac(t / 2.8 + Double(k) / 6)
                dot(leftSpot(s) + CGFloat(sin(p * 6 + Double(k))) * 4, ground(s) - height(EffectArt.grill) - CGFloat(p) * 30, RGB(hex: "#dfe6ee"), opacity: (1 - p) * 0.8)
            }
            butterflies(s, count: 2)
        }
    }

    // MARK: Columbus Day: a ship at sea

    private func columbus(_ s: Stage) {
        switch (front, moving) {
        case (false, false):
            sea(s, crests: false)
        case (false, true):
            sea(s, crests: true)
            ship(s)
            dolphins(s, count: 2)
            for i in 0..<2 {
                let p = frac(t / (20 + Double(i) * 7) + Double(i) * 0.5)
                let up = Int((t * 5 + Double(i)).rounded(.down)) % 2 == 0
                art(up ? EffectArt.gullUp : EffectArt.gullDown, x: s.left + s.width * CGFloat(i == 0 ? p : 1 - p), y: 8 + CGFloat(i) * 12)
            }
        case (true, false):
            stand(EffectArt.anchor, at: leftSpot(s), base: ground(s))
            stand(EffectArt.barrel, at: rightSpot(s), base: ground(s))
            stand(EffectArt.barrel, at: rightSpot(s) + 16, base: s.lip)
        case (true, true):
            dolphins(s, count: 2)
        }
    }

    /// A sailing ship that crosses behind the icons. Its sails stand clear above them.
    private func ship(_ s: Stage) {
        let x = s.left - 50 + CGFloat(frac(t / 44)) * (s.width + 100)
        let base = s.back + u + (Int((t * 1.2).rounded(.down)) % 2 == 0 ? 0 : u)
        let wood = RGB(hex: "#553016"), rail = RGB(hex: "#7a4a22"), sail = RGB(1, 1, 1), shade = RGB(hex: "#e6dcc0")
        let tall = s.tall(12, unit: u)
        for row in 0..<3 {
            for col in (-5 - row)...(5 + row) { cell(x, base, col, row, row == 2 ? rail : wood) }
        }
        for row in 3...tall { cell(x, base, 0, row, rail) }
        let split = 3 + (tall - 3) * 3 / 5
        for row in 5..<tall - 1 where row != split {
            let half = row < split ? 6 : 4
            let belly = row == 5 || row == split - 1 || row == split + 1 || row == tall - 2 ? 1 : 0
            for col in (-half + belly)...(half - belly) where col != 0 { cell(x, base, col, row, col == -half + belly ? shade : sail) }
        }
        cell(x, base, 1, tall, RGB(hex: "#e8362a"))
        cell(x, base, 2, tall, RGB(hex: "#e8362a"))
    }

    // MARK: Black Friday

    private func blackFriday(_ s: Stage) {
        switch (front, moving) {
        case (false, true):
            twinkles(s, count: 16, color: RGB(hex: "#ffd24a"), below: s.iconTop)
            falling(s, count: 26, art: EffectArt.tag, colors: EffectArt.party, sway: 8, slow: 5, fast: 9)
        case (true, false):
            gaps(s, every: 2) { x, i in stand(EffectArt.bag, at: x, base: s.lip, tint: EffectArt.party[i % 6]) }
            stand(EffectArt.gift, at: leftSpot(s), base: ground(s), tint: EffectArt.party[0])
            stand(EffectArt.bag, at: rightSpot(s) - 6, base: ground(s), tint: EffectArt.party[3])
            stand(EffectArt.bag, at: rightSpot(s) + 10, base: s.lip, tint: EffectArt.party[1])
        case (true, true):
            falling(s, count: 26, art: EffectArt.tag, colors: EffectArt.party, sway: 8, slow: 5, fast: 9)
            // A full cart races along the front and back.
            walker(EffectArt.cart, s, period: 12, steps: 10)
        default: break
        }
    }
}
