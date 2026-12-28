import AppKit
#if !STANDALONE_TESTS
import XCTest
@testable import Heybe
#endif

@MainActor private final class FakeHost: HeybeToolsHost {
    var outcome = DirectPasteCoordinator.Outcome.pasted
    var pastedIDs = [UUID](), pastedTexts = [String](), copied = [String](), status = [String]()
    var clipboard: String?, openedSettings = 0
    var commands = [CommandPalette.Command](), choose: ((String) -> Void)?
    func pasteRecords(_ ids: [UUID], completion: @escaping PasteCompletion) { pastedIDs += ids; completion(outcome) }
    func pasteText(_ text: String, completion: @escaping PasteCompletion) { pastedTexts.append(text); completion(outcome) }
    func copyText(_ text: String) -> Bool { copied.append(text); return true }
    func readClipboardText() -> String? { clipboard }
    func presentPalette(heading: String, placeholder: String, commands: [CommandPalette.Command], onExecute: @escaping (String) -> Void) {
        self.commands = commands; choose = onExecute
    }
    func showSnippetSettings() { openedSettings += 1 }
    func reportToolStatus(_ message: String) { status.append(message) }
    func toolStateChanged() {}
}
@MainActor private final class FakeOrigins: ClipboardOriginProviding {
    var value = Set<String>()
    func possibleOrigins() -> Set<String> { value }
}
@MainActor private final class FakeCopySource: ClipboardSource {
    var changeCount = 1, text = "", dataReads = 0
    var itemTypes: [[NSPasteboard.PasteboardType]] { [[.string]] }
    func data(forType type: NSPasteboard.PasteboardType, at index: Int) -> Data? { dataReads += 1; return Data(text.utf8) }
}

@MainActor final class HeybeToolsTests: HistoryTestCase {
    private func apply(_ id: String, _ text: String) throws -> String { try XCTUnwrap(TextTransformCatalog.transform(id)).apply(text) }
    private func library(_ f: SyntheticFixture) throws -> Line {
        let store = try LibraryStore(defaults: f.defaults, inbox: f.inbox, now: { f.date }, moveToTrash: fixtureTrash(f.folder))
        return Line(defaults: f.defaults, inbox: f.inbox, now: { f.date }, breeze: false, copyImage: { _ in }, copyText: { _ in }, library: store)
    }
    private func add(_ text: String, to line: Line) throws -> UUID {
        XCTAssertTrue(line.texts.add(text)); return try XCTUnwrap(line.texts.entries.first?.id)
    }

