import AppKit

/// Apps whose copies are never saved, by bundle identifier.
@MainActor final class AppExclusionList: ObservableObject {
    private static let key = "excludedApplications"
    private let defaults: UserDefaults
    @Published private(set) var bundleIDs: [String]

    init(defaults: UserDefaults) {
        self.defaults = defaults
        bundleIDs = defaults.stringArray(forKey: Self.key) ?? []
    }
    func add(_ bundleID: String) {
        guard !bundleID.isEmpty, !bundleIDs.contains(bundleID) else { return }
        bundleIDs.append(bundleID); defaults.set(bundleIDs, forKey: Self.key)
    }
    func remove(_ bundleID: String) {
        bundleIDs.removeAll { $0 == bundleID }; defaults.set(bundleIDs, forKey: Self.key)
    }
    func containsAny(of candidates: Set<String>) -> Bool { !candidates.isDisjoint(with: bundleIDs) }
}

@MainActor protocol ClipboardOriginProviding: AnyObject {
    /// Bundle identifiers that may have written the clipboard contents that
    /// are current now.
    func possibleOrigins() -> Set<String>
}

/// macOS does not say which app wrote the clipboard, so this remembers which
/// app was in front when the contents appeared. Every app switch records the
/// clipboard's change counter: contents that were already there when an app
/// stepped back came from that app, however late the watcher looks. An app
/// that left within the last second also counts, because some finish a copy
/// just after losing focus. Skipping one copy too many is the safer mistake.
@MainActor final class ForegroundAppHistory: ClipboardOriginProviding {
    static let window: TimeInterval = 1
    private static let limit = 20
    private struct Departure { let bundleID: String?, at: Date, changeCount: Int }
    private let now: () -> Date
    private let frontmost: @MainActor () -> String?
    private let changeCount: @MainActor () -> Int
    private var current: String?
    private var departures = [Departure]()
    private var observer: NSObjectProtocol?

    init(now: @escaping () -> Date = Date.init,
         frontmost: @escaping @MainActor () -> String? = { NSWorkspace.shared.frontmostApplication?.bundleIdentifier },
         changeCount: @escaping @MainActor () -> Int = { NSPasteboard.general.changeCount }) {
        self.now = now; self.frontmost = frontmost; self.changeCount = changeCount; current = frontmost()
    }
    func observe(_ center: NotificationCenter = NSWorkspace.shared.notificationCenter) {
        guard observer == nil else { return }
        observer = center.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] notification in
            let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            let bundleID = app?.bundleIdentifier
            MainActor.assumeIsolated { self?.recordActivation(bundleID) }
        }
    }
    func recordActivation(_ bundleID: String?) {
        guard bundleID != current else { return }
        departures.append(Departure(bundleID: current, at: now(), changeCount: changeCount()))
        if departures.count > Self.limit { departures.removeFirst(departures.count - Self.limit) }
        current = bundleID
    }
    func possibleOrigins() -> Set<String> {
        recordActivation(frontmost())
        let count = changeCount(), oldest = now().addingTimeInterval(-Self.window)
        var origins = Set(departures.filter { $0.at >= oldest }.compactMap(\.bundleID))
        // The first app to leave with these contents already present wrote them.
        if let writer = departures.first(where: { $0.changeCount == count }) { writer.bundleID.map { _ = origins.insert($0) } }
        else if let current { origins.insert(current) }
        return origins
    }
}
