import AppKit

/// The window that gets moved is always the frontmost one, so an adjacent
/// display is named relative to the display it is currently on.
enum DisplayDirection {
    case next, previous
}

/// Everything Rectangle offers for a single window: the sizes in its menu bar
/// drop-down plus the "additional sizes" it keeps behind a preference.
/// https://github.com/rxhanson/Rectangle
///
/// Rectangle's deeper machinery — keyboard shortcuts, drag-to-snap, Todo mode,
/// and the cycling that turns a repeated Left into 2/3 then 1/3 — is left out.
/// Every item here does exactly one thing per click.
enum SnapAction: Hashable {
    // Halves
    case leftHalf, rightHalf, centerHalf, topHalf, bottomHalf
    // Corners
    case topLeft, topRight, bottomLeft, bottomRight
    // Thirds
    case firstThird, centerThird, lastThird
    case firstTwoThirds, centerTwoThirds, lastTwoThirds
    // Fourths
    case firstFourth, secondFourth, thirdFourth, lastFourth
    case firstThreeFourths, centerThreeFourths, lastThreeFourths
    /// One cell of a grid: sixths, eighths, ninths, twelfths, sixteenths.
    case cell(WindowGrid, index: Int)
    // Size
    case maximize, almostMaximize, maximizeHeight, larger, smaller
    // Position
    case center
    case moveLeft, moveRight, moveUp, moveDown
    // Displays
    case nextDisplay, previousDisplay

    /// Rectangle's own menu titles, verbatim.
    var title: String {
        switch self {
        case .leftHalf:           return "Left"
        case .rightHalf:          return "Right"
        case .centerHalf:         return "Center"
        case .topHalf:            return "Top"
        case .bottomHalf:         return "Bottom"
        case .topLeft:            return "Top Left"
        case .topRight:           return "Top Right"
        case .bottomLeft:         return "Bottom Left"
        case .bottomRight:        return "Bottom Right"
        case .firstThird:         return "First Third"
        case .centerThird:        return "Center Third"
        case .lastThird:          return "Last Third"
        case .firstTwoThirds:     return "First Two Thirds"
        case .centerTwoThirds:    return "Center Two Thirds"
        case .lastTwoThirds:      return "Last Two Thirds"
        case .firstFourth:        return "First Fourth"
        case .secondFourth:       return "Second Fourth"
        case .thirdFourth:        return "Third Fourth"
        case .lastFourth:         return "Last Fourth"
        case .firstThreeFourths:  return "First Three Fourths"
        case .centerThreeFourths: return "Center Three Fourths"
        case .lastThreeFourths:   return "Last Three Fourths"
        case .cell(let grid, let index):
            return grid.title(forCell: index)
        case .maximize:           return "Maximize"
        case .almostMaximize:     return "Almost Maximize"
        case .maximizeHeight:     return "Maximize Height"
        case .larger:             return "Larger"
        case .smaller:            return "Smaller"
        case .center:             return "Move to Center"
        case .moveLeft:           return "Move Left"
        case .moveRight:          return "Move Right"
        case .moveUp:             return "Move Up"
        case .moveDown:           return "Move Down"
        case .nextDisplay:        return "Next Display"
        case .previousDisplay:    return "Previous Display"
        }
    }

    // MARK: - Icon

    /// The picture beside the menu item. Placement actions reuse their own
    /// region, so the icon is the placement; the rest describe a change and get
    /// a symbol for it.
    var icon: NSImage {
        // A grid cell draws on the same lattice as its submenu's icon, so the
        // two agree about where the cell is.
        if case .cell(let grid, let index) = self {
            return MenuIcon.cell(index, columns: grid.columns, rows: grid.rows)
        }
        // Drawn from whole points rather than a fraction of the screen, so the
        // margin around the window is the same on all four sides.
        if self == .almostMaximize { return MenuIcon.inset(1) }
        if let region { return MenuIcon.region(region.iconRect) }

        switch self {
        case .maximizeHeight:
            return MenuIcon.region(CGRect(x: 0.3, y: 0, width: 0.4, height: 1))
        case .center:
            return MenuIcon.centered(width: 8, height: 4)
        case .larger:
            return MenuIcon.symbol("arrow.up.left.and.arrow.down.right")
        case .smaller:
            return MenuIcon.symbol("arrow.down.right.and.arrow.up.left")
        case .moveLeft:
            return MenuIcon.symbol("arrow.left.to.line")
        case .moveRight:
            return MenuIcon.symbol("arrow.right.to.line")
        case .moveUp:
            return MenuIcon.symbol("arrow.up.to.line")
        case .moveDown:
            return MenuIcon.symbol("arrow.down.to.line")
        case .nextDisplay:
            return MenuIcon.display(.next)
        case .previousDisplay:
            return MenuIcon.display(.previous)
        default:
            return NSImage(size: MenuIcon.size)
        }
    }

