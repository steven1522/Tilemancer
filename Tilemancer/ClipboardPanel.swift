import AppKit
import SwiftUI

/// The floating window the clipboard lives in.
///
/// A panel rather than a window: it floats above other apps, stays put when
/// they come forward, and can be summoned over a full-screen Space — which is
/// the point, since the idea is to keep something without leaving what you are
/// doing.
@MainActor
final class ClipboardPanel {

    static let shared = ClipboardPanel()

    private var panel: NSPanel?

    /// Where the panel's frame is remembered between launches.
    private static let frameName = NSWindow.FrameAutosaveName("TilemancerClipboardPanel")

    private init() {}

    /// What three taps on Shift do: clip the selection if there is one,
    /// filed under the app it came from, otherwise open ready to type.
    func capture() {
        // Read the front app before showing anything, or the answer becomes
        // Tilemancer.
        let frontmost = NSWorkspace.shared.frontmostApplication
        let source = frontmost?.localizedName ?? "Clipped"
        CaptureLog.write("triggered, front app is \(source)")

        // Tapping Shift while the panel itself has the keyboard has
        // nothing to clip — the selection it would read is our own search
        // field. Treat it as a request to bring the panel up.
        guard frontmost?.processIdentifier != ProcessInfo.processInfo.processIdentifier else {
            CaptureLog.write("panel already had focus — showing it instead")
            show(focusingField: true)
            return
        }

        if let selection = SelectionCapture.text() {
            Clipboard.shared.add(selection, from: source)
            show(focusingField: false)
        } else {
            show(focusingField: true)
        }
    }

    /// The menu item: show it if it is hidden, hide it if it is showing.
    func toggle() {
        if panel?.isVisible == true {
            panel?.orderOut(nil)
        } else {
            show(focusingField: true)
        }
    }

    private func show(focusingField: Bool) {
        // The panel keeps whatever frame it was left at, closed or open, and
        // remembers it between launches — it is only placed once, the first
        // time it is ever opened.
        let panel = self.panel ?? makePanel()
        self.panel = panel
        Clipboard.shared.focusField = focusingField

        // The app has no windows and no Dock icon, so it has to ask for the
        // keyboard explicitly before anything can be typed.
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
    }

    /// On the display the pointer is on, a little above centre — where the eye
    /// already is.
    private func position(_ panel: NSPanel) {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        guard let frame = screen?.visibleFrame else { return }

        let size = panel.frame.size
        panel.setFrameOrigin(CGPoint(x: (frame.midX - size.width / 2).rounded(),
                                     y: (frame.midY - size.height / 2 + frame.height * 0.08).rounded()))
    }

    private func makePanel() -> NSPanel {
        let panel = KeyPanel(contentRect: CGRect(x: 0, y: 0, width: 340, height: 460),
                             styleMask: [.titled, .closable, .resizable,
                                         .fullSizeContentView, .nonactivatingPanel],
                             backing: .buffered,
                             defer: false)
        panel.title = "Clipboard"
        panel.titlebarAppearsTransparent = true
        panel.titleVisibility = .hidden
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = true
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentViewController = NSHostingController(rootView: ClipboardView())
        // Assigning the controller resizes the panel to fit its view, so the
        // size it opens at has to be set afterwards.
        panel.setContentSize(CGSize(width: 340, height: 460))
        panel.minSize = CGSize(width: 280, height: 320)

        // Restoring the saved frame has to happen before the autosave name is
        // set, or setting the name writes the current frame over the saved one.
        if !panel.setFrameUsingName(Self.frameName) { position(panel) }
        panel.setFrameAutosaveName(Self.frameName)
        return panel
    }
}

/// A panel that takes the keyboard, which a plain one refuses to do, and closes
/// on Escape.
private final class KeyPanel: NSPanel {
    override var canBecomeKey: Bool { true }

    override func cancelOperation(_ sender: Any?) {
        orderOut(nil)
    }
}
