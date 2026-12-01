#!/bin/sh
set -eu

project=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd "$project"
./scripts/build-app.sh
app=dist/MyCat.app
info="$app/Contents/Info.plist"
version=$(plutil -extract CFBundleShortVersionString raw "$info")
account=$(plutil -extract CFBundleIdentifier raw "$info")
set -- .build/artifacts/*/Sparkle/bin
tools=$1
if [ "$(lipo -archs "$app/Contents/MacOS/MyCat")" != arm64 ]; then
    echo "The macos-arm64 release requires an arm64 build." >&2
    exit 1
fi

# Generate from only this release. Other archives in dist may belong to older tags.
stage=$(mktemp -d "$project/dist/.release.XXXXXX")
trap 'rm -rf "$stage"' EXIT
archive="MyCat-v$version-macos-arm64.zip"
release="https://github.com/BenchBeach/DesktopPet/releases"
ditto -c -k --keepParent "$app" "$stage/$archive"
"$tools/generate_appcast" --account "$account" --maximum-deltas 0 \
    --download-url-prefix "$release/download/v$version/" --link "$release/tag/v$version" "$stage"
swift "$project/scripts/verify-update.swift" "$info" "$stage/appcast.xml" "$stage/$archive" \
    "$release/download/v$version/$archive"
mv "$stage/$archive" "dist/$archive"
mv "$stage/appcast.xml" dist/appcast.xml
printf 'Release assets: %s\n' "dist/$archive" "dist/appcast.xml"
