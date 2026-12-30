import AppKit
#if !STANDALONE_TESTS
import XCTest
@testable import Heybe
#endif

@MainActor private struct EmptyClipboardSource: ClipboardSource {
    var changeCount: Int { 0 }
    var itemTypes: [[NSPasteboard.PasteboardType]] { [] }
    func data(forType type: NSPasteboard.PasteboardType, at index: Int) -> Data? { nil }
}

@MainActor final class CaptureConvenienceTests: HistoryTestCase {
    private func restoring(_ keys: [String], _ body: () throws -> Void) rethrows {
        let defaults = UserDefaults.standard, saved = keys.map { ($0, defaults.object(forKey: $0)) }
        defer { for (key, value) in saved { defaults.set(value, forKey: key) } }
        keys.forEach(defaults.removeObject)
        try body()
    }

    func testLineComesDownOverFullScreenAppsUnlessTurnedOff() {
        restoring(["showOverFullScreen"]) {
            XCTAssertTrue(FullScreen.showLineOver)
            FullScreen.showLineOver = false
            XCTAssertFalse(FullScreen.showLineOver)
        }
    }

    func testOnlyTaggedScreenshotsAreCopied() throws {
        let f = try SyntheticFixture(); defer { f.cleanup() }
        let screenshot = try f.image(owned: false), other = try f.image()
        let tag: [UInt8] = [1]
        XCTAssertEqual(setxattr(screenshot.path, "com.apple.metadata:kMDItemIsScreenCapture", tag, tag.count, 0, 0), 0)
        var copied = [URL](), on = true
        let autoCopy = ScreenshotAutoCopy(isEnabled: { on }) { copied.append($0); return true }
        XCTAssertFalse(autoCopy.receive(other), "A copied image saved to the folder must not replace the clipboard")
        XCTAssertTrue(autoCopy.receive(screenshot))
        on = false
        XCTAssertFalse(autoCopy.receive(screenshot))
        XCTAssertEqual(copied, [screenshot])
    }

    func testCopiedScreenshotIsOnTheClipboardAndLeavesTheKeyboardAlone() throws {
        _ = NSApplication.shared
        let f = try SyntheticFixture(); defer { f.cleanup() }
        let board = NSPasteboard(name: .init("heybe-auto-copy-\(UUID())")); defer { board.releaseGlobally() }
        try restoring(["screenshotAutoCopyOff", "quietHang", "showOverFullScreen"]) {
            let line = f.line()
            let app = AppDelegate(line: line, watchesFiles: false, copyPasteboard: board, ownsKeyboardFocus: { false })
            let panel = app.installShelfPanel(reduceMotion: { true })
            defer {
                app.setRevealed(false, restoreApplication: false)
                app.stopMouseTracking(); panel.orderOut(nil); panel.contentView = nil
            }
            let url = try f.image(owned: false), tag: [UInt8] = [1]
            XCTAssertEqual(setxattr(url.path, "com.apple.metadata:kMDItemIsScreenCapture", tag, tag.count, 0, 0), 0)
            app.hangScreenshot(url)
            XCTAssertEqual(board.data(forType: .png), try Data(contentsOf: url))
            XCTAssertEqual(line.liveCount, 1)
            XCTAssertTrue(app.isRevealed)
            XCTAssertFalse(panel.keyboardFocusAllowed, "Paste must reach the app in front")
        }
    }

    func testTurningASourceOnShowsItsShelf() throws {
        _ = NSApplication.shared
        let f = try SyntheticFixture(); defer { f.cleanup() }
        try restoring(["textClipboardEnabled", "clipboardEnabled", "linkClipboardEnabled"]) {
            let line = f.line()
            let app = AppDelegate(line: line, clipboardSource: EmptyClipboardSource(), watchesFiles: false)
            func item() throws -> NSMenuItem {
                let menu = NSMenu(); app.menuNeedsUpdate(menu)
                return try XCTUnwrap(menu.items.first { $0.title == L("Hang copied text") })
            }
            XCTAssertEqual(line.presentation, .images)
            XCTAssertEqual(try item().state, .off)
            app.setCapture(.texts, true)
            XCTAssertTrue(TextClipboardWatcher.isEnabled)
            XCTAssertEqual(line.presentation, .both)
            XCTAssertEqual(try item().state, .on)
            app.setCapture(.texts, false)
            XCTAssertFalse(TextClipboardWatcher.isEnabled)
            XCTAssertEqual(line.presentation, .both, "Items already collected stay in reach")
            XCTAssertEqual(try item().state, .off)
        }
    }
}
