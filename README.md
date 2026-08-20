<p align="center">
  <img src="Artwork/AppIcon-rendered.png" alt="Tilemancer" width="168">
</p>

<h1 align="center">Tilemancer</h1>

<p align="center">
  A macOS menu bar app. It arranges all of your windows in one click.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-black?logo=apple" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Swift-5-orange?logo=swift&logoColor=white" alt="Swift 5">
  <img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license">
</p>

Tilemancer has no window and no Dock icon. Click the menu bar icon. Select an
arrangement.

Tilemancer works with [Rectangle](https://github.com/rxhanson/Rectangle).
Rectangle snaps the window that has focus. Tilemancer makes full screen
adjustments fast.

## Cast

Most tiling tools put all windows into one grid. Each new app makes every window
smaller. Cast does not. Each app tiles the full screen with its own windows. The apps
overlay each other. Three Chrome windows become thirds. Five Terminal windows
become an even 3x2 grid. Both fill the same screen.

Each Cast option sets the maximum size of one window.

| Option | Chrome x3 | Terminal x5 | Slack x1 |
|---|---|---|---|
| Up to Full Screen | thirds | 3x2 | full screen |
| Up to Half | thirds | 3x2 | half |
| Up to a Third | thirds | 3x2 | one third |
| Up to a Quarter | thirds | 3x2 | one quarter |

The option only makes windows smaller. Five Terminal windows get a 3x2 grid in
all four rows, because five windows are already smaller than a quarter.

Apps with fewer windows than cells rotate through the free cells. Three apps with
one window each get the first third, then the second third, then the last third.

## Menu

**Cast**

`Up to Full Screen` · `Up to Half` · `Up to a Third` · `Up to a Quarter`

**Cascade**

| Command | Action |
|---|---|
| `Cascade` | Staggers all windows on a diagonal. |
| `Cascade by App` | Makes one diagonal stack for each app. Tiles the stacks across the screen. |
| `Cascade Front App` | Staggers the windows of the active app. Does not move other windows. |

**More**

| Command | Action |
|---|---|
| `Tile All Together` | Puts all windows into one grid. |
| `Tile Front App` | Puts the windows of the active app into a grid. |
| `Group into 4 / 6 / 8` | Makes a set number of regions. Cascades the extra windows in each region. |
| `Reverse` | Exchanges the positions of the windows. |
| `Undo Last Arrange` | Moves every window back to its previous position. |

A cascade puts the active window at the bottom right. The other title bars stay
visible above it.

Windows stay on their current display. Tilemancer arranges each display
separately.

## Install

Tilemancer needs macOS 14 or later.

```sh
git clone https://github.com/steven1522/Tilemancer.git
cd Tilemancer
open Tilemancer.xcodeproj
```

Build and run with Command-R. Then move `Tilemancer.app` to `/Applications`.

macOS asks for Accessibility permission at the first arrangement. Tilemancer
cannot move the windows of other apps without this permission. Open
**System Settings > Privacy & Security > Accessibility** and enable Tilemancer.

Do not enable the App Sandbox. The sandbox blocks the Accessibility API.

## How it works

Tilemancer uses two APIs.

The Accessibility API moves and resizes windows. It also lists minimized windows
and windows on other Spaces.

`CGWindowListCopyWindowInfo` lists the windows on the screen in front to back
order. It returns window numbers. No public API converts a window number to an
`AXUIElement`.

Tilemancer matches the two lists on the process ID and the frame. The result
contains only the windows on the current Space, in the correct order. The window
that you used last gets the first cell.

Tilemancer reads the owner PID, the layer, the alpha value and the bounds. It
does not read window titles. Window titles need Screen Recording permission.

| File | Function |
|---|---|
| `TilemancerApp.swift` | The menu bar item. The full user interface. |
| `Arrangement.swift` | The layout logic for each arrangement. |
| `Arranger.swift` | Applies an arrangement to each display. Holds the undo data. |
| `WindowDiscovery.swift` | Finds the windows that Tilemancer can move. |
| `TileGrid.swift` | Calculates a grid of rectangles. |
| `CascadeLayout.swift` | Calculates a diagonal stack of rectangles. |
| `ScreenGeometry.swift` | Converts between Cocoa and Accessibility coordinates. |
| `AX.swift` | Swift wrappers for the C Accessibility API. |

Tilemancer ignores full screen windows, minimized windows, palettes and
inspectors. Some apps set a minimum window size. These windows stay larger than
their cell.

## Release

A release build needs a Developer ID Application certificate and an Apple
Developer account.

```sh
cp ExportOptions.plist.template ExportOptions.plist   # then set your team ID
xcrun notarytool store-credentials "tilemancer" \
  --apple-id "you@example.com" --team-id YOUR_TEAM_ID
./Scripts/release.sh
```

The script archives, signs, notarizes and staples the app. The result is
`build/Tilemancer.zip`. `ExportOptions.plist` is gitignored.

## Artwork

The master files are in `Artwork/`. Edit them, then run:

```sh
python3 Artwork/generate-icons.py
```

The app icon is a full bleed square with square corners. macOS 26 adds the
rounded corners, the inset and the shadow. Round corners in the master cause a
double rounded icon.

The menu bar icon is black on a transparent background. macOS reads the alpha
channel only, then colors the icon for light menu bars, dark menu bars and open
menus.

## Contributing

Issues and pull requests are welcome.

## License

MIT. Refer to [LICENSE](LICENSE).
