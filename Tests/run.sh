#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p .build/cache
swiftc -module-cache-path .build/cache Sources/History.swift Tests/HistoryTests.swift -o .build/history-tests
.build/history-tests
bundle=.build/Smoke.app/Contents
mkdir -p "$bundle/MacOS" "$bundle/Resources"
cp -R dist/MarkTrail.app/Contents/Resources/Web "$bundle/Resources/"
swiftc -module-cache-path .build/cache -target "$(uname -m)-apple-macos14.0" Sources/{History,Model,Reader,Editor}.swift Tests/Smoke.swift -o "$bundle/MacOS/Smoke"
"$bundle/MacOS/Smoke"
