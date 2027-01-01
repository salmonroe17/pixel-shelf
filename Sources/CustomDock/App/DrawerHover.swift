import AppKit

/// Folders that open when the pointer rests on them and shut when it leaves.
extension DockCoordinator {
    func drawerPointerMoved(_ point: NSPoint) {
        guard store.config.settings.hoverFolders else { return }
        let hovered = controllers.first { $0.state.hoveredID != nil }
        let tile = hovered.flatMap { c in model.tiles.first { $0.id == c.state.hoveredID } }
        if let controller = hovered, let tile, tile.kind == .group || tile.kind == .folder, controller.state.drag == nil {
            if popup.ownerID == tile.id {
                drawerLeftAt = nil
                return
            }
            guard drawerCandidate != tile.id else { return }
            drawerCandidate = tile.id
            drawerWork?.cancel()
            let work = DispatchWorkItem { [weak self] in
                // Still resting on the same folder: open it.
                guard let self, self.drawerCandidate == tile.id, controller.state.hoveredID == tile.id,
                      let now = self.model.tiles.first(where: { $0.id == tile.id }) else { return }
                self.drawerCandidate = nil
                self.openDrawer(for: now, from: controller)
            }
            drawerWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + Tokens.Motion.drawerHoverDelay, execute: work)
            return
        }
        drawerCandidate = nil
        drawerWork?.cancel()
        guard popup.isOpen else { return }
        // On the drawer, or on the way up to it from the folder, counts as still there.
        var zone = popup.frame.insetBy(dx: -8, dy: -8)
        zone.origin.y -= Tokens.Motion.drawerReach
        zone.size.height += Tokens.Motion.drawerReach
        if zone.contains(point) {
            drawerLeftAt = nil
        } else if drawerLeftAt == nil {
            drawerLeftAt = Date()
        }
    }

    /// Called on the hiding clock: shuts the drawer once the pointer has been away long enough.
    func drawerTick() {
        guard store.config.settings.hoverFolders, popup.isOpen, !popup.menuOpen, let left = drawerLeftAt,
              Date().timeIntervalSince(left) >= Tokens.Motion.drawerLeaveGrace else { return }
        drawerLeftAt = nil
        popup.close()
    }
}
