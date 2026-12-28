import Combine
import Foundation

struct Snippet: Codable, Equatable, Identifiable {
    var id = UUID()
    var title: String
    var body: String
}

@MainActor protocol SnippetStoring: AnyObject {
    var snippets: [Snippet] { get }
    func save(_ snippet: Snippet) throws
    func remove(_ id: UUID) throws
}

/// Snippets in one private JSON file next to the Library. A file that cannot be
/// read is left untouched: saving over it would destroy the user's templates.
@MainActor final class SnippetFileStore: ObservableObject, SnippetStoring {
    enum Failure: LocalizedError {
        case unreadable
        var errorDescription: String? { L("The snippets file could not be read. It was left unchanged.") }
    }
    @Published private(set) var snippets = [Snippet]()
    private(set) var isReadable = true
    private let url: URL

    init(url: URL) {
        self.url = url
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        do { snippets = try JSONDecoder().decode([Snippet].self, from: Data(contentsOf: url)) }
        catch { isReadable = false }
    }
    func save(_ snippet: Snippet) throws {
        var proposed = snippets
        if let index = proposed.firstIndex(where: { $0.id == snippet.id }) { proposed[index] = snippet } else { proposed.append(snippet) }
        try write(proposed)
    }
    func remove(_ id: UUID) throws { try write(snippets.filter { $0.id != id }) }

    private func write(_ proposed: [Snippet]) throws {
        guard isReadable else { throw Failure.unreadable }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700])
        let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes]
        try encoder.encode(proposed).write(to: url, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        snippets = proposed
    }
}

/// A placeholder such as {tarih}. Every field answers to a Turkish and an
/// English name, whatever language the app is shown in.
@MainActor protocol SnippetField {
    var names: [String] { get }
    func value() -> String
}

struct SnippetDateField: SnippetField {
    let names: [String]
    let template: String
    let now: () -> Date
    let locale: Locale
    func value() -> String {
        let formatter = DateFormatter()
        formatter.locale = locale; formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter.string(from: now())
    }
}

struct SnippetClipboardField: SnippetField {
    let names = ["pano", "clipboard"]
    let read: @MainActor () -> String?
    func value() -> String { read() ?? "" }
}

@MainActor struct SnippetRenderer {
    let fields: [any SnippetField]

    init(fields: [any SnippetField]) { self.fields = fields }
    init(now: @escaping () -> Date = Date.init, locale: Locale = .current, clipboard: @escaping @MainActor () -> String?) {
        fields = [SnippetDateField(names: ["tarih", "date"], template: "ddMMyyyy", now: now, locale: locale),
                  SnippetDateField(names: ["saat", "time"], template: "jmm", now: now, locale: locale),
                  SnippetClipboardField(read: clipboard)]
    }

    /// One pass from left to right: text that a field inserts is never expanded
    /// again, and braces that name no field stay as typed.
    func render(_ body: String) -> String {
        var result = "", rest = body[...]
        while let open = rest.firstIndex(of: "{") {
            result += rest[..<open]
            let inside = rest[rest.index(after: open)...]
            if let close = inside.firstIndex(where: { $0 == "}" || $0 == "{" }), inside[close] == "}",
               let field = field(named: String(inside[..<close])) {
                result += field.value(); rest = inside[inside.index(after: close)...]
            } else {
                result += "{"; rest = inside
            }
        }
        return result + rest
    }
    private func field(named name: String) -> (any SnippetField)? {
        let name = name.lowercased(with: Locale(identifier: "en"))
        return fields.first { $0.names.contains(name) }
    }
}
