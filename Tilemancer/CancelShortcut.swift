import AppKit

/// Watches for Escape while the microphone is open, and takes the key.
///
/// An event tap rather than an event monitor, because a monitor can only watch.
/// Escape pressed to abandon a dictation would still arrive at the app in
/// front, where it closes the sheet you were dictating into or throws away the
/// draft you were dictating — the cancel would cost you the thing you were
/// cancelling in favour of.
///
/// The tap only exists while a dictation is running. Escape is a key other
/// apps have real uses for, and holding onto it the rest of the time to catch
/// the fraction of a second it matters would be rude.
final class CancelShortcut {

    private static let escape: Int64 = 53

    private let cancelled: () -> Void
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?

    init(cancelled: @escaping () -> Void) {
        self.cancelled = cancelled
    }

    func start() {
        guard tap == nil else { return }
        guard AXIsProcessTrusted() else {
            CaptureLog.write("no accessibility trust — escape cannot cancel a dictation")
            return
        }

        let events = CGEventMask(1 << CGEventType.keyDown.rawValue)
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: events,
            callback: { _, type, event, context in
                guard let context else { return Unmanaged.passUnretained(event) }
                return Unmanaged<CancelShortcut>.fromOpaque(context)
                    .takeUnretainedValue()
                    .handle(type, event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            CaptureLog.write("could not watch for escape")
            return
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)

        self.tap = tap
        self.source = source
    }

    func stop() {
        guard let tap else { return }
        CGEvent.tapEnable(tap: tap, enable: false)
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        self.tap = nil
        self.source = nil
    }

    /// Runs on the main run loop, which is where the tap's source was added, so
    /// the main actor is already the one executing this.
    private nonisolated func handle(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
        // macOS switches a tap off if it ever answers too slowly, and says so
        // through the tap itself rather than by any other route.
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            MainActor.assumeIsolated {
                if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            }
            return Unmanaged.passUnretained(event)
        }

        guard type == .keyDown,
              event.getIntegerValueField(.keyboardEventKeycode) == Self.escape else {
            return Unmanaged.passUnretained(event)
        }

        MainActor.assumeIsolated { cancelled() }
        // Swallowed. The key did its job here.
        return nil
    }
}
