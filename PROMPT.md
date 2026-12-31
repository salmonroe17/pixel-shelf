# Kickoff

Build a custom macOS dock. Follow the rules in CLAUDE.md.

My twist (what it does that Apple's Dock doesn't): a pixel art dock. Pixelated icons standing on a pixelated 3D shelf, with a settings window and an optional tiny memory number under each icon. Details and open questions are in docs/dock-design.md.

## Before writing code

1. If "My twist" is blank, ask me about it.
2. Check my macOS version, chip, and whether full Xcode is installed.
3. Look at https://github.com/josejuanqm/docky as a reference. Tell me its licence and whether forking it beats starting fresh. Do not copy its code without my approval.
4. Show me a short plan and wait for my approval.

## Milestone 1 (build only this first)

- Floating bar at the bottom centre of the main display, visible on all Spaces
- Never steals focus from the active app
- Pinned apps loaded from an editable JSON config
- Running apps shown with an indicator, updating live
- Click to launch or activate an app
- Hover magnification at a smooth frame rate
- Menu bar item with Reload Config and Quit

Stop after M1 and give me a checklist to test by hand.

## Later milestones (do not build yet)

- M2: drag to reorder, right-click menus, Trash, folders
- M3: multiple displays, auto-hide, full-screen behaviour
- M4: window previews, notification badges, my twist if it is not already in M1
