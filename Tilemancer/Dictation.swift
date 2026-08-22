import AVFoundation
import AppKit
import Observation

/// Hold Fn, talk, let go: what you said is typed where the cursor is.
///
/// The key works two ways, and which one you get is decided by how long you
/// hold it. Hold it down and it records until you let go, which suits a
/// sentence you already have in your head. Tap it and the recording stays on
/// without you — talk for as long as you like, then tap again to end it. One
/// key, and you never have to decide in advance which kind of dictation this
/// is going to be.
///
/// The text goes into whatever app you were already in, which is the point of
/// dictating rather than opening something to dictate into.
@Observable
@MainActor
final class Dictation {

    static let shared = Dictation()

    enum State: Equatable {
        case idle
        /// Fetching the model, 0 to 1.
        case downloading(Double)
        case recording
        case transcribing
        case failed(String)
    }

    private(set) var state: State = .idle

    /// How loud the microphone is, 0 to 1, for the recorder to draw.
    private(set) var level: Float = 0

    /// A press shorter than this latches the recording on instead of ending
    /// it. Long enough that letting go of a deliberate hold never latches by
    /// accident, short enough that a tap never feels like a wait.
    private static let latchingPress: TimeInterval = 1.0

    /// Less audio than this is a slip rather than a sentence. Whisper given a
    /// fifth of a second of room tone invents a plausible line to fill it.
    private static let shortestRecording: TimeInterval = 0.35

    /// Below this a recording is a quiet room and is not worth asking about.
    ///
    /// Whisper does not return nothing when it hears nothing. It returns its
    /// best guess at what a transcript of that silence would be, and on room
    /// tone the guess is usually "Thank you." — which then gets typed into
    /// whatever you were writing. No filter on the text can catch that, because
    /// it is a real sentence you might really have said. It has to be caught
    /// before Whisper is asked.
    ///
    /// Measured rather than guessed, on this machine: a quiet room reaches
    /// 0.005 in its loudest tenth of a second, and ordinary speech reaches
    /// 0.040. This sits between them, twice the room and a third of the speech.
    /// Every recording logs what it measured, so the day something is wrongly
    /// dropped there is a number to move rather than a hunch.
    private static let silenceFloor: Float = 0.012

    private let microphone = Microphone()
    private let transcriber = Transcriber()
    private var shortcut: DictationShortcut?
    // Stored rather than made on demand: `@Observable` turns stored properties
    // into computed ones, and a `lazy` property cannot survive that.
    private var cancelShortcut: CancelShortcut?
    private var levelTimer: Timer?
    /// When the key went down, which decides whether letting go ends the
    /// recording or latches it on.
    private var pressedAt: Date?
    /// Whether the recording is running without the key held.
    private var isLatched = false

    private init() {}

    /// Installs the key watcher. Called once, at launch.
    func start() {
        let shortcut = DictationShortcut(
            began: { [weak self] in self?.keyWentDown() },
            ended: { [weak self] in self?.keyWentUp() }
        )
        shortcut.start()
        self.shortcut = shortcut

        // Built now, switched on only while a dictation is running.
        cancelShortcut = CancelShortcut { [weak self] in self?.cancel() }
    }

    /// Gives the model back before the app quits.
    ///
    /// Synchronous on purpose. ggml frees its Metal device in a static
    /// destructor at exit and asserts that nothing still holds a resource set,
    /// so the context has to be gone before `main` returns — an unload left
    /// running in a task would not finish in time, and the app would abort on
    /// the way out.
    func shutDown() {
        shortcut?.stop()
        cancelShortcut?.stop()

        let transcriber = self.transcriber
        let finished = DispatchSemaphore(value: 0)
        Task.detached {
            await transcriber.unload()
            finished.signal()
        }
        // A transcription in flight has to end first, and quitting should not
        // wait on it forever.
        _ = finished.wait(timeout: .now() + 5)
    }

    // MARK: - Holding the key

