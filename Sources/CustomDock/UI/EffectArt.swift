import Foundation

/// The tiny pictures used by the animated designs. Each row is a line of pixels, each letter a colour from `ink`.
/// This is art data, like the generated font: colours here belong to the drawings, not to the interface.
enum EffectArt {
    static let ink: [Character: RGB] = [
        "w": RGB(hex: "#ffffff"), "k": RGB(hex: "#1f1f24"), "r": RGB(hex: "#e8362a"), "g": RGB(hex: "#2f9f4e"),
        "G": RGB(hex: "#6fd62a"), "y": RGB(hex: "#ffd24a"), "o": RGB(hex: "#ff8a1f"), "b": RGB(hex: "#4fa3ff"),
        "p": RGB(hex: "#ff8fb8"), "t": RGB(hex: "#7a4a22"), "s": RGB(hex: "#9aa3ad"), "f": RGB(hex: "#ffd9b0"),
        "v": RGB(hex: "#9b5de5"), "c": RGB(hex: "#fff2cc"),
    ]

    static let kid = [" rrr ", " fff ", "bbbbb", "fbbbf", " bbb ", " k k ", " k k "]
    static let kidThrow = [" rrr f", " fffb ", "bbbb  ", "fbbb  ", " bbb  ", " k k  ", " k k  "]
    static let kid2 = [" ggg ", " fff ", "ooooo", "fooof", " ooo ", " k k ", " k k "]
    static let kid2Throw = ["f ggg ", " offf ", "  oooo", "  ooof", "  ooo ", "  k k ", "  k k "]
    static let tree = ["   y   ", "   g   ", "  ggg  ", "  grg  ", " ggggg ", " gbggy ", "ggggggg", "   t   ", "   t   "]
    static let gift = [" y y ", "rryrr", "yyyyy", "rryrr", "rryrr"]
    static let heart = ["hh hh", "hhhhh", " hhh ", "  h  "]
    static let clover = [" G G ", "GGGGG", " GGG ", "  g  ", "  g  "]
    static let pot = [" yyyyy ", "kkkkkkk", " kkkkk ", " kkkkk ", "  kkk  "]
    static let egg = [" ee ", "eeee", "exxe", "eeee", " ee "]
    static let bunny = ["   w w", "   w w", " wwwww", "wwwwkw", "wwwww ", " w  w "]
    static let leaf = ["ll ", "lll", " ll"]
    static let petal = ["p ", "pp"]
    static let batUp = ["k     k", "kkk kkk", " kkkkk "]
    static let batDown = ["  k k  ", "kkkkkkk", "k  k  k"]
    static let pumpkin = ["   g   ", " ooooo ", "oyoooyo", "ooooooo", "oyyyyyo", " ooooo "]
    static let cake = [" r   b   r ", " r   b   r ", "wwwwwwwwwww", "wpwwpwwpwwp", "ppppppppppp", "ppppppppppp", "ttttttttttt"]
    static let balloon = [" hhh ", "hwhhh", "hhhhh", " hhh ", "  h  ", "  s  ", "  s  ", "  s  "]
    static let butterflyOpen = ["h   h", "hhkhh", "h   h"]
    static let butterflyShut = [" h h ", " hkh ", " h h "]
    static let sparkle = [" c ", "ccc", " c "]

    /// Bright colours for confetti, balloons, lights and fireworks.
    static let party: [RGB] = ["#e8362a", "#ffd24a", "#6fd62a", "#4fc3ff", "#b98cff", "#ff8fd0"].map { RGB(hex: $0) }
    static let leaves: [RGB] = ["#e8622a", "#ffb347", "#c0392b", "#8a5a2b"].map { RGB(hex: $0) }
    static let eggs: [RGB] = ["#ff8fb8", "#a8e6cf", "#fff2a8", "#b9a6ea", "#9fe8ff"].map { RGB(hex: $0) }
    static let hearts: [RGB] = ["#ff5f8f", "#ff8fb8", "#e8362a"].map { RGB(hex: $0) }
}
