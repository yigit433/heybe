import AppKit

/// Heybe's tools reach the clipboard, the palette and other apps only here.
extension AppDelegate: HeybeToolsHost {
    func copyText(_ text: String) -> Bool { ClipboardTransfer.write(ClipboardTransfer.textItems([text]), to: toolPasteboard) }

    /// Text that its app marked as private is never inserted into a snippet.
    func readClipboardText() -> String? {
        guard ClipboardWatcher.privateTypes.isDisjoint(with: toolPasteboard.types ?? []) else { return nil }
        return toolPasteboard.string(forType: .string)
    }
    func showSnippetSettings() {
        showSettings()
        settingsController?.model.section = .snippets
    }
}
