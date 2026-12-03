# Haze

A calm, wallpaper-themed desktop shell for Fedora, written in [Quickshell](https://quickshell.org) (QML). Built for Hyprland on Wayland.

Everything is configured from a settings app: no config files to edit. Colours come from your wallpaper, and the whole shell changes with it.

## Features

- **Bar** with pill, island, notch, attached or custom layouts. Workspaces, clock, now playing, system tray, notifications, weather, Cava visualiser and live indicators for timers, keep-awake and screen recording.
- **Launcher**, **calendar**, **weather panel**, **power menu** and **notification centre**, all opening from the bar with smooth, liquid animations.
- **Lock screen** (PAM) with blurred wallpaper, several clock styles and optional widgets.
- **Settings app** with search, a wallpaper picker, motion controls and hot corners.
- **Palette** from your wallpaper: built-in colour extraction or [matugen](https://github.com/InioX/matugen).
- **Desktop widgets** (optional): clocks, weather, now playing, timers, pomodoro, system stats, to-do, a widget tray for the ones you use less.
- **Auto-sleep**: lock and suspend after a set idle time. **Keep awake** pauses it.
- **Screen recording** with `wf-recorder`, saved to `~/Videos/Screen Recordings`.
- **Terminal theming**: your terminals follow the palette, with an optional coloured prompt.
- **Editable shortcuts** that Haze writes into your Hyprland config (`hyprland.conf` or `hyprland.lua`).
- **Game pause**: Haze stops drawing and animating while a fullscreen app has focus.

## Install (Fedora)

```sh
git clone https://github.com/cheung-git/haze
cd haze
./scripts/install-fedora.sh   # dependencies (Quickshell from Copr, cava, fonts, matugen) and the config link
qs -c haze
```

Open Settings with `qs -c haze ipc call haze settings` (or from the launcher), then turn on **Startup & shortcuts** to add autostart and key bindings to Hyprland.

Requires Quickshell 0.2 or newer, Qt 6.7 or newer, and a Nerd Font for icons (the installer fetches one). Optional: `cava` for the visualiser, `wf-recorder` and `slurp` for screen recording.

## Wallpapers

Wallpapers are not bundled. Add your own with the **Add wallpaper** button in Settings → Wallpaper, or drop images (jpg, png or webp) into `~/.local/share/haze/wallpapers`.

## Layout

```
shell.qml      entry point: per-screen windows and the IPC commands
settings/      settings store (JSON) and the settings app
services/      theme, palette, media, weather, stats, terminal, sleep and more
components/    pills, glass, popups, controls
widgets/       bar modules and desktop widgets
windows/       bar, launcher, calendar, weather, lock screen, hot corners
scripts/       installer, Hyprland integration, terminal theming
```

## Uninstall

```sh
pkill -x quickshell; pkill -x qs
rm -rf ~/.config/quickshell/haze ~/.config/haze ~/.local/share/haze
rm -f ~/.local/share/applications/haze.desktop ~/.local/share/applications/haze-settings.desktop ~/.config/autostart/haze.desktop ~/.config/hypr/haze.conf ~/.config/hypr/haze.lua
sed -i '/^# Haze$/d;\|source = ~/.config/hypr/haze.conf|d' ~/.config/hypr/hyprland.conf 2>/dev/null
sed -i '/-- Haze$/d' ~/.config/hypr/hyprland.lua 2>/dev/null
for f in ~/.bashrc ~/.zshrc ~/.config/fish/config.fish; do [ -f "$f" ] && sed -i '/^# Haze terminal$/,/^# end Haze terminal$/d' "$f"; done
rm -rf "$XDG_RUNTIME_DIR"/haze-cava-* ~/.config/haze/terminal
```

This also deletes `~/.local/share/haze`, including any wallpapers you added. Remove `~/Downloads/haze` too if you installed from a download.

## Status

Developed and tested on one machine (Fedora, Hyprland). Expect rough edges elsewhere. Issues and pull requests are welcome.

## Licence

MIT. See [LICENSE](LICENSE).
