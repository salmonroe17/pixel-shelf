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
    private var menuOpen = false
    // Hiding: how far the window has slid below its resting place.
    private var hideOffset: CGFloat = 0
    private var hideTarget: CGFloat = 0
    private var hideTimer: Timer?
    private var lastHot = Date()
    private var isHot = false
    var wantsHidden = false {
        didSet {
            guard wantsHidden != oldValue else { return }
            lastHot = Date()
            if !wantsHidden { slide(to: 0) }
        }
    }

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
        hideTimer?.invalidate()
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
                           y: screen.visibleFrame.minY - hideOffset,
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
        if hideTarget > 0 {
            // Hidden: touching the bottom edge of the screen under the dock brings it back.
            if screenPoint.y <= screen.frame.minY + 2, screenPoint.y >= screen.frame.minY - 1,
               p.x >= layout.shelfMinX, p.x <= layout.shelfMaxX {
                lastHot = Date()
                slide(to: 0)
            }
            return
        }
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
        isHot = hot
        if hot { lastHot = Date() }
    }

    // MARK: Hiding

    func autoHideTick(busy: Bool) {
        guard wantsHidden, hideTarget == 0, !isHot, !busy, !menuOpen, state.drag == nil,
              Date().timeIntervalSince(lastHot) > Tokens.Motion.hideDelay else { return }
        slide(to: metrics.panelHeight)
    }

    /// Slides the window down out of sight, or back up, in a few steps.
    private func slide(to target: CGFloat) {
        hideTarget = target
        if target > 0 { panel.ignoresMouseEvents = true; isHot = false; state.hoveredID = nil; ramp(to: 0) }
        guard hideOffset != target, hideTimer == nil else { return }
        if model.reduceMotion {
            hideOffset = target
            reposition()
            return
        }
        let timer = Timer(timeInterval: Tokens.Motion.hideStep, repeats: true) { [weak self] _ in self?.slideTick() }
        RunLoop.main.add(timer, forMode: .common)
        hideTimer = timer
    }

    private func slideTick() {
        let step = (metrics.panelHeight / 5 / Tokens.Shelf.px).rounded(.up) * Tokens.Shelf.px
        hideOffset = hideTarget > hideOffset ? min(hideTarget, hideOffset + step) : max(hideTarget, hideOffset - step)
        reposition()
        if hideOffset == hideTarget {
            hideTimer?.invalidate()
            hideTimer = nil
        }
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

    // MARK: Clicks and dragging tiles

    /// The middle of a tile and the top of the resting icons, in screen coordinates.
    func anchor(for tile: Tile) -> NSPoint {
        let tiles = state.arranged(model.tiles)
        let m = metrics
        let slot = layout().slots.first { tiles[$0.index].id == tile.id }
        let x = panel.frame.minX + (slot?.midX ?? m.panelWidth / 2)
        return NSPoint(x: x, y: panel.frame.minY + (m.panelHeight - m.footY) + m.icon + Tokens.Tile.liftMax)
    }

    /// Like `tile(at:)` but also finds dividers.
    func anyTile(at point: CGPoint) -> Tile? {
        let tiles = state.arranged(model.tiles)
        let m = metrics
        guard point.y >= m.footY - m.maxIcon - m.liftMax - 4, let slot = layout().slot(at: point.x) else { return nil }
        return tiles[slot.index]
    }

    func mouseDown(at point: CGPoint) {
        let tile = tile(at: point)
        actions?.pressed(tile)
        pressed = tile.map { ($0.id, point) }
    }

    func mouseDragged(to point: CGPoint) {
        guard let pressed, let tile = model.tiles.first(where: { $0.id == pressed.id }), tile.kind != .trash else { return }
        if state.drag == nil {
            guard hypot(point.x - pressed.point.x, point.y - pressed.point.y) > Tokens.Tile.dragThreshold else { return }
            actions?.pressed(nil)
            state.hoveredID = nil
        }
        let m = metrics
        let others = model.tiles.filter { $0.id != tile.id }
        let rest = DockLayout.compute(dividers: others.map { $0.kind == .divider }, metrics: m, mouseX: nil, strength: 0)
        // Apps stay left of the divider, folders between it and the Trash.
        let divider = others.firstIndex { $0.id == "sys:divider" } ?? others.count
        let trash = others.firstIndex { $0.kind == .trash } ?? others.count
        let range = tile.kind == .folder ? min(divider + 1, trash)...trash : 0...divider
        var index: Int? = min(max(rest.insertionIndex(at: point.x), range.lowerBound), range.upperBound)
        let removable = tile.kind == .folder || (tile.kind == .app && tile.pinned)
        if removable, point.y < m.footY - m.maxIcon - Tokens.Tile.dragOutDistance { index = nil }
        state.drag = DragState(tileID: tile.id, point: point, toIndex: index)
    }

    func mouseUp(at point: CGPoint) {
        defer { pressed = nil }
        if let drag = state.drag, let tile = model.tiles.first(where: { $0.id == drag.tileID }) {
            let order = drag.toIndex == nil ? nil : state.arranged(model.tiles)
            state.drag = nil
            actions?.finishDrag(of: tile, order: order)
            return
        }
        guard let pressed, let tile = tile(at: point), tile.id == pressed.id else { return }
        actions?.activate(tile, from: self)
    }

    func rightClick(at point: CGPoint, event: NSEvent) {
        guard let tile = anyTile(at: point), let view = panel.contentView,
              let menu = actions?.menu(for: tile, from: self) else { return }
        actions?.pressed(nil)
        menuOpen = true
        NSMenu.popUpContextMenu(menu, with: event, for: view)
        menuOpen = false
        lastHot = Date()
    }

    // MARK: Files dragged in

    func fileDragMoved(to point: CGPoint, files: [URL]) -> NSDragOperation {
        let tile = tile(at: point)
        state.mouseX = point.x
        if state.hoveredID != tile?.id { state.hoveredID = tile?.id }
        ramp(to: 1)
        return actions?.dragOperation(for: files, on: tile) ?? []
    }

    func fileDragEnded() {
        state.hoveredID = nil
        ramp(to: 0)
    }

    func fileDrop(at point: CGPoint, files: [URL]) -> Bool {
        defer { fileDragEnded() }
        return actions?.drop(files, on: tile(at: point), tileIndex: layout().insertionIndex(at: point.x)) ?? false
    }
}

/// What the dock windows ask the app to do.
protocol DockActions: AnyObject {
    func pressed(_ tile: Tile?)
    func activate(_ tile: Tile, from controller: DockPanelController)
    func menu(for tile: Tile, from controller: DockPanelController) -> NSMenu?
    func finishDrag(of tile: Tile, order: [Tile]?)
    func dragOperation(for files: [URL], on tile: Tile?) -> NSDragOperation
    func drop(_ files: [URL], on tile: Tile?, tileIndex: Int) -> Bool
}
