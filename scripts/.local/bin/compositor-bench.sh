#!/usr/bin/env bash
# Compara o consumo do Umbriel, do niri e do Hyprland. Roda no tty: abre cada
# compositor com configuração própria, executa o mesmo roteiro e o fecha sozinho.
#
# Uso: compositor-bench.sh [opções]
#      compositor-bench.sh resumo [pasta]    mostra de novo a tabela de um teste
#
#   -c, --compositores LISTA   padrão: umbriel,niri,hyprland
#   -e, --efeitos LISTA        padrão: com,sem
#   -r, --rodadas N            padrão: 3
#       --rapido               1 rodada com fases curtas, só para ver se tudo funciona
#
# Mod+Shift+E fecha o compositor e interrompe o teste.

export LC_ALL=C.UTF-8

CONFIGS="${XDG_CONFIG_HOME:-$HOME/.config}/compositor-bench"
RESULTADOS="${XDG_STATE_HOME:-$HOME/.local/state}/compositor-bench"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/compositor-bench"
# Nomes como aparecem em /proc/PID/comm (até 15 letras)
PROCESSOS='umbriel|niri|Hyprland|Xwayland|xwayland-satell'
COLUNAS=rodada,compositor,versao,efeitos,fase,duracao_s,cpu_pct,cpu_xwayland_pct,cpu_sistema_pct,pss_mib,pss_xwayland_mib,vram_mib,gpu_pct,gpu_w,gpu_mhz,quadros_perdidos

erro() { echo "compositor-bench: $*" >&2; exit 1; }

# ============================================================
# Piloto: roda dentro do compositor (recebe tudo por BENCH_*)
# ============================================================

ir_para() {
  case "$BENCH_COMPOSITOR" in
    umbriel)  umbriel msg workspace-switch --index "$1" ;;
    niri)     niri msg action focus-workspace "$1" ;;
    hyprland) hyprctl dispatch "hl.dsp.focus({ workspace = $1 })" ;;
  esac >/dev/null
}

contar_janelas() {
  case "$BENCH_COMPOSITOR" in
    umbriel)  umbriel windows --json ;;
    niri)     niri msg --json windows ;;
    hyprland) hyprctl clients -j ;;
  esac | jq length
}

# Espera até haver N janelas; aborta o teste se não acontecer
esperar_janelas() {
  local n
  for _ in {1..50}; do
    n=$(contar_janelas)
    [ "$n" = "$1" ] && return
    sleep 0.1
  done
  echo "esperava $1 janelas, mas há ${n:-?}" > "$BENCH_DIR/falha"
  exit 1
}

