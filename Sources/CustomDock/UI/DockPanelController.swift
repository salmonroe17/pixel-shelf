import AppKit
import SwiftUI

/// Owns one dock window on one display: placement, motion, hover and clicks.
final class DockPanelController: NSObject {
    let screen: NSScreen
    let panel = DockPanel()
    let state = PanelState()
    let model: DockModel
    weak var actions: DockActions?
    private var link: CADisplayLink?
    private var lastTick: CFTimeInterval = 0
    private var hoverTarget: CGFloat = 0
    /// Where the pointer really is. `state.mouseX` eases toward it.
    private var pointerX: CGFloat?
    /// The pointer inside the window while it is over the dock, to find the icon under it on every frame.
    private var pointerPoint: CGPoint?
    private var pressed: (id: String, point: CGPoint)?
    private var menuOpen = false
    /// True while a folder drawer or window preview is open, which keeps the dock up.
    var isBusy: () -> Bool = { false }
    // Hiding: how far the window has slid below its resting place.
    private var hideOffset: CGFloat = 0
    private var hideTarget: CGFloat = 0
    private var lastHot = Date()
    private var isHot = false
    /// Set when the bottom edge brings the dock back, until the pointer reaches it or the grace time runs out.
    private var revealed: Date?
    /// Hidden when not in use, or because the display is in full screen. The bottom edge brings it back.
    var wantsHidden = false {
        didSet {
            guard wantsHidden != oldValue else { return }
            lastHot = Date()
            if !wantsHidden, !forcedHidden { slide(to: 0) }
        }
    }
    /// Switched off from the menu bar item. Nothing brings it back but switching it on again.
    var forcedHidden = false {
        didSet {
            guard forcedHidden != oldValue else { return }
            lastHot = Date()
            slide(to: forcedHidden ? hiddenOffset : 0)
        }
    }

    init(screen: NSScreen, model: DockModel, startHidden: Bool) {
        self.screen = screen
        self.model = model
        super.init()
        let host = DockHostView(content: DockView(model: model, panel: state))
        host.controller = self
        panel.contentView = host
        if startHidden {
            forcedHidden = true
            hideOffset = hiddenOffset
            hideTarget = hiddenOffset
        }
        reposition()
        panel.orderFrontRegardless()
    }

    func close() {
        link?.invalidate()
        link = nil
        panel.orderOut(nil)
    }

