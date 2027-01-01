import Foundation

/// A day of the year that can dress the shelf: its name, the design it uses and how its date is found.
struct Occasion {
    var id: String, name: String
    var design: String
    /// "Canada", "United States" or empty for days kept in many places.
    var country = ""
    /// Days before the day that the design shows, and days after.
    var lead = 6, tail = 0
    /// The month and day in a given year, or nil when it is not known for that year.
    var day: (Int, Calendar) -> (Int, Int)?
}

enum Occasions {
    private static func fixed(_ month: Int, _ day: Int) -> (Int, Calendar) -> (Int, Int)? { { _, _ in (month, day) } }
    private static func nth(_ n: Int, _ weekday: Int, _ month: Int) -> (Int, Calendar) -> (Int, Int)? {
        { year, cal in (month, DesignCalendar.nth(n, weekday: weekday, month: month, year: year, calendar: cal)) }
    }
    private static func table(_ days: [Int: (Int, Int)]) -> (Int, Calendar) -> (Int, Int)? { { year, _ in days[year] } }

    /// In order of who wins when two fall on the same day. Canadian days come before the ones they share a date with.
    static let all: [Occasion] = [
        Occasion(id: "newyear", name: "New Year", design: "newyear", lead: 5, tail: 1, day: fixed(1, 1)),
        Occasion(id: "lunarnewyear", name: "Lunar New Year", design: "lunarnewyear", tail: 2, day: table(DesignCalendar.lunarNewYear)),
        Occasion(id: "diwali", name: "Diwali", design: "diwali", lead: 2, tail: 2, day: table(DesignCalendar.diwali)),
        Occasion(id: "valentines", name: "Valentine's Day", design: "valentines", day: fixed(2, 14)),
        Occasion(id: "familyday", name: "Family Day", design: "familyday", country: "Canada", day: nth(3, 2, 2)),
        Occasion(id: "presidentsday", name: "Presidents' Day", design: "independence", country: "United States", day: nth(3, 2, 2)),
        Occasion(id: "stpatricks", name: "St Patrick's Day", design: "stpatricks", day: fixed(3, 17)),
        Occasion(id: "easter", name: "Easter", design: "easter", tail: 1, day: { year, _ in let e = DesignCalendar.easter(year: year); return (e.month, e.day) }),
        Occasion(id: "earthday", name: "Earth Day", design: "earthday", day: fixed(4, 22)),
        Occasion(id: "cincodemayo", name: "Cinco de Mayo", design: "cincodemayo", day: fixed(5, 5)),
        Occasion(id: "mothersday", name: "Mother's Day", design: "mothersday", day: nth(2, 1, 5)),
        // The Monday before May 25.
        Occasion(id: "victoriaday", name: "Victoria Day", design: "victoriaday", country: "Canada", day: { year, cal in
            guard let d = cal.date(from: DateComponents(year: year, month: 5, day: 24)) else { return nil }
            return (5, 24 - (cal.component(.weekday, from: d) + 5) % 7)
        }),
        Occasion(id: "fathersday", name: "Father's Day", design: "fathersday", day: nth(3, 1, 6)),
        Occasion(id: "canadaday", name: "Canada Day", design: "canadaday", country: "Canada", day: fixed(7, 1)),
        Occasion(id: "independence", name: "Independence Day", design: "independence", country: "United States", day: fixed(7, 4)),
        Occasion(id: "labourday", name: "Labour Day", design: "labourday", day: nth(1, 2, 9)),
        Occasion(id: "thanksgiving", name: "Thanksgiving", design: "thanksgiving", country: "Canada", day: nth(2, 2, 10)),
        Occasion(id: "columbus", name: "Columbus Day", design: "columbus", country: "United States", day: nth(2, 2, 10)),
        Occasion(id: "halloween", name: "Halloween", design: "halloween", lead: 7, day: fixed(10, 31)),
        Occasion(id: "remembrance", name: "Remembrance Day", design: "remembrance", country: "Canada", day: fixed(11, 11)),
        Occasion(id: "veterans", name: "Veterans Day", design: "veterans", country: "United States", day: fixed(11, 11)),
        Occasion(id: "thanksgivingus", name: "Thanksgiving", design: "thanksgiving", country: "United States", day: nth(4, 5, 11)),
        Occasion(id: "blackfriday", name: "Black Friday", design: "blackfriday", lead: 0, day: { year, cal in
            (11, DesignCalendar.nth(4, weekday: 5, month: 11, year: year, calendar: cal) + 1)
        }),
        Occasion(id: "hanukkah", name: "Hanukkah", design: "hanukkah", lead: 1, tail: 7, day: table(DesignCalendar.hanukkah)),
        Occasion(id: "christmas", name: "Christmas", design: "christmas", lead: 24, day: fixed(12, 25)),
        Occasion(id: "boxingday", name: "Boxing Day", design: "christmas", country: "Canada", lead: 0, day: fixed(12, 26)),
    ]

    /// Switched off until ticked in Settings.
    static let startOff = ["hanukkah"]

    /// Today's day and the design it brings: your own days first, then the nearest holiday that is switched on, then the season.
    static func today(on date: Date, birthday: String, anniversary: String, off: Set<String>, calendar: Calendar = .current) -> (name: String, design: String) {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = c.year, let month = c.month, let day = c.day,
              let here = calendar.date(from: DateComponents(year: year, month: month, day: day)) else { return ("Winter", "winter") }
        let today = String(format: "%02d-%02d", month, day)
        if !birthday.isEmpty, today == birthday { return ("Birthday", "birthday") }
        if !anniversary.isEmpty, today == anniversary { return ("Anniversary", "anniversary") }
        var best: (wait: Int, occasion: Occasion)?
        for o in all where !off.contains(o.id) {
            for y in (year - 1)...(year + 1) {
                guard let d = o.day(y, calendar), let main = calendar.date(from: DateComponents(year: y, month: d.0, day: d.1)),
                      let wait = calendar.dateComponents([.day], from: here, to: main).day, (-o.tail...o.lead).contains(wait) else { continue }
                // The day itself wins, then a day still running on after its date, then the day that comes soonest.
                let score = wait >= 0 ? wait * 2 : 1
                if best == nil || score < best!.wait { best = (score, o) }
            }
        }
        if let best { return (best.occasion.name, best.occasion.design) }
        switch month {
        case 3...5: return ("Spring", "spring")
        case 6...8: return ("Summer", "summer")
        case 9...11: return ("Autumn", "autumn")
        default: return ("Winter", "winter")
        }
    }

    /// The next time a day comes round, as "Feb 15". Empty when its date is not known.
    static func next(_ o: Occasion, from date: Date = Date(), calendar: Calendar = .current) -> String {
        let year = calendar.component(.year, from: date)
        let start = calendar.startOfDay(for: date)
        for y in year...(year + 1) {
            guard let d = o.day(y, calendar), let main = calendar.date(from: DateComponents(year: y, month: d.0, day: d.1)), main >= start else { continue }
            return DesignCalendar.pretty(String(format: "%02d-%02d", d.0, d.1))
        }
        return ""
    }
}