    // MARK: - Geometry

    private static let third = 1.0 / 3.0
    private static let sixth = 1.0 / 6.0
    private static let eighth = 1.0 / 8.0

    /// Actions that are nothing but "put the window in this part of the screen".
    /// The same rectangle drives the menu icon, so the picture can never drift
    /// from the placement.
    var region: ScreenRegion? {
        switch self {
        // Rectangle leaves halves and corners alone on a portrait screen.
        case .leftHalf:    return .fixed(0, 0, 0.5, 1)
        case .rightHalf:   return .fixed(0.5, 0, 0.5, 1)
        case .centerHalf:  return .turning(0.25, 0, 0.5, 1)
        case .topHalf:     return .fixed(0, 0, 1, 0.5)
        case .bottomHalf:  return .fixed(0, 0.5, 1, 0.5)

        case .topLeft:     return .fixed(0, 0, 0.5, 0.5)
        case .topRight:    return .fixed(0.5, 0, 0.5, 0.5)
        case .bottomLeft:  return .fixed(0, 0.5, 0.5, 0.5)
        case .bottomRight: return .fixed(0.5, 0.5, 0.5, 0.5)

        case .firstThird:      return .turning(0, 0, Self.third, 1)
        case .centerThird:     return .turning(Self.third, 0, Self.third, 1)
        case .lastThird:       return .turning(2 * Self.third, 0, Self.third, 1)
        case .firstTwoThirds:  return .turning(0, 0, 2 * Self.third, 1)
        case .centerTwoThirds: return .turning(Self.sixth, 0, 2 * Self.third, 1)
        case .lastTwoThirds:   return .turning(Self.third, 0, 2 * Self.third, 1)

        case .firstFourth:        return .turning(0, 0, 0.25, 1)
        case .secondFourth:       return .turning(0.25, 0, 0.25, 1)
        case .thirdFourth:        return .turning(0.5, 0, 0.25, 1)
        case .lastFourth:         return .turning(0.75, 0, 0.25, 1)
        case .firstThreeFourths:  return .turning(0, 0, 0.75, 1)
        case .centerThreeFourths: return .turning(Self.eighth, 0, 0.75, 1)
        case .lastThreeFourths:   return .turning(0.25, 0, 0.75, 1)

        case .cell(let grid, let index):
            return .cell(index,
                         columns: grid.columns,
                         rows: grid.rows,
                         keepsReadingOrder: grid.portraitKeepsReadingOrder)

        case .maximize:       return .fixed(0, 0, 1, 1)
        // Rectangle's default is 90% of the screen, centered.
        case .almostMaximize: return .fixed(0.05, 0.05, 0.9, 0.9)

        default: return nil
        }
    }

    /// Set when the action moves the window to a different display, which the
    /// arranger has to handle itself — the destination isn't on the screen the
    /// window is on now.
    var displayDirection: DisplayDirection? {
        switch self {
        case .nextDisplay:     return .next
        case .previousDisplay: return .previous
        default:               return nil
        }
    }

    /// How far Larger and Smaller step, matching Rectangle's default.
    private static let sizeStep: CGFloat = 30
    /// Rectangle treats a window within this many points of an edge as being
    /// against it, and grows or shrinks it away from that edge only.
    private static let edgeTolerance: CGFloat = 5
    /// Smaller refuses to shrink a window below this fraction of the screen.
    private static let minimumSizeFraction: CGFloat = 0.25

