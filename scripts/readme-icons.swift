// Draws the README's heading icons into docs/images/icons/ from the bundled Phosphor font.
// Each is a white icon on a coloured tile, so it reads on GitHub's light and dark pages.
//   swift scripts/readme-icons.swift
import AppKit
import CoreText

let accent = "#c2338f"
// The font has no glyph names, so each icon is found by its code point.
let icons: [(String, UInt16)] = [("memory", 0xe9c4), ("folders", 0xe260), ("snowflake", 0xe5aa), ("eye", 0xe220), ("magic-wand", 0xe6b6),
    ("palette", 0xe6c8), ("x-circle", 0xe4f8), ("timer", 0xe492), ("power", 0xe3da), ("eye-slash", 0xe224), ("gear", 0xe272), ("cursor", 0xe7c8)]
let root = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent().deletingLastPathComponent()
let fontURL = root.appendingPathComponent("Resources/Phosphor.ttf")
guard let provider = CGDataProvider(url: fontURL as CFURL), let cg = CGFont(provider) else { fatalError("no font") }
let font = CTFontCreateWithGraphicsFont(cg, 22, nil, nil)
for (name, code) in icons {
    var chars = [code], glyphs: [CGGlyph] = [0]
    CTFontGetGlyphsForCharacters(font, &chars, &glyphs, 1)
    let glyph = glyphs[0]
    guard glyph != 0, let path = CTFontCreatePathForGlyph(font, glyph, nil) else { print("missing \(name)"); continue }
    let box = path.boundingBoxOfPath
    // Centre the glyph in a 40 by 40 tile, flipping it because fonts count upward.
    var t = CGAffineTransform(translationX: 20 - box.midX, y: 20 + box.midY).scaledBy(x: 1, y: -1)
    var d = ""
    func f(_ p: CGPoint) -> String { String(format: "%.2f,%.2f", p.x, p.y) }
    path.copy(using: &t)!.applyWithBlock { e in
        let p = e.pointee.points
        switch e.pointee.type {
        case .moveToPoint: d += "M\(f(p[0]))"
        case .addLineToPoint: d += "L\(f(p[0]))"
        case .addQuadCurveToPoint: d += "Q\(f(p[0])) \(f(p[1]))"
        case .addCurveToPoint: d += "C\(f(p[0])) \(f(p[1])) \(f(p[2]))"
        case .closeSubpath: d += "Z"
        @unknown default: break
        }
    }
    let svg = "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"40\" height=\"40\" viewBox=\"0 0 40 40\"><rect width=\"40\" height=\"40\" rx=\"10\" fill=\"\(accent)\"/><path fill=\"#fff\" d=\"\(d)\"/></svg>\n"
    try! svg.write(to: root.appendingPathComponent("docs/images/icons/\(name).svg"), atomically: true, encoding: .utf8)
    print("wrote \(name)")
}
