#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
swiftc -swift-version 6 -parse-as-library Sources/MyCat/{SceneState,CatVisits,VisitArtwork,CatRoutine,CatSleep,CatHandoff,FloorPlay,DesktopActivity,TypingMotion,MouseMotion,WindowTime,WindowArtwork,Artwork,RoomAppearance,SpriteRaster,ScreenWork,RoomProps,ScreenArtwork}.swift Windows/ExportArtwork.swift -o "$work/export"
"$work/export"
for size in 16 32 48 256; do
    sips -s format png -z "$size" "$size" support/AppIcon.icns --out "$work/$size.png" >/dev/null
done
python3 - "$work" <<'PYICON'
from pathlib import Path
import struct, sys

entries = bytearray()
payload = bytearray()
sizes = (16, 32, 48, 256)
for size in sizes:
    png = (Path(sys.argv[1]) / f"{size}.png").read_bytes()
    offset = 6 + 16 * len(sizes) + len(payload)
    entries.extend(struct.pack("<BBBBHHII", size % 256, size % 256, 0, 0, 1, 32, len(png), offset))
    payload.extend(png)
Path("Windows/Art/MyCat.ico").write_bytes(struct.pack("<HHH", 0, 1, len(sizes)) + entries + payload)
PYICON
