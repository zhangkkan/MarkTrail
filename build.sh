#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
universal=0
if [[ "${1:-}" == "--universal" || "${UNIVERSAL:-0}" == "1" ]]; then
  universal=1
fi
if [[ ! -f node_modules/mermaid/dist/mermaid.min.js || ! -x node_modules/.bin/esbuild || ! -d node_modules/@codemirror/view ]]; then
  npm ci --ignore-scripts --no-audit --no-fund
fi
bundle=dist/MarkTrail.app
res="$bundle/Contents/Resources"
web="$res/Web"
mkdir -p .build/cache "$bundle/Contents/MacOS" "$web" "$res/Licenses"
if [[ "$universal" == "1" ]]; then
  swiftc -module-cache-path .build/cache -target arm64-apple-macos14.0 -swift-version 5 -O Sources/*.swift -o .build/MarkTrail-arm64
  swiftc -module-cache-path .build/cache -target x86_64-apple-macos14.0 -swift-version 5 -O Sources/*.swift -o .build/MarkTrail-x86_64
  lipo -create .build/MarkTrail-arm64 .build/MarkTrail-x86_64 -output "$bundle/Contents/MacOS/MarkTrail"
  lipo -info "$bundle/Contents/MacOS/MarkTrail"
else
  swiftc -module-cache-path .build/cache -target "$(uname -m)-apple-macos14.0" -swift-version 5 -O Sources/*.swift -o "$bundle/Contents/MacOS/MarkTrail"
fi
swift -module-cache-path .build/cache scripts/icon.swift
iconutil -c icns .build/MarkTrail.iconset -o "$res/MarkTrail.icns"
plutil -lint Info.plist
cp Info.plist "$bundle/Contents/"
cp LICENSE "$res/Licenses/MarkTrail.txt"
node scripts/notices.mjs "$res/Licenses/ThirdPartyNotices.txt"
node_modules/.bin/esbuild scripts/editor.js --bundle --minify --target=safari17 --outfile="$web/editor.bundle.js"
for pkg in node_modules/@codemirror/* node_modules/@lezer/* node_modules/{crelt,style-mod,w3c-keyname}; do
  name=${pkg#node_modules/}
  if [[ -f "$pkg/LICENSE" ]]; then cp "$pkg/LICENSE" "$res/Licenses/${name//\//-}.txt"; fi
done
cp Web/{index.html,reader.css,reader.js,editor.html} node_modules/@highlightjs/cdn-assets/languages/swift.min.js node_modules/{markdown-it/dist/markdown-it.min.js,mermaid/dist/mermaid.min.js,@highlightjs/cdn-assets/highlight.min.js} "$web/"
cp node_modules/@highlightjs/cdn-assets/styles/github.min.css "$web/light.css"
cp node_modules/@highlightjs/cdn-assets/styles/github-dark.min.css "$web/dark.css"
for pkg in markdown-it mermaid @highlightjs/cdn-assets; do
  cp "node_modules/$pkg/LICENSE" "$res/Licenses/${pkg##*/}.txt"
done
codesign --force --sign - "$bundle"
codesign --verify --strict --verbose "$bundle"
du -sh "$bundle"
