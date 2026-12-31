import Foundation

/// A shelf design: its colours, and the animated effect that goes with it. No effect means a plain colour scheme.
struct DockDesign {
    var id: String, name: String
    /// Seven colours in the same order as a Pixel Type palette: bg, fill, fill2, hi, shade, shadow, outline.
    var colors: [String]
    var effect: String = ""
}

enum Designs {
    /// Designs for seasons and days of the year. Each has an animated effect.
    static let occasions: [DockDesign] = [
        DockDesign(id: "winter", name: "Winter", colors: ["#16324a", "#bfe6ff", "#7fb8e0", "#ffffff", "#3d6f96", "#0b1c2b", "#0b1c2b"], effect: "winter"),
        DockDesign(id: "spring", name: "Spring", colors: ["#2f6b4a", "#ffb7d5", "#a8e68a", "#ffffff", "#5fae6f", "#183825", "#183825"], effect: "spring"),
        DockDesign(id: "summer", name: "Summer", colors: ["#0f5f8a", "#ffe27a", "#4fc3ff", "#ffffff", "#d9aa5c", "#083650", "#083650"], effect: "summer"),
        DockDesign(id: "autumn", name: "Autumn", colors: ["#4a2410", "#ffb347", "#e8622a", "#ffe6c2", "#a0522d", "#24110a", "#24110a"], effect: "autumn"),
        DockDesign(id: "newyear", name: "New Year", colors: ["#0d0d1f", "#ffd24a", "#b98cff", "#fff6c8", "#2a2a55", "#05050d", "#05050d"], effect: "newyear"),
        DockDesign(id: "valentines", name: "Valentine's Day", colors: ["#5c1030", "#ff8fb8", "#ff5f8f", "#ffe3ee", "#b02a5c", "#2c0716", "#2c0716"], effect: "valentines"),
        DockDesign(id: "stpatricks", name: "St Patrick's Day", colors: ["#0e3b1e", "#ffcf40", "#6fd62a", "#eaffd0", "#1f7a3a", "#06200f", "#06200f"], effect: "stpatricks"),
        DockDesign(id: "easter", name: "Easter", colors: ["#6a5aa8", "#fff2a8", "#a8e6cf", "#ffffff", "#b9a6ea", "#3b3168", "#3b3168"], effect: "easter"),
        DockDesign(id: "halloween", name: "Halloween", colors: ["#1a0f2b", "#ff8a1f", "#9b5de5", "#ffe08a", "#3a2459", "#0a0612", "#0a0612"], effect: "halloween"),
        DockDesign(id: "christmas", name: "Christmas", colors: ["#5a0f14", "#ffd24a", "#2f8f4e", "#ffffff", "#1f6b3a", "#2b0709", "#2b0709"], effect: "christmas"),
        DockDesign(id: "birthday", name: "Birthday", colors: ["#3b2a7a", "#ff8fd0", "#6fe0ff", "#fff6a8", "#7a5bd6", "#1b1240", "#1b1240"], effect: "birthday"),
        DockDesign(id: "anniversary", name: "Anniversary", colors: ["#3a0f1c", "#ffd9a0", "#e8a0b0", "#fff3e0", "#8a2f45", "#1c070e", "#1c070e"], effect: "anniversary"),
    ]