JANELAS=()
abrir_terminal() {
  alacritty --config-file /dev/null --class "bench-${#JANELAS[@]}" -o window.opacity=0.8 \
    -e sh -c 'seq -s " " 3000; exec sleep infinity' &
  JANELAS+=($!)
}
fechar_ultima() {
  kill "${JANELAS[-1]}"
  unset 'JANELAS[-1]'
}
fechar_todas() {
  while [ ${#JANELAS[@]} -gt 0 ]; do fechar_ultima; done
  esperar_janelas 0
}

# PIDs do Xwayland e de outros processos do compositor, menos o principal
auxiliares() { pgrep -u "$UID" -x "$PROCESSOS" | grep -vx "$BENCH_PID" | tr '\n' ' '; }

# Tempo de CPU em ticks, uma linha por processo ("PID ticks") e uma do sistema
ler_cpu() {
  local pid
  for pid in $BENCH_PID $(auxiliares); do
    # Os campos vêm depois do nome, que fica entre parênteses
    sed "s/^.*) /$pid /" "/proc/$pid/stat" 2>/dev/null
  done | awk '{ print $1, $13 + $14 }'
  awk '/^cpu / { print "sistema", $2 + $3 + $4 + $7 + $8 + $9; exit }' /proc/stat
}

# consumo ANTES DEPOIS SEGUNDOS: "compositor,xwayland,sistema" em % de um núcleo.
# A diferença é por processo: um que abriu no meio conta desde o zero, e um que
# fechou no meio fica de fora, porque o tempo dele some do /proc.
consumo() {
  awk -v p="$BENCH_PID" -v d="$3" -v hz="$(getconf CLK_TCK)" '
    NR == FNR { antes[$1] = $2; next }
    { t = $2 - antes[$1]
      if ($1 == p) c = t; else if ($1 == "sistema") s = t; else x += t }
    END { k = 100 / hz / d; printf "%.2f,%.2f,%.2f", c * k, x * k, s * k }
  ' <(echo "$1") <(echo "$2")
}

pss() {
  local pid
  for pid in "$@"; do cat "/proc/$pid/smaps_rollup" 2>/dev/null; done |
    awk '/^Pss:/ { s += $2 } END { if (NR) printf "%.1f", s / 1024 }'
}

vram() {
  command -v nvidia-smi >/dev/null || return
  # O "pmon" não lista nada durante a decodificação de vídeo; a tabela normal, sim
  nvidia-smi 2>/dev/null | awk -v p="$BENCH_PID" '$5 == p && $(NF - 1) ~ /MiB$/ { print $(NF - 1) + 0; exit }'
}

# medir FASE COMANDO...: executa o comando e grava o consumo durante ele
medir() {
  local fase=$1 gpu_pid t0 t1 a b duracao gpu perdidos=
  shift
  : > "$BENCH_DIR/gpu"
  if command -v nvidia-smi >/dev/null; then
    nvidia-smi --query-gpu=utilization.gpu,power.draw,clocks.gr \
      --format=csv,noheader,nounits -lms 500 > "$BENCH_DIR/gpu" 2>/dev/null &
    gpu_pid=$!
  fi
  a=$(ler_cpu); t0=$EPOCHREALTIME
  "$@"
  b=$(ler_cpu); t1=$EPOCHREALTIME
  [ -n "$gpu_pid" ] && { kill "$gpu_pid"; wait "$gpu_pid" 2>/dev/null; }

  duracao=$(awk -v a="$t0" -v b="$t1" 'BEGIN { printf "%.3f", b - a }')
  gpu=$(awk -F', *' 'NF == 3 { u += $1; w += $2; m += $3; n++ }
    END { if (n) printf "%.1f,%.1f,%.0f", u / n, w / n, m / n; else printf ",," }' "$BENCH_DIR/gpu")
  [ "$fase" = video ] && perdidos=$(tr '\r' '\n' < "$BENCH_DIR/mpv" | grep -oE 'perdidos=[0-9]+' | tail -1 | cut -d= -f2)
  # shellcheck disable=SC2046
  echo "$BENCH_RODADA,$BENCH_COMPOSITOR,$BENCH_VERSAO,$BENCH_EFEITOS,$fase,$(printf %.1f "$duracao"),$(consumo "$a" "$b" "$duracao"),$(pss "$BENCH_PID"),$(pss $(auxiliares)),$(vram),$gpu,$perdidos" >> "$BENCH_DIR/linhas"
}

# Abre 10 terminais e fecha os 10, em ritmo fixo
fase_janelas() {
  local volta i
  for ((volta = 0; volta < VOLTAS_JANELAS; volta++)); do
    for i in {1..10}; do abrir_terminal; sleep 0.5; done
    for i in {1..10}; do fechar_ultima; sleep 0.5; done
  done
}

fase_workspaces() {
  local i
  for ((i = 0; i < TROCAS; i++)); do
    ir_para $((i % 2 ? 1 : 2))
    sleep 0.5
  done
}

piloto() {
  if [ "$BENCH_RAPIDO" = 1 ]; then
    ACOMODAR=3 PARADO=5 VOLTAS_JANELAS=1 TROCAS=10 VIDEO=5
  else
    ACOMODAR=20 PARADO=30 VOLTAS_JANELAS=2 TROCAS=60 VIDEO=30
  fi
  ir_para 1
  sleep "$ACOMODAR"

  medir parado sleep "$PARADO"

  medir janelas fase_janelas
  esperar_janelas 0

  # Dois terminais em cada workspace
  abrir_terminal; abrir_terminal; esperar_janelas 2
  ir_para 2
  abrir_terminal; abrir_terminal; esperar_janelas 4
  ir_para 1
  sleep 2
  medir workspaces fase_workspaces
  fechar_todas
  ir_para 1

  abrir_terminal; esperar_janelas 1
  mpv --no-config --no-audio --loop-file=inf --hwdec=auto --wayland-app-id=mpv \
    --msg-level=all=no,statusline=status \
    --term-status-msg='perdidos=${frame-drop-count}' "$BENCH_VIDEO" > "$BENCH_DIR/mpv" 2>&1 &
  JANELAS+=($!)
  esperar_janelas 2
  sleep 3
  medir video sleep "$VIDEO"
  fechar_todas

  sleep 5
  medir parado_final sleep "$PARADO"
  touch "$BENCH_DIR/fim"
}

# ============================================================
# Tabela comparativa
# ============================================================

resumo() {
  local csv=$1/resultados.csv
  [ -s "$csv" ] || erro "não achei resultados em $1"
  awk -F, '
    # Mediana e, com mais de uma rodada, a faixa entre a menor e a maior
    function celula(chave, casas,    n, v, i, j, t, med) {
      n = split(valores[chave], v, " ")
      if (!n) return "-"
      for (i = 2; i <= n; i++)
        for (j = i; j > 1 && v[j - 1] + 0 > v[j] + 0; j--) { t = v[j]; v[j] = v[j - 1]; v[j - 1] = t }
      med = n % 2 ? v[(n + 1) / 2] : (v[n / 2] + v[n / 2 + 1]) / 2
      t = sprintf("%." casas "f", med)
      return n > 1 ? t sprintf(" (%." casas "f–%." casas "f)", v[1], v[n]) : t
    }
    # O printf do awk conta caracteres, então os acentos não desalinham
    function linha(a, b, c, d) { printf "%-22s %-22s %-22s %s\n", a, b, c, d }
    NR == 1 { next }
    {
      versao[$2] = $3; efeitos[$4]; if (!($5 in ordem)) { ordem[$5] = ++nf; fase[nf] = $5 }
      for (i = 7; i <= NF; i++) if ($i != "") valores[$2, $4, $5, i] = valores[$2, $4, $5, i] " " $i
    }
    END {
      nm = split("7:CPU (% de 1 núcleo):2|9:CPU do sistema (%):1|10:Memória PSS (MiB):1|11:PSS Xwayland (MiB):1|12:VRAM (MiB):0|13:Uso da GPU (%):1|14:GPU (W):1|15:Clock da GPU (MHz):0|16:Quadros perdidos:0", metrica, "|")
      rotulo["parado"] = "PARADO, SEM JANELAS"; rotulo["janelas"] = "ABRIR E FECHAR JANELAS"
      rotulo["workspaces"] = "TROCA DE WORKSPACES"; rotulo["video"] = "VÍDEO 1080p60"
      rotulo["parado_final"] = "PARADO, DEPOIS DE TUDO"
      split("com sem", modo, " ")
      print "Mediana das rodadas (menor–maior)"
      for (m = 1; m <= 2; m++) {
        if (!(modo[m] in efeitos)) continue
        print "\n=== EFEITOS " (modo[m] == "com" ? "LIGADOS" : "DESLIGADOS") " ==="
        for (f = 1; f <= nf; f++) {
          print ""
          linha(rotulo[fase[f]], "umbriel " versao["umbriel"], "niri " versao["niri"], "hyprland " versao["hyprland"])
          for (i = 1; i <= nm; i++) {
            split(metrica[i], p, ":")
            u = celula("umbriel" SUBSEP modo[m] SUBSEP fase[f] SUBSEP p[1], p[3])
            n = celula("niri" SUBSEP modo[m] SUBSEP fase[f] SUBSEP p[1], p[3])
            h = celula("hyprland" SUBSEP modo[m] SUBSEP fase[f] SUBSEP p[1], p[3])
            if (u n h != "---") linha("  " p[2], u, n, h)
          }
        }
      }
    }' "$csv"
}

# ============================================================
# Condutor: roda no tty e abre um compositor por vez
# ============================================================

versao() {
  case "$1" in
    umbriel)  umbriel --version ;;
    niri)     niri --version ;;
    hyprland) Hyprland --version-json | jq -r '.version // .tag' ;;
  esac 2>/dev/null | grep -oE '[0-9]+(\.[0-9]+)+' | head -1
}

