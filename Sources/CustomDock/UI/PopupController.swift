import AppKit
import SwiftUI

struct PopupEntry: Equatable {
    var title: String
    var path: String
    /// An entry that does something other than open its file, such as Open in Finder.
    var action: String?
    /// Shown with a dot: the app is open right now.
    var running = false
    /// The memory number, when that setting is on and the app is open.
    var memory: String?
    /// The app's notification badge, when badges are on. Empty means a badge with no count.
    var badge: String?
}

final class PopupState: ObservableObject {
    @Published var title = ""
    @Published var entries: [PopupEntry] = []
    @Published var hovered: Int?
}

struct PopupGeometry {
    var count: Int
    var columns: Int
    var rows: Int
    var titleHeight: CGFloat { CGFloat(GummyData.height) * Tokens.Label.px }
    var size: CGSize {
        CGSize(width: Tokens.Popup.pad * 2 + CGFloat(columns) * Tokens.Popup.cell,
               height: Tokens.Popup.pad * 2 + titleHeight + CGFloat(rows) * Tokens.Popup.cellHeight)
    }

    static let capacity = Tokens.Popup.columnsMax * Tokens.Popup.rowsMax

    init(count: Int) {
        self.count = min(count, Self.capacity)
        let n = max(1, self.count)
        columns = n <= Tokens.Popup.columnsMax ? n : min(Tokens.Popup.columnsMax, Int(ceil(sqrt(Double(n) * 1.4))))
        rows = Int(ceil(Double(n) / Double(columns)))
    }

    func cell(_ i: Int) -> CGRect {
        CGRect(x: Tokens.Popup.pad + CGFloat(i % columns) * Tokens.Popup.cell,
               y: Tokens.Popup.pad + titleHeight + CGFloat(i / columns) * Tokens.Popup.cellHeight,
               width: Tokens.Popup.cell, height: Tokens.Popup.cellHeight)
    }

    func index(at p: CGPoint) -> Int? {
        (0..<count).first { cell($0).contains(p) }
    }
}

/// The contents of a group or folder, drawn as a pixel panel.
struct PopupView: View {
    @ObservedObject var state: PopupState
    @ObservedObject var model: DockModel
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Canvas(rendersAsynchronously: false) { ctx, size in
            let colors = ShelfColors.resolve(style: model.activeStyle, dark: scheme == .dark)
            let geo = PopupGeometry(count: state.entries.count)
            let b = Tokens.Popup.border
            ctx.fill(Self.plate(CGRect(origin: .zero, size: size), corner: b), with: .color(colors.panelRim.color))
            ctx.fill(Self.plate(CGRect(origin: .zero, size: size).insetBy(dx: b, dy: b), corner: b), with: .color(colors.panel.color))

            let font = PixelFont.gummy
            ctx.fill(font.path(font.clean(state.title), origin: CGPoint(x: Tokens.Popup.pad + 4, y: Tokens.Popup.pad - 2), px: Tokens.Label.px),
                     with: .color(colors.panelText.color))

            for (i, entry) in state.entries.prefix(geo.count).enumerated() {
                let cell = geo.cell(i)
                if state.hovered == i {
                    ctx.fill(Self.plate(cell.insetBy(dx: 2, dy: 2), corner: b), with: .color(colors.panelRim.color.opacity(0.35)))
                }
                let icon = CGRect(x: cell.midX - Tokens.Popup.icon / 2, y: cell.minY + 5, width: Tokens.Popup.icon, height: Tokens.Popup.icon)
                if let image = model.fileIcon(entry.path, grid: model.settings.pixelGrid) {
                    let d = model.drawable(image, side: Tokens.Popup.icon, maxSide: Tokens.Popup.icon, scale: 2)
                    ctx.draw(Image(decorative: d.image, scale: 1).interpolation(d.smooth ? .high : .none), in: icon)
                }
                if let badge = entry.badge {
                    BadgeArt.draw(&ctx, text: badge, style: model.settings.badgeStyle, iconRect: icon.insetBy(dx: 2, dy: 2))
                }
                if entry.running {
                    // The open dot, with the memory number beside it when that setting is on.
                    let dot = Tokens.Tile.dotSize
                    let t = Tokens.Tiny.px
                    let number = entry.memory ?? ""
                    let numberWidth = number.isEmpty ? 0 : PixelFont.tiny.width(number, px: t) + 4
                    var x = (cell.midX - (dot.width + numberWidth) / 2).rounded()
                    let y = cell.maxY - 13
                    ctx.fill(Path(CGRect(x: x, y: y + 3, width: dot.width, height: dot.height)), with: .color(colors.panelText.color))
                    x += dot.width + 4
                    if !number.isEmpty {
                        ctx.fill(PixelFont.tiny.path(number, origin: CGPoint(x: x, y: y), px: t), with: .color(model.memoryColor(number).color))
                    }
                }
                let text = Self.fit(font.clean(entry.title), width: cell.width - 6, font: font)
                let w = font.width(text, px: 1)
                ctx.fill(font.path(text, origin: CGPoint(x: (cell.midX - w / 2).rounded(), y: icon.maxY + 3), px: 1),
                         with: .color(colors.panelText.color))
            }
        }
    }

    /// A rectangle with its corners clipped by one pixel step.
    static func plate(_ r: CGRect, corner: CGFloat) -> Path {
        var p = Path()
        p.addRect(CGRect(x: r.minX + corner, y: r.minY, width: r.width - corner * 2, height: r.height))
        p.addRect(CGRect(x: r.minX, y: r.minY + corner, width: r.width, height: r.height - corner * 2))
        return p
    }

    static func fit(_ text: String, width: CGFloat, font: PixelFont) -> String {
        guard font.width(text, px: 1) > width else { return text }
        var cut = text
        while cut.count > 1, font.width(cut + "..", px: 1) > width { cut.removeLast() }
        return cut.trimmingCharacters(in: .whitespaces) + ".."
    }
}

