-- Hyprland — traduzido da config do Umbriel (~/.config/umbriel)
-- Recarrega ao salvar. Conferir com: Hyprland --verify-config
-- Referência: https://wiki.hypr.land/configuring/

-- O Noctalia sobe pelo noctalia.service (systemd), não por autostart.

-- === Ambiente ===
-- O Umbriel roda como serviço do systemd e herda o ~/.config/environment.d;
-- o Hyprland sai direto do shell de login, então as variáveis são repetidas aqui.
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("XCURSOR_THEME", "Qogir-Manjaro-Light")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- === Monitores ===
hl.monitor({ output = "DP-1", mode = "3440x1440@159.962", position = "0x0", scale = 1, vrr = 0 })
hl.monitor({ output = "DP-2", mode = "3440x1440@180.000", position = "3440x0", scale = 1, vrr = 2, cm = "srgb" })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

-- === Áreas de trabalho por monitor ===
-- No Umbriel cada monitor tem as suas (1, 2, 3...). No Hyprland os números são
-- globais: o DP-1 usa 1–9 e o DP-2 usa 11–19, exibidas também como 1–9.
-- Os atalhos (binds.lua) usam sempre o número dentro do monitor em foco.
for i = 1, 9 do
    hl.workspace_rule({ workspace = tostring(i), monitor = "DP-1", default = i == 1 })
    hl.workspace_rule({ workspace = tostring(10 + i), monitor = "DP-2", default = i == 1, default_name = tostring(i) })
end

hl.config({
    -- === Entrada ===
    input = {
        kb_layout = "br",
        repeat_delay = 200,
        repeat_rate = 35,
        numlock_by_default = true,
        follow_mouse = 1,
        touchpad = {
            tap_to_click = true,
            natural_scroll = true,
        },
    },
    cursor = {
        -- Não altera o tema de cursor salvo no gsettings (usado nas outras sessões)
        sync_gsettings_theme = false,
    },
    binds = {
        scroll_event_delay = 150,
        -- Na borda da tela o foco para, em vez de pular para o outro monitor
        window_direction_monitor_fallback = false,
        movefocus_cycles_fullscreen = true,
    },

    -- === Layout ===
    general = {
        layout = "scrolling",
        gaps_in = 2, -- soma dos dois lados: 4 px entre janelas
        gaps_out = 4,
        border_size = 2,
        no_focus_fallback = true, -- sem janela na direção, o foco fica onde está
    },
    -- Janela nova abre em outra coluna, não como aba do grupo em foco
    group = { auto_group = false },
    scrolling = {
        column_width = 0.5,
        explicit_column_widths = "0.33333, 0.5, 0.66667",
        focus_fit_method = 1, -- só rola o necessário, sem centralizar
        follow_min_visible = 1.0, -- passar o mouse não rola a faixa
        fullscreen_on_one_column = false,
        wrap_focus = false,
        wrap_swapcol = false,
    },
    dwindle = { preserve_split = true },

    -- === Aparência ===
    decoration = {
        rounding = 16,
        dim_around = 0.7, -- intensidade do dim_around (painéis do Noctalia)
        shadow = { enabled = false },
        blur = { enabled = true, size = 3, passes = 2 },
    },
    misc = {
        focus_on_activate = true,
        disable_hyprland_logo = true, -- o papel de parede é do Noctalia
        force_default_wallpaper = 0,
        -- Religa os monitores depois do Mod+Shift+P
        key_press_enables_dpms = true,
        mouse_move_enables_dpms = true,
    },
})

-- === Animações ===
-- Molas do Umbriel ("spring:amortecimento,rigidez"), com o amortecimento relativo
-- convertido para o absoluto que o Hyprland usa.
local function mola(nome, amortecimento, rigidez)
    hl.curve(nome, { type = "spring", mass = 1, stiffness = rigidez, damping = 2 * amortecimento * math.sqrt(rigidez) })
end
mola("areas", 0.80, 523)
mola("mover", 0.75, 323)
hl.curve("abrir", { type = "bezier", points = { { 0.16, 1.0 }, { 0.3, 1.0 } } })
hl.curve("fechar", { type = "bezier", points = { { 0.5, 1.0 }, { 0.89, 1.0 } } })

hl.animation({ leaf = "workspaces", enabled = true, speed = 4, spring = "areas", style = "slidevert" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 1.5, bezier = "abrir", style = "popin 80%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.5, bezier = "fechar", style = "popin 80%" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.5, bezier = "abrir" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.5, bezier = "fechar" })
-- O Hyprland usa a mesma animação para mover e redimensionar
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4, spring = "mover" })

-- === Regras de janela ===
-- As expressões precisam casar com o texto inteiro (RE2).
local function flutuar(classe, largura, altura)
    hl.window_rule({
        match = { class = classe },
        float = true,
        center = true,
        size = largura and { largura, altura } or nil,
    })
end

hl.window_rule({ match = { class = "myclipboardplaylist" }, scrolling_width = 0.2 })
hl.window_rule({ match = { class = [[org\.gnome\..*]] }, rounding = 12 })

flutuar([[org\.gnome\.Calculator|blueman-manager|xdg-desktop-portal|dev\.duxlabs\.files\.chooser|.*zoom.*]])
flutuar([[dev\.duxlabs\.files]], 1200, 800)
flutuar([[dev\.noctalia\.luciole-chooser]], 1200, 800) -- seletor de arquivos do Luciole (portal FileChooser)
flutuar([[dev\.noctalia\.Noctalia]], 1080, 920)
flutuar("hyprland-share-picker", 800, 600)

hl.window_rule({
    match = { class = "steam", title = "notificationtoasts_[0-9]+_desktop" },
    float = true,
    move = { "monitor_w - window_w - 10", "monitor_h - window_h - 10" },
    no_initial_focus = true,
})
hl.window_rule({ match = { class = ".*firefox", title = "Picture-in-Picture" }, float = true })

-- Desfoque só nos terminais (a última regra que casa vence)
hl.window_rule({ match = { class = ".*" }, no_blur = true })
hl.window_rule({
    match = { class = [[org\.wezfurlong\.wezterm|Alacritty|zen|com\.mitchellh\.ghostty|kitty]] },
    no_blur = false,
})

-- === Camadas do Noctalia ===
hl.layer_rule({
    match = { namespace = "noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|desktop-widget-.*)" },
    blur = true,
    ignore_alpha = 0.4,
    blur_popups = true,
    no_anim = true, -- o Noctalia já anima as próprias camadas
})
-- Escurece o monitor ativo atrás dos painéis (launcher, menu de energia...).
-- A intensidade fica em decoration.dim_around.
hl.layer_rule({ match = { namespace = "noctalia-(panel|attached-panel)" }, dim_around = true })
-- O escurecimento cobre tudo que foi desenhado antes do painel. Com ordem menor, a
-- barra é desenhada depois dele e continua clara. A ordem só vale dentro da
-- mesma camada: a barra e os painéis flutuantes usam overlay no Noctalia
-- (bar.default.layer e shell.panel.floating_layer).
hl.layer_rule({ match = { namespace = "noctalia-bar-.+" }, order = -1 })

-- === Outros arquivos ===
require("cores")
require("binds")

-- Carrega um arquivo que pode não existir; qualquer outro erro continua aparecendo.
local function opcional(carregar)
    local ok, erro = pcall(carregar)
    if not ok and not tostring(erro):find("module '[%w%-]+' not found") then error(erro, 0) end
end
opcional(function() require("binds-private") end)
-- Gerado pelo Noctalia a cada troca de tema; substitui o cores.lua
opcional(function() require("noctalia").apply_theme() end)
