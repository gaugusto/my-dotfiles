-- Atalhos do Hyprland (traduzidos do binds.toml do Umbriel)
-- A descrição de cada um aparece na lista do Mod+Shift+/ (hypr-atalhos.sh).

local f = require("funcoes")
local d = hl.dsp

local REPETE = { repeating = true }
local BLOQUEADO = { locked = true }
local BLOQUEADO_REPETE = { locked = true, repeating = true }

-- acao: comando de shell (texto), dispatcher ou função
local function bind(teclas, descricao, acao, opcoes)
    local o = { description = descricao }
    for k, v in pairs(opcoes or {}) do o[k] = v end
    hl.bind(teclas, type(acao) == "string" and d.exec_cmd(acao) or acao, o)
end

-- === Sistema e Noctalia ===
bind("SUPER + Space", "Launcher", "noctalia msg panel-toggle launcher")
bind("SUPER + N", "Central de controle", "noctalia msg panel-toggle control-center")
bind("SUPER + A", "Calendário", "noctalia msg panel-toggle control-center calendar")
bind("SUPER + V", "Área de transferência", "noctalia msg panel-toggle clipboard")
bind("SUPER + Y", "Papéis de parede", "noctalia msg panel-toggle wallpaper")
bind("SUPER + Escape", "Menu de energia", "noctalia msg panel-toggle session")
bind("SUPER + comma", "Configurações do Noctalia", "noctalia msg settings-toggle")
bind("SUPER + ALT + H", "Mostrar ou esconder a barra", "noctalia msg bar-toggle")
bind("SUPER + ALT + L", "Bloquear a tela", "noctalia msg session lock")
-- O Hyprland não tem visão geral; o seletor de janelas do Noctalia fica no lugar
bind("SUPER + O", "Todas as janelas", "noctalia msg window-switcher all")
bind("SUPER + Tab", "Todas as janelas", "noctalia msg window-switcher all")
-- Tocar só no Super: age ao soltar, se nada mais foi pressionado
bind("SUPER + SUPER_L", "Todas as janelas", "noctalia msg window-switcher all", { release = true })
bind("SUPER + SHIFT + slash", "Lista de atalhos", "~/.local/bin/hypr-atalhos.sh")
bind("SUPER + SHIFT + E", "Sair do Hyprland", d.exit())
bind("SUPER + SHIFT + P", "Desligar os monitores", f.desligar_monitores)
bind("SUPER + ALT + Escape", "Captura de atalhos por aplicativos", f.alternar_captura_de_atalhos, { dont_inhibit = true })
bind("ALT + Tab", "Alternar janelas", "noctalia msg window-switcher hold output", REPETE)
bind("ALT + SHIFT + Tab", "Alternar janelas (inverso)", "noctalia msg window-switcher hold output reverse", REPETE)

-- === Aplicativos ===
bind("SUPER + Return", "Terminal (herdr)", "alacritty -e ~/.local/bin/herdr")
bind("SUPER + SHIFT + Return", "Terminal", "alacritty")
bind("SUPER + E", "Arquivos", "luciole")
bind("SUPER + B", "Favoritos", "~/.local/bin/bookmarks.sh")
bind("SUPER + SHIFT + C", "Claude Code", "alacritty -e zsh -c 'cd ~/Claude && claude; exec zsh'")
bind("SUPER + ALT + D", "Menu de scripts", "~/.local/bin/dmenus")
bind("SUPER + ALT + M", "The Music App", "~/Documentos/the-music-app/build/the-music-app")
bind("SUPER + ALT + Y", "My Clipboard Playlist", "~/.cargo/bin/my_clipboard_playlist")
bind("SUPER + ALT + P", "Senhas", "~/.local/bin/pass.sh")

