# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

Personal dotfiles for an Arch Linux desktop. They cover four Wayland compositors, **Umbriel**, **niri**, **Hyprland** and **Mango**, and two desktop shells (bar, launcher, notifications, lock screen), **Noctalia** and **DankMaterialShell (DMS)**. No build or test suite. Comments and script output are mostly in Portuguese; keep that style.

## Layout: GNU Stow packages

Each top-level directory is a stow package whose contents mirror `$HOME`. For example, `niri/.config/niri/config.kdl` ends up at `~/.config/niri/config.kdl`. On the live machine these are **directory-level symlinks** back into this repo (`~/.config/niri -> ../my-dotfiles/niri/.config/niri`, and the same for `~/.config/umbriel`, `~/.config/nvim`, `~/.config/dms`, …; `~/.local/bin` and `~/.config/systemd/user` are real directories with one link per file). That means editing a file in the repo changes the live config right away, and files that apps write at runtime land in the repo too.

- Deploy a package: `stow <package>` from the repo root (target defaults to `~`).
- Exceptions: `boot/` targets `/` (systemd-boot entry), and `nixos-flake/` is a standalone NixOS flake (`nixosConfigurations.nixos-btw`), not a stow package.
- Bootstrap a fresh system: `01_install_yay.sh` → `02_install_packages.sh` (package list) → `03_ssh_github.sh <email>`.

## Compositors and shells

| Piece | Role | Where it is configured |
|---|---|---|
| Umbriel | Current default compositor: first option (Enter) in the menu that `zsh/.config/zsh/.zprofile` shows on tty1 login | `umbriel/.config/umbriel/` |
| niri | Alternative compositor, config kept working | `niri/.config/niri/` |
| Hyprland | Alternative compositor, previous default. Lua config translated from the Umbriel one | `hyprland/.config/hypr/` |
| Mango | Alternative compositor. TOML config translated from the Umbriel one | `mango/.config/mango/` |
| Noctalia | Current shell under all four compositors | `noctalia/.local/state/noctalia/settings.toml`, plus generated color files (see below) |
| DMS | Previous shell, disabled and not installed on the live machine. Still used by `nixos-flake/` | `dms/.config/dms/`, `niri/.config/niri/dms/` |

The Umbriel config was translated from the niri one, and the Hyprland and Mango configs from the Umbriel one. When changing a keybind, window rule, monitor or input setting, check whether the other compositors need the same change.

### Umbriel

- `config.toml` is the entry point (outputs, input, layout, animations, window and layer rules). It includes `cores.toml` and `binds.toml`, then the optional `binds-private.toml` and `noctalia.toml`.
- `binds.toml` replaces **all** of Umbriel's default keybinds, so a bind missing there does not exist.
- `cores.toml` holds fallback colors. `noctalia.toml` is included later and overrides them.
- Validate with `umbriel config validate`. The config reloads when it is saved.

### niri

- `config.kdl` is the entry point. It includes `aparencia.kdl` (layout), `cores.kdl` (colors), `binds.kdl`, `outputs.kdl`, `cursor.kdl`, the optional `binds-private.kdl`, and finally `noctalia.kdl`, which overrides the colors.
- Binds live in two places: `binds.kdl` (window management, audio, clipboard) and the `binds` block in `config.kdl` (Noctalia panels, brightness, apps and scripts).
- Validate with `niri validate`. The config reloads when it is saved.

### Hyprland

- `hyprland.lua` is the entry point (monitors, input, layout, animations, rules). It requires `cores.lua` and `binds.lua`, then the optional `binds-private.lua` and `noctalia.lua`. `funcoes.lua` implements Umbriel actions Hyprland lacks, and `binds.lua` calls it.
- Workspace IDs are global in Hyprland: DP-1 owns 1–9 and DP-2 owns 11–19. Binds take a per-monitor index and `funcoes.lua` converts it.
- Window and layer rule regexes must match the whole string (RE2).
- Keep `~/.config/hypr` as a folded Stow link: `require` resolves next to the real `hyprland.lua`, so the generated `noctalia.lua` has to land in the repo directory.
- Hyprland starts `hyprland-session.target` by itself. The drop-in in the `systemd` package adds XDG autostart to it.
- Validate with `Hyprland --verify-config`. API stubs: `/usr/share/hypr/stubs/hl.meta.lua`. The config reloads when it is saved.

### Mango

- `config.conf` is the entry point and only sources `config.toml` (the real config) and the generated `noctalia.conf`. Keep it: Noctalia's Mango template looks for `config.conf`, and Mango prefers it over `config.toml`. `config.toml` sources `binds.toml`, then the optional `binds-private.toml`.
- Workspaces are Mango tags: 9 fixed ones per monitor.
- In `binds.toml`, a key name matches every key that can produce the symbol, AltGr levels included, so `[`, `]` and `/` are in the `.sym` section.
- Layer blur stays off: Mango has no equivalent of Umbriel's `blur_ignore_alpha` and would blur the shadow around Noctalia's panels.
- Mango starts `mango-session.target` by itself. The drop-in in the `systemd` package adds XDG autostart to it.
- Validate with `mango -p`. The config reloads when it is saved.

