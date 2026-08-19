import AppKit

/// One window's destination.
struct WindowPlacement {
    let element: AXUIElement
    let frame: CGRect
}

/// Everything Tilemancer can do in one click.
///
/// Deliberately limited to arrangements that act on *many* windows at once.
/// Rectangle's ~60 other actions (halves, thirds, sixths, eighths, ninths…) all
/// snap the single focused window and belong on a keyboard shortcut, not in a
/// one-click menu.
enum Arrangement: Hashable, Identifiable {
    /// The headline action. Each app tiles the *whole* screen across its own
    /// windows, and the apps overlay one another. The associated value is the
    /// minimum number of divisions, which caps how large any one window gets:
    /// `castPerApp(3)` never gives a window more than a third of the screen.
    case castPerApp(Int)
    /// Tile every window into one shared grid. Rectangle: `tile-all`.
    case tileAll
    /// Tile into at most N regions, cascading any overflow inside each region.
    case tileGroups(Int)
    /// Tile only the frontmost app's windows. Rectangle: `tile-active-app`.
    case tileFrontApp
    /// Stagger every window diagonally. Rectangle: `cascade-all`.
    case cascadeAll
    /// One cascade per app, the stacks tiled across the screen.
    case cascadeByApp
    /// Stagger only the frontmost app's windows. Rectangle: `cascade-active-app`.
    case cascadeFrontApp
    /// Swap window positions end for end. Rectangle: `reverse-all`.
    case reverseAll

    var id: Self { self }

    var title: String {
        switch self {
        case .castPerApp(let divisions):
            // Named for the ceiling they impose, not the resulting size: an app
            // with more windows than divisions still subdivides further.
            switch divisions {
            case 1:  return "Up to Full Screen"
            case 2:  return "Up to Half"
            case 3:  return "Up to a Third"
            case 4:  return "Up to a Quarter"
            default: return "Up to 1/\(divisions)"
            }
        case .tileAll:          return "Tile All Together"
        case .tileGroups(let n): return "Group into \(n)"
        case .tileFrontApp:     return "Tile Front App"
        case .cascadeAll:       return "Cascade"
        case .cascadeByApp:     return "Cascade by App"
        case .cascadeFrontApp:  return "Cascade Front App"
        case .reverseAll:       return "Reverse"
        }
    }

    /// Front-app actions leave every other window untouched.
    var isScopedToFrontApp: Bool {
        switch self {
        case .tileFrontApp, .cascadeFrontApp: return true
        default: return false
        }
    }

    /// Where each window should end up. `windows` is front-to-back and already
    /// narrowed to a single display; `bounds` is that display's usable area.
    func placements(for windows: [DiscoveredWindow], in bounds: CGRect) -> [WindowPlacement] {
        guard !windows.isEmpty else { return [] }

        switch self {
        case .castPerApp(let minimumDivisions):
            return castPerAppPlacements(for: windows, in: bounds,
                                        minimumDivisions: max(1, minimumDivisions))

        case .tileAll, .tileFrontApp:
            let slots = TileGrid.slots(count: windows.count, in: bounds)
            return zip(windows, slots).map { WindowPlacement(element: $0.element, frame: $1) }

        case .tileGroups(let requested):
            return groupedPlacements(for: windows, in: bounds, regionCount: min(windows.count, requested))

        case .cascadeAll, .cascadeFrontApp:
            let region = bounds.insetBy(dx: TileGrid.outerMargin, dy: TileGrid.outerMargin)
            return CascadeLayout.placements(for: windows, in: region)

        case .cascadeByApp:
            return cascadeByAppPlacements(for: windows, in: bounds)

        case .reverseAll:
            // Windows keep their frames but trade them with their opposite
            // number, flipping the arrangement without re-tiling it.
            return zip(windows, windows.reversed()).map {
                WindowPlacement(element: $0.element, frame: $1.frame)
            }
        }
    }

    // MARK: - Cast

    /// Gives every app the full screen, divided by that app's own window count.
    ///
    /// Three Chrome windows split the screen into thirds; five Terminal windows
    /// split it into an even 3x2; both tilings occupy the same screen and simply
    /// overlay each other, so no app is punished for another app's window count.
    /// Tiling all windows into one shared grid instead makes everything tiny as
    /// soon as a few apps are open.
    ///
    /// `minimumDivisions` sets the floor on how many pieces the screen is cut
    /// into, which is the same thing as a ceiling on window size: at 3, an app
    /// with a single window gets a third of the screen rather than all of it.
    /// Apps that don't fill their grid advance a shared cursor, so consecutive
    /// single-window apps land in the first, second, third slot and then wrap —
    /// they spread out instead of stacking up in the same corner.
    private func castPerAppPlacements(for windows: [DiscoveredWindow],
                                      in bounds: CGRect,
                                      minimumDivisions: Int) -> [WindowPlacement] {
        var placements: [WindowPlacement] = []
        var cursor = 0

        for (_, appWindows) in windowsGroupedByApp(windows) {
            let cells = TileGrid.uniformSlots(
                minimumCount: max(appWindows.count, minimumDivisions),
                in: bounds
            )
            guard !cells.isEmpty else { continue }

            // Never more windows than cells, so the rotation can't collide.
            for (offset, window) in appWindows.enumerated() {
                placements.append(WindowPlacement(element: window.element,
                                                  frame: cells[(cursor + offset) % cells.count]))
            }
            cursor = (cursor + appWindows.count) % cells.count
        }
        return placements
    }

    /// Windows bucketed by owning app, apps ordered by their frontmost window.
    private func windowsGroupedByApp(_ windows: [DiscoveredWindow]) -> [(pid: pid_t, windows: [DiscoveredWindow])] {
        var order: [pid_t] = []
        var byApp: [pid_t: [DiscoveredWindow]] = [:]
        for window in windows {
            if byApp[window.pid] == nil { order.append(window.pid) }
            byApp[window.pid, default: []].append(window)
        }
        return order.map { ($0, byApp[$0] ?? []) }
    }

    // MARK: - Group layouts

    /// Splits windows across `regionCount` tiled regions, cascading within each.
    ///
    /// Windows are dealt round-robin rather than in blocks so the N most recently
    /// used windows land one per region — each stays fully visible at the top of
    /// its own stack instead of being buried together in region one.
    private func groupedPlacements(for windows: [DiscoveredWindow],
                                   in bounds: CGRect,
                                   regionCount: Int) -> [WindowPlacement] {
        guard regionCount > 0 else { return [] }
        let regions = TileGrid.slots(count: regionCount, in: bounds)
        guard !regions.isEmpty else { return [] }

        var buckets: [[DiscoveredWindow]] = Array(repeating: [], count: regions.count)
        for (index, window) in windows.enumerated() {
            buckets[index % regions.count].append(window)
        }

        return zip(buckets, regions).flatMap { bucket, region in
            CascadeLayout.placements(for: bucket, in: region)
        }
    }

    /// One cascade per application, the cascades themselves tiled across the screen.
    ///
    /// This is the "all my terminals in one diagonal stack" arrangement: each app
    /// claims a region, sized and positioned by the same grid `Cast` uses.
    private func cascadeByAppPlacements(for windows: [DiscoveredWindow],
                                        in bounds: CGRect) -> [WindowPlacement] {
        // The app owning the frontmost window gets the first region.
        let groups = windowsGroupedByApp(windows)
        let regions = TileGrid.slots(count: groups.count, in: bounds)
        guard !regions.isEmpty else { return [] }

        return zip(groups, regions).flatMap { group, region in
            CascadeLayout.placements(for: group.windows, in: region)
        }
    }
}
