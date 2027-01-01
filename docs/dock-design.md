# Pixel Shelf design

**Status:** 31 Dec 2026. M1 to M18 are built. 0 questions open. Pointer actions, the feel of the motion and the two permission features still need a hand test, see test-checklist.md.

## Summary

A personal replacement for Apple's Dock with a pixel art look. The bar is a pixelated shelf seen slightly from above, shaped like a trapezoid, and the app icons stand on it. Every icon is a pixelated version of the real one. It does what a normal Dock does: running dots, click to launch, right-click menus, folders, and a Trash on the right. It has a real settings window, and one setting shows each app's memory use as a tiny number under its icon.

Fixed facts: macOS 27.2.1, Apple M1 Pro, Swift 6.4.2, no full Xcode (Swift Package Manager is enough). Written fresh, not forked from docky, because docky is GPL-3.0 and uses private APIs.

## Open questions

None.

## Decided

| # | Decision | Date |
|---|---|---|
| D1 | Start fresh, do not fork docky. Copy no code from it | 31 Dec 2026 |
| D2 | Build with Swift Package Manager, since full Xcode is not installed | 31 Dec 2026 |
| Q1 | How are the pixel icons made? **Automatic: the dock pixelates each app's real icon itself, and you can drop in your own pixel art file to replace any single icon** | 31 Dec 2026 |
| Q2 | How chunky are the pixels? **Icons drawn on a 32 by 32 grid, adjustable in settings (16, 24, 32, 48)** | 31 Dec 2026 |
| Q3 | What does the shelf look like? **A dark slate slab with a lighter top face and a thick front edge, drawn in code. Narrower at the back, wider at the front. Light and dark versions** | 31 Dec 2026 |
| Q4 | What happens when you hover an icon? **It grows as on Apple's Dock, but in whole pixel steps so the art stays crisp, and it hops up slightly off the shelf** | 31 Dec 2026 |
| Q5 | What counts in the memory number? **The app plus the helper processes it started, shown like "1.2G", refreshed every 5 seconds, off by default** | 31 Dec 2026 |
| Q6 | What does "folders" mean? **Both kinds: app groups you make yourself (like a phone folder), and real Finder folders such as Downloads. App groups first** | 31 Dec 2026 |
| Q7 | Is there a real settings window? **Yes, opened from the menu bar item. It edits the same JSON file, so hand editing still works** | 31 Dec 2026 |
| Q8 | Build order **M1 as in PROMPT.md but already with the pixel shelf and pixel icons. M2: right-click, Trash, folders, drag to reorder. M3: settings window, memory number, icon replacements. M4: multiple displays, auto-hide, full screen. M5: window previews, badges** | 31 Dec 2026 |
| Q9 | What happens to Apple's Dock? **Leave it alone through M2. After that I offer to set it to auto-hide, with a backup and a tested restore script first** | 31 Dec 2026 |
| Q10 | Menu bar icon **One Phosphor icon file bundled in the app** | 31 Dec 2026 |
| D3 | Pixel assets from the Pixel Type library may be used in the dock | 31 Dec 2026 |
| Q11 | Where does the dock show its own memory use? **A line in the menu bar item's menu from M1. When the memory numbers setting is on, the same number also sits as a tiny figure on the right end of the shelf** | 31 Dec 2026 |
| D4 | Build M1 to M5 in one run, without stopping after M1 | 31 Dec 2026 |
| D5 | Hover in whole pixel steps felt janky. **Smooth motion is the default everywhere.** Stepped hover stays as a choice in Settings. This replaces the default in Q4 | 31 Dec 2026 |
| D6 | A folder is one tile with its own icon. Clicking it opens a drawer that rises from the dock, with a dot and the memory number on apps that are open | 31 Dec 2026 |
| D7 | The menu bar item holds quick toggles. The settings window is pixel themed throughout | 31 Dec 2026 |
| D9 | The settings window is plain, not pixel themed: tabs along the top and the system's own switches, sliders and buttons. This replaces the settings half of D7. The dock itself keeps its look | 31 Dec 2026 |
| D10 | Settings no longer changes the dock as you click. It edits a draft, and Apply or Discard decides. Apple's Dock, start at login, permission requests and icon picture files still act at once, because they are not part of the saved config | 31 Dec 2026 |
| D11 | The app is called Pixel Shelf. Only the name people see changed. The program, bundle id and support folder keep the CustomDock name so saved settings carry over | 31 Dec 2026 |
| D12 | Designs with moving scenes are drawn in four extra layers (still scenery and moving parts, each behind the icons and in front), with the moving ones on their own 12 frames a second clock. The dock itself is not redrawn for them. Running an effect costs about 5 to 8% of one processor core, and nothing while the dock is hidden or effects are off | 31 Dec 2026 |
| D13 | Auto hide has no built in wait. The dock starts to hide the moment the pointer leaves it. A Wait before hiding setting (None, Short, Long) brings a pause back | 31 Dec 2026 |
| D14 | Auto Arrange sorts by the category each app declares about itself, with a short list of well known names first. It needs no network and no permission. A folder is only suggested for two or more apps | 31 Dec 2026 |
| D15 | Scenes are built from scenery: trees and plants stand behind the icons at the back edge of the shelf, small things stand at the front edge in the gaps between icons, and two little scenes sit at the ends. Christmas is the nativity, with no Santa. Halloween has pumpkins, bats and a moon, and nothing frightening | 31 Dec 2026 |
| D16 | Holidays that move with the moon (Lunar New Year, Diwali) come from a short table of dates written from memory, to 2032 and 2030. They should be checked against a calendar. Hanukkah is picked by hand only, because Christmas holds 1 to 26 December | 31 Dec 2026 |
| D17 | Holidays are a list (`System/Occasions.swift`), each with a tick in Settings. A day shows for the week before it. Where two are in reach the day itself wins, then the nearest. Canadian days are listed before the American ones that share their date. Hanukkah has a date table now and starts unticked. This replaces the Hanukkah part of D16 | 31 Dec 2026 |
| D8 | Icons can be restyled without drawing anything: tinted, two letters, or two letters with a small icon, in an automatic or chosen colour, for all apps or one | 31 Dec 2026 |

