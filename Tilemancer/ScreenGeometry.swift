import AppKit

/// Cocoa (`NSScreen`) and the Accessibility API disagree about coordinates:
/// `NSScreen` uses a bottom-left origin with y growing upward, while AX and
/// `CGWindowList` use a top-left origin on the primary display with y growing
/// downward. Everything Tilemancer computes lives in AX space; this is the
/// single place the two are reconciled.
enum ScreenGeometry {

    /// Height of the primary display — the pivot for flipping between spaces.
    private static var primaryMaxY: CGFloat {
        NSScreen.screens.first?.frame.maxY ?? 0
    }

    /// Converts a Cocoa rect (bottom-left origin) into AX/global space.
    static func flip(_ rect: CGRect) -> CGRect {
        CGRect(x: rect.minX,
               y: primaryMaxY - rect.maxY,
               width: rect.width,
               height: rect.height)
    }

    /// Full bounds of a screen in AX space.
    static func axFrame(of screen: NSScreen) -> CGRect {
        flip(screen.frame)
    }

    /// Usable bounds of a screen in AX space — menu bar and Dock excluded.
    static func axVisibleFrame(of screen: NSScreen) -> CGRect {
        flip(screen.visibleFrame)
    }

    /// Stable identifier for a display. `NSScreen` instances are recreated when
    /// the display arrangement changes, so identity comparison can't be trusted
    /// for grouping.
    static func displayID(of screen: NSScreen) -> CGDirectDisplayID {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)
            .map { CGDirectDisplayID($0.uint32Value) } ?? 0
    }

    /// The screen a window belongs to: whichever display contains its center,
    /// falling back to the display whose center is nearest.
    static func screen(containing frameInAXSpace: CGRect) -> NSScreen? {
        let center = CGPoint(x: frameInAXSpace.midX, y: frameInAXSpace.midY)
        let screens = NSScreen.screens
        if let hit = screens.first(where: { axFrame(of: $0).contains(center) }) {
            return hit
        }
        return screens.min { a, b in
            distanceSquared(center, to: axFrame(of: a)) < distanceSquared(center, to: axFrame(of: b))
        }
    }

    private static func distanceSquared(_ point: CGPoint, to rect: CGRect) -> CGFloat {
        let dx = point.x - rect.midX
        let dy = point.y - rect.midY
        return dx * dx + dy * dy
    }
}
