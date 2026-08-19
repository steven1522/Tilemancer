import AppKit
import Observation

/// Runs an `Arrangement` against the windows on screen, and remembers where
/// everything was so a bad arrangement is always one click from undone.
@Observable
final class Arranger {

    static let shared = Arranger()

    /// Drives the enabled state of the Undo menu item.
    private(set) var canUndo = false

    private var snapshot: [WindowPlacement] = []

    private init() {}

    func apply(_ arrangement: Arrangement) {
        guard ensureAccessibility() else { return }

        var windows = WindowDiscovery.visibleWindows()

        if arrangement.isScopedToFrontApp {
            // The frontmost real window identifies the active app. Reading
            // NSWorkspace.frontmostApplication would be wrong here: opening our
            // own menu can make Tilemancer the frontmost app.
            guard let frontPID = windows.first?.pid else { return }
            windows = windows.filter { $0.pid == frontPID }
        }
        guard !windows.isEmpty else { return }

        captureUndoState(for: windows)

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
