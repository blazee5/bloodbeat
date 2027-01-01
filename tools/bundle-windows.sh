#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
app=build/bloodbeat-windows-x64
mkdir -p "$app"
blood build bloodbeat.main -o "$app/bloodbeat.exe"
powershell -NoProfile -ExecutionPolicy Bypass -File host/pc/icon.ps1 "$app/bloodbeat.exe" host/pc/icon.ico
cp build/sdl/lib/x64/SDL3.dll build/ffmpeg/bin/*.dll "$app/"
runtime=$(find "/c/Program Files/Microsoft Visual Studio" -path "*/Redist/MSVC/*/x64/*.CRT/vcruntime140.dll" | sort | tail -1)
cp "$runtime" "$app/"
ls -la "$app"
