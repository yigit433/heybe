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

/// Two Heybe features never share one global shortcut.
extension AppDelegate {
    var globalShortcuts: GlobalShortcutRegistry {
        var registry = GlobalShortcutRegistry()
        registry.add(L("Show or hide the line"), Shortcut.current)
        registry.add(L("Search shelves from other apps"), line.globalSearchShortcut)
        registry.add(L("Copy latest image"), line.copyLatestShortcut)
        registry.add(L("Open library"), line.libraryShortcut)
        for slot in tools.shortcuts { registry.add(slot.title, slot.shortcut) }
        return registry
    }
    /// Tells the user which feature has the keys, and leaves everything as it was.
    func refusesConflict(keyCode: Int, modifiers: Int, owner: String) -> Bool {
        guard let other = globalShortcuts.conflict(keyCode: keyCode, modifiers: modifiers, owner: owner) else { return false }
        reportShortcutProblem(String(format: L("This shortcut is already used for %@"), other))
        return true
    }
    func applyToolShortcut(_ value: KeyShortcut, to slot: GlobalShortcutSlot) {
        guard !refusesConflict(keyCode: value.keyCode, modifiers: value.modifiers, owner: slot.title) else { return }
        guard slot.set(value) else { reportShortcutUnavailable(); return }
        line.notice = nil
        settingsController?.model.refresh()
    }
}
