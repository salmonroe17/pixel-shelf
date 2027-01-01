import Foundation

/// The days of the year. Same four passes as the seasons.
extension EffectRenderer {
    func holiday(_ s: Stage) {
        switch effect {
        case "christmas": christmas(s)
        case "newyear": newYear(s)
        case "lunarnewyear": lunarNewYear(s)
        case "valentines": valentines(s, gold: false)
        case "anniversary": valentines(s, gold: true)
        case "stpatricks": stPatricks(s)
        case "easter": easter(s)
        case "earthday": garden(s, hearts: false)
        case "mothersday": garden(s, hearts: true)
        case "canadaday": flagDay(s, flag: EffectArt.canada, colors: [RGB(hex: "#e8362a"), RGB(1, 1, 1)], maple: true)
        case "independence": flagDay(s, flag: EffectArt.stripes, colors: [RGB(hex: "#e8362a"), RGB(1, 1, 1), RGB(hex: "#4fa3ff")], maple: false)
        case "thanksgiving": thanksgiving(s)
        case "halloween": halloween(s)
        case "remembrance": remembrance(s)
        case "diwali": diwali(s)
        case "hanukkah": hanukkah(s)
        case "birthday": birthday(s)
        case "veterans": flagDay(s, flag: EffectArt.stripes, colors: [RGB(hex: "#e8362a"), RGB(1, 1, 1), RGB(hex: "#4fa3ff")], maple: false, quiet: true)
        default: moreDays(s)
        }
    }

    // MARK: Christmas, as the nativity

    private func christmas(_ s: Stage) {
        let stableX = s.iconsLeft - 32
        switch (front, moving) {
        case (false, false):
            snowLine(s)
            gaps(s, every: 3, from: 1) { x, i in pine(x, s.back, tall: s.tall(11 + i % 4, unit: u), seed: i, snow: true) }
        case (false, true):
            // The star stands over the stable and its light reaches down.
            let glow = 0.75 + 0.25 * sin(t * 2.4)
            art(EffectArt.star, x: stableX - width(EffectArt.star) / 2, y: 6, opacity: glow)
            var y: CGFloat = 6 + height(EffectArt.star)
            var k = 0
            while y < s.lip - height(EffectArt.stable) - 4 {
                dot(stableX - u / 2, y, RGB(hex: "#fff2cc"), opacity: (k % 2 == 0 ? 0.5 : 0.25) * glow)
                y += u
                k += 1
            }
            stars(s, count: 26, every: 9)
            twinkles(s, count: 18, below: s.iconTop)
            falling(s, count: 40, colors: EffectArt.snow, sway: 5, slow: 6, fast: 12)
        case (true, false):
            stand(EffectArt.stable, at: stableX, base: s.lip)
            gaps(s, every: 3) { x, i in mound(x, s.lip, wide: 3, high: 2, seed: i, colors: EffectArt.snow) }
            // Shepherds watching their flock, in front of the icons.
            if s.gaps.count > 6 {
                stand(EffectArt.shepherd, at: s.gaps[2], base: s.lip)
                stand(EffectArt.sheep, at: s.gaps[3], base: s.lip)
                stand(EffectArt.sheep, at: s.gaps[4], base: s.lip, flip: true)
            }
        case (true, true):
            // Three wise men come along the shelf, following the star.
            let n = s.gaps.count
            for k in 0..<3 where n > 8 {
                let x = s.gaps[n - 2 - k] + CGFloat(sin(t * 0.25)) * 3
                let bob = Int((t * 2 + Double(k)).rounded(.down)) % 2 == 0 ? u : 0
                stand(EffectArt.wiseMan, at: x, base: s.lip, lift: bob, tint: EffectArt.robes[k])
            }
            stand(EffectArt.camel, at: rightSpot(s) + 6, base: ground(s), flip: true)
            // The light round the child.
            let halo = 0.5 + 0.5 * sin(t * 3)
            dot(stableX - 4 * u, s.lip - 5 * u, RGB(hex: "#fff6c8"), opacity: halo)
            dot(stableX + 2 * u, s.lip - 5 * u, RGB(hex: "#fff6c8"), opacity: 1 - halo)
            falling(s, count: 40, colors: EffectArt.snow, sway: 5, slow: 6, fast: 12)
        }
    }

