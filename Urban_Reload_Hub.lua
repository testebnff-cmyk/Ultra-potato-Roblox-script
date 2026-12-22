-- URBAN RELOAD HUB | Lightweight mobile UI
-- Interface leve: Combat/FOV visual, Visuals informativo e Misc.
-- O circulo FOV e somente uma referencia visual; nao implementa aimbot/ESP.
-- Nao altera o cliente, hitboxes ou outros jogadores.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local player = Players.LocalPlayer

local oldParent
pcall(function() if gethui then oldParent = gethui() end end)
oldParent = oldParent or CoreGui
pcall(function()
    local old = oldParent:FindFirstChild("UrbanReloadHub")
    if old then old:Destroy() end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "UrbanReloadHub"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
local parented = pcall(function() gui.Parent = oldParent end)
if not parented or not gui.Parent then
    gui.Parent = player:WaitForChild("PlayerGui")
end

local purple = Color3.fromRGB(155, 65, 255)
local panelBg = Color3.fromRGB(17, 16, 25)
local cardBg = Color3.fromRGB(29, 27, 40)
local textMain = Color3.fromRGB(245, 240, 255)
local textSoft = Color3.fromRGB(165, 158, 183)
local green = Color3.fromRGB(65, 180, 120)

local function make(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local panel = make("Frame", {
    Name = "Main", Size = UDim2.fromOffset(286, 330),
    Position = UDim2.new(0, 18, 0.34, 0),
    BackgroundColor3 = panelBg, BorderSizePixel = 0
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 13)}, panel)
make("UIStroke", {Color = purple, Thickness = 1.4, Transparency = 0.12}, panel)

local header = make("Frame", {
    Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = Color3.fromRGB(24, 20, 34),
    BorderSizePixel = 0
}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 13)}, header)
make("Frame", {
    Size = UDim2.new(1, 0, 0, 13), Position = UDim2.new(0, 0, 1, -13),
    BackgroundColor3 = Color3.fromRGB(24, 20, 34), BorderSizePixel = 0
}, header)

make("TextLabel", {
    Size = UDim2.fromOffset(34, 40), Position = UDim2.fromOffset(12, 8),
    BackgroundTransparency = 1, Text = "UR", TextColor3 = purple,
    Font = Enum.Font.GothamBlack, TextSize = 25
}, header)
make("TextLabel", {
    Size = UDim2.new(1, -105, 0, 25), Position = UDim2.fromOffset(53, 8),
    BackgroundTransparency = 1, Text = "Urban Reload Hub",
    TextColor3 = textMain, Font = Enum.Font.GothamBold, TextSize = 14,
    TextXAlignment = Enum.TextXAlignment.Left
}, header)
make("TextLabel", {
    Size = UDim2.new(1, -105, 0, 17), Position = UDim2.fromOffset(54, 29),
    BackgroundTransparency = 1, Text = "LIGHTWEIGHT EDITION",
    TextColor3 = purple, Font = Enum.Font.Gotham, TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Left
}, header)

local minimize = make("TextButton", {
    Size = UDim2.fromOffset(28, 30), Position = UDim2.new(1, -66, 0, 13),
    BackgroundTransparency = 1, Text = "—", TextColor3 = textMain,
    Font = Enum.Font.GothamBold, TextSize = 19
}, header)
local close = make("TextButton", {
    Size = UDim2.fromOffset(28, 30), Position = UDim2.new(1, -34, 0, 13),
    BackgroundTransparency = 1, Text = "×", TextColor3 = textMain,
    Font = Enum.Font.Gotham, TextSize = 23
}, header)

local tabs = make("Frame", {
    Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, 68),
    BackgroundTransparency = 1
}, panel)
make("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder
}, tabs)

local content = make("Frame", {
    Size = UDim2.new(1, -20, 1, -116), Position = UDim2.fromOffset(10, 108),
    BackgroundTransparency = 1
}, panel)

local pages = {}
local function newPage(name)
    local page = make("Frame", {
        Name = name, Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1, Visible = false
    }, content)
    pages[name] = page
    return page
end
local combat = newPage("Combat")
local visuals = newPage("Visuals")
local misc = newPage("Misc")

local function card(parent, y, height)
    local f = make("Frame", {
        Size = UDim2.new(1, 0, 0, height), Position = UDim2.fromOffset(0, y),
        BackgroundColor3 = cardBg, BorderSizePixel = 0
    }, parent)
    make("UICorner", {CornerRadius = UDim.new(0, 9)}, f)
    return f
end
local function label(parent, text, pos, size, color, font, textSize)
    return make("TextLabel", {
        Size = size, Position = pos, BackgroundTransparency = 1,
        Text = text, TextColor3 = color or textMain,
        Font = font or Enum.Font.Gotham, TextSize = textSize or 12,
        TextXAlignment = Enum.TextXAlignment.Left
    }, parent)
end
local function button(parent, text, pos, size)
    local b = make("TextButton", {
        Size = size, Position = pos, BackgroundColor3 = purple,
        Text = text, TextColor3 = Color3.new(1,1,1),
        Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = true
    }, parent)
    make("UICorner", {CornerRadius = UDim.new(0, 7)}, b)
    return b
