import AppKit
import Observation

/// One clipped thing: a prompt, a link, a finding.
struct Clip: Identifiable, Codable, Hashable {
    var id = UUID()
    var text: String
    /// The app it was clipped from, which is also the category it files under.
    var category: String
    var created = Date()
    /// Checked off once it has been used.
    var isDone = false
}

/// Everything clipped, and the file it lives in.
///
/// Local only: a JSON file in Application Support, no account and nothing
/// leaving the Mac. The file is small and rewritten whole on every change,
/// which keeps it in a format you can read and edit yourself.
@Observable
final class Clipboard {

    static let shared = Clipboard()

    private(set) var clips: [Clip] = []

    /// Set after a copy so the row can say so.
    var lastCopied: Clip.ID?

    /// Whether the panel should put the cursor in its field when it opens: an
    /// empty summon wants to type, a capture does not.
    var focusField = false

    /// What a clip typed into the panel itself files under.
    static let typedCategory = "Notes"

    private let file: URL

    private init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let directory = support.appendingPathComponent("Tilemancer", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        file = directory.appendingPathComponent("clipboard.json")
        load()
    }

    // MARK: - Reading

    /// Clips grouped by the app they came from, each group newest first, the
    /// groups themselves ordered by whichever was clipped most recently.
    func categories(matching query: String = "") -> [(name: String, clips: [Clip])] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let visible = trimmed.isEmpty
            ? clips
            : clips.filter { $0.text.localizedCaseInsensitiveContains(trimmed) }

        var order: [String] = []
        var grouped: [String: [Clip]] = [:]
        for clip in visible.sorted(by: { $0.created > $1.created }) {
            if grouped[clip.category] == nil { order.append(clip.category) }
            grouped[clip.category, default: []].append(clip)
        }
        return order.map { ($0, grouped[$0] ?? []) }
    }

    /// Every bucket that currently holds something, in the order the panel
    /// shows them.
    var categoryNames: [String] {
        categories().map(\.name)
    }

    // MARK: - Editing

    /// Files everything in one bucket under another name. Naming a bucket that
    /// already exists merges the two, which is also how a clip gets moved from
    /// one to the other.
    func rename(_ category: String, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != category else { return }

        for index in clips.indices where clips[index].category == category {
            clips[index].category = trimmed
        }
        save()
    }

    /// Files `text` under `category`, ignoring blank input.
    @discardableResult
    func add(_ text: String, from category: String) -> Clip? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        // Clipping the same text again moves it back to the top rather than
        // filling the list with copies of itself — which matters now that the
        // last resort is "whatever is on the clipboard", a thing that doesn't
        // change between one clip and the next.
        if let index = clips.firstIndex(where: { $0.text == trimmed && $0.category == category }) {
            let existing = clips.remove(at: index)
            clips.insert(existing, at: 0)
            save()
            return existing
        }

        let clip = Clip(text: trimmed, category: category)
        clips.insert(clip, at: 0)
        save()
        return clip
    }

    func toggleDone(_ clip: Clip) {
        guard let index = clips.firstIndex(where: { $0.id == clip.id }) else { return }
        clips[index].isDone.toggle()
        save()
    }

    func delete(_ clip: Clip) {
        clips.removeAll { $0.id == clip.id }
        save()
    }

    func clearDone() {
        clips.removeAll { $0.isDone }
        save()
    }

    /// Puts a clip back on the system pasteboard, ready to paste wherever it is
    /// going.
    func copy(_ clip: Clip) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(clip.text, forType: .string)
        lastCopied = clip.id
    }

    // MARK: - File

    private func load() {
        guard let data = try? Data(contentsOf: file) else { return }
        clips = (try? JSONDecoder().decode([Clip].self, from: data)) ?? []
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(clips) else { return }
        try? data.write(to: file, options: .atomic)
    }
}