    // MARK: New Year and Lunar New Year

    private func newYear(_ s: Stage) {
        switch (front, moving) {
        case (false, true):
            stars(s, count: 20, every: 8)
            fireworks(s, count: 5, colors: EffectArt.party)
            for i in 0..<5 {
                let p = frac(t / (9 + 3 * rnd(i, 1)) + rnd(i, 2))
                art(EffectArt.balloon, x: s.left + CGFloat(rnd(i, 3)) * s.width, y: s.floor - CGFloat(p) * (s.floor + 20), tint: EffectArt.party[i % 6])
            }
        case (true, false):
            stand(EffectArt.hat, at: leftSpot(s), base: ground(s), tint: EffectArt.party[4])
            stand(EffectArt.hat, at: rightSpot(s), base: ground(s), tint: EffectArt.party[3])
            gaps(s, every: 3, from: 1) { x, i in stand(EffectArt.hat, at: x, base: s.lip, tint: EffectArt.party[i % 6]) }
        case (true, true):
            confetti(s, count: 40)
            lights(s, y: s.lip - u, colors: EffectArt.party)
        default: break
        }
    }

    private func lunarNewYear(_ s: Stage) {
        let gold = RGB(hex: "#ffd24a"), red = RGB(hex: "#e8362a")
        switch (front, moving) {
        case (false, true):
            stars(s, count: 16, every: 10)
            fireworks(s, count: 4, colors: [red, gold, RGB(hex: "#ff8a1f")])
            dragon(s)
            // Lanterns on a string, swinging a little.
            string(s, y: max(4, s.iconTop - 34), step: 44, sag: 6, line: gold) { x, y, i in
                let swing = CGFloat(sin(t * 1.4 + Double(i))) * 1.5
                art(EffectArt.lantern, x: x - width(EffectArt.lantern) / 2 + swing, y: y)
            }
        case (true, false):
            for (k, x) in [leftSpot(s), rightSpot(s)].enumerated() {
                for j in 0..<3 { stand(EffectArt.cracker, at: x - 6 + CGFloat(j) * 6, base: ground(s) - CGFloat((j + k) % 2) * u) }
            }
            gaps(s, every: 3) { x, _ in stand(EffectArt.coin, at: x, base: s.lip) }
        case (true, true):
            dragon(s)
            falling(s, count: 20, art: EffectArt.coin, colors: [gold], sway: 4, slow: 4, fast: 8)
            for (k, x) in [leftSpot(s), rightSpot(s)].enumerated() {
                for j in 0..<4 {
                    let p = frac(t * 2 + Double(j) * 0.25 + Double(k) * 0.4)
                    let angle = Double(j) * 1.9 + Double(k)
                    dot(x + CGFloat(cos(angle)) * CGFloat(p) * 12, ground(s) - 14 - CGFloat(p) * 12 * CGFloat(abs(sin(angle))), j % 2 == 0 ? gold : red, opacity: 1 - p)
                }
            }
        default: break
        }
    }

    // MARK: Valentine's Day and anniversary

