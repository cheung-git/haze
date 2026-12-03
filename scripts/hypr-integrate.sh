#!/bin/sh
# Hyprland integration used by Settings > General.
# Usage: hypr-integrate.sh on|off|status|binds ["MODS|KEY|COMMAND" lines]
# Supports both hyprland.conf and the newer Lua config (hyprland.lua).
D="$HOME/.config/hypr"
if [ -f "$D/hyprland.lua" ]; then
    MODE=lua; CONF="$D/hyprland.lua"; SNIP="$D/haze.lua"
    LINE='dofile(os.getenv("HOME") .. "/.config/hypr/haze.lua") -- Haze'
elif [ -f "$D/hyprland.conf" ]; then
    MODE=conf; CONF="$D/hyprland.conf"; SNIP="$D/haze.conf"
    LINE="source = ~/.config/hypr/haze.conf"
else
    echo "nohypr"; exit 0
fi
BINDS="$HOME/.config/haze/binds.txt"
DEFAULTS='SUPER|SPACE|qs -c haze ipc call haze launcher
SUPER|C|qs -c haze ipc call haze calendar
SUPER|W|qs -c haze ipc call haze weather
SUPER|comma|qs -c haze ipc call haze settings
SUPER SHIFT|L|qs -c haze ipc call haze lock'

unb() {   # unbind lines for the combos in a "MODS|KEY|CMD" list
    printf '%s\n' "$1" | while IFS='|' read -r m k c; do
        [ -n "$k" ] || continue
        if [ $MODE = lua ]; then
            mm=$(printf '%s' "$m" | tr ' ' '+' | sed 's/+/ + /g'); [ -n "$mm" ] && mm="$mm + "
            printf 'pcall(function() hl.unbind("%s%s") end)\n' "$mm" "$k"
        else
            printf 'unbind = %s, %s\n' "$m" "$k"
        fi
    done
}

gen() {
    LIST="$1"; [ -n "$LIST" ] || LIST="$DEFAULTS"; [ "$LIST" = "-" ] && LIST=""
    if [ $MODE = lua ]; then
        echo '-- Managed by Haze (Settings > General). Remove with the Settings button.'
        echo 'hl.on("hyprland.start", function() hl.exec_cmd("qs -c haze") end)'
        printf '%s\n' "$LIST" | while IFS='|' read -r m k c; do
            [ -n "$k" ] || continue
            mm=$(printf '%s' "$m" | tr ' ' '+' | sed 's/+/ + /g')
            [ -n "$mm" ] && mm="$mm + "
            cc=$(printf '%s' "$c" | sed 's/\\/\\\\/g; s/"/\\"/g')
            printf 'pcall(function() hl.unbind("%s%s") end)\n' "$mm" "$k"
            printf 'hl.bind("%s%s", hl.dsp.exec_cmd("%s"))\n' "$mm" "$k" "$cc"
        done
    else
        echo '# Managed by Haze (Settings > General). Remove with the Settings button.'
        echo 'exec-once = qs -c haze'
        printf '%s\n' "$LIST" | while IFS='|' read -r m k c; do
            [ -n "$k" ] || continue
            printf 'unbind = %s, %s\n' "$m" "$k"
            printf 'bind = %s, %s, exec, %s\n' "$m" "$k" "$c"
        done
    fi
}

case "$1" in
status)
    if [ -f "$SNIP" ] && grep -qxF "$LINE" "$CONF"; then echo on; else echo off; fi ;;
on|binds)
    [ "$1" = binds ] && [ ! -f "$SNIP" ] && { echo off; exit 0; }
    mkdir -p "$HOME/.config/haze"
    OLD=""; [ -f "$BINDS" ] && OLD=$(cat "$BINDS")
    [ -n "$2" ] && printf '%s\n' "$2" > "$BINDS"
    { gen "$2" | head -n 2; unb "$OLD"; gen "$2" | tail -n +3; } > "$SNIP.new" && mv "$SNIP.new" "$SNIP"
    if ! grep -qxF "$LINE" "$CONF"; then
        cp "$CONF" "$CONF.haze-backup"
        if [ $MODE = lua ]; then printf '\n%s\n' "$LINE" >> "$CONF"; else printf '\n# Haze\n%s\n' "$LINE" >> "$CONF"; fi
    fi
    hyprctl reload >/dev/null 2>&1
    echo on ;;
off)
    grep -vxF -e "$LINE" -e "# Haze" "$CONF" > "$CONF.tmp" && mv "$CONF.tmp" "$CONF"
    rm -f "$SNIP"
    hyprctl reload >/dev/null 2>&1
    echo off ;;
esac