COMPOSITOR_PID=
encerrar_compositor() {
  [ -n "$COMPOSITOR_PID" ] || return
  kill "$COMPOSITOR_PID" 2>/dev/null
  for _ in {1..50}; do
    kill -0 "$COMPOSITOR_PID" 2>/dev/null || break
    sleep 0.1
  done
  kill -9 "$COMPOSITOR_PID" 2>/dev/null
  wait "$COMPOSITOR_PID" 2>/dev/null
  COMPOSITOR_PID=
}

# executar RODADA COMPOSITOR EFEITOS: um compositor do começo ao fim
executar() {
  local compositor=$2 efeitos=$3 nome="$2-$3-efeitos" comando limite inicio
  BENCH_DIR="$TEMP/$1-$nome"
  mkdir -p "$BENCH_DIR"
  export BENCH_DIR BENCH_RODADA=$1 BENCH_COMPOSITOR=$2 BENCH_EFEITOS=$3 BENCH_VERSAO
  BENCH_VERSAO=$(versao "$compositor")
  case "$compositor" in
    umbriel)  comando=(umbriel -c "$CONFIGS/$nome.toml" -s "$BENCH_PILOTO") ;;
    niri)     comando=(niri -c "$CONFIGS/$nome.kdl" -- "$BENCH_PILOTO") ;;
    hyprland) comando=(Hyprland --config "$CONFIGS/$nome.lua") ;;
  esac

  "${comando[@]}" > "$SAIDA/logs/$1-$nome.log" 2>&1 &
  COMPOSITOR_PID=$!
  echo "$COMPOSITOR_PID" > "$BENCH_DIR/pid"

  limite=$([ "$RAPIDO" = 1 ] && echo 120 || echo 400)
  inicio=$SECONDS
  while [ ! -e "$BENCH_DIR/fim" ] && [ ! -e "$BENCH_DIR/falha" ]; do
    if ! kill -0 "$COMPOSITOR_PID" 2>/dev/null; then
      echo "o compositor fechou antes do fim" > "$BENCH_DIR/falha"
    elif ((SECONDS - inicio > limite)); then
      echo "passou de $limite s" > "$BENCH_DIR/falha"
    fi
    sleep 1
  done
  encerrar_compositor
  cp "$BENCH_DIR/piloto.log" "$SAIDA/logs/$1-$nome-piloto.log" 2>/dev/null

  if [ -e "$BENCH_DIR/falha" ]; then
    echo "  FALHOU: $(cat "$BENCH_DIR/falha")"
    return 1
  fi
  cat "$BENCH_DIR/linhas" >> "$SAIDA/resultados.csv"
}