    private func valentines(_ s: Stage, gold: Bool) {
        switch (front, moving) {
        case (false, false):
            gaps(s, every: 3) { x, i in roundTree(x, s.back, tall: s.tall(9 + i % 3, unit: u), seed: i, leaves: .rose) }
        case (false, true):
            rising(s, count: gold ? 14 : 20, art: EffectArt.heart, colors: EffectArt.hearts)
            if gold { twinkles(s, count: 16, color: RGB(hex: "#ffd98a")) }
            heartChain(s)
        case (true, false):
            gaps(s, every: 1) { x, i in
                if i % 2 == 0 { flower(x, s.lip, tall: 3 + i % 2, color: i % 4 == 0 ? RGB(hex: "#e8362a") : RGB(hex: "#ff8fb8"), cup: true) } else { grass(x, s.lip, color: RGB(hex: "#3f9f3a")) }
            }
            if gold {
                stand(EffectArt.glass, at: rightSpot(s) - 6, base: ground(s))
                stand(EffectArt.glass, at: rightSpot(s) + 8, base: ground(s))
                stand(EffectArt.gift, at: leftSpot(s), base: ground(s), tint: RGB(hex: "#e8a0b0"))
            } else {
                stand(EffectArt.gift, at: leftSpot(s), base: ground(s), tint: RGB(hex: "#ff5f8f"))
                bush(rightSpot(s), ground(s), wide: 4, high: 4, seed: 12, leaves: .rose)
            }
        case (true, true):
            rising(s, count: gold ? 14 : 20, art: EffectArt.heart, colors: EffectArt.hearts)
            if gold { twinkles(s, count: 16, color: RGB(hex: "#ffd98a")) }
            heartChain(s)
        }
    }

    /// A chain of hearts that threads through the icons.
    private func heartChain(_ s: Stage) {
        weave(s, period: 22, count: 14, spacing: 14, swing: 14, wave: 30, speed: 1.0) { i, x, y in
            art(EffectArt.heart, x: x, y: y, tint: EffectArt.hearts[i % 3])
        }
    }

    // MARK: St Patrick's Day

    private func stPatricks(_ s: Stage) {
        let potX = rightSpot(s) + 2
        switch (front, moving) {
        case (false, false):
            gaps(s, every: 4, from: 1) { x, i in roundTree(x, s.back, tall: s.tall(9 + i % 3, unit: u), seed: i, leaves: .summer) }
        case (false, true):
            falling(s, count: 18, art: EffectArt.clover, colors: [RGB(1, 1, 1)], sway: 8, slow: 6, fast: 10)
        case (true, false):
            gaps(s, every: 1) { x, i in
                if i % 2 == 0 { stand(EffectArt.clover, at: x, base: s.lip) } else { grass(x, s.lip) }
            }
            stand(EffectArt.pot, at: potX, base: ground(s))
            stand(EffectArt.hat, at: leftSpot(s), base: ground(s), tint: RGB(hex: "#2f9f4e"))
        case (true, true):
            // Coins hop out of the pot and the gold glints.
            for i in 0..<3 {
                let p = frac(t / 1.6 + Double(i) / 3)
                let top = ground(s) - height(EffectArt.pot)
                art(EffectArt.coin, x: potX - 6 + CGFloat(i) * 5 + CGFloat(p) * CGFloat(i - 1) * 8, y: top - 8 - CGFloat(sin(.pi * p)) * 16, opacity: 1 - p * 0.6)
                art(EffectArt.sparkle, x: potX - 10 + CGFloat(i) * 8, y: top - 6, tint: RGB(hex: "#fff6c8"), opacity: max(0, sin(t * 3 + Double(i) * 2.1)))
            }
            falling(s, count: 18, art: EffectArt.clover, colors: [RGB(1, 1, 1)], sway: 8, slow: 6, fast: 10)
            // A leprechaun pelts along the front after a coin that keeps hopping out of reach, then chases it back.
            let p = frac(t / 11)
            let out = p < 0.5
            let q = out ? p * 2 : (1 - p) * 2
            let x = s.iconsLeft + (s.iconsRight - s.iconsLeft) * CGFloat(q)
            let stride = Int((t * 9).rounded(.down)) % 2 == 0
            stand(stride ? EffectArt.leprechaun : EffectArt.leprechaunRun, at: x, base: s.lip, lift: stride ? 0 : u, flip: !out)
            stand(EffectArt.coin, at: x + (out ? 18 : -18), base: s.lip, lift: CGFloat(abs(sin(t * 7))) * 12)
        }
    }

