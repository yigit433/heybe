import Foundation
import NaturalLanguage

enum TextTransformError: LocalizedError, Equatable {
    case notJSON, notBase64, notURLEncoded, noLetters
    var errorDescription: String? {
        switch self {
        case .notJSON: L("The text is not valid JSON")
        case .notBase64: L("The text is not Base64-encoded text")
        case .notURLEncoded: L("The text has no valid URL encoding")
        case .noLetters: L("The text has no letters or digits")
        }
    }
}

/// One conversion offered by the Convert text palette. Implementations are pure:
/// they never touch the clipboard, the Library or the original item.
protocol TextTransform {
    var id: String { get }
    var title: String { get }
    var symbol: String { get }
    var keywords: [String] { get }
    func apply(_ text: String) throws -> String
}

enum TextTransformCatalog {
    static let all: [any TextTransform] = [
        JSONFormatTransform(), UppercaseTransform(), LowercaseTransform(), SlugTransform(),
        Base64EncodeTransform(), Base64DecodeTransform(), URLEncodeTransform(), URLDecodeTransform()
    ]
    static func transform(_ id: String) -> (any TextTransform)? { all.first { $0.id == id } }
}

/// Re-indents the original characters instead of re-encoding the parsed value:
/// key order, number spelling and string escapes stay exactly as copied.
struct JSONFormatTransform: TextTransform {
    let id = "json.format", symbol = "curlybraces"
    var title: String { L("Format JSON") }
    let keywords = ["json", "pretty", "indent", "düzenle", "biçimlendir"]
    private static let indent = "  "

    func apply(_ text: String) throws -> String {
        let source = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard source.first == "{" || source.first == "[",
              (try? JSONSerialization.jsonObject(with: Data(source.utf8))) != nil else { throw TextTransformError.notJSON }
        var result = String.UnicodeScalarView(), depth = 0, inString = false, escaped = false, justOpened = false
        func newline() {
            result.append("\n")
            result.append(contentsOf: String(repeating: Self.indent, count: depth).unicodeScalars)
        }
        for scalar in source.unicodeScalars {
            if inString {
                result.append(scalar)
                if escaped { escaped = false } else if scalar == "\\" { escaped = true } else if scalar == "\"" { inString = false }
                continue
            }
            if scalar.properties.isWhitespace { continue }
            if scalar == "}" || scalar == "]" {
                depth -= 1
                if !justOpened { newline() } // An empty container stays "{}".
                justOpened = false; result.append(scalar); continue
            }
            if justOpened { newline(); justOpened = false }
            result.append(scalar)
            switch scalar {
            case "{", "[": depth += 1; justOpened = true
            case ",": newline()
            case ":": result.append(" ")
            case "\"": inString = true
            default: break
            }
        }
        return String(result)
    }
}

/// Turkish maps i/İ and ı/I to each other; every other language maps i to I.
/// The language comes from the text itself, so English code copied on a Turkish
/// Mac does not turn "title" into "TİTLE".
enum CaseLocale {
    private static let turkishOnly = CharacterSet(charactersIn: "ğĞıİşŞ")
    private static let sampleLength = 2_000
    static func locale(for text: String) -> Locale {
        if text.rangeOfCharacter(from: turkishOnly) != nil { return Locale(identifier: "tr") }
        let recognizer = NLLanguageRecognizer()
        recognizer.languageConstraints = [.turkish, .english]
        recognizer.processString(String(text.prefix(sampleLength)))
        return Locale(identifier: recognizer.dominantLanguage == .turkish ? "tr" : "en")
    }
}

struct UppercaseTransform: TextTransform {
    let id = "case.upper", symbol = "textformat.size.larger"
    var title: String { L("UPPERCASE") }
    let keywords = ["uppercase", "capital", "büyük harf"]
    func apply(_ text: String) -> String { text.uppercased(with: CaseLocale.locale(for: text)) }
}

struct LowercaseTransform: TextTransform {
    let id = "case.lower", symbol = "textformat.size.smaller"
    var title: String { L("lowercase") }
    let keywords = ["lowercase", "small", "küçük harf"]
    func apply(_ text: String) -> String { text.lowercased(with: CaseLocale.locale(for: text)) }
}

struct SlugTransform: TextTransform {
    let id = "slug", symbol = "link"
    var title: String { L("Slug for web addresses") }
    let keywords = ["slug", "url", "kebab", "adres"]
    func apply(_ text: String) throws -> String {
        let latin = text.replacingOccurrences(of: "ı", with: "i")
            .applyingTransform(.toLatin, reverse: false)?
            .folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive], locale: Locale(identifier: "en")) ?? text
        let words = latin.lowercased().unicodeScalars
            .split { !(("a"..."z").contains($0) || ("0"..."9").contains($0)) }.map { String(String.UnicodeScalarView($0)) }
        guard !words.isEmpty else { throw TextTransformError.noLetters }
        return words.joined(separator: "-")
    }
}

struct Base64EncodeTransform: TextTransform {
    let id = "base64.encode", symbol = "lock.doc"
    var title: String { L("Encode as Base64") }
    let keywords = ["base64", "encode", "kodla"]
    func apply(_ text: String) -> String { Data(text.utf8).base64EncodedString() }
}

struct Base64DecodeTransform: TextTransform {
    let id = "base64.decode", symbol = "lock.open"
    var title: String { L("Decode Base64") }
    let keywords = ["base64", "decode", "çöz"]
    /// Also accepts the URL-safe alphabet, wrapped lines and missing padding.
    func apply(_ text: String) throws -> String {
        var compact = text.filter { !$0.isWhitespace }
            .replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while compact.hasSuffix("=") { compact.removeLast() }
        compact += String(repeating: "=", count: (4 - compact.count % 4) % 4)
        guard !compact.isEmpty, let data = Data(base64Encoded: compact),
              let decoded = String(data: data, encoding: .utf8), !decoded.isEmpty else { throw TextTransformError.notBase64 }
        return decoded
    }
}

struct URLEncodeTransform: TextTransform {
    let id = "url.encode", symbol = "percent"
    var title: String { L("Encode for URL") }
    let keywords = ["url", "percent", "encode", "kodla"]
    private static let unreserved = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
    func apply(_ text: String) -> String { text.addingPercentEncoding(withAllowedCharacters: Self.unreserved) ?? text }
}

struct URLDecodeTransform: TextTransform {
    let id = "url.decode", symbol = "percent"
    var title: String { L("Decode URL text") }
    let keywords = ["url", "percent", "decode", "çöz"]
    func apply(_ text: String) throws -> String {
        guard text.contains("%"), let decoded = text.removingPercentEncoding else { throw TextTransformError.notURLEncoded }
        return decoded
    }
}
