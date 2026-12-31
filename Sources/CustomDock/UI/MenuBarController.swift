import AppKit

/// The menu bar item: the dock's own memory use, Reload Config and Quit.
final class MenuBarController: NSObject, NSMenuDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let memoryItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    var onReload: () -> Void = {}
    var onSettings: (() -> Void)?

    override init() {
        super.init()
        item.button?.image = Phosphor.squaresFour.image(size: 18)
            ?? NSImage(systemSymbolName: "dock.rectangle", accessibilityDescription: "Custom Dock")
        item.button?.toolTip = "Custom Dock"
        rebuild()
    }

    func rebuild() {
        let menu = NSMenu()
        menu.delegate = self
        // An item can only live in one menu, so take it out of the old one first.
        memoryItem.menu?.removeItem(memoryItem)
        memoryItem.isEnabled = false
        menu.addItem(memoryItem)
        menu.addItem(.separator())
        if onSettings != nil {
            menu.addItem(make("Settings", #selector(settings), ",", .gear))
        }
        menu.addItem(make("Reload Config", #selector(reload), "r", .reload))
        menu.addItem(.separator())
        menu.addItem(make("Quit", #selector(quit), "q", .power))
        item.menu = menu
    }

    private func make(_ title: String, _ action: Selector, _ key: String, _ icon: Phosphor) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        item.image = icon.image(size: 15)
        return item
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        memoryItem.title = "Custom Dock: " + DockModel.short(MemoryReader.ownFootprint())
    }

    @objc private func reload() { onReload() }
    @objc private func settings() { onSettings?() }
    @objc private func quit() { NSApp.terminate(nil) }
}
