import SwiftUI

/// Tilemancer has no windows and no Dock icon (`LSUIElement` is set in the
/// target's Info.plist settings) — the whole app is the menu bar item.
@main
struct TilemancerApp: App {

    @State private var arranger = Arranger.shared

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
            Section("Cast") {
                ForEach(castDivisions, id: \.self) { divisions in
                    item(.castPerApp(divisions))
                }
            }

            Section("Cascade") {
                item(.cascadeAll)
                item(.cascadeByApp)
                item(.cascadeFrontApp)
            }

            Section("More") {
                item(.tileAll)
                item(.tileFrontApp)
                Menu("Group into…") {
                    ForEach(groupSizes, id: \.self) { size in
                        item(.tileGroups(size))
                    }
                }
                item(.reverseAll)
                Button("Undo Last Arrange") { arranger.undo() }
                    .disabled(!arranger.canUndo)
            }

            Divider()

            Button("Quit Tilemancer") {
                NSApplication.shared.terminate(nil)
            }
        }
        .menuBarExtraStyle(.menu)
    }

    private func item(_ arrangement: Arrangement) -> some View {
        Button(arrangement.title) { arranger.apply(arrangement) }
    }
}
