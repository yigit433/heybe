import AppKit
import Combine

/// What the tools need from the app. The app delegate implements it; tests
/// replace it, so no tool touches a real clipboard, window or other app.
@MainActor protocol HeybeToolsHost: AnyObject {
    typealias PasteCompletion = (DirectPasteCoordinator.Outcome) -> Void
    /// Both paste into the field that has focus in another app right now.
    func pasteRecords(_ ids: [UUID], completion: @escaping PasteCompletion)
    func pasteText(_ text: String, completion: @escaping PasteCompletion)
    func copyText(_ text: String) -> Bool
    func readClipboardText() -> String?
    func presentPalette(heading: String, placeholder: String, commands: [CommandPalette.Command], onExecute: @escaping (String) -> Void)
    func showSnippetSettings()
    func reportToolStatus(_ message: String)
    func toolStateChanged()
}

/// Heybe's own features: paste queue, text conversion, snippets and excluded
/// apps. Each has its own class; this one connects them to the app.
@MainActor final class HeybeTools: ObservableObject {
    let queue = PasteQueue()
    let snippets: SnippetFileStore
    let exclusions: AppExclusionList
    /// Kept here because the Settings view is discarded when its window closes.
    @Published var snippetDraft: Snippet?
    private(set) var queueShortcut: GlobalShortcutSlot!
    private(set) var snippetShortcut: GlobalShortcutSlot!
    var shortcuts: [GlobalShortcutSlot] { [snippetShortcut, queueShortcut] }

    private weak var host: (any HeybeToolsHost)?
    private let line: Line
    private let origins: any ClipboardOriginProviding
    private let declaredOrigin: @MainActor () -> String?
    private var isStarted = false
    private var cancellables = Set<AnyCancellable>()

    init(line: Line, host: any HeybeToolsHost, origins: (any ClipboardOriginProviding)? = nil,
         declaredOrigin: @escaping @MainActor () -> String? = { nil },
         register: @escaping GlobalShortcutSlot.Register = GlobalShortcutSlot.system) {
        self.line = line; self.host = host
        self.origins = origins ?? ForegroundAppHistory(); self.declaredOrigin = declaredOrigin
        snippets = SnippetFileStore(url: line.historyFiles.inbox.appendingPathComponent("Snippets/snippets.json"))
        exclusions = AppExclusionList(defaults: line.defaults)
        let controlOption = 4096 | 2048
        queueShortcut = GlobalShortcutSlot(title: L("Paste next from queue"), key: "pasteQueueShortcut",
            standard: KeyShortcut(keyCode: 9, modifiers: controlOption, keyLabel: "V"), defaults: line.defaults,
            register: register) { [weak self] in self?.pasteNext() }
        snippetShortcut = GlobalShortcutSlot(title: L("Snippets"), key: "snippetShortcut",
            standard: KeyShortcut(keyCode: 4, modifiers: controlOption, keyLabel: "H"), defaults: line.defaults,
            register: register) { [weak self] in self?.showSnippets() }
        queue.onChange = { [weak self] in self?.refreshShortcuts(); self?.host?.toolStateChanged() }
    }

    /// Until this runs no global shortcut is taken and no app switch observed.
    func start() {
        guard !isStarted else { return }
        isStarted = true
        (origins as? ForegroundAppHistory)?.observe()
        snippets.$snippets.receive(on: RunLoop.main).sink { [weak self] _ in self?.refreshShortcuts() }.store(in: &cancellables)
        refreshShortcuts()
    }
    private func refreshShortcuts() {
        guard isStarted else { return }
        queueShortcut.setEnabled(!queue.isEmpty)
        snippetShortcut.setEnabled(!snippets.snippets.isEmpty)
    }

    // MARK: Excluded apps

    /// The source marker is a convention that only some apps follow, so it adds
    /// to what the app switches show and never overrules it.
    func isExcludedCopy() -> Bool {
        guard !exclusions.bundleIDs.isEmpty else { return false }
        return exclusions.containsAny(of: origins.possibleOrigins().union(declaredOrigin().map { [$0] } ?? []))
    }

    // MARK: Paste queue

