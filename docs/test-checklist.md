# Hand-test checklist

Start the dock with `scripts/run.sh`. It sits above Apple's Dock until Apple's Dock is hidden. Tick each line as you go and tell me the number of anything that fails.

## M1

1. A pixel shelf with pixel icons shows at the bottom centre of the main display.
2. Switch Spaces. The dock is on every one.
3. Type in any app, then click a dock icon of an app that is not running. It launches, and your typing app only loses focus to the new app, never to the dock.
4. Click the icon of a running app. It comes to the front.
5. Running apps have a dot on the shelf. Quit one and the dot goes within a second.
6. Move the pointer along the dock. Icons grow in steps and hop, with no stutter. The name shows above the icon.
7. Clicks just above or beside the dock reach the window behind it.
8. Switch between light and dark mode. The shelf changes with it.
9. Turn on Reduce Motion in System Settings. Icons stop growing.
10. Menu bar item (four squares, top right): the first line shows the dock's memory use. Edit `~/Library/Application Support/CustomDock/config.json`, choose Reload Config, and the dock changes. Break the file on purpose and reload: an alert explains, and the dock keeps working.
11. Quit from the menu bar item closes the dock.

## M2

12. Right-click an app: Options (Keep in Dock, Open at Login, Show in Finder, Add Divider After), Move to Group, Icon, and Hide and Quit when it is running. Hold Option to see Force Quit.
13. Move to Group, New Group. The app turns into a group tile showing small icons. Click it: a pixel panel lists its apps. Click one to open it.
14. Right-click an app in the panel, Remove from Group. Right-click the group: Rename, Ungroup, Delete Group.
15. Click the Downloads folder. A panel shows its contents. macOS asks once to let Pixel Shelf see Downloads. Right-click the folder to sort by date.
16. Drag an icon sideways to reorder. Drag a pinned app up and away to remove it. Drag a running, unpinned app among the pinned ones to keep it.
17. Drag an app from Finder onto the shelf to pin it. Drag a file onto an app icon to open it in that app.
18. Drag a test file onto the Trash. Click the Trash to open it. Right-click, Empty Trash: an explanation shows first, then macOS asks to let Pixel Shelf control Finder.

## M3

19. Menu bar item, Settings. Change icon size, pixel size, shelf style, hover growth and hover style. The dock follows at once.
20. Turn on the memory number. A tiny figure sits under each running app, and the dock's own figure on the right end of the shelf. Compare a few with Activity Monitor.
21. Icons section: Replace an icon with a PNG, then Reset it.

## M4

22. Hide when not in use: the dock slides away after a moment and returns when the pointer touches the bottom edge of the screen.
23. Put an app in full screen. The dock hides, and returns on the bottom edge.
24. With a second display connected, choose All displays.
25. Hide Apple's Dock. A backup is saved in `~/Library/Application Support/CustomDock/backups/`, Apple's Dock goes, and Pixel Shelf drops to the screen edge. Then Bring Apple's Dock back. If Settings is ever unreachable, run `scripts/restore-apple-dock.sh`.

## M5

26. Turn on Notification badges. Read the explanation, allow Accessibility. Apps with a badge on Apple's Dock show a red pixel badge, and right-click menus list each app's windows.
27. Turn on Window previews. Read the explanation, allow Screen Recording, restart the dock if asked. Hover a running app for a moment: small pictures of its windows show. Click one to bring that window forward.

## M6

28. Menu bar item: Show Dock, Hide When Not in Use, Memory Numbers, Pixelated Icons and Black and White Icons each toggle at once, with a tick when on. All Settings opens the window.
29. Show Dock off: the dock slides away and the bottom edge does not bring it back. On: it slides up again.
30. Settings, General, Height from bottom: drag the slider. The dock rises and falls with it.
31. Hover along the dock, fast and slow, and leave by the top of a grown icon. Growth is smooth, with no flicker or jumps. Hold the mouse down on an icon: it shrinks a little and springs back. Launch an app that is not open: its icon hops.
32. With a folder made (see 36), on the dock, click the folder: a drawer rises from behind the shelf. Open apps have a dot, and with memory numbers on, a number beside it. The folder tile shows the folder's total.
33. Settings, Icons: choose Letters and icon for all apps, then a colour, then Original again. Open Style on one app and give it its own style, colour and letters. The same choices are under Icon in the right-click menu.
34. Settings, Appearance: turn Pixelated icons off and Black and white icons on. Icons turn smooth and grey.

## M7

35. Settings has five tabs along the top. Every switch, slider and button on each tab does what its label says once you press Apply, and nothing is cut off.
36. Folders tab: New Folder, then drag apps from "On the dock" into it. Each one leaves the dock. Drag one back, or click its x. Change Icon, Rename and Delete work. Delete puts the apps back.
37. On the dock: drag an app onto a folder tile. The folder swells, and letting go puts the app inside.
38. Replaced by 44.
39. General tab or the menu bar menu: Hide Apple's Dock. Confirm, and only Pixel Shelf is left. Bring It Back restores it.

40. With memory numbers on, figures in M are yellow and figures in G are red (K is green). Appearance tab, Memory number colours: pick another colour for one and the dock follows.
41. General tab: turn on Start when the Mac turns on, log out and back in. Pixel Shelf is running.

## M8

42. Hover along the dock slowly and quickly. Growth is fluid with no small steps.
43. Settings: change a few things on different tabs. The dock does not change, and the bar at the bottom says changes are not applied. Apply: the dock changes. Change something else, then Discard: Settings goes back and the dock stays as it was.
44. General tab: set Hide speed to Slow and Show speed to Fast, Apply, and watch both.
45. Close Settings with unapplied changes and open it again. The changes are still waiting.

