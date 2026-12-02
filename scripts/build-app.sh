#!/bin/sh
set -eu

project=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd "$project"

swift build -c release --product MyCat
binary_dir=$(swift build -c release --show-bin-path)
mkdir -p dist
stage=$(mktemp -d "$project/dist/.mycat.XXXXXX")
trap 'rm -rf "$stage"' EXIT

app="$stage/MyCat.app"
destination="$project/dist/MyCat.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/Art" "$app/Contents/Frameworks"
ditto "$binary_dir/Sparkle.framework" "$app/Contents/Frameworks/Sparkle.framework"
cp "$project"/.build/artifacts/*/Sparkle/LICENSE "$app/Contents/Resources/Sparkle-LICENSE"
install -m 755 "$binary_dir/MyCat" "$app/Contents/MacOS/MyCat"
/usr/bin/strip -S "$app/Contents/MacOS/MyCat"
cp support/Art/DuskRoom.png support/Art/Tabby.png support/Art/Person.png \
    support/Art/ClockOut.png support/Art/CatLife.png support/Art/CatHabits.png support/Art/CatWash.png support/Art/CatFloor.png support/Art/CatPlay.png \
    support/Art/WindowCity.png support/Art/WindowFields.png "$app/Contents/Resources/Art/"
cp -R support/Art/Cats "$app/Contents/Resources/Art/"
cp support/AppIcon.icns "$app/Contents/Resources/"
cp support/Info.plist "$app/Contents/Info.plist"
/usr/bin/plutil -lint "$app/Contents/Info.plist"
/usr/bin/codesign --sign - --force --timestamp=none "$app"

codesign --verify --strict --deep "$app"

if [ -e "$destination" ]; then
    mv "$destination" "$stage/previous.app"
fi
if ! mv "$app" "$destination"; then
    if [ -e "$stage/previous.app" ]; then
        mv "$stage/previous.app" "$destination"
    fi
    exit 1
fi
printf '%s\n' "$destination"