    /// More plain colour schemes, on top of the ones from Pixel Type.
    static let extraColors: [DockDesign] = [
        DockDesign(id: "midnight", name: "Midnight", colors: ["#0a0f24", "#7f9cff", "#4b61c9", "#dfe6ff", "#1c2757", "#04060f", "#04060f"]),
        DockDesign(id: "rose", name: "Rose", colors: ["#7a2a6a", "#ffd0f0", "#ff8fd0", "#ffffff", "#d95fb0", "#3d1235", "#3d1235"]),
        DockDesign(id: "seafoam", name: "Seafoam", colors: ["#14534a", "#d7fff0", "#7fe8c8", "#ffffff", "#3fae93", "#082a25", "#082a25"]),
        DockDesign(id: "dusk", name: "Dusk", colors: ["#3d1a4d", "#ffd27a", "#ff7a59", "#fff0d0", "#b0457a", "#1c0b24", "#1c0b24"]),
        DockDesign(id: "lagoon", name: "Lagoon", colors: ["#06304d", "#9fe8ff", "#2fb6d6", "#ffffff", "#0f6f96", "#021826", "#021826"]),
        DockDesign(id: "ember", name: "Ember", colors: ["#2b0a05", "#ffd24a", "#ff5a1f", "#fff0c0", "#8f2410", "#120402", "#120402"]),
        DockDesign(id: "moss", name: "Moss", colors: ["#12301c", "#d9c08a", "#6fae4a", "#f2ffd9", "#2f6b3a", "#07160c", "#07160c"]),
        DockDesign(id: "sand", name: "Sand", colors: ["#6b4f2a", "#fff2cc", "#e8c98a", "#ffffff", "#c9a468", "#33250f", "#33250f"]),
        DockDesign(id: "plum", name: "Plum", colors: ["#2a1245", "#e0c0ff", "#a06ae8", "#f6eaff", "#5a2f96", "#120720", "#120720"]),
        DockDesign(id: "neon", name: "Neon", colors: ["#0a0a12", "#39ff9c", "#ff3df0", "#eaffff", "#20204a", "#000000", "#000000"]),
        DockDesign(id: "coffee", name: "Coffee", colors: ["#2e1c12", "#f0d9b5", "#c08a55", "#fff6e6", "#6b4226", "#150c07", "#150c07"]),
        DockDesign(id: "ink", name: "Ink", colors: ["#101010", "#f2f2f2", "#9a9a9a", "#ffffff", "#3a3a3a", "#000000", "#000000"]),
    ]

    static let all = occasions + extraColors

    static func named(_ id: String) -> DockDesign? { all.first { $0.id == id } }
}

/// Picks the design for a date: your own days first, then holidays, then the season.
enum DesignCalendar {
    /// `birthday` and `anniversary` are "MM-DD", or empty when not set.
    static func designID(on date: Date, birthday: String, anniversary: String, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = c.year, let month = c.month, let day = c.day else { return "winter" }
        let today = String(format: "%02d-%02d", month, day)
        if !birthday.isEmpty, today == birthday { return "birthday" }
        if !anniversary.isEmpty, today == anniversary { return "anniversary" }
        if (month == 12 && day >= 30) || (month == 1 && day <= 2) { return "newyear" }
        if month == 12 && day <= 26 { return "christmas" }
        if month == 10 && day >= 24 { return "halloween" }
        if month == 2 && (10...14).contains(day) { return "valentines" }
        if month == 3 && (14...17).contains(day) { return "stpatricks" }
        // Good Friday to Easter Monday.
        let e = easter(year: year)
        if let easterDay = calendar.date(from: DateComponents(year: year, month: e.month, day: e.day)),
           let here = calendar.date(from: DateComponents(year: year, month: month, day: day)),
           let offset = calendar.dateComponents([.day], from: easterDay, to: here).day, (-2...1).contains(offset) {
            return "easter"
        }
        switch month {
        case 3...5: return "spring"
        case 6...8: return "summer"
        case 9...11: return "autumn"
        default: return "winter"
        }
    }

    /// Easter Sunday in the Western calendar, by the usual arithmetic.
    static func easter(year: Int) -> (month: Int, day: Int) {
        let a = year % 19, b = year / 100, c = year % 100
        let d = b / 4, e = b % 4, f = (b + 8) / 25, g = (b - f + 1) / 3
        let h = (19 * a + b - d - g + 15) % 30
        let i = c / 4, k = c % 4
        let l = (32 + 2 * e + 2 * i - h - k) % 7
        let m = (a + 11 * h + 22 * l) / 451
        return ((h + l - 7 * m + 114) / 31, (h + l - 7 * m + 114) % 31 + 1)
    }

    /// "06-15" as "Jun 15". Empty in, "Not set" out.
    static func pretty(_ monthDay: String) -> String {
        let parts = monthDay.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 2, (1...12).contains(parts[0]), (1...31).contains(parts[1]) else { return "Not set" }
        return "\(DateFormatter().shortMonthSymbols[parts[0] - 1]) \(parts[1])"
    }

    /// Reads "06-15", "6/15" or "Jun 15" style input. Nil when it is not a date.
    static func parse(_ text: String) -> String? {
        let lowered = text.lowercased()
        let numbers = lowered.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        var month: Int?, day: Int?
        if numbers.count >= 2 {
            month = numbers[0]; day = numbers[1]
        } else if numbers.count == 1,
                  let i = DateFormatter().shortMonthSymbols.firstIndex(where: { lowered.contains($0.lowercased()) }) {
            month = i + 1; day = numbers[0]
        }
        guard let month, let day, (1...12).contains(month), (1...31).contains(day) else { return nil }
        return String(format: "%02d-%02d", month, day)
    }
}
