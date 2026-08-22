import SwiftUI

/// Tilemancer has no windows and no Dock icon (`LSUIElement` is set in the
/// target's Info.plist settings) — the whole app is the menu bar item.
@main
struct TilemancerApp: App {

    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var arranger = Arranger.shared

    // The top of the menu is Rectangle's menu, in Rectangle's order, so that
    // anyone arriving from Rectangle finds what they expect where they expect
    // it. Tilemancer's own arrangements sit below it.
    private let halves: [SnapAction] = [.leftHalf, .rightHalf, .centerHalf, .topHalf, .bottomHalf]
    private let corners: [SnapAction] = [.topLeft, .topRight, .bottomLeft, .bottomRight]
    private let thirds: [SnapAction] = [.firstThird, .centerThird, .lastThird,
                                        .firstTwoThirds, .centerTwoThirds, .lastTwoThirds]
    private let fourths: [SnapAction] = [.firstFourth, .secondFourth, .thirdFourth, .lastFourth,
                                         .firstThreeFourths, .centerThreeFourths, .lastThreeFourths]
    private let sizes: [SnapAction] = [.maximize, .almostMaximize, .maximizeHeight, .larger, .smaller]
    private let edges: [SnapAction] = [.moveLeft, .moveRight, .moveUp, .moveDown]

    /// Minimum screen divisions for Cast. The number caps how much screen any
    /// single window can claim: Cast 1 lets a lone window fill the display,
    /// Cast 4 holds it to a quarter.
    private let castDivisions = [1, 2, 3, 4]

    /// Fixed-region layouts that mix every app together, cascading the overflow.
    private let groupSizes = [4, 6, 8]

    var body: some Scene {
        // "MenuBarIcon" is a template asset: macOS ignores its colors and uses the
        // alpha channel only, so it inverts automatically for light, dark and
        // highlighted menu bars.
        MenuBarExtra("Tilemancer", image: "MenuBarIcon") {
            Section { snaps(halves) }

            Section { snaps(corners) }

            Section { snaps(thirds) }

            Section { snaps(sizes) }

            Section { item(.snap(.center)) }

            Section {
                // Nowhere to send a window on a one-display Mac.
                item(.snap(.nextDisplay)).disabled(arranger.displayCount < 2)
                item(.snap(.previousDisplay)).disabled(arranger.displayCount < 2)
            }

            Section {
                Menu("Move to Edge") { snaps(edges) }
                Menu("Fourths") { snaps(fourths) }
                // Sixths, eighths, ninths, twelfths, sixteenths — the last four
                // are the sizes Rectangle keeps behind a preference.
                ForEach(WindowGrid.allCases, id: \.self) { grid in
                    Menu(grid.menuTitle) { snaps(grid.actions) }
                }
            }

            // Everything below acts on more than the focused window, which is
            // the part Rectangle leaves to you.
            Section {
                Menu("Cast") {
                    ForEach(castDivisions, id: \.self) { divisions in
                        item(.castPerApp(divisions))
                    }
                }

                Menu("Cascade") {
                    item(.cascadeAll)
                    item(.cascadeByApp)
                    item(.cascadeFrontApp)
                }

                Menu("Tile") {
                    item(.tileAll)
                    item(.tileFrontApp)
                    item(.reverseAll)
                    Menu("Group into…") {
                        ForEach(groupSizes, id: \.self) { size in
                            item(.tileGroups(size))
                        }
                    }
                }

                Menu("Aspects") {
                    // Reshapes the frontmost window, keeping whichever
                    // measurement the submenu names: "Keep Height" holds the
                    // height it has and works out the width the ratio needs.
                    Menu("Keep Height") { aspects(keeping: .height) }
                    Menu("Keep Width") { aspects(keeping: .width) }
                }
            }

            Section {
                Button("Show Clipboard") { ClipboardPanel.shared.toggle() }
            }

            Section {
                Button {
                    arranger.undo()
                } label: {
                    Label {
                        Text("Undo Last Arrange")
                    } icon: {
                        Image(nsImage: MenuIcon.symbol("arrow.uturn.backward"))
                    }
                }
                .disabled(!arranger.canUndo)
            }

            Section {
                Button("Quit Tilemancer") {
                    NSApplication.shared.terminate(nil)
                }
            }
        }
        .menuBarExtraStyle(.menu)
    }

    private func aspects(keeping axis: AspectAxis) -> some View {
        // Labelled with the ratio alone: the submenu already says which
        // measurement is being kept.
        ForEach(AspectRatio.popular, id: \.self) { ratio in
            item(.aspect(ratio, keeping: axis), label: ratio.label)
        }
    }

    private func snaps(_ actions: [SnapAction]) -> some View {
        ForEach(actions, id: \.self) { action in
            item(.snap(action))
        }
    }

    private func item(_ arrangement: Arrangement, label: String? = nil) -> some View {
        Button {
            arranger.apply(arrangement)
        } label: {
            Label {
                Text(label ?? arrangement.title)
            } icon: {
                Image(nsImage: arrangement.icon)
            }
        }
    }
}


/// Owns the things that have to exist for the whole run rather than for the
/// life of a menu: the Shift taps that clip the selection, and the Fn key held
/// down to dictate.
final class AppDelegate: NSObject, NSApplicationDelegate {

    private lazy var capture = CaptureShortcut {
        Task { @MainActor in ClipboardPanel.shared.capture() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        capture.start()
        Dictation.shared.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        Dictation.shared.shutDown()
    }
}
