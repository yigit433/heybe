# Heybe

Heybe is a macOS menu bar clipboard shelf, forked from ClipBoardLine and Tendedero.

- Code is in `Sources/Heybe`, tests in `Tests`. `contracts/` holds shared behavior cases that the tests read.
- Heybe's own features live in their own types: `PasteQueue`, `TextTransform`, `Snippets`, `AppExclusions`, `GlobalShortcutSlot`, joined by `HeybeTools`. `AppDelegate` only implements `HeybeToolsHost`.
- Checks: `bash scripts/build-app.sh`, `bash scripts/test-clipboard.sh`, `bash scripts/test-history.sh`, `swift scripts/check-strings.swift`. `swift test` needs Xcode.
- `scripts/test-history.sh` runs only the cases listed in `Tests/Standalone/HistoryTestRunner.swift`; add new ones there.
- `L(...)` takes a plain literal, and every key needs a line in all nine `Localizable.strings` files.
- Tests use synthetic data, their own preferences and a named pasteboard, never the user's clipboard or library.
- Keep `LICENSE`, the third-party notices and the attribution to both upstream projects.
- Never commit clipboard content, databases, keys or signing material.
