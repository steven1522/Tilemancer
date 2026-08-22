import Foundation
import whisper

/// Whisper, kept loaded between dictations.
///
/// An actor because whisper.cpp allows one thread in a context at a time, and
/// because loading the model reads 1.6 GB from disk — work that has no business
/// on the main thread while the recorder is on screen.
///
/// The model stays in memory once loaded. Reading it back for every dictation
/// would cost a second or two each time and defeat the point of a key you hold
/// for four seconds.
actor Transcriber {

    /// Whisper is asked for English rather than left to detect the language.
    ///
    /// Detection works from the opening seconds, and a dictation is often only
    /// a few seconds long — too little to be sure, and the failure is not a
    /// worse transcript but a confident one in the wrong language.
    private static let language = "en"

    private var context: OpaquePointer?

    deinit {
        if let context { whisper_free(context) }
    }

    var isLoaded: Bool { context != nil }

    /// Gives the model and its Metal buffers back before the app quits.
    ///
    /// Not housekeeping: ggml tears its Metal device down in a static
    /// destructor at exit, and that destructor asserts that nothing still holds
    /// a resource set. A context left loaded trips the assert and the app
    /// aborts on the way out — after dictation has been used, and only then,
    /// which is a confusing way to crash.
    func unload() {
        guard let context else { return }
        whisper_free(context)
        self.context = nil
    }

    func load(from url: URL) throws {
        guard context == nil else { return }

        var params = whisper_context_default_params()
        params.use_gpu = true
        // Flash attention is the faster of the two Metal paths and produces
        // the same transcript.
        params.flash_attn = true

        guard let loaded = whisper_init_from_file_with_params(url.path, params) else {
            throw Failure.couldNotLoadModel
        }
        context = loaded
    }

    /// The transcript, or an empty string if there was nothing to hear.
    func transcribe(_ samples: [Float]) throws -> String {
        guard let context else { throw Failure.couldNotLoadModel }

        var params = whisper_full_default_params(WHISPER_SAMPLING_GREEDY)
        // Leave the efficiency cores alone: they slow the batch down rather
        // than speed it up, because every thread waits on the slowest.
        params.n_threads = Int32(max(1, min(8, ProcessInfo.processInfo.activeProcessorCount - 4)))
        params.translate = false
        params.no_context = true       // each dictation stands alone
        params.no_timestamps = true    // nothing here shows them
        params.single_segment = false
        params.print_realtime = false
        params.print_progress = false
        params.print_timestamps = false
        params.print_special = false
        params.suppress_blank = true

        var result = ""
        var failed = false

        Self.language.withCString { language in
            params.language = language
            samples.withUnsafeBufferPointer { audio in
                failed = whisper_full(context, params, audio.baseAddress, Int32(audio.count)) != 0
            }
        }

        guard !failed else { throw Failure.transcriptionFailed }

        for segment in 0..<whisper_full_n_segments(context) {
            result += String(cString: whisper_full_get_segment_text(context, segment))
        }

        return Self.cleaned(result)
    }

    /// What Whisper writes when there was nothing to hear, which should never
    /// be typed.
    ///
    /// Given a stretch of near-silence it does not return nothing. It returns
    /// its best guess at what a transcript of silence looks like, and that
    /// takes two forms. One is a bracketed stage direction — `[BLANK_AUDIO]`,
    /// `(silence)`, `[MUSIC]`. The other is a scrap of punctuation: a full
    /// stop, a dash, an ellipsis, standing in for a sound it could not place.
    ///
    /// Both are caught by the same rule. Speech always puts letters or digits
    /// on the page; a transcript with none is not a transcript of speech, so
    /// nothing is typed at all.
    private static func cleaned(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.rangeOfCharacter(from: .alphanumerics) != nil else { return "" }

        let isAnnotation = (trimmed.hasPrefix("[") && trimmed.hasSuffix("]"))
            || (trimmed.hasPrefix("(") && trimmed.hasSuffix(")"))
        return isAnnotation ? "" : trimmed
    }

    enum Failure: LocalizedError {
        case couldNotLoadModel
        case transcriptionFailed

        var errorDescription: String? {
            switch self {
            case .couldNotLoadModel: "Could not load the speech model"
            case .transcriptionFailed: "Could not transcribe"
            }
        }
    }
}
