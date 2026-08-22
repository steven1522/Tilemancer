#!/bin/bash
#
# Fetches the whisper.cpp framework that dictation is built on.
#
# The framework is 131 MB, which is too much to keep in git, so it is fetched
# instead — pinned to one release and checked against its hash, so every build
# links the same code.
#
# Run this once after cloning. Xcode looks for the result in Vendor/.

set -euo pipefail

VERSION="v1.9.2"
SHA256="af74fed13ea7f2d5ca2a39d9f58ec177713fafd7cab63aef4e27b79f3ceca80b"
URL="https://github.com/ggml-org/whisper.cpp/releases/download/${VERSION}/whisper-${VERSION}-xcframework.zip"

cd "$(dirname "$0")/.."
VENDOR="$PWD/Vendor"

if [ -d "$VENDOR/whisper.xcframework" ]; then
	echo "whisper.xcframework is already in Vendor/ — delete it to fetch again."
	exit 0
fi

mkdir -p "$VENDOR"
ARCHIVE="$VENDOR/whisper.zip"

echo "Fetching whisper.cpp ${VERSION}…"
curl -fL# -o "$ARCHIVE" "$URL"

echo "Checking it…"
echo "${SHA256}  ${ARCHIVE}" | shasum -a 256 -c -

# The archive holds build-apple/whisper.xcframework; the framework is lifted out
# so the path in the Xcode project stays Vendor/whisper.xcframework.
unzip -q -o "$ARCHIVE" -d "$VENDOR"
mv "$VENDOR/build-apple/whisper.xcframework" "$VENDOR/whisper.xcframework"
rm -rf "$VENDOR/build-apple" "$ARCHIVE"

echo "Done — Vendor/whisper.xcframework"
