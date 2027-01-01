#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p try/renew/hub
head -c 32 /dev/urandom > try/renew/key
for ending in linux-x64.tar.gz macos-arm64.dmg windows-x64.zip; do echo none > "try/renew/hub/Bloosu-9.0.1-$ending"; done
key=$(blood run tools/sign.blood -- 9.0.1 try/renew/hub try/renew/key 2>&1 | sed -n 's/.*with the key //p' | tr -d '\r')
[ ${#key} = 64 ]
perl -pi -e 's{"https://github.com/blazee5/bloosu/releases"}{"http://127.0.0.1:8123/releases"}; s/"=https"/"=http"/' src/app/herald.blood
KEY=$key perl -pi -e 's/(RELEASE_KEY: str = )"[^"]+"/$1"$ENV{KEY}"/' src/app/upgrade.blood
for version in 9.0.1 9.0.0; do
  VERSION=$version perl -pi -e 's/(const VERSION: str = )"[^"]+"/$1"$ENV{VERSION}"/' src/screens/menu.blood
  blood build bloosu.main -o "try/renew/$version.exe"
done
git checkout -q src
cp -r build/bloosu-windows-x64 try/renew/bloosu-windows-x64
cp try/renew/9.0.1.exe try/renew/bloosu-windows-x64/bloosu.exe
echo newer >> try/renew/bloosu-windows-x64/swscale-10.dll
rm try/renew/hub/Bloosu-9.0.1-windows-x64.zip
(cd try/renew && 7z a -tzip hub/Bloosu-9.0.1-windows-x64.zip bloosu-windows-x64 > /dev/null)
blood run tools/sign.blood -- 9.0.1 try/renew/hub try/renew/key
