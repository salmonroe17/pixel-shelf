import AppKit
import SwiftUI

/// Icons from the bundled Phosphor font.
enum Phosphor: String {
    case squaresFour = "\u{e464}"
    case gear = "\u{e272}"
    case reload = "\u{e036}"
    case power = "\u{e3da}"
    case folder = "\u{e24a}"
    case image = "\u{e2ca}"
    case monitor = "\u{e32e}"
    case memory = "\u{e9c4}"
    case palette = "\u{e6c8}"
    case bell = "\u{e0ce}"
    case eye = "\u{e220}"
    case check = "\u{e182}"
    case x = "\u{e4f6}"
    case arrowUp = "\u{e08e}"
    case arrowDown = "\u{e03e}"
    case caretRight = "\u{e13a}"
    case caretDown = "\u{e136}"
    case plus = "\u{e3d4}"
    case undo = "\u{e038}"
    case cursor = "\u{e7c8}"
    case zoom = "\u{e310}"
    case grid = "\u{ec8c}"
    case warning = "\u{e4e0}"
    case info = "\u{e2ce}"
    case signOut = "\u{e42a}"
    case history = "\u{e1a0}"

    static let fontName = "Phosphor"

    static let registered: Bool = {
        guard let url = Bundle.main.url(forResource: "Phosphor", withExtension: "ttf") else { return false }
        return CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }()

    /// A template image for menus and the menu bar.
    func image(size: CGFloat) -> NSImage? {
        guard Phosphor.registered, let font = NSFont(name: Phosphor.fontName, size: size) else { return nil }
        let text = NSAttributedString(string: rawValue, attributes: [.font: font, .foregroundColor: NSColor.black])
        let bounds = text.size()
        let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            text.draw(at: NSPoint(x: (rect.width - bounds.width) / 2, y: (rect.height - bounds.height) / 2))
            return true
        }
        image.isTemplate = true
        return image
    }
}

struct PhosphorIcon: View {
    var icon: Phosphor
    var size: CGFloat = 16

    var body: some View {
        if Phosphor.registered {
            Text(icon.rawValue).font(.custom(Phosphor.fontName, size: size))
        }
    }
}
