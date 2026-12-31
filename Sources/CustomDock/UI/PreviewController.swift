import AppKit
import SwiftUI

final class PreviewState: ObservableObject {
    @Published var shots: [WindowShot] = []
    @Published var hovered: Int?
}

struct PreviewGeometry {
    var widths: [CGFloat]
    var titleHeight: CGFloat { CGFloat(GummyData.height) }
    var size: CGSize {
        let pad = Tokens.Preview.pad
        return CGSize(width: widths.reduce(0, +) + pad * CGFloat(widths.count + 1),
                      height: pad * 2 + Tokens.Preview.thumbHeight + 4 + titleHeight)
    }

    init(shots: [WindowShot]) {
        widths = shots.map {
            let aspect = CGFloat($0.image.width) / CGFloat(max(1, $0.image.height))
            return min(Tokens.Preview.thumbMaxWidth, max(60, Tokens.Preview.thumbHeight * aspect)).rounded()
        }
    }

    func cell(_ i: Int) -> CGRect {
        let pad = Tokens.Preview.pad
        let x = pad + widths.prefix(i).reduce(0, +) + pad * CGFloat(i)
        return CGRect(x: x, y: pad, width: widths[i], height: Tokens.Preview.thumbHeight + 4 + titleHeight)
    }

    func index(at p: CGPoint) -> Int? { widths.indices.first { cell($0).insetBy(dx: -4, dy: -4).contains(p) } }
}

struct PreviewView: View {
    @ObservedObject var state: PreviewState
    @ObservedObject var model: DockModel
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Canvas(rendersAsynchronously: false) { ctx, size in
            let colors = ShelfColors.resolve(style: model.settings.shelfStyle, dark: scheme == .dark)
            let b = Tokens.Popup.border
            let geo = PreviewGeometry(shots: state.shots)
            ctx.fill(PopupView.plate(CGRect(origin: .zero, size: size), corner: b), with: .color(colors.panelRim.color))
            ctx.fill(PopupView.plate(CGRect(origin: .zero, size: size).insetBy(dx: b, dy: b), corner: b), with: .color(colors.panel.color))
            for (i, shot) in state.shots.enumerated() {
                let cell = geo.cell(i)
                if state.hovered == i {
                    ctx.fill(PopupView.plate(cell.insetBy(dx: -4, dy: -4), corner: b), with: .color(colors.panelRim.color.opacity(0.35)))
                }
                let aspect = CGFloat(shot.image.width) / CGFloat(max(1, shot.image.height))
                let w = min(cell.width, Tokens.Preview.thumbHeight * aspect)
                let h = w / aspect
                let thumb = CGRect(x: cell.midX - w / 2, y: cell.minY + (Tokens.Preview.thumbHeight - h) / 2, width: w, height: h)
                ctx.draw(Image(decorative: shot.image, scale: 1), in: thumb)
                let font = PixelFont.gummy
                let text = PopupView.fit(font.clean(shot.title), width: cell.width, font: font)
                let tw = font.width(text, px: 1)
                ctx.fill(font.path(text, origin: CGPoint(x: (cell.midX - tw / 2).rounded(), y: cell.minY + Tokens.Preview.thumbHeight + 4), px: 1),
                         with: .color(colors.panelText.color))
            }
        }
    }
}

final class PreviewHostView: NSView {
    weak var controller: PreviewController?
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

    private func index(_ event: NSEvent) -> Int? {
        controller.flatMap { PreviewGeometry(shots: $0.state.shots).index(at: convert(event.locationInWindow, from: nil)) }
    }

    override func mouseMoved(with event: NSEvent) { controller?.state.hovered = index(event) }
    override func mouseExited(with event: NSEvent) { controller?.state.hovered = nil }
    override func mouseUp(with event: NSEvent) { if let i = index(event) { controller?.choose(i) } }
}

/// Shows small pictures of an app's windows above its tile.
final class PreviewController {
    let state = PreviewState()
    private let panel = DockPanel()
    private(set) var ownerID: String?
    private var pid: pid_t = 0

    init(model: DockModel) {
        let host = PreviewHostView(content: PreviewView(state: state, model: model))
        host.controller = self
        panel.contentView = host
        panel.ignoresMouseEvents = false
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
    }

    var isOpen: Bool { ownerID != nil }
    var frame: NSRect { panel.frame }

    func show(ownerID: String, pid: pid_t, shots: [WindowShot], anchorX: CGFloat, bottomY: CGFloat, screen: NSScreen) {
        guard !shots.isEmpty else { close(); return }
        state.shots = shots
        state.hovered = nil
        let size = PreviewGeometry(shots: shots).size
        var x = (anchorX - size.width / 2).rounded()
        x = min(max(screen.frame.minX + 8, x), screen.frame.maxX - size.width - 8)
        panel.setFrame(NSRect(x: x, y: bottomY, width: size.width, height: size.height), display: true)
        if !isOpen { panel.alphaValue = 0 }
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Tokens.Motion.fadeDuration
            panel.animator().alphaValue = 1
        }
        self.ownerID = ownerID
        self.pid = pid
    }

    func close() {
        guard isOpen else { return }
        ownerID = nil
        panel.orderOut(nil)
        state.shots = []
    }

    func choose(_ i: Int) {
        guard state.shots.indices.contains(i) else { return }
        let shot = state.shots[i]
        let pid = pid
        close()
        AccessibilityReader.raiseWindow(pid: pid, title: shot.title, frame: shot.frame)
    }
}
