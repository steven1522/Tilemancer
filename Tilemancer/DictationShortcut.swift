import AppKit

/// Watches for the Fn key being held down.
///
/// Fn is the one key on a Mac keyboard that nothing else wants. It carries no
/// shortcuts of its own, no app binds it, and unlike Shift — which the
/// clipboard has to read three deliberate taps of, because Shift is pressed
/// constantly while typing — it is almost never pressed by accident. That makes
/// it the rare key that can simply be held.
///
/// It is only reported while macOS is set to do nothing else with it. If the
/// globe key is set to change the input source, show emoji or start Apple's own
/// dictation, that happens first and Tilemancer never sees the hold.
final class DictationShortcut {

    /// The Fn key's virtual key code. Every other key that reports itself as a
    /// function key — the arrows, Home, End, F1 to F12 — arrives as an ordinary
    /// key press, so matching on this alone is enough to tell Fn apart.
    private static let fnKeyCode: UInt16 = 0x3F

    private let began: () -> Void
    private let ended: () -> Void
    private var monitors: [Any] = []
    private var isDown = false

    init(began: @escaping () -> Void, ended: @escaping () -> Void) {
        self.began = began
        self.ended = ended
    }

    func start() {
        // A global monitor sees other apps' events; a local one is needed as
        // well, or holding Fn stops working whenever one of Tilemancer's own
        // panels happens to be in front.
        let mask: NSEvent.EventTypeMask = [.flagsChanged]
        monitors.append(NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] event in
            self?.handle(event)
        } as Any)
        monitors.append(NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
            self?.handle(event)
            return event
        } as Any)

        warnIfFnIsSpokenFor()
    }

    func stop() {
        monitors.forEach { NSEvent.removeMonitor($0) }
        monitors.removeAll()
    }

    private func handle(_ event: NSEvent) {
        guard event.keyCode == Self.fnKeyCode else { return }

        let down = event.modifierFlags
            .intersection(.deviceIndependentFlagsMask)
            .contains(.function)

        // macOS repeats flagsChanged for a held key on some keyboards; only the
        // edges are interesting.
        guard down != isDown else { return }
        isDown = down

        if down { began() } else { ended() }
    }

    /// Says so in the log when macOS has its own use for the key.
    ///
    /// Nothing can be done about it from here — it is a keyboard setting — but
    /// a hold that produces an emoji picker instead of a recorder is otherwise
    /// a mystery, and this names the cause.
    private func warnIfFnIsSpokenFor() {
        let usage = UserDefaults.standard
            .persistentDomain(forName: "com.apple.HIToolbox")?["AppleFnUsageType"] as? Int ?? 0
        guard usage != 0 else { return }

        let purpose = switch usage {
        case 1: "change the input source"
        case 2: "show the emoji picker"
        case 3: "start Apple's dictation"
        default: "do something else"
        }
        CaptureLog.write("the globe key is set to \(purpose) — hold-to-dictate may not reach Tilemancer. "
                         + "System Settings › Keyboard › Press 🌐 key to: Do Nothing")
    }
}