## Shared assets from Pixel Type

Pixel Type is the pixel typography animation library at `~/Documents/Abandoned games/pixel-type`. The dock takes a copy of what it uses, converted into its own resource files, so it never depends on that folder being there. Pixel Type itself is not changed.

| From Pixel Type | Used in the dock for | Milestone |
|---|---|---|
| Colour palettes (`src/palettes.js`, 24 of them) | The shelf colours. `slate` is the default from Q3. The others become the shelf styles in settings | M1 for slate, M3 for the rest |
| Gummy font (`src/fonts/gummy.js`, upper and lower case) | Folder names, hover labels, settings window headings | M2 and M3 |
| Pixel icons (`src/icons.js`, 31 at 12 by 12) | Not used yet. Nothing in the dock needed one | Later |
| Stepped motion rule (movement in steps, always on the pixel grid) | Hover growth and the hop, matching Q4 | M1 |

One gap: the smallest font there is 9 pixels tall, which is too big for the tiny memory number. I will draw a 3 by 5 digit set for it in the same text grid format, so it can be added to Pixel Type later if you want it there.

## The plan

All five milestones are built. "Checked" below means checked by the self-checks, test pictures or the live state dump. Pointer actions could not be checked that way and are on the hand-test list.

### M1: the pixel shelf (done)

| Step | Status |
|---|---|
| Swift package, menu bar agent, app bundle script, tokens file | Done, checked |
| Non-activating window on all Spaces, bottom centre | Done. Focus behaviour needs a hand test |
| Trapezoid shelf drawn on a pixel grid, light and dark | Done, checked in pictures |
| Config JSON, first run copies Apple's Dock list (read only) | Done, checked. 22 apps and 2 folders imported |
| Pixel icons with a replacement folder | Done, checked in pictures |
| Running dots, live | Done, checked by opening and quitting Calculator |
| Click to launch or activate | Done. Needs a hand test |
| Hover growth in whole pixel steps with a hop, off under Reduce Motion | Done. Layout checked, the feel needs a hand test |
| Menu bar item: own memory, Settings, Reload Config, Quit | Done. Needs a hand test |

### M2: regular Dock behaviour (done)

| Step | Status |
|---|---|
| Right-click menus for apps, groups, folders, Trash, dividers | Done. Needs a hand test |
| Trash: open, drop files, Empty Trash through Finder | Done. Needs a hand test |
| App groups with a pixel popup | Done. Editing logic and popup picture checked |
| Finder folders with a pixel popup, sort by name or date | Done. Needs a hand test |
| Drag to reorder, drag out to remove, drag apps and folders in | Done. Order logic checked, dragging needs a hand test |
| Hover labels in the Gummy font | Done, checked in pictures |

