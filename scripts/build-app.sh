#!/bin/bash
# Builds Heybe.app from source with an ad-hoc signature.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
CONFIG="${1:-release}"
case "$CONFIG" in debug|release) ;; *) echo "Usage: bash scripts/build-app.sh [debug|release]" >&2; exit 2 ;; esac
case "${HEYBE_BUNDLE_MODELS:-0}" in 0|1) ;; *) echo "HEYBE_BUNDLE_MODELS must be 0 or 1" >&2; exit 2 ;; esac
test -f Sources/Heybe/main.swift || { echo "Run from a complete Heybe source checkout" >&2; exit 1; }
OUT="$ROOT/.build/app"
APP="$ROOT/build/Heybe.app"
FRAMEWORK="$ROOT/.build/artifacts/sparkle/Sparkle/Sparkle.xcframework/macos-arm64_x86_64/Sparkle.framework"
mkdir -p "$OUT/ModuleCache" "$ROOT/build"
if [ -L "$APP" ]; then
  echo "Refusing a symbolic-link output" >&2; exit 1
fi
swift package resolve
test -d "$FRAMEWORK" || { echo "The pinned Sparkle 2.10.0 framework is missing" >&2; exit 1; }
SDK="${SDKROOT:-$(xcrun --show-sdk-path)}"
ARCH="$(uname -m)"
case "$ARCH" in arm64|x86_64) ;; *) echo "Unsupported build architecture" >&2; exit 1 ;; esac

