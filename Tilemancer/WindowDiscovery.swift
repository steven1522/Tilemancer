import AppKit
import ApplicationServices

/// A movable window that is visible on the active Space right now.
struct DiscoveredWindow {
    let element: AXUIElement
    let frame: CGRect          // global / AX space, top-left origin
    let pid: pid_t             // identifies the owning app, for per-app grouping
    let ownerName: String
    /// Front-to-back index: 0 is the frontmost window on screen.
    let depth: Int
}

/// Finds the windows Cast is allowed to move.
///
/// Two sources are merged. `CGWindowListCopyWindowInfo` knows what is actually
/// on screen and in what order, but hands back opaque window numbers that no
/// public API maps to an `AXUIElement`. The Accessibility API can move windows
/// but happily lists windows on other Spaces and minimized ones. Matching the
/// two on (pid, frame) gives us both properties: only current-Space windows,
/// in true front-to-back order.
enum WindowDiscovery {

    /// Frames drift by a hair between the two reads; treat near-equal as equal.
    private static let frameTolerance: CGFloat = 5
    /// Anything smaller than this is a palette or a stray helper, not a window.
    private static let minimumWindowSide: CGFloat = 80

    static func visibleWindows() -> [DiscoveredWindow] {
        let onScreen = onScreenWindows()
        guard !onScreen.isEmpty else { return [] }

        // Only ask AX about apps that actually have something on screen.
        let ownerPIDs = Set(onScreen.map(\.pid))
        var found: [DiscoveredWindow] = []

        for app in NSWorkspace.shared.runningApplications {
            let pid = app.processIdentifier
            guard app.activationPolicy == .regular,
                  !app.isTerminated,
                  !app.isHidden,
                  pid != ProcessInfo.processInfo.processIdentifier,
                  ownerPIDs.contains(pid) else { continue }

            let appElement = AXUIElementCreateApplication(pid)
            let name = app.localizedName ?? "Unknown"

            for window in AX.elements(appElement, kAXWindowsAttribute) {
                guard isTileable(window), let frame = AX.frame(of: window) else { continue }
                guard frame.width >= minimumWindowSide, frame.height >= minimumWindowSide else { continue }

                // Require an on-screen counterpart: this is what filters out
                // other Spaces, and it supplies the z-order.
                guard let depth = onScreen.firstIndex(where: {
                    $0.pid == pid && approximatelyEqual($0.bounds, frame)
                }) else { continue }

                found.append(DiscoveredWindow(element: window,
                                              frame: frame,
                                              pid: pid,
                                              ownerName: name,
                                              depth: depth))
            }
        }

        return found.sorted { $0.depth < $1.depth }
    }

    // MARK: - Accessibility side

    private static func isTileable(_ window: AXUIElement) -> Bool {
        guard AX.string(window, kAXRoleAttribute) == kAXWindowRole,
              AX.string(window, kAXSubroleAttribute) == kAXStandardWindowSubrole else { return false }

        // Native full-screen windows own their Space; resizing them is meaningless.
        guard !AX.bool(window, "AXFullScreen") else { return false }
        guard !AX.bool(window, kAXMinimizedAttribute) else { return false }

        return AX.isSettable(window, kAXPositionAttribute)
            && AX.isSettable(window, kAXSizeAttribute)
    }

    // MARK: - CoreGraphics side

    private struct OnScreenWindow {
        let pid: pid_t
        let bounds: CGRect
    }

    /// On-screen windows, front to back. Only reads owner pid, layer, alpha and
    /// bounds — none of which require Screen Recording permission (window
    /// *titles* and images would).
    private static func onScreenWindows() -> [OnScreenWindow] {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let info = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return []
        }

        return info.compactMap { entry in
            // Layer 0 is the normal window layer; the Dock, menu bar extras and
            // wallpaper live above or below it.
            guard let layer = entry[kCGWindowLayer as String] as? Int, layer == 0,
                  let pid = entry[kCGWindowOwnerPID as String] as? pid_t,
                  let boundsDict = entry[kCGWindowBounds as String] as? [String: Any],
                  let bounds = CGRect(dictionaryRepresentation: boundsDict as CFDictionary) else {
                return nil
            }

            let alpha = entry[kCGWindowAlpha as String] as? Double ?? 1
            guard alpha > 0 else { return nil }

            return OnScreenWindow(pid: pid, bounds: bounds)
        }
    }

    private static func approximatelyEqual(_ a: CGRect, _ b: CGRect) -> Bool {
        abs(a.minX - b.minX) <= frameTolerance
            && abs(a.minY - b.minY) <= frameTolerance
            && abs(a.width - b.width) <= frameTolerance
            && abs(a.height - b.height) <= frameTolerance
    }
}
