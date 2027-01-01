import SwiftUI

/// The General, Appearance and Advanced tabs.
extension SettingsView {
    var general: some View {
        Group {
            card("Dock") {
                row("Show dock") { toggle(s.visible) { v in set { $0.visible = v } } }
                line
                row("Show on") {
                    choice([("Main display", "main"), ("All displays", "all")], s.displays) { v in set { $0.displays = v } }
                }
                line
                row("Height from bottom", note: "How far the dock sits above the bottom of the screen.") {
                    HStack(spacing: 8) {
                        Slider(value: Binding(get: { s.bottomOffset }, set: { v in set { $0.bottomOffset = v.rounded() } }),
                               in: 0...Double(Tokens.Shelf.maxBottomOffset))
                            .frame(width: 180)
                        Text("\(Int(s.bottomOffset))").monospacedDigit().frame(width: 30, alignment: .trailing)
                    }
                }
                line
                row("Show Trash") { toggle(s.showTrash) { v in set { $0.showTrash = v } } }
                line
                row("Start when the Mac turns on", note: "Opens Pixel Shelf by itself each time you log in or restart.") { toggle(LoginItem.isOn) { v in actions.setLaunchAtLogin(v); ticker.bump() } }
            }
            card("Hiding") {
                row("Hide when not in use", note: "Touch the bottom edge of the screen to bring it back.") {
                    toggle(s.autoHide) { v in set { $0.autoHide = v } }
                }
                line
                row("Hide speed") {
                    choice(Tokens.Motion.hideSpeeds.map { ($0.name, $0.id) }, s.hideSpeed) { v in set { $0.hideSpeed = v } }
                }
                line
                row("Wait before hiding", note: "How long the pointer must be off the dock first.") {
                    choice(Tokens.Motion.hideWaitNames.map { ($0.name, $0.id) }, s.hideWait) { v in set { $0.hideWait = v } }
                }
                line
                row("Fade out while hiding") { toggle(s.fadeOnHide) { v in set { $0.fadeOnHide = v } } }
                line
                row("Show speed") {
                    choice(Tokens.Motion.hideSpeeds.map { ($0.name, $0.id) }, s.showSpeed) { v in set { $0.showSpeed = v } }
                }
                line
                row("Fade in while showing") { toggle(s.fadeOnShow) { v in set { $0.fadeOnShow = v } } }
            }
            card("Apple's Dock") {
                if AppleDockControl.hiddenByUs {
                    row("Apple's Dock is hidden", note: "Its old settings are saved in a backup.") {
                        Button("Bring It Back") { actions.restoreAppleDock(); ticker.bump() }
                    }
                } else {
                    row("Apple's Dock is showing",
                        note: "macOS only lets an app hide it, not remove it. Your current settings are backed up first, and one click brings it back.") {
                        Button("Hide Apple's Dock") { actions.hideAppleDock(); ticker.bump() }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
        }
    }

    var appearance: some View {
        Group {
            card("Icons") {
                row("Icon size") {
                    choice(sizeOptions.map { ("\(Int($0))", $0) }, nearest(s.iconSize, in: sizeOptions)) { v in set { $0.iconSize = v } }
                }
                line
                row("Pixelated icons") { toggle(s.pixelated) { v in set { $0.pixelated = v } } }
                if s.pixelated {
                    line
                    row("Pixel size", note: "How many pixels each icon is drawn with. Fewer is chunkier.") {
                        choice(Tokens.Icon.allowedGrids.map { ("\($0)", $0) }, s.pixelGrid) { v in set { $0.pixelGrid = v } }
                    }
                }
                line
                row("Black and white icons") { toggle(s.monochrome) { v in set { $0.monochrome = v } } }
                line
                row("Memory numbers", note: "A small figure under each open app, refreshed every \(Int(Tokens.Memory.refresh)) seconds.") {
                    toggle(s.showMemory) { v in set { $0.showMemory = v } }
                }
            }
            if s.showMemory {
                card("Number at the end of the shelf") {
                    row("Show", note: "Pixel Shelf is what this app uses. Whole Mac is what is in use out of what your Mac has, such as 18.2/32G.") {
                        choice(Tokens.Memory.ends.map { ($0.name, $0.id) }, s.memoryEnd) { v in set { $0.memoryEnd = v } }
                    }
                }
                card("Memory number colours") {
                    memoryColor("Kilobytes (K)", s.memoryColorK) { v in set { $0.memoryColorK = v } }
                    line
                    memoryColor("Megabytes (M)", s.memoryColorM) { v in set { $0.memoryColorM = v } }
                    line
                    memoryColor("Gigabytes (G)", s.memoryColorG) { v in set { $0.memoryColorG = v } }
                }
                if s.memoryEnd != "own" { caption("The whole Mac's number uses the first colour, the second from \(Int(Tokens.Memory.busy * 100))% in use and the third from \(Int(Tokens.Memory.full * 100))%.") }
            }
            card("Hover") {
                row("Show the name above the icon") { toggle(s.showLabels) { v in set { $0.showLabels = v } } }
                line
                row("Open folders on hover", note: "A folder opens when the pointer rests on it and shuts when it leaves. Off, a click opens and shuts it.") {
                    toggle(s.hoverFolders) { v in set { $0.hoverFolders = v } }
                }
                line
                row("Growth") {
                    choice([("Off", 1.0), ("Small", 1.35), ("Medium", 1.7), ("Large", 2.0)],
                           nearest(s.magnification, in: [1.0, 1.35, 1.7, 2.0])) { v in set { $0.magnification = v } }
                }
                line
                row("Motion", note: "Stepped keeps every pixel crisp but moves in jumps.") {
                    choice([("Smooth", "smooth"), ("Stepped", "stepped")], s.hoverStyle) { v in set { $0.hoverStyle = v } }
                }
            }
            card("Shelf design") {
                row("Change with the date", note: "Picks a design for the season, holidays and your own days. Today that is \(todaysDesign).") {
                    toggle(s.designMode == "auto") { v in set { $0.designMode = v ? "auto" : "manual" } }
                }
                line
                row("Birthday") { Button(DesignCalendar.pretty(s.birthday)) { actions.setDay("birthday") } }
                line
                row("Anniversary") { Button(DesignCalendar.pretty(s.anniversary)) { actions.setDay("anniversary") } }
            }
            card("Holidays") {
                block {
                    caption("Ticked days dress the shelf in the week before them, while Change with the date is on. Untick any you do not keep.")
                    LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)], alignment: .leading, spacing: 7) {
                        ForEach(Occasions.all, id: \.id) { o in holidayTick(o) }
                    }
                }
                line
                row("Name the day on the shelf", note: "A tiny mark at the left end of the shelf. Rest the pointer on it to read what day it is.") {
                    toggle(s.showDayMark) { v in set { $0.showDayMark = v } }
                }
            }
            card("Designs with effects") {
                row("Animated effects", note: "Each design below has a small scene that moves, such as falling snow. Off keeps the scenery and stops the motion.") {
                    toggle(s.effects) { v in set { $0.effects = v } }
                }
                line
                block {
                    caption(s.designMode == "auto" ? "Every design, as it looks on the dock. Click one to use it when Change with the date is off."
                            : "Every design, as it looks on the dock. Click one to choose it.")
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: Tokens.Settings.galleryGap), GridItem(.flexible())], spacing: Tokens.Settings.galleryGap) {
                        ForEach(Palette.designs.filter { Designs.named($0.id)?.effect.isEmpty == false }, id: \.id) { p in designTile(p) }
                    }
                }
            }
            card("Colours") {
                block {
                    FlowLayout(spacing: 8) {
                        ForEach(Palette.all + Palette.designs.filter { Designs.named($0.id)?.effect.isEmpty != false }, id: \.id) { p in swatch(p) }
                    }
                }
            }
        }
    }

    var advanced: some View {
        Group {
            card("Quitting") {
                row("Ask before Force Quit", note: "Off, Force Quit closes the app at once. Anything unsaved in it is lost.") {
                    toggle(s.confirmForceQuit) { v in set { $0.confirmForceQuit = v } }
                }
            }
            windowsCard
        }
    }

    private var windowsCard: some View {
        card("Windows and badges") {
            row("Window previews on hover", note: !s.windowPreviews ? "Needs Screen Recording. An explanation shows first."
                : Permissions.screenRecording ? "Screen Recording is allowed."
                : "Waiting for Screen Recording in System Settings, Privacy and Security. Pixel Shelf may need a restart after you allow it.") {
                toggle(s.windowPreviews) { v in actions.setPreviews(v); ticker.bump() }
            }
            line
            row("Notification badges", note: !s.badges ? "Needs Accessibility. An explanation shows first."
                : Permissions.accessibility ? "Accessibility is allowed. Right-click menus also list each app's windows."
                : "Waiting for Accessibility in System Settings, Privacy and Security.") {
                toggle(s.badges) { v in actions.setBadges(v); ticker.bump() }
            }
            line
            row("Badge style", note: "A number, or only a red dot. A folder shows the total for the apps inside it.") {
                choice(Tokens.Badge.styles.map { ($0.name, $0.id) }, s.badgeStyle) { v in set { $0.badgeStyle = v } }
            }
        }
    }

    private func memoryColor(_ label: String, _ selected: String, _ onSelect: @escaping (String) -> Void) -> some View {
        block {
            Text(label)
            colorCircles(selected: selected, onSelect: onSelect)
        }
    }

    private var sizeOptions: [Double] {
        let step = Double(s.pixelGrid) / 2
        return stride(from: step, through: 96, by: step).filter { $0 >= 24 }
    }

    private var todaysDesign: String {
        Occasions.today(on: Date(), birthday: s.birthday, anniversary: s.anniversary, off: Set(s.holidaysOff)).name
    }

    /// One holiday with its tick, its country where it has one, and when it next comes.
    private func holidayTick(_ o: Occasion) -> some View {
        let on = !s.holidaysOff.contains(o.id)
        let when = [o.country, Occasions.next(o)].filter { !$0.isEmpty }.joined(separator: ", ")
        return Toggle(isOn: Binding(get: { on }, set: { v in
            set { $0.holidaysOff = v ? $0.holidaysOff.filter { $0 != o.id } : $0.holidaysOff + [o.id] }
        })) {
            HStack(spacing: 5) {
                Text(o.name)
                Text(when).font(.system(size: 11)).foregroundStyle(.secondary)
            }
            .lineLimit(1)
        }
        .toggleStyle(.checkbox)
    }

    /// One design in the gallery: a small moving picture of the dock wearing it.
    private func designTile(_ p: Palette) -> some View {
        let selected = s.shelfStyle == p.id
        let size = Tokens.Settings.gallerySize, k = Tokens.Settings.galleryScale
        return Button { set { $0.shelfStyle = p.id } } label: {
            VStack(spacing: 4) {
                DesignPicture(style: p.id, effect: Designs.named(p.id)?.effect ?? "", moving: s.effects && !model.reduceMotion,
                              dark: scheme == .dark, model: model, panel: ticker.preview)
                    .frame(width: size.width, height: size.height)
                    .scaleEffect(k)
                    .frame(width: size.width * k, height: size.height * k)
                    .background(Color(nsColor: .underPageBackgroundColor))
                    .clipShape(RoundedRectangle(cornerRadius: 7))
                    .padding(3)
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color.accentColor, lineWidth: selected ? 2 : 0))
                Text(p.name).font(.system(size: 11, weight: selected ? .semibold : .regular)).foregroundStyle(selected ? .primary : .secondary).lineLimit(1)
            }
        }
        .buttonStyle(.plain)
        .help(p.name)
        .accessibilityLabel(p.name)
    }

    private func swatch(_ p: Palette, named: Bool = false) -> some View {
        let c = ShelfColors.resolve(style: p.id, dark: scheme == .dark)
        let selected = s.shelfStyle == p.id
        return Button { set { $0.shelfStyle = p.id } } label: {
            VStack(spacing: 3) {
                VStack(spacing: 0) {
                    Rectangle().fill(c.top.color).frame(height: 14)
                    Rectangle().fill(c.lip.color).frame(height: 3)
                    Rectangle().fill(c.front.color).frame(height: 9)
                }
                .frame(width: named ? 78 : 44)
                .clipShape(RoundedRectangle(cornerRadius: 5))
                .padding(3)
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color.accentColor, lineWidth: selected ? 2 : 0))
                if named { Text(p.name).font(.system(size: 10)).foregroundStyle(.secondary).lineLimit(1).frame(width: 84) }
            }
        }
        .buttonStyle(.plain)
        .help(p.name)
        .accessibilityLabel(p.name)
    }
}