    func testJSONFormatKeepsKeyOrderNumbersEscapesAndEmptyContainers() throws {
        let source = #" {"z":1.50,"a":[1,{"b":"x: , \" }"}],"e":{},"l":[ ],"n":12345678901234567890} "#
        let expected = """
        {
          "z": 1.50,
          "a": [
            1,
            {
              "b": "x: , \\" }"
            }
          ],
          "e": {},
          "l": [],
          "n": 12345678901234567890
        }
        """
        XCTAssertEqual(try apply("json.format", source), expected)
        XCTAssertEqual(try apply("json.format", expected), expected)
        XCTAssertThrowsError(try apply("json.format", "{\"a\":}")); XCTAssertThrowsError(try apply("json.format", "42"))
    }
    func testCaseConversionFollowsTheLanguageOfTheText() throws {
        XCTAssertEqual(try apply("case.upper", "ışık ile iyi şeyler"), "IŞIK İLE İYİ ŞEYLER")
        XCTAssertEqual(try apply("case.lower", "IŞIK İYİDİR"), "ışık iyidir")
        XCTAssertEqual(try apply("case.upper", "this is the title of the window"), "THIS IS THE TITLE OF THE WINDOW")
        XCTAssertEqual(try apply("case.lower", "THIS IS THE TITLE OF THE WINDOW"), "this is the title of the window")
    }
    func testSlugBase64AndURLConversions() throws {
        XCTAssertEqual(try apply("slug", "  Işıklı Çiçek & Öğün: 2. Bölüm! "), "isikli-cicek-ogun-2-bolum")
        XCTAssertThrowsError(try apply("slug", "!!!"))
        XCTAssertEqual(try apply("base64.encode", "Merhaba dünya"), "TWVyaGFiYSBkw7xueWE=")
        XCTAssertEqual(try apply("base64.decode", "TWVyaGFi\nYSBkw7xueWE"), "Merhaba dünya")
        XCTAssertThrowsError(try apply("base64.decode", "a")); XCTAssertThrowsError(try apply("base64.decode", "/w=="))
        XCTAssertEqual(try apply("url.encode", "çay & süt=1/2"), "%C3%A7ay%20%26%20s%C3%BCt%3D1%2F2")
        XCTAssertEqual(try apply("url.decode", "%C3%A7ay%20%26"), "çay &")
        XCTAssertThrowsError(try apply("url.decode", "100%")); XCTAssertThrowsError(try apply("url.decode", "plain"))
    }
    func testConvertingAddsANewItemAndKeepsTheOriginal() throws {
        let f = try SyntheticFixture(); defer { f.cleanup() }
        let line = try library(f), host = FakeHost(), tools = HeybeTools(line: line, host: host, origins: FakeOrigins())
        let id = try add("hello there", to: line)
        tools.showTransforms([id])
        XCTAssertEqual(host.commands.first { $0.id == "json.format" }?.isEnabled, false)
        XCTAssertEqual(host.commands.first { $0.id == "case.upper" }?.subtitle, "HELLO THERE")
        host.choose?("case.upper")
        XCTAssertEqual(host.copied, ["HELLO THERE"])
        XCTAssertEqual(Set(line.texts.entries.map(\.text)), ["hello there", "HELLO THERE"])
        let link = try XCTUnwrap(line.links.add(URL(string: "https://example.com/a")!))
        host.commands = []; tools.showTransforms([link.id]); XCTAssertFalse(host.commands.isEmpty)
        host.commands = []; tools.showTransforms([id, link.id]); XCTAssertTrue(host.commands.isEmpty)
    }
    func testQueuePastesInOrderRetriesFailuresAndSkipsDeletedItems() throws {
        let f = try SyntheticFixture(); defer { f.cleanup() }
        let line = try library(f), host = FakeHost(), tools = HeybeTools(line: line, host: host, origins: FakeOrigins())
        let a = try add("one", to: line), b = try add("two", to: line), c = try add("three", to: line)
        tools.enqueue([a, b, c, a])
        XCTAssertEqual(tools.queue.count, 4)
        host.outcome = .focusChanged; tools.pasteNext()
        XCTAssertEqual(tools.queue.ids, [a, b, c, a])
        host.outcome = .pasted; tools.pasteNext()
        try line.library?.trash([b]); tools.pasteNext(); tools.pasteNext(); tools.pasteNext()
        XCTAssertEqual(host.pastedIDs, [a, a, c, a]); XCTAssertTrue(tools.queue.isEmpty)
        tools.enqueue([b]); XCTAssertTrue(tools.queue.isEmpty)
    }
    func testShortcutsAreTakenOnlyWhileUsefulAndPersist() throws {
        let f = try SyntheticFixture(); defer { f.cleanup() }
        let line = try library(f), host = FakeHost()
        var registered = [String](), refuse = false
        let accept = HotKey.Registration(register: { _, _, _ in noErr }, unregister: {})
        let tools = HeybeTools(line: line, host: host, origins: FakeOrigins(), register: { shortcut, action in
            guard !refuse else { return nil }
            registered.append(shortcut.title)
            return HotKey(keyCode: shortcut.keyCode, modifiers: shortcut.modifiers, registration: accept, action: action)
        })
        tools.start(); XCTAssertEqual(registered, [])
        let id = try add("one", to: line)
        tools.enqueue([id]); XCTAssertEqual(registered, ["⌃⌥V"]); XCTAssertTrue(tools.queueShortcut.isRegistered)
        let other = KeyShortcut(keyCode: 12, modifiers: 4096, keyLabel: "Q")
        refuse = true; XCTAssertFalse(tools.queueShortcut.set(other)); XCTAssertTrue(tools.queueShortcut.isRegistered)
        refuse = false; XCTAssertTrue(tools.queueShortcut.set(other))
        tools.queue.clear(); XCTAssertFalse(tools.queueShortcut.isRegistered)
        XCTAssertEqual(HeybeTools(line: line, host: host, origins: FakeOrigins()).queueShortcut.shortcut, other)
        XCTAssertTrue(tools.queueShortcut.set(nil)); tools.enqueue([id]); XCTAssertFalse(tools.queueShortcut.isRegistered)
        XCTAssertNil(HeybeTools(line: line, host: host, origins: FakeOrigins()).queueShortcut.shortcut)
    }
    func testRecordedGlobalShortcutIsSavedOnPressAndCanReturnToDefault() throws {
        _ = NSApplication.shared
        let f = try SyntheticFixture(); defer { f.cleanup() }
        let accept = HotKey.Registration(register: { _, _, _ in noErr }, unregister: {})
        let host = FakeHost(), tools = HeybeTools(line: try library(f), host: host, origins: FakeOrigins(), register: { shortcut, action in
            HotKey(keyCode: shortcut.keyCode, modifiers: shortcut.modifiers, registration: accept, action: action)
        })
        let slot = try XCTUnwrap(tools.queueShortcut)
        XCTAssertTrue(slot.set(nil)); XCTAssertFalse(slot.isStandard)
        let recorder = ShortcutRecorder(); var results = [KeyShortcut?]()
        recorder.onFinish = { results.append($0) }
        func press(_ code: UInt16, _ text: String, _ flags: NSEvent.ModifierFlags) throws {
            recorder.window.sendEvent(try XCTUnwrap(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0,
                windowNumber: 0, context: nil, characters: text, charactersIgnoringModifiers: text, isARepeat: false, keyCode: code)))
        }
        recorder.beginRecording()
        try press(5, "g", []); XCTAssertTrue(results.isEmpty)
        try press(5, "g", [.control, .option]); recorder.windowDidResignKey(Notification(name: NSWindow.didResignKeyNotification))
        XCTAssertEqual(results.count, 1)
        XCTAssertTrue(slot.set(try XCTUnwrap(results.first ?? nil))); XCTAssertEqual(slot.shortcut?.title, "⌃⌥G")
        XCTAssertTrue(slot.set(slot.standard)); XCTAssertTrue(slot.isStandard); XCTAssertEqual(slot.shortcut?.title, "⌃⌥V")
    }
    func testTwoFeaturesNeverShareAGlobalShortcutEvenWhileOneIsIdle() throws {
        _ = NSApplication.shared
        let f = try SyntheticFixture(); defer { f.cleanup() }
        let app = AppDelegate(line: try library(f), watchesFiles: false)
        var alerts = [String](); app.presentShortcutAlert = { alerts.append($0) }
        let snippets = try XCTUnwrap(app.tools.snippetShortcut), queue = try XCTUnwrap(app.tools.queueShortcut)
        // Neither slot is registered: there are no snippets and nothing is queued.
        XCTAssertFalse(snippets.isRegistered); XCTAssertFalse(queue.isRegistered)
        app.applyToolShortcut(snippets.standard, to: queue)
        XCTAssertEqual(queue.shortcut, queue.standard)
        XCTAssertEqual(alerts, [String(format: L("This shortcut is already used for %@"), snippets.title)])
        let search = try XCTUnwrap(app.line.globalSearchShortcut)
        app.applyToolShortcut(search, to: snippets)
        XCTAssertEqual(snippets.shortcut, snippets.standard); XCTAssertEqual(alerts.count, 2)
        // A feature does not conflict with itself, and "off" frees the keys.
        XCTAssertNil(app.globalShortcuts.conflict(keyCode: search.keyCode, modifiers: search.modifiers, owner: L("Search shelves from other apps")))
        XCTAssertTrue(snippets.set(nil))
        XCTAssertNil(app.globalShortcuts.conflict(keyCode: 4, modifiers: 4096 | 2048, owner: queue.title))
        // The toggle shortcut is stored in another form but compared by its keys.
        var registry = GlobalShortcutRegistry(); registry.add("toggle", Shortcut(keyCode: 50, modifiers: .control, key: "<"))
        XCTAssertEqual(registry.conflict(keyCode: 50, modifiers: 4096, owner: "snippets"), "toggle")
        XCTAssertNil(registry.conflict(keyCode: 50, modifiers: 4096 | 512, owner: "snippets"))
    }
    func testSnippetFieldsRenderOnceAndUnknownBracesStay() {
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let renderer = SnippetRenderer(now: { date }, locale: Locale(identifier: "tr_TR"), clipboard: { "{tarih}" })
        let day = renderer.render("{tarih}")
        XCTAssertTrue(day.contains("2023") && day.contains("11")); XCTAssertEqual(renderer.render("{DATE}"), day)
        XCTAssertEqual(renderer.render("{pano}"), "{tarih}", "Inserted text is not expanded again")
        XCTAssertEqual(renderer.render("{ {x} {{clipboard}} }"), "{ {x} {{tarih}} }")
        XCTAssertEqual(SnippetRenderer(clipboard: { nil }).render("a{pano}b{"), "ab{")
    }
    func testSnippetFileIsPrivateAndAnUnreadableFileIsNeverOverwritten() throws {
        let f = try SyntheticFixture(); defer { f.cleanup() }
        let url = f.folder.appendingPathComponent("Snippets/snippets.json")
        let store = SnippetFileStore(url: url)
        var snippet = Snippet(title: "Hi", body: "Hello"); try store.save(snippet)
        snippet.body = "Hello again"; try store.save(snippet)
        XCTAssertEqual(SnippetFileStore(url: url).snippets, [snippet])
        XCTAssertEqual((try FileManager.default.attributesOfItem(atPath: url.path)[.posixPermissions] as? NSNumber)?.intValue, 0o600)
        try store.remove(snippet.id); XCTAssertEqual(SnippetFileStore(url: url).snippets, [])
        let damaged = Data("not json".utf8); try damaged.write(to: url)
        let blocked = SnippetFileStore(url: url)
        XCTAssertFalse(blocked.isReadable); XCTAssertThrowsError(try blocked.save(snippet))
        XCTAssertEqual(try Data(contentsOf: url), damaged)
    }
    func testChosenSnippetIsPastedOrCopiedWhenPasteFails() throws {
        let f = try SyntheticFixture(); defer { f.cleanup() }
        let host = FakeHost(), tools = HeybeTools(line: try library(f), host: host, origins: FakeOrigins())
        tools.showSnippets(); XCTAssertEqual(host.openedSettings, 1)
        let snippet = Snippet(title: "Reply", body: "Re: {pano}"); try tools.snippets.save(snippet)
        host.clipboard = "offer"; tools.showSnippets(); host.choose?(snippet.id.uuidString)
        XCTAssertEqual(host.pastedTexts, ["Re: offer"]); XCTAssertEqual(host.copied, [])
        host.outcome = .noTarget; host.choose?(snippet.id.uuidString)
        XCTAssertEqual(host.copied, ["Re: offer"])
    }
    func testForegroundHistoryNamesTheAppThatWroteTheClipboard() {
        var now = Date(), front: String? = "bank", count = 1
        let history = ForegroundAppHistory(now: { now }, frontmost: { front }, changeCount: { count })
        count = 2 // Copied in the bank app, then switched away before the watcher looked.
        front = "editor"; history.recordActivation("editor"); now.addTimeInterval(5)
        front = "mail"; history.recordActivation("mail"); now.addTimeInterval(5)
        XCTAssertEqual(history.possibleOrigins(), ["bank"])
        count = 3; XCTAssertEqual(history.possibleOrigins(), ["mail"])
        front = "editor"; count = 4
        XCTAssertTrue(history.possibleOrigins().contains("mail"), "A copy that lands just after leaving still counts")
    }
    func testCopiesFromExcludedAppsAreNeverRead() throws {
        let f = try SyntheticFixture(); defer { f.cleanup() }
        let origins = FakeOrigins(); var declared: String?
        let tools = HeybeTools(line: try library(f), host: FakeHost(), origins: origins, declaredOrigin: { declared })
        let source = FakeCopySource(); var received = [String]()
        let watcher = TextClipboardWatcher(source: source, onText: { received.append($0) }, isExcluded: { tools.isExcludedCopy() })
        watcher.start(); defer { watcher.stop() }
        func copy(_ text: String) { source.text = text; source.changeCount += 1; watcher.check() }
        origins.value = ["bank"]; copy("before"); XCTAssertEqual(received, ["before"])
        tools.exclusions.add("bank"); source.dataReads = 0
        copy("secret"); XCTAssertEqual(source.dataReads, 0)
        origins.value = ["mail"]; watcher.check(); declared = "bank"; copy("declared secret"); XCTAssertEqual(source.dataReads, 0)
        declared = nil; copy("public"); XCTAssertEqual(received, ["before", "public"])
        XCTAssertEqual(AppExclusionList(defaults: f.defaults).bundleIDs, ["bank"])
        tools.exclusions.remove("bank"); origins.value = ["bank"]; copy("allowed"); XCTAssertEqual(received.last, "allowed")
    }
    func testAppRoutesQueueAndConvertFromTheShelf() throws {
        let f = try SyntheticFixture(); defer { f.cleanup() }
        _ = NSApplication.shared
        let line = try library(f); line.setPresentation(.all, requestFocus: false)
        let id = try add("hello", to: line)
        let board = NSPasteboard(name: .init("heybe-tools-\(UUID())")); defer { board.releaseGlobally() }
        let app = AppDelegate(line: line, watchesFiles: false, copyPasteboard: board, ownsKeyboardFocus: { false })
        func run(_ command: String) throws {
            let palette = try XCTUnwrap(app.commandPalette)
            palette.table.selectRowIndexes(IndexSet(integer: try XCTUnwrap(palette.visibleCommands.firstIndex { $0.id == command })), byExtendingSelection: false)
            palette.executeSelected()
        }
        line.focusShelf(.texts, requestFocus: false); line.texts.select(id, width: 1000)
        app.showCommands(origin: .line); try run(KeyboardAction.queuePaste.rawValue)
        XCTAssertEqual(app.tools.queue.ids, [id])
        app.showCommands(origin: .line); try run(KeyboardAction.transformText.rawValue)
        try run("case.upper")
        XCTAssertEqual(board.string(forType: .string), "HELLO"); XCTAssertNil(app.commandPalette)
        XCTAssertEqual(line.texts.entries.count, 2)
        board.clearContents(); board.setString("x", forType: .init("org.nspasteboard.ConcealedType")); board.setString("pw", forType: .string)
        XCTAssertNil(app.readClipboardText())
    }
}
