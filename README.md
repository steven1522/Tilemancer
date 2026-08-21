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

Tilemancer arranges every window at once. It also has the single window
commands of [Rectangle](https://github.com/rxhanson/Rectangle): halves, corners,
thirds, fourths, sixths, eighths, ninths, twelfths, sixteenths, sizing, and the
moves between edges and displays. Each command uses the same measurements as
Rectangle.

Tilemancer also keeps a clipboard. Tap Shift three times to clip the text you
have selected. See [Clipboard](#clipboard).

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

The top of the menu is Rectangle's menu, in Rectangle's order, so that anyone
coming from Rectangle finds each command where they expect it. Tilemancer's own
arrangements are below it. Every command at the top acts on the active window
only.

**Halves and Corners**

`Left` · `Right` · `Center` · `Top` · `Bottom`

`Top Left` · `Top Right` · `Bottom Left` · `Bottom Right`

**Fractions**

| Submenu | Commands |
|---|---|
| `Thirds` | First, center and last third. First, center and last two thirds. Shown in the menu itself, not in a submenu. |
| `Fourths` | Each fourth. First, center and last three fourths. |
| `Sixths` | A 3x2 grid. |
| `Eighths` | A 4x2 grid. |
| `Ninths` | A 3x3 grid. |
| `Twelfths` | A 4x3 grid. |
| `Sixteenths` | A 4x4 grid. |

A portrait display turns each grid on its side. A 4x2 grid of eighths becomes a
2x4 grid. Tilemancer follows Rectangle here, including the difference between
the grids: a cell of eighths, ninths, twelfths or sixteenths keeps its place in
reading order, and a cell of sixths travels with the grid as it turns.

**Size and Move**

| Command | Action |
|---|---|
| `Maximize` | Fills the display. |
| `Almost Maximize` | 90 percent of the display, centered. |
| `Maximize Height` | Full height. Keeps the width and the horizontal position. |
| `Larger` / `Smaller` | Changes both dimensions by 30 points. An edge at the screen edge stays there. `Smaller` stops at a quarter of the display. |
| `Move to Center` | Centers the window. Keeps the size. |
| `Move to Edge` | Moves the window to one edge. Keeps the size. Centers it on the other axis. |
| `Next Display` / `Previous Display` | Moves the window to the next display and centers it. Needs two displays. |

**Cast**

`Up to Full Screen` · `Up to Half` · `Up to a Third` · `Up to a Quarter`

**Cascade**

| Command | Action |
|---|---|
| `Cascade` | Staggers all windows on a diagonal. |
| `Cascade by App` | Makes one diagonal stack for each app. Tiles the stacks across the screen. |
| `Cascade Front App` | Staggers the windows of the active app. Does not move other windows. |

A cascade puts the active window at the bottom right. The other title bars stay
visible above it.

**Tile**

| Command | Action |
|---|---|
| `Tile All Together` | Puts all windows into one grid. |
| `Tile Front App` | Puts the windows of the active app into a grid. |
| `Reverse` | Exchanges the positions of the windows. |
| `Group into 4 / 6 / 8` | Makes a set number of regions. Cascades the extra windows in each region. |

**Aspects**

| Submenu | Action |
|---|---|
| `Keep Height` | Keeps the height of the active window. Sets the width for the ratio. |
| `Keep Width` | Keeps the width of the active window. Sets the height for the ratio. |

Both submenus have the same ratios: `21:9`, `16:9`, `16:10`, `3:2`, `4:3`,
`1:1`, `9:16`.

These commands move the active window only. Every other window stays where it
is.

A capture tool scales the window to a fixed canvas. A window with a different
shape gets black bars. These commands give the window the shape of the canvas,
so the window fills the frame.

The title bar is excluded. A capture crop removes the bar, so the area below the
bar is the part that has to be 16:9. Tilemancer measures the bar for each app
from the position of the close button. macOS centers the close button in the
bar. A plain title bar is 32 points on macOS 26. An app with a toolbar, like
Safari or Xcode, reports 52. Chrome reports 40, because the tab strip is part of
its title bar. An app that hides the close button gets the standard height.

A window that gets larger than the display is scaled down to fit. It keeps the
ratio. The window stays where it is, unless that would put it off the screen.

**Rest of the menu**

| Command | Action |
|---|---|
| `Show Clipboard` | Shows the clipboard panel. Hides it if it is open. |
| `Undo Last Arrange` | Moves every window back to its previous position. |

Windows stay on their current display. Tilemancer arranges each display
separately.

## Clipboard

Tap Shift three times to clip the text you have selected. The clipboard panel
opens and the text is in it. `Show Clipboard` in the menu opens and closes the
panel at any time.

Each clip files under the app it came from. Text typed into the panel files
under `Notes`.

| Action | Result |
|---|---|
| Right-click a clip | Copy it back to the system clipboard. Mark it as done. Delete it. |
| Right-click a category | Move every clip in it to another bucket. Rename the bucket. |
| Click the circle | Checks a clip off. |
| Search field | Filters every clip. |

Renaming a bucket to a name that already exists merges the two.

The panel floats above other apps and follows you to a full screen Space. It
keeps its position and size between launches. Escape closes it.

**Three taps, not two.** Shift is free: no app binds it, so nothing has to be
given up for the shortcut. Two things separate the taps from ordinary typing.
Each tap has to come within 0.35 seconds of the one before it, and any other key
between them cancels the run. Holding Shift for a capital letter never triggers
it.

**How the text is read.** Tilemancer tries three ways in order.

1. The Accessibility API reads the selection. Nothing else on the Mac changes.
2. If that returns nothing, Tilemancer presses Command-C in the active app,
   reads the result and puts the previous clipboard contents back. This is the
   only way to read text an app draws itself, which includes every terminal.
3. If that returns nothing, Tilemancer takes what is already on the clipboard.

Step 2 sends a real Command-C. A terminal with nothing selected reads that as an
interrupt.

**tmux over ssh.** A selection made inside tmux belongs to tmux on the far
machine. The terminal window on this Mac has no selection, so steps 1 and 2 find
nothing. Two ways around it:

- Hold Fn while you drag in Terminal.app. This makes a normal selection in the
  terminal instead of a selection in tmux.
- Set `set -g set-clipboard on` in tmux. tmux then sends copied text to this
  Mac with an OSC 52 escape sequence, and step 3 finds it. The terminal has to
  support OSC 52. iTerm2, Ghostty, kitty and WezTerm do.
  [Terminal.app does not](https://github.com/tmux/tmux/wiki/Clipboard).

**Files.** Clips are stored in
`~/Library/Application Support/Tilemancer/clipboard.json`. The file is local,
needs no account and can be read and edited by hand. Each capture also writes a
line to `capture.log` in the same folder, which names the step that produced the
text.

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

Every Accessibility call is answered by the other app on its main thread, so a
busy app is slow to answer. A running Godot editor takes about 200 milliseconds
for each call. Two things keep the menu fast. A command that moves one window
asks one app, not all of them. And each window is read in a single call with
`AXUIElementCopyMultipleAttributeValues`, because the number of calls sets the
cost, not the number of attributes. A single window command takes about one
millisecond. Cast and Tile take about 400.

| File | Function |
|---|---|
| `TilemancerApp.swift` | The menu bar item. The full user interface. |
| `Arrangement.swift` | The layout logic for each arrangement. |
| `Arranger.swift` | Applies an arrangement to each display. Holds the undo data. |
| `WindowDiscovery.swift` | Finds the windows that Tilemancer can move. |
| `TileGrid.swift` | Calculates a grid of rectangles. |
| `CascadeLayout.swift` | Calculates a diagonal stack of rectangles. |
| `SnapAction.swift` | The single window commands. The measurements of Rectangle. |
| `ScreenRegion.swift` | A rectangle as a fraction of the screen. Handles portrait displays. |
| `Aspect.swift` | Calculates a rectangle with a fixed aspect ratio. |
| `MenuIcon.swift` | Draws the menu icons. |
| `Clipboard.swift` | The clips and the file they are stored in. |
| `ClipboardPanel.swift` | The floating panel. |
| `ClipboardView.swift` | The contents of the panel. |
| `CaptureShortcut.swift` | Watches for three taps on Shift. |
| `SelectionCapture.swift` | Reads the selected text from the active app. |
| `CaptureLog.swift` | Records what each capture did. |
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
