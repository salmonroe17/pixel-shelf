import SwiftUI

struct DragState: Equatable {
    var tileID: String
    var point: CGPoint
    /// Where the tile would land in the row, or nil while it is pulled off the dock.
    var toIndex: Int?
}

/// What one dock window is doing right now: pointer, hover strength, drag.
final class PanelState: ObservableObject {
    @Published var mouseX: CGFloat?
    @Published var strength: CGFloat = 0
    @Published var hoveredID: String?
    @Published var drag: DragState?
    /// A gap opened in the row while a file is dragged over it.
    @Published var dropIndex: Int?
    var maxWidth: CGFloat = 1440
    var scale: CGFloat = 2

    /// The tiles in the order they are drawn, with a dragged tile moved to where it would land.
    func arranged(_ tiles: [Tile]) -> [Tile] {
        guard let drag, let from = tiles.firstIndex(where: { $0.id == drag.tileID }) else { return tiles }
        var list = tiles
        let tile = list.remove(at: from)
        guard let to = drag.toIndex else { return list }
        list.insert(tile, at: min(max(0, to), list.count))
        return list
    }
}
