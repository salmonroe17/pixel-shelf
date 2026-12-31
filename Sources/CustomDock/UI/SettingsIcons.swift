import SwiftUI

/// The Icons tab: one look for every app, and a look or replacement picture for any single one.
extension SettingsView {
    var icons: some View {
        Group {
            card("All apps") {
                block {
                    Text("Style")
                    choice(Tokens.Icon.styleNames.map { ($0.name, $0.id) }, s.iconStyle) { v in set { $0.iconStyle = v } }
                }
                if s.iconStyle != "original" {
                    line
                    block {
                        Text("Colour")
                        colorRow(selected: s.iconColor, noneTitle: "Automatic") { v in set { $0.iconColor = v ?? "auto" } }
                        caption("Automatic takes each app's own main colour.")
                    }
                }
            }
            card("Each app") {
                ForEach(Array(iconPaths.enumerated()), id: \.element) { i, path in
                    if i > 0 { line }
                    iconRow(path)
                }
            }
        }
    }

    private func iconRow(_ path: String) -> some View {
        let name = DockModel.displayName(path)
        let isApp = path.hasSuffix(".app")
        let open = ticker.editing == path
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                iconImage(path, size: 32)
                Text(name).lineLimit(1)
                Spacer(minLength: 8)
                if model.replacementURL(for: path) != nil {
                    Button("Reset") { actions.resetIcon(path) }.help("Go back to the app's own icon")
                }
                Button("Replace") { actions.chooseIcon(path) }.help("Use your own PNG")
                if isApp {
                    Button(open ? "Done" : "Style") { ticker.editing = open ? nil : path }
                }
            }
            if isApp, open { styleEditor(name) }
        }
        .padding(.horizontal, Tokens.Settings.rowPadX)
        .padding(.vertical, Tokens.Settings.rowPadY)
    }

    /// Style, colour and letters for one app. "Same as all" hands the choice back to the setting above.
    private func styleEditor(_ name: String) -> some View {
        let own = store.config.icons[name]
        let style = model.style(named: name)
        return VStack(alignment: .leading, spacing: 10) {
            choice([("Same as all", String?.none)] + Tokens.Icon.styleNames.map { ($0.name, Optional($0.id)) }, own?.style) { v in
                actions.editIcon(name) { $0.style = v }
            }
            if style.style != "original" {
                colorRow(selected: own?.color, noneTitle: "Same as all") { v in actions.editIcon(name) { $0.color = v } }
            }
            if style.style == "letters" || style.style == "badge" {
                Button("Letters: \(style.text)") { actions.setLetters(name) }
            }
        }
        .padding(.leading, 42)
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