Note: every rebuild changes the app's signature, so macOS asks for the M5 permissions again after one.

## M9

46. Appearance tab: turn on Change with the date and Apply. The shelf takes today's design. Turn it off and pick each design under Designs with effects. Each has a moving scene, some of it behind the icons and some in front.
47. Turn Animated effects off: the scene goes, the colours stay. Turn on Reduce Motion in System Settings: the scene stands still.
48. Set Birthday and Anniversary by typing a date such as Jun 15. Typing none clears it.
49. The small dock at the top of Settings changes with every choice, before Apply. Move the pointer over it to see the hover growth.
50. With auto hide on and Wait before hiding set to None, move the pointer off the dock. It starts to hide at once. Try Short and Long.
51. Turn on Fade out while hiding and Fade in while showing, one at a time, and watch each.
52. Turn Show the name above the icon off and on. When on, sweep quickly along the dock: the name keeps up with the pointer.
53. Right-click an open app: Quit and Force Quit are both there. Force Quit asks first.
54. Folders tab: Auto Arrange. Folders such as Design and Chat appear with letters and a colour, Finder stays on the dock, and nothing changes on the real dock until Apply. Discard undoes it.
55. Pick each season in Appearance and watch it on the real dock: trees stand behind the icons, small things in front never hide a running dot, and the motion is smooth.
56. Spring: wait for the shower (about every half minute). Summer: the crab walks the front edge and the water moves at both ends.
57. Christmas: the star glows over the stable and the three wise men stand near the right end. Halloween: only pumpkins, bats, a moon and leaves.
58. Turn on Change with the date and check the picked design against today's date.
59. With hiding on, touch the bottom edge: the dock comes up once and stays while the pointer travels to it. It must not dip back down on the way.
60. Leave the dock, and while it slides away move back onto it: it comes straight back.
61. Hover a folder so it grows, click it: the drawer opens above the grown icon and its name, touching neither.
62. Folders tab: the folders show as shut rows in dock order. The arrows move one up or down, the preview at the top follows, and Apply puts the dock in that order.
63. Click a folder row: it opens to show its apps, Change Icon, Rename and Delete. Dragging an app onto a shut row still puts it in.
64. Appearance, Designs with effects: every design shows as a small moving picture. Turning Animated effects off stills them all. Clicking one selects it, and Apply puts it on the dock.
65. Advanced: with Notification badges on, an app with unread items shows a red badge. Badge style switches between the count and a plain red dot.
66. Put that app in a folder: the folder tile shows the total for its apps, and the app shows its own badge inside the drawer.
67. Rest the pointer on a folder: its drawer opens without a click. Move up into the drawer: it stays. Move away: it shuts after a moment.
68. Sweep quickly across several folders: drawers do not flash open for folders you only pass over.
69. Appearance, Hover: turn Open folders on hover off and Apply. Folders now open and shut only on a click.
70. Lunar New Year: the dragon crosses the shelf about every 20 seconds, passing behind some icons and in front of others.
71. Summer: a wave comes up the sand about every 6 seconds and spray leaps up over the icons.
72. Winter: the snowman waddles along the front and turns round at each end. Halloween: bats cross in front of the icons. Night scenes: a shooting star now and then.
73. Appearance, Holidays: untick a day and Apply. With Change with the date on, that day no longer changes the shelf. Check a few of the dates shown beside the names against a calendar, above all Lunar New Year, Diwali and Hanukkah.
74. With Change with the date on, rest the pointer on the tiny "i" at the left end of the shelf's front edge: the day's name shows. Turn Name the day on the shelf off: the mark goes.
75. St Patrick's Day: a leprechaun runs the front of the shelf after a hopping coin. Thanksgiving: a turkey runs with a child after it. Remembrance Day: red petals drift down and a stream of them passes through the icons.
76. Summer: dolphins leap up behind the icons and dive in front with a splash. Autumn and Canada Day: geese cross in a V. Father's Day: a kite swoops with its tail. Birthday: a ribbon threads through the icons.
77. Look at each new design once: Family Day, Victoria Day, Father's Day, Cinco de Mayo, Labour Day, Columbus Day, Veterans Day, Black Friday.
78. Icons tab: tick three icons, pick Letters and a colour under Several at once. All three change in the preview. Untick All, then Apply.
79. Icons tab: press Style on Downloads and choose Letters. The Downloads tile on the dock shows two letters.
80. Folders tab: open a folder and try each Look. The tile in the preview changes each time, and a colour on 4 apps colours its plate.
81. Versions tab: the newest version is at the top and matches the number in the first line.
82. Open a folder's drawer and right-click an open app in it: the menu has Hide, Quit and Force Quit, and the drawer stays open under the menu. Right-click the folder itself: each open app inside is listed with the same three.
83. Force Quit an app: the warning shows that app's icon. Rename a folder: the box shows Pixel Shelf's own icon, not a blank one.
84. Advanced: turn Ask before Force Quit off and Apply. Force Quit now closes the app with no warning.
85. Appearance: with Memory numbers on, choose Whole Mac, then Both, under Number at the end of the shelf. The right end shows used out of total, close to Memory Used in Activity Monitor.
86. Icons tab: set Match the shelf to Mix. The preview's icons take the season's colours, and the gallery in Appearance shows each design with its own. Apply, then open a folder: the apps inside match too. Set it to Off: your own colours are back.
