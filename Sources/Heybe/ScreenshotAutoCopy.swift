import Foundation

/// Puts each new screenshot on the clipboard, so it can be pasted right away.
/// Other images that land in a watched folder are left alone: a copied image
/// is saved there too, and copying it again would replace what the user copied.
@MainActor
final class ScreenshotAutoCopy {
    private static let offKey = "screenshotAutoCopyOff"
    static var isEnabled: Bool {
        get { !UserDefaults.standard.bool(forKey: offKey) }
        set { UserDefaults.standard.set(!newValue, forKey: offKey) }
    }

    private let copy: (URL) -> Bool
    private let isEnabled: @MainActor () -> Bool
    private let isScreenshot: (URL) -> Bool

    init(isEnabled: @escaping @MainActor () -> Bool = { ScreenshotAutoCopy.isEnabled },
         isScreenshot: @escaping (URL) -> Bool = { !isRecordingFile($0) && ScreenshotWatcher.isScreenCapture($0) },
         copy: @escaping (URL) -> Bool) {
        self.isEnabled = isEnabled; self.isScreenshot = isScreenshot; self.copy = copy
    }

    /// Returns whether the screenshot is now on the clipboard.
    func receive(_ url: URL) -> Bool {
        isEnabled() && isScreenshot(url) && copy(url)
    }
}
