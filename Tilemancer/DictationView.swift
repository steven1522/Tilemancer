import AppKit
import SwiftUI

/// The dictation icon in the menu bar.
///
/// One symbol, one size, one place. Recording and transcribing are the same
/// `waveform` glyph and differ only in what animates it, so the end of a
/// recording flows into the transcript being made rather than swapping one
/// arrangement for another. The width is fixed for every state, so the icons
/// either side of it never shift.
///
/// SF Symbols rather than bars drawn by hand. At menu bar size a hand-drawn bar
/// is two or three pixels wide and lands wherever the layout puts it, which is
/// how you get something that looks grainy next to the system's own icons. A
/// symbol is hinted for exactly this size and sits at the same weight as
/// everything else up there.
struct DictationView: View {

    @State private var dictation = Dictation.shared

    /// Matched to the system icons beside it rather than chosen: a waveform
    /// reads a little smaller than a filled glyph at the same point size.
    private static let waveform: CGFloat = 16
    private static let round: CGFloat = 15
    private static let triangle: CGFloat = 14

    /// How wide the waveform draws at that size. Stated rather than measured
    /// because the red fill is masked against it: the mask has to know the
    /// glyph's width to grow across exactly as much of it as the level asks for.
    private static let glyph: CGFloat = 22

    var body: some View {
        icon
            // The default for every state but recording, which paints itself.
            .foregroundStyle(.primary)
            .frame(width: Self.glyph, height: NSStatusBar.system.thickness)
            // The breathing room a menu bar icon is expected to leave.
            .padding(.horizontal, 3)
    }

    @ViewBuilder
    private var icon: some View {
        switch dictation.state {
        case .recording:
            level

        case .transcribing:
            // The same glyph in the same place, now moving on its own because
            // it has nothing left to listen to.
            Image(systemName: "waveform")
                .font(.system(size: Self.waveform))
                .symbolEffect(.variableColor.iterative.reversing, options: .repeating)

        case .downloading:
            Image(systemName: "arrow.down.circle")
                .font(.system(size: Self.round))
                .symbolEffect(.pulse, options: .repeating)

        case .failed:
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: Self.triangle))

        case .idle:
            // The icon is taken out of the menu bar when a dictation ends, so
            // this is only ever the instant between the two.
            Image(systemName: "waveform")
                .font(.system(size: Self.waveform))
        }
    }

    /// The waveform with its bars filling red as you talk.
    ///
    /// Two copies of the same symbol, one white and one red, with the red one
    /// masked to a strip that widens from the left as the level rises. Using
    /// the same symbol for both means the bars line up exactly — the red is the
    /// white glyph's own shape, so what changes is the colour of a bar and
    /// never its position or size.
    ///
    /// This is the reason the icon is not simply drawn red. A symbol shaded by
    /// its variable value fades the bars it is not lighting rather than leaving
    /// them alone, so colouring it that way tints the whole glyph. Masking
    /// leaves every unfilled bar exactly as white as it was.
    private var level: some View {
        ZStack {
            Image(systemName: "waveform")
                .foregroundStyle(.primary)
            Image(systemName: "waveform")
                .foregroundStyle(.red)
                .mask(alignment: .leading) {
                    Rectangle().frame(width: Self.glyph * CGFloat(dictation.level))
                }
        }
        .font(.system(size: Self.waveform))
        .animation(.linear(duration: 1.0 / 30), value: dictation.level)
    }
}
