import AVFoundation

/// The microphone, recorded straight into the samples Whisper wants.
///
/// Whisper takes one channel of 32-bit float at 16 kHz and nothing else, while
/// the hardware hands over whatever it happens to run at — 44.1 or 48 kHz,
/// usually more than one channel. Converting inside the tap rather than
/// afterwards means only the converted samples are ever held: a minute of
/// speech is under 4 MB, so a dictation never has to touch the disk and there
/// is no temporary file to clean up if the app quits mid-sentence.
@MainActor
final class Microphone {

    enum Failure: LocalizedError {
        case noInputDevice
        case couldNotConvert

        var errorDescription: String? {
            switch self {
            case .noInputDevice: "No microphone"
            case .couldNotConvert: "Could not read the microphone"
            }
        }
    }

    /// What Whisper is built for. Anything else has to be resampled first.
    static let sampleRate = 16_000.0

    private let engine = AVAudioEngine()
    private var sink: Samples?

    /// How loud the microphone is right now, 0 to 1, for the recorder to show.
    var level: Float { sink?.level ?? 0 }

    func start() throws {
        let input = engine.inputNode
        let hardware = input.outputFormat(forBus: 0)
        // A Mac with no input selected reports a zero sample rate rather than
        // failing outright, and installing a tap on that traps.
        guard hardware.sampleRate > 0, hardware.channelCount > 0 else { throw Failure.noInputDevice }

        guard let target = AVAudioFormat(commonFormat: .pcmFormatFloat32,
                                         sampleRate: Self.sampleRate,
                                         channels: 1,
                                         interleaved: false),
              let converter = AVAudioConverter(from: hardware, to: target) else {
            throw Failure.couldNotConvert
        }

        let sink = Samples(converter: converter, target: target)
        self.sink = sink

        // The tap runs on a real-time audio thread, so it touches nothing but
        // the sink, which takes its own lock.
        input.installTap(onBus: 0, bufferSize: 4096, format: hardware) { buffer, _ in
            sink.take(buffer)
        }

        engine.prepare()
        do {
            try engine.start()
        } catch {
            input.removeTap(onBus: 0)
            self.sink = nil
            throw error
        }
    }

    /// Stops recording and hands back everything captured.
    func stop() -> [Float] {
        guard let sink else { return [] }
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        self.sink = nil
        return sink.collected()
    }
}

/// The samples captured so far, and the conversion that produces them.
///
/// Written from the audio thread and read from the main one, so everything it
/// holds sits behind a lock. `@unchecked Sendable` states that: the compiler
/// can't see that the lock covers every access, but it does.
private final class Samples: @unchecked Sendable {

    private let lock = NSLock()
    private let converter: AVAudioConverter
    private let target: AVAudioFormat
    private var samples: [Float] = []
    private var loudness: Float = 0

    init(converter: AVAudioConverter, target: AVAudioFormat) {
        self.converter = converter
        self.target = target
        // A converter carries resampling state from whatever it converted last.
        converter.reset()
        // A minute of speech, so a normal dictation never reallocates.
        samples.reserveCapacity(Int(Microphone.sampleRate) * 60)
    }

    func take(_ buffer: AVAudioPCMBuffer) {
        lock.lock()
        defer { lock.unlock() }

        let ratio = target.sampleRate / buffer.format.sampleRate
        // Rounded up, with room to spare: a resampler can emit a frame or two
        // more than the ratio suggests, and overrunning the buffer is fatal.
        let capacity = AVAudioFrameCount((Double(buffer.frameLength) * ratio).rounded(.up)) + 1024
        guard let converted = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: capacity) else { return }

        var supplied = false
        var error: NSError?
        converter.convert(to: converted, error: &error) { _, status in
            // The converter asks repeatedly until told there is no more; this
            // buffer is all there is for now.
            if supplied {
                status.pointee = .noDataNow
                return nil
            }
            supplied = true
            status.pointee = .haveData
            return buffer
        }

        guard error == nil, let channel = converted.floatChannelData?[0] else { return }
        let frames = Int(converted.frameLength)
        guard frames > 0 else { return }

        samples.append(contentsOf: UnsafeBufferPointer(start: channel, count: frames))

        // Root mean square rather than the highest sample: it tracks how loud
        // the speech sounds rather than jumping at every click and pop.
        var sum: Float = 0
        for i in 0..<frames { sum += channel[i] * channel[i] }
        let rms = (sum / Float(frames)).squareRoot()
        // Speech sits well below full scale, so a meter drawn straight from the
        // amplitude barely leaves the floor. Measured on this machine, ordinary
        // talking peaks around 0.04 — multiplied up, that reaches the top of
        // the scale, and anything quieter still has most of the range to move
        // through instead of being squashed into the first notch.
        loudness = min(1, rms * 24)
    }

    var level: Float {
        lock.lock()
        defer { lock.unlock() }
        return loudness
    }

    func collected() -> [Float] {
        lock.lock()
        defer { lock.unlock() }
        return samples
    }
}
