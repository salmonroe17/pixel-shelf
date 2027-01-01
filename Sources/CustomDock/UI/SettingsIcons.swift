import SwiftUI

/// The Icons tab: one look for every app, a look for several ticked icons at once, and a look or replacement picture for any single one.
extension SettingsView {
    var icons: some View {
        Group {
            card("Match the shelf") {
                row("Icons take the shelf's colours", note: "Every icon changes with the season or holiday the shelf is wearing. One colour is calm, Mix alternates two or three.") {
                    choice(SeasonColors.modes.map { ($0.name, $0.id) }, s.iconSeason) { v in set { $0.iconSeason = v } }
                }
            }
            if s.iconSeason != "off" {
                caption("While this is on, the shelf picks the colours below. Yours are kept for when it is off. To leave one app as it is, give it the Original style.")
            }
            card("All apps") {
                block {
                    Text("Style")
                    choice(Tokens.Icon.styleNames.map { ($0.name, $0.id) }, s.iconStyle) { v in set { $0.iconStyle = v } }
                }
                if s.iconStyle != "original", s.iconSeason == "off" {
                    line
                    block {
                        Text("Colour")
                        colorRow(selected: s.iconColor, noneTitle: "Automatic") { v in set { $0.iconColor = v ?? "auto" } }
                        caption("Automatic takes each app's own main colour.")
                    }
                }
            }
            card("Several at once") {
                row(ticker.picked.isEmpty ? "Tick icons below to style them together" : (ticker.picked.count == 1 ? "1 icon ticked" : "\(ticker.picked.count) icons ticked")) {
                    HStack(spacing: 8) {
                        Button("Tick All") { ticker.picked = Set(iconPaths) }
                        Button("Untick All") { ticker.picked = [] }.disabled(ticker.picked.isEmpty)
                    }
                }
                if !ticker.picked.isEmpty {
                    line
                    block {
                        Text("Style")
                        choice([("As all", "same")] + Tokens.Icon.styleNames.map { ($0.id == "badge" ? "Both" : $0.name, $0.id) }, pickedStyle) { v in
                            batch { $0.style = v == "same" ? nil : v }
                        }
                    }
                    line
                    block {
                        Text("Colour")
                        colorRow(selected: pickedColor, noneTitle: "Same as all") { v in batch { $0.color = v } }
                        caption("As all follows the style at the top. Both is the letters with the icon above them.")
                    }
                }
            }
            card("Each icon") {
                ForEach(Array(iconPaths.enumerated()), id: \.element) { i, path in
                    if i > 0 { line }
                    iconRow(path)
                }
            }
        }
    }

    /// Makes one change to every ticked icon.
    private func batch(_ change: @escaping (inout IconStyle) -> Void) {
        for name in Set(ticker.picked.map { DockModel.displayName($0) }) { actions.editIcon(name, change) }
    }

    /// The style the ticked icons share, or "mixed" when they differ.
    private var pickedStyle: String {
        let styles = Set(ticker.picked.map { store.config.icons[DockModel.displayName($0)]?.style ?? "same" })
        return styles.count == 1 ? styles.first! : "mixed"
    }

    private var pickedColor: String? {
        let colors = Set(ticker.picked.map { store.config.icons[DockModel.displayName($0)]?.color ?? "" })
        return colors.count == 1 ? (colors.first! == "" ? nil : colors.first!) : "mixed"
    }

    private func iconRow(_ path: String) -> some View {
        let name = DockModel.displayName(path)
        let isApp = path.hasSuffix(".app")
        let open = ticker.editing == path
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Toggle("", isOn: Binding(get: { ticker.picked.contains(path) }, set: { on in
                    if on { ticker.picked.insert(path) } else { ticker.picked.remove(path) }
                }))
                .toggleStyle(.checkbox).labelsHidden()
                .accessibilityLabel("Tick \(name)")
                iconImage(path, size: 32)
                Text(name).lineLimit(1)
                Spacer(minLength: 8)
                if model.replacementURL(for: path) != nil {
                    Button("Reset") { actions.resetIcon(path) }.help("Go back to its own icon")
                }
                Button("Replace") { actions.chooseIcon(path) }.help("Use your own PNG")
                Button(open ? "Done" : "Style") { ticker.editing = open ? nil : path }
            }
            if open { styleEditor(name, app: isApp) }
        }
        .padding(.horizontal, Tokens.Settings.rowPadX)
        .padding(.vertical, Tokens.Settings.rowPadY)
    }

    /// Style, colour and letters for one app. "Same as all" hands the choice back to the setting above.
    private func styleEditor(_ name: String, app: Bool) -> some View {
        let own = store.config.icons[name]
        let style = model.style(named: name, app: app)
        // A folder or file has no "all apps" setting to follow, so its first choice is simply its own icon.
        let first = app ? "Same as all" : "Own icon"
        let names = Tokens.Icon.styleNames.filter { app || $0.id != "original" }
        return VStack(alignment: .leading, spacing: 10) {
            choice([(first, String?.none)] + names.map { ($0.name, Optional($0.id)) }, own?.style) { v in
                actions.editIcon(name) { $0.style = v }
            }
            if style.style != "original" {
                colorRow(selected: own?.color, noneTitle: "Same as all") { v in actions.editIcon(name) { $0.color = v } }
            }
            if style.style == "letters" || style.style == "badge" {
                Button("Letters: \(style.text)") { actions.setLetters(name) }
            }
        }
        .padding(.leading, 70)
    }

    private var iconPaths: [String] {
        var paths: [String] = []
        for item in store.config.items {
            if let path = item.path { paths.append(path) }
            paths += item.apps ?? []
        }
        return paths + store.config.folders.map(\.expandedPath)
    }
}
