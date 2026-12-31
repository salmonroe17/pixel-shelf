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
10. Menu bar item: the first line shows the dock's memory use. Edit `~/Library/Application Support/CustomDock/config.json`, choose Reload Config, and the dock changes. Break the file on purpose and reload: an alert explains, and the dock keeps working.
11. Quit from the menu bar item closes the dock.

## M2

12. Right-click an app: Options (Keep in Dock, Open at Login, Show in Finder, Add Divider After), Move to Group, Icon, and Hide and Quit when it is running. Hold Option to see Force Quit.
13. Move to Group, New Group. The app turns into a group tile showing small icons. Click it: a pixel panel lists its apps. Click one to open it.
14. Right-click an app in the panel, Remove from Group. Right-click the group: Rename, Ungroup, Delete Group.
15. Click the Downloads folder. A panel shows its contents. macOS asks once to let Custom Dock see Downloads. Right-click the folder to sort by date.
16. Drag an icon sideways to reorder. Drag a pinned app up and away to remove it. Drag a running, unpinned app among the pinned ones to keep it.
17. Drag an app from Finder onto the shelf to pin it. Drag a file onto an app icon to open it in that app.
18. Drag a test file onto the Trash. Click the Trash to open it. Right-click, Empty Trash: an explanation shows first, then macOS asks to let Custom Dock control Finder.

## M3

19. Menu bar item, Settings. Change icon size, pixel size, shelf style, hover growth and hover style. The dock follows at once.
20. Turn on the memory number. A tiny figure sits under each running app, and the dock's own figure on the right end of the shelf. Compare a few with Activity Monitor.
21. Icons section: Replace an icon with a PNG, then Reset it.

## M4

22. Hide when not in use: the dock slides away after a moment and returns when the pointer touches the bottom edge of the screen.
23. Put an app in full screen. The dock hides, and returns on the bottom edge.
24. With a second display connected, choose All displays.
25. Hide Apple's Dock. A backup is saved in `~/Library/Application Support/CustomDock/backups/`, Apple's Dock goes, and Custom Dock drops to the screen edge. Then Bring Apple's Dock back. If Settings is ever unreachable, run `scripts/restore-apple-dock.sh`.

## M5

26. Turn on Notification badges. Read the explanation, allow Accessibility. Apps with a badge on Apple's Dock show a red pixel badge, and right-click menus list each app's windows.
27. Turn on Window previews. Read the explanation, allow Screen Recording, restart the dock if asked. Hover a running app for a moment: small pictures of its windows show. Click one to bring that window forward.

Note: every rebuild changes the app's signature, so macOS asks for the M5 permissions again after one.
