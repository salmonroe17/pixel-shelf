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
        let running = RunningApps()
        let model = DockModel(store: store, running: running)
        if arguments.contains("--memory") {
            model.memory = MemoryReader.totals(for: running.apps.map(\.pid))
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
        }
        let dark = !arguments.contains("--light")
        let backdrop = dark ? Color(red: 0.16, green: 0.2, blue: 0.3) : Color(red: 0.62, green: 0.74, blue: 0.86)
        let view = DockView(model: model, panel: panel)
            .frame(width: m.panelWidth, height: m.panelHeight)
            .background(backdrop)
            .environment(\.colorScheme, dark ? .dark : .light)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        if arguments.contains("--popup"), let tile = model.tiles.first(where: { $0.kind == .group }) {
            let state = PopupState()
            state.title = tile.name
            state.entries = tile.members.map { PopupEntry(title: DockModel.displayName($0), path: $0) }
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
        lines.append("front app: \(NSWorkspace.shared.frontmostApplication?.localizedName ?? "-") dock active: \(NSApp.isActive) own memory: \(DockModel.short(MemoryReader.ownFootprint()))")
        try? lines.joined(separator: "\n").write(to: dir.appendingPathComponent("state.txt"), atomically: true, encoding: .utf8)
    }
}