### M3: settings and memory (done)

| Step | Status |
|---|---|
| Settings window with pixel controls, no dropdowns | Done, checked in a picture. Clicking needs a hand test |
| Memory number under each icon, plus the dock's own | Done, checked live |
| Icon replacements from Settings or the right-click menu | Done. Needs a hand test |

### M4: displays, hiding, Apple's Dock (done)

| Step | Status |
|---|---|
| Main display or all displays | Done. Only one display was connected, so "all" is not checked |
| Hide when not in use, back on touching the bottom edge | Done. Slide checked live, the edge trigger needs a hand test |
| Hidden in full-screen Spaces | Done. Not checked, nothing was in full screen |
| Hide Apple's Dock with a backup, restore from Settings or the script | Done. Restore script tested on a scratch settings domain. Apple's Dock itself was never changed |

### M5: previews and badges (done, not checked)

| Step | Status |
|---|---|
| Window previews on hover (Screen Recording) | Done. Not checked, the permission is yours to grant |
| Notification badges and window lists in menus (Accessibility) | Done. Not checked, the permission is yours to grant |

### M6: quick settings, smooth motion, icon styles (done)

Asked for on 31 Dec 2026 after M1 to M5 were running.

| Step | Status |
|---|---|
| Quick toggles in the menu bar menu: Show Dock, Hide When Not in Use, Memory Numbers, Pixelated Icons, Black and White Icons | Done. Needs a hand test |
| Show Dock off slides the dock away until it is switched back on | Done, checked live |
| Height from bottom, a pixel slider from 0 to 150 points | Done, checked live at 60 |
| Pixelated icons on or off, black and white icons | Done, checked in pictures |
| Settings window fully in pixel type, with a Folders section (new, rename, icon, add and remove apps) | Done, checked in a picture. Clicking needs a hand test |
| Folder drawer rises from behind the dock, with open dots and memory numbers | Done. Picture checked, the motion needs a hand test |
| One motion clock tied to the screen's refresh: eased hover, press, label fade, launch hop, tiles gliding aside in a drag, hide and show | Done. Hide and show checked live, the feel needs a hand test |
| Icon styles: original, tinted, letters, letters and icon. Colour automatic or one of 13. For all apps, or per app from Settings or the right-click menu | Done, checked in pictures and self-checks |

Why hover was janky before: growth snapped to whole pixel steps, the timer was not tied to the screen's refresh, and the edge of the hover zone sat at the resting icon height, so leaving a grown icon by its top flickered. All three are changed.

### M7: simple tabbed settings, drag into folders, hide speed (done)

Asked for on 31 Dec 2026.

| Step | Status |
|---|---|
| Settings rebuilt with five tabs (General, Appearance, Folders, Icons, Advanced) and plain system controls | Done, every tab checked in pictures. Clicking needs a hand test |
| Folders tab: New Folder, drag apps between "On the dock" and any folder, Change Icon, Rename, Delete | Done. Folder logic self-checked, dragging needs a hand test |
| On the dock: drag an app onto a folder tile to put it in | Done. Needs a hand test |
| An emptied folder stays until it is deleted | Done, self-checked |
| Hide and show speed: Slow, Normal, Fast, Instant | Done. Needs a hand test |
| Memory numbers coloured by size: green for K, yellow for M, red for G, each changeable on the Appearance tab | Done, checked in pictures and self-checks |
| "Open at login" renamed "Start when the Mac turns on" | Done. Needs a hand test |
| Hide Apple's Dock is a marked button on the General tab and an item in the menu bar menu | Done. Never run by Claude, it is yours to click |

### M8: smoother hover, two speeds, Apply and Discard (done)

Asked for on 31 Dec 2026.

| Step | Status |
|---|---|
| Smooth hover no longer rounds sizes to half points, and the growth follows an eased pointer position | Done. Maths self-checked, the feel needs a hand test |
| Hide speed and Show speed are separate settings | Done. Needs a hand test |
| Settings edits a draft. Apply sends it to the dock and saves it, Discard drops it | Done. Draft logic self-checked, the buttons need a hand test |
| A draft with no edits follows changes made on the dock or in the menu bar menu. A draft with edits wins on Apply | Done. Needs a hand test |

