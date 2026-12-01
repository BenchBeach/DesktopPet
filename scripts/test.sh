#!/bin/sh
set -eu

project=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd "$project"
work=$(mktemp -d "${TMPDIR:-/tmp}/mycat-checks.XXXXXX")
trap 'rm -rf "$work"' EXIT

swiftc -swift-version 6 -parse-as-library \
    Sources/MyCat/SceneState.swift Sources/MyCat/CatVisits.swift Sources/MyCat/VisitArtwork.swift Sources/MyCat/CatRoutine.swift Sources/MyCat/CatSleep.swift \
    Sources/MyCat/CatHandoff.swift Sources/MyCat/FloorPlay.swift \
    Sources/MyCat/DesktopActivity.swift \
    Sources/MyCat/TypingMotion.swift Sources/MyCat/MouseMotion.swift Sources/MyCat/WindowTime.swift Sources/MyCat/WindowArtwork.swift \
    Sources/MyCat/Artwork.swift Sources/MyCat/RoomAppearance.swift Sources/MyCat/SpriteRaster.swift \
    Sources/MyCat/ScreenWork.swift Sources/MyCat/RoomProps.swift \
    Sources/MyCat/ScreenArtwork.swift Tests/SceneChecks.swift \
    -o "$work/scene-checks"
"$work/scene-checks"
