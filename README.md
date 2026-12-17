# CachyOS Quicksetup

Rebuild my machine after a fresh CachyOS install.

## Use it

```sh
git clone <this-repo> ~/Projects/CachyOS_Quicksetup
cd ~/Projects/CachyOS_Quicksetup
./install.sh --dry-run   # see what it would do
./install.sh             # do it
```

Run it as your normal user; it calls `sudo` where needed and asks for your
password once up front. Re-running is safe: packages are installed with
`--needed`, and the copy steps just overwrite the files with the repo's copy.

## What it does

`install.sh` runs these steps in order:

1. **Packages.** Installs `yay` if it's missing (from the CachyOS repos with
   `pacman`, or by building `yay-bin` from the AUR if that fails), then
   installs every package listed in `packages/*.txt` with one `yay` call.
2. **Hyprland config.** Copies the contents of `hypr/` into `~/.config/hypr/`.
3. **Scripts.** Copies the contents of `dotfiles/.bin/` into `~/.local/bin/`
   and marks them executable.
4. **EasyEffects presets.** Copies the presets in
   `dotfiles/.local/share/easyeffects/output/` into
   `~/.local/share/easyeffects/output/`, which is what importing them in the
   EasyEffects UI does.

## Layout

| Path | What it is |
|---|---|
| `install.sh` | Entry point. Does everything above. |
| `lib/common.sh` | Logging, `--dry-run` support and other shared helpers. |
| `packages/*.txt` | What to install. One package per line, `#` comments fine. |
| `hypr/` | Hyprland Lua config and the `ashell` bar config. |
| `dotfiles/.bin/` | Scripts that end up in `~/.local/bin`. |
| `dotfiles/.local/share/easyeffects/` | EasyEffects presets. |

## Adding an app

Put its name in any file under `packages/`. That's the whole workflow, with no
code changes. Repo and AUR packages can go in any list, since `yay` handles
both; `aur.txt` just keeps the AUR ones together.

The lists deliberately contain **only what CachyOS does not already give you**.
Don't re-add stock packages, because a fresh install already has them.

The exception is `packages/arch-base.txt`: things CachyOS ships but plain Arch
doesn't (terminal, file manager, PipeWire, login manager, fonts). The installer
only uses it when `/etc/os-release` doesn't say `ID=cachyos`. On plain Arch you
also need to enable the `[multilib]` repo in `/etc/pacman.conf` for `steam`, and
run `sudo systemctl enable sddm` afterwards.

To find what you've installed since the last sync:

```sh
comm -23 <(pacman -Qqe | sort -u) \
         <(cat packages/*.txt \
           | sed -e 's/#.*//' | tr -d ' ' | grep -v '^$' | sort -u)
```

Cross-check a candidate against the stock set before adding it:

```sh
curl -s https://raw.githubusercontent.com/CachyOS/calamares-config/master/etc/calamares/modules/netinstall.yaml \
  | grep -qx '      - PKGNAME' && echo 'ships by default, skip it'
```

## Hyprland

The config lives in `hypr/` and is copied to `~/.config/hypr/`.
`packages/hyprland.txt` holds the compositor and everything the config
launches:

| Package | Used by |
|---|---|
| `hyprland`, `xdg-desktop-portal-hyprland` | The session itself; the portal handles screen sharing and file pickers. |
| `ashell` | Status bar, started in `autostart.lua` with `hypr/ashell/config.toml`. |
| `awww` | Wallpaper daemon, started in `autostart.lua`. |
| `hyprlauncher` | The `launcher` in `keybinds.lua` (`SUPER+Space`). |
| `hyprlock`, `hyprpolkitagent`, `hyprqt6engine` | Lock screen, polkit agent, Qt theming. |
| `playerctl` | Media keys. |
| `rose-pine-hyprcursor` (AUR) | `HYPRCURSOR_THEME` in `hyprland.lua`. |

Other programs it launches (`alacritty`, `zen-browser`, `spotify-launcher`,
`steam`, `vesktop`, `bambustudio`, `webstorm`, `easyeffects`, `protonvpn`) are
either stock or in another list.

Pick Hyprland from the session menu at the login screen.

## Audio switching

`~/.local/bin/switch-audio-output` toggles the default sink between the
SteelSeries Arctis Nova Pro and the Focusrite Scarlett Solo, and loads the
matching EasyEffects preset (`NovaPro` or `Eris3-5`). It's bound to `Print` in
`keybinds.lua`. Without the presets from step 4, it switches sinks but the EQ
silently fails.

## Notes

- `monitors.lua` names outputs `DP-1`/`DP-2`/`DP-3` with this desk's layout.
  On other hardware, get the names from `hyprctl monitors` and fix it, or
  Hyprland will fall back to auto-placing everything.
- The sink names in `switch-audio-output` are specific to that SteelSeries and
  Focusrite hardware. On different gear, get the new names from
  `pactl list short sinks`.
- `autostart.lua` sets the default sink with `wpctl set-default 103`. That id
  can change between boots and machines.
- `~/.local/bin` must be on `$PATH` to run the scripts by name. The installer
  warns if it isn't. The `Print` binding uses the full path, so it works either
  way.
- `dotfiles/.local/share/applications/net.local.switchAudio.sh.desktop` is left
  over from the KDE setup. The installer doesn't copy it, and it points at
  `~/.bin/switchAudio.sh`, which no longer exists.
