import Foundation

/// The Whisper model file, and fetching it the first time.
///
/// Large-v3-turbo at full precision. Turbo is the distilled Whisper — a
/// four-layer decoder instead of thirty-two — which transcribes several times
/// faster than the full model for a difference you would struggle to find in
/// dictated speech. It is shipped unquantised because the compression exists
/// to fit the model on small machines, and paying accuracy for memory is a bad
/// trade on a Mac that has memory to spare.
///
/// 1.6 GB is too much to put in an app bundle, so it is fetched once, on the
/// first dictation, and kept in Application Support next to everything else
/// Tilemancer stores.
@MainActor
final class SpeechModel {

    static let shared = SpeechModel()

    private static let fileName = "ggml-large-v3-turbo.bin"

    private static let source = URL(string:
        "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/\(fileName)")!

    /// What the finished file measures. A file that stops short — a closed lid,
    /// a dropped connection — would otherwise sit there looking complete and
    /// fail to load on every dictation from then on.
    private static let expectedSize: Int64 = 1_624_555_275

    let url: URL

    private var task: URLSessionDownloadTask?
    private var progress: ((Double) -> Void)?
    private var completion: ((Result<URL, Error>) -> Void)?
    private lazy var session: URLSession = {
        let delegate = DownloadDelegate(model: self)
        return URLSession(configuration: .default, delegate: delegate, delegateQueue: nil)
    }()

    private init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let directory = support.appendingPathComponent("Tilemancer", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        url = directory.appendingPathComponent(Self.fileName)
    }

    var isReady: Bool {
        guard let size = try? FileManager.default
            .attributesOfItem(atPath: url.path)[.size] as? Int64 else { return false }
        return size == Self.expectedSize
    }

    var isDownloading: Bool { task != nil }

    /// Fetches the model, reporting how far along it is from 0 to 1.
    func download(progress: @escaping (Double) -> Void,
                  completion: @escaping (Result<URL, Error>) -> Void) {
        guard task == nil else { return }

        // A file of the wrong size is a previous attempt that didn't finish.
        if FileManager.default.fileExists(atPath: url.path), !isReady {
            CaptureLog.write("speech model was incomplete — fetching it again")
            try? FileManager.default.removeItem(at: url)
        }

        self.progress = progress
        self.completion = completion

        CaptureLog.write("downloading the speech model")
        let task = session.downloadTask(with: Self.source)
        self.task = task
        task.resume()
    }

    // MARK: - Called back by the delegate

    fileprivate func report(_ fraction: Double) {
        progress?(fraction)
    }

    fileprivate func finish(_ temporary: URL) {
        // The delegate's file is deleted the moment it returns, so it has to be
        // moved here rather than later.
        do {
            try? FileManager.default.removeItem(at: url)
            try FileManager.default.moveItem(at: temporary, to: url)
        } catch {
            settle(.failure(error))
            return
        }

        guard isReady else {
            let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int64) ?? 0
            CaptureLog.write("speech model came back \(size) bytes, expected \(Self.expectedSize)")
            try? FileManager.default.removeItem(at: url)
            settle(.failure(Failure.incomplete))
            return
        }

        CaptureLog.write("speech model ready")
        settle(.success(url))
    }

    fileprivate func fail(_ error: Error) {
        CaptureLog.write("speech model download failed: \(error.localizedDescription)")
        settle(.failure(error))
    }

    private func settle(_ result: Result<URL, Error>) {
        let completion = self.completion
        task = nil
        self.progress = nil
        self.completion = nil
        completion?(result)
    }

    enum Failure: LocalizedError {
        case incomplete
        var errorDescription: String? { "The speech model didn't download completely" }
    }
}

/// URLSession calls back on its own queue, so every message is handed to the
/// main actor before it touches the model.
private final class DownloadDelegate: NSObject, URLSessionDownloadDelegate {

    private let model: SpeechModel

    init(model: SpeechModel) {
        self.model = model
    }

    func urlSession(_ session: URLSession,
                    downloadTask: URLSessionDownloadTask,
                    didWriteData bytesWritten: Int64,
                    totalBytesWritten: Int64,
                    totalBytesExpectedToWrite: Int64) {
        guard totalBytesExpectedToWrite > 0 else { return }
        let fraction = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
        Task { @MainActor in model.report(fraction) }
    }

    func urlSession(_ session: URLSession,
                    downloadTask: URLSessionDownloadTask,
                    didFinishDownloadingTo location: URL) {
        // Moved synchronously, on this thread: the file is gone as soon as this
        // returns, so it cannot wait for a hop to the main actor.
        let staged = location.appendingPathExtension("staged")
        try? FileManager.default.removeItem(at: staged)
        do {
            try FileManager.default.moveItem(at: location, to: staged)
        } catch {
            Task { @MainActor in model.fail(error) }
            return
        }
        Task { @MainActor in model.finish(staged) }
    }

    func urlSession(_ session: URLSession,
                    task: URLSessionTask,
                    didCompleteWithError error: Error?) {
        guard let error else { return }
        Task { @MainActor in model.fail(error) }
    }
}
