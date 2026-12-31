# Custom Dock

Native macOS app that replaces the Dock, for Dez's personal use. Work only inside this folder.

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

Fill this in once the plan is approved. The design, open questions and build plan are in docs/dock-design.md.
