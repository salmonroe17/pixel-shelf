# Custom Dock design

**Status:** 31 Dec 2026. Planning, no code written. 10 questions open.

## Summary

A personal replacement for Apple's Dock with a pixel art look. The bar is a pixelated shelf seen slightly from above, shaped like a trapezoid, and the app icons stand on it. Every icon is a pixelated version of the real one. It does what a normal Dock does: running dots, click to launch, right-click menus, folders, and a Trash on the right. It has a real settings window, and one setting shows each app's memory use as a tiny number under its icon.

Fixed facts: macOS 27.2.1, Apple M1 Pro, Swift 6.4.2, no full Xcode (Swift Package Manager is enough). Written fresh, not forked from docky, because docky is GPL-3.0 and uses private APIs.

## Open questions

| # | Question | My pick | Why, and what it costs |
|---|---|---|---|
| Q1 | How are the pixel icons made? | **Automatic: the dock pixelates each app's real icon itself, and you can drop in your own pixel art file to replace any single icon** | Free, instant, and works for every app including ones you install later. AI-drawn icons for your current apps can come later as replacements. Each would cost money and I would quote it first |
| Q2 | How chunky are the pixels? | **Icons drawn on a 32 by 32 grid, adjustable in settings (16, 24, 32, 48)** | At 32 most logos stay recognisable. At 16 they look more retro but several become blobs. This is a guess that only looking at it can settle |
| Q3 | What does the shelf look like? | **A dark slate slab with a lighter top face and a thick front edge, drawn in code. Narrower at the back, wider at the front. Light and dark versions** | Drawn in code means it stretches to any number of icons and every measurement lives in the tokens file. More shelf styles (wood, stone, neon) can be added in settings later |
| Q4 | What happens when you hover an icon? | **It grows as on Apple's Dock, but in whole pixel steps so the art stays crisp, and it hops up slightly off the shelf** | Smooth scaling blurs or shimmers pixel art. Stepped growth can look jumpy. A guess, and I would put a "smooth" option in settings so you can compare |
| Q5 | What counts in the memory number? | **The app plus the helper processes it started, shown like "1.2G", refreshed every 5 seconds, off by default** | Chrome and Slack are mostly helpers, so the app alone would look far too low. A few Apple apps whose helpers are started by the system will read lower than Activity Monitor. Fixing that needs a private API |
| Q6 | What does "folders" mean? | **Both kinds: app groups you make yourself (like a phone folder), and real Finder folders such as Downloads. App groups first** | You said you want to put these icons in folders, which is the app group kind. Opening one shows a small pixel panel of its apps above the shelf |
| Q7 | Is there a real settings window? | **Yes, opened from the menu bar item. It edits the same JSON file, so hand editing still works** | Covers icon size, hover growth, pixel size, shelf style, memory number, icon replacements, and launch at login |
| Q8 | Build order | **M1 as in PROMPT.md but already with the pixel shelf and pixel icons. M2: right-click, Trash, folders, drag to reorder. M3: settings window, memory number, icon replacements. M4: multiple displays, auto-hide, full screen. M5: window previews, badges** | The look comes first because it shapes everything else. Settings comes after folders because you asked for folders "really". Until M3, options are changed in the JSON file |
| Q9 | What happens to Apple's Dock? | **Leave it alone through M2. After that I offer to set it to auto-hide, with a backup and a tested restore script first** | macOS does not let an app remove Apple's Dock, only hide it. Two docks on screen during M1 and M2 is the cost |
| Q10 | Menu bar icon | **One Phosphor icon file bundled in the app** | Matches your icon rule. It is a file, not a package dependency |

## Decided

| # | Decision | Date |
|---|---|---|
| D1 | Start fresh, do not fork docky. Copy no code from it | 31 Dec 2026 |
| D2 | Build with Swift Package Manager, since full Xcode is not installed | 31 Dec 2026 |

## The plan

### M1: the pixel shelf (not started)

1. **Project skeleton.** Swift package, menu bar agent with no Dock icon, script that wraps it into a `.app`, tokens file. Done when: it builds and launches showing only a menu bar item.
2. **Dock window.** Non-activating panel at the bottom centre of the main display, on all Spaces. Done when: clicking it never takes focus from the active app.
3. **Shelf.** The trapezoid slab drawn on a pixel grid from tokens. Done when: it looks right in light and dark mode and resizes with the icon count.
4. **Config.** Pinned apps from `~/Library/Application Support/CustomDock/config.json`. The first run copies the app list from Apple's Dock (read only). Done when: editing the file and choosing Reload Config changes the dock.
5. **Pixel icons.** Each app icon shrunk to the pixel grid and drawn with hard edges, cached. A file in an `icons` folder named after the app replaces it. Done when: all your current apps show as pixel icons.
6. **Running apps.** Live dot under running apps. Running apps that are not pinned appear after the pinned ones. Done when: opening and quitting an app updates the dock within a second.
7. **Click.** Launch or activate. Done when: it behaves like Apple's Dock for both cases.
8. **Hover.** Per Q4, with Reduce Motion turning it off. Done when: it holds the display's frame rate.
9. **Menu bar item.** Reload Config and Quit. Done when: both work.
10. **Wrap up.** Fill in CLAUDE.md, hand you a test checklist, stop.

### M2: regular Dock behaviour (not started)

- Right-click menu: Open, Quit, Hide, Show in Finder, Keep in Dock, Remove from Dock, Open at Login.
- Trash on the right: click opens it, drop files on it, Empty Trash. Emptying goes through Finder, which asks for Automation permission once.
- Folders per Q6.
- Drag to reorder, drag an app in to pin it, drag out to remove.
- Dividers between apps, folders and Trash, as in your current Dock.

### M3: settings and memory (not started)

- Settings window per Q7.
- Memory number per Q5.
- Icon replacement picker in settings.

### M4 and M5 (not started)

- M4: multiple displays, auto-hide, full-screen behaviour, the Apple Dock step from Q9.
- M5: window previews and notification badges. Both need Accessibility or Screen Recording permission, which I will explain and ask about before starting.

## Not doing

- **Forking docky.** GPL-3.0 licence, private APIs, needs full Xcode, far bigger than needed.
- **An app's own Dock menu items** (for example Spotify's play controls in its right-click menu). macOS offers no public way to read them.
- **A list of an app's windows in the right-click menu before M5.** It needs Accessibility permission, so it waits for the milestone that asks for it.
- **Hand-drawn or AI icons as the default.** They would cover only today's apps and leave new ones unstyled. They stay possible as replacements (Q1).