### M9: designs, effects, preview, auto arrange (done)

- Twelve designs for seasons and days (winter, spring, summer, autumn, New Year, Valentine's Day, St Patrick's Day, Easter, Halloween, Christmas, birthday, anniversary), each with a small moving scene, plus twelve more plain colour schemes. `System/Designs.swift`, `UI/EffectArt.swift`, `UI/EffectView.swift`.
- Change with the date picks the design: your birthday and anniversary first, then holidays (Easter is worked out for the year), then the season.
- Settings: a live preview of the dock at the top of the window, shelf design controls, Show the name above the icon, Wait before hiding, Fade out while hiding, Fade in while showing, Auto Arrange on the Folders tab.
- The name above an icon now shows at once and follows the pointer. It used to fade in and could lag behind.
- Force Quit is always in an open app's menu, and asks first.
- Done when: the checks pass and each design's picture in `build/check/design-*.png` looks right. Status: done, motion not hand tested.

### How it differs from the plan above

- Hover labels came in M1, not M2, because the pictures needed them.
- Window lists in the right-click menu appear once Accessibility is allowed, by turning on badges or previews.
- Open at Login for another app goes through System Events, which asks for permission the first time. macOS has no direct public call for it.
- The Trash only looks full if Pixel Shelf has Full Disk Access. macOS hides the Trash's contents from apps otherwise.
- Full screen is detected by a guess from the public window list: no menu bar and one window covering the display. A menu bar set to always hide will read as full screen.
- With all 29 tiles, 48 point icons do not fit a 1512 point wide screen, so icons drop to 32 there. Grouping apps frees room.

## M10: detailed scenes and more holidays (done)

- Four seasons redrawn: winter (snowy pines, bare trees, drifts, snowman, heavy snow, snowball fight), spring (trees in blossom, flowers, butterflies, petals, a shower now and then), summer (sun, palms, sea, umbrella, chair, crab, gulls), autumn (coloured trees, leaf piles, acorns, falling leaves).
- Holidays redrawn: Christmas as the nativity, New Year, Valentine's Day, St Patrick's Day, Easter, Halloween, birthday, anniversary.
- Nine new designs: Lunar New Year, Earth Day, Mother's Day, Canada Day, Independence Day, Thanksgiving (both), Remembrance Day, Diwali, Hanukkah.
- Code: `UI/EffectView.swift` (clock, layers, helpers), `UI/EffectScenery.swift` (trees and plants), `UI/EffectSeasons.swift`, `UI/EffectHolidays.swift`, `UI/EffectArt.swift` (pictures).
- Done when: `scripts/check.sh` passes and every `build/check/design-*.png` shows its scene. Status: done. Measured 3 to 5% of one core with a scene showing.

## M11: steadier hiding, folder order, design gallery (done)

- Hiding and showing: the dock moves in whole pixels, the zone that keeps it up no longer moves with it, the screen edge that brings it back counts as on the dock, and a dock sliding away can be caught.
- A drawer opens above the icon at its largest, and above its name when names are on.
- Folders tab: each folder is a row that opens, with arrows to change the order.
- Appearance: the designs are a gallery of small moving pictures (`UI/DesignPicture.swift`), with the Animated effects switch in the same card.
- Done when: `scripts/check.sh` passes and the tall Settings pictures show the gallery and the rows. Status: done. The feel of hiding and showing still needs a hand test.

## M12: badge styles and folders that open on hover (done)

- Badges: a setting picks the count or a plain red dot. A folder tile shows the total for the apps inside it, and each app in a drawer shows its own.
- Folders open when the pointer rests on them (`App/DrawerHover.swift`) and shut once it has left both the folder and the drawer. A click no longer shuts an open drawer. Open folders on hover, in the Hover card on the Appearance tab, turns this off.
- Done when: `scripts/check.sh` passes and test pictures show both badge styles. Status: done. Hover opening and real badges need a hand test.

## M13: more motion in the scenes (done)

