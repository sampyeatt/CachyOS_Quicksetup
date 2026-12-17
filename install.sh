#!/usr/bin/env bash
#
# Set up this machine from the repo.
#
#   ./install.sh             # do it
#   ./install.sh --dry-run   # print what would happen, change nothing
#
# Steps:
#   1. Install yay (if missing), then every package in packages/*.txt
#   2. Copy hypr/ into ~/.config/hypr
#   3. Copy dotfiles/.bin into ~/.local/bin
#   4. Import the EasyEffects presets from dotfiles/.local/share/easyeffects
#
set -euo pipefail

SETUP_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export SETUP_ROOT
source "$SETUP_ROOT/lib/common.sh"

export DRY_RUN=0

while [[ $# -gt 0 ]]; do
    case $1 in
        -n|--dry-run) DRY_RUN=1 ;;
        -h|--help) sed -n '2,13p' "$0" | sed 's/^# \?//'; exit 0 ;;
        *) die "unknown argument: $1" ;;
    esac
    shift
done

[[ $EUID -eq 0 ]] && die "run as your normal user, not root (sudo is called where needed)"
[[ -f /etc/arch-release ]] || warn "this doesn't look like an Arch-based system"
[[ $DRY_RUN == 1 ]] && warn "dry run -- nothing will be changed"

# Prime sudo once so we don't stop to prompt later.
if [[ $DRY_RUN == 0 ]]; then
    sudo -v
    while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &
fi

# --- 1. yay + packages -------------------------------------------------------

info "yay"
if have yay; then
    skip "already installed"
else
    # CachyOS ships yay in its repos; fall back to building it from the AUR.
    if pacman -Si yay >/dev/null 2>&1; then
        run sudo pacman -S --needed --noconfirm yay
    else
        run sudo pacman -S --needed --noconfirm git base-devel
        build_dir="$(mktemp -d)"
        run git clone https://aur.archlinux.org/yay-bin.git "$build_dir/yay-bin"
        if [[ $DRY_RUN == 1 ]]; then
            run makepkg -si --noconfirm
        else
            (cd "$build_dir/yay-bin" && makepkg -si --noconfirm)
        fi
        rm -rf "$build_dir"
    fi
    ok "yay installed"
fi

info "packages"
# packages/arch-base.txt holds what CachyOS ships but plain Arch doesn't.
is_cachyos=0
if [[ -r /etc/os-release ]] && grep -qx 'ID=cachyos' /etc/os-release; then
    is_cachyos=1
fi
lists=()
for f in "$SETUP_ROOT"/packages/*.txt; do
    if [[ $(basename "$f") == arch-base.txt && $is_cachyos == 1 ]]; then
        skip "arch-base.txt (CachyOS already has these)"
        continue
    fi
    lists+=("$f")
done
mapfile -t pkgs < <(for f in "${lists[@]}"; do read_list "$f"; done | sort -u)
if [[ ${#pkgs[@]} -eq 0 ]]; then
    skip "no packages listed"
else
    printf '  %s\n' "${pkgs[@]}"
    run yay -S --needed --noconfirm "${pkgs[@]}"
    ok "${#pkgs[@]} packages"
fi

# --- 2. Hyprland config ------------------------------------------------------

info "hypr -> ~/.config/hypr"
run mkdir -p "$HOME/.config/hypr"
run cp -a "$SETUP_ROOT/hypr/." "$HOME/.config/hypr/"
ok "copied"

# --- 3. ~/.local/bin ---------------------------------------------------------

info "dotfiles/.bin -> ~/.local/bin"
run mkdir -p "$HOME/.local/bin"
run cp -a "$SETUP_ROOT/dotfiles/.bin/." "$HOME/.local/bin/"
for f in "$SETUP_ROOT"/dotfiles/.bin/*; do
    [[ -f $f ]] && run chmod +x "$HOME/.local/bin/$(basename "$f")"
done
ok "copied"
case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) warn "~/.local/bin is not on your PATH" ;;
esac

# --- 4. EasyEffects presets --------------------------------------------------
#
# Importing a preset in EasyEffects just copies the .json into its preset
# directory, so do the same here.

info "easyeffects presets"
ee_src="$SETUP_ROOT/dotfiles/.local/share/easyeffects"
ee_dst="${XDG_DATA_HOME:-$HOME/.local/share}/easyeffects"
for kind in output input; do
    [[ -d $ee_src/$kind ]] || continue
    run mkdir -p "$ee_dst/$kind"
    for preset in "$ee_src/$kind"/*.json; do
        [[ -f $preset ]] || continue
        run cp -f "$preset" "$ee_dst/$kind/"
        ok "$kind: $(basename "$preset" .json)"
    done
done

info "done"