principal() {
  local compositores=umbriel,niri,hyprland efeitos=com,sem rodadas=3 c e r i arq ext
  RAPIDO=0
  while [ $# -gt 0 ]; do
    case "$1" in
      -c | --compositores) compositores=$2; shift ;;
      -e | --efeitos) efeitos=$2; shift ;;
      -r | --rodadas) rodadas=$2; shift ;;
      --rapido) RAPIDO=1 rodadas=1 ;;
      -h | --help) sed -n '2,/^$/s/^# \{0,1\}//p' "$0"; exit ;;
      *) erro "opção desconhecida: $1 (veja --help)" ;;
    esac
    shift || erro "falta o valor da última opção"
  done
  [[ "$rodadas" =~ ^[1-9][0-9]*$ ]] || erro "número de rodadas inválido: $rodadas"

  # --- Conferências ---
  if [ -z "$BENCH_ANINHADO" ]; then # só para testar o próprio script numa janela
    [ -z "$WAYLAND_DISPLAY$DISPLAY" ] || erro "rode em um tty, fora da interface gráfica (Ctrl+Alt+F2)"
    [[ "$(tty)" =~ ^/dev/tty[0-9]+$ ]] || erro "rode em um tty (Ctrl+Alt+F2)"
    c=$(pgrep -u "$UID" -x -l 'umbriel|niri|Hyprland' | head -1)
    [ -z "$c" ] || erro "há um compositor aberto ($c). Saia da sessão gráfica antes; ele distorceria as medidas"
  fi
  for c in alacritty mpv ffmpeg jq; do command -v "$c" >/dev/null || erro "falta instalar: $c"; done
  IFS=, read -ra compositores <<< "$compositores"
  IFS=, read -ra efeitos <<< "$efeitos"
  for c in "${compositores[@]}"; do
    case "$c" in umbriel) ext=toml ;; niri) ext=kdl ;; hyprland) ext=lua ;; *) erro "compositor desconhecido: $c" ;; esac
    [ -n "$(versao "$c")" ] || erro "não encontrei o $c"
    for e in "${efeitos[@]}"; do
      [[ "$e" = com || "$e" = sem ]] || erro "efeitos deve ser com, sem ou com,sem"
      arq="$CONFIGS/$c-$e-efeitos.$ext"
      [ -r "$arq" ] || erro "falta $arq"
    done
  done

  # --- Preparação ---
  SAIDA="$RESULTADOS/$(date +%Y-%m-%d_%H%M%S)"
  TEMP=$(mktemp -d) || exit 1
  mkdir -p "$SAIDA/logs" "$CACHE" "$TEMP/bin"
  trap 'encerrar_compositor; rm -rf "$TEMP"' EXIT
  trap 'exit 130' INT TERM HUP
  echo "$COLUNAS" > "$SAIDA/resultados.csv"

  export BENCH_VIDEO="$CACHE/video-1080p60.mp4" BENCH_RAPIDO=$RAPIDO
  if [ ! -s "$BENCH_VIDEO" ]; then
    echo "Gerando o vídeo de teste (só na primeira vez)..."
    ffmpeg -v error -y -f lavfi -i testsrc2=size=1920x1080:rate=60:duration=20 \
      -c:v libx264 -preset veryfast -pix_fmt yuv420p "$TEMP/video.mp4" &&
      mv "$TEMP/video.mp4" "$BENCH_VIDEO" || erro "o ffmpeg não gerou o vídeo"
  fi

  # Impede que os compositores alterem a sessão do systemd e subam a Noctalia e o
  # autostart: durante o teste, estes comandos não fazem nada.
  for c in systemctl dbus-update-activation-environment; do
    printf '#!/bin/sh\nexit 0\n' > "$TEMP/bin/$c"
    chmod +x "$TEMP/bin/$c"
  done
  export HYPRLAND_NO_SD_VARS=1 HYPRLAND_NO_SD_TARGET=1 HYPRLAND_NO_SD_NOTIFY=1
  export PATH="$TEMP/bin:$PATH"

  # O compositor abre este arquivo, que chama o piloto
  export BENCH_PILOTO="$TEMP/piloto"
  printf '#!/bin/sh\nexec "%s" --piloto > "$BENCH_DIR/piloto.log" 2>&1\n' "$(realpath "$0")" > "$BENCH_PILOTO"
  chmod +x "$BENCH_PILOTO"

  # --- Rodadas ---
  local fila=() total n=0 falhas=0
  for e in "${efeitos[@]}"; do for c in "${compositores[@]}"; do fila+=("$c $e"); done; done
  total=$((rodadas * ${#fila[@]}))
  echo "$total execuções, cerca de $((total * (RAPIDO ? 50 : 215) / 60 + 1)) min. Não use o teclado nem o mouse."
  echo "Para interromper: Mod+Shift+E."
  sleep 5
  for ((r = 1; r <= rodadas; r++)); do
    for ((i = 0; i < ${#fila[@]}; i++)); do
      # Cada rodada começa em um ponto diferente da fila, para a ordem não favorecer ninguém
      read -r c e <<< "${fila[(i + r - 1) % ${#fila[@]}]}"
      echo "[$((++n))/$total] rodada $r: $c, $e efeitos"
      if ! executar "$r" "$c" "$e"; then
        falhas=$((falhas + 1))
        [ "$(cat "$BENCH_DIR/falha")" = "o compositor fechou antes do fim" ] && break 2
      fi
      sleep 3
    done
  done

  resumo "$SAIDA" > "$SAIDA/resumo.txt" && cat "$SAIDA/resumo.txt"
  echo
  [ "$falhas" = 0 ] || echo "Falhas: $falhas (veja $SAIDA/logs)"
  echo "Resultados em $SAIDA"
  [ "$falhas" = 0 ]
}

case "$1" in
  --piloto)
    # O PID é gravado logo depois de o compositor abrir
    for _ in {1..50}; do [ -s "$BENCH_DIR/pid" ] && break; sleep 0.1; done
    BENCH_PID=$(cat "$BENCH_DIR/pid")
    piloto
    ;;
  resumo)
    pasta=${2:-$(find "$RESULTADOS" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort | tail -1)}
    [ -n "$pasta" ] || erro "ainda não há resultados"
    resumo "$pasta"
    ;;
  *) principal "$@" ;;
esac
