import Foundation

/// Checks the logic that needs no window: config editing, layout, memory reading.
/// Run with: CUSTOMDOCK_HOME=<empty folder> CustomDock --selftest
enum SelfTest {
    static func run() -> Int32 {
        var failures = 0
        func check(_ ok: Bool, _ what: String) {
            print(ok ? "ok    " : "FAIL  ", what)
            if !ok { failures += 1 }
        }
        guard ProcessInfo.processInfo.environment["CUSTOMDOCK_HOME"] != nil else {
            print("Set CUSTOMDOCK_HOME to an empty folder first, so the real config is not touched.")
            return 2
        }
        let store = ConfigStore()
        let a = "/System/Applications/Calculator.app", b = "/System/Applications/Notes.app", c = "/System/Applications/Maps.app"
        store.update { $0.items = []; $0.folders = [] }

        store.pin(a); store.pin(b); store.pin(a)
        check(store.config.items.map(\.path) == [a, b], "pin adds once, in order")
        store.pin(c, at: 0)
        check(store.config.items.first?.path == c, "pin at an index")

        store.createGroup(named: "Tools", with: b)
        let group = store.groups.first
        check(group?.apps == [b] && store.config.items.count == 3, "new group replaces the pinned app")
        store.add(a, toGroup: group?.id ?? "")
        check(store.groups.first?.apps == [b, a] && !store.isPinned(a), "adding to a group unpins the app")
        store.pin(a)
        check(!store.isPinned(a), "an app in a group cannot also be pinned")
        store.remove(b, fromGroup: group?.id ?? "")
        check(store.groups.first?.apps == [a] && store.isPinned(b), "removing from a group pins the app again")
        store.renameGroup(id: group?.id ?? "", to: "Kit")
        check(store.groups.first?.name == "Kit", "rename group")
        store.ungroup(id: group?.id ?? "")
        check(store.groups.isEmpty && store.isPinned(a), "ungroup puts the apps back")

        let ids = store.config.items.map(\.id)
        store.applyOrder(tileIDs: Array(ids.reversed()), newPin: nil)
        check(store.config.items.map(\.id) == ids.reversed(), "reorder")
        store.applyOrder(tileIDs: [ids[0]], newPin: nil)
        check(store.config.items.count == ids.count, "a reorder never loses items")
        store.applyOrder(tileIDs: ["run:x"] + ids, newPin: (id: "run:x", path: "/Applications/X.app"))
        check(store.config.items.first?.path == "/Applications/X.app", "dragging a running app among the pinned ones pins it")

        store.addFolder(NSHomeDirectory() + "/Downloads"); store.addFolder(NSHomeDirectory() + "/Downloads")
        check(store.config.folders.count == 1 && store.config.folders[0].path == "~/Downloads", "folder added once, with a short path")
        store.setSort("date", folder: store.config.folders[0].id)
        check(store.config.folders[0].sort == "date", "folder sort")

        let saved = store.config
        check(store.reload() == nil && store.config.items.map(\.path) == saved.items.map(\.path)
              && store.config.folders.map(\.path) == saved.folders.map(\.path), "config survives save and reload")
        try? "{ not json".write(to: store.fileURL, atomically: true, encoding: .utf8)
        check(store.reload() != nil && store.config.items.count == saved.items.count, "a broken file is reported and the old config kept")
        try? "{\"items\":[{\"type\":\"app\",\"path\":\"/A.app\"}]}".write(to: store.fileURL, atomically: true, encoding: .utf8)
        check(store.reload() == nil && store.config.settings == DockSettings(), "missing settings fall back to defaults")

        var settings = DockSettings()
        check(settings.hoverStyle == "smooth" && settings.visible && settings.pixelated && !settings.monochrome
              && settings.iconStyle == "original", "new settings start at their defaults")
        settings.hoverStyle = "stepped"
        let m = DockMetrics.make(settings: settings, icons: 10, dividers: 1, maxWidth: 1728, scale: 2, reduceMotion: false)
        check(m.icon == 48 && m.maxIcon == 80, "48 point icons grow to 80 in whole pixel steps")
        let crowded = DockMetrics.make(settings: settings, icons: 32, dividers: 1, maxWidth: 1512, scale: 2, reduceMotion: false)
        check(crowded.icon == 32, "icons shrink a step when the dock would not fit")
        let calm = DockMetrics.make(settings: settings, icons: 10, dividers: 1, maxWidth: 1728, scale: 2, reduceMotion: true)
        check(calm.maxIcon == calm.icon && calm.liftMax == 0, "Reduce Motion turns hover growth off")
        settings.hoverStyle = "smooth"
        let smooth = DockMetrics.make(settings: settings, icons: 10, dividers: 1, maxWidth: 1728, scale: 2, reduceMotion: false)
        check(smooth.quantum == 0 && abs(smooth.maxIcon - 81.6) < 0.01, "smooth hover is not stepped")

        let dividers = [false, false, true, false]
        let rest = DockLayout.compute(dividers: dividers, metrics: m, mouseX: nil, strength: 0)
        check(rest.slots.count == 4 && rest.slots.allSatisfy { $0.isDivider || $0.size == 48 }, "resting layout")
        let hover = DockLayout.compute(dividers: dividers, metrics: m, mouseX: rest.slots[0].midX, strength: 1)
        check(hover.slots[0].size == 80 && hover.slots[0].lift > 0 && hover.slots[2].size == Tokens.Tile.dividerWidth, "the icon under the pointer grows and hops, dividers do not")
        check(hover.slots.allSatisfy { $0.size.truncatingRemainder(dividingBy: 16) == 0 || $0.isDivider }, "stepped sizes stay on the pixel grid")
        check(hover.slot(at: rest.slots[0].midX)?.index == 0, "the icon under the pointer stays under it")
        check(rest.insertionIndex(at: 0) == 0 && rest.insertionIndex(at: 99999) == 4, "insertion index")

        let own = MemoryReader.ownFootprint()
        check(own > 1_000_000, "own memory reads as \(DockModel.short(own))")
        let totals = MemoryReader.totals(for: [getpid(), getppid()])
        check((totals[getppid()] ?? 0) > 0, "parent process total reads as \(DockModel.short(totals[getppid()] ?? 0))")
        check(Designs.occasions.allSatisfy { (SeasonColors.listed($0.id)?.count ?? 0) >= 2 }, "every season and holiday has icon colours")
        let plain = [RGB(hex: "#112233")]
        check(SeasonColors.color(design: "canadaday", mode: "mix", seat: 3, plain: plain) == RGB(hex: "#f2f2f2")
              && SeasonColors.color(design: "canadaday", mode: "one", seat: 3, plain: plain) == RGB(hex: "#e8362a")
              && SeasonColors.color(design: "ink", mode: "mix", seat: 3, plain: plain).hex == "#112233", "icon colours alternate in a mix and stay the same otherwise")
        let sys = MemoryReader.system()
        check(sys != nil && sys!.used > 0 && sys!.used <= sys!.total, "whole Mac memory reads as \(sys.map { DockModel.fraction(used: $0.used, total: $0.total) } ?? "nothing")")
        check(DockModel.fraction(used: 19_541_450_752, total: 34_359_738_368) == "18.2/32G" && PixelFont.tiny.clean("18.2/32G") == "18.2/32G", "the fraction reads 18.2/32G and the tiny font can draw it")
        check(DockModel.short(900 * 1_048_576) == "900M" && DockModel.short(1536 * 1_048_576) == "1.5G", "memory formatting")
        check(DockModel.initials("Google Chrome") == "GC" && DockModel.initials("Spotify") == "Sp"
              && DockModel.initials("zoom.us") == "ZU", "letter icons take two letters from the name")
        store.editIcon(named: "Notes") { $0.style = "letters"; $0.color = "#ff5fa8" }
        check(store.config.icons["Notes"]?.style == "letters", "an icon style is saved per app")
        store.editIcon(named: "Notes") { $0.style = nil; $0.color = nil }
        check(store.config.icons["Notes"] == nil, "clearing a style removes its entry")
        let plate = PixelIcon.letters("GC", color: RGB(hex: "#1e7be0"), glyphs: GummyData.glyphs, small: nil)
        check(plate?.width == Tokens.Icon.letterGrid, "a letter icon is drawn")
        check(plate.map { PixelIcon.dominantColor($0) }.map { $0.b > $0.r && $0.b > $0.g } == true, "automatic colour finds the main colour")
        check(plate.flatMap { PixelIcon.gray($0) } != nil && plate.flatMap { PixelIcon.tinted($0, color: RGB(hex: "#e8362a")) } != nil,
              "black and white and tinted icons are drawn")
        let old = try? JSONDecoder().decode(DockConfig.self, from: Data("{\"version\":1,\"settings\":{\"hoverStyle\":\"stepped\"}}".utf8))
        check(old?.settings.hoverStyle == "smooth" && old?.version == 2, "an older config moves to smooth hover once")
        let state = PanelState()
        state.bounces["a"] = 100
        check(state.bounceLift("a", now: 100.2) > 10 && state.bounceLift("a", now: 102) == 0, "a launching icon hops, then rests")

        store.createEmptyGroup(named: "Drop")
        if let drop = store.groups.first(where: { $0.name == "Drop" }) {
            store.add("/Applications/Safari.app", toGroup: drop.id)
            check(store.group(containing: "/Applications/Safari.app")?.id == drop.id
                  && !store.config.items.contains { $0.kind == .app && $0.path == "/Applications/Safari.app" },
                  "an app dropped into a folder leaves the dock")
            store.remove("/Applications/Safari.app", fromGroup: drop.id)
            check(store.groups.contains { $0.id == drop.id } && store.config.items.contains { $0.path == "/Applications/Safari.app" },
                  "taking the last app out keeps the empty folder")
            store.ungroup(id: drop.id)
        } else {
            check(false, "an empty folder can be made")
        }
        check(DockSettings().hideSpeed == "normal" && Tokens.Motion.hideRates["instant"] == nil, "hide speed starts at normal, instant has no easing")

        let tints = DockModel(store: store, running: RunningApps())
        check(DockModel.short(300 * 1024) == "300K" && tints.memoryColor("300K") == RGB(hex: Tokens.Tiny.small)
              && tints.memoryColor(DockModel.short(500 << 20)) == RGB(hex: Tokens.Tiny.medium)
              && tints.memoryColor(DockModel.short(3 << 30)) == RGB(hex: Tokens.Tiny.large), "memory numbers are green for K, yellow for M, red for G")
        store.update { $0.settings.memoryColorG = "#ff5fa8" }
        check(tints.memoryColor("1.2G") == RGB(hex: "#ff5fa8"), "a memory colour can be changed")
        let draft = ConfigStore(draftOf: store)
        draft.update { $0.settings.bottomOffset = 42 }
        check(store.config.settings.bottomOffset != 42 && draft.config != store.config, "a settings draft does not change the dock")
        store.replace(with: draft.config)
        check(store.config.settings.bottomOffset == 42 && store.reload() == nil && store.config.settings.bottomOffset == 42,
              "Apply copies the draft across and saves it")
        draft.update { $0.settings.bottomOffset = 7 }
        draft.replace(with: store.config)
        check(draft.config == store.config, "Discard puts the draft back")
        let split = try? JSONDecoder().decode(DockSettings.self, from: Data("{\"hideSpeed\":\"fast\"}".utf8))
        check(split?.showSpeed == "fast" && DockSettings().showSpeed == "normal", "an older file uses its one speed for both hiding and showing")
        var smoothSettings = DockSettings()
        smoothSettings.hoverStyle = "smooth"
        let sm = DockMetrics.make(settings: smoothSettings, icons: 10, dividers: 0, maxWidth: 1728, scale: 2, reduceMotion: false)
        let rows = [Bool](repeating: false, count: 10)
        let near = DockLayout.compute(dividers: rows, metrics: sm, mouseX: nil, strength: 0).slots[3].midX + sm.icon * 0.6
        let sizeA = DockLayout.compute(dividers: rows, metrics: sm, mouseX: near, strength: 1).slots[3].size
        let sizeB = DockLayout.compute(dividers: rows, metrics: sm, mouseX: near + 0.2, strength: 1).slots[3].size
        check(sizeA != sizeB && abs(sizeA - sizeB) < 0.2, "smooth hover moves by tiny amounts, not half point steps")

        do {
            let arranger = ConfigStore(draftOf: store)
            let paths = ["/Applications/Finder.app", "/A/Figma.app", "/A/Blender.app", "/A/Slack.app", "/A/Odd Thing.app", "/A/Paint Box.app", "/A/WhatsApp.app", "/A/Solo Game.app"]
            arranger.update { $0.items = paths.map { DockItem(kind: .app, path: $0) }; $0.icons = [:] }
            let cats = ["/A/Paint Box.app": "public.app-category.graphics-design", "/A/Solo Game.app": "public.app-category.puzzle-games"]
            let made = arranger.arrangeIntoFolders { cats[$0] ?? "" }
            let design = arranger.groups.first { $0.name == "Design" }, chat = arranger.groups.first { $0.name == "Chat" }
            check(made == 2 && design?.apps == ["/A/Figma.app", "/A/Blender.app", "/A/Paint Box.app"] && chat?.apps == ["/A/Slack.app", "/A/WhatsApp.app"],
                  "auto arrange sorts apps into folders by kind")
            check(arranger.isPinned("/Applications/Finder.app") && arranger.isPinned("/A/Odd Thing.app") && arranger.isPinned("/A/Solo Game.app")
                  && arranger.config.items.first?.path == "/Applications/Finder.app" && arranger.config.items[1].name == "Design",
                  "Finder, unknown apps and lone apps stay on the dock, in order")
            check(arranger.config.icons["Design"]?.text == "DE" && arranger.config.icons["Chat"]?.style == "letters"
                  && arranger.arrangeIntoFolders { cats[$0] ?? "" } == 0, "suggested folders get letters and a colour, and a second run changes nothing")
            check(DockModel.total(["3", "12"]) == "15" && DockModel.total(["", "2"]) == "2" && DockModel.total([""]) == "" && DockModel.total([]) == nil,
                  "a folder's badge adds up the apps inside it")
            let before = arranger.groups.map(\.id)
            if before.count > 1 {
                arranger.moveGroup(id: before[0], by: 1)
                let after = arranger.groups.map(\.id)
                arranger.moveGroup(id: before[0], by: 5)
                check(after[0] == before[1] && after[1] == before[0] && arranger.groups.map(\.id) == after, "a folder moves one place among the folders, and not past the end")
            }
        }

        func pick(_ m: Int, _ d: Int, _ y: Int = 2027) -> String {
            DesignCalendar.designID(on: Calendar.current.date(from: DateComponents(year: y, month: m, day: d))!, birthday: "06-15", anniversary: "02-20")
        }
        check(pick(6, 15) == "birthday" && pick(2, 20) == "anniversary" && pick(12, 25) == "christmas" && pick(12, 31) == "newyear"
              && pick(1, 1) == "newyear" && pick(3, 17) == "stpatricks" && pick(10, 31) == "halloween" && pick(2, 14) == "valentines",
              "own days and holidays pick their designs")
        check(DesignCalendar.easter(year: 2027) == (3, 28) && DesignCalendar.easter(year: 2026) == (4, 5) && pick(3, 28) == "easter"
              && pick(3, 26) == "easter" && pick(3, 30) == "spring", "Easter is worked out for the year")
        check(pick(1, 20) == "winter" && pick(4, 10) == "spring" && pick(7, 20) == "summer" && pick(10, 2) == "autumn", "other days follow the season")
        check(pick(2, 6) == "lunarnewyear" && pick(10, 29) == "diwali" && pick(4, 22) == "earthday" && pick(5, 9) == "mothersday"
              && pick(7, 1) == "canadaday" && pick(7, 4) == "independence" && pick(10, 11) == "thanksgiving" && pick(11, 25) == "thanksgiving"
              && pick(11, 11) == "remembrance" && pick(5, 10) == "spring", "more holidays, including ones that move, pick their designs")
        func day(_ m: Int, _ d: Int, off: Set<String> = ["hanukkah"], _ y: Int = 2027) -> String {
            Occasions.today(on: Calendar.current.date(from: DateComponents(year: y, month: m, day: d))!, birthday: "", anniversary: "", off: off).name
        }
        check(day(2, 15) == "Family Day" && day(2, 15, off: ["familyday"]) == "Presidents' Day" && day(2, 14) == "Valentine's Day"
              && day(5, 24) == "Victoria Day" && day(5, 5) == "Cinco de Mayo" && day(6, 20) == "Father's Day" && day(9, 6) == "Labour Day"
              && day(11, 26) == "Black Friday" && day(12, 26) == "Boxing Day" && day(11, 11) == "Remembrance Day"
              && day(11, 11, off: ["remembrance"]) == "Veterans Day" && day(10, 11, off: ["thanksgiving"]) == "Columbus Day", "Canadian days come first, and the others show when those are off")
        check(day(6, 28) == "Canada Day" && day(7, 2) == "Independence Day" && day(7, 2, off: ["independence"]) == "Summer"
              && day(12, 25) == "Christmas" && day(12, 25, off: ["christmas", "hanukkah"]) == "Winter" && day(12, 28) == "New Year"
              && day(12, 13, off: [], 2028) == "Hanukkah" && day(12, 13, off: ["hanukkah"], 2028) == "Christmas", "a holiday shows in the week before it, the nearest one wins, and one switched off is skipped")
        var ticked = DockSettings()
        check(ticked.holidaysOff == ["hanukkah"] && ticked.showDayMark, "Hanukkah starts switched off and the day mark starts on")
        ticked.holidaysOff = []
        check(DesignCalendar.parse("Jun 15") == "06-15" && DesignCalendar.parse("2/20") == "02-20" && DesignCalendar.parse("cake") == nil
              && DesignCalendar.pretty("06-15") == "Jun 15", "dates are read and shown")
        check(Designs.all.allSatisfy { $0.colors.count == 7 } && Set(Designs.all.map(\.id)).count == Designs.all.count
              && Designs.all.allSatisfy { d in !Palette.all.contains { $0.id == d.id } }, "designs are well formed and do not clash with palettes")

        check(Versions.all.count > 10 && Set(Versions.all.map(\.number)).count == Versions.all.count
              && Versions.all.allSatisfy { !$0.notes.isEmpty && $0.notes.allSatisfy { $0.count <= 48 } }, "every version has a number of its own and short notes")
        check(Tokens.Icon.folderLooks.count == 6 && PixelIcon.groupIcon(members: [], grid: 32, plate: RGB(1, 1, 1), rim: RGB(0, 0, 0), across: 3) != nil,
              "folders of apps have six looks")
        check(DockSettings().confirmForceQuit && AppIcon.image.size.width == 256, "Force Quit asks first until switched off, and the app has an icon for its alerts")
        check(PixelFont.gummy.clean("Café! 2") == "Cafe! 2", "labels drop accents")

        print(failures == 0 ? "All checks passed" : "\(failures) checks failed")
        return failures == 0 ? 0 : 1
    }
}
