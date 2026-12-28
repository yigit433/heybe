import SwiftUI

enum ShelfTheme: String, CaseIterable { case kilim, soft, neutral
    var title: String {
        switch self { case .kilim: L("Kilim colors"); case .soft: L("Soft colors"); case .neutral: L("Neutral glass") }
    }
    func accent(_ shelf: Shelf) -> Color {
        switch self {
        case .neutral: return .accentColor
        case .kilim: return kilim(shelf)
        case .soft: return soft(shelf)
        }
    }
    func wash(_ shelf: Shelf) -> Color { self == .neutral ? .clear : accent(shelf).opacity(0.12) }
    /// Madder, saffron and indigo: the dyes of a woven heybe.
    private func kilim(_ shelf: Shelf) -> Color {
        switch shelf { case .images: Color(red: 0.70, green: 0.23, blue: 0.20)
        case .texts: Color(red: 0.72, green: 0.47, blue: 0.10)
        case .links: Color(red: 0.17, green: 0.36, blue: 0.45) }
    }
    private func soft(_ shelf: Shelf) -> Color {
        switch shelf { case .images: Color(red: 0.32, green: 0.57, blue: 0.84)
        case .texts: Color(red: 0.70, green: 0.49, blue: 0.25)
        case .links: Color(red: 0.31, green: 0.58, blue: 0.46) }
    }
}
