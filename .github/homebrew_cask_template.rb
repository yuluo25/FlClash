cask "flclash-quality" do
  version "VERSION"

  on_macos do
    arch arm: "arm64", intel: "amd64"

    sha256 arm:   "ARM_SHA256",
           intel: "AMD_SHA256"

    url "https://github.com/yuluo25/FlClash/releases/download/v#{version}/FlClashQuality-#{version}-macos-#{arch}.dmg"
  end

  name "FlClash Quality"
  desc "Multi-platform proxy client based on the Concord core"
  homepage "https://github.com/yuluo25/FlClash"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on :macos

  app "FlClash Quality.app"

  postflight_steps do
    run "/usr/bin/xattr",
        args:           ["-rd", "com.apple.quarantine", "{{appdir}}/FlClash Quality.app"],
        writable_paths: ["FlClash Quality.app"],
        writable_base:  :appdir
  end

  uninstall quit: "com.follow.clash.quality"

  zap trash: [
    "~/Library/Application Support/com.follow.clash.quality",
    "~/Library/Caches/com.follow.clash.quality",
    "~/Library/Preferences/com.follow.clash.quality.plist",
    "~/Library/Saved Application State/com.follow.clash.quality.savedState",
  ]
end