    func enqueue(_ ids: [UUID]) {
        let usable = ids.filter { liveRecord($0) != nil }
        guard !usable.isEmpty else { return }
        queue.append(usable)
        let waiting = String(format: L("%d in the paste queue"), queue.count)
        guard let shortcut = queueShortcut.shortcut else { host?.reportToolStatus(waiting); return }
        if isStarted, !queueShortcut.isRegistered {
            host?.reportToolStatus(waiting + " · " + String(format: L("%@ is used by another app. Choose another shortcut in Settings."), shortcut.title))
        } else {
            host?.reportToolStatus(waiting + " · " + String(format: L("%@ pastes the next one"), shortcut.title))
        }
    }
    /// An item leaves the queue only after it was pasted, so a failed attempt
    /// can be repeated. Items deleted in the meantime are skipped.
    func pasteNext() {
        while let id = queue.next, liveRecord(id) == nil { queue.finish(id) }
        guard let id = queue.next else { NSSound.beep(); return }
        host?.pasteRecords([id]) { [weak self] outcome in
            if outcome == .pasted { self?.queue.finish(id) } else { NSSound.beep() }
        }
    }
    private func liveRecord(_ id: UUID) -> LibraryRecord? {
        guard let record = try? line.library?.item(id), record.deletedAt == nil else { return nil }
        return record
    }

    // MARK: Convert text

    func showTransforms(_ ids: [UUID]) {
        guard ids.count == 1, let record = liveRecord(ids[0]), let text = record.kind == .link ? record.originalURL : record.text, !text.isEmpty else {
            host?.reportToolStatus(L("Select one text or link first")); return
        }
        let commands = TextTransformCatalog.all.map { transform -> CommandPalette.Command in
            let result = Result { try transform.apply(text) }
            var preview = "", reason = ""
            switch result {
            case let .success(value): preview = Self.excerpt(value)
            case let .failure(error): reason = error.localizedDescription
            }
            return .init(id: transform.id, title: transform.title, subtitle: preview, systemImage: transform.symbol,
                isEnabled: reason.isEmpty, keywords: transform.keywords, disabledReason: reason)
        }
        host?.presentPalette(heading: L("Convert text"), placeholder: L("Search conversions…"), commands: commands) { [weak self] id in
            self?.apply(id, to: text)
        }
    }
    /// The result becomes a new text item; the original stays as it was.
    private func apply(_ transformID: String, to text: String) {
        do {
            guard let result = try TextTransformCatalog.transform(transformID)?.apply(text) else { return }
            guard host?.copyText(result) == true else { host?.reportToolStatus(L("Could not copy the converted text")); return }
            let stored = line.texts.add(result)
            host?.reportToolStatus(stored ? L("Converted and copied") : L("Converted and copied, but not added to the shelf"))
        } catch { host?.reportToolStatus(error.localizedDescription) }
    }
    static func excerpt(_ text: String) -> String {
        text.prefix(400).split(whereSeparator: \.isWhitespace).joined(separator: " ").prefix(90).description
    }

    // MARK: Snippets

    func showSnippets() {
        guard !snippets.snippets.isEmpty else { host?.showSnippetSettings(); return }
        let commands = snippets.snippets.map {
            CommandPalette.Command(id: $0.id.uuidString, title: $0.title, subtitle: Self.excerpt($0.body), systemImage: "text.alignleft")
        }
        host?.presentPalette(heading: L("Snippets"), placeholder: L("Search snippets…"), commands: commands) { [weak self] id in
            self?.insert(id)
        }
    }
    private func insert(_ id: String) {
        guard let host, let snippet = snippets.snippets.first(where: { $0.id.uuidString == id }) else { return }
        let text = SnippetRenderer(clipboard: { [weak host] in host?.readClipboardText() }).render(snippet.body)
        guard !text.isEmpty else { NSSound.beep(); return }
        host.pasteText(text) { [weak host] outcome in
            guard outcome != .pasted else { return }
            NSSound.beep()
            if host?.copyText(text) == true { host?.reportToolStatus(L("Could not paste the snippet, so it was copied")) }
        }
    }
}
