--[[
    Nousigi Hub UI Library (versão refatorada)

    A API pública foi mantida:
        Library:CreateWindow({Title, Desc/Subtitle, Image}) -> window
        window:AddTab(nome) -> tab
        tab:AddLeftGroupbox(nome) / tab:AddRightGroupbox(nome) / tab:AddSection(nome, toggleable, gap, cor) -> section
        section:AddToggle / AddButton / AddLabel / AddSlider / AddInput / AddKeyBind / AddDropdown / AddDropdownSection
        Library:Notify({Title, Description, Duration}, bypass)
        Library.ToggleUI([estado]) / Library.DestroyUI()
]]

local env = (getgenv and getgenv()) or _G

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
-- Em dispositivos touch (TouchGui) as animações são desligadas, como no original.
local DisableAnimation = (PlayerGui and PlayerGui:FindFirstChild("TouchGui")) ~= nil

----------------------------------------------------------------------
-- Limpeza de uma execução anterior
----------------------------------------------------------------------
if typeof(env.NousigiDestroy) == "function" then
    pcall(env.NousigiDestroy)
end
for _, child in ipairs(CoreGui:GetChildren()) do
    if string.find(child.Name, "Nousigi Hub", 1, true) then
        pcall(function() child:Destroy() end)
    end
end
env.Nousigi = true

----------------------------------------------------------------------
-- Tema (as chaves de getgenv().UIColor continuam as mesmas; algumas novas foram
-- adicionadas para valores que antes estavam fixos no código)
----------------------------------------------------------------------
local T1UIColor = {
    ["Border Color"] = Color3.fromRGB(255, 206, 27),
    ["Click Effect Color"] = Color3.fromRGB(230, 230, 230),
    ["Setting Icon Color"] = Color3.fromRGB(230, 230, 230),
    ["Logo Image"] = "rbxassetid://5009915795",
    ["Search Icon Color"] = Color3.fromRGB(240, 240, 230),
    ["Search Icon Highlight Color"] = Color3.fromRGB(255, 206, 27),
    ["GUI Text Color"] = Color3.fromRGB(235, 235, 230),
    ["Text Color"] = Color3.fromRGB(235, 235, 230),
    ["Placeholder Text Color"] = Color3.fromRGB(170, 170, 160),
    ["Title Text Color"] = Color3.fromRGB(255, 206, 27),
    ["Background Main Color"] = Color3.fromRGB(18, 18, 22),
    ["Background 1 Color"] = Color3.fromRGB(28, 28, 34),
    ["Background 1 Transparency"] = 0.1,
    ["Background 2 Color"] = Color3.fromRGB(38, 38, 46),
    ["Background 3 Color"] = Color3.fromRGB(48, 48, 56),
    ["Background Image"] = "",
    ["Page Selected Color"] = Color3.fromRGB(255, 206, 27),
    ["Section Text Color"] = Color3.fromRGB(220, 220, 210),
    ["Section Underline Color"] = Color3.fromRGB(255, 206, 27),
    ["Toggle Border Color"] = Color3.fromRGB(255, 206, 27),
    ["Toggle Checked Color"] = Color3.fromRGB(230, 230, 230),
    ["Toggle Desc Color"] = Color3.fromRGB(185, 185, 185),
    ["Button Color"] = Color3.fromRGB(255, 206, 27),
    ["Label Color"] = Color3.fromRGB(38, 38, 42),
    ["Dropdown Icon Color"] = Color3.fromRGB(230, 230, 230),
    ["Dropdown Selected Color"] = Color3.fromRGB(255, 206, 27),
    ["Dropdown Selected Check Color"] = Color3.fromRGB(219, 177, 23),
    ["Textbox Highlight Color"] = Color3.fromRGB(255, 206, 27),
    ["Box Highlight Color"] = Color3.fromRGB(255, 206, 27),
    ["Slider Line Color"] = Color3.fromRGB(255, 206, 27),
    ["Slider Highlight Color"] = Color3.fromRGB(194, 156, 20),
    ["Tween Animation 1 Speed"] = DisableAnimation and 0 or 0.25,
    ["Tween Animation 2 Speed"] = DisableAnimation and 0 or 0.5,
    ["Tween Animation 3 Speed"] = DisableAnimation and 0 or 0.1,
    ["Text Stroke Transparency"] = 0.5,
    -- novas chaves (valores idênticos aos que estavam fixos antes)
    ["Stroke Color"] = Color3.fromRGB(90, 90, 70),
    ["Toggle Fill Color"] = Color3.fromRGB(255, 206, 27),
    ["Button Text Color"] = Color3.fromRGB(240, 240, 240),
}

env.UIColor = T1UIColor
env.AllControls = {}
env.UIToggled = false

--- Lê uma chave do tema no momento da criação (permite trocar getgenv().UIColor antes de montar a UI).
local function Theme(key)
    local theme = env.UIColor
    local value = theme and theme[key]
    if value == nil then
        value = T1UIColor[key]
    end
    return value
end

local function Speed(n)
    return Theme("Tween Animation " .. n .. " Speed")
end

----------------------------------------------------------------------
-- Utilitários
----------------------------------------------------------------------
local WHITE = Color3.fromRGB(255, 255, 255)
local Connections = {} -- conexões em serviços globais; desconectadas no DestroyUI

local function track(connection)
    Connections[connection] = true
    return connection
end

local function release(connection)
    if connection then
        Connections[connection] = nil
        connection:Disconnect()
    end
end

--- Cria uma Instance já com as propriedades; Parent é aplicado por último.
local function New(class, props)
    local instance = Instance.new(class)
    local parent
    for key, value in pairs(props or {}) do
        if key == "Parent" then
            parent = value
        else
            instance[key] = value
        end
    end
    if parent then
        instance.Parent = parent
    end
    return instance
end

local function Corner(parent, radius)
    local cornerRadius = radius
    if typeof(radius) ~= "UDim" then
        cornerRadius = UDim.new(0, radius or 4)
    end
    return New("UICorner", {CornerRadius = cornerRadius, Parent = parent})
end

local function Tween(object, speed, props, style, direction)
    local info
    if style then
        info = TweenInfo.new(speed, style, direction or Enum.EasingDirection.Out)
    else
        info = TweenInfo.new(speed)
    end
    local tween = TweenService:Create(object, info, props)
    tween:Play()
    return tween
end

local function safeCall(callback, ...)
    if type(callback) ~= "function" then
        return false
    end
    local ok, err = pcall(callback, ...)
    if not ok then
        warn("[Nousigi UI] erro em callback: " .. tostring(err))
    end
    return ok
end

--- Permite chamar funções tanto com ponto (obj.Fn(x)) quanto com dois-pontos (obj:Fn(x)).
local function unself(object, first, second)
    if first == object then
        return second
    end
    return first
end

