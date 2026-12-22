-- Urban Reload Hub - Delta client build
-- Generic client-side demo for a private Roblox place using standard Player/Character models.
-- Aiming is camera-only; it does not change server hit registration.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Settings = {
    Aim = false, ESP = false, ShowFOV = false,
    Part = "Head", FOV = 150, Smooth = 0.18, TeamCheck = true
}
local Connections, Highlights, Tags = {}, {}, {}
local gui = Instance.new("ScreenGui")
gui.Name = "UrbanReloadHub"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local function make(class, props, parent)
    local obj = Instance.new(class)
    for k,v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end
local panel = make("Frame", {
    Size=UDim2.fromOffset(260, 330), Position=UDim2.new(0,18,0.28,0),
    BackgroundColor3=Color3.fromRGB(18,15,29), BorderSizePixel=0
}, gui)
make("UICorner",{CornerRadius=UDim.new(0,12)},panel)
make("UIStroke",{Color=Color3.fromRGB(145,75,255),Thickness=1.5},panel)
local title = make("TextLabel",{
    Size=UDim2.new(1,0,0,42),BackgroundColor3=Color3.fromRGB(42,25,68),
    Text="URBAN RELOAD  •  HUB",TextColor3=Color3.fromRGB(235,220,255),
    Font=Enum.Font.GothamBold,TextSize=15
},panel)
make("UICorner",{CornerRadius=UDim.new(0,12)},title)

-- Minimize control stays in the title bar; floating restore button remains accessible.
local minimized = false
local restoreBtn = make("TextButton",{
    Name="URH_Restore",Size=UDim2.fromOffset(48,48),
    Position=UDim2.new(0,16,0.72,0),Visible=false,
    BackgroundColor3=Color3.fromRGB(105,55,175),
    Text="UR",TextColor3=Color3.fromRGB(255,255,255),
    Font=Enum.Font.GothamBold,TextSize=16,ZIndex=20
},gui)
make("UICorner",{CornerRadius=UDim.new(1,0)},restoreBtn)
make("UIStroke",{Color=Color3.fromRGB(205,165,255),Thickness=1.5},restoreBtn)

local minBtn = make("TextButton",{
    Name="URH_Minimize",Size=UDim2.fromOffset(34,30),
    Position=UDim2.new(1,-40,0,6),BackgroundColor3=Color3.fromRGB(75,48,105),
    Text="—",TextColor3=Color3.fromRGB(255,255,255),
    Font=Enum.Font.GothamBold,TextSize=18,ZIndex=3
},title)
make("UICorner",{CornerRadius=UDim.new(0,7)},minBtn)

local function setMinimized(value)
    minimized = value
    body.Visible = not value
    minBtn.Visible = not value
    panel.Size = value and UDim2.fromOffset(260,42) or UDim2.fromOffset(260,330)
    restoreBtn.Visible = value
end
minBtn.MouseButton1Click:Connect(function() setMinimized(true) end)
restoreBtn.MouseButton1Click:Connect(function() setMinimized(false) end)
local body = make("ScrollingFrame",{Position=UDim2.fromOffset(10,52),Size=UDim2.new(1,-20,1,-62),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=3,ScrollBarImageColor3=Color3.fromRGB(155,95,235)},panel)
make("UIListLayout",{Padding=UDim.new(0,7),SortOrder=Enum.SortOrder.LayoutOrder},body)

local function button(label, callback)
    local b = make("TextButton",{
        Size=UDim2.new(1,0,0,34),BackgroundColor3=Color3.fromRGB(48,34,68),
        Text=label,TextColor3=Color3.fromRGB(245,240,255),
        Font=Enum.Font.GothamSemibold,TextSize=13,AutoButtonColor=true
    },body)
    make("UICorner",{CornerRadius=UDim.new(0,8)},b)
    b.MouseButton1Click:Connect(callback)
    return b
end
local function refresh()
    for _,v in ipairs(body:GetChildren()) do
        if v:IsA("TextButton") then
            local key = v:GetAttribute("key")
            if key == "Aim" then v.Text = "AIMBOT: "..(Settings.Aim and "ON" or "OFF") end
            if key == "ESP" then v.Text = "ESP: "..(Settings.ESP and "ON" or "OFF") end
            if key == "FOV" then v.Text = "FOV VISÍVEL: "..(Settings.ShowFOV and "ON" or "OFF") end
            if key == "Part" then v.Text = "ALVO: "..Settings.Part end
            if key == "Smooth" then v.Text = "SUAVIDADE: "..math.floor(Settings.Smooth*100).."%" end
            if key == "Radius" then v.Text = "FOV: "..Settings.FOV.." px" end
        end
    end
end
local function keyed(label,key,fn)
    local b=button(label,fn); b:SetAttribute("key",key); return b
