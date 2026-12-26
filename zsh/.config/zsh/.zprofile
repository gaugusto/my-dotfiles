# Inicia o Hyprland automaticamente ao fazer login no tty1
if [[ -o interactive && -z $WAYLAND_DISPLAY && -z $DISPLAY && $XDG_VTNR -eq 1 ]]; then
  exec start-hyprland
fi

# --- Configuração anterior (Umbriel) ---
# # Inicia o Umbriel automaticamente ao fazer login no tty1
# # -o interactive evita loop: o start-umbriel reabre um shell de login não interativo
# if [[ -o interactive && -z $WAYLAND_DISPLAY && -z $DISPLAY && $XDG_VTNR -eq 1 ]]; then
#   exec start-umbriel
# fi

# --- Configuração anterior (niri) ---
# # Inicia o niri automaticamente ao fazer login no tty1
# # -o interactive e -l evitam loop: sem -l, o niri-session reabre um shell de login
# if [[ -o interactive && -z $WAYLAND_DISPLAY && -z $DISPLAY && $XDG_VTNR -eq 1 ]]; then
#   exec niri-session -l
# fi
