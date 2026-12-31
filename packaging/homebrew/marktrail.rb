cask "marktrail" do
  version "__VERSION__"
  sha256 "__SHA256__"

  url "https://github.com/__REPO__/releases/download/__TAG__/__DMG__"
  name "MarkTrail"
  desc "Native macOS Markdown reader with local reading history and live editing"
  homepage "https://github.com/__REPO__"

  depends_on macos: ">= :sonoma"

  app "MarkTrail.app"

  zap trash: [
    "~/Library/Application Support/MarkTrail",
    "~/Library/Preferences/local.marktrail.reader.plist",
  ]

  caveats <<~EOS
    MarkTrail releases are currently ad-hoc signed rather than Apple notarized.
    If macOS blocks opening the app on first launch, run:
      xattr -dr com.apple.quarantine /Applications/MarkTrail.app
  EOS
end
