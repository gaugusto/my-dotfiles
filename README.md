# my-dotfiles

Dotfiles do meu desktop Arch Linux, com configurações para quatro compositores Wayland e dois shells (barra, launcher, notificações e central de controle):

| | Em uso | Alternativa |
|---|---|---|
| **Compositor** | [Umbriel](https://docs.noctalia.dev/umbriel/) | [Hyprland](https://hypr.land), [niri](https://github.com/YaLTeR/niri), [Mango](https://mangowm.github.io) |
| **Shell** | [Noctalia](https://noctalia.dev) | [DankMaterialShell (DMS)](https://github.com/AvengeMedia/DankMaterialShell) |

A Noctalia funciona nos quatro compositores. O DMS está desativado na configuração atual do niri, mas os arquivos dele continuam aqui.

Cada pasta da raiz é um pacote do [GNU Stow](https://www.gnu.org/software/stow/): o conteúdo dela espelha a `$HOME`. Por exemplo, `niri/.config/niri/config.kdl` vira `~/.config/niri/config.kdl`.

## Conteúdo

| Pacote | Destino | O que é |
|---|---|---|
| `umbriel` | `~/.config/umbriel` | Configuração do Umbriel (monitores, atalhos, regras de janela, animações) |
| `niri` | `~/.config/niri` | Configuração do niri (atalhos, regras de janela, animações) |
| `hyprland` | `~/.config/hypr`, `~/.config/xdg-desktop-portal/hyprland-portals.conf` | Configuração do Hyprland em Lua, traduzida da do Umbriel |
| `mango` | `~/.config/mango`, `~/.config/xdg-desktop-portal/mango-portals.conf` | Configuração do Mango em TOML, traduzida da do Umbriel |
| `noctalia` | `~/.local/state/noctalia/settings.toml`, `~/.config/noctalia/palettes` | Configurações e paletas de cores da Noctalia. Instalar com `--no-folding` |
| `dms` | `~/.config/dms` | Configurações e temas do DankMaterialShell (Tokyo Night) |
| `zsh` | `~/.zshenv`, `~/.config/zsh` | Zsh com plugins, prompt Starship, aliases, integração com fzf |
| `nvim` | `~/.config/nvim` | Neovim com `vim.pack` nativo, Telescope, Lualine, LSP (lua_ls, pyright) |
| `vim` | `~/.config/vim` | Configuração mínima do Vim |
| `alacritty` | `~/.config/alacritty` | Terminal, com tema gerado pela Noctalia |
| `rofi` | `~/.config/rofi`, `~/.local/share/rofi` | Rofi com tema Tokyo Night |
| `scripts` | `~/.local/bin` | Scripts utilitários (ver abaixo) |
| `bookmarks` | `~/.local/share/bookmarks` | Lista de favoritos usada pelo `bookmarks.sh` |
| `backgrounds` | `~/.config/backgrounds` | Papéis de parede |
| `mpv` | `~/.config/mpv` | Player de vídeo |
| `git` | `~/.gitconfig` | Usuário, aliases (`st`, `lg`, …), `pull.rebase = true` |
| `chromium` | `~/.config/chromium-flags.conf` | Flags Wayland e de aceleração de vídeo |
| `brave-origin` | `~/.config/brave-origin-flags.conf` | Flags de aceleração de vídeo do Brave Origin |
| `herdr`, `herdr-app` | `~/.config/herdr`, `~/.config/herdr-app` | Configuração, atalhos, temas e layouts do herdr |
| `fontconfig` | `~/.config/fontconfig` | Fontes padrão |
| `gamemode` | `~/.config/gamemode.ini` | Feral GameMode |
| `systemd` | `~/.config/systemd/user` | Unidades de usuário: lembrete de beber água (`notify-send` às :00 e :30, só com sessão gráfica). Instalar com `--no-folding` |
| `boot` | `/boot/loader/entries` | Entrada do systemd-boot para o Windows 11 (instalar com `-t /`) |
| `nixos-flake` | — | Flake NixOS separado (`nixos-btw`); **não** é um pacote do Stow |

## Instalação

### 1. Pré-requisitos

Arch Linux (ou derivado) com `sudo`, e os seguintes itens instalados:

- `umbriel`, `niri`, `hyprland` (com `xdg-desktop-portal-hyprland`) e/ou `mangowm` (com `xdg-desktop-portal-wlr`)
- `noctalia` (ou o DankMaterialShell, seguindo a documentação oficial do projeto)
- `stow`, `git`, `zsh`, `neovim` (0.12 ou mais recente, por causa do `vim.pack`), `alacritty`, `starship`

### 2. Clonar o repositório

Clone na `$HOME`. Os links criados pelo Stow são relativos e apontam para `~/my-dotfiles`.

```sh
git clone git@github.com:gaugusto/my-dotfiles.git ~/my-dotfiles
cd ~/my-dotfiles
```

### 3. Scripts de bootstrap

Rode na ordem:

```sh
./01_install_yay.sh               # compila e instala o yay (AUR helper)
./02_install_packages.sh          # instala os pacotes listados no array PACKAGES
./03_ssh_github.sh seu@email.com  # gera chave SSH ed25519 e mostra a pública para colar no GitHub
```

Para adicionar ou remover pacotes do bootstrap, edite o array `PACKAGES` em `02_install_packages.sh`.

### 4. Criar os links com o Stow

```sh
cd ~/my-dotfiles
stow umbriel niri hyprland mango dms zsh vim nvim alacritty rofi scripts bookmarks backgrounds mpv git chromium brave-origin fontconfig gamemode herdr herdr-app compositor-bench
stow --no-folding systemd noctalia
systemctl --user daemon-reload
```

O pacote `systemd` já traz o link em `graphical-session.target.wants/`, então o timer fica habilitado só com o Stow. Use `--no-folding` para que outras unidades habilitadas na máquina não sejam gravadas dentro do repositório. Não use `systemctl --user disable`/`reenable` nessas unidades: o systemd apaga os links do Stow. Para desligar o lembrete, use `systemctl --user stop lembrete-agua.timer` (até o próximo login) ou `stow -D systemd` (de vez).

O pacote `noctalia` também precisa de `--no-folding`: a pasta `~/.local/state/noctalia` guarda o histórico da área de transferência e das notificações, que não pode ir para o repositório. Dessa pasta, só o `settings.toml` é versionado.

Se já existirem arquivos no destino, o Stow vai abortar. Faça backup e remova os arquivos antes, ou use `stow --adopt <pacote>` (isso move os arquivos existentes para dentro do repositório; confira com `git diff` depois).

Entrada de boot do Windows (opcional, precisa de root):

```sh
sudo stow -t / boot
```

Para desfazer um pacote: `stow -D <pacote>`.

### 5. Iniciar a Noctalia com a sessão

A Noctalia sobe por uma unidade de usuário do systemd, que não está neste repositório. O pacote traz um modelo com as linhas `WantedBy` comentadas; ative as do niri, do Umbriel e do Mango e acrescente a do Hyprland:

```sh
mkdir -p ~/.config/systemd/user
sed -E -e 's/^# (WantedBy=(niri\.service|umbriel-session\.target|mango-session\.target))$/\1/' \
  -e '/^\[Install\]$/a WantedBy=hyprland-session.target' \
  /usr/share/noctalia/assets/noctalia.service > ~/.config/systemd/user/noctalia.service
systemctl --user daemon-reload
systemctl --user enable noctalia.service
```

### 6. Histórico da área de transferência

O `Mod+V` abre o painel de área de transferência da Noctalia, que grava o próprio histórico. Ele precisa estar ativado nas configurações da Noctalia (`clipboard_enabled`, ativado por padrão).

### 7. Shell padrão

```sh
chsh -s /usr/bin/zsh
```

O `~/.zshenv` define `ZDOTDIR=~/.config/zsh`. Ao fazer login no tty1, o `.zprofile` mostra um menu para escolher o compositor: `1` ou Enter para o Umbriel, `2` para o niri, `3` para o Hyprland, `4` para o Mango e `0` para ficar no terminal. Só aparecem os que estão instalados; para mudar o padrão, troque a ordem da lista no arquivo. Na primeira execução, os plugins do zsh (autosuggestions, history-substring-search, zsh-vi-mode, fast-syntax-highlighting) são clonados automaticamente em `~/.config/zsh/plugins/`. Para atualizá-los depois, rode `zplugin-update`.

### 8. Neovim

Abra o `nvim` uma vez. O `vim.pack` baixa os plugins sozinho.

## Configuração

Como os links do Stow apontam para o repositório, qualquer alteração em `~/.config/...` já altera os arquivos versionados. Basta fazer commit.

### Umbriel

- O arquivo principal é o `config.toml`, que inclui `cores.toml`, `binds.toml` e, se existirem, `binds-private.toml` e `noctalia.toml`.
- O `binds.toml` substitui **todos** os atalhos padrão do Umbriel.
- A configuração recarrega ao salvar. Para validar: `umbriel config validate`.

### niri

- O arquivo principal é o `config.kdl`, que inclui `aparencia.kdl`, `cores.kdl`, `binds.kdl`, `outputs.kdl`, `cursor.kdl`, `binds-private.kdl` (opcional) e `noctalia.kdl`.
- Os atalhos ficam em `binds.kdl` (janelas, áudio, área de transferência) e no bloco `binds` do `config.kdl` (painéis da Noctalia, programas e scripts).
- A configuração recarrega ao salvar. Para validar: `niri validate`.

### Hyprland

- O arquivo principal é o `hyprland.lua`, que carrega `cores.lua`, `binds.lua` e, se existirem, `binds-private.lua` e `noctalia.lua`. O `funcoes.lua` tem as ações do Umbriel que o Hyprland não traz prontas (mover a coluna inteira, abas, áreas por monitor).
- No Hyprland os números das áreas de trabalho são globais: o DP-1 usa 1–9 e o DP-2 usa 11–19, exibidas como 1–9. Os atalhos usam o número dentro do monitor em foco.
- Não há visão geral: `Mod` sozinho, `Mod+O` e `Mod+Tab` abrem o seletor de janelas da Noctalia.
- A configuração recarrega ao salvar. Para validar: `Hyprland --verify-config`.

### Mango

- O arquivo de entrada é o `config.conf`, que carrega o `config.toml` (a configuração em si) e o `noctalia.conf` (cores). O `config.toml` inclui o `binds.toml` e, se existir, o `binds-private.toml`. O `config.conf` existe porque o modelo de cores da Noctalia só reconhece esse nome.
- As áreas de trabalho são 9 fixas por monitor (tags).
- A configuração recarrega ao salvar. Para validar: `mango -p`.

### Noctalia

- O que você muda na interface é gravado em `~/.local/state/noctalia/settings.toml`, que é um link para o pacote `noctalia`. É normal aparecerem diffs depois de mexer nas configurações.
- As paletas próprias (famílias Aurora, Orquidea, Pitaya e Artico, só no modo escuro) ficam em `noctalia/.config/noctalia/palettes/`. Para ativar uma: `noctalia msg color-scheme-set custom Aurora`. Para incluir uma nova, crie o JSON nessa pasta e rode `stow --no-folding noctalia`.
- A Noctalia **gera** os arquivos de cores `umbriel/.config/umbriel/noctalia.toml`, `niri/.config/niri/noctalia.kdl`, `hyprland/.config/hypr/noctalia.lua`, `mango/.config/mango/noctalia.conf` e `alacritty/.config/alacritty/themes/noctalia.toml`. Edições manuais neles são sobrescritas.
- Pela linha de comando: `noctalia msg panel-toggle launcher`, `noctalia msg config-get osd.kinds.media`, `noctalia msg config-set osd.kinds.media false`.

### DMS

- Os `include`s de `niri/.config/niri/dms/*.kdl` e os atalhos do DMS estão comentados no niri (procure por `[DMS]`). Para voltar a usar o DMS, reative-os no `config.kdl` e no `binds.kdl` e desative os atalhos, o `include` e o serviço da Noctalia.
- Os arquivos de `niri/.config/niri/dms/` e o `dms/.config/dms/settings.json` são **escritos pelo próprio DMS** quando ele está em uso. Não os edite à mão.

### Atalhos principais

| Atalho | Ação |
|---|---|
| `Mod+Space` | Launcher da Noctalia |
| `Mod+N` | Central de controle |
| `Mod+V` | Histórico da área de transferência |
| `Mod+Escape` | Menu de energia |
| `Mod+Comma` | Configurações da Noctalia |
| `Mod+Alt+H` | Mostrar ou esconder a barra |
| `Mod+Alt+L` | Bloquear a tela |
| `Mod+Return` | Alacritty |
| `Mod+Shift+Return` | Claude Code no Alacritty |
| `Mod+E` | Arquivos (Luciole no Umbriel e no Hyprland, Nautilus no niri) |
| `Mod+B` | Menu de favoritos (`bookmarks.sh`) |
| `Mod+Shift+C` | herdr-app |
| `Mod+Alt+D` | Menu com todos os scripts `.sh` (`dmenus`) |
| `Mod+Alt+P` | Senhas do `pass` (`pass.sh`) |
| `Mod` sozinho / `Mod+O` / `Mod+Tab` | Visão geral das áreas de trabalho |
| `Mod+Q` / `Alt+F4` | Fechar a janela |
| `Mod+Ctrl+Shift+PageDown` / `PageUp` | Coluna para uma área de trabalho nova, abaixo ou acima |
| `Mod+Y` | Papéis de parede |
| `Mod+G` | Alternar o modo de layout (Umbriel, Hyprland e Mango) |
| `Alt+Tab` / `Alt+Shift+Tab` | Alternar janelas |

`Mod+Shift+/` mostra todos os atalhos.

Atalhos com dados sensíveis (senhas, IPs internos) ficam em `umbriel/.config/umbriel/binds-private.toml`, `niri/.config/niri/binds-private.kdl`, `hyprland/.config/hypr/binds-private.lua` e `mango/.config/mango/binds-private.toml`, que estão no `.gitignore`. Os quatro são opcionais: crie-os manualmente em cada máquina, com uma tabela `[keybinds]` no Umbriel, um bloco `binds { ... }` no niri, chamadas `hl.bind(...)` no Hyprland e uma tabela `[bind.default]` no Mango.

Alguns atalhos apontam para programas locais fora deste repositório (`the-music-app`, `my_clipboard_playlist`). Ajuste ou remova conforme a sua máquina.

### Scripts (`~/.local/bin`, já no `PATH`)

| Script | Função |
|---|---|
| `bookmarks.sh` | Escolhe um favorito no menu da Noctalia e abre no navegador (`brave-origin`) |
| `pass.sh` | Escolhe uma senha do `pass` e copia para a área de transferência (`pass -c`) |
| `configs.sh` | Escolhe uma pasta de configuração e abre no nvim |
| `pacman.sh` | Menu com tarefas do pacman/yay (atualizar, limpar cache, órfãos) |
| `watch.sh` | Abre no mpv os links de YouTube/Twitch/Kick do último texto copiado |
| `dmenus` | Lista todos os `*.sh` de `~/.local/bin` e executa o escolhido |
| `umbriel-layout.sh` | Alterna o modo de layout da área de trabalho atual no Umbriel |
| `umbriel-novo-workspace.sh` | Move a coluna para uma área de trabalho nova no Umbriel (`abaixo` ou `acima`) |
| `mango-novo-workspace.sh` | Move a janela para uma área de trabalho nova no Mango (`abaixo` ou `acima`) |
| `compositor-bench.sh` | Compara o consumo dos três compositores; roda no tty (veja abaixo) |
| `mango-atalhos.sh` | Mostra os atalhos do Mango no menu da Noctalia |
| `niri-atalhos.sh` | Mostra os atalhos do niri no menu da Noctalia |
| `hypr-atalhos.sh` | Mostra os atalhos do Hyprland no menu da Noctalia |
| `pdf-unite.sh` | Junta PDFs do diretório atual escolhidos via fzf |
| `virtio-venus.sh <vm>` | Inicia uma VM QEMU/KVM com virtio |
| `nitch` | Fetch de informações do sistema (binário) |

Os menus usam o `noctalia dmenu`, então precisam da Noctalia rodando. O `pdf-unite.sh` usa o fzf no terminal.

### Comparar os compositores

O `compositor-bench.sh` abre o Umbriel, o niri e o Hyprland, um por vez, executa o mesmo roteiro (parado, abrir e fechar janelas, trocar de workspace, vídeo) e mede CPU, memória, VRAM e GPU. Saia da sessão gráfica e rode em outro tty (`Ctrl+Alt+F2`):

```sh
compositor-bench.sh --rapido     # confere se tudo funciona (cerca de 6 min)
compositor-bench.sh              # 3 rodadas, cerca de 1 h
compositor-bench.sh resumo | less
```

As configurações ficam em `~/.config/compositor-bench`: uma com e uma sem efeitos para cada compositor, com as mesmas medidas. Os resultados vão para `~/.local/state/compositor-bench`. `Mod+Shift+E` interrompe.

### Favoritos

O arquivo `bookmarks/.local/share/bookmarks` tem um favorito por linha: o **primeiro campo** é o nome exibido no menu (precisa ser único) e o **último campo** é a URL.

### Aliases úteis do zsh

Definidos em `zsh/.config/zsh/aliases.zsh`, por exemplo `pacinstall`, `yayinstall`, `pacuninstall` e `pacinfo` (busca interativa de pacotes com fzf), `ls`/`ll`/`la`/`tree` com `eza`, `cat` com `bat`, `grep` com `rg` e `gadog` (log gráfico do git).

## NixOS (opcional)

`nixos-flake/` contém uma configuração NixOS independente com niri, DMS e `dank-greeter`:

```sh
sudo nixos-rebuild switch --flake ./nixos-flake#nixos-btw
```

## Ignorados pelo git

Lockfiles do Neovim, plugins do zsh, `scripts/.local/share`, os atalhos privados (`binds-private.*`), cores geradas pelo DMS e o estado da Noctalia fora do `settings.toml` (ver `.gitignore`).
