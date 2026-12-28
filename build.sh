#!/bin/bash
set -eu
cd "$(dirname "$0")"
app=PawDash.app/Contents
mkdir -p "$app/MacOS" "$app/Resources"
cp Info.plist "$app/"
swiftc -module-cache-path .buildcache Cat.swift Icon.swift -o iconbuilder
./iconbuilder
swiftc -module-cache-path .buildcache -O -target arm64-apple-macosx13.0 Cat.swift Stats.swift Panel.swift main.swift -o "$app/MacOS/PawDash"
codesign --force --sign - PawDash.app
codesign --verify --strict PawDash.app
