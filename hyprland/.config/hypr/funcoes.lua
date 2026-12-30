-- Ações do Umbriel que o Hyprland não tem prontas. Usadas pelo binds.lua.
local M = {}

local d = hl.dsp
local function faz(acao) hl.dispatch(acao) end

local function area_atual() return hl.get_active_special_workspace() or hl.get_active_workspace() end

-- Coluna da janela no layout scrolling: { index, width, windows }; nil nos outros layouts
local function coluna(janela)
    local l = janela and not janela.floating and janela.layout
    return type(l) == "table" and l.name == "scrolling" and l.column or nil
end

local function notificar(titulo, texto)
    hl.exec_cmd(([[f="$XDG_RUNTIME_DIR/hypr-aviso.id"; id=$(cat "$f" 2>/dev/null)
notify-send -a Hyprland -i view-grid-symbolic -e -t 2000 -p -r "${id:-0}" '%s' '%s' > "$f"]]):format(titulo, texto))
end

-- === Foco e movimento ===

-- Sobe ou desce na coluna; dentro de um grupo (abas), troca de aba.
function M.foco_vertical(sentido)
    return function()
        local j = hl.get_active_window()
        if j and j.group and j.group.size > 1 then
            faz(sentido == "down" and d.group.next() or d.group.prev())
        else
            faz(d.focus({ direction = sentido }))
        end
    end
end

-- Foca a primeira (-1) ou a última (1) coluna
function M.foco_ponta(lado)
    return function()
        local area, alvo, melhor = area_atual(), nil, nil
        if not area then return end
        for _, j in ipairs(hl.get_workspace_windows(area)) do
            local c = coluna(j)
            if c and (not melhor or c.index * lado > melhor) then
                alvo, melhor = c.windows[1], c.index * lado
            end
        end
        if alvo then faz(d.focus({ window = alvo })) end
    end
end

-- Move a coluna para a esquerda ("l") ou direita ("r")
function M.mover_coluna(lado)
    return function()
        if coluna(hl.get_active_window()) then
            faz(d.layout("swapcol " .. lado))
        else
            faz(d.window.move({ direction = lado }))
        end
    end
end

-- Leva a coluna até o começo ("l") ou o fim ("r") da faixa
function M.coluna_para_ponta(lado)
    return function()
        for _ = 1, 50 do
            local c = coluna(hl.get_active_window())
            if not c then return end
            faz(d.layout("swapcol " .. lado))
            local nova = coluna(hl.get_active_window())
            if not nova or nova.index == c.index then return end
        end
    end
end

-- Move a janela para cima ou para baixo sem sair da coluna
function M.mover_vertical(sentido)
    return function()
        local j = hl.get_active_window()
        local c = coluna(j)
        if c then
            local i = j.layout.index_in_column -- começa em 0
            if sentido == "up" and i == 0 or sentido == "down" and i == #c.windows - 1 then return end
        end
        faz(d.window.move({ direction = sentido }))
    end
end

-- Junta as janelas numa coluna só, na ordem dada (elas precisam estar em colunas vizinhas)
local function empilhar(janelas)
    for i = 2, #janelas do
        faz(d.focus({ window = janelas[i] }))
        local c = coluna(janelas[i])
        if c and #c.windows == 1 then faz(d.layout("consume_or_expel prev")) end
    end
end

-- Leva a coluna inteira (ou só a janela, fora do scrolling) para outra área de trabalho
local function levar_coluna(id)
    local ativa = hl.get_active_window()
    if not ativa or not ativa.workspace or ativa.workspace.id == id then return end
    local c = coluna(ativa)
    local janelas, largura = { ativa }, c and c.width
    for i, j in ipairs(c and c.windows or {}) do janelas[i] = j end

    -- Cada janela entra numa coluna nova, logo depois da que está em foco
    for _, j in ipairs(janelas) do
        faz(d.window.move({ window = j, workspace = id, follow = true }))
        faz(d.focus({ window = j }))
    end
    if c then empilhar(janelas) end
    faz(d.focus({ window = ativa }))
    if c and coluna(ativa) then faz(d.layout("colresize " .. largura)) end
