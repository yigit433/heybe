import Foundation

/// One configurable global shortcut. It is registered with macOS only while it
/// is enabled, so other apps keep the keys whenever Heybe has no use for them.
@MainActor final class GlobalShortcutSlot {
    typealias Register = @MainActor (KeyShortcut, @escaping () -> Void) -> HotKey?
    let title: String
    private let defaults: UserDefaults
    private let key: String
    let standard: KeyShortcut
    private let register: Register
    private let action: () -> Void
    private var hotKey: HotKey?
    private(set) var isEnabled = false
    var isRegistered: Bool { hotKey?.isRegistered == true }

    init(title: String, key: String, standard: KeyShortcut, defaults: UserDefaults,
         register: @escaping Register = GlobalShortcutSlot.system, action: @escaping () -> Void) {
        self.title = title; self.key = key; self.standard = standard
        self.defaults = defaults; self.register = register; self.action = action
    }
    static func system(_ shortcut: KeyShortcut, _ action: @escaping () -> Void) -> HotKey? {
        let hotKey = HotKey(keyCode: shortcut.keyCode, modifiers: shortcut.modifiers, action: action)
        return hotKey.isRegistered ? hotKey : nil
    }

    /// Nil means that the user turned the shortcut off.
    var shortcut: KeyShortcut? {
        guard let data = defaults.data(forKey: key) else { return standard }
        guard let value = try? JSONDecoder().decode(KeyShortcut.self, from: data), value.isValid else { return nil }
        return value
    }
    var isStandard: Bool { shortcut == standard }

    /// Keeps the working shortcut and returns false if macOS refuses the new one.
    @discardableResult func set(_ value: KeyShortcut?) -> Bool {
        if value == shortcut { return true }
        var replacement: HotKey?
        if let value {
            guard value.isValid, let registered = register(value, action) else { return false }
            replacement = registered
        }
        // Empty data records "off", which is different from a missing choice.
        defaults.set(value.flatMap { try? JSONEncoder().encode($0) } ?? Data(), forKey: key)
        hotKey?.invalidate(); hotKey = nil
        if isEnabled { hotKey = replacement } else { replacement?.invalidate() }
        return true
    }
    func setEnabled(_ enabled: Bool) {
        isEnabled = enabled
        if !enabled { hotKey?.invalidate(); hotKey = nil }
        else if hotKey == nil, let shortcut { hotKey = register(shortcut, action) }
    }
}
