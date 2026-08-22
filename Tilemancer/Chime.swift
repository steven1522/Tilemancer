import AVFoundation

/// The sounds a dictation makes.
///
/// Dictation is the one thing Tilemancer does whose result you cannot watch
/// happen — you are looking at the app you are dictating into, not at the menu
/// bar — so it is the one thing that speaks up. One sound says the microphone
/// is open and you can talk. One says the transcript is ready and is about to
/// appear. The last says the dictation was thrown away and nothing is coming.
///
/// `AVAudioPlayer` rather than `NSSound`, and prepared at launch rather than
/// loaded on demand: a sound that marks a moment has to arrive at that moment,
/// and reading a file from disk after the key is already down puts it late.
@MainActor
enum Chime {

    private static let start = player(named: "recstart", ofType: "mp3", volume: 0.7)
    private static let ready = player(named: "pastes", ofType: "mp3", volume: 0.7)
    private static let dropped = player(named: "esc", ofType: "wav", volume: 0.3)

    /// The microphone is open. Played before it opens, in fact, so the sound is
    /// not itself recorded, and so it lands at the moment you can start talking.
    static func recordingStarted() {
        play(start)
    }

    /// The transcript is about to be pasted.
    static func transcriptReady() {
        play(ready)
    }

    /// The dictation was abandoned and nothing will be pasted.
    static func cancelled() {
        play(dropped)
    }

    private static func play(_ player: AVAudioPlayer?) {
        guard let player else { return }
        // Rewound first, or a second dictation that starts before the sound has
        // finished would be silent.
        player.currentTime = 0
        player.play()
    }

    private static func player(named name: String, ofType type: String, volume: Float) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: type) else {
            CaptureLog.write("missing sound \(name).\(type)")
            return nil
        }
        let player = try? AVAudioPlayer(contentsOf: url)
        player?.volume = volume
        player?.prepareToPlay()
        return player
    }
}
