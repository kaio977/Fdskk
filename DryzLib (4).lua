--[[
    DryzLib  ·  UI Library  ·  v2.0.0
    Visual escuro estilo WindUI (zinc + contornos sutis) com ícones Lucide.

    ── Uso rápido ──────────────────────────────────────────────────────────
        local Lib    = loadstring(readfile("DryzLib.lua"))()
        local Window = Lib:CreateWindow({ Title = "Meu Hub", Subtitle = "v1.0", Icon = "droplets", Theme = "Dark" })
        local Tab    = Window:Tab({ Title = "Principal", Icon = "zap" })

        Tab:Section("Exemplo")
        Tab:Button({ Title = "Clique", Desc = "Descrição curta", Icon = "zap", Callback = function() print("ok") end })
        Tab:Toggle({ Title = "Ativar", Flag = "ativar", Default = false, Callback = function(v) print(v) end })
        Tab:Slider({ Title = "Valor", Flag = "valor", Min = 0, Max = 100, Default = 50, Step = 1, Suffix = "%", Callback = print })
        Tab:Dropdown({ Title = "Escolha", Values = {"A","B","C"}, Multi = false, Callback = print })
        Tab:Input({ Title = "Texto", Placeholder = "...", Callback = print })
        Tab:Keybind({ Title = "Tecla", Default = Enum.KeyCode.F, Mode = "Press", Callback = function() end })
        Tab:ColorPicker({ Title = "Cor", Default = Color3.fromRGB(255, 80, 80), Callback = print })
        Tab:Progress({ Title = "Progresso", Default = 40 })
        Window:SettingsTab()          -- aba pronta: tema, cor, escala, tecla do menu e configs
        Window:Notify({ Title = "Pronto", Content = "Carregado", Type = "success" })

    ── Novidades da v2.0 ───────────────────────────────────────────────────
        • Temas com troca ao vivo (Dark, Midnight, Violet, Rose, Ocean, Light) + cor de destaque
        • Configs salvas em arquivo (Flag em cada elemento) + Export/Import em JSON
        • Novos elementos: ColorPicker, Progress, Divider · Dropdown com busca · Slider com valor digitável
        • Pesquisa de elementos no cabeçalho · Tooltips (Tooltip = "texto") · Bloqueio (obj:SetLocked)
        • Minimizar estilo Redz: esconde a janela e deixa um botão flutuante arrastável para reabrir
        • Janela redimensionável e limitada à tela · Dropdown em painel flutuante com busca (estilo Redz)
        • Notificações empilhadas com barra de progresso, quebra de linha e clique para fechar
        • Window:Dialog (confirmações) · Keybind com modos Press / Toggle / Hold
        • Sem vazamento de conexões: re-executar o script descarrega a instância anterior

    ── Referência ──────────────────────────────────────────────────────────
        Library:CreateWindow(cfg)   Title, Subtitle, Icon, Size, MinSize, Name, ToggleKey, Theme, ShowProfile,
                                    Animations, Notifications, Resizable, Search, FloatingButton, ConfirmClose (padrão: true),
                                    ConfigFolder, OnClose
        Library:SetTheme(nome|tabela)  · :AddTheme(nome, tabela) · :GetThemes() · :AddIcons({nome = id}) · :Unload()

        Window: Tab, Separator, SettingsTab, Notify, Dialog, SelectTab, SetTitle, SetSubtitle, SetFooter,
                SetVisible, Toggle, SetToggleKey, SetScale, SetAccent, Destroy,
                SaveConfig, LoadConfig, DeleteConfig, ListConfigs, ExportConfig, ImportConfig, GetFlag, SetFlag
        Tab:    Section, Divider, Label, Paragraph, Button, Toggle, Slider, Progress, Input, Keybind,
                Dropdown, ColorPicker
        Todo elemento aceita: Title, Desc, Icon, Tooltip, Flag, Callback  e devolve um objeto com
                :SetTitle :SetDesc :SetVisible :SetLocked :Destroy (+ :Set / :Get quando tiver valor).

    Ícones: nome Lucide embutido (ver Library.Icons), "rbxassetid://ID" ou número.
]]

local cloneref = cloneref or function(x) return x end
local function getService(name)
    local ok, svc = pcall(game.GetService, game, name)
    if ok and svc then return cloneref(svc) end
    return nil
end

local Players          = getService("Players")
local TweenService     = getService("TweenService")
local UserInputService = getService("UserInputService")
local HttpService      = getService("HttpService")
local TextService      = getService("TextService")
local GuiService       = getService("GuiService")

local LocalPlayer = Players.LocalPlayer

-- Re-executar o script descarrega a instância anterior (evita conexões duplicadas)
local env = (getgenv and getgenv()) or _G
if type(env.DryzLib) == "table" and type(env.DryzLib.Unload) == "function" then
    pcall(env.DryzLib.Unload, env.DryzLib)
end

local Library = { Version = "2.0.0", Windows = {}, CurrentTheme = "Dark" }
local OUTLINE_T = 0.9

--=====================================================================
--  TEMAS
--=====================================================================
local Presets = {}
Presets.Dark = {
    Bg = "#101010", Panel = "#18181b", Element = "#1f1f23", ElementHover = "#27272c", ElementPress = "#34343a",
    Outline = "#ffffff", Text = "#f4f4f5", SubText = "#a1a1aa", Placeholder = "#7a7a7a", Track = "#3f3f46",
    Accent = "#30ff6a", Success = "#30ff6a", Danger = "#f87171", Warn = "#fbbf24", Info = "#60a5fa",
}

local function preset(over)
    local t = {}
    for k, v in pairs(Presets.Dark) do t[k] = v end
    for k, v in pairs(over) do t[k] = v end
    return t
end

Presets.Midnight = preset({
    Bg = "#0b1020", Panel = "#111830", Element = "#18213d", ElementHover = "#1f2a4d", ElementPress = "#2a375f",
    Text = "#eef2ff", SubText = "#94a3c8", Placeholder = "#6b7aa3", Track = "#2f3b63", Accent = "#60a5fa",
})
Presets.Violet = preset({
    Bg = "#100d18", Panel = "#171322", Element = "#1e192c", ElementHover = "#272139", ElementPress = "#342c4b",
    Text = "#f5f3ff", SubText = "#a79fc4", Placeholder = "#776f94", Track = "#3b3354", Accent = "#a78bfa",
})
Presets.Rose = preset({
    Bg = "#140d10", Panel = "#1c1216", Element = "#251a1f", ElementHover = "#30232a", ElementPress = "#3d2c35",
    Text = "#fff1f3", SubText = "#c3a1a9", Placeholder = "#8f6e76", Track = "#4a343c", Accent = "#fb7185",
})
Presets.Ocean = preset({
    Bg = "#0a1214", Panel = "#101c1f", Element = "#162529", ElementHover = "#1d3136", ElementPress = "#27414a",
    Text = "#ecfeff", SubText = "#8fb5bc", Placeholder = "#62868d", Track = "#2a4650", Accent = "#22d3ee",
})
Presets.Light = preset({
    Bg = "#f4f4f5", Panel = "#ffffff", Element = "#ffffff", ElementHover = "#f1f1f3", ElementPress = "#e4e4e7",
    Outline = "#000000", Text = "#18181b", SubText = "#6b6b76", Placeholder = "#9a9aa3", Track = "#d4d4d8",
    Accent = "#16a34a", Success = "#16a34a", Danger = "#dc2626", Warn = "#d97706", Info = "#2563eb",
})

local Theme = {}
Library.Theme = Theme
Library.Themes = Presets

local function toColor(v)
    if typeof(v) == "Color3" then return v end
    if type(v) == "string" then
        local ok, c = pcall(Color3.fromHex, v)
        if ok then return c end
    end
    return nil
end

local function loadTheme(src)
    for k, v in pairs(src) do
        local c = toColor(v)
        if c then Theme[k] = c end
    end
end
loadTheme(Presets.Dark)

--=====================================================================
--  REGISTRO DE TEMA (permite trocar o tema com a janela aberta)
--=====================================================================
local Reg -- registro da janela que está sendo construída

