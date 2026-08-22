import AppKit

/// Puts text into whatever app is in front, where the cursor is.
///
/// By way of the pasteboard and a synthetic Command-V, which is the only route
/// that works everywhere. Typing the text out as keystrokes is the obvious
/// alternative and it is worse: it takes a noticeable moment for a sentence,
/// autocorrect and bracket-matching interfere with it, and any app with a
/// keystroke handler of its own sees a hundred separate events instead of one
/// paste.
///
/// The pasteboard is borrowed, not taken — what you had copied is put back.
enum TextInsertion {

    /// How long to let the paste land before the pasteboard is restored.
    ///
    /// Command-V is handled on the front app's own run loop, so the text has to
    /// stay on the pasteboard until it has been read. There is nothing to wait
    /// on the way capture can wait on a change count: no app announces that it
    /// has finished pasting.
    private static let settleTime: TimeInterval = 0.3

    static func atCursor(_ text: String) {
        guard AXIsProcessTrusted() else {
            CaptureLog.write("no accessibility trust — cannot paste the transcript")
            return
        }

        let pasteboard = NSPasteboard.general
        let saved = Pasteboard.snapshot(pasteboard)

        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)

        Pasteboard.waitForModifiersToClear()
        Pasteboard.pressCommand(Pasteboard.v)

        DispatchQueue.main.asyncAfter(deadline: .now() + settleTime) {
            Pasteboard.restore(saved, to: pasteboard)
        }
    }
}
