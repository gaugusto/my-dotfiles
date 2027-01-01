# Menu para escolher o compositor ao fazer login no tty1.
# "-o interactive" evita um loop: o start-umbriel reabre um shell de login não interativo.
if [[ -o interactive && -z $WAYLAND_DISPLAY && -z $DISPLAY && $XDG_VTNR -eq 1 ]]; then
  () {
    # Nome e comando; o primeiro é o padrão do Enter
    local -a opcoes=(
      "Umbriel:start-umbriel"
      # Sem -l, o niri-session reabre um shell de login
      "niri:niri-session -l"
      "Hyprland:start-hyprland"
      "Mango:mango"
    )
    local -a nomes comandos
    local opcao tecla
    local -i i

    # Mostra só os que estão instalados
    for opcao in $opcoes; do
      (( $+commands[${${opcao#*:}%% *}] )) || continue
      nomes+=("${opcao%%:*}")
      comandos+=("${opcao#*:}")
    done
    (( $#nomes )) || return

    print "\nQual compositor iniciar?\n"
    for i in {1..$#nomes}; do
      print -r -- "  $i) $nomes[i]${${(M)i:#1}:+ (Enter)}"
    done
    print "  0) Nenhum, ficar no terminal\n"

    # Ctrl+C e Ctrl+D ficam no terminal. Sem o trap, o Ctrl+C pularia o .zshrc
    setopt local_options local_traps
    trap 'return 1' INT
    while true; do
      read -k 1 "tecla?> " || return
      [[ $tecla == $'\n' ]] && tecla=1 || print
      case $tecla in
        0 | $'\x04') return ;;
        [1-$#nomes]) trap - INT; exec ${=comandos[tecla]} ;;
      esac
      print "Opção inválida."
    done
  }
fi
