#!/bin/bash

# Fresh Arch (or Arch-based) prerequisites: the desktop packages from
# linux/DEPENDENCIES.md via pacman and an AUR helper, plus linuxbrew for the
# shared CLI installers. Failures are reported, not fatal, mirroring the
# brew installers; the package lists are validated by the VM install test.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

. "$SCRIPT_DIR/../utils.sh"

# Official repos (extra unless noted). Each package's purpose is documented
# in linux/DEPENDENCIES.md. base-devel, git and curl also cover the paru and
# linuxbrew bootstraps
PACMAN_PACKAGES=(
    base-devel git curl
    hyprland hypridle hyprlock uwsm
    swww sddm quickshell
    wezterm thunar gvfs btop gnome-calculator
    tumbler ffmpegthumbnailer webp-pixbuf-loader
    playerctl wireplumber pavucontrol obs-studio
    brightnessctl ibus imagemagick libnotify gum glib2 xdg-utils
    gtk3 gtk4 desktop-file-utils
    noto-fonts ttf-nerd-fonts-symbols adwaita-fonts
    mpv papers adw-gtk-theme papirus-icon-theme impala bluetui
)

AUR_PACKAGES=(
    hyprshot
    bibata-cursor-theme-bin
    google-chrome
    getnf
    xdg-terminal-exec
    obs-vkcapture
)

install_pacman_packages() {
    info "💿 Syncing pacman and installing the desktop packages…"
    sudo pacman -Syu --noconfirm || error "pacman -Syu failed, continuing"

    local pkg
    for pkg in "${PACMAN_PACKAGES[@]}"; do
        if pacman -Qi "$pkg" &>/dev/null; then
            warning "$pkg already installed"
        elif sudo pacman -S --needed --noconfirm "$pkg"; then
            success "$pkg installed"
        else
            error "$pkg failed to install, continuing"
        fi
    done
}

# Prints the available AUR helper, bootstrapping paru when there is none
install_aur_helper() {
    if hash paru &>/dev/null; then
        printf "paru"
        return
    fi
    if hash yay &>/dev/null; then
        printf "yay"
        return
    fi

    # Arch-based distros like CachyOS ship paru in their own repos
    if sudo pacman -S --needed --noconfirm paru &>/dev/null; then
        printf "paru"
        return
    fi

    # Built from source on purpose: the prebuilt paru-bin lags pacman's
    # libalpm soname bumps and then fails to even start on a fresh system.
    # Retried because this single build gates every AUR package and one slow
    # mirror during its dependency download otherwise sinks the whole layer.
    info "💿 Building paru from the AUR…" >&2
    local attempt build_dir
    for attempt in 1 2 3; do
        build_dir="$(mktemp -d)"
        if git clone -q https://aur.archlinux.org/paru.git "$build_dir/paru" &&
            (cd "$build_dir/paru" && makepkg -si --noconfirm) >&2; then
            rm -rf "$build_dir"
            printf "paru"
            return
        fi
        rm -rf "$build_dir"
        if [ "$attempt" -lt 3 ]; then
            warning "paru build attempt $attempt failed; retrying in 15s…" >&2
            sleep 15
        fi
    done
    error "paru failed to build after 3 attempts; AUR packages will be skipped" >&2
}

install_aur_packages() {
    local helper
    helper="$(install_aur_helper)"
    if [ -z "$helper" ]; then
        error "No AUR helper available; skipped: ${AUR_PACKAGES[*]}"
        return
    fi

    info "💿 Installing the AUR packages with $helper…"
    local pkg
    for pkg in "${AUR_PACKAGES[@]}"; do
        if pacman -Qi "$pkg" &>/dev/null; then
            warning "$pkg already installed"
        elif "$helper" -S --needed --noconfirm "$pkg"; then
            success "$pkg installed"
        else
            error "$pkg failed to install, continuing"
        fi
    done
}

install_linuxbrew() {
    info "💿 Installing Homebrew (linuxbrew)…"
    if hash brew &>/dev/null; then
        warning "Homebrew already installed"
        return
    fi

    NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

    # A fresh install is not on PATH yet in this shell, and the rest of the
    # installers call brew directly
    local brew_bin
    for brew_bin in /home/linuxbrew/.linuxbrew/bin/brew "$HOME/.linuxbrew/bin/brew"; do
        if [ -x "$brew_bin" ]; then
            eval "$("$brew_bin" shellenv)"
            break
        fi
    done

    if ! hash brew &>/dev/null; then
        error "Homebrew is not available after installation; aborting."
        exit 1
    fi
}

# The desktop UI font: Adwaita Mono everywhere (adwaita-fonts above covers
# the plain family for sddm and hyprlock); the Nerd Font patched build is
# for the surfaces that render glyph icons (the shell, gtk, wezterm)
install_nerd_fonts() {
    if fc-list | grep -qi "AdwaitaMono Nerd Font"; then
        warning "AdwaitaMono Nerd Font already installed"
        return
    fi
    if ! hash getnf &>/dev/null; then
        error "getnf unavailable; skipped the AdwaitaMono Nerd Font install"
        return
    fi
    if getnf -i AdwaitaMono; then
        success "AdwaitaMono Nerd Font installed"
    else
        error "AdwaitaMono Nerd Font failed to install, continuing"
    fi
}

install_linux_desktop_packages() {
    sudo --validate
    install_pacman_packages
    install_aur_packages
    install_nerd_fonts
}

# Only run if script is executed, not sourced. Compared as paths, not
# basenames: the top-level install.sh shares this file's name
if [ "$0" = "${BASH_SOURCE[0]}" ]; then
    install_linux_desktop_packages
    install_linuxbrew
fi