    /// Where `window` should end up, or nil if the action leaves it alone.
    /// `bounds` is the usable area of the display the window is on.
    func frame(for window: CGRect, in bounds: CGRect) -> CGRect? {
        if let region { return region.rect(in: bounds) }

        switch self {
        case .maximizeHeight:
            return CGRect(x: window.minX, y: bounds.minY,
                          width: window.width, height: bounds.height)

        case .larger:
            return resized(window, by: Self.sizeStep, in: bounds)

        case .smaller:
            guard let smaller = resized(window, by: -Self.sizeStep, in: bounds),
                  smaller.width >= (bounds.width * Self.minimumSizeFraction).rounded(.down),
                  smaller.height >= (bounds.height * Self.minimumSizeFraction).rounded(.down)
            else { return nil }
            return smaller

        case .center:
            return Self.centered(window, in: bounds)

        case .moveLeft, .moveRight, .moveUp, .moveDown:
            return movedToEdge(window, in: bounds)

        case .nextDisplay, .previousDisplay:
            // Handled by the arranger: the destination is another display.
            return nil

        default:
            return nil
        }
    }

    /// Centers a window without resizing it, filling any dimension in which it
    /// is already too big for the screen. Rectangle's `CenterCalculation`, and
    /// also what a window gets when it lands on another display.
    static func centered(_ window: CGRect, in bounds: CGRect) -> CGRect {
        var result = window

        if window.height > bounds.height {
            result.size.height = bounds.height
            result.origin.y = bounds.minY
        } else {
            result.origin.y = (bounds.minY + (bounds.height - window.height) / 2).rounded()
        }

        if window.width > bounds.width {
            result.size.width = bounds.width
            result.origin.x = bounds.minX
        } else {
            result.origin.x = (bounds.minX + (bounds.width - window.width) / 2).rounded()
        }

        return result
    }

    /// Keeps a frame inside the display, trimming it first if it doesn't fit.
    static func clamped(_ frame: CGRect, in bounds: CGRect) -> CGRect {
        var result = frame
        result.size.width = min(result.width, bounds.width)
        result.size.height = min(result.height, bounds.height)
        result.origin.x = min(max(result.minX, bounds.minX), bounds.maxX - result.width)
        result.origin.y = min(max(result.minY, bounds.minY), bounds.maxY - result.height)
        return result
    }

    /// Grows or shrinks around the window's center, except that an edge already
    /// flush against the screen stays flush — Rectangle calls this the curtain:
    /// a left-half window widens to the right rather than sliding off screen.
    private func resized(_ window: CGRect, by offset: CGFloat, in bounds: CGRect) -> CGRect? {
        let againstLeft = abs(window.minX - bounds.minX) <= Self.edgeTolerance
        let againstRight = abs(window.maxX - bounds.maxX) <= Self.edgeTolerance
        let againstTop = abs(window.minY - bounds.minY) <= Self.edgeTolerance
        let againstBottom = abs(window.maxY - bounds.maxY) <= Self.edgeTolerance

        var result = window
        result.size.width = min(window.width + offset, bounds.width)
        result.size.height = min(window.height + offset, bounds.height)
        result.origin.x = window.minX - (offset / 2).rounded(.down)
        result.origin.y = window.minY - (offset / 2).rounded(.down)

        // A window filling the whole screen has no edge to grow from, so it
        // shrinks around its center like any other.
        let filled = againstLeft && againstRight && againstTop && againstBottom
        if !filled {
            if againstRight { result.origin.x = bounds.maxX - result.width }
            if againstLeft { result.origin.x = bounds.minX }
            if againstBottom { result.origin.y = bounds.maxY - result.height }
            if againstTop { result.origin.y = bounds.minY }
        }

        guard result.width > 0, result.height > 0 else { return nil }
        return Self.clamped(result, in: bounds)
    }

    /// Pushes the window against one edge, centered on the other axis, which is
    /// Rectangle's default for the directional moves: they reposition without
    /// resizing. A window taller or wider than the screen is trimmed to fit.
    private func movedToEdge(_ window: CGRect, in bounds: CGRect) -> CGRect {
        var result = window

        switch self {
        case .moveLeft, .moveRight:
            result.size.height = min(window.height, bounds.height)
            result.origin.y = (bounds.minY + (bounds.height - result.height) / 2).rounded()
            result.origin.x = (self == .moveRight) ? bounds.maxX - result.width : bounds.minX
        default:
            result.size.width = min(window.width, bounds.width)
            result.origin.x = (bounds.minX + (bounds.width - result.width) / 2).rounded()
            result.origin.y = (self == .moveDown) ? bounds.maxY - result.height : bounds.minY
        }

        return result
    }
}
