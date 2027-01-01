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
        /// The furthest the shelf can be raised above the bottom of the screen.
        static let maxBottomOffset: CGFloat = 150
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
        /// Size icons are kept at when pixelating is switched off.
        static let smoothSize = 160
        /// Letter icons are drawn on this many pixels a side.
        static let letterGrid = 32
        /// Colours offered for tinted and letter icons.
        static let colors: [(name: String, hex: String)] = [
            ("Red", "#e8362a"), ("Orange", "#ff8a5c"), ("Yellow", "#ffcf40"), ("Green", "#6fd62a"), ("Mint", "#2fd6a0"),
            ("Sky", "#4fc3ff"), ("Blue", "#1e7be0"), ("Purple", "#6f4bd8"), ("Lilac", "#b98cff"), ("Pink", "#ff5fa8"),
            ("Silver", "#cfd8e3"), ("Slate", "#5a6a80"), ("Black", "#1f1f24"),
        ]
        /// Looks for a folder of apps. The first three show what is inside, on a plate.
        static let folderLooks: [(name: String, id: String)] = [
            ("4 apps", "apps"), ("9 apps", "nine"), ("First", "first"), ("Letters", "letters"), ("Both", "badge"), ("Tinted", "tint"),
        ]
        static let styleNames: [(name: String, id: String)] = [
            ("Original", "original"), ("Tinted", "tint"), ("Letters", "letters"), ("Letters and icon", "badge"),
        ]
    }

    enum Motion {
        // Everything eases toward its target. A higher rate arrives sooner.
        static let hoverRate: Double = 11
        /// The growth follows the pointer a touch behind it, which takes the jitter out of fast moves.
        static let pointerRate: Double = 28
        static let pressRate: Double = 30
        static let labelRate: Double = 14
        /// How quickly the dock slides away and back, by the name of the speed setting.
        static let hideRates: [String: Double] = ["slow": 5, "normal": 12, "fast": 26]
        static let hideSpeeds: [(name: String, id: String)] = [("Slow", "slow"), ("Normal", "normal"), ("Fast", "fast"), ("Instant", "instant")]
        /// How much a folder tile grows while an app is held over it.
        static let dropGrow: CGFloat = 0.18
        static let slideRate: Double = 18
        /// How much a pressed icon shrinks.
        static let pressShrink: CGFloat = 0.1
        static let bounceDuration: Double = 1.2
        static let bouncePeriod: Double = 0.4
        static let bounceHeight: CGFloat = 16
        static let drawerDuration: TimeInterval = 0.24
        static let fadeDuration: TimeInterval = 0.14
        /// How long the pointer must be off the dock before it starts to hide.
        static let hideWaits: [String: TimeInterval] = ["none": 0, "short": 0.25, "long": 0.8]
        static let hideWaitNames: [(name: String, id: String)] = [("None", "none"), ("Short", "short"), ("Long", "long")]
        /// How often the dock checks whether it should hide.
        static let hideCheck: TimeInterval = 0.2
        static let previewDelay: TimeInterval = 0.7
        /// How long the pointer rests on a folder before its drawer opens, and how long it may be away before it shuts.
        static let drawerHoverDelay: TimeInterval = 0.12
        static let drawerLeaveGrace: TimeInterval = 0.3
        /// The strip under an open drawer that still counts as on it, so the pointer can travel up from the folder.
        static let drawerReach: CGFloat = 44
        /// After the screen edge brings the dock back, how long it stays up waiting for the pointer.
        static let revealGrace: TimeInterval = 1.0
        /// A dock sliding away can be caught by the pointer until it is this far gone.
        static let catchShare: CGFloat = 0.8
    }

    enum Label {
        static let px: CGFloat = 1.5
        static let padX: CGFloat = 6
        static let padY: CGFloat = 4.5
        static let gapAbove: CGFloat = 6
    }

    enum DayMark {
        /// How strongly the mark shows until the pointer is on it.
        static let restOpacity = 0.55
        /// How far round the mark the pointer still counts as on it.
        static let reach: CGFloat = 5
    }

    enum Badge {
        static let color = "#e8362a"
        /// The red circle, in tiny pixels across.
        static let dotSide = 7
        static let styles: [(name: String, id: String)] = [("Number", "number"), ("Red dot", "dot")]
    }

    enum Tiny {
        /// Pixel size of the tiny memory digits.
        static let px: CGFloat = 1.5
        /// Starting colours for memory numbers: kilobytes, megabytes, gigabytes. Each can be changed in Settings.
        static let small = "#6fd62a"
        static let medium = "#ffcf40"
        static let large = "#e8362a"
    }

    enum Effects {
        /// Size of one effect pixel, smaller than a shelf pixel so the art stays tiny.
        static let unit: CGFloat = 3
        static let frame: TimeInterval = 1.0 / 12.0
        /// How far outside the icon row the little scenes stand.
        static let propGap: CGFloat = 12
    }

    enum Popup {
        static let cell: CGFloat = 76
        /// Taller than wide: icon, name, then the open dot and memory number.
        static let cellHeight: CGFloat = 88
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
        static let width: CGFloat = 600
        static let height: CGFloat = 780
        /// Room above and below the small dock in the preview strip.
        static let previewPad: CGFloat = 10
        static let pad: CGFloat = 20
        static let rowPadY: CGFloat = 9
        static let rowPadX: CGFloat = 14
        static let cardRadius: CGFloat = 10
        static let cardSpacing: CGFloat = 16
        static let tabIcon: CGFloat = 20
        static let tabWidth: CGFloat = 88
        static let colorSwatch: CGFloat = 22
        static let controlWidth: CGFloat = 260
        static let appChipIcon: CGFloat = 22
        /// The gallery of designs: each picture is drawn at this size, then shrunk by `galleryScale`.
        static let gallerySize = CGSize(width: 444, height: 168)
        static let galleryScale: CGFloat = 0.6
        static let galleryIcon: CGFloat = 48
        static let galleryIcons = 6
        static let galleryGap: CGFloat = 12
    }

    enum SeasonIcons {
        /// A tint brighter than this would wash a pale icon out, so it is darkened by `deepen` first. Letter tiles keep the true colour.
        static let pale = 0.85
        static let deepen = 0.25
    }

    enum Memory {
        static let refresh: TimeInterval = 5
        /// What the number at the right end of the shelf counts.
        static let ends: [(name: String, id: String)] = [("Pixel Shelf", "own"), ("Whole Mac", "mac"), ("Both", "both")]
        /// The whole Mac's fraction turns from the low colour to the middle one, then to the high one, at these shares in use.
        static let busy = 0.6
        static let full = 0.85
        /// Gap between the two numbers when both show, in tiny pixels.
        static let endGap: CGFloat = 4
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

    var hex: String {
        "#" + [r, g, b].map { String(format: "%02x", Int(($0 * 255).rounded())) }.joined()
    }

    /// How bright the colour looks, from 0 to 1.
    var luma: Double { 0.299 * r + 0.587 * g + 0.114 * b }

    var cgColor: CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: 1) }
}
