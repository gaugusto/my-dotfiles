-- Hyprland para o compositor-bench.sh — efeitos desligados
-- Os três compositores usam as mesmas medidas. Ao mudar algo aqui, mude nos outros.

hl.monitor({ output = "DP-1", mode = "3440x1440@159.962", position = "0x0", scale = 1, vrr = 0 })
hl.monitor({ output = "DP-2", mode = "3440x1440@180.000", position = "3440x0", scale = 1, vrr = 0 })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

-- O teste troca entre as áreas 1 e 2, que precisam estar no mesmo monitor
for i = 1, 4 do
    hl.workspace_rule({ workspace = tostring(i), monitor = "DP-2", default = i == 1 })
end

hl.config({
    input = { kb_layout = "br", follow_mouse = 0 },
    general = {
        layout = "scrolling",
        gaps_in = 4, -- soma dos dois lados: 8 px entre janelas
        gaps_out = 8,
        border_size = 2,
    },
    scrolling = { column_width = 0.5, focus_fit_method = 1, fullscreen_on_one_column = false },
    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        force_default_wallpaper = 0,
        background_color = "rgb(1a1b26)",
        disable_watchdog_warning = true,
        disable_hyprland_guiutils_check = true,
        disable_autoreload = true,
    },
    ecosystem = { no_update_news = true, no_donation_nag = true },
})

-- === Efeitos ===
hl.config({
    decoration = {
        rounding = 0,
        shadow = { enabled = false },
        blur = { enabled = false },
    },
    animations = { enabled = false },
})

-- Interrompe o teste
hl.bind("SUPER + SHIFT + E", hl.dsp.exit())

-- O Umbriel e o niri recebem o piloto pela linha de comando; o Hyprland, por aqui
hl.on("hyprland.start", function()
    local piloto = os.getenv("BENCH_PILOTO")
    if piloto then hl.exec_cmd(piloto) end
end)
