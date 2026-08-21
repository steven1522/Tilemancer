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

/// Finds the windows Tilemancer is allowed to move.
///
/// Two sources are merged. `CGWindowListCopyWindowInfo` knows what is actually
/// on screen and in what order, but hands back opaque window numbers that no
/// public API maps to an `AXUIElement`. The Accessibility API can move windows
/// but happily lists windows on other Spaces and minimized ones. Matching the
/// two on (pid, frame) gives us both properties: only current-Space windows,
/// in true front-to-back order.
///
/// Every Accessibility read is an IPC round trip to the owning app, answered on
/// that app's main thread, so a busy app is slow to answer: a running Godot
/// editor takes about 200ms *per call*. Two things follow, and both are the
/// difference between a menu that reacts and one that hangs. Ask as few apps as
/// possible — an arrangement that only moves the front window asks one app, not
/// all of them. And ask each window as little as possible: what the window
/// looks like is already in the CoreGraphics list, so only what the list can't
/// answer is worth a round trip.
enum WindowDiscovery {

    /// Frames drift by a hair between the two reads; treat near-equal as equal.
    private static let frameTolerance: CGFloat = 5
    /// Anything smaller than this is a palette or a stray helper, not a window.
    private static let minimumWindowSide: CGFloat = 80

    /// Every movable window on every display, front to back.
    static func visibleWindows() -> [DiscoveredWindow] {
        let onScreen = onScreenWindows()
        guard !onScreen.isEmpty else { return [] }

        // Only ask apps that actually have something on screen.
        let ownerPIDs = Set(onScreen.map(\.pid))
        var found: [DiscoveredWindow] = []

        for app in NSWorkspace.shared.runningApplications {
            let pid = app.processIdentifier
            guard app.activationPolicy == .regular,
                  !app.isTerminated,
                  !app.isHidden,
                  pid != ProcessInfo.processInfo.processIdentifier,
                  ownerPIDs.contains(pid) else { continue }

            found += windows(of: pid,
                             named: app.localizedName ?? "Unknown",
                             matching: onScreen)
        }

        return found.sorted { $0.depth < $1.depth }
    }

    /// The frontmost window, and nothing else.
    ///
    /// This is the fast path Rectangle takes for its single-window commands: the
    /// CoreGraphics list already knows which window is in front, so only the one
    /// app that owns it is ever asked anything.
    static func frontmostWindow() -> DiscoveredWindow? {
        frontmostAppWindows().first
    }

    /// Every on-screen window of the app that owns the frontmost window.
    ///
    /// The frontmost window is read from the CoreGraphics list rather than from
    /// `NSWorkspace.frontmostApplication`: opening our own menu can make
    /// Tilemancer the frontmost app.
    static func frontmostAppWindows() -> [DiscoveredWindow] {
        let onScreen = onScreenWindows()
        let ownPID = ProcessInfo.processInfo.processIdentifier

        guard let front = onScreen.first(where: {
            $0.pid != ownPID
                && $0.bounds.width >= minimumWindowSide
                && $0.bounds.height >= minimumWindowSide
        }) else { return [] }

        let app = NSRunningApplication(processIdentifier: front.pid)
        return windows(of: front.pid,
                       named: app?.localizedName ?? "Unknown",
                       matching: onScreen)
            .sorted { $0.depth < $1.depth }
    }

    // MARK: - Accessibility side

    /// The movable windows of one app, in the order the screen has them.
    private static func windows(of pid: pid_t,
                                named name: String,
                                matching onScreen: [OnScreenWindow]) -> [DiscoveredWindow] {
        let appElement = AX.application(pid)
        var found: [DiscoveredWindow] = []

        for window in AX.elements(appElement, kAXWindowsAttribute) {
            // Role, subrole and frame come back in one round trip. They are
            // also the only filters worth a round trip: the rest of what we
            // need to know is already in the CoreGraphics list.
            guard let summary = AX.summary(of: window),
                  summary.role == kAXWindowRole,
                  summary.subrole == kAXStandardWindowSubrole,
                  let frame = summary.frame else { continue }
            guard frame.width >= minimumWindowSide, frame.height >= minimumWindowSide else { continue }

            // Require an on-screen counterpart: this is what filters out other
            // Spaces and minimized windows, and it supplies the z-order.
            guard let depth = onScreen.firstIndex(where: {
                $0.pid == pid && approximatelyEqual($0.bounds, frame)
            }) else { continue }

            // Native full-screen windows own their Space; resizing them is
            // meaningless. They cover the whole display, menu bar included,
            // which a merely maximized window never does — so the frame we
            // already have answers this without asking the app.
            guard !isFullScreen(frame) else { continue }

            found.append(DiscoveredWindow(element: window,
                                          frame: frame,
                                          pid: pid,
                                          ownerName: name,
                                          depth: depth))
        }

        return found
    }

    private static func isFullScreen(_ frame: CGRect) -> Bool {
        guard let screen = ScreenGeometry.screen(containing: frame) else { return false }
        return approximatelyEqual(frame, ScreenGeometry.axFrame(of: screen))
    }

    // MARK: - CoreGraphics side

    private struct OnScreenWindow {
        let pid: pid_t
        let bounds: CGRect
    }

    /// On-screen windows, front to back. Only reads owner pid, layer, alpha and
    /// bounds — none of which require Screen Recording permission (window
    /// *titles* and images would). One call, under a millisecond.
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
