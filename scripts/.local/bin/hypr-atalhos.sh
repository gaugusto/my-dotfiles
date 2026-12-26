#!/usr/bin/env bash
# Mostra os atalhos do Hyprland no menu da Noctalia (o Umbriel e o niri têm lista própria).
hyprctl binds -j | jq -r '
  def mods: [[64,"Mod"],[4,"Ctrl"],[8,"Alt"],[1,"Shift"]] as $m
    | .modmask as $k | [$m[] | select(($k / .[0] | floor) % 2 == 1) | .[1]];
  .[] | select(.has_description)
  | "\(mods + [.key] | join("+"))  —  \(.description)"' |
  noctalia dmenu -p "Atalhos" >/dev/null