    // MARK: Easter

    private func easter(_ s: Stage) {
        switch (front, moving) {
        case (false, false):
            gaps(s, every: 3) { x, i in roundTree(x, s.back, tall: s.tall(10 + i % 3, unit: u), seed: i, leaves: .spring) }
        case (false, true):
            falling(s, count: 14, art: EffectArt.petal, colors: [RGB(1, 1, 1)], sway: 9, slow: 6, fast: 10)
        case (true, false):
            // Painted eggs hidden among the flowers.
            gaps(s, every: 1) { x, i in
                switch i % 3 {
                case 0: stand(EffectArt.egg, at: x, base: s.lip, tint: EffectArt.eggs[i % EffectArt.eggs.count])
                case 1: flower(x, s.lip, tall: 2 + i % 2, color: EffectArt.blooms[i % EffectArt.blooms.count], cup: i % 2 == 0)
                default: grass(x, s.lip)
                }
            }
            stand(EffectArt.bunny, at: leftSpot(s), base: ground(s))
            stand(EffectArt.basket, at: rightSpot(s), base: ground(s))
        case (true, true):
            // A rabbit hops along the front of the shelf, rests, and goes again.
            let p = frac(t / 14)
            if p < 0.75 {
                let q = p / 0.75
                let hop = abs(sin(q * .pi * 16))
                stand(hop > 0.3 ? EffectArt.bunnyHop : EffectArt.bunny, at: s.iconsLeft + (s.iconsRight - s.iconsLeft) * CGFloat(q), base: s.lip, lift: CGFloat(hop) * 9)
            }
            // A second rabbit walks the other way and back, turning round at each end.
            walker(EffectArt.bunny, s, period: 34, offset: 0.55, hop: 5, steps: 5, alt: EffectArt.bunnyHop)
            butterflies(s, count: 2)
            falling(s, count: 14, art: EffectArt.petal, colors: [RGB(1, 1, 1)], sway: 9, slow: 6, fast: 10)
        }
    }

    // MARK: Earth Day and Mother's Day

    private func garden(_ s: Stage, hearts: Bool) {
        switch (front, moving) {
        case (false, false):
            gaps(s, every: hearts ? 3 : 2) { x, i in roundTree(x, s.back, tall: s.tall(10 + i % 4, unit: u), seed: i, leaves: hearts ? .rose : .summer) }
            bush(farLeft(s), ground(s), wide: 5, high: 4, seed: 2, leaves: hearts ? .rose : .summer)
            bush(farRight(s), ground(s), wide: 5, high: 4, seed: 6, leaves: hearts ? .rose : .summer)
        case (false, true):
            if hearts { rising(s, count: 14, art: EffectArt.heart, colors: EffectArt.hearts) }
        case (true, false):
            gaps(s, every: 1) { x, i in
                if hearts || i % 2 == 0 {
                    flower(x, s.lip, tall: 2 + i % 3, color: hearts ? EffectArt.hearts[i % 3] : EffectArt.blooms[i % EffectArt.blooms.count], cup: hearts || i % 4 == 0)
                } else {
                    grass(x, s.lip)
                }
            }
            if hearts { stand(EffectArt.gift, at: rightSpot(s), base: ground(s), tint: RGB(hex: "#ff8fb8")) }
        case (true, true):
            butterflies(s, count: 4)
            if hearts { rising(s, count: 14, art: EffectArt.heart, colors: EffectArt.hearts) }
            // A bird hops about at one end.
            let hop = abs(sin(t * 3)) * 3
            stand(EffectArt.bird, at: leftSpot(s) + CGFloat(sin(t * 0.4)) * 6, base: ground(s), lift: CGFloat(hop))
        }
    }

    // MARK: Canada Day and Independence Day

