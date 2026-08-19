import Foundation
import CoreGraphics

/// Diagonal stagger: every window keeps the same size and steps down-right from
/// the one behind it, so each title bar stays visible and clickable.
enum CascadeLayout {

    /// Preferred diagonal offset between adjacent windows. Comfortably taller
    /// than a title bar so every window stays grabbable.
    static let preferredStep: CGFloat = 34

    /// The cascade may consume at most this fraction of the region; the window
    /// size claims the rest. Caps how small windows get in a deep stack.
    private static let maxTravelFraction: CGFloat = 0.45

    /// Frames for a stack of `count` windows, first = top-left, last = bottom-right.
    static func frames(count: Int, in region: CGRect) -> [CGRect] {
        guard count > 0, region.width > 0, region.height > 0 else { return [] }
        guard count > 1 else { return [region] }

        // Windows are as large as possible while the whole diagonal still fits.
        let steps = CGFloat(count - 1)
        let stepX = min(preferredStep, region.width * maxTravelFraction / steps)
        let stepY = min(preferredStep, region.height * maxTravelFraction / steps)
        let width = (region.width - stepX * steps).rounded()
        let height = (region.height - stepY * steps).rounded()

        return (0..<count).map { index in
            CGRect(x: (region.minX + stepX * CGFloat(index)).rounded(),
                   y: (region.minY + stepY * CGFloat(index)).rounded(),
                   width: width,
                   height: height)
        }
    }

    /// Places `windows` (front-to-back) into a cascade filling `region`.
    ///
    /// The order is deliberately inverted: the frontmost window takes the *last*
    /// slot so it sits fully exposed at the bottom-right, and the windows behind
    /// it peek out above-left. Assigning front-to-top-left instead would let the
    /// frontmost window cover every title bar below it.
    static func placements(for windows: [DiscoveredWindow], in region: CGRect) -> [WindowPlacement] {
        let slots = frames(count: windows.count, in: region)
        return zip(windows.reversed(), slots).map { WindowPlacement(element: $0.element, frame: $1) }
    }
}