end
keyed("AIMBOT: OFF","Aim",function() Settings.Aim=not Settings.Aim; refresh() end)
keyed("ESP: OFF","ESP",function() Settings.ESP=not Settings.ESP; refresh() end)
keyed("FOV VISÍVEL: OFF","FOV",function() Settings.ShowFOV=not Settings.ShowFOV; refresh() end)
keyed("ALVO: Head","Part",function()
    local parts={"Head","UpperTorso","HumanoidRootPart"}
    local i=table.find(parts,Settings.Part) or 1
    Settings.Part=parts[i%#parts+1]; refresh()
end)
keyed("FOV: 150 px","Radius",function()
    Settings.FOV=Settings.FOV+25; if Settings.FOV>300 then Settings.FOV=75 end; refresh()
end)
keyed("SUAVIDADE: 18%","Smooth",function()
    Settings.Smooth=Settings.Smooth+0.08; if Settings.Smooth>0.82 then Settings.Smooth=0.10 end; refresh()
end)
keyed("VERIFICAR TIME: ON","Team",function()
    Settings.TeamCheck=not Settings.TeamCheck
    for _,v in ipairs(body:GetChildren()) do if v:GetAttribute("key")=="Team" then v.Text="VERIFICAR TIME: "..(Settings.TeamCheck and "ON" or "OFF") end end
end)
button("FECHAR HUB",function()
    for _,c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    for p,h in pairs(Highlights) do pcall(function() h:Destroy() end) end
    for p,t in pairs(Tags) do pcall(function() t:Destroy() end) end
    gui:Destroy()
end)
refresh()

-- Drag panel on touch or mouse.
local dragging, dragStart, startPos
title.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
        dragging=true; dragStart=input.Position; startPos=panel.Position
        input.Changed:Connect(function() if input.UserInputState==Enum.UserInputState.End then dragging=false end end)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
        local d=input.Position-dragStart
        panel.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,startPos.Y.Scale,startPos.Y.Offset+d.Y)
    end
end)

local circle = make("Frame",{
    Name="FOVCircle",AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(Settings.FOV*2,Settings.FOV*2),
    BackgroundTransparency=1,Visible=false
},gui)
make("UICorner",{CornerRadius=UDim.new(1,0)},circle)
make("UIStroke",{Color=Color3.fromRGB(190,115,255),Thickness=1.5},circle)

local function validPlayer(p)
    if p==LocalPlayer then return false end
    if Settings.TeamCheck and LocalPlayer.Team~=nil and p.Team==LocalPlayer.Team then return false end
    local ch=p.Character
    local hum=ch and ch:FindFirstChildOfClass("Humanoid")
    return ch and hum and hum.Health>0
end
local function targetPart(p)
    local ch=p.Character
    return ch and (ch:FindFirstChild(Settings.Part) or ch:FindFirstChild("HumanoidRootPart"))
end
local function clearESP(p)
    if Highlights[p] then Highlights[p]:Destroy(); Highlights[p]=nil end
    if Tags[p] then Tags[p]:Destroy(); Tags[p]=nil end
end
local function updateESP(p)
    if not Settings.ESP or not validPlayer(p) then clearESP(p); return end
    local ch=p.Character
    if not Highlights[p] then
        local h=Instance.new("Highlight"); h.Name="URH_ESP"; h.FillColor=Color3.fromRGB(150,70,255)
        h.OutlineColor=Color3.fromRGB(230,210,255); h.FillTransparency=0.72; h.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
        h.Parent=ch; Highlights[p]=h
        local head=ch:FindFirstChild("Head") or ch:FindFirstChild("HumanoidRootPart")
        if head then
            local bb=Instance.new("BillboardGui"); bb.Name="URH_Tag"; bb.Adornee=head
            bb.Size=UDim2.fromOffset(150,28); bb.StudsOffset=Vector3.new(0,2.4,0); bb.AlwaysOnTop=true; bb.Parent=gui
            local txt=Instance.new("TextLabel"); txt.Size=UDim2.fromScale(1,1); txt.BackgroundTransparency=1
            txt.TextColor3=Color3.fromRGB(230,210,255); txt.TextStrokeTransparency=0.25
            txt.Font=Enum.Font.GothamBold; txt.TextSize=12; txt.Parent=bb; Tags[p]=bb
        end
    end
    local tag=Tags[p]
    if tag then
        local root=ch:FindFirstChild("HumanoidRootPart")
        local txt=tag:FindFirstChildOfClass("TextLabel")
        if root and txt then txt.Text=p.DisplayName.."  •  "..math.floor((Camera.CFrame.Position-root.Position).Magnitude).."m" end
    end
end

local lastESP=0
table.insert(Connections,RunService.RenderStepped:Connect(function(dt)
    Camera=Workspace.CurrentCamera
    local vp=Camera.ViewportSize
    circle.Position=UDim2.fromOffset(vp.X/2,vp.Y/2)
    circle.Size=UDim2.fromOffset(Settings.FOV*2,Settings.FOV*2)
    circle.Visible=Settings.ShowFOV
    if Settings.Aim then
        local best,bestDist=nil,Settings.FOV
        local center=Vector2.new(vp.X/2,vp.Y/2)
        for _,p in ipairs(Players:GetPlayers()) do
            if validPlayer(p) then
                local part=targetPart(p)
                if part then
                    local pos,onScreen=Camera:WorldToViewportPoint(part.Position)
                    if onScreen then
                        local d=(Vector2.new(pos.X,pos.Y)-center).Magnitude
                        if d<bestDist then best,bestDist=part,d end
                    end
                end
            end
        end
        if best then
            local goal=CFrame.new(Camera.CFrame.Position,best.Position)
            Camera.CFrame=Camera.CFrame:Lerp(goal,math.clamp(Settings.Smooth,0.01,1))
        end
    end
    if os.clock()-lastESP>0.25 then
        lastESP=os.clock()
        for _,p in ipairs(Players:GetPlayers()) do if p~=LocalPlayer then updateESP(p) end end
    end
end))
table.insert(Connections,Players.PlayerRemoving:Connect(clearESP))
print("Urban Reload Hub carregado.")
