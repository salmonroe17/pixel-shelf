import SwiftUI

struct DragState: Equatable {
    var tileID: String
    var point: CGPoint
    /// Where the tile would land in the row, or nil while it is pulled off the dock.
    var toIndex: Int?
    /// The folder tile the dragged app is held over. Letting go puts the app in it.
    var intoID: String?
}

/// What one dock window is doing right now: pointer, hover strength, presses, drags.
/// The values that change every frame are plain properties. The controller calls `changed()` once per frame.
final class PanelState: ObservableObject {
    var mouseX: CGFloat?
    var strength: CGFloat = 0
    var hoveredID: String?
    /// The label fades in and out. `labelID` keeps the last hovered tile while it fades.
    var labelID: String?
    var labelAlpha: CGFloat = 0
    /// The pointer is resting on the small mark that names the day.
    var dayHover = false
    /// The tile under a held mouse button, and how far it is pressed in (0 to 1).
    var pressedID: String?
    var press: CGFloat = 0
    /// Tiles that are hopping because their app is launching, with the time each started.
    var bounces: [String: CFTimeInterval] = [:]
    var drag: DragState?
    /// Smoothed positions while tiles slide aside during a drag.
    var slideX: [String: CGFloat] = [:]
    /// Slid fully out of sight. Effects stop animating then.
    var offscreen = false
    var maxWidth: CGFloat = 1440
    var scale: CGFloat = 2

    func changed() { objectWillChange.send() }

    /// The tiles in the order they are drawn, with a dragged tile moved to where it would land.
    func arranged(_ tiles: [Tile]) -> [Tile] {
        guard let drag, let from = tiles.firstIndex(where: { $0.id == drag.tileID }) else { return tiles }
        var list = tiles
        let tile = list.remove(at: from)
        guard let to = drag.toIndex else { return list }
        list.insert(tile, at: min(max(0, to), list.count))
        return list
    }

    /// How high a launching tile is in its hop right now.
    func bounceLift(_ id: String, now: CFTimeInterval) -> CGFloat {
        guard let start = bounces[id] else { return 0 }
        let t = now - start
        guard t >= 0, t < Tokens.Motion.bounceDuration else { return 0 }
        let fade = 1 - t / Tokens.Motion.bounceDuration
        return abs(sin(.pi * t / Tokens.Motion.bouncePeriod)) * Tokens.Motion.bounceHeight * fade
    }
}
