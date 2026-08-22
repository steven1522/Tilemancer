#!/bin/bash
# Build, sign, notarize and staple a distributable Tilemancer.app.
#
#   ./Scripts/release.sh
#
# Requirements:
#   1. A "Developer ID Application" certificate in your keychain.
#   2. ExportOptions.plist in the repo root. Copy ExportOptions.plist.template
#      and set your team ID. The file is gitignored.
#   3. Stored notary credentials:
#      xcrun notarytool store-credentials "tilemancer" \
#        --apple-id "you@example.com" --team-id YOUR_TEAM_ID
#
# Set NOTARY_PROFILE to use a different keychain profile name.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

PROFILE="${NOTARY_PROFILE:-tilemancer}"
OPTIONS="ExportOptions.plist"
BUILD="build"

if [ ! -f "$OPTIONS" ]; then
    echo "error: $OPTIONS not found. Copy $OPTIONS.template and set your team ID." >&2
    exit 1
fi

TEAM_ID="$(/usr/libexec/PlistBuddy -c "Print :teamID" "$OPTIONS")"
if [ "$TEAM_ID" = "YOUR_TEAM_ID" ]; then
    echo "error: set your team ID in $OPTIONS." >&2
    exit 1
fi

# Dictation links whisper.cpp, which is fetched rather than committed.
if [ ! -d "Vendor/whisper.xcframework" ]; then
    echo "==> Fetching whisper.cpp"
    ./Scripts/fetch-whisper.sh
fi

rm -rf "$BUILD"

echo "==> Archiving"
xcodebuild -project Tilemancer.xcodeproj -scheme Tilemancer -configuration Release \
    -archivePath "$BUILD/Tilemancer.xcarchive" \
    DEVELOPMENT_TEAM="$TEAM_ID" \
    archive

echo "==> Exporting with Developer ID"
xcodebuild -exportArchive \
    -archivePath "$BUILD/Tilemancer.xcarchive" \
    -exportOptionsPlist "$OPTIONS" \
    -exportPath "$BUILD/export"

APP="$BUILD/export/Tilemancer.app"

echo "==> Notarizing"
ditto -c -k --keepParent "$APP" "$BUILD/upload.zip"
xcrun notarytool submit "$BUILD/upload.zip" --keychain-profile "$PROFILE" --wait
rm "$BUILD/upload.zip"

echo "==> Stapling"
# Staple the app, not the uploaded zip. The zip that was submitted has no
# ticket, so the distributable is zipped again after this step.
xcrun stapler staple "$APP"

echo "==> Verifying"
xcrun stapler validate "$APP"
spctl -a -vvv -t install "$APP"
codesign --verify --deep --strict "$APP"

ditto -c -k --keepParent "$APP" "$BUILD/Tilemancer.zip"
echo
echo "Done: $BUILD/Tilemancer.zip"
