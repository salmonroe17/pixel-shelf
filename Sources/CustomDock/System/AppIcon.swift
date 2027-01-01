import AppKit

/// Pixel Shelf's own icon, drawn in code: three coloured tiles on a shelf. It shows in the app's alerts.
enum AppIcon {
    /// Each row is a line of pixels, each letter a colour. A space is see-through.
    private static let rows = [
        "                ",
        "                ",
        "                ",
        " rrrr yyyy bbbb ",
        " rRRr yYYy bBBb ",
        " rRRr yYYy bBBb ",
        " rrrr yyyy bbbb ",
        "                ",
        " w    w         ",
        "ssssssssssssssss",
        "ssssssssssssssss",
        "dddddddddddddddd",
        "dddddddddddddddd",
        " kkkkkkkkkkkkkk ",
        "                ",
        "                ",
    ]
    private static let ink: [Character: String] = [
        "r": "#e8362a", "R": "#ff8a5c", "y": "#ffcf40", "Y": "#fff2a8", "b": "#1e7be0", "B": "#4fc3ff",
        "s": "#8a99b0", "d": "#5a6a80", "k": "#1f1f24", "w": "#ffffff",
    ]

    static let image: NSImage = {
        let n = rows.count, side = 256
        let cell = CGFloat(side / n)
        return NSImage(size: NSSize(width: side, height: side), flipped: true) { _ in
            for (y, row) in rows.enumerated() {
                for (x, ch) in row.enumerated() {
                    guard let hex = ink[ch] else { continue }
                    (NSColor(cgColor: RGB(hex: hex).cgColor) ?? .gray).setFill()
                    NSRect(x: CGFloat(x) * cell, y: CGFloat(y) * cell, width: cell, height: cell).fill()
                }
            }
            return true
        }
    }()
}
