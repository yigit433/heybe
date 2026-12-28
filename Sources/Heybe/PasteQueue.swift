import Foundation

/// Items waiting to be pasted one after another. Only identifiers are kept, in
/// memory: quitting empties the queue and nothing new is written to disk.
@MainActor final class PasteQueue {
    private(set) var ids = [UUID]()
    var onChange: (() -> Void)?
    var count: Int { ids.count }
    var isEmpty: Bool { ids.isEmpty }
    var next: UUID? { ids.first }

    /// The same item may be queued twice, for example to fill two fields.
    func append(_ newIDs: [UUID]) {
        guard !newIDs.isEmpty else { return }
        ids += newIDs; onChange?()
    }
    /// Removes the front item only if it is still the one the caller handled.
    func finish(_ id: UUID) {
        guard ids.first == id else { return }
        ids.removeFirst(); onChange?()
    }
    func clear() {
        guard !ids.isEmpty else { return }
        ids.removeAll(); onChange?()
    }
}
