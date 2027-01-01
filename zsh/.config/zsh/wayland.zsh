# Corrige o ambiente gráfico quando o compositor muda e o shell continua vivo
# (o servidor do herdr, por exemplo, sobrevive à troca do Hyprland pelo Umbriel).
# Só age se o socket de $WAYLAND_DISPLAY sumiu; os valores certos vêm do systemd.

_wayland_socket_existe() {
  [[ $1 == /* ]] && [[ -S $1 ]] || [[ -S $XDG_RUNTIME_DIR/$1 ]]
}

_corrige_wayland() {
  [[ -z $WAYLAND_DISPLAY ]] && return
  _wayland_socket_existe "$WAYLAND_DISPLAY" && return

  local linha nome
  local -A atual
  for linha in ${(f)"$(systemctl --user show-environment 2>/dev/null)"}; do
    atual[${linha%%=*}]=${(Q)linha#*=}
  done

  # Sem compositor ativo, deixa tudo como está
  [[ -n ${atual[WAYLAND_DISPLAY]} ]] || return
  _wayland_socket_existe "${atual[WAYLAND_DISPLAY]}" || return

  for nome in WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_DESKTOP \
    UMBRIEL_SOCKET NIRI_SOCKET HYPRLAND_INSTANCE_SIGNATURE \
    MANGO_INSTANCE_SIGNATURE; do
    if [[ -n ${atual[$nome]} ]]; then
      export "$nome=${atual[$nome]}"
    else
      unset "$nome"
    fi
  done
}

autoload -Uz add-zsh-hook
add-zsh-hook preexec _corrige_wayland
