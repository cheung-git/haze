#!/usr/bin/env bash
# Installs Haze's dependencies on Fedora (42+ recommended) and links the config.
set -euo pipefail
SRC="$(cd "$(dirname "$0")/.." && pwd)"   # resolve before any cd

sudo dnf install -y dnf-plugins-core
sudo dnf copr enable -y errornointernet/quickshell
sudo dnf install -y quickshell \
    cava ImageMagick curl wl-clipboard \
    qt6-qtbase qt6-qtdeclarative qt6-qtsvg qt6-qtwayland pipewire pipewire-utils \
    upower power-profiles-daemon \
    rsms-inter-fonts jetbrains-mono-fonts google-noto-emoji-fonts

# Symbols Nerd Font (icons)
mkdir -p ~/.local/share/fonts/NerdSymbols && cd /tmp
curl -fsSL -o nfs.tar.xz https://github.com/ryanoasis/nerd-fonts/releases/latest/download/NerdFontsSymbolsOnly.tar.xz
tar -xf nfs.tar.xz -C ~/.local/share/fonts/NerdSymbols && fc-cache -f

# matugen is not in Fedora's repos: build it (or grab a release binary)
command -v matugen >/dev/null || { sudo dnf install -y cargo && cargo install matugen; }

# link into ~/.config/quickshell/haze so `qs -c haze` works
mkdir -p ~/.config/quickshell && ln -sfn "$SRC" ~/.config/quickshell/haze
echo "Done. Start with:  qs -c haze"

# App-menu entries + autostart, so Haze and its Settings open without a terminal
mkdir -p ~/.local/share/applications ~/.config/autostart
cat > ~/.local/share/applications/haze.desktop <<DESK
[Desktop Entry]
Type=Application
Name=Haze
Comment=Start the Haze desktop shell
Exec=qs -c haze
Icon=preferences-desktop-theme
Categories=Utility;
DESK
cat > ~/.local/share/applications/haze-settings.desktop <<DESK
[Desktop Entry]
Type=Application
Name=Haze Settings
Comment=Open the Haze desktop builder
Exec=qs -c haze ipc call haze settings
Icon=preferences-system
Categories=Settings;
DESK
cp ~/.local/share/applications/haze.desktop ~/.config/autostart/haze.desktop
echo "Installed menu entries 'Haze' and 'Haze Settings'; Haze will also start on login (XDG autostart)."