    private func keyWentDown() {
        // The key coming down on a latched recording is what ends it. This is
        // the second tap.
        if state == .recording, isLatched {
            finish()
            return
        }

        // A hold while the last one is still being transcribed is ignored
        // rather than queued: two transcripts arriving in the same text field
        // out of order is worse than one going missing.
        guard state == .idle || isShowingFailure else { return }

        guard hasMicrophoneAccess() else { return }

        guard SpeechModel.shared.isReady else {
            fetchModel()
            return
        }

        // Before the microphone opens, so the chime is not part of what gets
        // transcribed, and so it lands at the moment you can start talking.
        Chime.recordingStarted()

        do {
            try microphone.start()
        } catch {
            show(failure: error.localizedDescription)
            return
        }

        pressedAt = Date()
        isLatched = false
        state = .recording
        DictationStatusItem.shared.show()
        startWatchingLevel()
        // Only while the microphone is open, so Escape belongs to whatever app
        // is in front the rest of the time.
        cancelShortcut?.start()
    }

    private func keyWentUp() {
        // Nothing to do for the release of the tap that ended a latched
        // recording, or for a stray release while it runs latched.
        guard state == .recording, !isLatched else { return }

        let held = pressedAt.map { Date().timeIntervalSince($0) } ?? 0
        guard held >= Self.latchingPress else {
            // Too quick to have been a hold, so it was a tap: keep recording
            // and wait for the next one.
            isLatched = true
            CaptureLog.write("fn tapped — recording stays on until the next tap")
            return
        }

        finish()
    }

    /// Throws the recording away.
    ///
    /// Only while the microphone is still open. Once Whisper has the audio the
    /// work is a single call that cannot be interrupted part way, and a cancel
    /// that sometimes pastes anyway would be worse than no cancel at all.
    private func cancel() {
        guard state == .recording else { return }

        stopWatchingLevel()
        cancelShortcut?.stop()
        _ = microphone.stop()
        pressedAt = nil
        isLatched = false
        state = .idle
        DictationStatusItem.shared.hide()
        Chime.cancelled()
        CaptureLog.write("escape — recording thrown away")
    }

    /// Stops the microphone and sends what it captured to be transcribed.
    private func finish() {
        stopWatchingLevel()
        cancelShortcut?.stop()
        let samples = microphone.stop()
        pressedAt = nil
        isLatched = false

        let recorded = Double(samples.count) / Microphone.sampleRate
        guard recorded >= Self.shortestRecording else {
            CaptureLog.write("recorded \(String(format: "%.2f", recorded))s — too short to be speech")
            state = .idle
            DictationStatusItem.shared.hide()
            return
        }

        let loudness = Self.loudness(of: samples)
        CaptureLog.write(String(format: "recorded %.1fs, loudest moment %.4f (floor %.4f)",
                                recorded, loudness, Self.silenceFloor))

        guard loudness >= Self.silenceFloor else {
            CaptureLog.write("nothing was said — thrown away without asking Whisper")
            state = .idle
            DictationStatusItem.shared.hide()
            return
        }

        state = .transcribing

        Task { await transcribe(samples) }
    }

    private func transcribe(_ samples: [Float]) async {
        let started = Date()
        do {
            // The model is read from disk on the first dictation of the run and
            // stays loaded after, so only the first one waits for it.
            try await transcriber.load(from: SpeechModel.shared.url)
            let text = try await transcriber.transcribe(samples)

            CaptureLog.write("transcribed in \(String(format: "%.1f", Date().timeIntervalSince(started)))s: "
                             + "\(text.count) characters")

            guard !text.isEmpty else {
                state = .idle
                DictationStatusItem.shared.hide()
                return
            }

            state = .idle
            DictationStatusItem.shared.hide()
            // Said just before the text appears, so the sound and the paste
            // read as one event rather than two.
            Chime.transcriptReady()
            TextInsertion.atCursor(text)
        } catch {
            show(failure: error.localizedDescription)
        }
    }

