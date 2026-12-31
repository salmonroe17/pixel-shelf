import CoreGraphics
import Foundation

/// Every size, spacing, colour rule and animation value lives here.
enum Tokens {
    enum Shelf {
        /// One shelf pixel, in points.
        static let px: CGFloat = 3
        /// Rows of the top face, back to front. Each row is one pixel wider per side than the row behind it.
        static let topRows = 8
        /// How many pixels each row steps out past the row behind it. This makes the trapezoid.
        static let slant = 2
        /// Rows of the front edge.
        static let frontRows = 5
        /// The top-face row the icons stand on.
        static let footRow = 3
        static let sidePad: CGFloat = 6
        static let bottomMargin: CGFloat = 2
        /// Sparse dither on the top face: one lighter pixel every `ditherStep` cells.
        static let ditherStep = 4
    }

    enum Tile {
        static let gap: CGFloat = 4
        static let dividerWidth: CGFloat = 12
        /// Hover growth reaches this many icon widths either side of the pointer.
        static let hoverRadiusFactor: CGFloat = 2.5
        static let liftMax: CGFloat = 6
        static let dotSize = CGSize(width: 6, height: 3)
        /// Pixels moved before a press becomes a drag.
        static let dragThreshold: CGFloat = 5
        /// Dragging a pinned tile this far above the shelf removes it.
        static let dragOutDistance: CGFloat = 70
    }

    enum Icon {
        /// Size the source icon is drawn at before it is shrunk to the pixel grid.
        static let sourceSize = 256
        /// Colour steps per channel after pixelating. Fewer steps look more like pixel art.
        static let colorLevels = 8
        static let alphaCutoff: UInt8 = 110
        static let allowedGrids = [16, 24, 32, 48]
    }

    enum Motion {
        static let hoverRamp: TimeInterval = 0.12
        static let frame: TimeInterval = 1.0 / 120.0
        static let hideStep: TimeInterval = 1.0 / 30.0
        static let hideDelay: TimeInterval = 0.6
        static let previewDelay: TimeInterval = 0.7
    }

    enum Label {
        static let px: CGFloat = 1.5
        static let padX: CGFloat = 6
        static let padY: CGFloat = 4.5
        static let gapAbove: CGFloat = 6
    }

    enum Tiny {
        /// Pixel size of the tiny memory digits.
        static let px: CGFloat = 1.5
    }

    enum Popup {
        static let cell: CGFloat = 76
        static let icon: CGFloat = 48
        static let pad: CGFloat = 12
        static let columnsMax = 6
        static let rowsMax = 5
        static let border: CGFloat = 3
        static let gapAboveDock: CGFloat = 6
    }

    enum Preview {
        static let thumbHeight: CGFloat = 110
        static let thumbMaxWidth: CGFloat = 190
        static let pad: CGFloat = 10
    }

    enum Settings {
        static let width: CGFloat = 520
        static let height: CGFloat = 640
        static let rowSpacing: CGFloat = 10
        static let sectionSpacing: CGFloat = 22
        static let chipPadX: CGFloat = 10
        static let chipPadY: CGFloat = 6
        static let border: CGFloat = 2
        static let headingPx: CGFloat = 2
    }

    enum Memory {
        static let refresh: TimeInterval = 5
    }

    enum AppleDock {
        /// Seconds Apple's Dock waits before sliding out once it is set to hide. Long enough that it never appears.
        static let hideDelaySeconds = 1000
    }
}

/// A plain sRGB colour that can be mixed without going through AppKit.
struct RGB: Equatable {
    var r: Double, g: Double, b: Double

    init(_ r: Double, _ g: Double, _ b: Double) { self.r = r; self.g = g; self.b = b }

    init(hex: String) {
        let s = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        let v = UInt32(s, radix: 16) ?? 0
        r = Double((v >> 16) & 0xff) / 255
        g = Double((v >> 8) & 0xff) / 255
        b = Double(v & 0xff) / 255
    }

    func mix(_ other: RGB, _ t: Double) -> RGB {
        RGB(r + (other.r - r) * t, g + (other.g - g) * t, b + (other.b - b) * t)
    }

    var cgColor: CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: 1) }
}
