<p align="center">
  <img src="Artwork/AppIcon-rendered.png" alt="Tilemancer" width="168">
</p>

<h1 align="center">Tilemancer</h1>

<p align="center">
  A macOS menu bar app. It arranges your windows, keeps your clippings, and types what you say.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-black?logo=apple" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Swift-5-orange?logo=swift&logoColor=white" alt="Swift 5">
  <img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license">
</p>

Tilemancer has no window and no Dock icon. It does three things, and each one is
a gesture you make without leaving what you are doing.

| | What you do | What happens |
|---|---|---|
| [**Windows**](#windows) | Click the menu bar icon and pick an arrangement | Every window on the display moves at once |
| [**Clipboard**](#clipboard) | Tap Shift three times | The text you have selected is clipped and filed |
| [**Dictation**](#dictation) | Hold the Fn key and talk | What you said is typed where the cursor is |

Everything runs on your Mac. Nothing is uploaded, and none of the three needs an
account.

## Windows

Click the menu bar icon. Select an arrangement.

Tilemancer arranges every window at once. It also has single window commands:
halves, corners, thirds, fourths, sixths, eighths, ninths, twelfths, sixteenths,
sizing, and the moves between edges and displays.

Windows stay on their current display. Tilemancer arranges each display
separately.

### Cast

Most tiling tools put all windows into one grid. Each new app makes every window
smaller. Cast does not. Each app tiles the full screen with its own windows. The
apps overlay each other. An app with three windows gets thirds. An app with five
gets an even 3x2 grid. Both fill the same screen.

Each Cast option sets the maximum size of one window.

| Option | App with 3 windows | App with 5 windows | App with 1 window |
|---|---|---|---|
| Up to Full Screen | thirds | 3x2 | full screen |
| Up to Half | thirds | 3x2 | half |
| Up to a Third | thirds | 3x2 | one third |
| Up to a Quarter | thirds | 3x2 | one quarter |

The option only makes windows smaller. Five windows get a 3x2 grid in all four
rows, because five windows are already smaller than a quarter.

Apps with fewer windows than cells rotate through the free cells. Three apps with
one window each get the first third, then the second third, then the last third.

### Menu

The top of the menu holds the single window commands. Every one of them acts on
the active window only. Tilemancer's own arrangements are below them.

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
2x4 grid. The grids differ in how they turn: a cell of eighths, ninths, twelfths
or sixteenths keeps its place in reading order, and a cell of sixths travels with
the grid as it turns.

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
bar. A plain title bar is 32 points on macOS 26. An app with a toolbar reports
52. An app whose tab strip is part of its title bar reports 40. An app that
hides the close button gets the standard height.

A window that gets larger than the display is scaled down to fit. It keeps the
ratio. The window stays where it is, unless that would put it off the screen.

**Rest of the menu**

| Command | Action |
|---|---|
| `Show Clipboard` | Shows the clipboard panel. Hides it if it is open. |
| `Undo Last Arrange` | Moves every window back to its previous position. |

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

Step 3 is there for selections that are not on this Mac at all. Text highlighted
by a program running on another machine, reached over a remote session, belongs
to that program: this Mac has no selection to read and nothing for Command-C to
copy. If that program pushes copied text to this Mac's clipboard as it copies,
step 3 finds it.

**Files.** Clips are stored in
`~/Library/Application Support/Tilemancer/clipboard.json`. The file is local,
needs no account and can be read and edited by hand. Each capture also writes a
line to `capture.log` in the same folder, which names the step that produced the
text.

## Dictation

Hold the Fn key. Talk. Let go. What you said is typed where the cursor is.

The key works two ways. Which one you get depends on how long you hold it.

| The key | What happens |
|---|---|
| Held down | Records until you let go. |
| Tapped | Recording stays on. Tap again to end it. |
| Escape | Throws the recording away. Nothing is pasted. |

A tap is anything under one second. Hold the key for a sentence you already have
in your head. Tap it for anything longer, and put the key down.

Three sounds mark a dictation. One plays as the microphone opens, before it
opens in fact, so it is not part of what gets transcribed. One plays as the
transcript is about to be pasted. One plays when Escape throws a recording away.
The files are in `Tilemancer/Resources`.

An icon appears in the menu bar while a dictation is running. It is a waveform,
and its bars fill red from the left with how loud you are, so you can see that
the microphone is hearing you. When you finish, the same waveform stays in the
same place and animates on its own while the transcript is made. Then the text
is pasted into the app you were already in.

| State | Icon |
|---|---|
| Recording | A white waveform whose bars fill red with your voice. |
| Writing the transcript | The same waveform in the menu bar's own colour, animating on its own. |
| Downloading the model | A download arrow. Hover it for the percentage. |
| Failed | A warning triangle for three seconds. Hover it for the reason. |

The icon is a status item, so macOS places it among the icons already in your
menu bar and it never collides with the notch. It is added when a dictation
starts and taken away when it ends, so it is not there the rest of the time. It
is one symbol at one size, so the icons either side of it never shift.

The speech never leaves the Mac. Nothing is uploaded and nothing is stored. The
recording is held in memory and discarded after it is transcribed.

**The model.** Tilemancer transcribes with Whisper large-v3-turbo at full
precision. Turbo is the distilled Whisper. Its decoder has four layers instead
of thirty two. It transcribes several times faster than the full model, for a
difference you will not find in dictated speech. It is not quantized, because
quantization exists to fit the model on small machines and costs accuracy to do
it.

The file is 1.6 GB. This is too large for the app bundle, so the first hold of
the Fn key downloads it. The menu bar icon shows a download arrow while it runs,
and hovering it gives the percentage. This happens once. The file is stored in
`~/Library/Application Support/Tilemancer/ggml-large-v3-turbo.bin`.

The model is read from disk on the first dictation of each run, which takes a
moment. It stays in memory after that, so every later dictation starts at once.
A minute of speech is transcribed in about a second.

**The Fn key.** Fn carries no shortcuts of its own and no app binds it. It is
also almost never pressed by accident, unlike Shift, which is why the clipboard
needs three taps and this needs none.

macOS has its own uses for the key. Open **System Settings > Keyboard** and set
**Press 🌐 key to** to **Do Nothing**. Every other setting acts first, and
Tilemancer never sees the hold.

**Language.** Whisper is asked for English. It is not asked to detect the
language. Detection reads the opening seconds of the audio, and a dictation is
often shorter than that. A wrong guess does not produce a worse transcript. It
produces a confident one in another language. Edit `language` in
`Transcriber.swift` to change it.

**Escape.** Escape throws away a recording while the microphone is still open.
Tilemancer takes the key for as long as the dictation runs, so it does not also
close whatever is in front of you. It does not take the key at any other time.
Once the transcript is being written it is too late — that is a single call that
cannot be stopped part way, and a cancel that sometimes pasted anyway would be
worse than none.

**Silence.** Whisper does not return nothing when it hears nothing. It returns
its best guess at what a transcript of that silence would be, and on room tone
the guess is usually `Thank you.` or a stray full stop. So Tilemancer measures
the recording before asking. If the loudest tenth of a second in it does not
reach the floor, the recording is thrown away and Whisper is never asked.

The floor is measured, not guessed. On the machine this was written on, a quiet
room reaches 0.005 and ordinary speech reaches 0.040. The floor sits at 0.012.
Every recording writes what it measured to `capture.log`, so if something you
said is ever wrongly dropped there is a number to move. It is `silenceFloor` in
`Dictation.swift`.

Anything that gets past the floor and still comes back with no letters or digits
in it — a full stop, a dash — is dropped too.

**Short recordings.** Anything under 0.35 seconds of audio is discarded.
Whisper given a fifth of a second of room tone does not return nothing. It
returns a plausible sentence.

**How the text is inserted.** Tilemancer puts the transcript on the clipboard,
presses Command-V in the active app, and puts the previous clipboard contents
back. Typing the transcript out as keystrokes is the alternative. It is slower
for a sentence, and autocorrect interferes with it.

**Permissions.** macOS asks for the microphone at the first hold of the key.
That hold answers the dialog. The hold after it records. Pasting the transcript
uses the same Accessibility permission that the window commands need.

## Install

Tilemancer needs macOS 14 or later. The app is universal and runs on Apple
Silicon and Intel. Transcription is measured on Apple Silicon, where it runs on
the GPU; an Intel Mac will be slower.

### From a release

Download `Tilemancer.zip` from the
[releases page](https://github.com/steven1522/Tilemancer/releases), unzip it,
and move `Tilemancer.app` to `/Applications`. Releases are signed and notarized,
so macOS opens them without a warning.

### From source

```sh
git clone https://github.com/steven1522/Tilemancer.git
cd Tilemancer
./Scripts/fetch-whisper.sh
open Tilemancer.xcodeproj
```

Build and run with Command-R. Then move `Tilemancer.app` to `/Applications`.

`fetch-whisper.sh` downloads the speech framework that dictation is built on and
checks it against its hash. The framework is 131 MB, which is too large for the
repository, so it is fetched instead of committed. It is stored in `Vendor/`,
which is gitignored. **The project does not build without it.** Running it once
after cloning is the whole setup.

Do not enable the App Sandbox. The sandbox blocks the Accessibility API, which
is how every window command works.

### Permissions

Tilemancer asks for two, each at the moment it first needs one. It asks for
nothing else, and it makes no network connection except the one that downloads
the speech model.

| Permission | Asked for when | Without it |
|---|---|---|
| Accessibility | The first arrangement | No window command works, the clipboard cannot read a selection, and a transcript cannot be pasted |
| Microphone | The first hold of the Fn key | Dictation records nothing |

Accessibility is not granted from a dialog. macOS opens
**System Settings > Privacy & Security > Accessibility**, and Tilemancer has to
be enabled there by hand.

The microphone is a normal dialog, but the hold that raises it is spent
answering it. The hold after it is the one that records.

Both are remembered against the app's identity, so replacing
`/Applications/Tilemancer.app` with a new build keeps them. A build run from
Xcode is a different copy in a different place and asks again.

### The first dictation

The first time you hold the Fn key, Tilemancer downloads the 1.6 GB speech
model. The menu bar icon shows a download arrow and hovering it gives the
percentage. Nothing is recorded until it finishes, and the download happens
once.

Set **System Settings > Keyboard > Press 🌐 key to** to **Do Nothing** first, or
macOS acts on the key before Tilemancer sees it.

## What Tilemancer stores

Everything lives in one folder, `~/Library/Application Support/Tilemancer`.
Nothing is stored anywhere else, and nothing leaves the Mac.

| File | What it is |
|---|---|
| `clipboard.json` | Every clip. Plain JSON, readable and editable by hand. |
| `capture.log` | What each capture and each dictation did, step by step. The first place to look when something did not work. |
| `ggml-large-v3-turbo.bin` | The speech model. 1.6 GB. |

To uninstall, delete `Tilemancer.app` and that folder. The folder is worth
deleting deliberately, because the model in it is 1.6 GB and nothing else on the
Mac will clean it up.

Recordings are never written to disk. Audio is held in memory and discarded as
soon as it has been transcribed. Transcripts are not kept either — the text is
pasted and forgotten.

## Troubleshooting

`capture.log` in the folder above records every step of every capture and
dictation, including what each recording measured. Most of the answers are in
it.

| What you see | What it usually is |
|---|---|
| Holding Fn does nothing | The globe key is set to something else. **System Settings > Keyboard > Press 🌐 key to > Do Nothing**. The log says so when it starts. |
| Holding Fn shows the icon but nothing is pasted | Nothing loud enough was heard. The log gives the measured level and the floor it had to clear. |
| A dictation pastes the wrong words | Whisper is asked for English. Another language needs `language` changed in `Transcriber.swift`. |
| Something you said was dropped | The silence floor was too high for how you were speaking. The log has the number that fell short; lower `silenceFloor` in `Dictation.swift`. |
| Three taps on Shift clip nothing | The app in front exposes no selection and answered Command-C with nothing. The log names which step gave up. |
| Window commands do nothing | Accessibility is not granted, or was granted to a different copy of the app. |
| A window will not get as small as its cell | The app sets a minimum window size. Nothing can be done from here. |

## How it works

**Windows.** Tilemancer uses two APIs.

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
busy app is slow to answer — a heavy editor can take 200 milliseconds for each
call. Two things keep the menu fast. A command that moves one window asks one
app, not all of them. And each window is read in a single call with
`AXUIElementCopyMultipleAttributeValues`, because the number of calls sets the
cost, not the number of attributes. A single window command takes about one
millisecond. Cast and Tile take about 400.

Tilemancer ignores full screen windows, minimized windows, palettes and
inspectors. Some apps set a minimum window size. These windows stay larger than
their cell.

**Dictation.** The microphone is recorded straight into the 16 kHz mono samples
the model wants, converted inside the audio tap rather than afterwards, so a
dictation never touches the disk. The model is loaded once and kept in memory
for the rest of the run.

| File | Function |
|---|---|
| `TilemancerApp.swift` | The menu bar item. The full user interface. |
| `Arrangement.swift` | The layout logic for each arrangement. |
| `Arranger.swift` | Applies an arrangement to each display. Holds the undo data. |
| `WindowDiscovery.swift` | Finds the windows that Tilemancer can move. |
| `TileGrid.swift` | Calculates a grid of rectangles. |
| `CascadeLayout.swift` | Calculates a diagonal stack of rectangles. |
| `SnapAction.swift` | The single window commands and their measurements. |
| `ScreenRegion.swift` | A rectangle as a fraction of the screen. Handles portrait displays. |
| `Aspect.swift` | Calculates a rectangle with a fixed aspect ratio. |
| `MenuIcon.swift` | Draws the menu icons. |
| `Clipboard.swift` | The clips and the file they are stored in. |
| `ClipboardPanel.swift` | The floating panel. |
| `ClipboardView.swift` | The contents of the panel. |
| `CaptureShortcut.swift` | Watches for three taps on Shift. |
| `SelectionCapture.swift` | Reads the selected text from the active app. |
| `CaptureLog.swift` | Records what each capture and dictation did. |
| `Pasteboard.swift` | Saves the clipboard and puts it back. Sends Command keys. |
| `Dictation.swift` | Holds the state of a dictation from key down to paste. |
| `DictationShortcut.swift` | Watches for the Fn key being held. |
| `CancelShortcut.swift` | Takes the Escape key while a dictation runs. |
| `Microphone.swift` | Records the microphone as 16 kHz mono samples. |
| `Transcriber.swift` | Runs the speech model. Keeps it loaded. |
| `SpeechModel.swift` | The model file and its first download. |
| `DictationStatusItem.swift` | The dictation icon in the menu bar. |
| `DictationView.swift` | What that icon draws. |
| `Chime.swift` | The sounds a dictation makes. |
| `TextInsertion.swift` | Pastes the transcript into the active app. |
| `ScreenGeometry.swift` | Converts between Cocoa and Accessibility coordinates. |
| `AX.swift` | Swift wrappers for the C Accessibility API. |

## Release

A release build needs a Developer ID Application certificate and an Apple
Developer account.

```sh
cp ExportOptions.plist.template ExportOptions.plist   # then set your team ID
xcrun notarytool store-credentials "tilemancer" \
  --apple-id "you@example.com" --team-id YOUR_TEAM_ID
./Scripts/release.sh
```

The script fetches the speech framework if it is missing, then archives, signs,
notarizes and staples the app. The result is `build/Tilemancer.zip`.
`ExportOptions.plist` is gitignored.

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