    /// The loudest tenth of a second in a recording.
    ///
    /// The loudest moment rather than the average of the whole thing. Someone
    /// who holds the key, thinks for two seconds and then says one word has a
    /// recording that is mostly silence — averaged, it looks like silence and
    /// gets thrown away with the word still in it. The loudest moment finds the
    /// word. A tenth of a second because that is about the length of a syllable:
    /// short enough that one word registers, long enough that a single click or
    /// a knock on the desk is averaged back down.
    private static func loudness(of samples: [Float]) -> Float {
        guard !samples.isEmpty else { return 0 }

        let window = Int(Microphone.sampleRate / 10)
        guard samples.count >= window else { return rms(of: samples[...]) }

        var loudest: Float = 0
        var start = 0
        // Overlapping by half, so a syllable falling across a boundary is still
        // measured whole by one window or the other.
        while start + window <= samples.count {
            loudest = max(loudest, rms(of: samples[start..<(start + window)]))
            start += window / 2
        }
        return loudest
    }

    private static func rms(of samples: ArraySlice<Float>) -> Float {
        guard !samples.isEmpty else { return 0 }
        var sum: Float = 0
        for sample in samples { sum += sample * sample }
        return (sum / Float(samples.count)).squareRoot()
    }

    // MARK: - The model

    private func fetchModel() {
        guard !SpeechModel.shared.isDownloading else { return }

        state = .downloading(0)
        DictationStatusItem.shared.show()

        DictationStatusItem.shared.explain("Downloading the speech model")
        SpeechModel.shared.download { [weak self] fraction in
            guard let self, case .downloading = self.state else { return }
            self.state = .downloading(fraction)
            // The icon shows the progress as five filling bars, which is enough
            // to see it moving but not enough to read. The number goes here.
            DictationStatusItem.shared.explain(
                "Downloading the speech model — \(Int(fraction * 100))%")
        } completion: { [weak self] result in
            guard let self else { return }
            switch result {
            case .success:
                // Not recorded into: the key was released long ago. The next
                // hold is the one that dictates.
                self.state = .idle
                DictationStatusItem.shared.hide()
            case .failure(let error):
                self.show(failure: error.localizedDescription)
            }
        }
    }

    // MARK: - Permission

    /// True once the microphone is ours to use.
    ///
    /// The first hold spends itself on the permission dialog — there is nothing
    /// to record until it is answered — and the hold after it records.
    private func hasMicrophoneAccess() -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            return true
        case .notDetermined:
            CaptureLog.write("asking for the microphone")
            AVCaptureDevice.requestAccess(for: .audio) { _ in }
            return false
        default:
            show(failure: "Tilemancer needs the microphone")
            CaptureLog.write("microphone access denied — System Settings › Privacy & Security › Microphone")
            return false
        }
    }

    // MARK: - Showing what is happening

    private var isShowingFailure: Bool {
        if case .failed = state { return true }
        return false
    }

    private func show(failure message: String) {
        CaptureLog.write("dictation failed: \(message)")
        stopWatchingLevel()
        cancelShortcut?.stop()
        _ = microphone.stop()
        pressedAt = nil
        isLatched = false
        state = .failed(message)
        DictationStatusItem.shared.show()
        // The menu bar has room for "Failed" and no more, so the reason is put
        // where hovering it will find it.
        DictationStatusItem.shared.explain(message)

        // Long enough to read, short enough not to sit in the way.
        Task {
            try? await Task.sleep(for: .seconds(3))
            guard self.isShowingFailure else { return }
            self.state = .idle
            DictationStatusItem.shared.explain(nil)
            DictationStatusItem.shared.hide()
        }
    }

    private func startWatchingLevel() {
        levelTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
            // Scheduled from the main actor, so it fires there: the meter can
            // be read straight through rather than hopped onto a task, which
            // would show the level a frame or two late.
            MainActor.assumeIsolated {
                guard let self, self.state == .recording else { return }
                self.level = self.microphone.level
            }
        }
    }

    private func stopWatchingLevel() {
        levelTimer?.invalidate()
        levelTimer = nil
        level = 0
    }
}