end

function M.foco_monitor(lado)
    return function()
        local m = hl.get_monitor(lado)
        if m then faz(d.focus({ monitor = m })) end
    end
end

function M.coluna_para_monitor(lado)
    return function()
        local m = hl.get_monitor(lado)
        if m and m.active_workspace then levar_coluna(m.active_workspace.id) end
    end
end

-- === Áreas de trabalho ===
-- DP-1 usa 1–9 e DP-2 usa 11–19 (ver hyprland.lua); "indice" é sempre 1–9.

local function base(area) return math.floor((area.id - 1) / 10) * 10 end

-- ID da área vizinha no mesmo monitor. Como no Umbriel, só existe uma área
-- vazia depois da última ocupada.
local function vizinha(passo)
    local area = hl.get_active_workspace()
    if not area or not area.id or area.id < 1 then return end
    local alvo = area.id + passo
    if alvo <= base(area) or alvo > base(area) + 9 then return end
    if passo > 0 and area.windows == 0 then
        local ha_depois = false
        for _, a in ipairs(hl.get_workspaces()) do
            if a.id and a.id > area.id and a.id <= base(area) + 9 and a.windows > 0 then ha_depois = true end
        end
        if not ha_depois then return end
    end
    return alvo
end

local function id_do_indice(indice)
    local area = hl.get_active_workspace()
    return area and area.id and area.id > 0 and base(area) + indice or indice
end

function M.area(indice)
    return function() faz(d.focus({ workspace = id_do_indice(indice) })) end
end

function M.area_vizinha(passo)
    return function()
        local id = vizinha(passo)
        if id then faz(d.focus({ workspace = id })) end
    end
end

function M.coluna_para_area(indice)
    return function() levar_coluna(id_do_indice(indice)) end
end

function M.coluna_para_area_vizinha(passo)
    return function()
        local id = vizinha(passo)
        if id then levar_coluna(id) end
    end
end

-- Troca a posição da área atual com a vizinha
function M.mover_area(passo)
    return function()
        local area, alvo = hl.get_active_workspace(), vizinha(passo)
        if not alvo then return end
        local id = area.id
        local outra = hl.get_workspace(alvo)
        if outra then faz(d.workspace.change_id({ workspace = outra, id = 999 })) end
        faz(d.workspace.change_id({ workspace = area, id = alvo }))
        if outra then faz(d.workspace.change_id({ workspace = outra, id = id })) end
        -- O nome exibido é o número dentro do monitor
        faz(d.workspace.rename({ workspace = area, name = tostring(alvo - base(area)) }))
        if outra then faz(d.workspace.rename({ workspace = outra, name = tostring(id - base(outra)) })) end
    end
end

-- Muda o número de uma área e o nome exibido (o número dentro do monitor)
local function renumerar(area, id)
    faz(d.workspace.change_id({ workspace = area, id = id }))
    faz(d.workspace.rename({ workspace = area, name = tostring(id - base({ id = id })) }))
end

