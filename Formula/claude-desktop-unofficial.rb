class ClaudeDesktopUnofficial < Formula
  desc "Unofficial Linux packaging of Anthropic's Claude Desktop"
  homepage "https://github.com/aaddrick/claude-desktop-debian"
  version "20.3155.2-3.3.27"
  # The license covers this project's packaging. The bundled Claude Desktop
  # application is Anthropic's proprietary software.
  license any_of: ["MIT", "Apache-2.0"]

  if Hardware::CPU.arm?
    url "https://github.com/aaddrick/claude-desktop-debian/releases/download/v3.3.27%2Bclaude20.3155.2/claude-desktop-unofficial-20.3155.2-3.3.27-arm64.AppImage"
    sha256 "b74c855d981a4b519d1b4cc331721b19bd9271c31d27e3a25418901dfaca99d4"
  else
    url "https://github.com/aaddrick/claude-desktop-debian/releases/download/v3.3.27%2Bclaude20.3155.2/claude-desktop-unofficial-20.3155.2-3.3.27-amd64.AppImage"
    sha256 "cfc3f29497eef7fbb7595b6c5a7fee5130ab2e856332da2a4c2a7020472f5910"
  end

  # Release tags look like v3.3.19+claude6.28899.6: the app version comes
  # after "+claude", the packaging version before it.
  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)\+claude(\d+(?:\.\d+)+)$/i)
    strategy :github_latest do |json, regex|
      match = json["tag_name"]&.match(regex)
      next if match.blank?

      "#{match[2]}-#{match[1]}"
    end
  end

  depends_on :linux

  def install
    appimage = Dir["*.AppImage"].first
    chmod 0755, appimage
    # Extract instead of running the AppImage directly, so FUSE is not
    # needed. AppRun handles an extracted run: APPIMAGE is unset, so the
    # AppImage-only autostart and file-manager heals no-op.
    system "./#{appimage}", "--appimage-extract"
    libexec.install Dir["squashfs-root/*"]

    # AppRun finds its tree with readlink -f "$0", so a symlink works.
    bin.install_symlink libexec/"AppRun" => "claude-desktop-unofficial"

    component = "io.github.aaddrick.claude-desktop-debian"
    (share/"icons/hicolor/256x256/apps").install_symlink \
      libexec/"usr/share/icons/hicolor/256x256/apps/#{component}.png"
    (share/"metainfo").install_symlink \
      libexec/"usr/share/metainfo/#{component}.appdata.xml"

    (share/"applications/#{component}.desktop").write <<~EOS
      [Desktop Entry]
      Name=Claude
      Comment=Claude Desktop for Linux
      Exec=#{opt_bin}/claude-desktop-unofficial %u
      Icon=#{component}
      Type=Application
      Terminal=false
      Categories=Network;Utility;
      MimeType=x-scheme-handler/claude;
      StartupWMClass=com.anthropic.Claude
    EOS
  end

  def caveats
    <<~EOS
      This is an unofficial package, not published by Anthropic.

      On Ubuntu 24.04 and newer, AppArmor blocks the unprivileged user
      namespaces Chromium's sandbox needs, so this install runs with the
      sandbox off (`--doctor` shows it). The project's APT repo installs an
      AppArmor profile that keeps it on, so prefer it there:
        https://github.com/aaddrick/claude-desktop-debian#installation

      For the app to show in your desktop's app menu, #{HOMEBREW_PREFIX}/share
      must be in XDG_DATA_DIRS. `brew shellenv` does not add it. On GNOME and
      KDE, create ~/.config/environment.d/homebrew.conf containing
        XDG_DATA_DIRS=${XDG_DATA_DIRS:-/usr/local/share:/usr/share}:#{HOMEBREW_PREFIX}/share
      then log out and back in. Until then, start it from a terminal with
        claude-desktop-unofficial

      Cowork needs KVM, QEMU and virtiofsd from your distribution. Run
        claude-desktop-unofficial --doctor
      to check them.
    EOS
  end

  test do
    assert_match version.to_s.split("-").first,
                 shell_output("#{bin}/claude-desktop-unofficial --version")
  end
end