end

local fovCard = card(combat, 0, 116)
label(fovCard, "FOV CIRCLE", UDim2.fromOffset(12, 9), UDim2.fromOffset(150, 20), textMain, Enum.Font.GothamBold, 13)
label(fovCard, "Mostrar circulo no centro da tela", UDim2.fromOffset(12, 34), UDim2.fromOffset(190, 18), textSoft, Enum.Font.Gotham, 10)
local fovToggle = button(fovCard, "OFF", UDim2.new(1, -65, 0, 28), UDim2.fromOffset(52, 28))
local radiusText = label(fovCard, "Tamanho: 220 px", UDim2.fromOffset(12, 72), UDim2.fromOffset(130, 22), textMain, Enum.Font.GothamMedium, 11)
local minus = button(fovCard, "−", UDim2.new(1, -92, 0, 68), UDim2.fromOffset(32, 30))
local plus = button(fovCard, "+", UDim2.new(1, -52, 0, 68), UDim2.fromOffset(32, 30))

local noteCard = card(combat, 126, 68)
label(noteCard, "DICA", UDim2.fromOffset(12, 8), UDim2.fromOffset(90, 18), purple, Enum.Font.GothamBold, 10)
label(noteCard, "O circulo e apenas visual; nao controla a mira.", UDim2.fromOffset(12, 29), UDim2.new(1, -22, 0, 30), textSoft, Enum.Font.Gotham, 10)

local vCard = card(visuals, 0, 110)
label(vCard, "VISUAL", UDim2.fromOffset(12, 10), UDim2.fromOffset(160, 20), textMain, Enum.Font.GothamBold, 13)
label(vCard, "Interface minimalista para celular.\nSem ESP ou leitura de outros jogadores.", UDim2.fromOffset(12, 38), UDim2.new(1, -24, 0, 48), textSoft, Enum.Font.Gotham, 11)

local mCard = card(misc, 0, 110)
label(mCard, "MISC", UDim2.fromOffset(12, 10), UDim2.fromOffset(160, 20), textMain, Enum.Font.GothamBold, 13)
label(mCard, "Versao 1.0 • baixo uso de recursos\nArraste pelo topo para mover.\nUse × para fechar.", UDim2.fromOffset(12, 38), UDim2.new(1, -24, 0, 60), textSoft, Enum.Font.Gotham, 10)

local circle = make("Frame", {
    Name = "FOVCircle", AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(220, 220),
    BackgroundTransparency = 1, Visible = false
}, gui)
make("UICorner", {CornerRadius = UDim.new(1, 0)}, circle)
make("UIStroke", {Color = purple, Thickness = 2, Transparency = 0.08}, circle)

local radius = 220
local isVisible = false
local function updateFov()
    circle.Size = UDim2.fromOffset(radius, radius)
    radiusText.Text = "Tamanho: " .. radius .. " px"
    circle.Visible = isVisible
    fovToggle.Text = isVisible and "ON" or "OFF"
    fovToggle.BackgroundColor3 = isVisible and green or purple
end
fovToggle.Activated:Connect(function()
    isVisible = not isVisible
    updateFov()
end)
minus.Activated:Connect(function()
    radius = math.max(80, radius - 20)
    updateFov()
end)
plus.Activated:Connect(function()
    radius = math.min(420, radius + 20)
    updateFov()
end)

local activeTab = "Combat"
local tabButtons = {}
local function showTab(name)
    activeTab = name
    for pageName, page in pairs(pages) do page.Visible = (pageName == name) end
    for tabName, b in pairs(tabButtons) do
        b.BackgroundColor3 = (tabName == name) and purple or cardBg
        b.TextColor3 = textMain
    end
end
for i, name in ipairs({"Combat", "Visuals", "Misc"}) do
    local b = make("TextButton", {
        Name = name, Size = UDim2.fromOffset(82, 32),
        BackgroundColor3 = cardBg, Text = name,
        TextColor3 = textMain, Font = Enum.Font.GothamBold,
        TextSize = 11, LayoutOrder = i, AutoButtonColor = true
    }, tabs)
    make("UICorner", {CornerRadius = UDim.new(0, 7)}, b)
    tabButtons[name] = b
    b.Activated:Connect(function() showTab(name) end)
end
showTab("Combat")
updateFov()

local minimized = false
minimize.Activated:Connect(function()
    minimized = not minimized
    content.Visible = not minimized
    tabs.Visible = not minimized
    panel.Size = minimized and UDim2.fromOffset(286, 58) or UDim2.fromOffset(286, 330)
    minimize.Text = minimized and "+" or "—"
end)
close.Activated:Connect(function() gui:Destroy() end)

-- Arrastar pelo cabecalho, sem loop de renderizacao.
local dragging, dragInput, dragStart, startPos = false, nil, nil, nil
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging, dragStart, startPos = true, input.Position, panel.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
header.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)
UIS.InputChanged:Connect(function(input)
    if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        panel.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

print("[URBAN RELOAD HUB] Interface leve carregada. FOV visual inicia desligado.")
