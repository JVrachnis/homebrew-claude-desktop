class ClaudeDesktopUnofficial < Formula
  desc "Unofficial Linux packaging of Anthropic's Claude Desktop"
  homepage "https://github.com/aaddrick/claude-desktop-debian"
  version "18.35363.2-3.3.22"
  # The license covers this project's packaging. The bundled Claude Desktop
  # application is Anthropic's proprietary software.
  license any_of: ["MIT", "Apache-2.0"]

  if Hardware::CPU.arm?
    url "https://github.com/aaddrick/claude-desktop-debian/releases/download/v3.3.22%2Bclaude18.35363.2/claude-desktop-unofficial-18.35363.2-3.3.22-arm64.AppImage"
    sha256 "4fa33194bd03d0a3afc67c612e6da1c859931bbb3c280ce6daf0c641a532a507"
  else
    url "https://github.com/aaddrick/claude-desktop-debian/releases/download/v3.3.22%2Bclaude18.35363.2/claude-desktop-unofficial-18.35363.2-3.3.22-amd64.AppImage"
    sha256 "fb8a55c9aaeeb70d355cb9eae26c620373620440f0b9b29c7e9cff63a765313c"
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
