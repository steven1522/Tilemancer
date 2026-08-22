import AppKit

/// Saving what is on the pasteboard and putting it back.
///
/// Both of the things Tilemancer does with the pasteboard borrow it rather than
/// take it. Capture presses Command-C to read a selection an app will not hand
/// over any other way; dictation writes the transcript so it can press
/// Command-V. Neither is worth losing what you had copied, so both put it back.
///
/// Every representation is kept, not just the string. A copied image, file or
/// run of styled text offers several, and saving the string alone would hand
/// back a thinner version of what was there — or nothing at all.
enum Pasteboard {

    /// One entry per item, each holding that item's data under every type it
    /// was offered as.
    typealias Snapshot = [[NSPasteboard.PasteboardType: Data]]

    static func snapshot(_ pasteboard: NSPasteboard = .general) -> Snapshot {
        (pasteboard.pasteboardItems ?? []).map { item in
            var copy: [NSPasteboard.PasteboardType: Data] = [:]
            for type in item.types {
                if let data = item.data(forType: type) { copy[type] = data }
            }
            return copy
        }
    }

    static func restore(_ saved: Snapshot, to pasteboard: NSPasteboard = .general) {
        pasteboard.clearContents()
        guard !saved.isEmpty else { return }

        let items = saved.map { stored -> NSPasteboardItem in
            let item = NSPasteboardItem()
            for (type, data) in stored { item.setData(data, forType: type) }
            return item
        }
        pasteboard.writeObjects(items)
    }

    /// Holds until the hardware modifiers are up, so a synthetic Command-key
    /// press isn't read as a different shortcut.
    ///
    /// A shortcut made of modifiers alone leaves them down at the moment it
    /// fires: Command-C sent while Shift is still held is Command-Shift-C,
    /// which is something else entirely in most apps.
    static func waitForModifiersToClear(timeout: TimeInterval = 0.2) {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline,
              NSEvent.modifierFlags.intersection(.deviceIndependentFlagsMask) != [] {
            RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.01))
        }
    }

    /// Sends one keystroke with Command held to whatever app is in front.
    static func pressCommand(_ key: CGKeyCode) {
        let source = CGEventSource(stateID: .combinedSessionState)
        guard let down = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: false) else { return }

        down.flags = .maskCommand
        up.flags = .maskCommand
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
    }

    /// Virtual key codes for the two keys this app synthesises.
    static let c: CGKeyCode = 0x08
    static let v: CGKeyCode = 0x09
}
