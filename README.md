<p align="center">
  <img src="Artwork/AppIcon-rendered.png" alt="Tilemancer" width="168">
</p>

<h1 align="center">Tilemancer</h1>

<p align="center">
  A macOS menu bar app that organizes every window on your screen in one click.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-black?logo=apple" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Swift-5-orange?logo=swift&logoColor=white" alt="Swift 5">
  <img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license">
</p>

No window, no Dock icon, no keyboard shortcuts to memorize. Click the menu bar
icon, pick an arrangement, done.

Tilemancer is deliberately the *other half* of a tool like
[Rectangle](https://github.com/rxhanson/Rectangle). Rectangle is excellent at
snapping the one window you're focused on to a half or a quarter. Tilemancer
doesn't do that at all — it only does arrangements that act on **many windows at
once**.

## Cast

The headline feature. Most tiling tools throw every window into one shared grid,
so opening a fourth app shrinks everything you already had. Cast doesn't do that.

**Each app tiles the whole screen across its own windows, and the apps overlay
each other.** Three Chrome windows are thirds. Five Terminal windows are an even
3×2. Both occupy the same screen and stack on top of one another, so no app is
punished for another app's window count.

The number sets the minimum divisions, which is the same as a ceiling on window
size:

| | Chrome ×3 | Terminal ×5 | Slack ×1 |
|---|---|---|---|
| **Up to Full Screen** | thirds | even 3×2 | full screen |
| **Up to Half** | thirds | even 3×2 | half |
| **Up to a Third** | thirds | even 3×2 | one third |
| **Up to a Quarter** | thirds | even 3×2 | one quarter |

The cap only ever makes windows *smaller*, never larger: an app with more windows
than the cap allows keeps subdividing, which is why Terminal ×5 lands on an even
3×2 in every row above.

Apps that don't fill their grid rotate through the free slots, so consecutive
single-window apps spread out — first third, second third, last third, then wrap
— instead of piling into the same corner.

## Everything in the menu

**Cast** — `Up to Full Screen` · `Up to Half` · `Up to a Third` · `Up to a Quarter`

**Cascade**
- `Cascade` — stagger every window diagonally
- `Cascade by App` — one diagonal stack per app, the stacks tiled across the
  screen. All your terminals in one pile, all your browsers in another.
- `Cascade Front App` — stagger only the active app's windows, leave the rest alone

**More**
- `Tile All Together` — the classic one-shared-grid tiling
- `Tile Front App` — grid only the active app's windows
- `Group into… 4 / 6 / 8` — a fixed number of regions, mixing all apps, with any
  overflow cascaded inside each region
- `Reverse` — swap window positions end for end
- `Undo Last Arrange` — put every window back where it was

Cascades run backmost-to-front-most so every title bar stays visible and the
active window sits fully exposed at the bottom right.

Windows always stay on the display they were already on — Tilemancer tidies, it
doesn't shuffle work between monitors. Each display is arranged independently.

## Install

Requires macOS 14 or later.

```sh
git clone https://github.com/steven1522/Tilemancer.git
cd Tilemancer
open Tilemancer.xcodeproj
```

Build and run (⌘R). To keep it around, drag the built `Tilemancer.app` into
`/Applications`.

On first use of any arrangement, macOS asks for **Accessibility** permission.
Moving another app's windows is impossible without it. Approve it in
**System Settings › Privacy & Security › Accessibility**, then try again.

Tilemancer must not be sandboxed — the App Sandbox blocks the Accessibility API
from reaching other apps' windows.

## How it works

Finding movable windows takes two APIs, because neither is sufficient alone.

The Accessibility API (`AXUIElement`) can move and resize windows, but it happily
lists windows on other Spaces and minimized ones. `CGWindowListCopyWindowInfo`
knows what is genuinely on screen and in what front-to-back order, but returns
opaque window numbers that no public API maps back to an `AXUIElement`.

Tilemancer matches the two on `(pid, frame)`. That yields both properties at
once: only windows on your current Space, in true z-order, so the window you used
most recently gets the best slot. It also avoids the private
`_AXUIElementGetWindow` that other window managers rely on.

Only owner pid, window layer, alpha and bounds are read from the window list —
never window titles, which would require Screen Recording permission on top of
Accessibility.

| File | Role |
|---|---|
| `TilemancerApp.swift` | `MenuBarExtra` scene — the entire UI |
| `Arrangement.swift` | Every arrangement's layout logic |
| `Arranger.swift` | Runs an arrangement, per display, with undo |
| `WindowDiscovery.swift` | Decides which windows are fair game |
| `TileGrid.swift` | Window count → grid of rects |
| `CascadeLayout.swift` | Window count → diagonal stagger |
| `ScreenGeometry.swift` | Cocoa ↔ Accessibility coordinate conversion |
| `AX.swift` | Typed wrappers over the C Accessibility API |

Full-screen and minimized windows are skipped, along with palettes and
inspectors (anything that isn't an `AXStandardWindow`). Apps with hard minimum
window sizes may not shrink all the way into a small cell — Tilemancer writes
position and size twice to converge, but it can't beat an app's own floor.

## Contributing

Issues and pull requests welcome.

## License

MIT — see [LICENSE](LICENSE).
