#!/bin/bash

# Aborta o script em caso de erro
set -e

# Pacotes instalados explicitamente na máquina (pacman -Qqe) em 25/12/2026.
# Para comparar com o sistema: pacman -Qqen (repositórios) e pacman -Qqem (AUR).
PACKAGES=(
  # --- Base do sistema ---
  base
  base-devel
  bash-completion
  btrfs-progs
  dmidecode
  efibootmgr
  less
  linux-firmware
  linux-zen
  linux-zen-headers
  ntfs-3g
  sudo
  zram-generator

  # --- Boot, Secure Boot e snapshots ---
  edk2-shell
  limine
  plymouth
  sbctl
  snap-pac
  snapper
  systemd-ukify
  tpm2-tools

  # --- Específicos deste hardware (CPU AMD, GPU NVIDIA) ---
  amd-ucode
  i2c-tools
  libva-nvidia-driver
  libva-utils
  nvidia-open-dkms
  nvidia-settings
  nvtop
  opencl-nvidia
  sof-firmware
  vulkan-mesa-layers
  vulkan-nouveau
  vulkan-tools

  # --- Rede e Bluetooth ---
  bluez
  bluez-utils
  dnsmasq
  networkmanager
  nss-mdns
  ufw
  wireless-regdb
  wpa_supplicant

  # --- Áudio e vídeo ---
  alsa-tools
  alsa-utils
  cava
  ffmpegthumbnailer
  gallery-dl
  gst-libav
  gst-plugin-pipewire
  gst-plugins-bad
  gst-plugins-ugly
  helvum
  libpulse
  metronome
  mpv
  pavucontrol
  pipewire
  pipewire-alsa
  pipewire-jack
  pipewire-pulse
  rtkit
  rtmpdump
  wireplumber
  yt-dlp

  # --- Desktop (compositores, shell e integração) ---
  cliphist
  geoclue
  gnome-keyring
  gvfs-mtp
  hyprland
  luciole
  mangowm
  matugen
  niri
  noctalia
  polkit-gnome
  power-profiles-daemon
  umbriel
  wl-clipboard
  xdg-desktop-portal-gnome
  xdg-desktop-portal-hyprland
  xdg-desktop-portal-wlr
  xwayland-satellite

  # --- Aplicativos ---
  alacritty
  chromium
  flatpak
  gnome-calculator
  nautilus
  papers
  piper
  seahorse
  transmission-cli

  # --- Temas e fontes ---
  adw-gtk-theme
  gsfonts
  inter-font
  noto-fonts
  noto-fonts-cjk
  noto-fonts-emoji
  nwg-look
  terminus-font
  ttf-dejavu
  ttf-dejavu-nerd
  ttf-fira-code
  ttf-iosevka-nerd
  ttf-jetbrains-mono-nerd
  ttf-liberation

  # --- Impressão e câmera ---
  cups
  cups-pdf
  cups-pk-helper
  foomatic-db-gutenprint-ppds
  ghostscript
  gutenprint
  libgphoto2
  system-config-printer

  # --- Terminal e shell ---
  bat
  btop
  chafa
  eza
  fastfetch
  fd
  figlet
  fzf
  jq
  libfido2
  pass
  qrencode
  ripgrep
  starship
  stow
  tree
  zoxide
  zsh
  zsh-autocomplete
  zsh-autosuggestions
  zsh-syntax-highlighting

  # --- Desenvolvimento ---
  clang
  git
  github-cli
  lazygit
  lua-argparse
  lua-jsregexp
  lua-language-server
  luarocks
  neovim
  npm
  openai-codex
  opencode
  pyright
  python-pip
  python-pynvim
  python-secretstorage
  ruby
  shellcheck
  uv
  vim
  zig

  # --- Jogos, Wine e virtualização ---
  dosbox
  steam
  swtpm
  virt-manager
  wine-gecko
  wine-mono
  wine-staging
  winetricks

  # --- AUR ---
  brave-origin-bin
  catppuccin-cursors-mocha
  ladybird-bin
  pam-fde-boot-pw-git
  paru
  picotool
  qogir-cursor-theme
  qogir-gtk-theme
  qogir-icon-theme
  ventoy-bin
  yay
)

# Fora da lista: snapper-sdboot-sync é um pacote local (não existe nos
# repositórios nem no AUR). Instale o .pkg.tar.zst dele com: sudo pacman -U <arquivo>

# O steam vem do repositório multilib, que não é habilitado por padrão no Arch
if ! pacman-conf --repo-list | grep -qx multilib; then
  echo "Erro: habilite o repositório [multilib] em /etc/pacman.conf e rode de novo."
  exit 1
fi

# Atualiza o sistema e instala tudo de uma vez, para o pacman resolver as
# dependências em conjunto (ex.: pipewire-jack no lugar do jack2)
yay -Syu --noconfirm --needed "${PACKAGES[@]}"
