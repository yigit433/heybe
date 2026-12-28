import SwiftUI
import UniformTypeIdentifiers

/// Settings → Snippets: the list, and one editor that takes its place.
struct SnippetSettings: View {
    @ObservedObject var tools: HeybeTools
    @ObservedObject var store: SnippetFileStore
    @State private var pendingDeletion: Snippet?
    @State private var failure: String?

    var body: some View {
        if let draft = tools.snippetDraft { editor(draft) } else { list }
    }

    private var list: some View {
        Section {
            ForEach(store.snippets) { snippet in
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(snippet.title)
                        Text(HeybeTools.excerpt(snippet.body)).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    Button { failure = nil; tools.snippetDraft = snippet } label: { Image(systemName: "pencil") }.accessibilityLabel(L("Edit snippet"))
                    Button { pendingDeletion = snippet } label: { Image(systemName: "minus.circle") }.accessibilityLabel(L("Delete snippet"))
                }
            }
            Button(L("New snippet…")) { failure = nil; tools.snippetDraft = Snippet(title: "", body: "") }.disabled(!store.isReadable)
            message
        } footer: {
            Text(L("Press the snippet shortcut in any app to pick a snippet and paste it. If the app cannot receive it, the text is copied instead."))
        }
        .confirmationDialog(L("Delete this snippet?"), isPresented: Binding(get: { pendingDeletion != nil }, set: { if !$0 { pendingDeletion = nil } }),
                            presenting: pendingDeletion) { snippet in
            Button(L("Delete snippet"), role: .destructive) { attempt { try store.remove(snippet.id) } }
            Button(L("Cancel"), role: .cancel) {}
        } message: { snippet in Text(snippet.title) }
    }

    private func editor(_ draft: Snippet) -> some View {
        Section {
            TextField(L("Name"), text: field(\.title, draft))
            TextEditor(text: field(\.body, draft)).font(.body).frame(minHeight: 180)
                .accessibilityLabel(L("Snippet text"))
            HStack {
                ForEach(["{tarih}", "{saat}", "{pano}"], id: \.self) { name in
                    Button(name) { tools.snippetDraft?.body += name }.monospaced()
                }
                Spacer()
                Button(L("Cancel")) { tools.snippetDraft = nil }
                Button(L("Save snippet")) { save(draft) }.buttonStyle(.borderedProminent)
                    .disabled(draft.body.isEmpty)
            }
            message
        } footer: {
            Text(L("{tarih} becomes today's date, {saat} the time and {pano} the copied text. {date}, {time} and {clipboard} work too."))
        }
    }

    @ViewBuilder private var message: some View {
        if let text = failure ?? (store.isReadable ? nil : SnippetFileStore.Failure.unreadable.localizedDescription) {
            Text(text).font(.caption).foregroundStyle(.red)
        }
    }
    private func field(_ path: WritableKeyPath<Snippet, String>, _ draft: Snippet) -> Binding<String> {
        Binding(get: { (tools.snippetDraft ?? draft)[keyPath: path] }, set: { tools.snippetDraft?[keyPath: path] = $0 })
    }
    private func save(_ draft: Snippet) {
        var snippet = draft
        snippet.title = snippet.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if snippet.title.isEmpty { snippet.title = HeybeTools.excerpt(snippet.body) }
        attempt { try store.save(snippet); tools.snippetDraft = nil }
    }
    private func attempt(_ operation: () throws -> Void) {
        do { try operation(); failure = nil } catch { failure = error.localizedDescription }
    }
}

/// Settings → Sources: apps whose copies are never saved.
struct ExcludedAppsSettings: View {
    @ObservedObject var exclusions: AppExclusionList

    var body: some View {
        Section {
            ForEach(exclusions.bundleIDs, id: \.self) { bundleID in
                HStack {
                    let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)
                    Image(nsImage: app.map { NSWorkspace.shared.icon(forFile: $0.path) } ?? NSWorkspace.shared.icon(for: .application))
                        .resizable().frame(width: 24, height: 24).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(app.map { FileManager.default.displayName(atPath: $0.path) } ?? bundleID)
                        if app != nil { Text(bundleID).font(.caption).foregroundStyle(.secondary) }
                    }
                    Spacer()
                    Button { exclusions.remove(bundleID) } label: { Image(systemName: "minus.circle") }.accessibilityLabel(L("Allow this app again"))
                }
            }
            Button(L("Add app…"), action: choose)
        } header: { Text(L("Never save copies from")) } footer: {
            Text(L("Text, links and images copied while one of these apps is in front are not saved. In a browser this covers every website, not a single one. Screenshots are not affected."))
        }
    }
    private func choose() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]; panel.allowsMultipleSelection = true
        panel.directoryURL = URL(fileURLWithPath: "/Applications"); panel.prompt = L("Add app")
        guard panel.runModal() == .OK else { return }
        for url in panel.urls { if let bundleID = Bundle(url: url)?.bundleIdentifier { exclusions.add(bundleID) } }
    }
}
