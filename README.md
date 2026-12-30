<div align="center">

<img src="docs/images/banner.jpg" alt="Heybe: a saddlebag for everything you copy. Images, text and links hang on shelves, with the text conversion menu in front." width="100%">

<h1>Heybe</h1>

**An open-source clipboard shelf for the Mac menu bar.**

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-1D2B3A)
![Swift 5 language mode](https://img.shields.io/badge/Swift-5-F05138)
![License: MIT](https://img.shields.io/badge/license-MIT-B23A34)
![Languages: 9](https://img.shields.io/badge/languages-9-E3A33B)

**English** · [Türkçe](README.tr.md)

</div>

A *heybe* is a woven bag with two pouches, slung over a saddle on long roads. This one hangs from your menu bar: the
images, text and links you copy wait on shelves at the top of the screen, and what is worth keeping goes into a local
Library.

Heybe is a fork of [ClipBoardLine](https://github.com/orkunisitmak/clipboardline), which is based on
[Tendedero](https://github.com/alejandrobujan/tendedero) by Alejandro Buján.

## Contents
- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Getting started](#getting-started)
- [Keyboard shortcuts](#keyboard-shortcuts)
- [Privacy and security](#privacy-and-security)
- [Architecture](#architecture)
- [Development](#development)
- [FAQ](#faq)
- [License and credits](#license-and-credits)

## Features
<img src="docs/images/shelves.jpg" alt="Three shelves with example images, texts and links hanging from clothes pegs" width="100%">

### New in Heybe
- **Paste queue:** Select items and press `Q` to line them up, then press `⌃⌥V` in any app. Each press pastes the next
  item, and an item leaves the queue only after it was pasted.
- **Text conversion:** Press `⇧D` on a text or link to format JSON, change case, make a slug, or encode and decode Base64
  and URLs. The result is copied and added as a new item; the original stays. Turkish i/İ and ı/I are handled correctly.
- **Snippets:** Keep the text you write often in **Settings → Snippets** and pick it with `⌃⌥H` in any app. `{date}`,
  `{time}` and `{clipboard}` are filled in for you.
- **Excluded apps:** Choose apps in **Settings → Sources**, and what you copy in them is not saved.

<img src="docs/images/tools.jpg" alt="The text conversion menu with a preview of each result, and the snippet menu" width="100%">

### From ClipBoardLine
- **Shelves:** Images, text and links each have their own shelf, with one search across all of them.
- **Library:** Folders, tags, names, notes and a Trash you can restore from, all on your Mac.
- **Images:** Text recognition (OCR), markup and a crop that keeps the original.
- **Links and video:** Link cards and video trimming.
- **Retention:** Unsaved copies are kept for 1 to 30 days, set per content type.
- **Languages:** English, Turkish, Azerbaijani, Spanish, French, Japanese, Korean, Brazilian Portuguese and Simplified
  Chinese.

Heybe also has its own icon and "Kilim" colors, runs only on the Mac, and keeps link previews off until you turn them on.

## Requirements
- macOS 14 or later
- For the ready-made download: a Mac with Apple silicon
- To build: a Swift toolchain (the Xcode Command Line Tools are enough) and Python 3

## Installation
1. Download the zip from the [latest release](https://github.com/yigit433/heybe/releases/latest) and unzip it.
2. Move `Heybe.app` to your Applications folder and open it.
3. The app is not notarized by Apple, so macOS blocks the first launch. Allow it in **System Settings → Privacy & Security →
   Open Anyway**.

### Build from source

```bash
git clone https://github.com/yigit433/heybe.git
cd heybe
bash scripts/build-app.sh
open build/Heybe.app
```

The first build downloads the pinned [Sparkle](https://sparkle-project.org/) release. To keep the app, move
`build/Heybe.app` to your Applications folder.

### Updating
Heybe does not check for updates. Download the new release, or run `git pull` and build again. The app is signed ad hoc, so
macOS may ask for the Accessibility permission again after an update.

## Getting started
1. Open Heybe. It lives in the menu bar and asks once whether it should handle your screenshots; both answers are fine and
   you can change it later.
2. In the menu bar menu, tick **Hang copied images** and **Hang copied text**. Both start off, and turning one on also shows
   its shelf. **Capture copied links** shows the shelf for single web links.
3. Copy something and press `⌃⌥T` to see the shelves. New screenshots are also put on the clipboard, ready to paste; you can
   turn that off in **Settings → Sources**.
4. To paste into other apps, allow Heybe in **System Settings → Privacy & Security → Accessibility**. Without this
   permission Heybe can still copy.

## Keyboard shortcuts
| Keys | Action | Where |
|---|---|---|
| `⌃⌥T` | Show or hide the shelves | Any app |
| `⌃⌥S` | Search the shelves | Any app |
| `⌃⌥V` | Paste the next item | Any app, while the queue has items |
| `⌃⌥H` | Choose a snippet | Any app, once you have a snippet |
| `Q` | Add to the paste queue | Shelves, Library, previews |
| `⇧D` | Convert text | Shelves, Library, previews |
| `Enter` / `⌘Enter` | Copy / paste into the previous app | Shelves, Library, previews |
| `Space` | Preview | Shelves, Library |
| `⌘K` | All actions | Shelves, Library |
| `P` / `⇧P` / `⌥P` | Pin / pin to a folder / name and pin | Shelves, Library |
| `S` / `⌫` | Take down / undo | Shelves |

You can change or turn off shortcuts in **Settings → Keyboard shortcuts**, which also has the complete list. For the Library,
see the [keyboard guide](docs/library-keyboard.md).

## Privacy and security
- **Local:** Your copies stay on your Mac and are never uploaded. There is no account and no analytics.
- **Network:** Link previews, when you turn them on, connect to the linked site, or to YouTube for its videos.
- **Not a password vault:** History is not encrypted. Keep passwords in a password manager, and add it to the excluded apps.
- **Excluded apps have limits:** macOS does not say which app wrote to the clipboard, so Heybe goes by the app that was in
  front. Excluding a browser covers every site in it, and screenshots are not affected.

Details are in [PRIVACY.md](PRIVACY.md). To report a vulnerability, see [SECURITY.md](SECURITY.md).

## Architecture
```mermaid
flowchart TD
    Delegate["AppDelegate<br/>menu bar, windows, pasting"] --> Line
    Delegate -. "HeybeToolsHost" .- Tools
    Line["Line<br/>shelves"] --> Store["LibraryStore<br/>local Library"]
    Tools["HeybeTools"] --> Queue["PasteQueue"]
    Tools --> Transform["TextTransform"]
    Tools --> Snippets["Snippets"]
    Tools --> Exclusions["AppExclusions"]
```

Heybe's own features are separate types joined by `HeybeTools`. They reach the clipboard, menus and other apps only through
the `HeybeToolsHost` protocol, so tests can run without touching a real clipboard.

```text
Sources/Heybe   App code and translations
Tests           Unit tests, a standalone runner and a UI harness
contracts       Behavior cases that the tests read
scripts         Build, test and icon scripts
docs            Keyboard guide, images and inherited ClipBoardLine documents
```

## Development
```bash
bash scripts/test-clipboard.sh
bash scripts/test-history.sh
swift scripts/check-strings.swift
swift test                          # needs Xcode
```

The first three need only the Command Line Tools. Tests use synthetic data and never read your clipboard or Library. Rules for
changes and translations are in [CONTRIBUTING.md](CONTRIBUTING.md).

## FAQ
**A shortcut does nothing. Why?**
`⌃⌥V` works only while the paste queue has items, and `⌃⌥H` only once you have saved a snippet. If another app uses the same
keys, record a different shortcut in **Settings → Keyboard shortcuts**.

**The text is copied but not pasted. What should I do?**
Pasting needs the Accessibility permission. If you rebuilt the app, remove Heybe from the list in System Settings and add it
again.

**Why is the queue empty after a restart?**
The paste queue is kept only in memory. The items themselves stay on the shelves and in the Library.

**Is there a Windows version?**
No. ClipBoardLine has a Windows edition; Heybe is only for the Mac.

## License and credits
Heybe is available under the [MIT License](LICENSE).

- [Tendedero](https://github.com/alejandrobujan/tendedero) by Alejandro Buján: the original app
- [ClipBoardLine](https://github.com/orkunisitmak/clipboardline): the Library, search, markup and keyboard work Heybe builds on
- [Sparkle](https://sparkle-project.org/) and [Apple MobileCLIP](https://github.com/apple-aiml-research/ml-mobileclip): see the
  [third-party notices](THIRD_PARTY_NOTICES.md)

Heybe is a separate project and is not endorsed by any of them.
