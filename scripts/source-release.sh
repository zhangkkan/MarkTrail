#!/bin/bash
# Run from any directory. Keep this allowlist in sync with the source tree.
set -euo pipefail
cd "$(dirname "$0")/.."
files=(
  .gitignore LICENSE README.md README.en.md CHANGELOG.md ROADMAP.md CONTRIBUTING.md THIRD_PARTY.md
  .github/workflows/{ci.yml,release.yml}
  .github/ISSUE_TEMPLATE/{bug_report.yml,feature_request.yml,config.yml}
  .github/PULL_REQUEST_TEMPLATE.md
  docs/icon.png docs/screenshots/{reader-light,reader-dark,live-edit,source-edit}.png
  packaging/homebrew/marktrail.rb
  Info.plist package.json package-lock.json build.sh
  Sources/{App,Editor,History,Model,Reader,Window}.swift
  Tests/{HistoryTests.swift,Smoke.swift,run.sh}
  Web/{editor.html,index.html,reader.css,reader.js}
  scripts/{blocks.js,editor.js,icon.swift,live.js,notices.mjs,package-release.sh,source-release.sh,table.js}
)
for f in "${files[@]}"; do
  if [[ ! -f "$f" || -L "$f" ]]; then echo "Expected a regular file: $f" >&2; exit 1; fi
done
if grep -El '(/Use[r]s/[^/]+/|/priva[t]e/var/folders/|/hom[e]/[^/]+/|-----BEGI[N] [A-Z ]*PRIVATE KEY|github_pat_[[:alnum:]_]{20,}|gh[pousr]_[[:alnum:]]{25,}|sk-[[:alnum:]_-]{32,}|https?://[^/[:space:]]+:[^/[:space:]]+@)' -- "${files[@]}"; then
  echo 'Review flagged files before packaging.' >&2
  exit 1
fi
node -e 'for (const p of Object.values(require("./package-lock.json").packages)) if (p.resolved && !p.resolved.startsWith("https://registry.npmjs.org/")) throw Error("Review lockfile URL")'
mkdir -p dist
stage=$(mktemp -d .build-release.XXXXXX)
trap 'rmdir "$stage"' EXIT
/usr/bin/zip -q -X "$stage/source.zip" "${files[@]}"
mv "$stage/source.zip" dist/MarkTrail-source.zip
/usr/bin/unzip -tq dist/MarkTrail-source.zip
