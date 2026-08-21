import AppKit
import Observation

/// Runs an `Arrangement` against the windows on screen, and remembers where
/// everything was so a bad arrangement is always one click from undone.
@Observable
final class Arranger {

    static let shared = Arranger()

    /// Drives the enabled state of the Undo menu item.
    private(set) var canUndo = false

    /// Drives the enabled state of the Next/Previous Display items, which have
    /// nowhere to send a window on a single-display Mac.
    private(set) var displayCount = NSScreen.screens.count

    private var snapshot: [WindowPlacement] = []

    private init() {
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.displayCount = NSScreen.screens.count
        }
    }

    func apply(_ arrangement: Arrangement) {
        guard ensureAccessibility() else { return }

        // Only the arrangements that move everything pay for finding
        // everything. An arrangement scoped to the front window asks one app
        // for its windows; asking all of them costs about a second when even
        // one app is slow to answer.
        let windows: [DiscoveredWindow]
        switch arrangement.scope {
        case .allWindows:  windows = WindowDiscovery.visibleWindows()
        case .frontApp:    windows = WindowDiscovery.frontmostAppWindows()
        case .frontWindow: windows = Array(WindowDiscovery.frontmostWindow().map { [$0] } ?? [])
        }
        guard !windows.isEmpty else { return }

        captureUndoState(for: windows)

        // A move between displays is the one arrangement whose destination is
        // not on the display the window is currently on, so it can't be
        // expressed as a placement within the loop below.
        if case .snap(let action) = arrangement, let direction = action.displayDirection {
            move(windows[0], to: direction)
            return
        }

        for group in windowsByDisplay(windows) {
            let bounds = ScreenGeometry.axVisibleFrame(of: group.screen)
            for placement in arrangement.placements(for: group.windows, in: bounds) {
                AX.setFrame(placement.element, to: placement.frame)
            }
        }
    }

    // MARK: - Undo

    /// Restores every window touched by the last arrangement.
    func undo() {
        guard AX.isTrusted else { return }
        // Windows closed since the snapshot simply fail to move; that's fine.
        for placement in snapshot {
            AX.setFrame(placement.element, to: placement.frame)
        }
        snapshot = []
        canUndo = false
    }

    private func captureUndoState(for windows: [DiscoveredWindow]) {
        snapshot = windows.map { WindowPlacement(element: $0.element, frame: $0.frame) }
        canUndo = !snapshot.isEmpty
    }

    // MARK: - Displays

    /// Sends a window to the neighbouring display and centers it there, keeping
    /// its size unless the new display is too small to hold it. Rectangle's
    /// Next/Previous Display.
    private func move(_ window: DiscoveredWindow, to direction: DisplayDirection) {
        let screens = displaysLeftToRight()
        guard screens.count > 1,
              let current = ScreenGeometry.screen(containing: window.frame),
              let index = screens.firstIndex(where: {
                  ScreenGeometry.displayID(of: $0) == ScreenGeometry.displayID(of: current)
              })
        else { return }

        // Stepping back by one is stepping forward by count - 1, which keeps
        // the index positive and both directions wrapping around the row.
        let step = (direction == .next) ? 1 : screens.count - 1
        let destination = screens[(index + step) % screens.count]
        let bounds = ScreenGeometry.axVisibleFrame(of: destination)
        AX.setFrame(window.element, to: SnapAction.centered(window.frame, in: bounds))
    }

    /// Displays in the order they are physically arranged, so "next" means the
    /// one to the right and wraps around at the end of the row.
    private func displaysLeftToRight() -> [NSScreen] {
        NSScreen.screens.sorted {
            let a = ScreenGeometry.axFrame(of: $0)
            let b = ScreenGeometry.axFrame(of: $1)
            return a.minX == b.minX ? a.minY < b.minY : a.minX < b.minX
        }
    }

    private struct DisplayGroup {
        let screen: NSScreen
        let id: CGDirectDisplayID
        var windows: [DiscoveredWindow]
    }

    /// Windows stay on the display they were already on — Tilemancer tidies,
    /// it doesn't shuffle work between monitors.
    private func windowsByDisplay(_ windows: [DiscoveredWindow]) -> [DisplayGroup] {
        var groups: [DisplayGroup] = []
        for window in windows {
            guard let screen = ScreenGeometry.screen(containing: window.frame) else { continue }
            let id = ScreenGeometry.displayID(of: screen)
            if let index = groups.firstIndex(where: { $0.id == id }) {
                groups[index].windows.append(window)
            } else {
                groups.append(DisplayGroup(screen: screen, id: id, windows: [window]))
            }
        }
        return groups
    }

    // MARK: - Permission

    private func ensureAccessibility() -> Bool {
        if AX.isTrusted { return true }

        AX.requestTrust()

        let alert = NSAlert()
        alert.messageText = "Tilemancer needs Accessibility access"
        alert.informativeText = """
            Moving other apps' windows requires the Accessibility permission.

            Open Privacy & Security › Accessibility and turn on Tilemancer, then \
            try again.
            """
        alert.addButton(withTitle: "Open Settings")
        alert.addButton(withTitle: "Later")
        alert.alertStyle = .informational

        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn {
            AX.openAccessibilitySettings()
        }
        return false
    }
}
