#!/usr/bin/env bash
# Move a janela em foco para uma área de trabalho nova, abaixo ou acima da atual, no Mango.
# Uso: mango-novo-workspace.sh <abaixo|acima>

case "$1" in
  abaixo) lado=next ;;
  acima)  lado=prev ;;
  *) echo "Uso: ${0##*/} <abaixo|acima>" >&2; exit 2 ;;
esac

# Sozinha na área, a janela não tem do que se separar
read -r id monitor janelas < <(mmsg get all-monitors | jq -r '
  .monitors[] | select(.active)
  | "\(.active_client.id) \(.name) \([.tags[] | select(.is_active) | .client_count] | add)"')
[[ "$id" =~ ^[0-9]+$ ]] && [ "$janelas" -gt 1 ] || exit 0

# Vai para a área vizinha se estiver vazia; senão, abre uma no meio e empurra as outras
mmsg dispatch "view_insert,$lado" >/dev/null || exit 1
nova="$(mmsg get monitor "$monitor" | jq -r '.active_tags[0]')"
mmsg dispatch "tag,$nova,0" "client,$id" >/dev/null