OPT=(-O)
if [ "$CONFIG" = debug ]; then OPT=(-Onone -g); fi
swiftc "${OPT[@]}" -module-name Heybe -wmo -num-threads "$(sysctl -n hw.physicalcpu)" -swift-version 5 -sdk "$SDK" -target "$ARCH-apple-macosx14.0" \
  -file-prefix-map "$ROOT=." -module-cache-path "$OUT/ModuleCache" \
  -F "$(dirname "$FRAMEWORK")" -framework Sparkle \
  -Xlinker -rpath -Xlinker @executable_path/../Frameworks \
  Sources/Heybe/*.swift -o "$OUT/Heybe"

# Refuse an unrelated target. The builder never installs or launches anything.
if [ -e "$APP" ]; then
  python3 - "$APP" <<'PY'
import pathlib, plistlib, sys
app = pathlib.Path(sys.argv[1])
if app.is_symlink() or not app.is_dir():
    raise SystemExit('The output is not a normal application directory')
info = plistlib.loads((app / 'Contents/Info.plist').read_bytes())
if info.get('CFBundleIdentifier') != 'io.github.yigit433.heybe':
    raise SystemExit('Refusing to replace a different application')
PY
fi
STAGE="$OUT/Heybe.app"
rm -rf "$STAGE"
mkdir -p "$STAGE/Contents/MacOS" "$STAGE/Contents/Resources" "$STAGE/Contents/Frameworks"
cp "$OUT/Heybe" "$STAGE/Contents/MacOS/Heybe"
ditto "$FRAMEWORK" "$STAGE/Contents/Frameworks/Sparkle.framework"
cp "$ROOT/.build/artifacts/sparkle/Sparkle/LICENSE" "$STAGE/Contents/Resources/LICENSE-Sparkle.txt"
cp "$ROOT/LICENSE" "$STAGE/Contents/Resources/LICENSE.txt"
for document in THIRD_PARTY_NOTICES.md PRIVACY.md SECURITY.md; do
  if [ -f "$ROOT/$document" ]; then cp "$ROOT/$document" "$STAGE/Contents/Resources/$document"; fi
done

swiftc -sdk "$SDK" -file-prefix-map "$ROOT=." scripts/make-icon.swift -o "$OUT/make-icon"
"$OUT/make-icon" "$OUT/icon.png"
sips -z 512 512 "$OUT/icon.png" --out "$OUT/icon512.png" >/dev/null
python3 - "$ROOT" "$OUT" "$STAGE" <<'PY'
import json, pathlib, plistlib, struct, sys
root, out, app = map(pathlib.Path, sys.argv[1:])
records = []
for kind, path in [(b'ic09', out / 'icon512.png'), (b'ic10', out / 'icon.png')]:
    data = path.read_bytes()
    records.append(kind + struct.pack('>I', len(data) + 8) + data)
body = b''.join(records)
(app / 'Contents/Resources/Heybe.icns').write_bytes(b'icns' + struct.pack('>I', len(body) + 8) + body)
state = json.loads((root / 'upstream-state.json').read_text())
version, build = state['forkVersion'], state['buildNumber']
languages = []
for folder in sorted((root / 'Sources/Heybe/Resources').glob('*.lproj')):
    languages.append(folder.stem)
    destination = app / 'Contents/Resources' / folder.name
    destination.mkdir()
    (destination / 'Localizable.strings').write_text((folder / 'Localizable.strings').read_text())
info = {
    'CFBundleName': 'Heybe', 'CFBundleDisplayName': 'Heybe',
    'CFBundleIdentifier': 'io.github.yigit433.heybe', 'CFBundleExecutable': 'Heybe',
    'CFBundleIconFile': 'Heybe', 'CFBundlePackageType': 'APPL',
    'CFBundleShortVersionString': version, 'CFBundleVersion': build,
    'CFBundleDevelopmentRegion': 'en', 'CFBundleLocalizations': languages,
    'LSMinimumSystemVersion': '14.0', 'LSUIElement': True, 'NSHighResolutionCapable': True,
    'SUEnableAutomaticChecks': False, 'SUAutomaticallyUpdate': False, 'SUAllowsAutomaticUpdates': False,
    'UTExportedTypeDeclarations': [{'UTTypeIdentifier': 'io.github.yigit433.heybe.library-id',
        'UTTypeConformsTo': ['public.data'], 'UTTypeDescription': 'Library item identifier'}],
    'NSDesktopFolderUsageDescription': 'Heybe watches the screenshot folder you choose.',
    'NSDocumentsFolderUsageDescription': 'Heybe watches only image folders you choose.',
    'NSDownloadsFolderUsageDescription': 'Heybe watches only image folders you choose.'
}
# No official feed, update key, credential helper or private signing profile is
# embedded. Both inherited updater paths reject this bundle ID.
for key in ('CFBundleShortVersionString', 'CFBundleVersion'):
    if not isinstance(info[key], str) or not info[key]:
        raise SystemExit(key + ' must be a nonempty string')
(app / 'Contents/Info.plist').write_bytes(plistlib.dumps(info))
PY
if [ "${HEYBE_BUNDLE_MODELS:-0}" = 1 ]; then
  bash scripts/bundle-search-models.sh "$STAGE"
fi

# An ad-hoc signature changes with every build, so macOS may ask again for
# permissions such as Accessibility after a rebuild.
EMBEDDED="$STAGE/Contents/Frameworks/Sparkle.framework/Versions/B"
codesign --force --sign - --options 0 --timestamp=none "$EMBEDDED/XPCServices/Installer.xpc"
codesign --force --sign - --options 0 --timestamp=none --preserve-metadata=entitlements "$EMBEDDED/XPCServices/Downloader.xpc"
codesign --force --sign - --options 0 --timestamp=none "$EMBEDDED/Autoupdate"
codesign --force --sign - --options 0 --timestamp=none "$EMBEDDED/Updater.app"
codesign --force --sign - --options 0 --timestamp=none "$STAGE/Contents/Frameworks/Sparkle.framework"
codesign --force --sign - --options 0 --timestamp=none "$STAGE"
codesign --verify --deep --strict "$STAGE"
if [ -d "$APP" ]; then rm -rf "$APP"; fi
ditto "$STAGE" "$APP"
codesign --verify --deep --strict "$APP"
echo "Built: $APP"
echo "Not installed or launched."
