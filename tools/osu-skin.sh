#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
rm -rf build/osu-skin build/Bloosu-Blood.osk
mkdir -p build/osu-skin
swiftc -O -o build/draw-osu-skin tools/osu-skin.swift
build/draw-osu-skin build/osu-skin
cd build/osu-skin
find . -type f -exec touch -t 202701010000 {} +
find . -type f | LC_ALL=C sort | zip -qX9 ../Bloosu-Blood.osk -@
du -h ../Bloosu-Blood.osk