    private func flagDay(_ s: Stage, flag: [String], colors: [RGB], maple: Bool, quiet: Bool = false) {
        switch (front, moving) {
        case (false, false):
            if maple {
                let red = Leaves(main: RGB(hex: "#e8362a"), light: RGB(hex: "#ff6a5a"), dark: RGB(hex: "#a8201c"))
                gaps(s, every: 3) { x, i in roundTree(x, s.back, tall: s.tall(10 + i % 3, unit: u), seed: i, leaves: red) }
            }
        case (false, true):
            if !maple { stars(s, count: quiet ? 26 : 18, every: 10) }
            if !quiet { fireworks(s, count: 5, colors: colors) }
            if maple { geese(s, period: 28) }
        case (true, false):
            stand(flag, at: leftSpot(s), base: ground(s))
            stand(flag, at: rightSpot(s), base: ground(s))
        case (true, true):
            if maple {
                falling(s, count: 24, art: EffectArt.maple, colors: [RGB(hex: "#e8362a")], sway: 10, slow: 6, fast: 10)
                geese(s, period: 28)
            } else {
                twinkles(s, count: 14, color: RGB(1, 1, 1))
            }
            // Little flags on a string along the front.
            string(s, y: s.lip - 3 * u, step: 18, sag: 2, line: RGB(1, 1, 1)) { x, y, i in
                let c = colors[i % colors.count]
                dot(x - u, y + u, c)
                dot(x, y + u, c)
                dot(x, y + 2 * u, c)
            }
        }
    }

    // MARK: Thanksgiving

    private func thanksgiving(_ s: Stage) {
        switch (front, moving) {
        case (false, false):
            gaps(s, every: 2) { x, i in roundTree(x, s.back, tall: s.tall(10 + i % 4, unit: u), seed: i, leaves: i % 3 == 0 ? .lateAutumn : .autumn) }
        case (false, true):
            falling(s, count: 30, art: EffectArt.leaf, colors: EffectArt.leaves, sway: 12, slow: 6, fast: 11)
            geese(s, period: 30)
        case (true, false):
            gaps(s, every: 1) { x, i in
                switch i % 4 {
                case 0: stand(EffectArt.pumpkinPlain, at: x, base: s.lip)
                case 2: stand(EffectArt.corn, at: x, base: s.lip)
                default: mound(x, s.lip, wide: 3, high: 2, seed: i, colors: EffectArt.leaves)
                }
            }
            // The family round the table.
            stand(EffectArt.dad, at: leftSpot(s) - 26, base: ground(s))
            stand(EffectArt.table, at: leftSpot(s) - 2, base: ground(s))
            stand(EffectArt.mum, at: rightSpot(s) - 2, base: ground(s))
            stand(EffectArt.kid2, at: rightSpot(s) + 15, base: ground(s))
        case (true, true):
            // The turkey makes a run for it along the front of the shelf, with a child after it.
            walker(EffectArt.turkey, s, period: 15, hop: 3, steps: 9)
            walker(EffectArt.kid, s, period: 15, offset: -0.035, hop: 2, steps: 9)
            geese(s, period: 30)
            falling(s, count: 30, art: EffectArt.leaf, colors: EffectArt.leaves, sway: 12, slow: 6, fast: 11)
        }
    }

    // MARK: Halloween: pumpkins, bats and a moon. Nothing frightening.

