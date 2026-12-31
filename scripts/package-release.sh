#!/bin/bash
# Package MarkTrail release artifacts: universal .zip, .dmg, source zip, SHA256SUMS, and Homebrew Cask.
set -euo pipefail
cd "$(dirname "$0")/.."

tag="${1:-}"
if [[ -z "$tag" ]]; then
  ver=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Info.plist)
  tag="v${ver}"
fi
version="${tag#v}"
arch_label="${ARCH_LABEL:-universal}"
repo="${GITHUB_REPOSITORY:-zhangkkan/MarkTrail}"

if [[ ! -d dist/MarkTrail.app ]]; then
  echo "Missing dist/MarkTrail.app. Run ./build.sh --universal first." >&2
  exit 1
fi

mkdir -p dist
zip_name="MarkTrail-${tag}-${arch_label}.zip"
dmg_name="MarkTrail-${tag}-${arch_label}.dmg"
src_name="MarkTrail-${tag}-source.zip"

rm -f "dist/${zip_name}" "dist/${dmg_name}" "dist/${src_name}" dist/SHA256SUMS.txt dist/marktrail.rb

# 1. App ZIP (preserves macOS bundle metadata and signature)
ditto -c -k --sequesterRsrc --keepParent dist/MarkTrail.app "dist/${zip_name}"

# 2. App DMG with /Applications drag-install link
dmg_stage=$(mktemp -d .build-dmg.XXXXXX)
trap 'rm -rf "$dmg_stage"' EXIT
ditto dist/MarkTrail.app "${dmg_stage}/MarkTrail.app"
ln -s /Applications "${dmg_stage}/Applications"
hdiutil create -volname "MarkTrail" -srcfolder "$dmg_stage" -ov -format UDZO "dist/${dmg_name}"

# 3. Clean source release archive
./scripts/source-release.sh
cp dist/MarkTrail-source.zip "dist/${src_name}"

# 4. SHA-256 checksums
(cd dist && shasum -a 256 "${dmg_name}" "${zip_name}" "${src_name}" > SHA256SUMS.txt)
cat dist/SHA256SUMS.txt

# 5. Render ready-to-publish Homebrew Cask formula
dmg_sha=$(awk -v f="${dmg_name}" '$2 == f { print $1 }' dist/SHA256SUMS.txt)
sed \
  -e "s|__VERSION__|${version}|g" \
  -e "s|__TAG__|${tag}|g" \
  -e "s|__SHA256__|${dmg_sha}|g" \
  -e "s|__REPO__|${repo}|g" \
  -e "s|__DMG__|${dmg_name}|g" \
  packaging/homebrew/marktrail.rb > dist/marktrail.rb

echo "Packaged release artifacts for ${tag} in dist/"