local function isPress(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch
end

local function isMove(input)
    return input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch
end

local function colorToRGB(color)
    return string.format("%d,%d,%d",
        math.floor(color.R * 255 + 0.5),
        math.floor(color.G * 255 + 0.5),
        math.floor(color.B * 255 + 0.5))
end

local function richTitle(title, rest)
    return "<font color=\"rgb(" .. colorToRGB(Theme("Title Text Color")) .. ")\">"
        .. tostring(title) .. "</font> " .. tostring(rest or "")
end

local function plainFind(text, query)
    return string.find(string.lower(tostring(text or "")), string.lower(query), 1, true) ~= nil
end

--- Arrasta `target` ao segurar `handle`. Retorna uma tabela com .Moved (houve arrasto real?).
local function makeDraggable(handle, target)
    local state = {Dragging = false, Moved = false}
    local dragInput, dragStart, startPosition

    handle.InputBegan:Connect(function(input)
        if isPress(input) then
            state.Dragging = true
            state.Moved = false
            dragStart = input.Position
            startPosition = target.Position
            local connection
            connection = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    state.Dragging = false
                    if connection then
                        connection:Disconnect()
                    end
                end
            end)
        end
    end)

    handle.InputChanged:Connect(function(input)
        if isMove(input) then
            dragInput = input
        end
    end)

    track(UserInputService.InputChanged:Connect(function(input)
        if state.Dragging and input == dragInput then
            local delta = input.Position - dragStart
            if math.abs(delta.X) + math.abs(delta.Y) > 4 then
                state.Moved = true
            end
            target.Position = UDim2.new(
                startPosition.X.Scale, startPosition.X.Offset + delta.X,
                startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
        end
    end))

    return state
end

----------------------------------------------------------------------
-- ScreenGuis e botão de mostrar/ocultar
----------------------------------------------------------------------
local Library = {}
Library.Version = "2.0"

local Gui = New("ScreenGui", {
    Name = "Nousigi Hub GUI",
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    Enabled = false,
})
local NotiGui = New("ScreenGui", {
    Name = "Nousigi Hub Notification",
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local HideGui = New("ScreenGui", {
    Name = "Nousigi Hub Btn",
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

env.ReadyForGuiLoaded = false

local function logoSize(toggled)
    local size
    if toggled then
        size = env.T1 and 30 or 40
    else
        size = env.T1 and 25 or 30
    end
    return UDim2.new(0, size, 0, size)
end

local btnHide = New("TextButton", {
    Parent = HideGui,
    BackgroundTransparency = 1,
    Text = "",
    AnchorPoint = Vector2.new(0, 1),
    Size = UDim2.new(0, 50, 0, 50),
    Position = UDim2.new(0, 15, 1, -15),
})

local btnHideFrame = New("Frame", {
    Name = "dut dit",
    Parent = btnHide,
    AnchorPoint = Vector2.new(0, 1),
    Size = UDim2.new(0, 50, 0, 50),
    Position = UDim2.new(0, 0, 1, 0),
    BackgroundColor3 = WHITE,
    BackgroundTransparency = env.UIToggled and 0 or 0.25,
})
Corner(btnHideFrame, UDim.new(1, 0))

local imgHide = New("ImageLabel", {
    Parent = btnHide,
    Image = Theme("Logo Image"),
    BackgroundTransparency = 1,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = logoSize(env.UIToggled),
})

local hideDrag = makeDraggable(btnHide, btnHide)

Library.ToggleUI = function(state)
    if type(state) == "boolean" then
        env.UIToggled = state
    else
        env.UIToggled = not env.UIToggled
    end
    local on = env.UIToggled
    local fade = DisableAnimation and 0 or 0.25
    Tween(imgHide, fade, {Size = logoSize(on)})
    Tween(btnHideFrame, fade, {BackgroundTransparency = on and 0 or 0.25})
    Gui.Enabled = on
end

Library.DestroyUI = function()
    for connection in pairs(Connections) do
        pcall(function() connection:Disconnect() end)
        Connections[connection] = nil
    end
    for _, gui in ipairs({Gui, NotiGui, HideGui}) do
        pcall(function() gui:Destroy() end)
    end
    env.AllControls = {}
end
env.NousigiDestroy = Library.DestroyUI

btnHide.MouseButton1Click:Connect(function()
    if hideDrag.Moved then
        return -- foi um arrasto, não um clique
    end
    Library.ToggleUI()
end)

----------------------------------------------------------------------
-- Notificações
----------------------------------------------------------------------
local NotiContainer = New("Frame", {
    Name = "NotiContainer",
    Parent = NotiGui,
    AnchorPoint = Vector2.new(1, 1),
    BackgroundTransparency = 1,
    Position = UDim2.new(1, -5, 1, -5),
    Size = UDim2.new(0, 350, 1, -10),
})
New("UIListLayout", {
    Name = "NotiList",
    Parent = NotiContainer,
    SortOrder = Enum.SortOrder.LayoutOrder,
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
    Padding = UDim.new(0, 5),
})

Gui.Parent = CoreGui
NotiGui.Parent = CoreGui
HideGui.Parent = CoreGui

local function createNotification(Setting)
    if type(Setting) == "string" then
        Setting = {Title = Setting}
    end
    local title = tostring(Setting.Title or "")
    local description = tostring(Setting.Description or Setting.Desc or Setting.Content or "")
    local duration = tonumber(Setting.Duration or Setting.Timeshow or Setting.Delay) or 10
    local header = tostring(Setting.Header or Library.NotifyHeader or "Blox Fruits")

    local NotiFrame = New("Frame", {
        Name = "NotiFrame",
        Parent = NotiContainer,
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
    })
    local Noticontainer = New("Frame", {
        Name = "Noticontainer",
        Parent = NotiFrame,
        Position = UDim2.new(1, 0, 0, 0),
        Size = UDim2.new(1, 0, 1, 6),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme("Background 3 Color"),
    })
    Corner(Noticontainer, 4)

    local Topnoti = New("Frame", {
        Name = "Topnoti",
        Parent = Noticontainer,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 0, 0, 5),
        Size = UDim2.new(1, 0, 0, 25),
    })

    local logo = New("ImageLabel", {
        Name = "Ruafimg",
        Parent = Topnoti,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 5, 0, env.T1 and 5 or 0),
        Size = UDim2.new(0, env.T1 and 30 or 25, 0, env.T1 and 15 or 25),
        Image = Theme("Logo Image"),
    })
    Corner(logo, UDim.new(1, 0))

    New("TextLabel", {
        Name = "TextLabelNoti",
        Parent = Topnoti,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, env.T1 and 40 or 35, 0, 0),
        Size = UDim2.new(1, env.T1 and -40 or -35, 1, 0),
        Font = Enum.Font.GothamBold,
        TextSize = 14,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        RichText = true,
        TextColor3 = Theme("GUI Text Color"),
        Text = richTitle(header, title),
    })

    local CloseContainer = New("Frame", {
        Name = "CloseContainer",
        Parent = Topnoti,
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -4, 0.5, 0),
        Size = UDim2.new(0, 22, 0, 22),
    })
    local CloseImage = New("ImageLabel", {
        Name = "CloseImage",
        Parent = CloseContainer,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
        Image = "rbxassetid://3926305904",
        ImageRectOffset = Vector2.new(284, 4),
        ImageRectSize = Vector2.new(24, 24),
        ImageColor3 = Theme("Search Icon Color"),
    })
    local CloseButton = New("TextButton", {
        Parent = CloseContainer,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
        Font = Enum.Font.SourceSans,
        Text = "",
        TextSize = 14,
    })

    New("TextLabel", {
        Name = "TextColor",
        Parent = Noticontainer,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 10, 0, 35),
        Size = UDim2.new(1, -15, 0, 0),
        Font = Enum.Font.GothamBold,
        Text = description,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        RichText = true,
        TextColor3 = Theme("Text Color"),
        AutomaticSize = Enum.AutomaticSize.Y,
        TextWrapped = true,
    })

    local removing = false
    local function remove()
        if removing then
            return
        end
        removing = true
        local speed = Speed(1)
        Tween(Noticontainer, speed, {Position = UDim2.new(1, 0, 0, 0)})
        task.delay(speed + 0.05, function()
            NotiFrame:Destroy()
        end)
    end

    Tween(Noticontainer, Speed(1), {Position = UDim2.new(0, 0, 0, 0)})

    CloseButton.MouseEnter:Connect(function()
        Tween(CloseImage, Speed(1), {ImageColor3 = Theme("Search Icon Highlight Color")})
    end)
    CloseButton.MouseLeave:Connect(function()
        Tween(CloseImage, Speed(1), {ImageColor3 = Theme("Search Icon Color")})
    end)
    CloseButton.MouseButton1Click:Connect(remove)

    task.delay(duration, remove)
end

--- Exibe uma notificação. Compatibilidade: se getgenv().Config existir, as notificações ficam
--- desativadas, a menos que `bypass` seja true (comportamento do original).
function Library.Notify(self, Setting, bypass)
    if self ~= Library then
        Setting, bypass = self, Setting
    end
    if not env.Config or bypass then
        local ok, err = pcall(createNotification, Setting)
        if not ok then
            warn("[Nousigi UI] Notify: " .. tostring(err))
        end
    end
end

----------------------------------------------------------------------
-- Componentes reutilizáveis
----------------------------------------------------------------------

--- Linha padrão de um controle: Frame transparente + fundo "Background1" arredondado.
local function createRow(parent, name, height, layoutOrder)
    local Row = New("Frame", {
        Name = name,
        Parent = parent,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, height),
        LayoutOrder = layoutOrder or 0,
    })
    local Background = New("Frame", {
        Name = "Background1",
        Parent = Row,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(1, -10, 1, 0),
        BackgroundColor3 = Theme("Background 1 Color"),
        BackgroundTransparency = Theme("Background 1 Transparency"),
    })
    Corner(Background, 4)
    return Row, Background
end

local function rowTitle(parent, text, size)
    return New("TextLabel", {
        Name = "TextColor",
        Parent = parent,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 10, 0, 0),
        Size = size or UDim2.new(1, -10, 1, 0),
        Font = Enum.Font.GothamBlack,
        Text = text,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Theme("Text Color"),
    })
end

--- Slider genérico. Usado por AddSlider, AddDropdownSection:AddSlider e itens de dropdown no modo Slider.
--- cfg: Title, Min, Max, Default, Precise, Rounding, Step, Callback(valor), Parent, FrameName,
---      LayoutOrder, BGColor, BGTransparency, BGWidth, Compact
local function createSlider(cfg)
    local title = tostring(cfg.Title or "")
    local minValue = tonumber(cfg.Min) or 0
    local maxValue = tonumber(cfg.Max) or 100
    if maxValue <= minValue then
        maxValue = minValue + 1 -- evita divisão por zero
    end
    local rounding = tonumber(cfg.Rounding)
    local step = tonumber(cfg.Step)
    local compact = cfg.Compact
    local value

    local function normalize(v)
        v = math.clamp(tonumber(v) or minValue, minValue, maxValue)
        if step and step > 0 then
            v = minValue + math.floor((v - minValue) / step + 0.5) * step
        end
        if rounding then
            v = tonumber(string.format("%." .. math.floor(rounding) .. "f", v))
        elseif cfg.Precise then
            v = tonumber(string.format("%.1f", v))
        else
            v = math.floor(v + 0.5)
        end
        return math.clamp(v, minValue, maxValue)
    end

    local Frame = New("Frame", {
        Name = cfg.FrameName or title,
        Parent = cfg.Parent,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 50),
        LayoutOrder = cfg.LayoutOrder or 0,
    })
    Corner(Frame, 4)

    local Background = New("Frame", {
        Name = "Background1",
        Parent = Frame,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(1, cfg.BGWidth or -10, 1, 0),
        BackgroundColor3 = cfg.BGColor or Theme("Background 1 Color"),
        BackgroundTransparency = cfg.BGTransparency or Theme("Background 1 Transparency"),
    })
    Corner(Background, 4)

    New("TextLabel", {
        Name = "TextColor",
        Parent = Background,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 10, 0, 0),
        Size = compact and UDim2.new(0.65, -10, 0, 25) or UDim2.new(1, -10, 0, 25),
        Font = Enum.Font.GothamBlack,
        Text = title,
        TextSize = 14,
        RichText = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Theme("Text Color"),
    })

    local SliderBar = New("Frame", {
        Name = "SliderBar",
        Parent = Frame,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 14),
        Size = compact and UDim2.new(0.9, 0, 0, 6) or UDim2.new(1, -20, 0, 6),
        BackgroundColor3 = Theme("Background 2 Color"),
    })
    Corner(SliderBar, UDim.new(1, 0))

    local Bar = New("Frame", {
        Name = "Bar",
        Parent = SliderBar,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = Theme("Slider Line Color"),
    })
    Corner(Bar, UDim.new(1, 0))

    local SliderButton = New("TextButton", {
        Name = "SliderButton",
        Parent = SliderBar,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
        Font = Enum.Font.GothamBold,
        Text = "",
        TextSize = 14,
    })

    local BoxFrame = New("Frame", {
        Name = "Background2",
        Parent = Frame,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -10, 0, 5),
        Size = compact and UDim2.new(0.25, 0, 0, 25) or UDim2.new(0, 150, 0, 25),
        BackgroundColor3 = Theme("Background 2 Color"),
    })
    Corner(BoxFrame, 4)

    local Box = New("TextBox", {
        Name = "TextColor",
        Parent = BoxFrame,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
        Font = Enum.Font.GothamBold,
        Text = "",
        TextSize = 14,
        TextColor3 = Theme("Text Color"),
    })

    local function setValue(v, fire, force)
        v = normalize(v)
        if v == value and not force then
            Box.Text = tostring(v)
            return
        end
        value = v
        Bar.Size = UDim2.new((v - minValue) / (maxValue - minValue), 0, 1, 0)
        Box.Text = tostring(v)
        if fire then
            safeCall(cfg.Callback, v)
        end
    end

    local function updateFromX(x)
        local width = SliderBar.AbsoluteSize.X
        if width <= 0 then
            return
        end
        local percent = math.clamp((x - SliderBar.AbsolutePosition.X) / width, 0, 1)
        setValue(minValue + (maxValue - minValue) * percent, true)
    end

    SliderButton.MouseEnter:Connect(function()
        Tween(Bar, Speed(2), {BackgroundColor3 = Theme("Slider Highlight Color")})
    end)
    SliderButton.MouseLeave:Connect(function()
        Tween(Bar, Speed(2), {BackgroundColor3 = Theme("Slider Line Color")})
    end)

    -- O arrasto só escuta o movimento enquanto o botão está pressionado (o original mantinha
    -- uma conexão RenderStepped permanente por slider).
    SliderButton.InputBegan:Connect(function(input)
        if not isPress(input) then
            return
        end
        updateFromX(input.Position.X)
        local moveConnection = track(UserInputService.InputChanged:Connect(function(move)
            if move.UserInputType == Enum.UserInputType.MouseMovement or move == input then
                updateFromX(move.Position.X)
            end
        end))
        local endConnection
        endConnection = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                release(moveConnection)
                if endConnection then
                    endConnection:Disconnect()
                end
            end
        end)
    end)

    Box.FocusLost:Connect(function()
        local typed = tonumber(Box.Text)
        if typed then
            setValue(typed, true, true)
        else
            Box.Text = tostring(value) -- texto inválido: volta ao valor atual
        end
    end)

    setValue(tonumber(cfg.Default) or 0, false, true)

    local object = {Frame = Frame}
    function object.SetValue(a, b)
        setValue(unself(object, a, b), true, true)
    end
    function object.GetValue()
        return value
    end
    return object
