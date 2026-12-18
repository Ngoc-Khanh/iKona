#!/bin/bash
# Builds a Release iKona, signs it with the self-signed identity and packages it as a DMG.
#
# Output in build/release/:
#   iKona-<version>.dmg          the app, an /Applications shortcut and the install guide
#   iKona-<version>.dmg.sha256   checksum to publish next to the DMG
#   iKona-<version>.xcarchive    archive with the dSYMs, kept for symbolicating crash reports
#
# The identity comes from scripts/create-signing-identity.sh. The app is not notarized: before the first
# launch of each version, users remove the quarantine mark with one Terminal command (see docs/INSTALL.md).
#
# Usage: scripts/release.sh
# Environment: IKONA_SIGNING_DIR overrides ~/.ikona/signing.
set -euo pipefail

readonly IDENTITY_NAME="iKona Self-Signed"
readonly SIGNING_DIR="${IKONA_SIGNING_DIR:-$HOME/.ikona/signing}"
readonly KEYCHAIN="$SIGNING_DIR/iKona-signing.keychain-db"
readonly KEYCHAIN_PASSWORD_FILE="$SIGNING_DIR/keychain-password"

readonly ROOT_DIR=$(cd "$(dirname "$0")/.." && pwd)
readonly OUTPUT_DIR="$ROOT_DIR/build/release"
readonly ARCHIVE="$OUTPUT_DIR/iKona.xcarchive"
readonly DMG_ROOT="$OUTPUT_DIR/dmg-root"

fail() {
    echo "error: $*" >&2
    exit 1
}

# xcode-select may point to the Command Line Tools, which cannot build the app.
if [[ -z "${DEVELOPER_DIR:-}" && "$(xcode-select -p)" == *CommandLineTools* ]]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

[[ -e "$KEYCHAIN" ]] || fail "no signing keychain at $KEYCHAIN. Run scripts/create-signing-identity.sh first."
security unlock-keychain -p "$(<"$KEYCHAIN_PASSWORD_FILE")" "$KEYCHAIN"
identity=$(security find-certificate -c "$IDENTITY_NAME" -Z "$KEYCHAIN" | awk '/SHA-1 hash:/ { print $3 }')
[[ -n "$identity" ]] || fail "\"$IDENTITY_NAME\" is not in $KEYCHAIN."

sign() {
    codesign --force --sign "$identity" --keychain "$KEYCHAIN" --timestamp=none "$@"
}

echo "==> Archiving the Release build (unsigned; signed below)"
rm -rf "$ARCHIVE" "$DMG_ROOT"
mkdir -p "$OUTPUT_DIR"
xcodebuild archive \
    -project "$ROOT_DIR/iKona.xcodeproj" \
    -scheme iKona \
    -configuration Release \
    -destination 'generic/platform=macOS' \
    -archivePath "$ARCHIVE" \
    -derivedDataPath "$OUTPUT_DIR/DerivedData" \
    CODE_SIGNING_ALLOWED=NO \
    -quiet

app="$ARCHIVE/Products/Applications/iKona.app"
[[ -d "$app" ]] || fail "the archive has no iKona.app."
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")
build=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$app/Contents/Info.plist")
channel=$(/usr/libexec/PlistBuddy -c 'Print :IKonaReleaseChannel' "$app/Contents/Info.plist" 2>/dev/null || echo "missing")

tag="v$version"
if [[ "$channel" == beta ]]; then
    tag="$tag-beta"
fi

echo "==> Signing iKona $version ($build, channel $channel) with \"$IDENTITY_NAME\""
mkdir -p "$DMG_ROOT"
ditto "$app" "$DMG_ROOT/iKona.app"
app="$DMG_ROOT/iKona.app"
# Inside out: nested code first, the app last. No --deep, which would hide unsigned nested code.
shopt -s nullglob
for nested in "$app"/Contents/Frameworks/*.framework "$app"/Contents/Frameworks/*.dylib; do
    sign "$nested"
done
shopt -u nullglob
sign "$app"

echo "==> Verifying the signature"
codesign --verify --deep --strict "$app"
requirement=$(codesign --display --requirements - "$app" 2>&1)
[[ "$requirement" == *"certificate leaf = H\"$(tr '[:upper:]' '[:lower:]' <<< "$identity")\""* ]] ||
    fail "unexpected designated requirement: $requirement"
echo "    architectures: $(lipo -archs "$app/Contents/MacOS/iKona")"

echo "==> Packaging the DMG"
ln -s /Applications "$DMG_ROOT/Applications"
cp "$ROOT_DIR/docs/INSTALL.md" "$DMG_ROOT/How to install.txt"
cp "$ROOT_DIR/docs/INSTALL.vi.md" "$DMG_ROOT/Hướng dẫn cài đặt.txt"
dmg="$OUTPUT_DIR/iKona-$version.dmg"
rm -f "$dmg" "$dmg.sha256"
hdiutil create -volname "iKona $version" -srcfolder "$DMG_ROOT" -fs HFS+ -format UDZO -quiet "$dmg"
sign "$dmg"
codesign --verify "$dmg"
(cd "$OUTPUT_DIR" && shasum -a 256 "$(basename "$dmg")" > "$(basename "$dmg").sha256")

rm -rf "$OUTPUT_DIR/iKona-$version.xcarchive"
mv "$ARCHIVE" "$OUTPUT_DIR/iKona-$version.xcarchive"
rm -rf "$DMG_ROOT"

echo
echo "Done: $dmg"
cat "$dmg.sha256"

echo "==> Tag this release as $tag"
