#!/usr/bin/env bash
# Move a coluna em foco para um workspace novo, abaixo ou acima do atual, no Umbriel.
# Uso: umbriel-novo-workspace.sh <abaixo|acima>

case "$1" in
  abaixo) passo=1 ;;
  acima)  passo=0 ;;
  *) echo "Uso: ${0##*/} <abaixo|acima>" >&2; exit 2 ;;
esac

# O Umbriel não cria workspace no meio da lista: a coluna vai para o vazio que
# sempre existe no fim, e ele sobe até a posição certa.
read -r id atual janelas vazio < <(umbriel workspaces --json | jq -r '
  (.[] | select(.focused)) as $f
  | (map(select(.output == $f.output)) | max_by(.index)) as $u
  | "\($f.id) \($f.index) \($f.window_count) \(if $u.occupied then 0 else $u.index end)"')
[ -n "$id" ] && [ "$janelas" -gt 1 ] && [ "$vazio" -gt "$atual" ] || exit 0

umbriel msg column-move-to-workspace --index "$vazio" || exit 1

# Relê a posição a cada passo: a lista encolhe se a coluna era a única da origem,
# e nesse caso ela só volta para a posição de antes.
for ((i = atual; i <= vazio; i++)); do
  read -r novo alvo < <(umbriel workspaces --json | jq -r --arg id "$id" --argjson atual "$atual" --argjson passo "$passo" '
    (.[] | select(.focused)) as $f
    | (map(select(.id == $id and .occupied)) | first) as $o
    | "\($f.index) \(if $o then $o.index + $passo else $atual end)"')
  [ "$novo" -gt "$alvo" ] || exit 0
  umbriel msg workspace-move-up || exit 1
done