local function regFn(fn)
    fn()
    if Reg then Reg[#Reg + 1] = { fn = fn } end
end

local function reg(inst, map)
    for prop, key in pairs(map) do inst[prop] = Theme[key] end
    if Reg then Reg[#Reg + 1] = { inst = inst, map = map } end
end

local function applyReg(list)
    for _, e in ipairs(list) do
        if e.fn then
            pcall(e.fn)
        else
            for prop, key in pairs(e.map) do e.inst[prop] = Theme[key] end
        end
    end
end

--=====================================================================
--  HELPERS
--=====================================================================
--- new("Frame", { ..., Theme = { BackgroundColor3 = "Element" } }, { filhos })
local function new(class, props, children)
    local inst = Instance.new(class)
    local parent, themeMap
    for k, v in pairs(props or {}) do
        if k == "Parent" then parent = v
        elseif k == "Theme" then themeMap = v
        else inst[k] = v end
    end
    if themeMap then reg(inst, themeMap) end
    for _, c in ipairs(children or {}) do c.Parent = inst end
    if parent then inst.Parent = parent end
    return inst
end

local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end

local function stroke(transparency, key, thickness)
    return new("UIStroke", {
        Transparency = transparency or OUTLINE_T,
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Theme = { Color = key or "Outline" },
    })
end

local function pad(l, t, r, b)
    return new("UIPadding", {
        PaddingLeft = UDim.new(0, l), PaddingTop = UDim.new(0, t),
        PaddingRight = UDim.new(0, r or l), PaddingBottom = UDim.new(0, b or t),
    })
end

local function tween(inst, time, props, style, dir)
    if not time or time <= 0 then
        for k, v in pairs(props) do inst[k] = v end
        return
    end
    local tw = TweenService:Create(inst,
        TweenInfo.new(time, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end

--- label(parent, { Color = "SubText", ... })  — Color é uma chave do tema
local function label(parent, props)
    props.BackgroundTransparency = 1
    props.Parent = parent
    props.Font = props.Font or Enum.Font.GothamMedium
    props.TextSize = props.TextSize or 13
    props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
    props.Theme = { TextColor3 = props.Color or "Text" }
    props.Color = nil
    return new("TextLabel", props)
end

local function safe(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, err = xpcall(fn, debug.traceback, ...)
    if not ok then warn("[DryzLib] " .. tostring(err)) end
end

local function insetY()
    local ok, inset = pcall(function() return GuiService:GetGuiInset() end)
    return (ok and inset) and inset.Y or 0
end

local function isPointer(i)
    return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
local function isMove(i)
    return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch
end

--- Arrasto genérico. onBegin(input) · onMove(posição) · onEnd()
--  A conexão de movimento só existe enquanto o ponteiro está pressionado.
local function dragInput(handle, onBegin, onMove, onEnd)
    handle.InputBegan:Connect(function(input)
        if not isPointer(input) then return end
        if onBegin and onBegin(input) == false then return end
        local moveCon = UserInputService.InputChanged:Connect(function(mi)
            if isMove(mi) and onMove then onMove(mi.Position) end
        end)
        local endCon
        endCon = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                moveCon:Disconnect()
                endCon:Disconnect()
                if onEnd then onEnd() end
            end
        end)
    end)
end

local function decimals(n)
    local frac = tostring(n):match("%.(%d+)")
    return frac and #frac or 0
end

--=====================================================================
--  ÍCONES (Lucide, asset IDs embutidos)
--=====================================================================
Library.Icons = {
    ["droplets"] = "rbxassetid://140111846025180",
    ["x"] = "rbxassetid://110786993356448",
    ["minus"] = "rbxassetid://118026365011536",
    ["plus"] = "rbxassetid://111774323017047",
    ["users"] = "rbxassetid://115398113982385",
    ["user"] = "rbxassetid://81589895647169",
    ["user-x"] = "rbxassetid://139748155894754",
    ["zap"] = "rbxassetid://130551565616516",
    ["settings"] = "rbxassetid://80758916183665",
    ["search"] = "rbxassetid://121018724060431",
    ["check"] = "rbxassetid://93898873302694",
    ["circle-check"] = "rbxassetid://85262178816537",
    ["circle-alert"] = "rbxassetid://83898160590116",
    ["triangle-alert"] = "rbxassetid://125920361880643",
    ["info"] = "rbxassetid://124560466474914",
    ["crosshair"] = "rbxassetid://134242818164054",
    ["power"] = "rbxassetid://96479131758775",
    ["skull"] = "rbxassetid://137726256442333",
    ["flame"] = "rbxassetid://98218034436456",
    ["bomb"] = "rbxassetid://139223800924636",
    ["snowflake"] = "rbxassetid://101235206534566",
    ["activity"] = "rbxassetid://94212016861936",
    ["arrow-down-to-line"] = "rbxassetid://87050478931254",
    ["log-out"] = "rbxassetid://84895399304975",
    ["lock"] = "rbxassetid://134724289526879",
    ["lock-open"] = "rbxassetid://93597915325122",
    ["sun"] = "rbxassetid://110150589884127",
    ["moon"] = "rbxassetid://83380517901735",
    ["image"] = "rbxassetid://112751259236831",
    ["terminal"] = "rbxassetid://106783148545356",
    ["ghost"] = "rbxassetid://113822048130017",
    ["trophy"] = "rbxassetid://131545003268773",
    ["door-open"] = "rbxassetid://91306356501736",
    ["shield-check"] = "rbxassetid://87354736164608",
    ["shield"] = "rbxassetid://110987169760162",
    ["bell"] = "rbxassetid://97392696311902",
    ["sparkles"] = "rbxassetid://138635884129147",
    ["house"] = "rbxassetid://98755624629571",
    ["eye"] = "rbxassetid://100033680381365",
    ["eye-off"] = "rbxassetid://135928786788378",
    ["star"] = "rbxassetid://136141469398409",
    ["heart"] = "rbxassetid://116559368303288",
    ["copy"] = "rbxassetid://78979572434545",
    ["trash-2"] = "rbxassetid://109843431391323",
    ["play"] = "rbxassetid://135609604299893",
    ["pause"] = "rbxassetid://74873705394436",
    ["refresh-cw"] = "rbxassetid://138133190015277",
    ["chevron-down"] = "rbxassetid://134243273101015",
    ["chevron-up"] = "rbxassetid://122444883127455",
    ["chevron-right"] = "rbxassetid://92473583511724",
    ["chevron-left"] = "rbxassetid://73780377692148",
    ["mouse-pointer"] = "rbxassetid://72322454962935",
    ["keyboard"] = "rbxassetid://121474456068237",
    ["palette"] = "rbxassetid://86350350950064",
    ["globe"] = "rbxassetid://114238209622913",
    ["wifi"] = "rbxassetid://104669375183960",
    ["crown"] = "rbxassetid://127843403295538",
    ["code"] = "rbxassetid://107380207681249",
    ["bug"] = "rbxassetid://83626408925438",
    ["wrench"] = "rbxassetid://112148279212860",
    ["sliders-horizontal"] = "rbxassetid://85538382643347",
    ["list"] = "rbxassetid://113179976918783",
    ["layout-dashboard"] = "rbxassetid://139929981863901",
    ["move"] = "rbxassetid://116138709011735",
    ["rocket"] = "rbxassetid://87412317685854",
    ["target"] = "rbxassetid://87563802520297",
    ["save"] = "rbxassetid://126116963775616",
    ["folder"] = "rbxassetid://80846616596607",
    ["download"] = "rbxassetid://134814648082393",
    ["upload"] = "rbxassetid://138212042425501",
    ["map-pin"] = "rbxassetid://84279202219901",
    ["music"] = "rbxassetid://113343203848535",
    ["camera"] = "rbxassetid://79950339943067",
    ["message-circle"] = "rbxassetid://127255077587058",
    ["swords"] = "rbxassetid://81872698913435",
    ["gamepad-2"] = "rbxassetid://92483947987410",
    ["wand-sparkles"] = "rbxassetid://82546429942392",
    ["flag"] = "rbxassetid://78183383236196",
    ["key"] = "rbxassetid://96510194465420",
    ["lock-keyhole"] = "rbxassetid://78672912777756",
    ["link"] = "rbxassetid://131607023382430",
    ["clock"] = "rbxassetid://121808839832144",
    ["layers"] = "rbxassetid://81973586053257",
    ["cpu"] = "rbxassetid://77549309870247",
    ["server"] = "rbxassetid://92188766517878",
    ["database"] = "rbxassetid://126791525623846",
    ["file-text"] = "rbxassetid://90496405707281",
    ["clipboard"] = "rbxassetid://89601995828423",
    ["menu"] = "rbxassetid://77021539815611",
    ["ellipsis"] = "rbxassetid://140019550645825",
    ["circle-user"] = "rbxassetid://136220511671311",
    ["bot"] = "rbxassetid://80451686744860",
    ["box"] = "rbxassetid://101768155599700",
    ["package"] = "rbxassetid://97261141732706",
    ["sword"] = "rbxassetid://124448418211665",
}

local Glyphs = {
    ["users"] = "◉", ["zap"] = "⚡", ["settings"] = "⚙", ["search"] = "⌕",
    ["x"] = "✕", ["minus"] = "–", ["check"] = "✓", ["plus"] = "+",
    ["circle-check"] = "✓", ["circle-alert"] = "!", ["triangle-alert"] = "!",
    ["info"] = "i", ["chevron-down"] = "⌄", ["chevron-right"] = "›",
}

local function resolveIconId(name)
    if type(name) == "number" then return "rbxassetid://" .. name end
    if type(name) ~= "string" then return nil end
    if name:find("^rbxassetid://") or name:find("^rbxasset://") then return name end
    return Library.Icons[name]
end

function Library:AddIcons(tbl)
    for k, v in pairs(tbl) do self.Icons[k] = v end
end
function Library:GetIcon(name) return resolveIconId(name) end

--- makeIcon(pai, nome, tamanho, corDoTema|Color3, { Position, AnchorPoint, LayoutOrder })
local function makeIcon(parent, name, size, color, props)
    props = props or {}
    local frame = new("Frame", {
        Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1,
        Position = props.Position, AnchorPoint = props.AnchorPoint,
        LayoutOrder = props.LayoutOrder or 0, Parent = parent,
    })
    local img = new("ImageLabel", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = frame,
    })
    local glyph = new("TextLabel", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
        TextSize = math.floor(size * 0.9), Font = Enum.Font.GothamBold, Visible = false, Parent = frame,
    })
    local cur = color or "Text"
    local obj = { Frame = frame, Image = img, Glyph = glyph }

    local function paint()
        local c = cur
        if type(c) == "string" then c = Theme[c] or Theme.Text end
        img.ImageColor3 = c
        glyph.TextColor3 = c
    end
    function obj:SetColor(c) cur = c or cur; paint() end
    function obj:SetIcon(n)
        local id = resolveIconId(n)
        if id then
            img.Image = id; img.Visible = true; glyph.Visible = false
        elseif n ~= nil and n ~= "" then
            glyph.Text = Glyphs[n] or "•"; glyph.Visible = true; img.Visible = false
        else
            img.Visible = false; glyph.Visible = false
        end
    end
    obj:SetIcon(name)
    regFn(paint)
    return obj
end

--=====================================================================
--  API DE TEMA
--=====================================================================
--- Library:SetTheme("Midnight")  ou  Library:SetTheme({ Accent = "#ff5577" })  (tabelas são mescladas)
function Library:SetTheme(src)
    local data
    if type(src) == "string" then data = Presets[src] elseif type(src) == "table" then data = src end
    if not data then
        warn("[DryzLib] tema inválido: " .. tostring(src))
        return false
    end
    loadTheme(data)
    if type(src) == "string" then self.CurrentTheme = src end
    for _, w in ipairs(self.Windows) do applyReg(w._reg) end
    return true
end

function Library:AddTheme(name, data) Presets[name] = preset(data) end

function Library:GetThemes()
    local names = {}
    for k in pairs(Presets) do names[#names + 1] = k end
    table.sort(names)
    return names
end

function Library:Unload()
    for i = #self.Windows, 1, -1 do
        local w = self.Windows[i]
        pcall(function() w:Destroy(true) end)
    end
    self.Windows = {}
    self.Unloaded = true
end

--=====================================================================
--  JANELA
--=====================================================================
function Library:CreateWindow(cfg)
    cfg = cfg or {}
    local Window = {
        Flags = {}, Tabs = {}, _conns = {}, _reg = {}, _setters = {}, _toasts = {},
        _visible = true, _listening = 0, _userScale = 1, _sideOrder = 0,
    }
    Reg = Window._reg
    local function bind() Reg = Window._reg end
    Window._bind = bind

    if cfg.Theme then Library:SetTheme(cfg.Theme) end

    local function connect(signal, fn)
        local c = signal:Connect(fn)
        Window._conns[#Window._conns + 1] = c
        return c
    end
    Window._connect = connect

    local function num(v, d) return type(v) == "number" and v or d end
    local width  = num(cfg.Size and cfg.Size.X, 640)
    local height = num(cfg.Size and cfg.Size.Y, 420)
    local minW   = num(cfg.MinSize and cfg.MinSize.X, 500)
    local minH   = num(cfg.MinSize and cfg.MinSize.Y, 320)
    local HEADER = 52
    local guiName = cfg.Name or "DryzLibUI"
    local toggleKey = cfg.ToggleKey or Enum.KeyCode.RightShift
    local showProfile = cfg.ShowProfile ~= false
    local animations = cfg.Animations ~= false
    local notifications = cfg.Notifications ~= false
    local resizable = cfg.Resizable ~= false
    local searchable = cfg.Search ~= false
    local confirmClose = cfg.ConfirmClose ~= false

    local function getParent()
        local ok, h = pcall(function() return gethui and gethui() end)
        if ok and h then return h end
        return LocalPlayer:WaitForChild("PlayerGui")
    end
    local parentGui = getParent()
    local old = parentGui:FindFirstChild(guiName)
    if old then old:Destroy() end

    local gui = new("ScreenGui", {
        Name = guiName, ResetOnSpawn = false, IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = num(cfg.DisplayOrder, 100),
    })
    pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
    gui.Parent = parentGui
    Window.Gui = gui

    local main = new("Frame", {
        Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(width, height), BackgroundTransparency = 0.04,
        BorderSizePixel = 0, ClipsDescendants = true,
        Theme = { BackgroundColor3 = "Bg" }, Parent = gui,
    }, { corner(16), stroke(0.88) })
    Window.Main = main

    local uiScale = new("UIScale", { Parent = main })
    local function baseScale()
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
        local fit = math.clamp(math.min(vp.X / (width + 60), vp.Y / (height + 60)), 0.5, 1)
        return fit * Window._userScale
    end
    uiScale.Scale = baseScale()

    do -- reajusta a escala quando a tela muda
        local camConn
        local function hookCamera()
            if camConn then camConn:Disconnect() end
            local cam = workspace.CurrentCamera
            if cam then
                camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
                    if Window._visible then uiScale.Scale = baseScale() end
                end)
                Window._conns[#Window._conns + 1] = camConn
            end
        end
        hookCamera()
        connect(workspace:GetPropertyChangedSignal("CurrentCamera"), hookCamera)
    end

    ---------------------------------------------------------------- header
    local header = new("Frame", {
        Size = UDim2.new(1, 0, 0, HEADER), BackgroundTransparency = 1, Parent = main,
    })
    new("Frame", {
        Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1),
        BackgroundTransparency = OUTLINE_T, BorderSizePixel = 0,
        Theme = { BackgroundColor3 = "Outline" }, Parent = header,
    })
    local logoBox = new("Frame", {
        Position = UDim2.new(0, 16, 0.5, -16), Size = UDim2.fromOffset(32, 32),
        Theme = { BackgroundColor3 = "Element" }, Parent = header,
    }, { corner(9), stroke(OUTLINE_T) })
    makeIcon(logoBox, cfg.Icon or "droplets", 18, "Text", { Position = UDim2.new(0.5, -9, 0.5, -9) })

    local titleLabel = label(header, {
        Position = UDim2.new(0, 58, 0, 9), Size = UDim2.new(1, -330, 0, 18),
        Text = cfg.Title or "Window", TextSize = 15, Font = Enum.Font.GothamBold,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local subtitleLabel = label(header, {
        Position = UDim2.new(0, 58, 0, 28), Size = UDim2.new(1, -330, 0, 14),
        Text = cfg.Subtitle or "", Color = "SubText", TextSize = 11, Font = Enum.Font.Gotham,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    function Window:SetTitle(t) titleLabel.Text = tostring(t) end
    function Window:SetSubtitle(t) subtitleLabel.Text = tostring(t) end

    local function headerButton(iconName, xOffset, hoverKey)
        local b = new("TextButton", {
            Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, xOffset, 0.5, -15),
            BackgroundTransparency = 1, AutoButtonColor = false, Text = "",
            Theme = { BackgroundColor3 = "Outline" }, Parent = header,
        }, { corner(8) })
        local ic = makeIcon(b, iconName, 16, "SubText", { Position = UDim2.new(0.5, -8, 0.5, -8) })
        b.MouseEnter:Connect(function()
            tween(b, 0.15, { BackgroundTransparency = 0.92 }); ic:SetColor(hoverKey or "Text")
        end)
        b.MouseLeave:Connect(function()
            tween(b, 0.15, { BackgroundTransparency = 1 }); ic:SetColor("SubText")
        end)
        return b, ic
    end
    local closeBtn = headerButton("x", -42, "Danger")
    local minBtn, minIcon = headerButton("minus", -76)

    -- pesquisa de elementos
    local searchBox, searchIcon
    if searchable then
        searchBox = new("TextBox", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -88, 0.5, 0),
            Size = UDim2.fromOffset(150, 28), Font = Enum.Font.Gotham, TextSize = 12, Text = "",
            PlaceholderText = "Pesquisar...", ClearTextOnFocus = false,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
            Theme = { BackgroundColor3 = "Element", TextColor3 = "Text", PlaceholderColor3 = "Placeholder" },
            Parent = header,
        }, { corner(8), stroke(OUTLINE_T), pad(28, 0, 8, 0) })
        searchIcon = makeIcon(header, "search", 14, "SubText", { Position = UDim2.new(1, -229, 0.5, -7) })
    end
    local function layoutHeader()
        if searchBox then
            searchBox.Visible = width >= 520
            searchIcon.Frame.Visible = searchBox.Visible
        end
    end
    layoutHeader()

    do -- arrastar a janela (limitada à tela)
        local startMouse, startPos
        dragInput(header,
            function(input) startMouse, startPos = input.Position, main.Position end,
            function(pos)
                local s = uiScale.Scale
                local vp = gui.AbsoluteSize
                local lx, ly = (vp.X / 2 - 80) / s, (vp.Y / 2 - 30) / s
                local dx, dy = (pos.X - startMouse.X) / s, (pos.Y - startMouse.Y) / s
                main.Position = UDim2.new(
                    startPos.X.Scale, math.clamp(startPos.X.Offset + dx, -lx, lx),
                    startPos.Y.Scale, math.clamp(startPos.Y.Offset + dy, -ly, ly))
            end)
    end

    ---------------------------------------------------------------- corpo
    local body = new("Frame", {
        Position = UDim2.new(0, 0, 0, HEADER), Size = UDim2.new(1, 0, 1, -HEADER),
        BackgroundTransparency = 1, Parent = main,
    })
    local sidebar = new("Frame", {
        Position = UDim2.new(0, 10, 0, 10), Size = UDim2.new(0, 150, 1, -40),
        BackgroundTransparency = 1, Parent = body,
    })
    local tabList = new("ScrollingFrame", {
        Size = UDim2.new(1, 0, 1, showProfile and -54 or 0),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = sidebar,
    }, { new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })
    local pages = new("Frame", {
        Position = UDim2.new(0, 170, 0, 10), Size = UDim2.new(1, -180, 1, -40),
        BackgroundTransparency = 1, Parent = body,
    })

    -- rodapé
    local footer = new("Frame", {
        Position = UDim2.new(0, 14, 1, -26), Size = UDim2.new(1, -50, 0, 18),
        BackgroundTransparency = 1, Parent = body,
    })
    local footerLeft = label(footer, {
        Size = UDim2.new(0.6, 0, 1, 0), Text = "", Color = "SubText", TextSize = 11,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local footerRight = label(footer, {
        Position = UDim2.fromScale(0.6, 0), Size = UDim2.fromScale(0.4, 1), Text = "DryzLib v" .. Library.Version,
        Color = "SubText", TextSize = 11, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Right,
        TextTransparency = 0.4,
    })
    function Window:SetFooter(left, right)
        if left ~= nil then footerLeft.Text = tostring(left) end
        if right ~= nil then footerRight.Text = tostring(right) end
    end

    if showProfile then
        local profile = new("Frame", {
            AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, 46), Theme = { BackgroundColor3 = "Element" }, Parent = sidebar,
        }, { corner(12), stroke(OUTLINE_T) })
        local av = new("ImageLabel", {
            Position = UDim2.new(0, 7, 0.5, -16), Size = UDim2.fromOffset(32, 32),
            Theme = { BackgroundColor3 = "Bg" }, Parent = profile,
        }, { corner(16) })
        task.spawn(function()
            local ok, img = pcall(Players.GetUserThumbnailAsync, Players, LocalPlayer.UserId,
                Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
            if ok and av.Parent then av.Image = img end
        end)
        label(profile, {
            Position = UDim2.new(0, 46, 0, 7), Size = UDim2.new(1, -52, 0, 16),
            Text = LocalPlayer.DisplayName, TextSize = 12, Font = Enum.Font.GothamBold,
            TextTruncate = Enum.TextTruncate.AtEnd,
        })
        label(profile, {
            Position = UDim2.new(0, 46, 0, 24), Size = UDim2.new(1, -52, 0, 14),
            Text = "@" .. LocalPlayer.Name, Color = "SubText", TextSize = 10, Font = Enum.Font.Gotham,
            TextTruncate = Enum.TextTruncate.AtEnd,
        })
    end

    -- alça de redimensionar
    local grip
    if resizable then
        grip = new("TextButton", {
            AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -3, 1, -3), Size = UDim2.fromOffset(18, 18),
            BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 30, Parent = main,
        })
        for _, p in ipairs({ { 13, 13 }, { 13, 7 }, { 7, 13 } }) do
            new("Frame", {
                Position = UDim2.fromOffset(p[1], p[2]), Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 0.55,
                Theme = { BackgroundColor3 = "SubText" }, Parent = grip,
            }, { corner(1) })
        end
        local sw, sh, sm, sp
        dragInput(grip,
            function(input) sw, sh, sm, sp = width, height, input.Position, main.Position end,
            function(pos)
                local s = uiScale.Scale
                local cam = workspace.CurrentCamera
                local vp = cam and cam.ViewportSize or Vector2.new(1920, 1080)
                local nw = math.clamp(sw + (pos.X - sm.X) / s, minW, math.max(minW, vp.X / s - 20))
                local nh = math.clamp(sh + (pos.Y - sm.Y) / s, minH, math.max(minH, vp.Y / s - 20))
                width, height = nw, nh
                main.Size = UDim2.fromOffset(nw, nh)
                -- mantém o canto superior esquerdo parado (a janela é ancorada no centro)
                main.Position = UDim2.new(sp.X.Scale, sp.X.Offset + (nw - sw) / 2, sp.Y.Scale, sp.Y.Offset + (nh - sh) / 2)
                layoutHeader()
            end)
    end

    ---------------------------------------------------------------- tooltip
    local tip = new("Frame", {
        Name = "Tooltip", Visible = false, AutomaticSize = Enum.AutomaticSize.XY,
        Size = UDim2.fromOffset(0, 0), ZIndex = 100,
        Theme = { BackgroundColor3 = "Panel" }, Parent = gui,
    }, { corner(8), stroke(0.8), pad(9, 6) })
    local tipLabel = label(tip, {
        AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), Text = "",
        TextSize = 12, Font = Enum.Font.Gotham, TextWrapped = true,
    })
    new("UISizeConstraint", { MaxSize = Vector2.new(240, 600), Parent = tipLabel })

    local tipToken = 0
    local function placeTip()
        local m = UserInputService:GetMouseLocation()
        local vp = gui.AbsoluteSize
        local x, y = m.X + 14, m.Y + 18
        if x + tip.AbsoluteSize.X > vp.X - 8 then x = m.X - tip.AbsoluteSize.X - 10 end
        if y + tip.AbsoluteSize.Y > vp.Y - 8 then y = m.Y - tip.AbsoluteSize.Y - 10 end
        tip.Position = UDim2.fromOffset(x, y)
    end
    connect(UserInputService.InputChanged, function(i)
        if tip.Visible and i.UserInputType == Enum.UserInputType.MouseMovement then placeTip() end
    end)
    function Window._tooltip(inst, text)
        if type(text) ~= "string" or text == "" then return end
        inst.MouseEnter:Connect(function()
            tipToken = tipToken + 1
            local mine = tipToken
            task.delay(0.45, function()
                if mine == tipToken and not Window._destroyed and Window._visible then
                    tipLabel.Text = text
                    tip.Visible = true
                    placeTip()
                end
            end)
        end)
        inst.MouseLeave:Connect(function()
            tipToken = tipToken + 1
            tip.Visible = false
        end)
    end

    ---------------------------------------------------------------- notificações
    local toastHolder = new("Frame", {
        AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16),
        Size = UDim2.fromOffset(300, 520), BackgroundTransparency = 1, Parent = gui,
    }, {
        new("UIListLayout", {
            Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Bottom,
            HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder,
        }),
    })
    local ToastStyle = {
        error   = { "Danger",  "circle-alert" },
        success = { "Success", "circle-check" },
        warn    = { "Warn",    "triangle-alert" },
        info    = { "Info",    "info" },
    }
    local toastSeq = 0

    --- Window:Notify("texto", "success")  ou  Window:Notify({ Title, Content, Type, Duration, Icon })
    --  Duration = 0 → fica até ser clicada. Retorna { Dismiss = function }.
    function Window:Notify(a, b)
        if not notifications or Window._destroyed then return end
        bind()
        local n = type(a) == "table" and a or { Content = a, Type = b }
        local style = ToastStyle[n.Type or "info"] or ToastStyle.info
        local hasTitle = n.Title ~= nil and n.Title ~= ""
        local content = tostring(n.Content or "")
        local W, textW = 300, 300 - 56
        local csize = hasTitle and 12 or 13
        local cfont = hasTitle and Enum.Font.Gotham or Enum.Font.GothamMedium
        local contentH = 0
        if content ~= "" then
            contentH = TextService:GetTextSize(content, csize, cfont, Vector2.new(textW, 10000)).Y
        end
        local height = math.max(46, 24 + (hasTitle and 16 or 0) + ((hasTitle and contentH > 0) and 4 or 0) + contentH)

        toastSeq = toastSeq + 1
        local wrapper = new("Frame", {
            Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1,
            LayoutOrder = toastSeq, Parent = toastHolder,
        })
        local toastStroke = stroke(1)
        local toast = new("CanvasGroup", {
            Position = UDim2.new(1, 40, 0, 0), Size = UDim2.fromScale(1, 1), GroupTransparency = 1,
            Theme = { BackgroundColor3 = "Panel" }, Parent = wrapper,
        }, { corner(12), toastStroke })
        makeIcon(toast, n.Icon or style[2], 18, style[1], { Position = UDim2.new(0, 14, 0, 14) })
        local y = 12
        if hasTitle then
            label(toast, {
                Position = UDim2.new(0, 42, 0, y), Size = UDim2.new(1, -52, 0, 16), Text = tostring(n.Title),
                Font = Enum.Font.GothamBold, TextTruncate = Enum.TextTruncate.AtEnd,
            })
            y = y + 20
        end
        if content ~= "" then
            label(toast, {
                Position = UDim2.new(0, 42, 0, hasTitle and y or 0), Size = UDim2.new(1, -52, 0, hasTitle and contentH or height),
                Text = content, TextSize = csize, Font = cfont, TextWrapped = true,
                Color = hasTitle and "SubText" or "Text",
                TextYAlignment = hasTitle and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
            })
        end
        local dur = n.Duration == nil and 3.2 or n.Duration
        if dur > 0 then
            local bar = new("Frame", {
                Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2), BackgroundTransparency = 0.35,
                BorderSizePixel = 0, Theme = { BackgroundColor3 = style[1] }, Parent = toast,
            })
            tween(bar, dur, { Size = UDim2.new(0, 0, 0, 2) }, Enum.EasingStyle.Linear)
        end

        local handle = {}
        local dead = false
        local function dismiss()
            if dead then return end
            dead = true
            for i, h in ipairs(Window._toasts) do
                if h == handle then table.remove(Window._toasts, i) break end
            end
            if not wrapper.Parent then return end
            tween(toast, 0.25, { Position = UDim2.new(1, 40, 0, 0), GroupTransparency = 1 })
            tween(toastStroke, 0.2, { Transparency = 1 })
            task.wait(0.22)
            if not wrapper.Parent then return end
            tween(wrapper, 0.2, { Size = UDim2.new(1, 0, 0, 0) })
            task.wait(0.2)
            if wrapper.Parent then wrapper:Destroy() end
        end
        handle.Dismiss = dismiss
        Window._toasts[#Window._toasts + 1] = handle

        local click = new("TextButton", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5, Parent = toast,
        })
        click.MouseButton1Click:Connect(dismiss)

        tween(toast, animations and 0.3 or 0, { Position = UDim2.new(0, 0, 0, 0), GroupTransparency = 0 })
        tween(toastStroke, 0.3, { Transparency = 0.85 })
        if dur > 0 then task.delay(dur, dismiss) end
        while #Window._toasts > 5 do
            local oldest = table.remove(Window._toasts, 1)
            task.spawn(oldest.Dismiss)
        end
        return handle
    end

    function Window:ClearNotifications()
        for i = #Window._toasts, 1, -1 do
            local h = Window._toasts[i]
            task.spawn(h.Dismiss)
        end
    end

    ---------------------------------------------------------------- diálogo modal
    -- Painéis em CanvasGroup: a UIStroke do próprio CanvasGroup NÃO acompanha o GroupTransparency,
    -- então ela é animada manualmente junto (senão a borda "vaza" durante o fade).
    local function popIn(group, st, sc)
        tween(group, 0.2, { GroupTransparency = 0 })
        tween(st, 0.2, { Transparency = 0.85 })
        tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
    end
    local function popOut(group, st, sc)
        tween(group, 0.15, { GroupTransparency = 1 })
        tween(st, 0.15, { Transparency = 1 })
        tween(sc, 0.15, { Scale = 0.94 })
    end

    --- Window:Dialog({ Title, Content, Dismissable, Buttons = { { Title, Style = "primary"|"danger", Callback } } })
    function Window:Dialog(d)
        bind()
        d = d or {}
        local overlay = new("TextButton", {
            Name = "Dialog", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 1, AutoButtonColor = false, Text = "", ZIndex = 50, Parent = main,
        }, { corner(16) })
        local boxStroke = stroke(1)
        local box = new("CanvasGroup", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(310, 0), AutomaticSize = Enum.AutomaticSize.Y, Active = true,
            GroupTransparency = 1, Theme = { BackgroundColor3 = "Panel" }, Parent = overlay,
        }, { corner(14), boxStroke, pad(18, 16), new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }) })
        local sc = new("UIScale", { Scale = 0.92, Parent = box })

        label(box, {
            Size = UDim2.new(1, 0, 0, 18), Text = tostring(d.Title or "Aviso"), TextSize = 15,
            Font = Enum.Font.GothamBold, LayoutOrder = 1,
        })
        if d.Content and d.Content ~= "" then
            label(box, {
                Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = tostring(d.Content),
                Color = "SubText", TextSize = 12, Font = Enum.Font.Gotham, TextWrapped = true,
                TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2,
            })
        end
        local btnRow = new("Frame", {
            Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, LayoutOrder = 3, Parent = box,
        }, {
            new("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
                HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder,
            }),
        })

        local closed = false
        local function close()
            if closed then return end
            closed = true
            popOut(box, boxStroke, sc)
            tween(overlay, 0.15, { BackgroundTransparency = 1 })
            task.delay(0.17, function() overlay:Destroy() end)
        end

        for i, b in ipairs(d.Buttons or { { Title = "OK", Style = "primary" } }) do
            local style = b.Style
            local bg = (style == "primary" and "Accent") or (style == "danger" and "Danger") or "Element"
            local btn = new("TextButton", {
                Size = UDim2.new(0, 92, 1, 0), AutoButtonColor = false, Text = "", LayoutOrder = i,
                Theme = { BackgroundColor3 = bg }, Parent = btnRow,
            }, { corner(8), (not style) and stroke(OUTLINE_T) or nil })
            label(btn, {
                Size = UDim2.fromScale(1, 1), Text = tostring(b.Title or "OK"), TextSize = 12, Font = Enum.Font.GothamBold,
                TextXAlignment = Enum.TextXAlignment.Center, Color = style and "Bg" or "Text",
            })
            btn.MouseEnter:Connect(function() tween(btn, 0.12, { BackgroundTransparency = style and 0.12 or 0.3 }) end)
            btn.MouseLeave:Connect(function() tween(btn, 0.12, { BackgroundTransparency = 0 }) end)
            btn.MouseButton1Click:Connect(function()
                close()
                safe(b.Callback)
            end)
        end
        overlay.MouseButton1Click:Connect(function() if d.Dismissable ~= false then close() end end)

        tween(overlay, 0.2, { BackgroundTransparency = 0.45 })
        popIn(box, boxStroke, sc)
        return { Close = close }
    end

    ---------------------------------------------------------------- pesquisa
    local activeTab
    local function applySearch()
        if not activeTab then return end
        local q = searchBox and searchBox.Text:lower() or ""
        for _, it in ipairs(activeTab._items) do
            local show = true
            if q ~= "" then show = (not it.deco) and it.text:find(q, 1, true) ~= nil end
            it.row.Visible = show and not it.hidden
        end
    end
    if searchBox then connect(searchBox:GetPropertyChangedSignal("Text"), applySearch) end
    Window._applySearch = applySearch

    ---------------------------------------------------------------- abas
    local function paintTab(t, animate)
        local on = (activeTab == t)
        local tm = animate and 0.18 or 0
        t.Page.Visible = on
        tween(t._btn, tm, { BackgroundTransparency = on and 0.92 or 1 })
        tween(t._bar, tm, { BackgroundTransparency = on and 0 or 1 })
        t._label.TextColor3 = on and Theme.Text or Theme.SubText
        t._icon:SetColor(on and "Text" or "SubText")
    end

    function Window:SelectTab(tab)
        if type(tab) == "number" then
            tab = Window.Tabs[tab]
        elseif type(tab) == "string" then
            for _, t in ipairs(Window.Tabs) do
                if t.Title == tab then tab = t; break end
            end
        end
        if type(tab) ~= "table" then return end
        activeTab = tab
        for _, t in ipairs(Window.Tabs) do paintTab(t, true) end
        applySearch()
    end

    --- Separador/rótulo na barra lateral entre abas
    function Window:Separator(text)
        bind()
        Window._sideOrder = Window._sideOrder + 1
        local l = label(tabList, {
            Size = UDim2.new(1, 0, 0, text and 24 or 10), Text = text and tostring(text):upper() or "",
            Color = "SubText", TextSize = 10, TextTransparency = 0.25, LayoutOrder = Window._sideOrder,
            TextYAlignment = Enum.TextYAlignment.Bottom,
        })
        new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingBottom = UDim.new(0, 4), Parent = l })
        return l
    end

    function Window:Tab(tcfg)
        if type(tcfg) == "string" then tcfg = { Title = tcfg } end
        tcfg = tcfg or {}
        bind()
        local Tab = { Window = Window, Title = tcfg.Title or "Tab", _order = 0, _items = {} }
        Window._sideOrder = Window._sideOrder + 1

        local btn = new("TextButton", {
            Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, AutoButtonColor = false, Text = "",
            LayoutOrder = Window._sideOrder, Theme = { BackgroundColor3 = "Outline" }, Parent = tabList,
        }, { corner(10) })
        local bar = new("Frame", {
            AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(3, 16),
            BackgroundTransparency = 1, BorderSizePixel = 0, Theme = { BackgroundColor3 = "Accent" }, Parent = btn,
        }, { corner(2) })
        local ic = makeIcon(btn, tcfg.Icon, 16, "SubText", { Position = UDim2.new(0, 14, 0.5, -8) })
        local lbl = label(btn, {
            Position = UDim2.new(0, tcfg.Icon and 40 or 16, 0, 0), Size = UDim2.new(1, -44, 1, 0),
            Text = Tab.Title, Color = "SubText", TextTruncate = Enum.TextTruncate.AtEnd,
        })
        btn.MouseEnter:Connect(function()
            if activeTab ~= Tab then tween(btn, 0.15, { BackgroundTransparency = 0.96 }) end
        end)
        btn.MouseLeave:Connect(function()
            if activeTab ~= Tab then tween(btn, 0.15, { BackgroundTransparency = 1 }) end
        end)
        btn.MouseButton1Click:Connect(function() Window:SelectTab(Tab) end)

        local page = new("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
            ScrollBarThickness = 3, ScrollBarImageTransparency = 0.5,
            AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
            Visible = false, Theme = { ScrollBarImageColor3 = "SubText" }, Parent = pages,
        }, {
            new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
            pad(1, 1, 7, 8),
        })

        Tab.Page, Tab._btn, Tab._bar, Tab._label, Tab._icon = page, btn, bar, lbl, ic
        Window.Tabs[#Window.Tabs + 1] = Tab
        if #Window.Tabs == 1 then Window:SelectTab(Tab) else paintTab(Tab, false) end
        regFn(function() paintTab(Tab, false) end)

        function Tab:Select() Window:SelectTab(Tab) end

        ------------------------------------------------------------ base de elementos
        local function nextOrder()
            Tab._order = Tab._order + 1
            return Tab._order
        end

        local function makeRow(h)
            return new("Frame", {
                Size = UDim2.new(1, 0, 0, h), LayoutOrder = nextOrder(),
                Theme = { BackgroundColor3 = "Element" }, Parent = page,
            }, { corner(12), stroke(OUTLINE_T) })
        end

        local function register(row, title, desc, deco)
            local item = { row = row, title = title or "", desc = desc or "", deco = deco, hidden = false }
            item.text = (item.title .. " " .. item.desc):lower()
            Tab._items[#Tab._items + 1] = item
            return item
        end

        -- título + descrição (uma linha cada; o texto completo aparece no Tooltip)
        local function rowText(row, ecfg, left, right, hasDesc)
            local title = label(row, {
                Position = UDim2.new(0, left, 0, hasDesc and 10 or 0),
                Size = UDim2.new(1, -(left + right), 0, hasDesc and 16 or 42),
                Text = tostring(ecfg.Title or ""), Color = ecfg.Danger and "Danger" or "Text",
                Font = hasDesc and Enum.Font.GothamBold or Enum.Font.GothamMedium,
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            local desc
            if hasDesc then
                desc = label(row, {
                    Position = UDim2.new(0, left, 0, 28), Size = UDim2.new(1, -(left + right), 0, 14),
                    Text = tostring(ecfg.Desc), Color = "SubText", TextSize = 11, Font = Enum.Font.Gotham,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                })
            end
            return title, desc
        end

        -- linha padrão: ícone + título/descrição; rightPad reserva espaço para o controle da direita
        local function buildRow(ecfg, rightPad)
            local hasDesc = ecfg.Desc ~= nil and ecfg.Desc ~= ""
            local row = makeRow(hasDesc and 56 or 42)
            local icon
            if ecfg.Icon then
                icon = makeIcon(row, ecfg.Icon, 16, ecfg.Danger and "Danger" or "SubText", { Position = UDim2.new(0, 14, 0.5, -8) })
            end
            local title, desc = rowText(row, ecfg, ecfg.Icon and 44 or 14, rightPad, hasDesc)
            local item = register(row, ecfg.Title, ecfg.Desc)
            return row, title, desc, item, icon
        end

        local function baseObject(ecfg, row, title, desc, item, cons)
            local obj = { Row = row }
            local function retext() item.text = (item.title .. " " .. item.desc):lower() end
            function obj:SetTitle(t) t = tostring(t); title.Text = t; item.title = t; retext() end
            function obj:SetDesc(t)
                if desc then desc.Text = tostring(t); item.desc = tostring(t); retext() end
            end
            function obj:SetVisible(v) item.hidden = not v; row.Visible = v; applySearch() end
            local lock
            function obj:SetLocked(v)
                if v and not lock then
                    lock = new("Frame", {
                        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.45, ZIndex = 30, Active = true,
                        Theme = { BackgroundColor3 = "Bg" }, Parent = row,
                    }, { corner(12) })
                elseif not v and lock then
                    lock:Destroy(); lock = nil
                end
            end
            function obj:Destroy()
                for _, c in ipairs(cons or {}) do c:Disconnect() end
                for i, it in ipairs(Tab._items) do
                    if it == item then table.remove(Tab._items, i) break end
                end
                row:Destroy()
            end
            if ecfg.Tooltip then Window._tooltip(row, ecfg.Tooltip) end
            return obj
        end

        -- conexão global que morre junto com o elemento
        local function econnect(cons, signal, fn)
            local c = connect(signal, fn)
            cons[#cons + 1] = c
            return c
        end

        -- registra o elemento em Flags / configs
        local function flagged(ecfg, value, setter)
            if not ecfg.Flag then return end
            Window.Flags[ecfg.Flag] = value
            Window._setters[ecfg.Flag] = setter
        end

        -- hover padrão de linha
        local function rowHover(row, hit)
            hit.MouseEnter:Connect(function() tween(row, 0.15, { BackgroundColor3 = Theme.ElementHover }) end)
            hit.MouseLeave:Connect(function() tween(row, 0.15, { BackgroundColor3 = Theme.Element }) end)
        end

        ------------------------------------------------------------ Section / Divider / Label / Paragraph
        function Tab:Section(text)
            local l = label(page, {
                Size = UDim2.new(1, 0, 0, 22), Text = tostring(text or ""), Color = "SubText", TextSize = 12,
                LayoutOrder = nextOrder(), TextYAlignment = Enum.TextYAlignment.Bottom,
            })
            new("UIPadding", { PaddingLeft = UDim.new(0, 2), Parent = l })
            register(l, text, "", true)
            return { SetText = function(_, t) l.Text = tostring(t) end, Destroy = function() l:Destroy() end }
        end

        function Tab:Divider()
            local holder = new("Frame", {
                Size = UDim2.new(1, 0, 0, 10), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = page,
            })
            new("Frame", {
                AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 1),
                BackgroundTransparency = OUTLINE_T, BorderSizePixel = 0,
                Theme = { BackgroundColor3 = "Outline" }, Parent = holder,
            })
            register(holder, "", "", true)
            return { Destroy = function() holder:Destroy() end }
        end

        function Tab:Label(text, color)
            if type(text) == "table" then text, color = text.Text or text.Title, text.Color end
            local row = makeRow(34)
            row.AutomaticSize = Enum.AutomaticSize.Y
            new("UIPadding", {
                PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14),
                PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), Parent = row,
            })
            local l = label(row, {
                Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, Text = tostring(text or ""),
                Color = color or "SubText", TextSize = 12, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
            })
            local item = register(row, text, "")
            return {
                Row = row,
                SetText = function(_, t) l.Text = tostring(t); item.title = tostring(t); item.text = item.title:lower() end,
                SetColor = function(_, k) l.TextColor3 = Theme[k] or Theme.SubText end,
                SetVisible = function(_, v) item.hidden = not v; row.Visible = v; applySearch() end,
                Destroy = function() row:Destroy() end,
            }
        end

        function Tab:Paragraph(ecfg)
            if type(ecfg) == "string" then ecfg = { Content = ecfg } end
            ecfg = ecfg or {}
            local row = makeRow(0)
            row.AutomaticSize = Enum.AutomaticSize.Y
            row.Size = UDim2.new(1, 0, 0, 0)
            new("UIPadding", {
                PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14),
                PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), Parent = row,
            })
            new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
            local t = label(row, {
                Size = UDim2.new(1, 0, 0, 16), Text = tostring(ecfg.Title or ""), Font = Enum.Font.GothamBold,
                LayoutOrder = 1, Visible = (ecfg.Title ~= nil and ecfg.Title ~= ""),
            })
            local d = label(row, {
                Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                Text = tostring(ecfg.Content or ecfg.Desc or ""), Color = "SubText", TextSize = 12,
                Font = Enum.Font.Gotham, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2,
            })
            local item = register(row, ecfg.Title, ecfg.Content or ecfg.Desc)
            return {
                Row = row,
                SetTitle = function(_, v) t.Text = tostring(v); t.Visible = v ~= nil and v ~= ""; item.title = tostring(v) end,
                SetContent = function(_, v) d.Text = tostring(v); item.desc = tostring(v) end,
                SetVisible = function(_, v) item.hidden = not v; row.Visible = v; applySearch() end,
                Destroy = function() row:Destroy() end,
            }
        end

        ------------------------------------------------------------ Button
        function Tab:Button(ecfg)
            ecfg = ecfg or {}
            local row, title, desc, item, icon = buildRow(ecfg, 14)
            local rest = ecfg.Danger and "Danger" or "SubText"
            local hot = ecfg.Danger and "Danger" or "Text"
            local btn = new("TextButton", {
                Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
                AutoButtonColor = false, ZIndex = 5, Parent = row,
            })
            local last = 0
            btn.MouseEnter:Connect(function()
                tween(row, 0.15, { BackgroundColor3 = Theme.ElementHover })
                if icon then icon:SetColor(hot) end
            end)
            btn.MouseLeave:Connect(function()
                tween(row, 0.15, { BackgroundColor3 = Theme.Element })
                if icon then icon:SetColor(rest) end
            end)
            btn.MouseButton1Click:Connect(function()
                local now = os.clock()
                if now - last < (ecfg.Cooldown or 0.25) then return end
                last = now
                row.BackgroundColor3 = Theme.ElementPress
                tween(row, 0.3, { BackgroundColor3 = Theme.ElementHover })
                safe(ecfg.Callback)
            end)
            local obj = baseObject(ecfg, row, title, desc, item, nil)
            function obj:Fire() safe(ecfg.Callback) end
            function obj:SetCallback(fn) ecfg.Callback = fn end
            function obj:SetIcon(n) if icon then icon:SetIcon(n) end end
            return obj
        end

        ------------------------------------------------------------ Toggle
        function Tab:Toggle(ecfg)
            ecfg = ecfg or {}
            local row, title, desc, item = buildRow(ecfg, 70)
            local state = ecfg.Default == true
            local KS, STRETCH = 16, 26 -- bolinha: tamanho normal / largura esticada durante a troca
            local function knobX(on) return on and 20 or 4 end

            local track = new("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0),
                Size = UDim2.fromOffset(40, 22), AutoButtonColor = false, Text = "", Parent = row,
            }, { corner(11) })
            local knob = new("Frame", {
                AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, knobX(state), 0.5, 0),
                Size = UDim2.fromOffset(KS, KS), BackgroundColor3 = Color3.new(1, 1, 1), Parent = track,
            }, { corner(8) })

            local animToken = 0
            local function paint(animate)
                local on = state
                animToken = animToken + 1
                local my = animToken
                tween(track, animate and 0.2 or 0, { BackgroundColor3 = on and Theme.Accent or Theme.Track })
                if not animate then
                    knob.Size = UDim2.fromOffset(KS, KS)
                    knob.Position = UDim2.new(0, knobX(on), 0.5, 0)
                    return
                end
                -- fase 1: a bolinha estica rumo ao destino (a borda da frente chega primeiro)
                local x = on and (36 - STRETCH) or 4
                tween(knob, 0.13, { Size = UDim2.fromOffset(STRETCH, KS), Position = UDim2.new(0, x, 0.5, 0) })
                -- fase 2: já no destino, volta ao tamanho normal
                task.delay(0.13, function()
                    if my ~= animToken or not knob.Parent then return end
                    tween(knob, 0.12, { Size = UDim2.fromOffset(KS, KS), Position = UDim2.new(0, knobX(on), 0.5, 0) })
                end)
            end
            regFn(function() paint(false) end)

            local obj = baseObject(ecfg, row, title, desc, item, nil)
            function obj:Set(v, silent)
                local nv = v and true or false
                local changed = nv ~= state
                state = nv
                if ecfg.Flag then Window.Flags[ecfg.Flag] = state end
                if changed then paint(true) end
                if changed and not silent then safe(ecfg.Callback, state) end
            end
            function obj:Get() return state end
            function obj:Toggle() obj:Set(not state) end
            flagged(ecfg, state, function(v) obj:Set(v) end)

            track.MouseButton1Click:Connect(function() obj:Set(not state) end)
            local hit = new("TextButton", {
                Size = UDim2.new(1, -60, 1, 0), BackgroundTransparency = 1, Text = "", Parent = row,
            })
            hit.MouseButton1Click:Connect(function() obj:Set(not state) end)
            rowHover(row, hit)
            return obj
        end

        ------------------------------------------------------------ Slider
        function Tab:Slider(ecfg)
            ecfg = ecfg or {}
            local min, max = ecfg.Min or 0, ecfg.Max or 100
            local step = (ecfg.Step and ecfg.Step > 0) and ecfg.Step or 1
            local dec = decimals(step)
            local suffix, prefix = ecfg.Suffix or "", ecfg.Prefix or ""
            local row = makeRow(58)
            local item = register(row, ecfg.Title, ecfg.Desc)
            local title = label(row, {
                Position = UDim2.new(0, 14, 0, 9), Size = UDim2.new(1, -120, 0, 16), Text = tostring(ecfg.Title or ""),
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            local valueBox = new("TextBox", {
                AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 6), Size = UDim2.fromOffset(90, 22),
                BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 12, Text = "",
                TextXAlignment = Enum.TextXAlignment.Right, ClearTextOnFocus = false,
                Theme = { TextColor3 = "SubText" }, Parent = row,
            }, { pad(4, 0) })
            local track = new("Frame", {
                Position = UDim2.new(0, 14, 0, 38), Size = UDim2.new(1, -28, 0, 6),
                Theme = { BackgroundColor3 = "Track" }, Parent = row,
            }, { corner(3) })
            local fill = new("Frame", {
                Size = UDim2.fromScale(0, 1), Theme = { BackgroundColor3 = "Accent" }, Parent = track,
            }, { corner(3) })
            local knob = new("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
                Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Color3.new(1, 1, 1), Parent = track,
            }, { corner(7) })

            local value = min
            local function raw(v)
                if dec > 0 then return string.format("%." .. dec .. "f", v) end
                return tostring(math.floor(v + 0.5))
            end
            local function snap(v)
                v = math.clamp(tonumber(v) or min, min, max)
                v = min + math.floor((v - min) / step + 0.5) * step
                local p = 10 ^ dec
                return math.clamp(math.floor(v * p + 0.5) / p, min, max)
            end
            local function render(animate)
                local a = (max == min) and 0 or (value - min) / (max - min)
                local t = animate and 0.08 or 0
                tween(fill, t, { Size = UDim2.fromScale(a, 1) })
                tween(knob, t, { Position = UDim2.fromScale(a, 0.5) })
                if not valueBox:IsFocused() then valueBox.Text = prefix .. raw(value) .. suffix end
            end

            local obj = baseObject(ecfg, row, title, nil, item, nil)
            function obj:Set(v, silent)
                v = snap(v)
                local changed = v ~= value
                value = v
                if ecfg.Flag then Window.Flags[ecfg.Flag] = value end
                render(true)
                if changed and not silent then safe(ecfg.Callback, value) end
            end
            function obj:Get() return value end
            value = snap(ecfg.Default or min)
            render(false)
            flagged(ecfg, value, function(v)
                local n = tonumber(v)
                if n then obj:Set(n) end
            end)

            -- valor digitável
            valueBox.Focused:Connect(function()
                valueBox.Text = raw(value)
                valueBox.TextColor3 = Theme.Text
            end)
            valueBox.FocusLost:Connect(function()
                valueBox.TextColor3 = Theme.SubText
                local n = tonumber((valueBox.Text:gsub("[^%d%.%-]", "")))
                if n then obj:Set(n) end
                render(false)
            end)

            -- arrastar
            local function fromX(x)
                local a = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
                obj:Set(min + (max - min) * a)
            end
            local hit = new("TextButton", {
                Position = UDim2.new(0, 8, 0, 28), Size = UDim2.new(1, -16, 0, 26),
                BackgroundTransparency = 1, Text = "", Parent = row,
            })
            dragInput(hit,
                function(input)
                    tween(knob, 0.1, { Size = UDim2.fromOffset(17, 17) })
                    fromX(input.Position.X)
                end,
                function(pos) fromX(pos.X) end,
                function() tween(knob, 0.12, { Size = UDim2.fromOffset(14, 14) }) end)
            rowHover(row, hit)
            return obj
        end

        ------------------------------------------------------------ Progress (somente leitura)
        function Tab:Progress(ecfg)
            ecfg = ecfg or {}
            local min, max = ecfg.Min or 0, ecfg.Max or 100
            local row = makeRow(50)
            local item = register(row, ecfg.Title, ecfg.Desc)
            local title = label(row, {
                Position = UDim2.new(0, 14, 0, 8), Size = UDim2.new(1, -110, 0, 16), Text = tostring(ecfg.Title or ""),
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            local valueLabel = label(row, {
                AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 8), Size = UDim2.fromOffset(90, 16),
                Color = "SubText", TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right,
            })
            local track = new("Frame", {
                Position = UDim2.new(0, 14, 0, 32), Size = UDim2.new(1, -28, 0, 6),
                Theme = { BackgroundColor3 = "Track" }, Parent = row,
            }, { corner(3) })
            local fill = new("Frame", {
                Size = UDim2.fromScale(0, 1), Theme = { BackgroundColor3 = "Accent" }, Parent = track,
            }, { corner(3) })
            local value = min
            local obj = baseObject(ecfg, row, title, nil, item, nil)
            function obj:Set(v, text)
                value = math.clamp(tonumber(v) or min, min, max)
                local a = (max == min) and 0 or (value - min) / (max - min)
                tween(fill, 0.25, { Size = UDim2.fromScale(a, 1) })
                valueLabel.Text = text or (type(ecfg.Format) == "function" and ecfg.Format(value, a))
                    or (math.floor(a * 100 + 0.5) .. "%")
            end
            function obj:Get() return value end
            obj:Set(ecfg.Default or min)
            return obj
        end

        ------------------------------------------------------------ Input
        function Tab:Input(ecfg)
            ecfg = ecfg or {}
            local row, title, desc, item = buildRow(ecfg, 170)
            local committed = ecfg.Default
            local box = new("TextBox", {
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(150, 28),
                PlaceholderText = ecfg.Placeholder or "...", Text = tostring(ecfg.Default or ""), TextSize = 12,
                Font = Enum.Font.Gotham, ClearTextOnFocus = false, TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                Theme = { BackgroundColor3 = "Panel", TextColor3 = "Text", PlaceholderColor3 = "Placeholder" },
                Parent = row,
            }, { corner(8), stroke(OUTLINE_T), pad(8, 0) })
            local boxStroke = box:FindFirstChildOfClass("UIStroke")
            local obj = baseObject(ecfg, row, title, desc, item, nil)

            local function commit(v, silent)
                committed = v
                if ecfg.Flag then Window.Flags[ecfg.Flag] = v end
                if not silent then safe(ecfg.Callback, v) end
            end

            box.Focused:Connect(function() tween(boxStroke, 0.15, { Transparency = 0.55 }) end)
            box.FocusLost:Connect(function(enter)
                tween(boxStroke, 0.15, { Transparency = OUTLINE_T })
                if ecfg.Numeric then
                    local n = tonumber(box.Text)
                    if n then
                        if ecfg.Min then n = math.max(n, ecfg.Min) end
                        if ecfg.Max then n = math.min(n, ecfg.Max) end
                        box.Text = tostring(n)
                        commit(n)
                    else
                        box.Text = tostring(committed or "")
                    end
                elseif enter or ecfg.CallbackOnBlur then
                    commit(box.Text)
                end
                if ecfg.ClearOnSubmit and enter then box.Text = "" end
            end)
            if ecfg.Live then
                box:GetPropertyChangedSignal("Text"):Connect(function() safe(ecfg.Callback, box.Text) end)
            end

            function obj:Set(v, silent)
                box.Text = tostring(v == nil and "" or v)
                local out = ecfg.Numeric and (tonumber(box.Text) or committed) or box.Text
                commit(out, silent)
            end
            function obj:Get() return ecfg.Numeric and (tonumber(box.Text) or committed) or box.Text end
            function obj:Focus() box:CaptureFocus() end
            flagged(ecfg, ecfg.Default, function(v) obj:Set(v) end)
            return obj
        end

        ------------------------------------------------------------ Keybind
        function Tab:Keybind(ecfg)
            ecfg = ecfg or {}
            local cons = {}
            local row, title, desc, item = buildRow(ecfg, 110)
            local mode = ecfg.Mode or "Press" -- Press: Callback(tecla) · Toggle: Callback(ligado) · Hold: Callback(segurando)

            local function toKey(k)
                if typeof(k) == "EnumItem" then return k end
                if type(k) == "string" then
                    local ok, e = pcall(function() return Enum.KeyCode[k] end)
                    if ok and e then return e end
                end
                return Enum.KeyCode.Unknown
            end
            local key = toKey(ecfg.Default)
            local listening, active = false, false

            local btn = new("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(90, 28),
                AutoButtonColor = false, Text = "", Theme = { BackgroundColor3 = "Panel" }, Parent = row,
            }, { corner(8), stroke(OUTLINE_T) })
            local btnStroke = btn:FindFirstChildOfClass("UIStroke")
            local keyLabel = label(btn, {
                Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 12,
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            local function render()
                keyLabel.Text = listening and "..." or (key == Enum.KeyCode.Unknown and "Nenhuma" or key.Name)
                tween(btnStroke, 0.15, { Transparency = listening and 0.5 or OUTLINE_T })
            end
            render()

            local function setListening(v)
                if listening == v then return end
                listening = v
                Window._listening = Window._listening + (v and 1 or -1)
                render()
            end

            local obj = baseObject(ecfg, row, title, desc, item, cons)
            local function setKey(k, fromUser)
                key = toKey(k)
                if ecfg.Flag then Window.Flags[ecfg.Flag] = key end
                render()
                if fromUser then safe(ecfg.Changed, key) end
            end
            function obj:Set(k) setKey(k, false) end
            function obj:Get() return key end
            function obj:GetState() return active end
            flagged(ecfg, key, function(v) setKey(v, true) end)

            btn.MouseButton1Click:Connect(function() setListening(true) end)
            econnect(cons, UserInputService.InputBegan, function(input, processed)
                if listening then
                    if input.UserInputType == Enum.UserInputType.Keyboard then
                        setKey(input.KeyCode == Enum.KeyCode.Escape and Enum.KeyCode.Unknown or input.KeyCode, true)
                        setListening(false)
                    elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
                        task.defer(setListening, false) -- clique fora cancela
                    end
                    return
                end
                if processed or key == Enum.KeyCode.Unknown or input.KeyCode ~= key then return end
                if mode == "Toggle" then
                    active = not active
                    safe(ecfg.Callback, active)
                elseif mode == "Hold" then
                    active = true
                    safe(ecfg.Callback, true)
                else
                    safe(ecfg.Callback, key)
                end
            end)
            econnect(cons, UserInputService.InputEnded, function(input)
                if mode == "Hold" and active and input.KeyCode == key then
                    active = false
                    safe(ecfg.Callback, false)
                end
            end)
            local baseDestroy = obj.Destroy
            function obj:Destroy() setListening(false); baseDestroy(obj) end
            return obj
        end

        ------------------------------------------------------------ Dropdown (painel flutuante, estilo Redz)
        function Tab:Dropdown(ecfg)
            ecfg = ecfg or {}
            local cons = {}
            local values = ecfg.Values or {}
            local multi = ecfg.Multi == true
            local OPT_H = 32
            local selected = multi and {} or nil
            local popup

            local row, title, desc, item = buildRow(ecfg, 164)
            local pill = new("Frame", {
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(146, 28),
                Theme = { BackgroundColor3 = "Panel" }, Parent = row,
            }, { corner(8), stroke(OUTLINE_T) })
            local valueLabel = label(pill, {
                Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(1, -34, 1, 0), Color = "SubText", TextSize = 12,
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            local chevron = makeIcon(pill, "chevron-down", 14, "SubText",
                { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0) })
            local hit = new("TextButton", {
                Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
                AutoButtonColor = false, ZIndex = 5, Parent = row,
            })
            local obj = baseObject(ecfg, row, title, desc, item, cons)

            local function isSelected(v)
                if multi then return selected[v] == true end
                return selected == v
            end
            local function chosen()
                local out = {}
                for _, x in ipairs(values) do if selected[x] then out[#out + 1] = x end end
                return out
            end
            local function visibleValues(filter)
                if filter == "" then return values end
                local out = {}
                for _, v in ipairs(values) do
                    if tostring(v):lower():find(filter, 1, true) then out[#out + 1] = v end
                end
                return out
            end
            local function renderValue()
                local has
                if multi then
                    local names = {}
                    for _, v in ipairs(values) do if selected[v] then names[#names + 1] = tostring(v) end end
                    has = #names > 0
                    valueLabel.Text = has and table.concat(names, ", ") or (ecfg.Placeholder or "Selecionar")
                else
                    has = selected ~= nil
                    valueLabel.Text = has and tostring(selected) or (ecfg.Placeholder or "Selecionar")
                end
                valueLabel.TextColor3 = has and Theme.Text or Theme.SubText
            end
            regFn(renderValue)

            local function closePopup()
                local p = popup
                if not p then return end
                popup = nil
                tween(chevron.Frame, 0.2, { Rotation = 0 })
                popOut(p.panel, p.stroke, p.scale)
                tween(p.overlay, 0.15, { BackgroundTransparency = 1 })
                task.delay(0.17, function() p.overlay:Destroy() end)
            end

            local function openPopup()
                if popup then return end
                bind()
                local filter = ""
                local pw = math.min(260, width - 28)
                local showSearch = ecfg.Search ~= false
                local listY = showSearch and 76 or 46
                local function maxShown()
                    local avail = height - HEADER - 40 - listY
                    return math.max(3, math.min(7, math.floor(avail / (OPT_H + 2))))
                end

                local overlay = new("TextButton", {
                    Name = "DropdownPopup", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
                    BackgroundTransparency = 1, AutoButtonColor = false, Text = "", ZIndex = 40, Parent = main,
                }, { corner(16) })
                local pst = stroke(1)
                local panel = new("CanvasGroup", {
                    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 14),
                    Size = UDim2.fromOffset(pw, 120), Active = true, GroupTransparency = 1,
                    Theme = { BackgroundColor3 = "Panel" }, Parent = overlay,
                }, { corner(14), pst })
                local sc = new("UIScale", { Scale = 0.94, Parent = panel })

                label(panel, {
                    Position = UDim2.new(0, 16, 0, 12), Size = UDim2.new(1, -56, 0, 20), Text = tostring(ecfg.Title or "Selecionar"),
                    Font = Enum.Font.GothamBold, TextSize = 14, TextTruncate = Enum.TextTruncate.AtEnd,
                })
                local closeX = new("TextButton", {
                    AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(24, 24),
                    BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Parent = panel,
                })
                local xi = makeIcon(closeX, "x", 14, "SubText", { Position = UDim2.new(0.5, -7, 0.5, -7) })
                closeX.MouseEnter:Connect(function() xi:SetColor("Text") end)
                closeX.MouseLeave:Connect(function() xi:SetColor("SubText") end)
                closeX.MouseButton1Click:Connect(closePopup)

                local search
                if showSearch then
                    search = new("TextBox", {
                        Position = UDim2.new(0, 12, 0, 40), Size = UDim2.new(1, -24, 0, 28), Font = Enum.Font.Gotham,
                        TextSize = 12, Text = "", PlaceholderText = "Pesquisar...", ClearTextOnFocus = false,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        Theme = { BackgroundColor3 = "Element", TextColor3 = "Text", PlaceholderColor3 = "Placeholder" },
                        Parent = panel,
                    }, { corner(8), stroke(OUTLINE_T), pad(10, 0) })
                end
                local list = new("ScrollingFrame", {
                    Position = UDim2.new(0, 8, 0, listY), Size = UDim2.new(1, -16, 0, 0), BackgroundTransparency = 1,
                    BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageTransparency = 0.5,
                    AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
                    Theme = { ScrollBarImageColor3 = "SubText" }, Parent = panel,
                }, { new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }) })
                local empty = label(panel, {
                    Position = UDim2.new(0, 8, 0, listY), Size = UDim2.new(1, -16, 0, OPT_H), Text = "Nenhum resultado",
                    Color = "SubText", TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center, Visible = false,
                })

                local function relayout(animate)
                    local vis = #visibleValues(filter)
                    local shown = math.min(vis, maxShown())
                    local t = animate and 0.15 or 0
                    empty.Visible = vis == 0
                    tween(list, t, { Size = UDim2.new(1, -16, 0, shown * (OPT_H + 2)) })
                    tween(panel, t, { Size = UDim2.fromOffset(pw, listY + math.max(shown, 1) * (OPT_H + 2) + 10) })
                end

                local function build()
                    bind()
                    for _, c in ipairs(list:GetChildren()) do
                        if c:IsA("TextButton") then c:Destroy() end
                    end
                    for i, v in ipairs(visibleValues(filter)) do
                        local on = isSelected(v)
                        local opt = new("TextButton", {
                            Size = UDim2.new(1, -6, 0, OPT_H), BackgroundTransparency = on and 0.92 or 1,
                            AutoButtonColor = false, Text = "", LayoutOrder = i,
                            Theme = { BackgroundColor3 = "Outline" }, Parent = list,
                        }, { corner(8) })
                        local mark = new("Frame", {
                            AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 5, 0.5, 0),
                            Size = UDim2.fromOffset(3, on and 16 or 0), BorderSizePixel = 0,
                            Theme = { BackgroundColor3 = "Accent" }, Parent = opt,
                        }, { corner(2) })
                        local txt = label(opt, {
                            Position = UDim2.new(0, 16, 0, 0), Size = UDim2.new(1, -46, 1, 0), Text = tostring(v),
                            TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd,
                        })
                        txt.TextColor3 = on and Theme.Text or Theme.SubText
                        local check = makeIcon(opt, "check", 14, "Accent",
                            { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0) })
                        check.Frame.Visible = on

                        local function paint()
                            local sel = isSelected(v)
                            tween(opt, 0.12, { BackgroundTransparency = sel and 0.92 or 1 })
                            tween(mark, 0.15, { Size = UDim2.fromOffset(3, sel and 16 or 0) })
                            txt.TextColor3 = sel and Theme.Text or Theme.SubText
                            check.Frame.Visible = sel
                        end
                        opt.MouseEnter:Connect(function()
                            if not isSelected(v) then tween(opt, 0.12, { BackgroundTransparency = 0.95 }) end
                        end)
                        opt.MouseLeave:Connect(function()
                            tween(opt, 0.12, { BackgroundTransparency = isSelected(v) and 0.92 or 1 })
                        end)
                        opt.MouseButton1Click:Connect(function()
                            if multi then
                                selected[v] = (not selected[v]) or nil
                                paint()
                                renderValue()
                                local out = chosen()
                                if ecfg.Flag then Window.Flags[ecfg.Flag] = out end
                                safe(ecfg.Callback, out)
                            else
                                selected = v
                                if ecfg.Flag then Window.Flags[ecfg.Flag] = v end
                                renderValue()
                                closePopup()
                                safe(ecfg.Callback, v)
                            end
                        end)
                    end
                end

                popup = {
                    overlay = overlay, panel = panel, stroke = pst, scale = sc,
                    rebuild = function() build(); relayout(false) end,
                }
                if search then
                    search:GetPropertyChangedSignal("Text"):Connect(function()
                        filter = search.Text:lower()
                        build(); relayout(true)
                    end)
                end
                overlay.MouseButton1Click:Connect(closePopup) -- clique fora fecha

                build(); relayout(false)
                tween(overlay, 0.2, { BackgroundTransparency = 0.55 })
                popIn(panel, pst, sc)
                tween(chevron.Frame, 0.2, { Rotation = 180 })
            end

            function obj:Get() return multi and chosen() or selected end
            function obj:Set(v, silent)
                if multi then
                    selected = {}
                    for _, x in ipairs(type(v) == "table" and v or { v }) do selected[x] = true end
                else
                    selected = v
                end
                if ecfg.Flag then Window.Flags[ecfg.Flag] = obj:Get() end
                renderValue()
                if popup then popup.rebuild() end
                if not silent then safe(ecfg.Callback, obj:Get()) end
            end
            function obj:Refresh(newValues)
                values = newValues or {}
                if multi then
                    for k in pairs(selected) do if not table.find(values, k) then selected[k] = nil end end
                elseif selected ~= nil and not table.find(values, selected) then
                    selected = nil
                end
                renderValue()
                if popup then popup.rebuild() end
            end
            function obj:Open() openPopup() end
            function obj:Close() closePopup() end
            local baseDestroy = obj.Destroy
            function obj:Destroy()
                closePopup()
                baseDestroy(obj)
            end

            hit.MouseButton1Click:Connect(function()
                if popup then closePopup() else openPopup() end
            end)
            rowHover(row, hit)
            econnect(cons, UserInputService.InputBegan, function(input)
                if popup and input.KeyCode == Enum.KeyCode.Escape then closePopup() end
            end)

            if ecfg.Default ~= nil then
                if multi then
                    for _, x in ipairs(type(ecfg.Default) == "table" and ecfg.Default or { ecfg.Default }) do selected[x] = true end
                else
                    selected = ecfg.Default
                end
            end
            flagged(ecfg, obj:Get(), function(v) obj:Set(v) end)
            renderValue()
            return obj
        end

        ------------------------------------------------------------ ColorPicker
        local rainbow = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
            ColorSequenceKeypoint.new(1 / 6, Color3.fromHSV(1 / 6, 1, 1)),
            ColorSequenceKeypoint.new(2 / 6, Color3.fromHSV(2 / 6, 1, 1)),
            ColorSequenceKeypoint.new(3 / 6, Color3.fromHSV(3 / 6, 1, 1)),
            ColorSequenceKeypoint.new(4 / 6, Color3.fromHSV(4 / 6, 1, 1)),
            ColorSequenceKeypoint.new(5 / 6, Color3.fromHSV(5 / 6, 1, 1)),
            ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 1, 1)),
        })

        function Tab:ColorPicker(ecfg)
            ecfg = ecfg or {}
            local PICK_H, FULL_H = 104, 200
            local row = makeRow(42)
            row.ClipsDescendants = true
            local item = register(row, ecfg.Title, ecfg.Desc)
            local left = ecfg.Icon and 44 or 14
            if ecfg.Icon then makeIcon(row, ecfg.Icon, 16, "SubText", { Position = UDim2.new(0, 14, 0, 13) }) end
            local title = label(row, {
                Position = UDim2.new(0, left, 0, 0), Size = UDim2.new(1, -(left + 62), 0, 42),
                Text = tostring(ecfg.Title or ""), TextTruncate = Enum.TextTruncate.AtEnd,
            })
            local swatch = new("Frame", {
                AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 10), Size = UDim2.fromOffset(34, 22),
                BackgroundColor3 = Color3.new(1, 0, 0), Parent = row,
            }, { corner(6), stroke(0.7) })
            local header = new("TextButton", {
                Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, Text = "",
                AutoButtonColor = false, ZIndex = 5, Parent = row,
            })

            local sv = new("TextButton", {
                Position = UDim2.new(0, 14, 0, 52), Size = UDim2.new(1, -50, 0, PICK_H),
                AutoButtonColor = false, Text = "", Parent = row,
            }, { corner(8) })
            new("Frame", {
                Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = sv,
            }, { corner(8), new("UIGradient", {
                Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
            }) })
            new("Frame", {
                Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = sv,
            }, { corner(8), new("UIGradient", {
                Rotation = 90,
                Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }),
            }) })
            local svCursor = new("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundTransparency = 1, Parent = sv,
            }, { corner(6), new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }) })

            local hue = new("TextButton", {
                AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 52), Size = UDim2.fromOffset(16, PICK_H),
                AutoButtonColor = false, Text = "", BackgroundColor3 = Color3.new(1, 1, 1), Parent = row,
            }, { corner(8), new("UIGradient", { Rotation = 90, Color = rainbow }) })
            local hueCursor = new("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(1, 4, 0, 6),
                BackgroundColor3 = Color3.new(1, 1, 1), Parent = hue,
            }, { corner(3), new("UIStroke", { Color = Color3.new(0, 0, 0), Transparency = 0.5, Thickness = 1 }) })

            local hexBox = new("TextBox", {
                Position = UDim2.new(0, 14, 0, 52 + PICK_H + 8), Size = UDim2.new(1, -28, 0, 26), Font = Enum.Font.Gotham,
                TextSize = 12, Text = "", PlaceholderText = "#RRGGBB", ClearTextOnFocus = false,
                Theme = { BackgroundColor3 = "Panel", TextColor3 = "Text", PlaceholderColor3 = "Placeholder" }, Parent = row,
            }, { corner(8), stroke(OUTLINE_T), pad(10, 0) })

            local h, s, v = 0, 1, 1
            local function paint()
                local c = Color3.fromHSV(h, s, v)
                swatch.BackgroundColor3 = c
                sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
                svCursor.Position = UDim2.fromScale(s, 1 - v)
                hueCursor.Position = UDim2.fromScale(0.5, h)
                if not hexBox:IsFocused() then hexBox.Text = "#" .. c:ToHex():upper() end
                return c
            end

            local obj = baseObject(ecfg, row, title, nil, item, nil)
            local function commit()
                local c = paint()
                if ecfg.Flag then Window.Flags[ecfg.Flag] = c end
                safe(ecfg.Callback, c)
            end
            function obj:Set(c, silent)
                c = toColor(c)
                if not c then return end
                local h2, s2, v2 = c:ToHSV()
                if s2 > 0.001 and v2 > 0.001 then h = h2 end
                s, v = s2, v2
                local out = paint()
                if ecfg.Flag then Window.Flags[ecfg.Flag] = out end
                if not silent then safe(ecfg.Callback, out) end
            end
            function obj:Get() return Color3.fromHSV(h, s, v) end
            do
                local c = toColor(ecfg.Default) or Color3.fromRGB(255, 80, 80)
                local h2, s2, v2 = c:ToHSV()
                h, s, v = h2, s2, v2
                paint()
                flagged(ecfg, c, function(val) obj:Set(val) end)
            end

            local function svFrom(pos)
                s = math.clamp((pos.X - sv.AbsolutePosition.X) / math.max(sv.AbsoluteSize.X, 1), 0, 1)
                v = 1 - math.clamp((pos.Y + insetY() - sv.AbsolutePosition.Y) / math.max(sv.AbsoluteSize.Y, 1), 0, 1)
                commit()
            end
            local function hueFrom(pos)
                h = math.clamp((pos.Y + insetY() - hue.AbsolutePosition.Y) / math.max(hue.AbsoluteSize.Y, 1), 0, 0.999)
                commit()
            end
            dragInput(sv, function(input) svFrom(input.Position) end, svFrom)
            dragInput(hue, function(input) hueFrom(input.Position) end, hueFrom)
            hexBox.FocusLost:Connect(function()
                local c = toColor("#" .. hexBox.Text:gsub("[^%x]", ""))
                if c then obj:Set(c) else paint() end
            end)

            local open = false
            header.MouseEnter:Connect(function() if not open then tween(row, 0.15, { BackgroundColor3 = Theme.ElementHover }) end end)
            header.MouseLeave:Connect(function() tween(row, 0.15, { BackgroundColor3 = Theme.Element }) end)
            header.MouseButton1Click:Connect(function()
                open = not open
                tween(row, 0.22, { Size = UDim2.new(1, 0, 0, open and FULL_H or 42) })
            end)
            return obj
        end

        ------------------------------------------------------------ binding do tema/janela em cada método
        for _, name in ipairs({ "Section", "Divider", "Label", "Paragraph", "Button", "Toggle", "Slider",
            "Progress", "Input", "Keybind", "Dropdown", "ColorPicker" }) do
            local fn = Tab[name]
            Tab[name] = function(self, ...)
                bind()
                return fn(self, ...)
            end
        end

        return Tab
    end

    ---------------------------------------------------------------- flags & configs
    function Window:GetFlag(flag) return Window.Flags[flag] end
    function Window:SetFlag(flag, value)
        local setter = Window._setters[flag]
        if setter then setter(value) end
    end

    local folder = cfg.ConfigFolder or ("DryzLib/" .. guiName)
    local function fsReady() return type(writefile) == "function" and type(readfile) == "function" end
    local function ensureFolder()
        if type(makefolder) ~= "function" or type(isfolder) ~= "function" then return end
        local path = ""
        for part in folder:gmatch("[^/]+") do
            path = (path == "") and part or (path .. "/" .. part)
            if not isfolder(path) then pcall(makefolder, path) end
        end
    end
    local function cfgPath(name)
        local clean = tostring(name or ""):gsub("[^%w%-_ ]", "")
        if clean == "" then return nil end
        return folder .. "/" .. clean .. ".json"
    end
    local function encodeValue(v)
        local tv = typeof(v)
        if tv == "Color3" then return "#" .. v:ToHex() end
        if tv == "EnumItem" then return v.Name end
        return v
    end

    function Window:ExportConfig()
        local data = {}
        for flag, v in pairs(Window.Flags) do data[flag] = encodeValue(v) end
        return HttpService:JSONEncode(data)
    end

    function Window:ImportConfig(json)
        local ok, data = pcall(HttpService.JSONDecode, HttpService, json)
        if not ok or type(data) ~= "table" then return false, "JSON inválido" end
        for flag, v in pairs(data) do
            local setter = Window._setters[flag]
            if setter then
                local ok2, err = pcall(setter, v)
                if not ok2 then warn("[DryzLib] config '" .. tostring(flag) .. "': " .. tostring(err)) end
            end
        end
        return true
    end

    function Window:SaveConfig(name)
        if not fsReady() then return false, "sem acesso a arquivos" end
        local path = cfgPath(name)
        if not path then return false, "nome inválido" end
        ensureFolder()
        local ok, err = pcall(writefile, path, Window:ExportConfig())
        return ok, (not ok) and tostring(err) or nil
    end

    function Window:LoadConfig(name)
        if not fsReady() then return false, "sem acesso a arquivos" end
        local path = cfgPath(name)
        if not path then return false, "nome inválido" end
        if type(isfile) == "function" and not isfile(path) then return false, "config não encontrada" end
        local ok, content = pcall(readfile, path)
        if not ok then return false, tostring(content) end
        return Window:ImportConfig(content)
    end

    function Window:DeleteConfig(name)
        local path = cfgPath(name)
        if not path or type(delfile) ~= "function" then return false, "indisponível" end
        local ok, err = pcall(delfile, path)
        return ok, (not ok) and tostring(err) or nil
    end

    function Window:ListConfigs()
        local out = {}
        if type(listfiles) ~= "function" or type(isfolder) ~= "function" or not isfolder(folder) then return out end
        local ok, files = pcall(listfiles, folder)
        if not ok then return out end
        for _, f in ipairs(files) do
            local n = f:match("([^/\\]+)%.json$")
            if n then out[#out + 1] = n end
        end
        table.sort(out)
        return out
    end

    ---------------------------------------------------------------- aba de configurações pronta
    function Window:SettingsTab(tcfg)
        tcfg = tcfg or {}
        local tab = Window:Tab({ Title = tcfg.Title or "Configurações", Icon = tcfg.Icon or "settings" })
        local accentPicker

        tab:Section("Aparência")
        tab:Dropdown({
            Title = "Tema", Icon = "palette", Values = Library:GetThemes(), Default = Library.CurrentTheme, Search = false,
            Callback = function(name)
                Library:SetTheme(name)
                if accentPicker then accentPicker:Set(Theme.Accent, true) end
            end,
        })
        accentPicker = tab:ColorPicker({
            Title = "Cor de destaque", Icon = "sparkles", Default = Theme.Accent,
            Callback = function(c) Library:SetTheme({ Accent = c }) end,
        })
        tab:Slider({
            Title = "Escala da interface", Icon = "move", Min = 50, Max = 150, Step = 5, Default = 100, Suffix = "%",
            Callback = function(v) Window:SetScale(v / 100) end,
        })
        tab:Toggle({
            Title = "Animações", Icon = "wand-sparkles", Default = animations,
            Callback = function(v) animations = v end,
        })

        tab:Section("Janela")
        tab:Keybind({
            Title = "Tecla do menu", Icon = "keyboard", Default = toggleKey,
            Desc = "Mostra/oculta a janela",
            Changed = function(k) if k ~= Enum.KeyCode.Unknown then Window:SetToggleKey(k) end end,
        })

        tab:Section("Configurações salvas")
        local chosenName = ""
        local nameInput, cfgDrop
        nameInput = tab:Input({
            Title = "Nome", Icon = "file-text", Placeholder = "default", CallbackOnBlur = true,
            Callback = function(t) chosenName = t end,
        })
        cfgDrop = tab:Dropdown({
            Title = "Salvas", Icon = "folder", Values = Window:ListConfigs(), Placeholder = "Nenhuma",
            Callback = function(v) chosenName = v; nameInput:Set(v, true) end,
        })
        local function refresh() cfgDrop:Refresh(Window:ListConfigs()) end
        local function report(ok, err, okMsg)
            Window:Notify({
                Title = ok and "Pronto" or "Falhou", Content = ok and okMsg or tostring(err),
                Type = ok and "success" or "error",
            })
        end
        tab:Button({
            Title = "Salvar", Icon = "save", Callback = function()
                local ok, err = Window:SaveConfig(chosenName)
                report(ok, err, "Config salva: " .. chosenName)
                refresh()
            end,
        })
        tab:Button({
            Title = "Carregar", Icon = "download", Callback = function()
                local ok, err = Window:LoadConfig(chosenName)
                report(ok, err, "Config carregada: " .. chosenName)
            end,
        })
        tab:Button({
            Title = "Excluir", Icon = "trash-2", Danger = true, Callback = function()
                Window:Dialog({
                    Title = "Excluir config?", Content = "'" .. tostring(chosenName) .. "' será apagada.",
                    Buttons = {
                        { Title = "Cancelar" },
                        { Title = "Excluir", Style = "danger", Callback = function()
                            local ok, err = Window:DeleteConfig(chosenName)
                            report(ok, err, "Config excluída")
                            refresh()
                        end },
                    },
                })
            end,
        })
        tab:Button({ Title = "Atualizar lista", Icon = "refresh-cw", Callback = refresh })
        return tab
    end

    ---------------------------------------------------------------- visibilidade / ciclo de vida
    function Window:SetToggleKey(k) toggleKey = k end
    function Window:SetAccent(c) Library:SetTheme({ Accent = c }) end
    function Window:SetScale(n)
        Window._userScale = math.clamp(tonumber(n) or 1, 0.5, 1.5)
        if Window._visible then tween(uiScale, 0.15, { Scale = baseScale() }) end
    end

    function Window:SetVisible(v)
        v = v and true or false
        if v == Window._visible then return end
        Window._visible = v
        local target = baseScale()
        if v then
            if Window.FloatingButton then Window.FloatingButton.Visible = false end
            main.Visible = true
            if animations then
                uiScale.Scale = target * 0.96
                tween(uiScale, 0.25, { Scale = target })
            else
                uiScale.Scale = target
            end
        else
            tip.Visible = false
            if animations then
                tween(uiScale, 0.15, { Scale = target * 0.96 })
                task.wait(0.15)
            end
            if not Window._visible then
                main.Visible = false
                if Window.FloatingButton then Window.FloatingButton.Visible = true end
            end
        end
    end
    function Window:Toggle() Window:SetVisible(not Window._visible) end

    function Window:Destroy(instant)
        if Window._destroyed then return end
        Window._destroyed = true
        tipToken = tipToken + 1
        if animations and not instant and gui.Parent then
            tween(uiScale, 0.15, { Scale = uiScale.Scale * 0.94 })
            task.wait(0.15)
        end
        for _, c in ipairs(Window._conns) do pcall(function() c:Disconnect() end) end
        for i, w in ipairs(Library.Windows) do
            if w == Window then table.remove(Library.Windows, i) break end
        end
        gui:Destroy()
        if cfg.OnClose then safe(cfg.OnClose) end
    end

    closeBtn.MouseButton1Click:Connect(function()
        if confirmClose then
            Window:Dialog({
                Title = "Fechar " .. tostring(cfg.Title or "janela") .. "?",
                Content = "A interface será descarregada e as funções ativas deixarão de funcionar.",
                Buttons = {
                    { Title = "Cancelar" },
                    { Title = "Fechar", Style = "danger", Callback = function() Window:Destroy() end },
                },
            })
        else
            Window:Destroy()
        end
    end)

    -- minimizar (estilo Redz): esconde a janela; o botão flutuante aparece para reabrir
    minBtn.MouseButton1Click:Connect(function()
        Window:SetVisible(false)
        if not Window._hintShown then
            Window._hintShown = true
            Window:Notify({
                Title = "Janela minimizada",
                Content = Window.FloatingButton
                    and ("Clique no botão flutuante ou aperte " .. toggleKey.Name .. " para reabrir.")
                    or ("Aperte " .. toggleKey.Name .. " para reabrir."),
                Type = "info",
            })
        end
    end)

    connect(UserInputService.InputBegan, function(input, processed)
        if processed or Window._listening > 0 then return end
        if input.KeyCode == toggleKey then Window:Toggle() end
    end)

    -- botão flutuante (estilo Redz): arrastável, aparece só quando a janela está minimizada/oculta
    if cfg.FloatingButton ~= false and cfg.MobileButton ~= false then
        local mb = new("TextButton", {
            Name = "FloatingToggle", Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 16, 0.5, -23),
            AutoButtonColor = false, Text = "", ZIndex = 20, Visible = false,
            Theme = { BackgroundColor3 = "Element" }, Parent = gui,
        }, { corner(14), stroke(0.8) })
        makeIcon(mb, cfg.Icon or "droplets", 22, "Text", { Position = UDim2.new(0.5, -11, 0.5, -11) })
        local moved, startM, startP = false, nil, nil
        dragInput(mb,
            function(input) moved, startM, startP = false, input.Position, mb.Position end,
            function(pos)
                local dx, dy = pos.X - startM.X, pos.Y - startM.Y
                if math.abs(dx) + math.abs(dy) > 8 then moved = true end
                if moved then
                    mb.Position = UDim2.new(startP.X.Scale, startP.X.Offset + dx, startP.Y.Scale, startP.Y.Offset + dy)
                end
            end,
            function() if not moved then Window:Toggle() end end)
        Window.FloatingButton = mb
        Window.MobileButton = mb
    end

    if animations then
        local target = uiScale.Scale
        uiScale.Scale = target * 0.95
        tween(uiScale, 0.35, { Scale = target })
    end

    Library.Windows[#Library.Windows + 1] = Window
    return Window
end

pcall(function() env.DryzLib = Library end)

return Library
