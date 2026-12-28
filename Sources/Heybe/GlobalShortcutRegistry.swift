import Foundation

/// Every global shortcut Heybe has saved, whether macOS holds it right now or
/// not. The paste queue and snippet shortcuts are released while they have no
/// use, so macOS alone cannot tell that their keys are already spoken for.
struct GlobalShortcutRegistry {
    struct Entry {
        let owner: String
        let keyCode: Int
        let modifiers: Int
    }
    private(set) var entries: [Entry] = []

    mutating func add(_ owner: String, _ shortcut: KeyShortcut?) {
        guard let shortcut else { return }
        entries.append(Entry(owner: owner, keyCode: shortcut.keyCode, modifiers: shortcut.modifiers))
    }
    mutating func add(_ owner: String, _ shortcut: Shortcut?) {
        guard let shortcut else { return }
        entries.append(Entry(owner: owner, keyCode: shortcut.keyCode, modifiers: shortcut.carbonModifiers))
    }
    /// The feature other than `owner` that already uses these keys.
    func conflict(keyCode: Int, modifiers: Int, owner: String) -> String? {
        entries.first { $0.owner != owner && $0.keyCode == keyCode && $0.modifiers == modifiers }?.owner
    }
}