end

--- Item clicável de uma lista de dropdown (single e multi).
local function createOptionItem(parent, key, text, selected, showCheck, onClick)
    local item = {Selected = selected}
    local Item = New("Frame", {
        Name = string.lower(tostring(key)),
        Parent = parent,
        BackgroundTransparency = 1,
        LayoutOrder = (selected and not showCheck) and 0 or 1,
        Size = UDim2.new(1, 0, 0, 25),
    })
    Corner(Item, 4)
    local Background = New("Frame", {
        Name = "SampleItemBG",
        Parent = Item,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = selected and Theme("Dropdown Selected Check Color") or WHITE,
        BackgroundTransparency = selected and 0.5 or 1,
    })
    Corner(Background, 4)
    New("TextLabel", {
        Name = "SampleItemTitle",
        Parent = Background,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 10, 0, 0),
        Size = UDim2.new(1, -40, 0, 25),
        Font = Enum.Font.GothamBlack,
        Text = text,
        TextColor3 = WHITE,
        TextSize = 14,
        TextStrokeTransparency = 0.5,
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    local Check = New("ImageButton", {
        Name = "SampleItemCheck",
        Parent = Background,
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundTransparency = 1,
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.new(0, 25, 0, 25),
        ZIndex = 2,
        Image = "rbxassetid://3926305904",
        ImageColor3 = Theme("Dropdown Selected Check Color"),
        ImageRectOffset = Vector2.new(312, 4),
        ImageRectSize = Vector2.new(24, 24),
        ImageTransparency = (showCheck and selected) and 0 or 1,
    })
    local Button = New("TextButton", {
        Name = "SampleItemButton",
        Parent = Item,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0),
        Font = Enum.Font.SourceSans,
        TextColor3 = Theme("Text Color"),
        TextSize = 14,
        TextTransparency = 1,
    })

    function item.Set(state)
        item.Selected = state
        if showCheck then
            Tween(Check, Speed(1), {ImageTransparency = state and 0 or 1})
        end
        Tween(Background, Speed(1), {
            BackgroundColor3 = state and Theme("Dropdown Selected Check Color") or WHITE,
            BackgroundTransparency = state and 0.5 or 1,
        })
    end

    Button.MouseEnter:Connect(function()
        if not item.Selected then
            Tween(Background, Speed(1), {BackgroundColor3 = WHITE, BackgroundTransparency = 0.7})
        end
    end)
    Button.MouseLeave:Connect(function()
        if not item.Selected then
            Tween(Background, Speed(1), {BackgroundColor3 = WHITE, BackgroundTransparency = 1})
        end
    end)
    Button.MouseButton1Click:Connect(function()
        onClick(item)
    end)

    return item
end

--- Casca comum aos dois tipos de dropdown (título/caixa de busca, seta, área rolável).
local function createDropdownShell(parent, name, title, search, bgTransparency, closedListHeight, layoutOrder)
    local Frame = New("Frame", {
        Name = name,
        Parent = parent,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 25),
        LayoutOrder = layoutOrder or 0,
    })
    local Background = New("Frame", {
        Name = "Background1",
        Parent = Frame,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(1, -10, 1, 0),
        ClipsDescendants = true,
        BackgroundColor3 = Theme("Background 1 Color"),
        BackgroundTransparency = bgTransparency,
    })
    Corner(Background, 4)

    local Top = New("Frame", {
        Name = "Background2",
        Parent = Background,
        Size = UDim2.new(1, 0, 0, 25),
        BackgroundColor3 = Theme("Background 2 Color"),
        BackgroundTransparency = Theme("Background 1 Transparency"),
    })
    Corner(Top, 4)

    local TitleBox = New(search and "TextBox" or "TextLabel", {
        Name = "TextColorPlaceholder",
        Parent = Top,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 10, 0, 0),
        Size = UDim2.new(1, -40, 1, 0),
        Font = Enum.Font.GothamBlack,
        Text = "",
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClipsDescendants = true,
        TextColor3 = Theme("Text Color"),
    })
    if search then
        TitleBox.PlaceholderColor3 = Theme("Placeholder Text Color")
        TitleBox.PlaceholderText = title
    else
        TitleBox.Text = title
    end

    local Arrow = New("ImageLabel", {
        Name = "ImgDrop",
        Parent = Top,
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -6, 0.5, 0),
        Size = UDim2.new(0, 15, 0, 15),
        Image = "rbxassetid://6954383209",
        ImageColor3 = Theme("Dropdown Icon Color"),
    })

    local Button = New("TextButton", {
        Name = "DropdownButton",
        Parent = Top,
        BackgroundTransparency = 1,
        Size = search and UDim2.new(0, 30, 0, 30) or UDim2.new(1, 0, 1, 0),
        Position = search and UDim2.new(1, -35, 0, 0) or UDim2.new(0, 0, 0, 0),
        Font = Enum.Font.GothamBold,
        Text = "",
        TextSize = 14,
    })

    local List = New("Frame", {
        Name = "Dropdownlisttt",
        Parent = Background,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 25),
        Size = UDim2.new(1, 0, 0, closedListHeight),
    })

    local Scroll = New("ScrollingFrame", {
        Name = "DropdownScroll",
        Parent = List,
        Active = true,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0),
        BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
        TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
        CanvasSize = UDim2.new(0, 0, 0, 0),
        ScrollBarThickness = 5,
        ScrollingEnabled = true,
        VerticalScrollBarInset = Enum.ScrollBarInset.Always,
    })

    local Container = New("Frame", {
        Name = "ScrollContainer",
        Parent = Scroll,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 5, 0, 5),
        Size = UDim2.new(1, -15, 1, -5),
    })
    local ContainerList = New("UIListLayout", {
        Name = "ScrollContainerList",
        Parent = Container,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 5),
    })
    ContainerList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        Scroll.CanvasSize = UDim2.new(0, 0, 0, 10 + ContainerList.AbsoluteContentSize.Y + 5)
    end)

    return {
        Frame = Frame,
        TitleBox = TitleBox,
        Arrow = Arrow,
        Button = Button,
        List = List,
        Container = Container,
    }
end

local function animateDropdown(shell, isOpen, listHeight, extra)
    local speed = Speed(2)
    Tween(shell.List, speed, {Size = UDim2.new(1, 0, 0, isOpen and listHeight or 0)})
    Tween(shell.Frame, speed, {Size = UDim2.new(1, 0, 0, isOpen and (listHeight + extra) or 25)})
    Tween(shell.Arrow, speed, {Rotation = isOpen and 90 or 0})
end

