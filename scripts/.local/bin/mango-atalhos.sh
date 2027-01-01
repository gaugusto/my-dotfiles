#!/usr/bin/env bash
# Mostra os atalhos do Mango no menu da Noctalia (o Umbriel e o niri têm lista própria).
# Lê o binds.toml: uma linha '"TECLAS" = "ação"' por atalho.
sed -nE 's/^"([^"]+)" = \[?"(.*)"\]?$/\1  —  \2/p' ~/.config/mango/binds.toml |
  sed -E 's/SUPER/Mod/; s/CTRL/Ctrl/; s/ALT/Alt/; s/SHIFT/Shift/; s/  —  spawn,/  —  /; s/--save-to-file --copy-to-clipboard//' |
  noctalia dmenu -p "Atalhos" >/dev/null
