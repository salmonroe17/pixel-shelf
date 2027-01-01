import AppKit
import SwiftUI

/// Draws the dock to a PNG without opening a window, so the look can be checked from the command line.
/// Usage: CustomDock --snapshot out.png [--mouse 400] [--light] [--memory] [--width 1512]
enum Snapshot {
    @MainActor static func run(path: String, arguments: [String]) {
        func value(_ flag: String) -> String? {
            arguments.firstIndex(of: flag).flatMap { $0 + 1 < arguments.count ? arguments[$0 + 1] : nil }
        }
        let store = ConfigStore()
        store.persists = false
        if arguments.contains("--memory") { store.update { $0.settings.showMemory = true } }
        if let style = value("--style") { store.update { $0.settings.shelfStyle = style } }
        if let day = value("--date") {
            // "MM-DD": shows the design that date would pick.
            let parts = day.split(separator: "-").compactMap { Int($0) }
            if parts.count == 2, let date = Calendar.current.date(from: DateComponents(year: 2027, month: parts[0], day: parts[1])) {
                let id = DesignCalendar.designID(on: date, birthday: "06-15", anniversary: "02-20")
                store.update { $0.settings.shelfStyle = id; $0.settings.designMode = "manual" }
            }
        }
        if let icons = value("--icons") { store.update { $0.settings.iconStyle = icons } }
        if let color = value("--color") { store.update { $0.settings.iconColor = color } }
        if let match = value("--match") { store.update { $0.settings.iconSeason = match } }
        if arguments.contains("--mono") { store.update { $0.settings.monochrome = true } }
        if arguments.contains("--smooth") { store.update { $0.settings.pixelated = false } }
        if arguments.contains("--group"), store.groups.isEmpty {
            // A folder made from a few of the pinned apps, so the drawer has something to show.
            let apps = store.config.items.filter { $0.kind == .app }.compactMap(\.path)
            if let first = apps.dropFirst(2).first {
                store.createGroup(named: "Work", with: first)
                if let id = store.groups.first?.id { apps.dropFirst(3).prefix(4).forEach { store.add($0, toGroup: id) } }
            }
        }
        if arguments.contains("--arrange") { store.arrangeIntoFolders() }
        if let look = value("--look") {
            // Test pictures of folder looks: every folder of apps takes the look, and Downloads-type folders take letters.
            store.groups.forEach { g in store.editIcon(named: g.name ?? "") { $0.style = look } }
            store.config.folders.forEach { f in store.editIcon(named: DockModel.displayName(f.expandedPath)) { $0.style = "letters"; $0.color = "#4fc3ff" } }
        }
        if let size = value("--size").flatMap({ Double($0) }) { store.update { $0.settings.iconSize = size } }
        let running = RunningApps()
        let model = DockModel(store: store, running: running)
        if arguments.contains("--pinned-only") {
            model.showsUnpinned = false
        }
        if arguments.contains("--memory") {
            model.memory = MemoryReader.totals(for: running.apps.map(\.pid))
            model.ownMemory = MemoryReader.ownFootprint()
            model.systemMemory = MemoryReader.system()
            if let end = value("--memory-end") { store.update { $0.settings.memoryEnd = end } }
        }
        if let moment = value("--time").flatMap({ Double($0) }) { EffectClock.shared.freeze(at: moment) }
        if let style = value("--badges") {
            // Made-up badges for test pictures: "number" or "dot".
            store.update { $0.settings.badges = true; $0.settings.badgeStyle = style }
            let paths = store.config.items.flatMap { $0.kind == .group ? ($0.apps ?? []) : [$0.path].compactMap { $0 } }
            let texts = ["3", "12", "", "128"]
            for (i, path) in paths.enumerated() where i % 2 == 1 { model.badges[path] = texts[(i / 2) % texts.count] }
        }
        let panel = PanelState()
        panel.maxWidth = value("--width").flatMap { Double($0) }.map { CGFloat($0) } ?? 1512
        panel.scale = 2
        let m = model.metrics(maxWidth: panel.maxWidth, scale: panel.scale)
        if let x = value("--mouse").flatMap({ Double($0) }) {
            panel.mouseX = CGFloat(x)
            panel.strength = 1
            let layout = DockLayout.compute(dividers: model.tiles.map { $0.kind == .divider }, metrics: m,
                                            mouseX: panel.mouseX, strength: 1)
            panel.hoveredID = layout.slot(at: CGFloat(x)).map { model.tiles[$0.index].id }
            panel.labelID = panel.hoveredID
            panel.labelAlpha = 1
        }
        if arguments.contains("--day-mark") {
            // Follows today's date and pretends the pointer is on the mark that names the day.
            store.update { $0.settings.designMode = "auto" }
            panel.dayHover = true
        }
        let dark = !arguments.contains("--light")
        let backdrop = dark ? Color(red: 0.16, green: 0.2, blue: 0.3) : Color(red: 0.62, green: 0.74, blue: 0.86)
        let view = DockView(model: model, panel: panel)
            .frame(width: m.panelWidth, height: m.panelHeight)
            .background(backdrop)
            .environment(\.colorScheme, dark ? .dark : .light)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        if arguments.contains("--popup"), let tile = model.tiles.first(where: { $0.kind == .group && (value("--folder") == nil || $0.name == value("--folder")) }) {
            let state = PopupState()
            state.title = tile.name
            // Demo pictures show only what is true right now. Test pictures pretend two apps are open.
            let demo = arguments.contains("--pinned-only")
            state.entries = tile.members.enumerated().map { i, path in
                let app = running.app(atPath: path)
                let bytes = app.flatMap { model.memory[$0.pid] } ?? 0
                // In pictures the first two count as open even if they are not, to show the dot and number.
                return PopupEntry(title: DockModel.displayName(path), path: path, running: app != nil || (i < 2 && !demo),
                                  memory: !store.config.settings.showMemory || (demo && bytes == 0) ? nil : DockModel.short(bytes > 0 ? bytes : UInt64(180 + i * 260) << 20),
                                  badge: store.config.settings.badges ? model.badges[path] : nil)
            }
            state.hovered = 1
            let size = PopupGeometry(count: state.entries.count).size
            let popup = ImageRenderer(content: PopupView(state: state, model: model)
                .frame(width: size.width, height: size.height).padding(12).background(backdrop)
                .environment(\.colorScheme, dark ? .dark : .light))
            popup.scale = 2
            if let image = popup.cgImage {
                try? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?
                    .write(to: URL(fileURLWithPath: path.replacingOccurrences(of: ".png", with: "-popup.png")))
            }
        }
        if arguments.contains("--settings"), let tiff = AppIcon.image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) {
            // The app's own icon, as its alerts show it.
            try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path.replacingOccurrences(of: ".png", with: "-appicon.png")))
        }
        if arguments.contains("--settings") {
            _ = Phosphor.registered
            // The window uses the system's own controls, which only draw inside a real window. It is never shown.
            _ = NSApplication.shared
            let ticker = SettingsTicker()
            // A taller window shows the parts that are normally reached by scrolling.
            let tall = value("--settings-height").flatMap { Double($0) }.map { CGFloat($0) } ?? Tokens.Settings.height
            if let first = store.groups.first { ticker.openFolders = [first.id] }
            ticker.picked = Set(store.config.items.compactMap(\.path).prefix(3))
            for tab in SettingsTab.allCases {
                ticker.tab = tab
                let view = SettingsView(store: store, model: model, actions: SettingsActions(), ticker: ticker)
                let host = NSHostingView(rootView: view.environment(\.colorScheme, dark ? .dark : .light))
                let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: Tokens.Settings.width, height: tall),
                                      styleMask: [.titled], backing: .buffered, defer: false)
                window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
                window.contentView = host
                host.layoutSubtreeIfNeeded()
                RunLoop.main.run(until: Date().addingTimeInterval(0.2))
                guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { continue }
                host.cacheDisplay(in: host.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?
                    .write(to: URL(fileURLWithPath: path.replacingOccurrences(of: ".png", with: "-settings-\(tab.rawValue.lowercased()).png")))
            }
        }
        guard let image = renderer.cgImage else { print("snapshot failed"); return }
        let rep = NSBitmapImageRep(cgImage: image)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
        print("icon \(m.icon) max \(m.maxIcon) panel \(m.panelWidth)x\(m.panelHeight) tiles \(model.tiles.count)")
    }

    /// Writes what each dock window is showing right now, plus its state, into the debug folder.
    /// Triggered with: kill -USR1 <pid>
    @MainActor static func live(controllers: [DockPanelController], model: DockModel, dir: URL) {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        var lines: [String] = ["tiles \(model.tiles.count) running \(model.tiles.filter(\.running).map(\.name))"]
        for (i, c) in controllers.enumerated() {
            let m = c.metrics
            let view = DockView(model: model, panel: c.state)
                .frame(width: m.panelWidth, height: m.panelHeight)
                .background(Color(red: 0.16, green: 0.2, blue: 0.3))
                .environment(\.colorScheme, c.panel.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? .dark : .light)
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2
            if let image = renderer.cgImage {
                try? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?
                    .write(to: dir.appendingPathComponent("live-\(i).png"))
            }
            lines.append("panel \(i) frame \(c.panel.frame) visible \(c.panel.isVisible) passThrough \(c.panel.ignoresMouseEvents) "
                + "screen \(c.screen.frame) icon \(m.icon) hovered \(c.state.hoveredID ?? "-") strength \(c.state.strength) key \(c.panel.isKeyWindow)")
        }
        // Pretend the pointer is over the third tile, to check the screen-to-dock arithmetic, then put things back.
        for (i, c) in controllers.enumerated() {
            let layout = c.layout()
            guard layout.slots.count > 2 else { continue }
            let m = c.metrics
            let slot = layout.slots[2]
            let point = NSPoint(x: c.panel.frame.minX + slot.midX, y: c.panel.frame.maxY - (m.footY - m.icon / 2))
            c.pointerMoved(point)
            let hit = c.state.hoveredID.flatMap { id in model.tiles.first { $0.id == id }?.name } ?? "-"
            lines.append("panel \(i) simulated pointer at \(point): hovered \(hit), takes clicks \(!c.panel.ignoresMouseEvents), anchor \(c.anchor(for: model.tiles[2]))")
            if let view = c.panel.contentView, let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                view.cacheDisplay(in: view.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent("window-\(i).png"))
            }
            c.pointerMoved(NSPoint(x: -5000, y: -5000))
            c.pointerMoved(NSEvent.mouseLocation)
        }
        lines.append("full screen: \(controllers.map { FullScreenDetector.isFullScreen($0.screen) }) wantsHidden: \(controllers.map(\.wantsHidden)) memory entries: \(model.memory.count) trash full: \(model.trashFull) badges: \(model.badges.count) accessibility: \(Permissions.accessibility) screen recording: \(Permissions.screenRecording)")
        lines.append("front app: \(NSWorkspace.shared.frontmostApplication?.localizedName ?? "-") dock active: \(NSApp.isActive) own memory: \(DockModel.short(MemoryReader.ownFootprint()))")
        try? lines.joined(separator: "\n").write(to: dir.appendingPathComponent("state.txt"), atomically: true, encoding: .utf8)
    }
}
