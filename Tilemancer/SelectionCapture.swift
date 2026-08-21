import AppKit

/// Reads whatever text is selected in the app that is in front.
///
/// Two ways, in order of politeness. Accessibility can usually just read the
/// selection, which disturbs nothing. Some apps expose no selection at all —
/// anything drawing its own text into a canvas, which includes VS Code's
/// terminal and so anything running inside it — and for those the only way to
/// get at the text is to ask the app to copy it and read the pasteboard, then
/// put the pasteboard back the way it was.
enum SelectionCapture {

    /// The selected text, or nil if there isn't any to be had.
    static func text() -> String? {
        if let selection = AX.selectedText() {
            CaptureLog.write("accessibility read \(selection.count) characters")
            return selection
        }

        // No second-guessing beyond this point. Asking an app whether anything
        // is selected sounds like the polite way to avoid sending a stray
        // Command-C, but the apps worth capturing from all lie about it:
        // Chrome, VS Code and Cursor answer for the hidden text area that holds
        // the keyboard, which reports an empty selection however much text is
        // highlighted in the canvas next to it. Believing them meant never
        // capturing from any of them.
        CaptureLog.write("no selection through accessibility (focus is \(AX.focusedRole() ?? "unknown")) — trying Command-C")
        if let copied = viaCopy() {
            CaptureLog.write("Command-C returned \(copied.count) characters")
            return copied
        }

        // Last resort: whatever is already on the clipboard.
        //
        // Some selections can't be reached by either route. A selection made
        // inside tmux on the far end of an ssh session belongs to tmux, not to
        // the terminal window on this Mac, so there is nothing here to read and
        // nothing for Command-C to copy. What tmux can do is push the text to
        // this machine's clipboard as it copies (its set-clipboard option,
        // carried by OSC 52), and then the text is already here — so if both
        // other routes come up empty, take what is on the clipboard.
        let existing = NSPasteboard.general.string(forType: .string)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        CaptureLog.write("Command-C returned nothing — falling back to the clipboard (\(existing?.count.description ?? "empty"))")
        return (existing?.isEmpty == false) ? existing : nil
    }

    // MARK: - The pasteboard route

    /// Presses Command-C in the front app, reads what lands, and restores what
    /// was on the pasteboard before.
    private static func viaCopy() -> String? {
        let pasteboard = NSPasteboard.general
        let saved = contents(of: pasteboard)
        let before = pasteboard.changeCount

        postCommandC()

        // Copying is not instant — the front app handles the keystroke on its
        // own run loop. Waiting on the change count rather than a fixed delay
        // keeps a fast app fast and gives a slow one room.
        let deadline = Date().addingTimeInterval(0.4)
        while Date() < deadline, pasteboard.changeCount == before {
            RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.01))
        }

        let copied = pasteboard.changeCount == before
            ? nil
            : pasteboard.string(forType: .string)
        CaptureLog.write("pasteboard change count \(before) → \(pasteboard.changeCount)")

        restore(saved, to: pasteboard)

        let trimmed = copied?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (trimmed?.isEmpty == false) ? trimmed : nil
    }

    private static func postCommandC() {
        // Shift was just tapped three times and may still be down; a synthetic
        // Command-C arriving with Shift held is Command-Shift-C, which is a
        // different command in most apps. So wait for the hardware modifiers to
        // clear before sending anything.
        let deadline = Date().addingTimeInterval(0.2)
        while Date() < deadline,
              NSEvent.modifierFlags.intersection(.deviceIndependentFlagsMask) != [] {
            RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.01))
        }

        let source = CGEventSource(stateID: .combinedSessionState)
        let c: CGKeyCode = 0x08

        guard let down = CGEvent(keyboardEventSource: source, virtualKey: c, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: c, keyDown: false) else { return }

        down.flags = .maskCommand
        up.flags = .maskCommand
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
    }

    // MARK: - Leaving the pasteboard as we found it

    private static func contents(of pasteboard: NSPasteboard) -> [[NSPasteboard.PasteboardType: Data]] {
        (pasteboard.pasteboardItems ?? []).map { item in
            var copy: [NSPasteboard.PasteboardType: Data] = [:]
            for type in item.types {
                if let data = item.data(forType: type) { copy[type] = data }
            }
            return copy
        }
    }

    private static func restore(_ saved: [[NSPasteboard.PasteboardType: Data]],
                                to pasteboard: NSPasteboard) {
        pasteboard.clearContents()
        guard !saved.isEmpty else { return }

        let items = saved.map { stored -> NSPasteboardItem in
            let item = NSPasteboardItem()
            for (type, data) in stored { item.setData(data, forType: type) }
            return item
        }
        pasteboard.writeObjects(items)
    }
}