    private func halloween(_ s: Stage) {
        switch (front, moving) {
        case (false, false):
            disc(s.left + 70, 22, radius: 5, color: RGB(hex: "#fff2cc"), edge: RGB(hex: "#e8d9a0"), spots: RGB(hex: "#d9c98a"), seed: 3)
            gaps(s, every: 2) { x, i in
                let tall = s.tall(10 + i % 4, unit: u)
                if i % 4 == 2 { roundTree(x, s.back, tall: tall, seed: i, leaves: .lateAutumn) } else { bareTree(x, s.back, tall: tall, seed: i) }
            }
        case (false, true):
            stars(s, count: 18, every: 12)
            for i in 0..<5 {
                let period = 9 + Double(i) * 2.5
                let p = frac(t / period + Double(i) * 0.37)
                let x = s.left - 20 + (s.width + 40) * CGFloat(i % 2 == 1 ? 1 - p : p)
                let y = 6 + CGFloat(i) * 9 + CGFloat(sin(t * 3 + Double(i))) * 5
                let up = Int((t * 8 + Double(i)).rounded(.down)) % 2 == 0
                art(up ? EffectArt.batUp : EffectArt.batDown, x: x, y: y)
            }
            falling(s, count: 16, art: EffectArt.leaf, colors: EffectArt.leaves, sway: 10, slow: 6, fast: 11)
        case (true, false):
            stand(EffectArt.pumpkin, at: leftSpot(s), base: ground(s))
            stand(EffectArt.pumpkin, at: rightSpot(s), base: ground(s), flip: true)
            gaps(s, every: 1) { x, i in
                switch i % 4 {
                case 0: stand(EffectArt.pumpkinPlain, at: x, base: s.lip)
                case 2: stand(EffectArt.candyCorn, at: x, base: s.lip)
                default: mound(x, s.lip, wide: 2, high: 1, seed: i, colors: EffectArt.leaves)
                }
            }
        case (true, true):
            lowBats(s, count: 3)
            // Candle light inside the two carved pumpkins.
            let flicker = 0.55 + 0.45 * sin(t * 9) * sin(t * 5.3)
            for x in [leftSpot(s), rightSpot(s)] {
                for dx in [-2, 0, 2] { dot(x + CGFloat(dx) * u, ground(s) - 3 * u, RGB(hex: "#fff6a0"), opacity: flicker) }
            }
            falling(s, count: 16, art: EffectArt.leaf, colors: EffectArt.leaves, sway: 10, slow: 6, fast: 11)
        }
    }

    // MARK: Remembrance Day: poppies, and red petals on the wind

    private func remembrance(_ s: Stage) {
        let reds = [RGB(hex: "#e8362a"), RGB(hex: "#c0241c"), RGB(hex: "#ff5a4a")]
        switch (front, moving) {
        case (true, false):
            gaps(s, every: 1) { x, i in
                flower(x, s.lip, tall: 2 + i % 3, color: RGB(hex: "#e8362a"), middle: RGB(hex: "#1f1f24"))
            }
            for (k, x) in [leftSpot(s) - 6, leftSpot(s) + 6, rightSpot(s) - 6, rightSpot(s) + 6].enumerated() {
                flower(x, ground(s), tall: 3 + k % 2, color: RGB(hex: "#e8362a"), middle: RGB(hex: "#1f1f24"))
            }
        case (_, true):
            // Petals drift down slowly, and a long stream of them is carried through the icons.
            falling(s, count: 30, art: EffectArt.poppyPetal, colors: reds, sway: 16, slow: 8, fast: 14)
            weave(s, period: 26, count: 26, spacing: 9, swing: 15, wave: 34, speed: 0.7) { i, x, y in
                art(EffectArt.poppyPetal, x: x, y: y + CGFloat(rnd(i, 3) - 0.5) * 12, tint: reds[i % 3], flip: i % 2 == 0)
            }
        default: break
        }
    }

    // MARK: Diwali and Hanukkah

    private func diwali(_ s: Stage) {
        switch (front, moving) {
        case (false, true):
            stars(s, count: 18, every: 9)
            fireworks(s, count: 4, colors: [RGB(hex: "#ffd24a"), RGB(hex: "#ff5fa8"), RGB(hex: "#ff8a1f")])
            twinkles(s, count: 14, color: RGB(hex: "#ffd98a"), below: s.iconTop)
        case (true, false):
            gaps(s, every: 1) { x, _ in stand(EffectArt.diya, at: x, base: s.lip) }
            stand(EffectArt.diya, at: leftSpot(s), base: ground(s))
            stand(EffectArt.diya, at: rightSpot(s), base: ground(s))
        case (true, true):
            // Every lamp has its own flame.
            for (i, x) in s.gaps.enumerated() { flame(x - u / 2, s.lip - 2 * u, i) }
            flame(leftSpot(s) - u / 2, ground(s) - 2 * u, 90)
            flame(rightSpot(s) - u / 2, ground(s) - 2 * u, 91)
            lights(s, y: s.lip - u, colors: [RGB(hex: "#ffd24a"), RGB(hex: "#ff5fa8"), RGB(hex: "#b98cff")])
        default: break
        }
    }

