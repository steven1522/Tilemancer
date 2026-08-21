import Foundation
import CoreGraphics

/// A window shape, written the way people say it: 16:9, 4:3, 9:16.
struct AspectRatio: Hashable {
    let width: Int
    let height: Int

    var label: String { "\(width):\(height)" }

    /// The ratio itself — width per unit of height.
    var value: CGFloat {
        guard height > 0 else { return 1 }
        return CGFloat(width) / CGFloat(height)
    }

    /// The shapes worth a menu item: ultrawide, the two widescreen standards,
    /// the two classic ones, square, and vertical video.
    static let popular = [
        AspectRatio(width: 21, height: 9),
        AspectRatio(width: 16, height: 9),
        AspectRatio(width: 16, height: 10),
        AspectRatio(width: 3, height: 2),
        AspectRatio(width: 4, height: 3),
        AspectRatio(width: 1, height: 1),
        AspectRatio(width: 9, height: 16),
    ]
}

/// Which measurement the window keeps. The other one is recalculated from it,
/// so nothing is resized twice: "16:9 Height" leaves a window exactly as tall
/// as it already is and only changes how wide it is.
enum AspectAxis: Hashable {
    case height, width

    var label: String {
        switch self {
        case .height: return "Height"
        case .width:  return "Width"
        }
    }
}

/// Reshapes a window to an aspect ratio.
///
/// The ratio applies to the window's *content*, not its frame. A capture is
/// normally cropped down to the content, so the content is what has to be 16:9;
/// shaping the whole frame instead leaves the cropped result short by exactly
/// the height of the title bar. The bar is measured on the window itself, since
/// a browser's is a third taller than a plain one.
enum Aspect {

    /// The frame that gives `window` the shape of `ratio` while keeping the
    /// measurement named by `axis`, or nil if it can't be worked out.
    ///
    /// `bounds` is the display's usable area in AX space (top-left origin). A
    /// window that would end up larger than the display is scaled down until it
    /// fits — keeping its shape matters more than keeping a dimension that no
    /// longer has room to exist — and is then nudged back on screen.
    static func fit(_ ratio: AspectRatio,
                    keeping axis: AspectAxis,
                    window: CGRect,
                    titleBarHeight: CGFloat,
                    in bounds: CGRect) -> CGRect? {
        guard ratio.width > 0, ratio.height > 0,
              bounds.width > 0, bounds.height > 0 else { return nil }

        // Everything below is content: the title bar is added back at the end.
        let contentHeight = window.height - titleBarHeight
        guard contentHeight > 0, window.width > 0 else { return nil }

        var content: CGSize
        switch axis {
        case .height:
            content = CGSize(width: contentHeight * ratio.value, height: contentHeight)
        case .width:
            content = CGSize(width: window.width, height: window.width / ratio.value)
        }

        // Both dimensions shrink by the same factor, so the shape survives.
        let availableHeight = bounds.height - titleBarHeight
        guard availableHeight > 0 else { return nil }
        let scale = min(1, bounds.width / content.width, availableHeight / content.height)
        content = CGSize(width: content.width * scale, height: content.height * scale)

        let frame = CGRect(x: window.minX,
                           y: window.minY,
                           width: content.width.rounded(),
                           height: (content.height + titleBarHeight).rounded())
        guard frame.width >= 1, frame.height >= 1 else { return nil }

        // The window stays where it is unless that would push it off screen.
        return SnapAction.clamped(frame, in: bounds)
    }
}
