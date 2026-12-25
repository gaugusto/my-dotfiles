#!/usr/bin/env bash

# Abre no mpv os links de vídeo do último texto copiado.
# A Noctalia guarda o histórico da área de transferência criptografado e não o
# expõe pela linha de comando; só o texto mais recente está disponível.

# 1. Extrai os links do texto copiado, sem repetir
LINKS=$(noctalia msg clipboard-text |
  grep -oiE 'https?://([a-z0-9-]+\.)*(youtube\.com|youtu\.be|twitch\.tv|kick\.com)/[^[:space:]"<>]+' |
  awk '!visto[$0]++')

# 2. Verifica se a lista está vazia
if [ -z "$LINKS" ]; then
  notify-send "YouTube-MPV" "Copie um link do YouTube, Twitch ou Kick primeiro." -u low
  exit 1
fi

# 3. Com um link só, abre direto; com vários, mostra o menu da Noctalia
if [ "$(wc -l <<< "$LINKS")" -eq 1 ]; then
  ESCOLHA="$LINKS"
else
  ESCOLHA=$(noctalia dmenu -p "Vídeos:" <<< "$LINKS")
fi

# 4. Se o usuário não cancelou (Esc), executa o MPV
if [ -n "$ESCOLHA" ]; then
  notify-send "MPV" "Abrindo: $ESCOLHA" -u low
  mpv "$ESCOLHA"
fi