----------------------------------------------------------------------
-- Janela
----------------------------------------------------------------------
function Library.CreateWindow(self, Setting)
    if self ~= Library then
        Setting = self
    end
    Setting = Setting or {}

    local TitleNameMain = Setting.Title or "Blox Fruits"
    env.MainDesc = Setting.Desc or Setting.Subtitle or ""
    if Setting.Image then
        env.UIColor["Logo Image"] = Setting.Image
        imgHide.Image = Setting.Image
    end
    if Setting.Header then
        Library.NotifyHeader = Setting.Header
    end

    local controls = {} -- controles desta janela (usado na busca)
    local tabs = {}

    local Main = New("Frame", {
        Name = "Main",
        BackgroundTransparency = 1,
        Position = UDim2.new(0.5, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.new(0, 629, 0, 359),
    })
    makeDraggable(Main, Main)

    local MainContainer = New("Frame", {
        Name = "MainContainer",
        Parent = Main,
        BackgroundColor3 = Theme("Background Main Color"),
        Size = UDim2.new(1, 0, 1, 0),
    })
    Corner(MainContainer, 5)
    New("UIStroke", {Parent = MainContainer, Thickness = 1, Color = Theme("Stroke Color")})
    New("UIGradient", {
        Parent = MainContainer,
        Color = ColorSequence.new{
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 200, 200)),
        },
        Rotation = 90,
        Transparency = NumberSequence.new{
            NumberSequenceKeypoint.new(0, 0.92),
            NumberSequenceKeypoint.new(1, 0.92),
        },
    })

    New("ImageLabel", {
        Name = "Shadow",
        Parent = Main,
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(1, 40, 1, 40),
        ZIndex = 0,
        Image = "rbxassetid://5028857084",
        ImageTransparency = 0.35,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(24, 24, 276, 276),
    })

    local Content = New("Frame", {
        Name = "Concacontainer",
        Parent = MainContainer,
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Position = UDim2.new(0, 0, 0, 30),
        Size = UDim2.new(1, 0, 1, -30),
    })
    local ContentMain = New("Frame", {
        Name = "Concacmain",
        Parent = Content,
        BackgroundTransparency = 1,
        Selectable = true,
        Size = UDim2.new(1, 0, 1, 0),
    })

    -- Barra superior
    local TopMain = New("Frame", {
        Name = "TopMain",
        Parent = MainContainer,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 25),
    })
    New("Frame", {
        Name = "TopStroke",
        Parent = TopMain,
        BackgroundColor3 = Theme("Stroke Color"),
        BackgroundTransparency = 0.6,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 1, -1),
        Size = UDim2.new(1, 0, 0, 1),
    })
    New("ImageLabel", {
        Name = "Ruafimg",
        Parent = TopMain,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 5, 0, 0),
        Size = UDim2.new(0, 25, 0, 25),
        Image = Theme("Logo Image"),
    })
    New("TextLabel", {
        Name = "TextLabelMain",
        Parent = TopMain,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 220, 0, 0),
        Size = UDim2.new(1, -225, 1, 0), -- antes (1,-35): o texto ultrapassava a borda direita
        Font = Enum.Font.GothamBold,
        RichText = true,
        TextSize = 16,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Theme("GUI Text Color"),
        Text = richTitle(TitleNameMain, env.MainDesc),
    })

    -- Barra lateral (abas + busca global)
    local PageControl = New("Frame", {
        Name = "Background1",
        Parent = ContentMain,
        Position = UDim2.new(0, 5, 0, 0),
        Size = UDim2.new(0, 180, 0, 325),
        BackgroundColor3 = Theme("Background 1 Color"),
        BackgroundTransparency = Theme("Background 1 Transparency"),
    })
    New("UIStroke", {Parent = PageControl, Color = Theme("Stroke Color"), Thickness = 1})
    New("UIGradient", {
        Parent = PageControl,
        Color = ColorSequence.new{
            ColorSequenceKeypoint.new(0, Theme("Background 1 Color")),
            ColorSequenceKeypoint.new(1, Theme("Background 2 Color")),
        },
        Rotation = 90,
        Transparency = NumberSequence.new{
            NumberSequenceKeypoint.new(0, 0.06),
            NumberSequenceKeypoint.new(1, 0.12),
        },
    })
    Corner(PageControl, 4)

    local ControlList = New("ScrollingFrame", {
        Name = "ControlList",
        Parent = PageControl,
        Active = true,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 30),
        Size = UDim2.new(1, -5, 1, -30),
        BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
        TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
        CanvasSize = UDim2.new(0, 0, 0, 0),
        ScrollBarThickness = 5,
    })
    local ControlListLayout = New("UIListLayout", {
        Parent = ControlList,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 5),
    })
    ControlListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        ControlList.CanvasSize = UDim2.new(0, 0, 0, ControlListLayout.AbsoluteContentSize.Y + 5)
    end)

    local GlobalSearchFrame = New("Frame", {
        Name = "PageSearch",
        Parent = PageControl,
        AnchorPoint = Vector2.new(1, 0),
        BackgroundColor3 = Theme("Background 2 Color"),
        Position = UDim2.new(1, -5, 0, 5),
        Size = UDim2.new(0, 170, 0, 25),
        ClipsDescendants = true,
    })
    Corner(GlobalSearchFrame, 4)
    local GlobalSearchIconFrame = New("Frame", {
        Name = "SearchFrame",
        Parent = GlobalSearchFrame,
        BackgroundTransparency = 1,
        Size = UDim2.new(0, 25, 1, 0),
    })
    New("ImageLabel", {
        Name = "SearchIcon",
        Parent = GlobalSearchIconFrame,
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(0, 16, 0, 16),
        Image = "rbxassetid://8154282545",
        ImageColor3 = Theme("Search Icon Color"),
    })
    local GlobalSearchBox = New("TextBox", {
        Name = "SearchBox",
        Parent = GlobalSearchFrame,
        Active = true,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 30, 0, 0),
        Size = UDim2.new(1, -30, 1, 0),
        Font = Enum.Font.GothamBold,
        PlaceholderColor3 = Theme("Placeholder Text Color"),
        PlaceholderText = "Search section or Function...",
        Text = "",
        TextColor3 = Theme("Text Color"),
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
    })

    -- Área das páginas
    local MainPage = New("Frame", {
        Name = "MainPage",
        Parent = ContentMain,
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Position = UDim2.new(0, 190, 0, 0),
        Size = UDim2.new(0, 435, 0, 325),
    })
    local UIPage = New("UIPageLayout", {
        Name = "UIPage",
        Parent = MainPage,
        FillDirection = Enum.FillDirection.Vertical,
        SortOrder = Enum.SortOrder.LayoutOrder,
        EasingDirection = Enum.EasingDirection.InOut,
        EasingStyle = Enum.EasingStyle.Quart,
        Padding = UDim.new(0, 10),
        TweenTime = Speed(1),
    })

    ----------------------------------------------------------------
    -- Busca global (barra lateral)
    ----------------------------------------------------------------
    local function applyGlobalSearch(text)
        text = string.lower(text or "")

        if text == "" then
            for _, control in ipairs(controls) do
                control.TabButton.Visible = true
                control.Section.Visible = true
                control.Element.Visible = true
            end
            for _, tab in ipairs(tabs) do
                tab.Control.Visible = true
            end
            return
        end

        for _, control in ipairs(controls) do
            control.Section.Visible = false
            control.Element.Visible = false
        end
        for _, tab in ipairs(tabs) do
            tab.Control.Visible = false
        end

        -- Mostra o controle se o nome dele ou o da seção contém o texto.
        for _, control in ipairs(controls) do
            if plainFind(control.Name, text) or plainFind(control.SectionName, text) then
                control.Element.Visible = true
                control.Section.Visible = true
                control.TabButton.Visible = true
            end
        end
    end

    GlobalSearchBox:GetPropertyChangedSignal("Text"):Connect(function()
        applyGlobalSearch(GlobalSearchBox.Text)
    end)

    ----------------------------------------------------------------
    -- Abas
    ----------------------------------------------------------------
    local currentTab
    local Main_Function = {}

    local function selectTab(tab)
        if currentTab == tab then
            return
        end
        currentTab = tab
        for _, other in ipairs(tabs) do
            other.Container.Visible = (other == tab)
            Tween(other.Indicator, Speed(1), {BackgroundTransparency = (other == tab) and 0 or 1})
        end
        UIPage:JumpTo(tab.Container)
    end

    function Main_Function.AddTab(self, TabName)
        if self ~= Main_Function then
            TabName = self
        end
        local Page_Name = tostring(TabName)
        local tabIndex = #tabs + 1

        -- Botão da aba na barra lateral
        local TabControl = New("Frame", {
            Name = Page_Name .. "_Control",
            Parent = ControlList,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -10, 0, 25),
            LayoutOrder = tabIndex - 1,
        })
        local TabInner = New("Frame", {
            Parent = TabControl,
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 5, 0, 0),
            Size = UDim2.new(1, -5, 1, 0),
        })
        Corner(TabInner, 4)
        local Line = New("Frame", {
            Name = "Line",
            Parent = TabInner,
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.new(0, 14, 1, 0),
        })
        local Indicator = New("Frame", {
            Name = "PageInLine",
            Parent = Line,
            AnchorPoint = Vector2.new(0.5, 0.5),
            BorderSizePixel = 0,
            Position = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(1, -10, 1, -10),
            BackgroundColor3 = Theme("Page Selected Color"),
            BackgroundTransparency = 1,
        })
        New("UICorner", {Parent = Indicator})
        local TabTitleContainer = New("Frame", {
            Name = "TabTitleContainer",
            Parent = TabInner,
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 15, 0, 0),
            Size = UDim2.new(1, -15, 1, 0),
        })
        New("TextLabel", {
            Name = "GUITextColor",
            Parent = TabTitleContainer,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 1, 0),
            Font = Enum.Font.GothamBold,
            Text = Page_Name,
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = Theme("GUI Text Color"),
        })
        local TabButton = New("TextButton", {
            Name = "PageButton",
            Parent = TabControl,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 1, 0),
            Font = Enum.Font.SourceSans,
            Text = "",
            TextSize = 14,
        })

        -- Página
        local PageContainer = New("Frame", {
            Name = "Page" .. tabIndex,
            Parent = MainPage,
            BackgroundColor3 = Theme("Background 1 Color"),
            BackgroundTransparency = Theme("Background 1 Transparency"),
            Position = UDim2.new(0, 190, 0, 30),
            Size = UDim2.new(0, 435, 0, 325),
            LayoutOrder = tabIndex - 1,
        })
        Corner(PageContainer, 4)
        New("TextLabel", {
            Name = "GUITextColor",
            Parent = PageContainer,
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 5, 0, 0),
            Size = UDim2.new(1, 0, 0, 25),
            Font = Enum.Font.GothamBold,
            Text = Page_Name,
            TextSize = 16,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = Theme("GUI Text Color"),
        })

        local PageList = New("ScrollingFrame", {
            Name = "PageList",
            Parent = PageContainer,
            Active = true,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.new(0, 5, 0, 30),
            Size = UDim2.new(1, -10, 1, -30),
            BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
            TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
            ScrollBarThickness = 5,
            ScrollingEnabled = true,
            VerticalScrollBarInset = Enum.ScrollBarInset.Always,
        })
        local PageListLayout = New("UIListLayout", {
            Name = "Pagelistlayout",
            Parent = PageList,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 5),
        })
        PageListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            PageList.CanvasSize = UDim2.new(0, 0, 0, PageListLayout.AbsoluteContentSize.Y)
        end)

        -- Busca da página (ícone que expande)
        local PageSearch = New("Frame", {
            Name = "Page Search",
            Parent = PageContainer,
            AnchorPoint = Vector2.new(1, 0),
            BackgroundColor3 = Theme("Background 2 Color"),
            Position = UDim2.new(1, -5, 0, 5),
            Size = UDim2.new(0, 20, 0, 20),
            ClipsDescendants = true,
        })
        Corner(PageSearch, 2)
        local SearchFrame = New("Frame", {
            Name = "SearchFrame",
            Parent = PageSearch,
            BackgroundTransparency = 1,
            Size = UDim2.new(0, 20, 0, 20),
        })
        local SearchIcon = New("ImageLabel", {
            Name = "SearchIcon",
            Parent = SearchFrame,
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Position = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0, 16, 0, 16),
            Image = "rbxassetid://8154282545",
            ImageColor3 = Theme("Search Icon Color"),
        })
        local SearchButton = New("TextButton", {
            Name = "Search Button",
            Parent = SearchFrame,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 1, 0),
            Font = Enum.Font.SourceSans,
            Text = "",
            TextSize = 14,
        })
        local SearchBox = New("TextBox", {
            Name = "Search Box",
            Parent = PageSearch,
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 30, 0, 0),
            Size = UDim2.new(1, -30, 1, 0),
            Font = Enum.Font.GothamBold,
            Text = "",
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            PlaceholderText = "Search Section name",
            PlaceholderColor3 = Theme("Placeholder Text Color"),
            TextColor3 = Theme("Text Color"),
        })

        local searchOpen = false
        SearchButton.MouseEnter:Connect(function()
            Tween(SearchIcon, Speed(3), {ImageColor3 = Theme("Search Icon Highlight Color")})
        end)
        SearchButton.MouseLeave:Connect(function()
            Tween(SearchIcon, Speed(3), {ImageColor3 = Theme("Search Icon Color")})
        end)
        SearchButton.MouseButton1Click:Connect(function()
            searchOpen = not searchOpen
            Tween(PageSearch, Speed(2), {
                Size = searchOpen and UDim2.new(0, 175, 0, 20) or UDim2.new(0, 20, 0, 20),
            })
        end)
        SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
            local query = SearchBox.Text
            for _, child in ipairs(PageList:GetChildren()) do
                if not child:IsA("UIListLayout") then
                    child.Visible = plainFind(child.Name, query)
                end
            end
        end)

        local tab = {
            Name = Page_Name,
            Control = TabControl,
            Container = PageContainer,
            Indicator = Indicator,
        }
        table.insert(tabs, tab)
        TabButton.MouseButton1Click:Connect(function()
            selectTab(tab)
        end)
        if tabIndex == 1 then
            currentTab = tab
            Indicator.BackgroundTransparency = 0
        end

        ------------------------------------------------------------
        -- Seções
        ------------------------------------------------------------
        local pageFunction = {}
        local pageOrder = 0

        function pageFunction:AddSection(Section_Name, Toggleable, SectionGap, SectionColor)
            Section_Name = tostring(Section_Name or "")
            Toggleable = Toggleable or false
            pageOrder = pageOrder + 1

            local Section = New("Frame", {
                Name = Section_Name .. "_Dot",
                Parent = PageList,
                Size = UDim2.new(1, -5, 0, 30),
                BackgroundColor3 = Theme("Background 3 Color"),
                BackgroundTransparency = 0.25,
                ClipsDescendants = true,
                LayoutOrder = pageOrder,
            })
            New("UIStroke", {Parent = Section, Color = Theme("Stroke Color"), Thickness = 1})
            New("UIGradient", {
                Parent = Section,
                Color = ColorSequence.new{
                    ColorSequenceKeypoint.new(0, Theme("Background 2 Color")),
                    ColorSequenceKeypoint.new(1, Theme("Background 3 Color")),
                },
                Rotation = 90,
                Transparency = NumberSequence.new{
                    NumberSequenceKeypoint.new(0, 0.05),
                    NumberSequenceKeypoint.new(1, 0.15),
                },
            })
            Corner(Section, 4)

            local Topsec = New("Frame", {
                Name = "Topsec",
                Parent = Section,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 30),
                LayoutOrder = 0,
            })
            New("TextLabel", {
                Name = "Sectiontitle",
                Parent = Topsec,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 1, 0),
                Font = Enum.Font.GothamBold,
                Text = Section_Name,
                TextSize = 14,
                TextColor3 = Theme("Section Text Color"),
            })
            local Linesec = New("Frame", {
                Name = "Linesec",
                Parent = Topsec,
                AnchorPoint = Vector2.new(0.5, 1),
                BorderSizePixel = 0,
                Position = UDim2.new(0.5, 0, 1, -2),
                Size = UDim2.new(1, -10, 0, 2),
                BackgroundColor3 = SectionColor or Theme("Section Underline Color"),
            })
            New("ImageLabel", {
                Name = "LineShadow",
                Parent = Linesec,
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Position = UDim2.new(0.5, 0, 0.5, 0),
                Size = UDim2.new(1, 8, 1, 8),
                ZIndex = 0,
                Image = "rbxassetid://5028857084",
                ImageTransparency = 0.6,
                ScaleType = Enum.ScaleType.Slice,
                SliceCenter = Rect.new(24, 24, 276, 276),
            })
            New("UIGradient", {
                Parent = Linesec,
                Transparency = NumberSequence.new{
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(0.5, 0),
                    NumberSequenceKeypoint.new(0.51, 0.02),
                    NumberSequenceKeypoint.new(1, 1),
                },
            })

            local SectionList = New("UIListLayout", {
                Name = "SectionList",
                Parent = Section,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 5),
            })

            local sectionOpen = false
            local function contentHeight()
                return SectionList.AbsoluteContentSize.Y + 5
            end

            if Toggleable then
                local VisibilityFrame = New("Frame", {
                    Name = "VisibilitySectionFrame",
                    Parent = Topsec,
                    AnchorPoint = Vector2.new(1, 0.5),
                    BackgroundColor3 = Color3.fromRGB(30, 30, 30),
                    BorderSizePixel = 0,
                    Position = UDim2.new(1, -5, 0.5, 0),
                    Size = UDim2.new(0, 20, 0, 20),
                })
                Corner(VisibilityFrame, 4)
                local function eyeIcon(name, offsetX, transparency)
                    return New("ImageButton", {
                        Name = name,
                        Parent = VisibilityFrame,
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        LayoutOrder = 4,
                        Position = UDim2.new(0.5, 0, 0.5, 0),
                        Size = UDim2.new(1, -4, 1, -4),
                        ZIndex = 2,
                        Image = "rbxassetid://3926307971",
                        ImageRectOffset = Vector2.new(offsetX, 44),
                        ImageRectSize = Vector2.new(36, 36),
                        ImageTransparency = transparency,
                    })
                end
                local eyeOn = eyeIcon("visibility", 84, 1)
                local eyeOff = eyeIcon("visibility_off", 564, 0)
                local VisibilityButton = New("TextButton", {
                    Name = "VisibilityButton",
                    Parent = Topsec,
                    AnchorPoint = Vector2.new(1, 0.5),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Font = Enum.Font.SourceSans,
                    Text = "",
                    TextSize = 14,
                    ZIndex = 2,
                    Position = UDim2.new(1, -5, 0.5, 0),
                    Size = UDim2.new(0, 20, 0, 20),
                })
                VisibilityButton.MouseButton1Down:Connect(function()
                    sectionOpen = not sectionOpen
                    local half = Speed(1) / 2
                    Tween(eyeOn, half, {ImageTransparency = sectionOpen and 0 or 1})
                    Tween(eyeOff, half, {ImageTransparency = sectionOpen and 1 or 0})
                    Tween(Section, Speed(1), {
                        Size = UDim2.new(1, -5, 0, sectionOpen and contentHeight() or 30),
                    })
                end)
            end

            if SectionGap then
                pageOrder = pageOrder + 1
                New("Frame", {
                    Name = "SectionGap",
                    Parent = PageList,
                    Size = UDim2.new(1, -5, 0, 30),
                    ClipsDescendants = true,
                    BackgroundTransparency = 1,
                    LayoutOrder = pageOrder,
                })
            end

            SectionList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                if not Toggleable then
                    Section.Size = UDim2.new(1, -5, 0, contentHeight())
                elseif sectionOpen then
                    Tween(Section, Speed(1), {Size = UDim2.new(1, -5, 0, contentHeight())})
                end
            end)

            local sectionFunction = {}
            local controlOrder = 0

            local function nextOrder()
                controlOrder = controlOrder + 1
                return controlOrder
            end

            local function register(name, element)
                local data = {
                    Name = name,
                    Section = Section,
                    Element = element,
                    SectionName = Section_Name,
                    TabName = Page_Name,
                    TabButton = TabControl,
                }
                table.insert(controls, data)
                table.insert(env.AllControls, data)
            end

            --------------------------------------------------------
            -- Toggle
            --------------------------------------------------------
            function sectionFunction:AddToggle(idk, Setting)
                if type(idk) == "table" and Setting == nil then
                    Setting = idk
                end
                Setting = Setting or {}
                local Title = tostring(Setting.Text or Setting.Title or "")
                local Desc = Setting.Desc or Setting.Description
                local State = Setting.Default
                if State == nil then
                    State = false
                end
                local Callback = Setting.Callback

                local ToggleFrame = New("Frame", {
                    Name = "ToggleFrame",
                    Parent = Section,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    LayoutOrder = nextOrder(),
                })
                local TogFrame1 = New("Frame", {
                    Name = "TogFrame1",
                    Parent = ToggleFrame,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,
                    Position = UDim2.new(0.5, 0, 0.5, 0),
                    Size = UDim2.new(1, -10, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                })
                local checkbox = New("ImageLabel", {
                    Name = "checkbox",
                    Parent = TogFrame1,
                    AnchorPoint = Vector2.new(1, 0.5),
                    BackgroundTransparency = 1,
                    Position = UDim2.new(1, -5, 0.5, 3),
                    Size = UDim2.new(0, 25, 0, 25),
                    Image = "rbxassetid://4552505888",
                    ImageColor3 = Theme("Toggle Border Color"),
                })
                local check = New("Frame", {
                    Name = "check",
                    Parent = checkbox,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundColor3 = Theme("Toggle Fill Color"),
                    Position = UDim2.new(0.5, 0, 0.5, 0),
                    Size = State and UDim2.new(0.5, 0, 0.5, 0) or UDim2.new(0, 0, 0, 0),
                })

                local titleY = 5
                if Desc then
                    titleY = 0
                    New("TextLabel", {
                        Name = "ToggleDesc",
                        Parent = TogFrame1,
                        BackgroundTransparency = 1,
                        Position = UDim2.new(0, 15, 0, 20),
                        Size = UDim2.new(1, -50, 0, 0),
                        Font = Enum.Font.GothamBlack,
                        Text = tostring(Desc),
                        TextSize = 13,
                        TextWrapped = true,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        RichText = true,
                        AutomaticSize = Enum.AutomaticSize.Y,
                        TextColor3 = Theme("Toggle Desc Color"),
                    })
                end
                New("TextLabel", {
                    Name = "TextColor",
                    Parent = TogFrame1,
                    BackgroundTransparency = 1,
                    Position = UDim2.new(0, 10, 0, titleY),
                    Size = UDim2.new(1, -10, 0, 20),
                    Font = Enum.Font.GothamBlack,
                    Text = Title,
                    TextSize = 14,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextYAlignment = Enum.TextYAlignment.Center,
                    RichText = true,
                    AutomaticSize = Enum.AutomaticSize.Y,
                    TextColor3 = Theme("Text Color"),
                })
                local ToggleBg = New("Frame", {
                    Name = "Background1",
                    Parent = TogFrame1,
                    Size = UDim2.new(1, 0, 1, 6),
                    ZIndex = 0,
                    BackgroundColor3 = Theme("Background 1 Color"),
                    BackgroundTransparency = Theme("Background 1 Transparency"),
                })
                Corner(ToggleBg, 4)
                local ToggleButton = New("TextButton", {
                    Name = "ToggleButton",
                    Parent = TogFrame1,
                    BackgroundTransparency = 1,
                    AnchorPoint = Vector2.new(1, 0.5),
                    Size = UDim2.new(0, 25, 0, 25),
                    Position = UDim2.new(1, -5, 0.5, 3),
                    Font = Enum.Font.SourceSans,
                    Text = "",
                    TextSize = 14,
                })
                New("UIListLayout", {
                    Name = "ToggleList",
                    Parent = ToggleFrame,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 5),
                })

                local function setState(value, fire)
                    State = value and true or false
                    Tween(check, Speed(1), {
                        Size = State and UDim2.new(0.5, 0, 0.5, 0) or UDim2.new(0, 0, 0, 0),
                    })
                    if fire then
                        safeCall(Callback, State)
                    end
                end

                ToggleButton.MouseButton1Down:Connect(function()
                    setState(not State, true)
                end)

                local toggleFunction = {}
                function toggleFunction.SetStage(a, b)
                    local value = unself(toggleFunction, a, b)
                    if (value and true or false) ~= State then
                        setState(value, true)
                    end
                end
                toggleFunction.SetValue = toggleFunction.SetStage
                function toggleFunction.GetState()
                    return State
                end
                toggleFunction.GetValue = toggleFunction.GetState

                register(Title, ToggleFrame)
                safeCall(Callback, State) -- valor inicial, como no original
                return toggleFunction
            end

            --------------------------------------------------------
            -- Button
            --------------------------------------------------------
            function sectionFunction:AddButton(Setting, ExtraCallback)
                if type(Setting) == "string" then
                    Setting = {Title = Setting}
                end
                Setting = Setting or {}
                local Title = tostring(Setting.Title or Setting.Text or "")
                local Callback = Setting.Callback or Setting.Func or ExtraCallback
                local ButtonText = tostring(Setting.ButtonText or "Click")
                local baseColor = Theme("Button Color")

                local ButtonFrame = New("Frame", {
                    Name = "Button",
                    Parent = Section,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 40),
                    LayoutOrder = nextOrder(),
                })
                local RowBG = New("Frame", {
                    Name = "RowBG",
                    Parent = ButtonFrame,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundColor3 = Theme("Background 1 Color"),
                    BackgroundTransparency = Theme("Background 1 Transparency"),
                    Position = UDim2.new(0.5, 0, 0.5, 0),
                    Size = UDim2.new(1, -10, 1, 0),
                })
                Corner(RowBG, 10)
                local RowHover = New("Frame", {
                    Name = "RowHover",
                    Parent = RowBG,
                    BackgroundColor3 = Theme("Background 2 Color"),
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 1, 0),
                    ZIndex = 2,
                })
                Corner(RowHover, 10)
                local TitleLabel = New("TextLabel", {
                    Name = "TextColor",
                    Parent = RowBG,
                    BackgroundTransparency = 1,
                    Position = UDim2.new(0, 12, 0, 0),
                    Size = UDim2.new(1, -110, 1, 0),
                    Font = Enum.Font.GothamBold,
                    Text = Title,
                    TextColor3 = Theme("GUI Text Color"),
                    TextSize = 14,
                    TextStrokeTransparency = 0.85,
                    TextXAlignment = Enum.TextXAlignment.Left,
                })

                local ClickArea = New("Frame", {
                    Name = "ClickArea",
                    Parent = RowBG,
                    AnchorPoint = Vector2.new(1, 0.5),
                    BackgroundColor3 = baseColor,
                    Position = UDim2.new(1, -8, 0.5, 0),
                    Size = UDim2.new(0, 94, 0, 30),
                    ClipsDescendants = true, -- impede o ripple de vazar
                })
                local clickCorner = Corner(ClickArea, 12)
                New("UIGradient", {
                    Parent = ClickArea,
                    Color = ColorSequence.new{
                        ColorSequenceKeypoint.new(0, baseColor:Lerp(WHITE, 0.15)),
                        ColorSequenceKeypoint.new(0.4, baseColor),
                        ColorSequenceKeypoint.new(0.6, baseColor:Lerp(Color3.fromRGB(0, 0, 0), 0.08)),
                        ColorSequenceKeypoint.new(1, baseColor:Lerp(Color3.fromRGB(0, 0, 0), 0.16)),
                    },
                    Rotation = 90,
                })
                New("ImageLabel", {
                    Parent = ClickArea,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,
                    Position = UDim2.new(0.5, 0, 0.5, 0),
                    Size = UDim2.new(1, 14, 1, 14),
                    ZIndex = 0,
                    Image = "rbxassetid://5028857084",
                    ImageTransparency = 0.7,
                    ScaleType = Enum.ScaleType.Slice,
                    SliceCenter = Rect.new(24, 24, 276, 276),
                })
                local Shine = New("Frame", {
                    Parent = ClickArea,
                    AnchorPoint = Vector2.new(0.5, 0),
                    BackgroundColor3 = WHITE,
                    BackgroundTransparency = 0.8,
                    Position = UDim2.new(0.5, 0, 0, 2),
                    Size = UDim2.new(1, -6, 0, 10),
                    ZIndex = 2,
                })
                Corner(Shine, 10)
                local Scale = New("UIScale", {Parent = ClickArea, Scale = 1})
                local ClickButton = New("TextButton", {
                    Name = "Button",
                    Parent = ClickArea,
                    Active = true,
                    AutoButtonColor = false,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 1, 0),
                    Font = Enum.Font.GothamBold,
                    Text = ButtonText,
                    TextColor3 = Theme("Button Text Color"),
                    TextSize = 13,
                })

                ClickButton.MouseEnter:Connect(function()
                    Tween(Scale, 0.12, {Scale = 1.05}, Enum.EasingStyle.Sine)
                end)
                ClickButton.MouseLeave:Connect(function()
                    Tween(Scale, 0.12, {Scale = 1}, Enum.EasingStyle.Sine)
                end)

                ClickButton.MouseButton1Down:Connect(function()
                    -- ripple que expande do centro
                    local ripple = New("Frame", {
                        Parent = ClickArea,
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Position = UDim2.new(0.5, 0, 0.5, 0),
                        Size = UDim2.new(0, 0, 0, 0),
                        BackgroundColor3 = WHITE,
                        BackgroundTransparency = 0.6,
                        ZIndex = 20,
                    })
                    Corner(ripple, clickCorner.CornerRadius)
                    local rippleTween = Tween(ripple, 0.35, {
                        Size = UDim2.new(1, 0, 1, 0),
                        BackgroundTransparency = 1,
                    }, Enum.EasingStyle.Quad)
                    rippleTween.Completed:Connect(function()
                        ripple:Destroy()
                    end)

                    safeCall(Callback)
                end)

                local buttonFunction = {}
                function buttonFunction:SetTitle(text)
                    TitleLabel.Text = tostring(text)
                end

                register(Title, ButtonFrame)
                return buttonFunction
            end

            --------------------------------------------------------
            -- Label
            --------------------------------------------------------
            function sectionFunction:AddLabel(text)
                local Title = tostring(text or "")

                local LabelFrame = New("Frame", {
                    Name = "LabelFrame",
                    Parent = Section,
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 0),
                    LayoutOrder = nextOrder(),
                })
                local LabelBG = New("Frame", {
                    Name = "LabelBG",
                    Parent = LabelFrame,
                    AnchorPoint = Vector2.new(0.5, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = Theme("Background 2 Color"),
                    BackgroundTransparency = 0.25,
                    Position = UDim2.new(0.5, 0, 0, 0),
                    Size = UDim2.new(1, -10, 0, 0),
                })
                Corner(LabelBG, 6)
                New("UIPadding", {
                    Parent = LabelBG,
                    PaddingTop = UDim.new(0, 6),
                    PaddingBottom = UDim.new(0, 6),
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12),
                })
                local TextLabel = New("TextLabel", {
                    Name = "TextColor",
                    Parent = LabelBG,
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 0),
                    Font = Enum.Font.GothamMedium,
                    Text = Title,
                    TextColor3 = Theme("Text Color"),
                    TextSize = 14,
                    TextStrokeTransparency = 0.85,
                    TextWrapped = true,
                    TextXAlignment = Enum.TextXAlignment.Left,
                })

                local labelFunction = {}
                function labelFunction.SetText(a, b)
                    TextLabel.Text = tostring(unself(labelFunction, a, b))
                end
                function labelFunction.SetColor(a, b)
                    TextLabel.TextColor3 = unself(labelFunction, a, b)
                end
                function labelFunction.GetText()
                    return TextLabel.Text
                end

                register(Title, LabelFrame)
                return labelFunction
            end

            --------------------------------------------------------
            -- Slider
            --------------------------------------------------------
            function sectionFunction:AddSlider(Setting, Extra)
                if type(Setting) == "string" and type(Extra) == "table" then
                    Setting = Extra
                end
                Setting = Setting or {}
                local Title = tostring(Setting.Text or Setting.Title or "")
                local Callback = Setting.Callback

                local slider = createSlider({
                    Title = Title,
                    Min = Setting.Min,
                    Max = Setting.Max,
                    Default = Setting.Default,
                    Precise = Setting.Precise,
                    Rounding = Setting.Rouding or Setting.Rounding, -- "Rouding" é a grafia usada pelo original
                    Step = Setting.Step,
                    Callback = Callback,
                    Parent = Section,
                    FrameName = Title .. "buda",
                    LayoutOrder = nextOrder(),
                })

                register(Title, slider.Frame)
                safeCall(Callback, slider.GetValue()) -- valor inicial, como no original
                return {
                    SetValue = slider.SetValue,
                    GetValue = slider.GetValue,
                }
            end

            --------------------------------------------------------
            -- Input
            --------------------------------------------------------
            function sectionFunction:AddInput(idk, Setting)
                if type(idk) == "table" and Setting == nil then
                    Setting = idk
                end
                Setting = Setting or {}
                local TitleText = tostring(Setting.Text or Setting.Title or "")
                local Placeholder = tostring(Setting.Placeholder or "") -- antes mostrava "nil"
                local Default = Setting.Default
                local NumberOnly = Setting.Numeric or false
                local Callback = Setting.Callback

                local Row, Background = createRow(Section, "BoxFrame", 60, nextOrder())
                New("TextLabel", {
                    Name = "TextColor",
                    Parent = Background,
                    BackgroundTransparency = 1,
                    Position = UDim2.new(0, 10, 0, 0),
                    Size = UDim2.new(1, -10, 0.5, 0),
                    Font = Enum.Font.GothamBlack,
                    Text = TitleText,
                    TextSize = 14,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextColor3 = Theme("Text Color"),
                })
                local BoxHolder = New("Frame", {
                    Name = "Background2",
                    Parent = Background,
                    AnchorPoint = Vector2.new(1, 0.5),
                    ClipsDescendants = true,
                    Position = UDim2.new(1, -5, 0, 40),
                    Size = UDim2.new(1, -10, 0, 25),
                    BackgroundColor3 = Theme("Background 2 Color"),
                })
                Corner(BoxHolder, 4)
                local TextBox = New("TextBox", {
                    Name = "TextColorPlaceholder",
                    Parent = BoxHolder,
                    BackgroundTransparency = 1,
                    Position = UDim2.new(0, 5, 0, 0),
                    Size = UDim2.new(1, -5, 1, 0),
                    Font = Enum.Font.GothamBold,
                    PlaceholderText = Placeholder,
                    Text = "",
                    TextSize = 14,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    PlaceholderColor3 = Theme("Placeholder Text Color"),
                    TextColor3 = Theme("Text Color"),
                })
                local Underline = New("Frame", {
                    Name = "TextNSBoxLineeeee",
                    Parent = BoxHolder,
                    BackgroundTransparency = 1,
                    Position = UDim2.new(0, 0, 1, -2),
                    Size = UDim2.new(1, 0, 0, 6),
                    BackgroundColor3 = Theme("Box Highlight Color"),
                })
                Corner(Underline, UDim.new(1, 0))

                TextBox.Focused:Connect(function()
                    Tween(Underline, Speed(2), {BackgroundTransparency = 0})
                end)

                if NumberOnly then
                    local lastValid = ""
                    TextBox:GetPropertyChangedSignal("Text"):Connect(function()
                        local text = TextBox.Text
                        -- aceita "", "-", "12", "-3.5", "4." enquanto o usuário digita
                        if text == "" or string.match(text, "^%-?%d*%.?%d*$") then
                            lastValid = text
                        else
                            TextBox.Text = lastValid
                        end
                    end)
                end

                TextBox.FocusLost:Connect(function()
                    Tween(Underline, Speed(2), {BackgroundTransparency = 1})
                    if TextBox.Text ~= "" then
                        safeCall(Callback, TextBox.Text)
                    end
                end)

                if Default ~= nil and Default ~= false then
                    TextBox.Text = tostring(Default)
                end

                local inputFunction = {}
                function inputFunction.SetValue(a, b)
                    local value = tostring(unself(inputFunction, a, b))
                    TextBox.Text = value
                    safeCall(Callback, value)
                end
                function inputFunction.GetValue()
                    return TextBox.Text
                end

                register(TitleText, Row)
                if Default ~= nil and Default ~= false then
                    safeCall(Callback, Default)
                end
                return inputFunction
            end

            --------------------------------------------------------
            -- KeyBind
            --------------------------------------------------------
            function sectionFunction:AddKeyBind(Setting, ExtraCallback)
                if type(Setting) == "string" then
                    Setting = {Title = Setting}
                end
                Setting = Setting or {}
                local TitleText = tostring(Setting.Title or Setting.Text or "")
                local Default = Setting.Default or Setting.Key or "F"
                local Callback = Setting.Callback or ExtraCallback

                local function keyName(key)
                    if typeof(key) == "EnumItem" then
                        if key == Enum.UserInputType.MouseButton1 then
                            return "MouseLeft"
                        elseif key == Enum.UserInputType.MouseButton2 then
                            return "MouseRight"
                        elseif key == Enum.UserInputType.MouseButton3 then
                            return "MouseMiddle"
                        end
                        return key.Name
                    end
                    local text = tostring(key)
                    text = string.gsub(text, "^Enum%.UserInputType%.", "")
                    text = string.gsub(text, "^Enum%.KeyCode%.", "")
                    return text
                end

                local function inputKey(input)
                    if input.UserInputType == Enum.UserInputType.Keyboard then
                        return input.KeyCode.Name
                    elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
                        return "MouseLeft"
                    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
                        return "MouseRight"
                    elseif input.UserInputType == Enum.UserInputType.MouseButton3 then
                        return "MouseMiddle"
                    end
                    return nil
                end

                local CurrentKey = keyName(Default)
                local CurrentMode = Setting.Mode or "Toggle" -- "Toggle" ou "Hold"
                local Picking = false
                local ToggleState = false
                local HoldActive = false

                local Row, Background = createRow(Section, TitleText .. "bguvl", 35, nextOrder())
                rowTitle(Background, TitleText)
                local KeyHolder = New("Frame", {
                    Name = "Background2",
                    Parent = Background,
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -5, 0.5, 0),
                    Size = UDim2.new(0, 150, 0, 25),
                    BackgroundColor3 = Theme("Background 2 Color"),
                })
                Corner(KeyHolder, 4)
                local BindKey = New("TextButton", {
                    Name = "Bindkey",
                    Parent = KeyHolder,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 1, 0),
                    Font = Enum.Font.GothamBold,
                    Text = CurrentKey,
                    TextSize = 14,
                    TextColor3 = Theme("Text Color"),
                })

                BindKey.MouseButton1Click:Connect(function()
                    if Picking then
                        return
                    end
                    Picking = true
                    BindKey.Text = "..."
                    local started = os.clock()
                    local connection
                    connection = track(UserInputService.InputBegan:Connect(function(input)
                        if not Picking or os.clock() - started < 0.2 then
                            return -- ignora o próprio clique que iniciou a escolha
                        end
                        if input.KeyCode == Enum.KeyCode.Escape then
                            Picking = false
                            BindKey.Text = CurrentKey -- cancela
                            release(connection)
                            return
                        end
                        local key = inputKey(input)
                        if key then
                            Picking = false
                            CurrentKey = key
                            BindKey.Text = key
                            release(connection)
                        end
                    end))
                end)

                track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
                    if gameProcessed or Picking or UserInputService:GetFocusedTextBox() then
                        return
                    end
                    if inputKey(input) == CurrentKey then
                        if CurrentMode == "Toggle" then
                            ToggleState = not ToggleState
                            safeCall(Callback, ToggleState)
                        elseif CurrentMode == "Hold" then
                            HoldActive = true
                            safeCall(Callback, true)
                        end
                    end
                end))

                track(UserInputService.InputEnded:Connect(function(input)
                    if Picking or UserInputService:GetFocusedTextBox() then
                        return
                    end
                    if CurrentMode == "Hold" and HoldActive and inputKey(input) == CurrentKey then
                        HoldActive = false
                        safeCall(Callback, false)
                    end
                end))

                local keybindFunction = {}
                function keybindFunction:Set(newKey)
                    CurrentKey = keyName(unself(keybindFunction, self, newKey))
                    BindKey.Text = CurrentKey
                end
                function keybindFunction:Get()
                    return CurrentKey
                end
                function keybindFunction:SetMode(mode)
                    mode = unself(keybindFunction, self, mode)
                    if mode == "Hold" or mode == "Toggle" then
                        CurrentMode = mode
                        ToggleState = false
                        HoldActive = false
                    end
                end
                function keybindFunction:GetMode()
                    return CurrentMode
                end
                function keybindFunction:GetState()
                    if CurrentMode == "Toggle" then
                        return ToggleState
                    end
                    return HoldActive
                end

                register(TitleText, Row)
                -- Obs.: o original chamava Callback(Default) aqui, entregando o NOME da tecla como se fosse
                -- o estado (sempre "verdadeiro"). Isso foi removido; o callback só dispara ao usar a tecla.
                return keybindFunction
            end

            --------------------------------------------------------
            -- Dropdown de sliders (AddDropdownSection)
            --------------------------------------------------------
            function sectionFunction:AddDropdownSection(Setting)
                Setting = Setting or {}
                local Title = tostring(Setting.Text or Setting.Title or "")
                local Search = Setting.Search or false

                local shell = createDropdownShell(Section, Title .. "DropdownSectionFrame", Title, Search, 0.25, 0, nextOrder())
                local Internal = New("Frame", {
                    Name = "InternalSection",
                    Parent = shell.Container,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                })
                local InternalList = New("UIListLayout", {
                    Name = "InternalList",
                    Parent = Internal,
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, 5),
                })

                local isOpen = false
                local function currentListHeight()
                    return math.min(InternalList.AbsoluteContentSize.Y + 10, 300)
                end
                local function setOpen(state)
                    isOpen = state and true or false
                    animateDropdown(shell, isOpen, currentListHeight(), 25)
                end

                shell.Button.MouseButton1Click:Connect(function()
                    setOpen(not isOpen)
                end)
                InternalList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                    if isOpen then
                        animateDropdown(shell, true, currentListHeight(), 25)
                    end
                end)

                if Search then
                    shell.TitleBox:GetPropertyChangedSignal("Text"):Connect(function()
                        local query = shell.TitleBox.Text
                        for _, child in ipairs(Internal:GetChildren()) do
                            if child:IsA("Frame") then
                                child.Visible = plainFind(child.Name, query)
                            end
                        end
                    end)
                end

                local dropdownSectionFunction = {}

                function dropdownSectionFunction:AddSlider(SliderSetting)
                    SliderSetting = SliderSetting or {}
                    local slider = createSlider({
                        Title = SliderSetting.Text or SliderSetting.Title,
                        Min = SliderSetting.Min,
                        Max = SliderSetting.Max,
                        Default = SliderSetting.Default,
                        Precise = SliderSetting.Precise,
                        Rounding = SliderSetting.Rouding or SliderSetting.Rounding,
                        Step = SliderSetting.Step,
                        Callback = SliderSetting.Callback,
                        Parent = Internal,
                        BGColor = Theme("Background 1 Color"),
                        BGTransparency = 0.25,
                        BGWidth = -5,
                        Compact = true,
                    })
                    return {
                        SetValue = slider.SetValue,
                        GetValue = slider.GetValue,
                    }
                end

                function dropdownSectionFunction:SetOpen(state)
                    setOpen(state)
                end
                function dropdownSectionFunction:GetOpen()
                    return isOpen
                end
                function dropdownSectionFunction:SetTitle(newTitle)
                    if Search then
                        shell.TitleBox.PlaceholderText = tostring(newTitle)
                    else
                        shell.TitleBox.Text = tostring(newTitle)
                    end
                end

                register(Title, shell.Frame)
                return dropdownSectionFunction
            end

            --------------------------------------------------------
            -- Dropdown (single, multi e slider)
            --------------------------------------------------------
            function sectionFunction:AddDropdown(idk, Setting)
                if type(idk) == "table" and Setting == nil then
                    Setting = idk
                end
                Setting = Setting or {}
                local Title = tostring(Setting.Text or Setting.Title or "")
                local List = Setting.Values or Setting.List or {}
                local Search = Setting.Search or false
                local Multi = Setting.Selected or Setting.Multi or false
                local SliderMode = Setting.Slider or false
                local Callback = Setting.Callback
                local iterate = Setting.SortPairs or pairs

                -- Seleção inicial
                local DefaultName, DefaultSet
                if type(Setting.Default) == "number" then
                    if type(List[Setting.Default]) == "string" then
                        DefaultName = List[Setting.Default]
                    end
                elseif type(Setting.Default) == "string" then
                    DefaultName = Setting.Default
                elseif type(Setting.Default) == "table" and Multi then
                    DefaultSet = {}
                    for _, name in ipairs(Setting.Default) do
                        DefaultSet[name] = true
                    end
                end

                local shell = createDropdownShell(Section, Title .. "DropdownFrame", Title, Search,
                    Theme("Background 1 Transparency"), 25, nextOrder())
                local TitleBox = shell.TitleBox

                local ListNew = List -- single/slider: a própria lista; multi: nome -> bool
                local OrderedList = {} -- multi: ordem de exibição
                local Selected = nil -- single: nome selecionado

                local function loadMulti(values)
                    ListNew, OrderedList = {}, {}
                    if #values > 0 then
                        for _, name in ipairs(values) do
                            ListNew[name] = false
                            table.insert(OrderedList, name)
                        end
                    else
                        for name, state in pairs(values) do
                            ListNew[name] = (state == true)
                            table.insert(OrderedList, name)
                        end
                        table.sort(OrderedList, function(a, b)
                            return tostring(a) < tostring(b)
                        end)
                    end
                end

                local function selectedNames()
                    local result = {}
                    for _, name in ipairs(OrderedList) do
                        if ListNew[name] == true then
                            table.insert(result, tostring(name))
                        end
                    end
                    return result
                end

                local function setDisplay(text)
                    local full = Title .. ": " .. tostring(text or "")
                    if Search then
                        TitleBox.PlaceholderText = full
                    else
                        TitleBox.Text = full
                    end
                end

                local function updateDisplay()
                    if Multi then
                        setDisplay(table.concat(selectedNames(), ", "))
                    elseif SliderMode then
                        setDisplay("")
                    else
                        setDisplay(Selected or "")
                    end
                end

                if Multi then
                    loadMulti(List)
                    if DefaultName and ListNew[DefaultName] ~= nil then
                        ListNew[DefaultName] = true
                    end
                    if DefaultSet then
                        for name in pairs(DefaultSet) do
                            if ListNew[name] ~= nil then
                                ListNew[name] = true
                            end
                        end
                    end
                elseif not SliderMode then
                    if DefaultName and table.find(List, DefaultName) then
                        Selected = DefaultName
                    end
                end
                updateDisplay()

                local function applySearchFilter()
                    if not Search then
                        return
                    end
                    local query = TitleBox.Text
                    for _, child in ipairs(shell.Container:GetChildren()) do
                        if child:IsA("Frame") then
                            child.Visible = plainFind(child.Name, query)
                        end
                    end
                end

                local function clearItems()
                    for _, child in ipairs(shell.Container:GetChildren()) do
                        if child:IsA("Frame") then
                            child:Destroy()
                        end
                    end
                end

                local refresh -- declarada antes por causa da recursão (single recarrega a lista)

                local function buildMulti()
                    for _, name in ipairs(OrderedList) do
                        createOptionItem(shell.Container, name, tostring(name), ListNew[name] == true, true, function(item)
                            local newState = not item.Selected
                            item.Set(newState)
                            ListNew[name] = newState
                            safeCall(Callback, name, newState)
                            updateDisplay()
                        end)
                    end
                end

                local function buildSliders()
                    for key, data in iterate(ListNew) do
                        if type(data) == "table" then
                            local itemTitle = tostring(data.Title or key)
                            createSlider({
                                Title = itemTitle,
                                Min = data.Min,
                                Max = data.Max,
                                Default = data.Default,
                                Precise = data.Precise,
                                Rounding = data.Rounding or data.Rouding,
                                Step = data.Step,
                                Parent = shell.Container,
                                FrameName = string.lower(itemTitle),
                                Callback = function(value)
                                    data.Default = value
                                    safeCall(Callback, key, data)
                                end,
                            })
                        end
                    end
                end

                local function buildSingle()
                    for _, name in iterate(ListNew) do
                        if type(name) == "string" then
                            createOptionItem(shell.Container, name, name, Selected == name, false, function()
                                Selected = name
                                setDisplay(name)
                                safeCall(Callback, name)
                                if Search then
                                    TitleBox.Text = ""
                                end
                                refresh()
                            end)
                        end
                    end
                end

                refresh = function(sortIterator)
                    if sortIterator then
                        iterate = sortIterator
                    end
                    clearItems()
                    if Multi then
                        buildMulti()
                    elseif SliderMode then
                        buildSliders()
                    else
                        buildSingle()
                    end
                    applySearchFilter()
                end

                if Search then
                    TitleBox:GetPropertyChangedSignal("Text"):Connect(applySearchFilter)
                end

                local isOpen = false
                local function setOpen(state)
                    isOpen = state and true or false
                    animateDropdown(shell, isOpen, 170, 30)
                end
                shell.Button.MouseButton1Click:Connect(function()
                    if not isOpen then
                        refresh()
                    end
                    setOpen(not isOpen)
                end)

                local dropdownFunction = {rf = function(...) refresh(...) end}

                function dropdownFunction:ClearText(text)
                    setDisplay(text or "")
                end

                function dropdownFunction:GetNewList(newList)
                    setOpen(false)
                    newList = newList or {}
                    if Multi then
                        loadMulti(newList)
                    else
                        Selected = nil
                        ListNew = newList
                    end
                    refresh()
                    setDisplay("")
                end

                function dropdownFunction:SetValue(value, state)
                    if Multi then
                        if type(value) == "table" then
                            -- lista de nomes: substitui a seleção
                            for _, name in ipairs(OrderedList) do
                                ListNew[name] = false
                            end
                            for _, name in ipairs(value) do
                                if ListNew[name] ~= nil then
                                    ListNew[name] = true
                                end
                            end
                            updateDisplay()
                            refresh()
                            return
                        end
                        if ListNew[value] ~= nil then
                            if state == nil then
                                state = true
                            end
                            ListNew[value] = state and true or false
                            updateDisplay()
                            safeCall(Callback, value, ListNew[value])
                            refresh()
                        end
                    elseif not SliderMode then
                        if table.find(ListNew, value) then
                            Selected = value
                            setDisplay(value)
                            safeCall(Callback, value)
                            refresh()
                        end
                    end
                end

                function dropdownFunction:GetValue()
                    if Multi then
                        return selectedNames()
                    elseif SliderMode then
                        return ListNew
                    end
                    return Selected or ""
                end

                register(Title, shell.Frame)

                -- Valores iniciais
                if SliderMode then
                    for key, data in iterate(ListNew) do
                        if type(data) == "table" then
                            safeCall(Callback, key, data)
                        end
                    end
                elseif Multi then
                    for _, name in ipairs(OrderedList) do
                        if ListNew[name] == true then
                            safeCall(Callback, name, true)
                        end
                    end
                elseif Selected then
                    safeCall(Callback, Selected)
                end

                return dropdownFunction
            end

            return sectionFunction
        end

        local pagefunc = {}
        function pagefunc:AddSection(...)
            return pageFunction:AddSection(...)
        end
        function pagefunc:AddLeftGroupbox(name)
            return pageFunction:AddSection(name)
        end
        function pagefunc:AddRightGroupbox(name)
            return pageFunction:AddSection(name)
        end
        return pagefunc
    end

    Main.Parent = Gui
    env.ReadyForGuiLoaded = true
    if env.UIToggled then
        Gui.Enabled = true
    end

    return Main_Function
end

return Library
