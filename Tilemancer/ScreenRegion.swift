import AppKit

/// A destination expressed as a fraction of the screen, top-left origin.
///
/// Regions carry two rectangles because Rectangle rearranges most of its sizes
/// on a portrait display: its "First Third" is the left third of a wide screen
/// and the *top* third of a tall one. Halves and corners stay put.
struct ScreenRegion: Hashable {
    private let landscape: CGRect
    private let portrait: CGRect

    private init(landscape: CGRect, portrait: CGRect) {
        self.landscape = landscape
        self.portrait = portrait
    }

    /// The same rectangle on any display: halves, corners, maximize.
    static func fixed(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> ScreenRegion {
        let rect = CGRect(x: x, y: y, width: width, height: height)
        return ScreenRegion(landscape: rect, portrait: rect)
    }

    /// Turned on its side for a portrait screen: thirds, fourths, center half.
    static func turning(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> ScreenRegion {
        let rect = CGRect(x: x, y: y, width: width, height: height)
        return ScreenRegion(landscape: rect, portrait: transposed(rect))
    }

    /// One cell of a grid of equal regions, numbered left to right then top to
    /// bottom.
    ///
    /// A portrait screen always transposes the grid itself — a 4x2 of eighths
    /// becomes a 2x4 — but Rectangle disagrees with itself about what happens
    /// to the window in it. Eighths, ninths, twelfths and sixteenths keep their
    /// place in reading order, so the second cell is still the second cell.
    /// Sixths instead follow the cell around as the grid turns, which lands the
    /// top-center sixth in the middle-left of a portrait screen. Both are
    /// reproduced here rather than picked between, so a menu item does what the
    /// same item in Rectangle does.
    static func cell(_ index: Int, columns: Int, rows: Int, keepsReadingOrder: Bool) -> ScreenRegion {
        let landscape = unitCell(index, columns: columns, rows: rows)
        let portrait = keepsReadingOrder
            ? unitCell(index, columns: rows, rows: columns)
            : transposed(landscape)
        return ScreenRegion(landscape: landscape, portrait: portrait)
    }

    /// What the menu icon draws: always the wide-screen version, which is what
    /// the icon shape itself implies.
    var iconRect: CGRect { landscape }

    /// The region in screen coordinates.
    ///
    /// Edges are rounded rather than sizes, so neighbouring regions meet
    /// exactly and a region touching the edge of the screen lands on it — no
    /// stray pixel column between two halves on an odd-width display.
    func rect(in bounds: CGRect) -> CGRect {
        let unit = bounds.height > bounds.width ? portrait : landscape

        let left = (bounds.minX + unit.minX * bounds.width).rounded()
        let right = (bounds.minX + unit.maxX * bounds.width).rounded()
        let top = (bounds.minY + unit.minY * bounds.height).rounded()
        let bottom = (bounds.minY + unit.maxY * bounds.height).rounded()
        return CGRect(x: left, y: top, width: right - left, height: bottom - top)
    }

    private static func unitCell(_ index: Int, columns: Int, rows: Int) -> CGRect {
        CGRect(x: CGFloat(index % columns) / CGFloat(columns),
               y: CGFloat(index / columns) / CGFloat(rows),
               width: 1 / CGFloat(columns),
               height: 1 / CGFloat(rows))
    }

    private static func transposed(_ rect: CGRect) -> CGRect {
        CGRect(x: rect.minY, y: rect.minX, width: rect.height, height: rect.width)
    }
}

/// The grids Rectangle cuts a screen into. Sixths sit in its menu by default;
/// the rest are the "additional sizes" it keeps behind a preference.
enum WindowGrid: Hashable, CaseIterable {
    case sixths, eighths, ninths, twelfths, sixteenths

    var columns: Int {
        switch self {
        case .sixths, .ninths: return 3
        case .eighths, .twelfths, .sixteenths: return 4
        }
    }

    var rows: Int {
        switch self {
        case .sixths, .eighths: return 2
        case .ninths, .twelfths: return 3
        case .sixteenths: return 4
        }
    }

    var cellCount: Int { columns * rows }

    /// Sixths are the one grid whose cells travel with the grid when it turns.
    var portraitKeepsReadingOrder: Bool { self != .sixths }

    /// What one cell is called: "Top Left **Sixth**".
    var cellNoun: String {
        switch self {
        case .sixths:     return "Sixth"
        case .eighths:    return "Eighth"
        case .ninths:     return "Ninth"
        case .twelfths:   return "Twelfth"
        case .sixteenths: return "Sixteenth"
        }
    }

    /// The submenu these cells live under.
    var menuTitle: String { cellNoun + "s" }

    var actions: [SnapAction] {
        (0..<cellCount).map { .cell(self, index: $0) }
    }

    /// Rectangle's names for the columns of a grid this wide, and the rows of
    /// one this tall — "Top Center Left Eighth" is row 0 of 2, column 1 of 4.
    private static let columnNames: [Int: [String]] = [
        2: ["Left", "Right"],
        3: ["Left", "Center", "Right"],
        4: ["Left", "Center Left", "Center Right", "Right"],
    ]

    private static let rowNames: [Int: [String]] = [
        2: ["Top", "Bottom"],
        3: ["Top", "Middle", "Bottom"],
        4: ["Top", "Upper Middle", "Lower Middle", "Bottom"],
    ]

    /// Cells are named for where they sit on a wide screen, which is the name
    /// Rectangle keeps using on a tall one.
    func title(forCell index: Int) -> String {
        let column = Self.columnNames[columns]?[index % columns] ?? ""
        let row = Self.rowNames[rows]?[min(index / columns, rows - 1)] ?? ""
        return "\(row) \(column) \(cellNoun)"
    }
}
