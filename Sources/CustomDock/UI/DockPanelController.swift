import AppKit
import SwiftUI

/// Owns one dock window on one display: placement, hover and clicks.
final class DockPanelController {
    let screen: NSScreen
    let panel = DockPanel()
    let state = PanelState()
    let model: DockModel
    weak var actions: DockActions?
    private var rampTimer: Timer?
    private var rampTarget: CGFloat = 0
    private var pressed: (id: String, point: CGPoint)?

    init(screen: NSScreen, model: DockModel) {
        self.screen = screen
        self.model = model
        let host = DockHostView(content: DockView(model: model, panel: state))
        host.controller = self
        panel.contentView = host
        reposition()
        panel.orderFrontRegardless()
    }

    func close() {
        rampTimer?.invalidate()
        panel.orderOut(nil)
    }

    var metrics: DockMetrics { model.metrics(maxWidth: state.maxWidth, scale: state.scale) }

    func layout() -> DockLayout {
        let tiles = state.arranged(model.tiles)
        return DockLayout.compute(dividers: tiles.map { $0.kind == .divider }, metrics: metrics,
                                  mouseX: state.drag == nil ? state.mouseX : nil, strength: state.strength)
    }

    /// Sits above Apple's Dock while that is showing, and on the screen edge once it is hidden.
    func reposition() {
        state.maxWidth = screen.frame.width
        state.scale = screen.backingScaleFactor
        let m = metrics
        let frame = NSRect(x: (screen.frame.midX - m.panelWidth / 2).rounded(),
                           y: screen.visibleFrame.minY,
                           width: m.panelWidth, height: m.panelHeight)
        if panel.frame != frame { panel.setFrame(frame, display: true) }
        state.objectWillChange.send()
    }

    // MARK: Pointer

    func tile(at point: CGPoint) -> Tile? {
        let tiles = state.arranged(model.tiles)
        let m = metrics
        guard point.y >= m.footY - m.maxIcon - m.liftMax - 4,
              let slot = layout().slot(at: point.x), !slot.isDivider else { return nil }
        return tiles[slot.index]
    }

    /// Called for every pointer move anywhere on screen.
    func pointerMoved(_ screenPoint: NSPoint) {
        guard state.drag == nil else { return }
        let frame = panel.frame
        let p = CGPoint(x: screenPoint.x - frame.minX, y: frame.maxY - screenPoint.y)
        let m = metrics
        let layout = layout()
        let reach = state.strength > 0 ? m.maxIcon + m.liftMax : m.icon
        let hot = p.x >= layout.shelfMinX && p.x <= layout.shelfMaxX
            && p.y >= m.footY - reach - 4 && p.y <= m.panelHeight
        if hot {
            state.mouseX = p.x
            let id = tile(at: p)?.id
            if state.hoveredID != id { state.hoveredID = id }
            ramp(to: 1)
        } else if rampTarget != 0 || state.hoveredID != nil {
            state.hoveredID = nil
            ramp(to: 0)
        }
        if panel.ignoresMouseEvents == hot { panel.ignoresMouseEvents = !hot }
    }

    private func ramp(to target: CGFloat) {
        rampTarget = target
        guard state.strength != target else { return }
        if model.reduceMotion {
            state.strength = target
            if target == 0 { state.mouseX = nil }
            return
        }
        guard rampTimer == nil else { return }
        let timer = Timer(timeInterval: Tokens.Motion.frame, repeats: true) { [weak self] _ in self?.rampTick() }
        RunLoop.main.add(timer, forMode: .common)
        rampTimer = timer
    }

    private func rampTick() {
        let step = CGFloat(Tokens.Motion.frame / Tokens.Motion.hoverRamp)
        let next = rampTarget > state.strength ? min(rampTarget, state.strength + step) : max(rampTarget, state.strength - step)
        state.strength = next
        if next == rampTarget {
            rampTimer?.invalidate()
            rampTimer = nil
            if next == 0 { state.mouseX = nil }
        }
    }

    // MARK: Clicks

    func mouseDown(at point: CGPoint) {
        pressed = tile(at: point).map { ($0.id, point) }
    }

    func mouseDragged(to point: CGPoint) {}

    func mouseUp(at point: CGPoint) {
        defer { pressed = nil }
        guard let pressed, let tile = tile(at: point), tile.id == pressed.id else { return }
        actions?.activate(tile, from: self)
    }

    func rightClick(at point: CGPoint, event: NSEvent) {}

    // MARK: Files dragged in

    func fileDragMoved(to point: CGPoint, files: [URL]) -> NSDragOperation { [] }
    func fileDragEnded() {}
    func fileDrop(at point: CGPoint, files: [URL]) -> Bool { false }
}

/// What the dock windows ask the app to do.
protocol DockActions: AnyObject {
    func activate(_ tile: Tile, from controller: DockPanelController)
}
