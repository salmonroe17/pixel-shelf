import Foundation

/// One version of Pixel Shelf and what was new in it, in as few words as possible.
struct Version {
    var number: String, date: String
    var notes: [String]
}

/// The version log, newest first. Add a version at the top with every change that a person would notice.
enum Versions {
    static var current: String { all[0].number }

    static let all: [Version] = [
        Version(number: "1.15", date: "1 Jan 2027", notes: ["Icons match the season's colours"]),
        Version(number: "1.14", date: "1 Jan 2027", notes: [
            "Whole Mac memory as a fraction", "Choose which number ends the shelf",
        ]),
        Version(number: "1.13", date: "31 Dec 2026", notes: [
            "Apps in a folder get the full right-click menu", "Quit apps from the folder's menu", "Switch to skip the Force Quit warning", "Warnings show a real icon",
        ]),
        Version(number: "1.12", date: "31 Dec 2026", notes: [
            "Style several icons at once", "Letter styles for Downloads and other folders", "Six looks for app folders", "This version log",
        ]),
        Version(number: "1.11", date: "31 Dec 2026", notes: [
            "Tick holidays on and off", "Ten more days, eight new scenes", "A mark on the shelf names the day", "Dolphins, geese, kite, ribbons",
        ]),
        Version(number: "1.10", date: "31 Dec 2026", notes: ["Moving stars", "Walking snowman", "Dragon", "Crashing surf"]),
        Version(number: "1.9", date: "31 Dec 2026", notes: ["Red dot or number badges", "Badges on folders", "Folders open on hover"]),
        Version(number: "1.8", date: "31 Dec 2026", notes: ["Steadier hide and show", "Reorder folders", "Moving gallery of designs"]),
        Version(number: "1.7", date: "31 Dec 2026", notes: ["Detailed season scenes", "Nativity Christmas", "Nine more holidays"]),
        Version(number: "1.6", date: "31 Dec 2026", notes: [
            "Named Pixel Shelf", "Seasonal designs with motion", "Fades", "Force Quit", "Live preview in Settings", "Auto Arrange",
        ]),
        Version(number: "1.5", date: "31 Dec 2026", notes: ["Smoother hover", "Separate hide and show speeds", "Apply and Discard"]),
        Version(number: "1.4", date: "31 Dec 2026", notes: ["Tabbed Settings", "Drag apps into folders", "Hide speed", "Memory colours"]),
        Version(number: "1.3", date: "31 Dec 2026", notes: ["Quick settings in the menu bar", "Smooth motion", "Folder drawer", "Icon styles"]),
        Version(number: "1.2", date: "31 Dec 2026", notes: [
            "Settings window", "Memory numbers", "Your own icons", "All displays", "Auto-hide", "Hide Apple's Dock",
        ]),
        Version(number: "1.1", date: "31 Dec 2026", notes: ["Right-click menus", "Trash", "Folders", "Drag to reorder", "Drop files on apps"]),
        Version(number: "1.0", date: "31 Dec 2026", notes: ["Pixel shelf", "Pixel icons", "Running dots", "Hover growth", "Menu bar item"]),
    ]
}
