#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
app=build/bloodbeat-linux-x64
mkdir -p "$app"
blood build bloodbeat.main -o "$app/bloodbeat"
strip "$app/bloodbeat"
du -sh "$app"