    var metrics: DockMetrics { model.metrics(maxWidth: state.maxWidth, scale: state.scale) }
    /// The bottom of the window when the dock is fully up.
    private var restingY: CGFloat { screen.visibleFrame.minY + CGFloat(model.settings.bottomOffset) }
    private var hiddenOffset: CGFloat { metrics.panelHeight + CGFloat(model.settings.bottomOffset) + 4 }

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
        if hideTarget > 0, link == nil { hideOffset = hiddenOffset; hideTarget = hiddenOffset }
        // Whole pixels, not whole points, or the slide moves in visible steps on a sharp display.
        let pixel = max(1, state.scale)
        let frame = NSRect(x: (screen.frame.midX - m.panelWidth / 2).rounded(),
                           y: ((restingY - hideOffset) * pixel).rounded() / pixel,
                           width: m.panelWidth, height: m.panelHeight)
        if panel.frame != frame { panel.setFrame(frame, display: true) }
        let away = hideOffset > 0 && hideOffset == hideTarget
        if away != state.offscreen {
            state.offscreen = away
            EffectClock.shared.set(self, hidden: away)
        }
        // Fading rides on the slide: fully see-through when fully away.
        let hiding = hideTarget > 0
        let fades = hiding ? model.settings.fadeOnHide : model.settings.fadeOnShow
        let gone = hiddenOffset > 0 ? min(1, max(0, hideOffset / hiddenOffset)) : 0
        let alpha = fades && hideOffset > 0 ? 1 - gone : 1
        if panel.alphaValue != alpha { panel.alphaValue = alpha }
        state.changed()
    }

    // MARK: Motion

    /// Starts the per-frame updates. They stop by themselves once everything has come to rest.
    private func animate() {
        guard link == nil else { return }
        if model.reduceMotion {
            settleAtOnce()
            return
        }
        lastTick = 0
        let l = screen.displayLink(target: self, selector: #selector(tick(_:)))
        l.add(to: .main, forMode: .common)
        link = l
    }

    /// Reduce Motion: no easing, everything jumps to where it is going.
    private func settleAtOnce() {
        state.strength = hoverTarget
        state.mouseX = hoverTarget == 0 ? nil : (pointerX ?? state.mouseX)
        state.press = state.pressedID == nil ? 0 : 1
        state.labelAlpha = wantsLabel ? 1 : 0
        if wantsLabel { state.labelID = state.hoveredID }
        state.bounces.removeAll()
        state.slideX.removeAll()
        hideOffset = hideTarget
        reposition()
    }

    private var wantsLabel: Bool {
        model.settings.showLabels && state.hoveredID != nil && state.drag == nil && hoverTarget > 0
    }

    @objc private func tick(_ link: CADisplayLink) {
        let now = link.timestamp
        let dt = lastTick == 0 ? 1.0 / 60.0 : min(1.0 / 20.0, max(0.001, now - lastTick))
        lastTick = now
        var moving = false

        // Moves `value` a share of the way to `target`, the same share per second whatever the frame rate.
        func ease(_ value: CGFloat, to target: CGFloat, rate: Double, snap: CGFloat = 0.002) -> CGFloat {
            let next = value + (target - value) * CGFloat(1 - exp(-dt * rate))
            if abs(target - next) < snap { return target }
            moving = true
            return next
        }

        state.strength = ease(state.strength, to: hoverTarget, rate: Tokens.Motion.hoverRate)
        if state.strength == 0, hoverTarget == 0 {
            state.mouseX = nil
            pointerX = nil
        } else if let target = pointerX, let x = state.mouseX {
            state.mouseX = ease(x, to: target, rate: Tokens.Motion.pointerRate, snap: 0.05)
        }
        state.press = ease(state.press, to: pressed == nil ? 0 : 1, rate: Tokens.Motion.pressRate, snap: 0.01)
        if state.press == 0, pressed == nil { state.pressedID = nil }
        // Icons keep sliding after the pointer stops, so the one under it is looked up again each frame.
        if hoverTarget > 0, state.drag == nil, let p = pointerPoint { state.hoveredID = tile(at: p)?.id }
        if wantsLabel {
            // The name shows at once and moves with the pointer. Only its going away is faded.
            state.labelID = state.hoveredID
            state.labelAlpha = 1
        } else {
            state.labelAlpha = ease(state.labelAlpha, to: 0, rate: Tokens.Motion.labelRate, snap: 0.01)
        }

        let host = CACurrentMediaTime()
        state.bounces = state.bounces.filter { host - $0.value < Tokens.Motion.bounceDuration }
        if !state.bounces.isEmpty { moving = true }

        updateSlide(ease: { ease($0, to: $1, rate: Tokens.Motion.slideRate, snap: 0.3) })

        if hideOffset != hideTarget {
            let speed = hideTarget > hideOffset ? model.settings.hideSpeed : model.settings.showSpeed
            if let rate = Tokens.Motion.hideRates[speed] {
                hideOffset = ease(hideOffset, to: hideTarget, rate: rate, snap: 0.5)
            } else {
                hideOffset = hideTarget
            }
            reposition()
        } else {
            state.changed()
        }
        if !moving {
            link.invalidate()
            self.link = nil
        }
    }

    /// While a tile is dragged the others glide to make room, and glide back when it lands.
    private func updateSlide(ease: (CGFloat, CGFloat) -> CGFloat) {
        guard state.drag != nil || !state.slideX.isEmpty else { return }
        let tiles = state.arranged(model.tiles)
        let layout = layout()
        var next: [String: CGFloat] = [:]
        var settled = true
        for slot in layout.slots {
            let id = tiles[slot.index].id
            let x = ease(state.slideX[id] ?? slot.x, slot.x)
            if x != slot.x { settled = false }
            next[id] = x
        }
        state.slideX = state.drag == nil && settled ? [:] : next
    }

    func bounce(_ tile: Tile) {
        guard !model.reduceMotion else { return }
        state.bounces[tile.id] = CACurrentMediaTime()
        animate()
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
        let overShelf = p.x >= layout.shelfMinX && p.x <= layout.shelfMaxX
        if hideTarget > 0 {
            guard !forcedHidden, overShelf else { return }
            // Hidden: touching the bottom edge of the screen under the dock brings it back.
            let atEdge = screenPoint.y <= screen.frame.minY + 2 && screenPoint.y >= screen.frame.minY - 1
            // Still sliding away: coming back onto what is left of it stops the hide.
            let caught = hideOffset < hiddenOffset * Tokens.Motion.catchShare && p.y >= m.footY - m.icon && screenPoint.y >= frame.minY
            guard atEdge || caught else { return }
            lastHot = Date()
            revealed = atEdge ? Date() : nil
            slide(to: 0)
            if atEdge { return }
        }
        // The zone is measured from where the dock rests, so it does not move while the dock slides,
        // and it runs down to the screen edge that brought the dock back.
        let restTop = restingY + m.panelHeight
        let zoneY = restTop - screenPoint.y
        // The zone that counts as "on the dock". It is a little taller while icons are grown, so the
        // pointer leaving a grown icon by its top does not flicker between grown and not.
        let reach = m.icon + (m.maxIcon - m.icon + m.liftMax) * state.strength
        let hot = p.x >= layout.shelfMinX - 2 && p.x <= layout.shelfMaxX + 2
            && zoneY >= m.footY - reach - 6 && zoneY <= m.panelHeight + CGFloat(model.settings.bottomOffset) + 1
        if hot {
            revealed = nil
            pointerX = p.x
            pointerPoint = p
            if state.mouseX == nil { state.mouseX = p.x }
            state.hoveredID = tile(at: p)?.id
            let onMark = model.dayName != nil && DockRenderer.dayMark(layout: layout, m: m)
                .insetBy(dx: -Tokens.DayMark.reach, dy: -Tokens.DayMark.reach).contains(p)
            if onMark != state.dayHover { state.dayHover = onMark; state.changed() }
            hoverTarget = 1
            animate()
        } else if hoverTarget != 0 || state.hoveredID != nil {
            pointerPoint = nil
            state.hoveredID = nil
            state.dayHover = false
            hoverTarget = 0
            animate()
        }
        if panel.ignoresMouseEvents == hot { panel.ignoresMouseEvents = !hot }
        let left = isHot && !hot
        isHot = hot
        if hot { lastHot = Date() }
        // Hide the moment the pointer leaves, without waiting for the next timed check.
        if left { autoHideTick(busy: isBusy()) }
    }

    // MARK: Hiding

    func autoHideTick(busy: Bool) {
        // Brought back by the screen edge: wait for the pointer to reach the dock before judging it gone.
        if let r = revealed, Date().timeIntervalSince(r) < Tokens.Motion.revealGrace { return }
        guard wantsHidden, !forcedHidden, hideTarget == 0, !isHot, !busy, !menuOpen, state.drag == nil,
              Date().timeIntervalSince(lastHot) >= (Tokens.Motion.hideWaits[model.settings.hideWait] ?? 0) else { return }
        slide(to: hiddenOffset)
    }

    /// Slides the window down out of sight, or back up.
    private func slide(to target: CGFloat) {
        hideTarget = target
        if target > 0 {
            panel.ignoresMouseEvents = true
            isHot = false
            state.hoveredID = nil
            hoverTarget = 0
        }
        animate()
    }

    // MARK: Clicks and dragging tiles

    /// The middle of a tile and the top of the icons at their largest, in screen coordinates.
    /// Drawers and previews open above this, so a grown icon never reaches into them.
    func anchor(for tile: Tile) -> NSPoint {
        let tiles = state.arranged(model.tiles)
        let m = metrics
        let slot = layout().slots.first { tiles[$0.index].id == tile.id }
        let x = panel.frame.minX + (slot?.midX ?? m.panelWidth / 2)
        // With names on, the name sits above the grown icon, so the drawer starts above that too.
        let top = model.settings.showLabels ? m.panelHeight : (m.panelHeight - m.footY) + max(m.icon, m.maxIcon) + m.liftMax
        return NSPoint(x: x, y: restingY + top)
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
        state.pressedID = tile?.id
        animate()
    }

    func mouseDragged(to point: CGPoint) {
        guard let pressed, let tile = model.tiles.first(where: { $0.id == pressed.id }), tile.kind != .trash else { return }
        if state.drag == nil {
            guard hypot(point.x - pressed.point.x, point.y - pressed.point.y) > Tokens.Tile.dragThreshold else { return }
            actions?.pressed(nil)
            state.hoveredID = nil
            hoverTarget = 0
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
        // Held over the middle of a folder tile: the app will go into it, and nothing shuffles meanwhile.
        var into: String?
        if tile.kind == .app, index != nil, let slot = rest.slot(at: point.x), others[slot.index].kind == .group,
           abs(point.x - slot.midX) < slot.size * 0.32 {
            into = others[slot.index].id
            index = state.drag?.toIndex ?? model.tiles.firstIndex { $0.id == tile.id }
        }
        state.drag = DragState(tileID: tile.id, point: point, toIndex: index, intoID: into)
        animate()
    }

    func mouseUp(at point: CGPoint) {
        defer { pressed = nil; animate() }
        if let drag = state.drag, let tile = model.tiles.first(where: { $0.id == drag.tileID }) {
            let order = drag.toIndex == nil ? nil : state.arranged(model.tiles)
            state.drag = nil
            if let into = drag.intoID {
                actions?.drop(tile, intoFolder: into)
                return
            }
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
        pointerX = point.x
        if state.mouseX == nil { state.mouseX = point.x }
        state.hoveredID = tile?.id
        hoverTarget = 1
        animate()
        return actions?.dragOperation(for: files, on: tile) ?? []
    }

    func fileDragEnded() {
        state.hoveredID = nil
        hoverTarget = 0
        animate()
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
    func drop(_ tile: Tile, intoFolder id: String)
    func dragOperation(for files: [URL], on tile: Tile?) -> NSDragOperation
    func drop(_ files: [URL], on tile: Tile?, tileIndex: Int) -> Bool
}