- Night scenes have drifting stars and a shooting star now and then.
- Winter: the snowman walks the front of the shelf. Easter: a second rabbit walks the other way. Halloween: three bats swoop low across the icons.
- Lunar New Year: a dragon flies the length of the shelf, weaving behind some icons and in front of others.
- Summer: a wave runs up the sand, breaks at the front edge and throws spray up over the icons.
- Code: `UI/EffectFlair.swift`. Test pictures can freeze a scene at any moment with `--time`.
- Done when: `scripts/check.sh` passes and pictures at several moments show each new part. Status: done. Measured 4 to 8% of one core with a scene showing, up from 3 to 5%.

## M14: holiday list, more days, things that weave (done)

- Done when: each holiday can be ticked off in Appearance, Holidays, and a ticked one dresses the shelf in the week before it. Status: done, checked by self-checks for dates and by pictures of Settings.
- New days: Family Day, Presidents' Day, Cinco de Mayo, Victoria Day, Father's Day, Labour Day, Columbus Day, Veterans Day, Black Friday, Boxing Day. Eight new designs. Status: done, checked in frozen pictures only.
- A tiny "i" on the left end of the front edge names the day on hover, with a switch. Status: drawn in a test picture, hover not tried by hand.
- New motion: a leprechaun chasing a coin, a turkey chased along the shelf with the family at the table, red petals carried through the icons on Remembrance Day. A shared `weave` helper made from the dragon drives ribbons, a chain of hearts, geese, leaping dolphins, a kite and hot air balloons. Status: checked in frozen pictures only, live motion and processor use not measured.
- Dates for Hanukkah, like Lunar New Year and Diwali, were written from memory and should be checked against a calendar.

## M15: batch icon styles, folder looks, version log (done)

- Icons tab: tick several icons and give them a style and colour together. Status: done, checked in a picture, clicking not tried by hand.
- Downloads-type folders can take the tinted and letter styles, from their Style button on the Icons tab. Status: done, checked in a picture.
- Folders of apps have six looks in the Folders tab: 4 apps, 9 apps, First, Letters, Both, Tinted. A colour on the first three colours the plate. Status: done, checked in pictures.
- A Versions tab lists every version with a few words each, from `System/Versions.swift`. The app's version in `Resources/Info.plist` matches the newest. Status: done, checked in a picture.

## M16: full menus inside folders, Force Quit switch, alert icon (done)

- An app in a folder's drawer gets the same right-click menu as an app on the dock (windows, Open, Options, Move to Folder, Icon, Hide, Quit, Force Quit), plus Remove from Folder. Keep in Dock and the divider items are left out. Status: built, menus not opened by hand.
- A folder's own menu lists each open app inside it with Show or Hide, Quit and Force Quit. Status: built, not tried by hand.
- Advanced, Quitting: Ask before Force Quit. Off skips the warning. Status: switch checked in a picture.
- The app sets its own icon at launch (`System/AppIcon.swift`), so alerts no longer show a blank placeholder. The Force Quit warning shows the icon of the app being quit. Status: icon checked as a picture, the alert itself not seen.

## M17: whole Mac memory, new README pictures (done)

- Appearance, Number at the end of the shelf: Pixel Shelf, Whole Mac (used out of total, such as 13.2/16G) or Both. Used is app memory plus wired plus compressed. Its colour follows how full the Mac is: 60% and 85%. Status: done, checked in pictures, not compared with Activity Monitor.
- Every README picture redrawn, with twelve more holiday shelves and the six folder looks. Status: done.

## M18: icons that match the season (done)

- Icons tab, Match the shelf: Off, One colour or Mix. Every app, folder and replaced picture is tinted in the colours of the design in use, listed in `System/SeasonColors.swift`. Plain colour schemes use their own two main colours. Letter styles stay letters in the new colours.
- Saved colours are not changed, so they return when it is off. An app set to the Original style is left alone. The Trash is never tinted. Matching wins over black and white.
- The icon caches are locked, because the gallery of designs draws off the main thread and now makes its own icons. Status: done, all designs checked in pictures, not tried by hand.

## Not doing

- **Forking docky.** GPL-3.0 licence, private APIs, needs full Xcode, far bigger than needed.
- **An app's own Dock menu items** (for example Spotify's play controls in its right-click menu). macOS offers no public way to read them.
- **A list of an app's windows in the right-click menu before M5.** It needs Accessibility permission, so it waits for the milestone that asks for it.
- **Hand-drawn or AI icons as the default.** They would cover only today's apps and leave new ones unstyled. They stay possible as replacements (Q1).
