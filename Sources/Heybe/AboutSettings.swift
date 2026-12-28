import SwiftUI

/// The About page: what Heybe is, what it adds and where it comes from.
struct AboutSettings: View {
    private struct Feature: Identifiable {
        let icon: String, title: String, detail: String
        var id: String { icon }
    }
    private var features: [Feature] {[
        Feature(icon: "list.number", title: L("Paste in order"), detail: L("Line up what you need, then paste it one by one in any app.")),
        Feature(icon: "textformat", title: L("Convert text"), detail: L("Tidy up JSON, change case, or make slugs, Base64 and URL codes.")),
        Feature(icon: "text.badge.plus", title: L("Snippets"), detail: L("Keep the text you write often, with the date, time and copied text filled in.")),
        Feature(icon: "hand.raised", title: L("Apps it leaves alone"), detail: L("Choose the apps whose copies are never saved."))
    ]}
    /// Project names stay the same in every language.
    private let projects: [(name: String, url: URL)] = [
        ("Heybe", URL(string: "https://github.com/yigit433/heybe")!),
        ("ClipBoardLine", URL(string: "https://github.com/orkunisitmak/clipboardline")!),
        ("Tendedero", URL(string: "https://github.com/alejandrobujan/tendedero")!)
    ]

    var body: some View {
        Section {
            VStack(spacing: 6) {
                Image(nsImage: HeybeMark.image(height: 56, filled: true)).foregroundStyle(.tint).accessibilityHidden(true)
                Text(AppIdentity.name).font(.largeTitle.bold())
                Text(L("A saddlebag for everything you copy")).font(.title3).foregroundStyle(.secondary)
                Text(verbatim: "\(L("Version")) \(AppIdentity.version) (\(AppIdentity.build))")
                    .font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
            }
            .multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(.vertical, 14)
        }
        Section(L("The story")) {
            Text(L("A heybe is a woven bag with two pouches, slung over a saddle or a shoulder on long roads. This one hangs from your menu bar. Images, text and links wait on its shelves, and whatever is worth keeping goes into the Library."))
                .lineSpacing(3)
        }
        Section(L("What it carries")) {
            ForEach(features) { feature in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: feature.icon).foregroundStyle(.tint).frame(width: 22).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(feature.title)
                        Text(feature.detail).font(.caption).foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        Section(L("Privacy")) {
            Text(L("Your copies stay on this Mac and are never uploaded. History is not encrypted, so keep passwords in a password manager."))
        }
        Section(L("Thanks")) {
            Text(L("Heybe grew out of ClipBoardLine, which grew out of Alejandro Buján’s Tendedero. It is a separate project, not endorsed by either, and is shared under the MIT License."))
            HStack(spacing: 18) {
                ForEach(projects, id: \.name) { Link($0.name, destination: $0.url) }
            }
        }
    }
}
