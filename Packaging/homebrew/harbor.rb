# Homebrew cask for Harbor. Publish it in your own tap (github.com/Enuclea/homebrew-tap),
# then users install with:  brew install --cask Enuclea/tap/harbor
cask "harbor" do
  version "0.2.2"
  sha256 "02daf6b96d5cf464d22990fa68dba1972cc6f0f6edf8f1f4b57bc740d201490a"

  url "https://github.com/Enuclea/harbor/releases/download/v#{version}/Harbor-#{version}.dmg"
  name "Harbor"
  desc "Native terminal with SSH hosts, port redirects, SFTP, onboard AI & MCP, and browser access"
  homepage "https://github.com/Enuclea/harbor"

  auto_updates true
  depends_on macos: ">= :sonoma"

  app "Harbor.app"
  binary "#{appdir}/Harbor.app/Contents/MacOS/harbor-mcp"

  zap trash: [
    "~/Library/Application Support/Harbor",
    "~/Library/Logs/Harbor",
    "~/Library/Preferences/dev.harbor.Harbor.plist",
    "~/Library/Saved Application State/dev.harbor.Harbor.savedState",
    "~/.ssh/harbor",
  ]
end
