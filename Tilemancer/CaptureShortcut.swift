import AppKit

/// Watches for the Shift key being tapped three times in a row.
///
/// A shortcut made of a modifier alone can be pressed anywhere without a
/// keyboard conflict — no app binds "Shift", so nothing has to be given up for
/// it. The cost is that Shift is also pressed constantly while typing, so two
/// things separate deliberate taps from ordinary capitals: they must be close
/// together, and no other key may be pressed between them. Holding Shift to
/// type a capital letter therefore never fires it.
///
/// Three taps rather than two because two happen by accident — a shifted word
/// typed in a hurry, a capital retyped after a slip — and an accidental capture
/// is a keystroke sent into whatever app is in front.
final class CaptureShortcut {

    /// How many taps in a row it takes.
    private let taps = 3

    /// How close each tap has to be to the one before it.
    private let window: TimeInterval = 0.35

    private var count = 0
    private var lastTap: TimeInterval = 0
    private var monitors: [Any] = []
    private let action: () -> Void

    init(action: @escaping () -> Void) {
        self.action = action
    }

    func start() {
        // A global monitor sees other apps' events; a local one is needed as
        // well, or the shortcut stops working while Tilemancer's own panel is
        // in front.
        let mask: NSEvent.EventTypeMask = [.flagsChanged, .keyDown]
        monitors.append(NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] event in
            self?.handle(event)
        } as Any)
        monitors.append(NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
            self?.handle(event)
            return event
        } as Any)
    }

    func stop() {
        monitors.forEach { NSEvent.removeMonitor($0) }
        monitors.removeAll()
    }

    private func handle(_ event: NSEvent) {
        // Any ordinary keystroke means the Shift presses around it were part of
        // typing, not a shortcut.
        if event.type == .keyDown {
            count = 0
            lastTap = 0
            return
        }

        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        guard flags == .shift else {
            // Either Shift came up, or it was pressed alongside another
            // modifier — only the second of those cancels a run of taps.
            if !flags.isEmpty {
                count = 0
                lastTap = 0
            }
            return
        }

        let now = event.timestamp
        // A tap that arrives too late doesn't cancel anything: it starts the
        // run again, so three taps at a natural pace still work.
        count = (lastTap > 0 && now - lastTap <= window) ? count + 1 : 1
        lastTap = now

        guard count >= taps else { return }

        CaptureLog.write("shift tapped \(taps) times")
        count = 0
        lastTap = 0
        action()
    }
}
