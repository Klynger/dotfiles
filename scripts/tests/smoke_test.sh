#!/bin/bash

# Runs symlink create + delete for each OS code path against a throwaway
# $HOME and fails when a link is missing, dangling, or left behind. Also
# checks that DEPENDENCIES.md agrees with the Arch installer and that the
# compose override still produces a cedilla.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"

. "$REPO_DIR/scripts/utils.sh"

failures=0

run_os() {
    local os="$1"
    local fake_home
    fake_home="$(mktemp -d)"

    info "[$os] creating symlinks in $fake_home"
    (cd "$REPO_DIR" && HOME="$fake_home" DOTFILES_OS="$os" ./scripts/symlinks.sh --create >/dev/null)

    HOME="$fake_home" expected_targets "$os" | while IFS= read -r target; do
        if [ ! -L "$target" ]; then
            error "[$os] missing symlink: $target"
            exit 1
        fi
    done || failures=$((failures + 1))

    # -xtype is GNU only; BSD find on macOS needs the test -e form
    local dangling
    dangling="$(find "$fake_home" -type l ! -exec test -e {} \; -print)"
    if [ -n "$dangling" ]; then
        error "[$os] dangling symlinks:"
        printf "%s\n" "$dangling"
        failures=$((failures + 1))
    fi

    (cd "$REPO_DIR" && HOME="$fake_home" DOTFILES_OS="$os" ./scripts/symlinks.sh --delete >/dev/null)

    local leftover
    leftover="$(find "$fake_home" -type l)"
    if [ -n "$leftover" ]; then
        error "[$os] links left behind after delete:"
        printf "%s\n" "$leftover"
        failures=$((failures + 1))
    fi

    rm -rf "$fake_home"
}

# Prints the expanded symlink targets for one OS, one per line
expected_targets() {
    local os="$1"
    local confs=("$REPO_DIR/symlinks/general.conf")
    if [ -f "$REPO_DIR/symlinks/$os.conf" ]; then
        confs+=("$REPO_DIR/symlinks/$os.conf")
    fi

    local source target
    while IFS=: read -r source target || [ -n "$source" ]; do
        if [[ -z "$source" || -z "$target" || "$source" == \#* ]]; then
            continue
        fi
        eval echo "$target"
    done < <(cat "${confs[@]}")
}

# Fails when DEPENDENCIES.md lists a package the Arch installer never installs.
# A row passes when its name, or the name in its parentheses, is installed.
check_dependency_docs() {
    local installer="$REPO_DIR/linux/scripts/prerequisites/install.sh"
    local installed
    installed="$(. "$installer" && printf "%s\n" "${PACMAN_PACKAGES[@]}" "${AUR_PACKAGES[@]}")"

    local name inner
    while IFS= read -r name; do
        inner="$(printf "%s" "$name" | sed -n 's/.*(\(.*\)).*/\1/p')"
        name="${name%% (*}"

        if printf "%s\n" "${NOT_FROM_THE_INSTALLER[@]}" | grep -qxF "$name"; then
            continue
        fi
        if ! printf "%s\n" "$installed" | grep -qxF -e "$name" -e "${inner:-$name}"; then
            error "[deps] documented but not installed by the Arch installer: $name"
            failures=$((failures + 1))
        fi
    done < <(documented_packages)
}

# Prints the first column of every DEPENDENCIES.md row above the Optional
# section, one per line
documented_packages() {
    awk -F'|' '
        /^## Optional/ { exit }
        /^\| / && $2 !~ /Package|---/ {
            gsub(/^ +| +$|`/, "", $2)
            print $2
        }' "$REPO_DIR/linux/DEPENDENCIES.md"
}

# Fails when the compose override stops turning dead acute + c into a cedilla
check_compose_file() {
    if ! command -v xkbcli &>/dev/null; then
        warning "[compose] xkbcli not found, skipping the compose file check"
        return
    fi

    if ! xkbcli compile-compose "$REPO_DIR/linux/XCompose" 2>/dev/null |
        grep -q '<dead_acute> <c> *: *"ç"'; then
        error "[compose] linux/XCompose does not map dead acute + c to ç"
        failures=$((failures + 1))
    fi
}

# Documented dependencies that come from somewhere other than pacman or the AUR
NOT_FROM_THE_INSTALLER=(
    "fzf"                                 # linuxbrew
    "rfkill"                              # util-linux, part of the base system
    "AdwaitaMono Nerd Font"               # getnf
    "scripts/papirus-folder-overrides.sh" # this repo
)

for os in linux macos; do
    run_os "$os"
done

check_dependency_docs
check_compose_file

if [ "$failures" -gt 0 ]; then
    error "Smoke test failed"
    exit 1
fi

success "Smoke test passed for linux and macos"
