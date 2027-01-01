#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
app=build/Bloodbeat.app/Contents
mkdir -p "$app/MacOS" "$app/Resources"
cp tools/Info.plist "$app/Info.plist"
cp tools/Bloodbeat.icns "$app/Resources/Bloodbeat.icns"
cp host/pc/Licenses.txt "$app/Resources/Licenses.txt"
blood build bloodbeat.main -o "$app/MacOS/bloodbeat"
strip -x "$app/MacOS/bloodbeat"
codesign --force --sign - build/Bloodbeat.app
du -sh build/Bloodbeat.app
