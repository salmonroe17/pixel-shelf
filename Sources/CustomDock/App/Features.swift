import AppKit

/// Parts that later milestones switch on. Kept apart so the coordinator stays small.
extension DockCoordinator {
    func setUpFeatures() {}

    func settingsChanged() {
        model.clearIcons()
    }

    func screensToUse() -> [NSScreen] {
        NSScreen.screens.first.map { [$0] } ?? []
    }

    func windowItems(for tile: Tile) -> [NSMenuItem] { [] }
}
