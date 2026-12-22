-- URBAN RELOAD HUB | Delta mobile
-- Painel demonstrativo com controle de visibilidade do circulo FOV.
-- O circulo e apenas visual: este arquivo NAO implementa aimbot nem ESP.
-- Use somente onde scripts locais forem permitidos.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Evita duplicar a interface ao executar novamente.
pcall(function()
    local old = (gethui and gethui()) or CoreGui
    local existing = old:FindFirstChild("UrbanReloadHub")
    if existing then existing:Destroy() end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "UrbanReloadHub"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true

local parent
pcall(function()
    if gethui then parent = gethui() end
end)
if not parent then
    local ok = pcall(function() gui.Parent = CoreGui end)
    if ok and gui.Parent then parent = CoreGui end
end
if not parent then parent = playerGui end
gui.Parent = parent

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.fromOffset(220, 142)
panel.Position = UDim2.new(0, 18, 0.42, 0)
panel.BackgroundColor3 = Color3.fromRGB(22, 18, 34)
panel.BorderSizePixel = 0
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(145, 75, 255)
stroke.Thickness = 1.5
stroke.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -18, 0, 34)
title.Position = UDim2.fromOffset(10, 5)
title.BackgroundTransparency = 1
title.Text = "URBAN RELOAD HUB"
title.TextColor3 = Color3.fromRGB(235, 220, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.Parent = panel

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(1, -20, 0, 22)
subtitle.Position = UDim2.fromOffset(10, 38)
subtitle.BackgroundTransparency = 1
subtitle.Text = "Visual do FOV"
subtitle.TextColor3 = Color3.fromRGB(185, 170, 205)
subtitle.Font = Enum.Font.Gotham
subtitle.TextSize = 12
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.Parent = panel

local toggle = Instance.new("TextButton")
toggle.Size = UDim2.new(1, -20, 0, 38)
toggle.Position = UDim2.fromOffset(10, 70)
toggle.BackgroundColor3 = Color3.fromRGB(105, 55, 175)
toggle.TextColor3 = Color3.new(1, 1, 1)
toggle.Font = Enum.Font.GothamBold
toggle.TextSize = 13
toggle.Text = "FOV VISIVEL: OFF"
toggle.AutoButtonColor = true
toggle.Parent = panel
Instance.new("UICorner", toggle).CornerRadius = UDim.new(0, 8)

local hint = Instance.new("TextLabel")
hint.Size = UDim2.new(1, -20, 0, 20)
hint.Position = UDim2.fromOffset(10, 113)
hint.BackgroundTransparency = 1
hint.Text = "Toque no botao para mostrar/ocultar"
hint.TextColor3 = Color3.fromRGB(160, 150, 175)
hint.Font = Enum.Font.Gotham
hint.TextSize = 9
hint.Parent = panel

local circle = Instance.new("Frame")
circle.Name = "FOVCircle"
circle.AnchorPoint = Vector2.new(0.5, 0.5)
circle.Size = UDim2.fromOffset(220, 220)
circle.Position = UDim2.fromScale(0.5, 0.5)
circle.BackgroundTransparency = 1
circle.Visible = false
circle.Parent = gui
Instance.new("UICorner", circle).CornerRadius = UDim.new(1, 0)

local circleStroke = Instance.new("UIStroke")
circleStroke.Color = Color3.fromRGB(180, 105, 255)
circleStroke.Thickness = 2
circleStroke.Transparency = 0.08
circleStroke.Parent = circle

local visible = false
local function setVisible(state)
    visible = state
    circle.Visible = visible
    toggle.Text = visible and "FOV VISIVEL: ON" or "FOV VISIVEL: OFF"
    toggle.BackgroundColor3 = visible
        and Color3.fromRGB(65, 145, 100)
        or Color3.fromRGB(105, 55, 175)
end

toggle.Activated:Connect(function()
    setVisible(not visible)
end)

-- Permite arrastar o painel com toque ou mouse.
local dragging = false
local dragStart, startPos
panel.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = panel.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        panel.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end)

print("[URBAN RELOAD HUB] Painel carregado. FOV visual inicia desligado.")