-- === Áudio e brilho ===
bind("XF86AudioRaiseVolume", "Aumentar o volume", "wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 3%+", BLOQUEADO_REPETE)
bind("XF86AudioLowerVolume", "Diminuir o volume", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 3%-", BLOQUEADO_REPETE)
bind("XF86AudioMute", "Silenciar o som", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", BLOQUEADO)
bind("XF86AudioMicMute", "Silenciar o microfone", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", BLOQUEADO)
for _, tecla in ipairs({ "XF86MonBrightnessUp", "SUPER + F12" }) do
    bind(tecla, "Aumentar o brilho", "noctalia msg brightness-up", BLOQUEADO_REPETE)
end
for _, tecla in ipairs({ "XF86MonBrightnessDown", "SUPER + F11" }) do
    bind(tecla, "Diminuir o brilho", "noctalia msg brightness-down", BLOQUEADO_REPETE)
end

-- === Janelas ===
bind("SUPER + Q", "Fechar a janela", d.window.close())
bind("ALT + F4", "Fechar a janela", d.window.close())
bind("SUPER + F", "Maximizar", d.window.fullscreen({ mode = "maximized" }))
bind("SUPER + SHIFT + F", "Tela cheia", d.window.fullscreen({ mode = "fullscreen" }))
bind("SUPER + SHIFT + T", "Janela flutuante", d.window.float({ action = "toggle" }))
bind("SUPER + SHIFT + V", "Foco: flutuantes ou lado a lado", f.foco_flutuantes)
bind("SUPER + W", "Coluna em abas", f.alternar_abas)
bind("SUPER + G", "Alternar o modo de layout", f.alternar_layout)
bind("SUPER + mouse:272", "Arrastar a janela", d.window.drag(), { mouse = true })
bind("SUPER + mouse:273", "Redimensionar a janela", d.window.resize(), { mouse = true })

-- === Foco, movimento e monitores (setas e HJKL) ===
local DIRECOES = {
    { "left", "H", "l", "esquerda" },
    { "right", "L", "r", "direita" },
    { "down", "J", "d", "baixo" },
    { "up", "K", "u", "cima" },
}
for _, dir in ipairs(DIRECOES) do
    local seta, letra, lado, nome = table.unpack(dir)
    local vertical = lado == "u" or lado == "d"
    local foco = vertical and f.foco_vertical(seta) or d.focus({ direction = seta })
    local mover = vertical and f.mover_vertical(seta) or f.mover_coluna(lado)
    for _, tecla in ipairs({ seta, letra }) do
        bind("SUPER + " .. tecla, "Foco: " .. nome, foco, REPETE)
        bind("SUPER + SHIFT + " .. tecla, "Mover: " .. nome, mover, REPETE)
        bind("SUPER + SHIFT + CTRL + " .. tecla, "Coluna para o monitor: " .. nome, f.coluna_para_monitor(lado), REPETE)
        -- Mod+Ctrl+seta vertical move a coluna entre áreas de trabalho (abaixo)
        if not (vertical and tecla == seta) then
            bind("SUPER + CTRL + " .. tecla, "Foco no monitor: " .. nome, f.foco_monitor(lado), REPETE)
        end
    end
end
bind("SUPER + Home", "Foco: primeira coluna", f.foco_ponta(-1), REPETE)
bind("SUPER + End", "Foco: última coluna", f.foco_ponta(1), REPETE)
bind("SUPER + CTRL + Home", "Mover a coluna para o começo", f.coluna_para_ponta("l"), REPETE)
bind("SUPER + CTRL + End", "Mover a coluna para o fim", f.coluna_para_ponta("r"), REPETE)

-- === Áreas de trabalho ===
for _, t in ipairs({ { "Page_Down", "U", "down", 1, "próxima" }, { "Page_Up", "I", "up", -1, "anterior" } }) do
    local pagina, letra, seta, passo, nome = table.unpack(t)
    for _, tecla in ipairs({ pagina, letra }) do
        bind("SUPER + " .. tecla, "Área " .. nome, f.area_vizinha(passo), REPETE)
        bind("SUPER + SHIFT + " .. tecla, "Trocar de posição com a área " .. nome, f.mover_area(passo), REPETE)
    end
    for _, tecla in ipairs({ seta, letra }) do
        bind("SUPER + CTRL + " .. tecla, "Coluna para a área " .. nome, f.coluna_para_area_vizinha(passo), REPETE)
    end
end
bind("SUPER + CTRL + SHIFT + Page_Down", "Coluna para uma área nova abaixo", f.coluna_para_area_nova(1))
bind("SUPER + CTRL + SHIFT + Page_Up", "Coluna para uma área nova acima", f.coluna_para_area_nova(-1))
for i = 1, 9 do
    bind("SUPER + " .. i, "Área " .. i, f.area(i))
    bind("SUPER + SHIFT + " .. i, "Coluna para a área " .. i, f.coluna_para_area(i))
end

-- === Roda do mouse ===
bind("SUPER + mouse_down", "Área próxima", f.area_vizinha(1))
bind("SUPER + mouse_up", "Área anterior", f.area_vizinha(-1))
bind("SUPER + CTRL + mouse_down", "Coluna para a área próxima", f.coluna_para_area_vizinha(1))
bind("SUPER + CTRL + mouse_up", "Coluna para a área anterior", f.coluna_para_area_vizinha(-1))
for _, t in ipairs({ { "mouse_right", "mouse_down", "right", "r", "direita" }, { "mouse_left", "mouse_up", "left", "l", "esquerda" } }) do
    local horizontal, vertical, direcao, lado, nome = table.unpack(t)
    bind("SUPER + " .. horizontal, "Foco: " .. nome, d.focus({ direction = direcao }))
    bind("SUPER + SHIFT + " .. vertical, "Foco: " .. nome, d.focus({ direction = direcao }))
    bind("SUPER + CTRL + " .. horizontal, "Mover: " .. nome, f.mover_coluna(lado))
    bind("SUPER + CTRL + SHIFT + " .. vertical, "Mover: " .. nome, f.mover_coluna(lado))
end

-- === Colunas e tamanhos ===
bind("SUPER + bracketleft", "Entrar ou sair da coluna: esquerda", d.layout("consume_or_expel prev"), REPETE)
bind("SUPER + bracketright", "Entrar ou sair da coluna: direita", d.layout("consume_or_expel next"), REPETE)
bind("SUPER + period", "Entrar ou sair da coluna: direita", d.layout("consume_or_expel next"), REPETE)
bind("SUPER + R", "Alternar a largura", d.layout("colresize +conf"), REPETE)
bind("SUPER + SHIFT + R", "Alternar a altura", f.alternar_altura, REPETE)
bind("SUPER + C", "Centralizar", f.centralizar, REPETE)
bind("SUPER + minus", "Diminuir a largura", f.largura(-0.1), REPETE)
bind("SUPER + equal", "Aumentar a largura", f.largura(0.1), REPETE)
bind("SUPER + SHIFT + minus", "Diminuir a altura", f.altura(-0.1), REPETE)
bind("SUPER + SHIFT + equal", "Aumentar a altura", f.altura(0.1), REPETE)

-- === Capturas de tela (pelo Noctalia) ===
for _, tecla in ipairs({ "Print", "XF86Launch1" }) do
    bind(tecla, "Capturar uma região", "noctalia msg screenshot-region --save-to-file --copy-to-clipboard")
    bind("CTRL + " .. tecla, "Capturar a tela", "noctalia msg screenshot-fullscreen --save-to-file --copy-to-clipboard")
    bind("ALT + " .. tecla, "Capturar a janela", "noctalia msg screenshot-window --save-to-file --copy-to-clipboard")
end