    private func hanukkah(_ s: Stage) {
        let x = s.iconsLeft - 34
        switch (front, moving) {
        case (false, true):
            stars(s, count: 22, color: RGB(hex: "#dff3ff"), every: 9)
            twinkles(s, count: 20, color: RGB(hex: "#dff3ff"), below: s.iconTop)
            falling(s, count: 24, colors: EffectArt.snow, sway: 5, slow: 6, fast: 12)
        case (true, false):
            stand(EffectArt.menorah, at: x, base: s.lip)
            gaps(s, every: 3, from: 1) { gx, _ in stand(EffectArt.dreidel, at: gx, base: s.lip) }
            stand(EffectArt.gift, at: rightSpot(s), base: ground(s), tint: RGB(hex: "#4fa3ff"))
        case (true, true):
            let top = s.lip - height(EffectArt.menorah)
            let leftEdge = x - width(EffectArt.menorah) / 2
            for i in 0..<9 { flame(leftEdge + CGFloat(i * 2) * u, top, i) }
            falling(s, count: 24, colors: EffectArt.snow, sway: 5, slow: 6, fast: 12)
        default: break
        }
    }

    // MARK: Birthday

    private func birthday(_ s: Stage) {
        let cakeX = rightSpot(s) + 4
        switch (front, moving) {
        case (false, true):
            for i in 0..<8 {
                let period = 7 + 4 * rnd(i, 1)
                let p = frac(t / period + rnd(i, 2))
                let x = s.left + CGFloat(rnd(i, 3)) * s.width + CGFloat(sin(t * 0.7 + Double(i))) * 5
                art(EffectArt.balloon, x: x, y: s.floor - CGFloat(p) * (s.floor + 20), tint: EffectArt.party[i % 6])
            }
            ribbon(s, colors: EffectArt.party)
        case (true, false):
            stand(EffectArt.cake, at: cakeX, base: ground(s))
            stand(EffectArt.gift, at: leftSpot(s) - 8, base: ground(s), tint: EffectArt.party[3])
            stand(EffectArt.gift, at: leftSpot(s) + 10, base: s.lip, tint: EffectArt.party[5])
            gaps(s, every: 3, from: 1) { x, i in stand(EffectArt.hat, at: x, base: s.lip, tint: EffectArt.party[i % 6]) }
        case (true, true):
            // Three candles, each with its own flame.
            let top = ground(s) - height(EffectArt.cake)
            let leftEdge = cakeX - width(EffectArt.cake) / 2
            for i in 0..<3 { flame(leftEdge + CGFloat(2 + i * 4) * u, top, i) }
            confetti(s, count: 34)
            ribbon(s, colors: EffectArt.party)
            string(s, y: s.lip - 3 * u, step: 18, sag: 2, line: RGB(1, 1, 1)) { x, y, i in
                let c = EffectArt.party[i % 6]
                dot(x - u, y + u, c)
                dot(x, y + u, c)
                dot(x, y + 2 * u, c)
            }
        default: break
        }
    }

    /// A string of lights that chase and blink.
    func lights(_ s: Stage, y: CGFloat, colors: [RGB]) {
        let beat = Int((t * 2.5).rounded(.down))
        var i = 0
        var x = s.left + 8
        while x < s.right - 8 {
            let color = colors[(i + beat / 2) % colors.count]
            dot(x, y, (i + beat) % 3 != 0 ? color : color.mix(RGB(0, 0, 0), 0.6), size: 1.5)
            x += 14
            i += 1
        }
    }
}