final class PopupHostView: NSView {
    weak var controller: PopupController?
    private let hosting: NSView

    init(content: some View) {
        hosting = NSHostingView(rootView: content)
        super.init(frame: .zero)
        hosting.autoresizingMask = [.width, .height]
        addSubview(hosting)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { self }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                       owner: self, userInfo: nil))
    }

    private func index(_ event: NSEvent) -> Int? { controller?.index(at: convert(event.locationInWindow, from: nil)) }

    override func mouseMoved(with event: NSEvent) { controller?.state.hovered = index(event) }
    override func mouseExited(with event: NSEvent) { controller?.state.hovered = nil }
    override func mouseUp(with event: NSEvent) { if let i = index(event) { controller?.choose(i) } }
    override func rightMouseDown(with event: NSEvent) {
        guard let i = index(event), let menu = controller?.menu(i) else { return }
        // The drawer stays open under its menu, even when it would shut because the pointer left it.
        controller?.menuOpen = true
        NSMenu.popUpContextMenu(menu, with: event, for: self)
        controller?.menuOpen = false
    }
}

/// Shows one popup at a time above the dock.
final class PopupController {
    let state = PopupState()
    private let panel = DockPanel()
    private var monitor: Any?
    private var closing = false
    private(set) var ownerID: String?
    var onChoose: ((PopupEntry) -> Void)?
    var menuFor: ((PopupEntry) -> NSMenu?)?
    /// A right-click menu of one of the entries is showing.
    var menuOpen = false

    init(model: DockModel) {
        let host = PopupHostView(content: PopupView(state: state, model: model))
        host.controller = self
        panel.contentView = host
        panel.ignoresMouseEvents = false
        // One level below the dock, so the drawer comes up from behind the shelf.
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue - 1)
    }

    var isOpen: Bool { ownerID != nil }
    var frame: NSRect { panel.frame }

    /// Opens like a drawer: it starts behind the dock and rises in steps to sit above the icons.
    /// `anchor` is the middle of the tile and the top of the resting icons, `floor` the bottom of the dock, in screen coordinates.
    func show(ownerID: String, title: String, entries: [PopupEntry], anchor: NSPoint, floor: CGFloat, screen: NSScreen, animated: Bool) {
        close()
        state.title = title
        state.entries = Array(entries.prefix(PopupGeometry.capacity))
        state.hovered = nil
        let size = PopupGeometry(count: state.entries.count).size
        var x = (anchor.x - size.width / 2).rounded()
        x = min(max(screen.frame.minX + 8, x), screen.frame.maxX - size.width - 8)
        let end = NSRect(x: x, y: anchor.y + Tokens.Popup.gapAboveDock, width: size.width, height: size.height)
        self.ownerID = ownerID
        closing = false
        if animated {
            // Starts tucked behind the dock, then eases up and fades in.
            var start = end
            start.origin.y = floor - size.height * 0.4
            panel.setFrame(start, display: true)
            panel.alphaValue = 0
            panel.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { context in
                context.duration = Tokens.Motion.drawerDuration
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                panel.animator().setFrame(end, display: true)
                panel.animator().alphaValue = 1
            }
        } else {
            panel.setFrame(end, display: true)
            panel.alphaValue = 1
            panel.orderFrontRegardless()
        }
        // A click in any other app closes it.
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in self?.close() }
    }

    func close() {
        guard isOpen else { return }
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        ownerID = nil
        closing = true
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = Tokens.Motion.fadeDuration
            panel.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            // Opened again before the fade finished: leave it showing.
            guard let self, self.closing else { return }
            self.closing = false
            self.panel.orderOut(nil)
        })
    }

    func index(at point: CGPoint) -> Int? { PopupGeometry(count: state.entries.count).index(at: point) }

    func choose(_ i: Int) {
        guard state.entries.indices.contains(i) else { return }
        let entry = state.entries[i]
        close()
        onChoose?(entry)
    }

    func menu(_ i: Int) -> NSMenu? {
        guard state.entries.indices.contains(i) else { return nil }
        return menuFor?(state.entries[i])
    }
}