-- Leva a coluna para uma área nova, logo abaixo (1) ou acima (-1) da atual.
-- As áreas seguintes descem uma posição, até o primeiro número livre.
function M.coluna_para_area_nova(lado)
    return function()
        local area, ativa = hl.get_active_workspace(), hl.get_active_window()
        if not area or not area.id or area.id < 1 or not ativa then return end
        local c = coluna(ativa)
        if area.windows <= (c and #c.windows or 1) then return end -- já está sozinha
        local alvo, ultimo = lado > 0 and area.id + 1 or area.id, base(area) + 9
        local livre = alvo
        while livre <= ultimo and hl.get_workspace(livre) do livre = livre + 1 end
        if livre > ultimo then return end
        for id = livre - 1, alvo, -1 do renumerar(hl.get_workspace(id), id + 1) end
        levar_coluna(alvo)
    end
end

-- === Tamanhos e layout ===

local function altura_util()
    local m = hl.get_active_monitor()
    return m.height / m.scale - m.reserved.top - m.reserved.bottom
end

-- Largura: fração do monitor, positiva ou negativa
function M.largura(fracao)
    return function()
        if coluna(hl.get_active_window()) then
            faz(d.layout(("colresize %+.2f"):format(fracao)))
        else
            local m = hl.get_active_monitor()
            faz(d.window.resize({ x = math.floor(m.width / m.scale * fracao), y = 0, relative = true }))
        end
    end
end

function M.altura(fracao)
    return function() faz(d.window.resize({ x = 0, y = math.floor(altura_util() * fracao), relative = true })) end
end

-- Alterna a altura da janela entre 1/3, 1/2 e 2/3
function M.alternar_altura()
    local j = hl.get_active_window()
    if not j then return end
    local util = altura_util()
    local atual, proxima = j.size.y / util, 1 / 3
    for _, f in ipairs({ 1 / 3, 1 / 2, 2 / 3 }) do
        if f > atual + 0.02 then
            proxima = f
            break
        end
    end
    faz(d.window.resize({ x = 0, y = math.floor(util * proxima - j.size.y), relative = true }))
end

function M.centralizar()
    local j = hl.get_active_window()
    faz(coluna(j) and d.layout("center") or d.window.center())
end

-- Junta a coluna em abas (grupo) ou desfaz o grupo
function M.alternar_abas()
    local j = hl.get_active_window()
    if not j then return end
    if j.group then
        local membros = {}
        for i, o in ipairs(j.group.members) do membros[i] = o end
        faz(d.group.toggle())
        if coluna(j) then
            table.sort(membros, function(x, y) return coluna(x).index < coluna(y).index end)
            empilhar(membros)
        end
        faz(d.focus({ window = j }))
        return
    end
    local c = coluna(j)
    local outras = {}
    for _, o in ipairs(c and c.windows or {}) do
        if o.address ~= j.address then outras[#outras + 1] = o end
    end
    faz(d.group.toggle())
    for _, o in ipairs(outras) do
        if j.group then j.group:add(o) end
    end
    faz(d.focus({ window = j }))
end

function M.foco_flutuantes()
    local j = hl.get_active_window()
    if j then faz(d.window.cycle_next({ floating = not j.floating, tiled = j.floating })) end
end

local LAYOUTS = {
    { "scrolling", "Colunas em uma faixa que rola" },
    { "dwindle", "Cada janela divide a anterior ao meio" },
    { "master", "Janela principal com pilha ao lado" },
    { "monocle", "Uma janela por vez, em tela cheia" },
}

-- Alterna o layout só da área de trabalho atual
function M.alternar_layout()
    local area = area_atual()
    if not area then return end
    local proximo = LAYOUTS[1]
    for i, l in ipairs(LAYOUTS) do
        if l[1] == area.tiled_layout then proximo = LAYOUTS[i % #LAYOUTS + 1] end
    end
    hl.workspace_rule({ workspace = area.addressable_name, layout = proximo[1] })
    notificar("Modo: " .. proximo[1]:gsub("^%l", string.upper), proximo[2])
end

-- === Sistema ===

function M.desligar_monitores()
    -- O atraso evita que soltar as teclas religue os monitores
    hl.timer(function() faz(d.dpms({ action = "disable" })) end, { timeout = 500, type = "oneshot" })
end

-- Liga ou desliga a captura de atalhos por aplicativos (máquinas virtuais, acesso remoto)
function M.alternar_captura_de_atalhos()
    local ignorar = not hl.get_config("binds.disable_keybind_grabbing")
    hl.config({ binds = { disable_keybind_grabbing = ignorar } })
    notificar("Atalhos", ignorar and "Sempre com o Hyprland" or "Aplicativos podem capturar")
end

return M
