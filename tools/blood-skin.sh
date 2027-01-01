#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
rm -rf build/blood-skin build/Bloodbeat-Blood.osk
mkdir -p build/blood-skin
swiftc -O -o build/draw-blood-skin tools/blood-skin.swift
build/draw-blood-skin build/blood-skin
cd build/blood-skin
find . -type f -exec touch -t 202701010000 {} +
find . -type f | LC_ALL=C sort | zip -qX9 ../Bloodbeat-Blood.osk -@
du -h ../Bloodbeat-Blood.osk
