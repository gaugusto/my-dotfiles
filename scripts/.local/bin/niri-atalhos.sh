#!/usr/bin/env bash
# Mostra os atalhos do niri no menu da Noctalia (o Umbriel tem lista própria).
# Lê os blocos binds do config.kdl e do binds.kdl. A descrição é o
# hotkey-overlay-title ou, sem ele, a própria ação. O binds-private.kdl fica de fora.
awk '
  function mostra(tecla, texto) {
    gsub(/^[ \t]+|[ \t;}]+$/, "", texto)
    sub(/^release \{ */, "", texto)
    sub(/^spawn(-sh)? /, "", texto)
    gsub(/"/, "", texto)
    print tecla "  —  " texto
  }
  { sub(/[ \t]+\/\/.*$/, "") }
  /^[ \t]*\/\// || /^[ \t]*$/ { next }
  !dentro { if ($1 == "binds" && $2 == "{") { dentro = 1; nivel = 1 }; next }
  {
    if (pendente != "") { mostra(pendente, $0); pendente = "" }
    else if (nivel == 1 && $1 != "}") {
      if (match($0, /hotkey-overlay-title="[^"]*"/))
        mostra($1, substr($0, RSTART + 22, RLENGTH - 23))
      else if ($0 ~ /\{[ \t]*$/) pendente = $1
      else mostra($1, substr($0, index($0, "{") + 1))
    }
    nivel += gsub(/\{/, "{") - gsub(/\}/, "}")
    if (nivel <= 0) dentro = 0
  }
' ~/.config/niri/config.kdl ~/.config/niri/binds.kdl |
  noctalia dmenu -p "Atalhos" >/dev/null
