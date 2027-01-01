import Foundation

/// The colours app icons take when they match the shelf. The first is the one used when every icon takes the same colour.
enum SeasonColors {
    static let modes: [(name: String, id: String)] = [("Off", "off"), ("One colour", "one"), ("Mix", "mix")]

    private static let table: [String: [String]] = [
        "winter": ["#5fb4f0", "#d6ecff", "#2f6fb0"],
        "spring": ["#ff8fc0", "#7fd06a", "#ffd75e"],
        "summer": ["#2fb6e8", "#ffcf40", "#ff8a5c"],
        "autumn": ["#e8622a", "#ffb347", "#a0522d"],
        "newyear": ["#ffd24a", "#b98cff", "#d0d6ea"],
        "valentines": ["#ff5f8f", "#e8364f", "#ffb3cf"],
        "stpatricks": ["#3fae3a", "#ffcf40", "#1f7a3a"],
        "easter": ["#b9a6ea", "#8fdcc0", "#ffe68a"],
        "halloween": ["#ff8a1f", "#9b5de5"],
        "christmas": ["#d8362a", "#2f9f4a", "#ffd24a"],
        "lunarnewyear": ["#e8362a", "#ffd24a"],
        "earthday": ["#4fae4a", "#3fa8e8"],
        "mothersday": ["#ff8fb8", "#d97fd0", "#ffd0e0"],
        "canadaday": ["#e8362a", "#f2f2f2"],
        "independence": ["#e8362a", "#f2f2f2", "#3f6fd8"],
        "thanksgiving": ["#d9822b", "#a0522d", "#ffc95e"],
        "remembrance": ["#d8301f", "#6a8a5a"],
        "diwali": ["#ffb52e", "#ff5fa8", "#9b5de5"],
        "hanukkah": ["#4fa3ff", "#e6f2ff"],
        "familyday": ["#e8362a", "#7fc0f0", "#f2f2f2"],
        "victoriaday": ["#9b6ae8", "#ffd24a"],
        "fathersday": ["#4fa3ff", "#2f6fb0", "#9fd8ff"],
        "cincodemayo": ["#2f9f6e", "#e8362a", "#ffd24a"],
        "labourday": ["#e8622a", "#4f9f5a", "#ffd98a"],
        "columbus": ["#2f8fd8", "#f2e2b0"],
        "veterans": ["#c0302a", "#f2f2f2", "#4a6fa8"],
        "blackfriday": ["#e8362a", "#ffd24a", "#7a7a7a"],
        "birthday": ["#ff8fd0", "#6fe0ff", "#fff08a"],
        "anniversary": ["#e8a0b0", "#ffd9a0", "#c04a68"],
    ]

    /// Designs with their own list, for the self-checks.
    static func listed(_ design: String) -> [String]? { table[design] }

    /// The colour for the icon in place `seat`, counted from the left. `plain` is used for colour schemes with no list of their own.
    static func color(design: String, mode: String, seat: Int, plain: [RGB]) -> RGB {
        let colors = table[design]?.map { RGB(hex: $0) } ?? plain
        return colors[mode == "mix" ? seat % colors.count : 0]
    }
}
