import AppKit
import SwiftUI

/// The recorder, which lives in the menu bar and only while you are dictating.
///
/// A status item rather than a window over the menu bar. A window has to be
/// placed by hand, and the one place that reads as "the top middle of the
/// screen" is exactly where the notch is — so a centred window is invisible on
/// the machine most likely to be running this. macOS places a status item among
/// the icons already up there, which can never collide with the notch and needs
/// no measuring.
///
/// It is added when a dictation starts and taken away when it ends, so the menu
/// bar is no busier than before the rest of the time. Tilemancer's own icon
/// stays where it is; this appears beside it.
@MainActor
final class DictationStatusItem {

    static let shared = DictationStatusItem()

    private var item: NSStatusItem?

    private init() {}

    func show() {
        guard item == nil else { return }

        // Variable length with the view pinned to the button's edges: the
        // width then comes from what the view actually draws, so the recording
        // dot takes a sliver and the download percentage takes what it needs,
        // instead of one fixed width leaving a hole in the menu bar.
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            let view = NSHostingView(rootView: DictationView())
            view.translatesAutoresizingMaskIntoConstraints = false
            button.addSubview(view)
            NSLayoutConstraint.activate([
                view.leadingAnchor.constraint(equalTo: button.leadingAnchor),
                view.trailingAnchor.constraint(equalTo: button.trailingAnchor),
                view.topAnchor.constraint(equalTo: button.topAnchor),
                view.bottomAnchor.constraint(equalTo: button.bottomAnchor),
            ])
        }
        self.item = item
    }

    func hide() {
        guard let item else { return }
        NSStatusBar.system.removeStatusItem(item)
        self.item = nil
    }

    /// What hovering the recorder says. Used for the reason a dictation failed,
    /// which is longer than the menu bar has room for.
    func explain(_ text: String?) {
        item?.button?.toolTip = text
    }
}
