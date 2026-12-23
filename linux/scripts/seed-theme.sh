#!/bin/bash

# Seeds the per-machine theme files the repo gitignores: the GTK colors.css
# copies (mode-dependent, later rewritten by toggle-theme-mode), the
# hyprlock wallpaper conf and the sddm background. Without them a fresh
# machine's first session loads with unthemed GTK apps and a bare lock
# screen.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

. "$SCRIPT_DIR/utils.sh"

WALLPAPER_DIR="$HOME/Pictures/Wallpapers/current"
SDDM_THEME_DIR="$SCRIPT_DIR/../sddm/glass"
GTK3_DIR="$SCRIPT_DIR/../gtk-3.0"
GTK4_DIR="$SCRIPT_DIR/../gtk-4.0"
LOCK_WALLPAPER_CONF="$HOME/.cache/hyprlock-wallpaper.conf"

seed_theme() {
    # GTK palette: default to dark, toggle-theme-mode swaps it afterwards
    local palette="$HOME/.config/current-theme/gtk-dark.css"
    local dir
    for dir in "$GTK3_DIR" "$GTK4_DIR"; do
        if [ -e "$dir/colors.css" ]; then
            continue
        fi
        if cp "$palette" "$dir/colors.css"; then
            info "Seeded the GTK colors in $(basename "$dir")"
        else
            error "Could not seed the GTK colors in $(basename "$dir")"
        fi
    done

    mkdir -p "$WALLPAPER_DIR"
    local wallpaper
    wallpaper="$(find "$WALLPAPER_DIR" -type f 2>/dev/null | head -1)"
    if [ -z "$wallpaper" ]; then
        warning "No wallpaper in $WALLPAPER_DIR yet; skipped the lock and sddm backgrounds"
        return
    fi

    # The hyprlock fallback sources this conf unconditionally
    if [ ! -e "$LOCK_WALLPAPER_CONF" ]; then
        mkdir -p "$(dirname "$LOCK_WALLPAPER_CONF")"
        echo "\$lock_wallpaper = $wallpaper" >"$LOCK_WALLPAPER_CONF"
        info "Seeded the hyprlock wallpaper"
    fi

    # Copied to /usr/share with the rest of the sddm theme by copies-root.sh
    if [ ! -e "$SDDM_THEME_DIR/background.jpg" ] && hash magick &>/dev/null; then
        magick "$wallpaper" "$SDDM_THEME_DIR/background.jpg"
        info "Seeded the sddm background from the wallpaper"
    fi
}

# Only run if script is executed, not sourced
if [ "$(basename "$0")" = "$(basename "${BASH_SOURCE[0]}")" ]; then
    seed_theme
fi
