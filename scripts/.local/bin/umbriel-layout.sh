#!/usr/bin/env bash
# Alterna o modo de layout do workspace atual no Umbriel e notifica o modo ativo.
# Uso: umbriel-layout.sh [modo1 modo2 ...]   (sem argumentos, passa por todos)

ID_FILE="${XDG_RUNTIME_DIR:-/tmp}/umbriel-layout.id"

layout_atual() {
  umbriel workspaces --json | jq -r '.[] | select(.focused) | .layout'
}

antes="$(layout_atual)"
umbriel msg workspace-set-layout toggle "$@" || exit 1

# Espera o novo modo aparecer (até ~0,5 s)
for _ in {1..10}; do
  modo="$(layout_atual)"
  [ "$modo" != "$antes" ] && break
  sleep 0.05
done
[ -n "$modo" ] || exit 1

case "$modo" in
  scrolling) desc="Colunas em uma faixa que rola" ;;
  dwindle)   desc="Cada janela divide a anterior ao meio" ;;
  master)    desc="Janela principal com pilha ao lado" ;;
  stacking)  desc="Janelas livres e sobrepostas" ;;
  *)         desc="" ;;
esac

# Substitui a notificação anterior em vez de empilhar várias
id="$(cat "$ID_FILE" 2>/dev/null)"
[[ "$id" =~ ^[0-9]+$ ]] || id=0
notify-send -a Umbriel -i view-grid-symbolic -e -t 2000 -p -r "$id" \
  "Modo: ${modo^}" "$desc" > "$ID_FILE"
