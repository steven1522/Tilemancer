import AppKit
import SwiftUI

/// The panel's contents: a search field, the clips grouped by where they came
/// from, and a field at the bottom to add one by hand.
struct ClipboardView: View {

    @State private var clipboard = Clipboard.shared
    @State private var query = ""
    @State private var draft = ""
    /// The bucket being renamed, and what it is being renamed to.
    @State private var renaming: String?
    @State private var newName = ""
    @FocusState private var focus: Field?

    private enum Field { case search, draft }

    var body: some View {
        VStack(spacing: 0) {
            search
            clips
            add
        }
        // A hosting controller sizes its window to whatever the view asks for,
        // and none of this asks for anything in particular — without a stated
        // size the panel collapses to the width of the longest unbreakable
        // word. Ideal rather than fixed, so the panel stays resizable.
        .frame(minWidth: 280, idealWidth: 340, maxWidth: .infinity,
               minHeight: 320, idealHeight: 460, maxHeight: .infinity)
        // The background has to reach under the title bar. SwiftUI insets a
        // background by the window's safe area, which leaves the title bar
        // strip unpainted — and since the panel itself is clear, unpainted
        // means see-through.
        .background(PanelBackground().ignoresSafeArea())
        .onAppear { focus = clipboard.focusField ? .draft : nil }
        .alert("Rename Bucket", isPresented: renamingBinding) {
            TextField("Name", text: $newName)
            Button("Rename") {
                if let renaming { clipboard.rename(renaming, to: newName) }
                renaming = nil
            }
            Button("Cancel", role: .cancel) { renaming = nil }
        } message: {
            Text("Naming it after a bucket that already exists merges the two.")
        }
    }

    private var renamingBinding: Binding<Bool> {
        Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })
    }

    // MARK: - Search

    private var search: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            TextField("Search", text: $query)
                .textFieldStyle(.plain)
                .font(.system(size: 12))
                .focused($focus, equals: .search)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 7))
        .padding(10)
    }

    // MARK: - Clips

    private var clips: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                ForEach(clipboard.categories(matching: query), id: \.name) { category in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(category.name.uppercased())
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(.tertiary)
                            .padding(.leading, 4)
                            .padding(.vertical, 2)
                            // A label is a thin target; give the whole width of
                            // the row to the right-click.
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                            .contextMenu { categoryMenu(category.name) }

                        ForEach(category.clips) { clip in
                            row(clip)
                        }
                    }
                }

                if clipboard.clips.isEmpty {
                    Text("Tap ⇧ three times with text selected to clip it.")
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 40)
                }
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 10)
        }
        .frame(maxHeight: .infinity)
    }

    /// What right-clicking a bucket offers: send everything in it to another
    /// bucket, or give it a name of your own.
    @ViewBuilder
    private func categoryMenu(_ name: String) -> some View {
        let others = clipboard.categoryNames.filter { $0 != name }

        if !others.isEmpty {
            Menu("Move to") {
                ForEach(others, id: \.self) { destination in
                    Button(destination) { clipboard.rename(name, to: destination) }
                }
            }
        }

        Button("Rename…") {
            newName = name
            renaming = name
        }
    }

    private func row(_ clip: Clip) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Button {
                clipboard.toggleDone(clip)
            } label: {
                Image(systemName: clip.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 12))
                    .foregroundStyle(clip.isDone ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
            }
            .buttonStyle(.plain)

            Text(clip.text)
                .font(.system(size: 11))
                .lineLimit(3)
                .multilineTextAlignment(.leading)
                .foregroundStyle(clip.isDone ? .secondary : .primary)
                .strikethrough(clip.isDone, color: .secondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            if clipboard.lastCopied == clip.id {
                Text("Copied")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.tint)
            }
        }
        .padding(8)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 7))
        .contentShape(Rectangle())
        .contextMenu {
            Button("Copy") { clipboard.copy(clip) }
            Button(clip.isDone ? "Mark as Not Done" : "Mark as Done") { clipboard.toggleDone(clip) }
            Divider()
            Button("Delete") { clipboard.delete(clip) }
        }
    }

    // MARK: - Add

    private var add: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "circle")
                    .font(.system(size: 12))
                    .foregroundStyle(.quaternary)
                TextField("Add something to keep", text: $draft, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.system(size: 11))
                    .lineLimit(1...4)
                    .focused($focus, equals: .draft)
                    .onSubmit {
                        clipboard.add(draft, from: Clipboard.typedCategory)
                        draft = ""
                    }
            }
            .padding(10)

            HStack {
                Text("Right-click a row to copy it back")
                Spacer()
                if clipboard.clips.contains(where: \.isDone) {
                    Button("Clear Done") { clipboard.clearDone() }
                        .buttonStyle(.plain)
                        .foregroundStyle(.tint)
                }
            }
            .font(.system(size: 9))
            .foregroundStyle(.tertiary)
            .padding(.horizontal, 12)
            .padding(.bottom, 8)
        }
    }
}

/// The panel's background: Liquid Glass on macOS 26, the older vibrancy
/// material before that.
///
/// Both follow the system appearance on their own, so nothing here sets a
/// colour or an appearance — doing so is what makes a panel that ignores Dark
/// Mode. The corners are left square and the window's own rounded shape clips
/// them.
private struct PanelBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView()
            glass.style = .regular
            glass.cornerRadius = 0
            return glass
        }

        let vibrancy = NSVisualEffectView()
        vibrancy.material = .popover
        vibrancy.blendingMode = .behindWindow
        vibrancy.state = .active
        return vibrancy
    }

    func updateNSView(_ view: NSView, context: Context) {}
}
