# Pixel Shelf

Native macOS app that replaces the Dock, for Dez's personal use. Work only inside this folder.

The app is called Pixel Shelf (renamed from Custom Dock on 31 Dec 2026). Only the name people see changed: the source folder, the program name `CustomDock`, the bundle id `local.customdock`, the `CustomDock` support folder and `CUSTOMDOCK_HOME` keep the old name so nothing saved is lost.

## Stack

- Swift, with AppKit for the window and SwiftUI for the contents
- Menu bar agent app with no Dock icon of its own
- Public APIs only. Ask before using a private API or adding a dependency.

## Safety rules

- Do not change Apple's Dock settings in M1. Run alongside it.
- Before any later change to com.apple.dock, back up the current settings and write a tested restore script.
- Never disable SIP or kill system processes other than restarting the Dock.
- Request Accessibility or Screen Recording only when a feature needs it, and explain why first.

## Design

- Put all sizes, spacing, colours, radii and animation values in one tokens file
- Support light mode, dark mode and Reduce Motion

## Working style

- Keep files small, with system code separate from UI
- Build and run after each step, and fix errors before moving on
- Commit after each working step
- Never use em dashes in docs or UI copy

## Architecture and build commands

Design, decisions and build plan: docs/dock-design.md. Hand-test list: docs/test-checklist.md.

Where things live in `Sources/CustomDock`:

- `Tokens.swift`: every size, spacing, colour rule and animation value
- `System/`: no UI. Config file, Apple Dock reader, running apps, pixel icon maker, memory, Trash, permissions, Apple Dock backup and restore
- `UI/`: the dock window, drawing, popups, menus, settings window
- `App/`: `DockCoordinator` ties it together, `Features.swift` holds the M3 to M6 parts
- `Generated/PixelTypeData.swift`: Gummy font and palettes copied from Pixel Type by `scripts/import-pixel-type.sh`. Never edit by hand
- `Debug/`: self-checks and test pictures

Commands:

- Build and restart the dock: `scripts/run.sh` (add `debug` for a debug build)
- Check: `scripts/check.sh`. Runs the self-checks in a throwaway folder and draws test pictures into `build/check/`
- Live state: `kill -USR1 $(pgrep -x CustomDock)` writes pictures and `state.txt` to `~/Library/Application Support/CustomDock/debug/`. `kill -USR2` reloads the config
- Restore Apple's Dock: `scripts/restore-apple-dock.sh`

After each change: run `scripts/check.sh`, look at the pictures, run `scripts/run.sh`, commit, and update the step's status in docs/dock-design.md. For a change a person would notice, add a version at the top of `System/Versions.swift` (a few words per note) and put the same number in `Resources/Info.plist`.

Things that bite:

- Full Xcode is not installed. Builds need `swift build --build-system native` (the scripts do this), and SwiftUI's `@State`, `@Observable` and `#Preview` do not compile. Use `ObservableObject`
- Designs with moving scenes: colours in `System/Designs.swift`, holidays and their dates in `System/Occasions.swift`, pictures in `UI/EffectArt.swift`, clock and helpers in `UI/EffectView.swift`, trees and plants in `UI/EffectScenery.swift`, scenes in `UI/EffectSeasons.swift` and `UI/EffectHolidays.swift` and `UI/EffectMoreDays.swift`, shared moving extras in `UI/EffectFlair.swift`. `--time <seconds>` on a snapshot freezes a scene at that moment. Each scene draws four passes (still and moving, behind and in front of the icons). A new design also needs a line in the `scripts/check.sh` loop and icon colours in `System/SeasonColors.swift`. Effects run on their own 12 frames a second clock (`EffectClock`), the one allowed timer for motion, and every position is worked out from the time alone
- All motion runs from one display link in `UI/DockPanelController.swift` (`tick`). Add new motion there, not with timers
- Settings edits a draft `ConfigStore` (`draft` in `DockCoordinator`) and reaches the real one only on Apply. Settings code must never write to `store` directly
- The settings window uses the system's controls. `Text(label).fixedSize()` in `SettingsView.row` crashed every tab at launch (bad copy of a Toggle), so after any settings change run `scripts/check.sh`, which opens each tab
- An exception during startup is swallowed silently and leaves a half-started dock. If the state dump stops working, suspect that
- Each rebuild changes the app's signature, so macOS forgets its Accessibility and Screen Recording grants
- The user's config is `~/Library/Application Support/CustomDock/config.json`. Tests must set `CUSTOMDOCK_HOME` so they never touch it
- `System/AppleDockControl.swift` is the only code allowed to write com.apple.dock. Keep its key list in step with the restore script