### Noctalia

- The `noctalia` package holds `settings.toml`, where the GUI and `config-set` save every change, and the custom palettes. Noctalia writes `settings.toml` through the symlink, so expect diffs. `~/.config/noctalia/*.toml` is also read, but there are none.
- Custom palettes are `noctalia/.config/noctalia/palettes/*.json` (format `version: 2`; the `base` key groups a family in the picker). The Aurora, Orquidea and Artico families are dark only, and within a family only `primary`, `secondary` and `tertiary` differ. The exceptions are `Aurora-Boreal`, `Artico-Turquesa`, `Orquidea-Hortensia` and `Orquidea-Glicinia`: the family's base palette with every color rotated around the HSL hue wheel (by 90%, 90%, 70% and 80%), except `error` and the terminal ANSI hues. After adding a file, run `stow --no-folding noctalia`; switch with `noctalia msg color-scheme-set custom <file name without .json>`.
- Always stow it with `stow --no-folding noctalia`. The rest of `~/.local/state/noctalia` (clipboard and notification history, among others) is private and must stay out of the repo; `.gitignore` allows only `settings.toml`.
- It is started by the `noctalia.service` user unit, which is not in this repo (README has the setup steps). Do not add it to compositor autostart.
- Noctalia **generates** these files from its theme templates and overwrites them when the theme changes, so do not edit them by hand: `umbriel/.config/umbriel/noctalia.toml`, `niri/.config/niri/noctalia.kdl`, `hyprland/.config/hypr/noctalia.lua`, `mango/.config/mango/noctalia.conf`, `alacritty/.config/alacritty/themes/noctalia.toml`.
- Control it with `noctalia msg <command>` (for example `noctalia msg panel-toggle launcher`). Read and change settings with `noctalia msg config-get <path>` and `noctalia msg config-set <path> <value>`. `noctalia config export full` prints the effective config, including defaults.

### DMS

- In the niri config, the DMS includes are commented out and the old DMS binds are kept as `// [DMS]` comments. The settings worth keeping were copied from `dms/*.kdl` into the hand-edited files listed above.
- `dms/.config/dms/` holds `settings.json`, `plugin_settings.json` and the custom themes. `niri/.config/niri/dms/*.kdl` holds the niri files DMS generated.
- When DMS is in use, it writes those files itself (the `.kdl` headers say "DO NOT EDIT"), so expect noisy diffs and put custom niri settings elsewhere. It is controlled with `dms ipc call <target> <action>`.
- To go back to DMS: re-enable the includes and `[DMS]` binds in `config.kdl` and `binds.kdl`, and drop the Noctalia binds, `noctalia.kdl` include and service.

### Private binds

`umbriel/.config/umbriel/binds-private.toml`, `niri/.config/niri/binds-private.kdl`, `hyprland/.config/hypr/binds-private.lua` and `mango/.config/mango/binds-private.toml` hold sensitive binds and are gitignored. Never commit them or copy their contents into tracked files.

## Other notable pieces

- **zsh**: `zsh/.zshenv` sets `ZDOTDIR=~/.config/zsh`. The real config is split into `zsh/.config/zsh/*.zsh`. Plugins are git-cloned on demand into `zsh/.config/zsh/plugins/` (gitignored) by a small `_zplugin_load` helper in `plugins.zsh`. `zplugin-update` updates them. Prompt is starship.
- **nvim**: uses Neovim's built-in `vim.pack` (0.12+), not lazy.nvim. Each `lua/plugins/<name>.lua` returns `{ "<url>", config = fn }`. A new plugin file must also be added to the `plugins_to_load` list in `lua/config/plugins.lua`. LSP servers are configured per file in `nvim/.config/nvim/lsp/`.
- **compositor-bench**: six self-contained configs (each compositor, with and without effects) used by `scripts/.local/bin/compositor-bench.sh`, which runs from a tty. Keep sizes, durations and monitors equal across them. They do not follow the live configs. The script puts no-op `systemctl` and `dbus-update-activation-environment` in `PATH` so that no compositor starts Noctalia or autostart apps.
- **scripts**: `scripts/.local/bin/` holds menu-driven helper scripts (bookmarks, passwords, config picker, dmenus) bound to keys in Umbriel's `binds.toml` and niri's `config.kdl`. `umbriel-layout.sh` (cycles the workspace layout) and `umbriel-novo-workspace.sh` (moves the column to a new workspace below or above) are Umbriel-only; `mango-novo-workspace.sh` is the Mango version of the latter. Menus use `noctalia dmenu`, which reads items from stdin and prints the selected text. The directory is on `PATH`.
