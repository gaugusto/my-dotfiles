#!/usr/bin/env bash

exec > /dev/null 2>&1

BROWSER="brave-origin"
BOOKMARKS="$HOME/.local/share/bookmarks"

# O noctalia dmenu devolve o texto escolhido (não o número da linha), então a
# URL é buscada pelo nome exato. Os nomes em $BOOKMARKS precisam ser únicos.
SEL="$(awk 'NF {print $1}' "$BOOKMARKS" | noctalia dmenu -p "Bookmarks:")"
[ -n "$SEL" ] || exit 0

URL="$(SEL="$SEL" awk '$1 == ENVIRON["SEL"] {print $NF; exit}' "$BOOKMARKS")"
[ -n "$URL" ] && setsid -f "$BROWSER" "$URL"
