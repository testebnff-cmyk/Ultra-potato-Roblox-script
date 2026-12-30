--══════════════════════════════════════════════════════════
--  NYX MOBILE HUB  |  Aimbot + ESP + Chams
--  Luau · Roblox Android executor
--══════════════════════════════════════════════════════════

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local Workspace        = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local Camera      = Workspace.CurrentCamera

--══════════════════════════════════════════════════════════
--  PALETA AMOLED + ROXO
--══════════════════════════════════════════════════════════
local C = {
	bg        = Color3.fromRGB(0, 0, 0),
	panel     = Color3.fromRGB(10, 10, 13),
	card      = Color3.fromRGB(19, 19, 25),
	card_hi   = Color3.fromRGB(30, 30, 40),
	purple    = Color3.fromRGB(139, 92, 246),
	purple_hi = Color3.fromRGB(168, 85, 247),
	purple_lo = Color3.fromRGB(70, 38, 145),
	text      = Color3.fromRGB(236, 236, 245),
	muted     = Color3.fromRGB(122, 122, 148),
}

local Config = {
	aim_enabled = false,
	fov         = 160,
	smoothing   = 0.28,
	range       = 600,
	team_check  = true,
	vis_check   = true,
	esp         = false,
	chams       = false,
	health_bar  = true,
	esp_range   = 600,
}

--══════════════════════════════════════════════════════════
--  ESTADO
--══════════════════════════════════════════════════════════
local aiming      = false
local esp_entries = {}
local others      = {}

local function rebuild_others()
	others = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then table.insert(others, p) end
	end
end
rebuild_others()

local ray_params = RaycastParams.new()
ray_params.FilterType  = Enum.RaycastFilterType.Exclude
ray_params.IgnoreWater = true

local function local_char()
	return LocalPlayer.Character
end

local function has_los(part)
	local origin = Camera.CFrame.Position
	ray_params.FilterDescendantsInstances = { local_char() }
	local hit = Workspace:Raycast(origin, part.Position - origin, ray_params)
	return hit == nil or hit.Instance:IsDescendantOf(part.Parent)
end

local function set_aiming(state)
	if aiming == state then return end
	aiming = state
	Camera.CameraType = state and Enum.CameraType.Scriptable or Enum.CameraType.Custom
end

--══════════════════════════════════════════════════════════
--  AIMBOT
--══════════════════════════════════════════════════════════
local function get_target()
	local vp = Camera.ViewportSize
	local cx, cy = vp.X * 0.5, vp.Y * 0.5
	local fov_sq = Config.fov * Config.fov
	local cam_pos = Camera.CFrame.Position
	local best, best_sq = nil, math.huge

	for _, player in ipairs(others) do
		local character = player.Character
		if character then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local part = character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart")
			if part and humanoid and humanoid.Health > 0 then
				local skip = Config.team_check and LocalPlayer.Team ~= nil and player.Team == LocalPlayer.Team
				if not skip and (part.Position - cam_pos).Magnitude <= Config.range then
					local screen, on_screen = Camera:WorldToViewportPoint(part.Position)
					if on_screen and screen.Z > 0 then
						local dx, dy = screen.X - cx, screen.Y - cy
						local d_sq = dx * dx + dy * dy
						if d_sq <= fov_sq and d_sq < best_sq then
							if not Config.vis_check or has_los(part) then
								best, best_sq = part, d_sq
							end
						end
					end
				end
			end
		end
	end

	return best
end

--══════════════════════════════════════════════════════════
--  ESP / CHAMS
--══════════════════════════════════════════════════════════
local function build_esp(player, character)
	if esp_entries[character] then return end

	local root = character:WaitForChild("HumanoidRootPart", 5)
	local humanoid = character:WaitForChild("Humanoid", 5)
	if not root or not humanoid or esp_entries[character] then return end

	local highlight = Instance.new("Highlight")
	highlight.Name = "NyxChams"
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.FillColor = C.purple
	highlight.FillTransparency = 0.55
	highlight.OutlineColor = C.purple_hi
	highlight.OutlineTransparency = 0
	highlight.Enabled = Config.chams
	highlight.Parent = character

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "NyxESP"
	billboard.Size = UDim2.fromOffset(130, 52)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0)
	billboard.AlwaysOnTop = true
	billboard.Adornee = root
	billboard.Enabled = Config.esp
	billboard.Parent = character

	local name_label = Instance.new("TextLabel")
	name_label.Size = UDim2.new(1, 0, 0, 16)
	name_label.BackgroundTransparency = 1
	name_label.Font = Enum.Font.GothamBold
	name_label.TextSize = 12
	name_label.TextColor3 = C.purple_hi
	name_label.TextStrokeTransparency = 0.35
	name_label.Text = player.DisplayName
	name_label.Parent = billboard

	local dist_label = Instance.new("TextLabel")
	dist_label.Size = UDim2.new(1, 0, 0, 14)
	dist_label.Position = UDim2.new(0, 0, 0, 16)
	dist_label.BackgroundTransparency = 1
	dist_label.Font = Enum.Font.Gotham
	dist_label.TextSize = 11
	dist_label.TextColor3 = C.text
	dist_label.TextStrokeTransparency = 0.35
	dist_label.Text = ""
	dist_label.Parent = billboard

	local health_bg = Instance.new("Frame")
	health_bg.Size = UDim2.new(1, -24, 0, 4)
	health_bg.Position = UDim2.new(0, 12, 0, 38)
	health_bg.BackgroundColor3 = C.purple_lo
	health_bg.BorderSizePixel = 0
	health_bg.Parent = billboard

	local health_fill = Instance.new("Frame")
	health_fill.Size = UDim2.fromScale(1, 1)
	health_fill.BackgroundColor3 = C.purple
	health_fill.BorderSizePixel = 0
	health_fill.Parent = health_bg

	local entry = {
		highlight = highlight, billboard = billboard,
		dist_label = dist_label,
		health_bg = health_bg, health_fill = health_fill,
		humanoid = humanoid, root = root,
	}
	esp_entries[character] = entry

	character.Destroying:Connect(function()
		if esp_entries[character] then
			highlight:Destroy()
			billboard:Destroy()
			esp_entries[character] = nil
		end
	end)
end

local function hook_player(player)
	if player == LocalPlayer then return end

	local function on_character(character)
		task.spawn(build_esp, player, character)
	end

	if player.Character then on_character(player.Character) end
	player.CharacterAdded:Connect(on_character)
end

for _, p in ipairs(Players:GetPlayers()) do hook_player(p) end
Players.PlayerAdded:Connect(function(p)
	rebuild_others()
	hook_player(p)
end)
Players.PlayerRemoving:Connect(rebuild_others)

local function update_esp()
	local cam_pos = Camera.CFrame.Position
	local limit = Config.esp_range

	for _, e in pairs(esp_entries) do
		local hum, root = e.humanoid, e.root
		local alive = root.Parent ~= nil and hum.Health > 0

		if not alive then
			e.highlight.Enabled = false
			e.billboard.Enabled = false
		else
			local dist = (root.Position - cam_pos).Magnitude
			local show = dist <= limit
			e.highlight.Enabled = Config.chams and show
			e.billboard.Enabled = Config.esp and show

			if Config.esp and show then
				e.dist_label.Text = string.format("%d studs", math.floor(dist))
				local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
				e.health_fill.Size = UDim2.fromScale(ratio, 1)
				e.health_bg.Visible = Config.health_bar
			end
		end
	end
end

--══════════════════════════════════════════════════════════
--  UI · HELPERS
--══════════════════════════════════════════════════════════
local function new(class, props, children)
	local obj = Instance.new(class)
	if props then
		for k, v in pairs(props) do obj[k] = v end
	end
	if children then
		for _, child in ipairs(children) do child.Parent = obj end
	end
	return obj
end

local function add_corner(parent, radius)
	return new("UICorner", { CornerRadius = UDim.new(0, radius), Parent = parent })
end

local function add_stroke(parent, color, thickness, transparency)
	return new("UIStroke", {
		Color = color, Thickness = thickness, Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = parent,
	})
end

-- um único listener global de ponteiro: serve drag e sliders no touch e no mouse
local pointer = { active = nil }

UserInputService.InputChanged:Connect(function(input)
	local t = input.UserInputType
	if pointer.active and (t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseMovement) then
		pointer.active.move(input.Position)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	local t = input.UserInputType
	if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
		local active = pointer.active
		pointer.active = nil
		if active and active.finish then active.finish() end
	end
end)

local function make_draggable(target, handle, on_tap)
	handle.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= Enum.UserInputType.Touch and t ~= Enum.UserInputType.MouseButton1 then return end

		local start_input = input.Position
		local start_pos = target.Position
		local moved = false

		pointer.active = {
			move = function(pos)
				local d = pos - start_input
				if math.abs(d.X) > 5 or math.abs(d.Y) > 5 then moved = true end
				if moved then
					target.Position = UDim2.new(
						start_pos.X.Scale, start_pos.X.Offset + d.X,
						start_pos.Y.Scale, start_pos.Y.Offset + d.Y
					)
				end
			end,
			finish = function()
				if not moved and on_tap then on_tap() end
			end,
		}
	end)
end

--══════════════════════════════════════════════════════════
--  UI · WIDGETS
--══════════════════════════════════════════════════════════
local function make_toggle(parent, order, label_text, get, set)
	local row = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 36),
		LayoutOrder = order,
		BackgroundColor3 = C.card,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Parent = parent,
	})
	add_corner(row, 8)

	new("TextLabel", {
		Size = UDim2.new(1, -62, 1, 0),
		Position = UDim2.new(0, 12, 0, 0),
		BackgroundTransparency = 1,
		Text = label_text,
		TextColor3 = C.text,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})

	local track = new("Frame", {
		Size = UDim2.fromOffset(38, 20),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		BackgroundColor3 = C.purple_lo,
		BorderSizePixel = 0,
		Parent = row,
	})
	add_corner(track, 10)

	local knob = new("Frame", {
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.fromOffset(2, 2),
		BackgroundColor3 = C.muted,
		BorderSizePixel = 0,
		Parent = track,
	})
	add_corner(knob, 8)

	local function refresh(animate)
		local on = get()
		local pos = on and UDim2.fromOffset(20, 2) or UDim2.fromOffset(2, 2)
		local color = on and C.purple or C.purple_lo
		knob.BackgroundColor3 = on and C.purple_hi or C.muted

		if animate then
			TweenService:Create(knob, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = pos }):Play()
			TweenService:Create(track, TweenInfo.new(0.14), { BackgroundColor3 = color }):Play()
		else
			knob.Position = pos
			track.BackgroundColor3 = color
		end
	end
	refresh(false)

	row.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			row.BackgroundColor3 = C.card_hi
		end
	end)
	row.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			row.BackgroundColor3 = C.card
		end
	end)

	row.Activated:Connect(function()
		set(not get())
		refresh(true)
	end)

	return row
end

local function make_slider(parent, order, label_text, get, set, min, max, fmt)
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 50),
		LayoutOrder = order,
		BackgroundColor3 = C.card,
		BorderSizePixel = 0,
		Parent = parent,
	})
	add_corner(row, 8)

	new("TextLabel", {
		Size = UDim2.new(1, -70, 0, 20),
		Position = UDim2.new(0, 12, 0, 5),
		BackgroundTransparency = 1,
		Text = label_text,
		TextColor3 = C.text,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})

	local value_label = new("TextLabel", {
		Size = UDim2.new(0, 62, 0, 20),
		Position = UDim2.new(1, -70, 0, 5),
		BackgroundTransparency = 1,
		TextColor3 = C.purple_hi,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = row,
	})

	local track = new("Frame", {
		Size = UDim2.new(1, -24, 0, 6),
		Position = UDim2.new(0, 12, 0, 32),
		BackgroundColor3 = C.purple_lo,
		BorderSizePixel = 0,
		Parent = row,
	})
	add_corner(track, 3)

	local fill = new("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = C.purple,
		BorderSizePixel = 0,
		Parent = track,
	})
	add_corner(fill, 3)

	local knob = new("Frame", {
		Size = UDim2.fromOffset(14, 14),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		BackgroundColor3 = C.purple_hi,
		BorderSizePixel = 0,
		Parent = track,
	})
	add_corner(knob, 7)

	local function refresh()
		local value = get()
		local ratio = (value - min) / (max - min)
		fill.Size = UDim2.new(ratio, 0, 1, 0)
		knob.Position = UDim2.new(ratio, 0, 0.5, 0)
		value_label.Text = fmt and fmt(value) or tostring(math.floor(value))
	end
	refresh()

	local function apply(px)
		local rel = math.clamp((px - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		set(min + rel * (max - min))
		refresh()
	end

	local hit = new("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		Parent = row,
	})

	hit.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= Enum.UserInputType.Touch and t ~= Enum.UserInputType.MouseButton1 then return end
		apply(input.Position.X)
		pointer.active = {
			move = function(pos) apply(pos.X) end,
			finish = function() end,
		}
	end)

	return row
end

--══════════════════════════════════════════════════════════
--  BUILD HUB
--══════════════════════════════════════════════════════════
local fov_circle
local screen_gui

local function build_hub()
	local player_gui = LocalPlayer:WaitForChild("PlayerGui")

	screen_gui = new("ScreenGui", {
		Name = "NyxHub",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 999,
		Parent = player_gui,
	})

	-- círculo de FOV, centro exato da tela
	fov_circle = new("Frame", {
		Name = "FovCircle",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(Config.fov * 2, Config.fov * 2),
		BackgroundTransparency = 1,
		Active = false,
		Visible = false,
		Parent = screen_gui,
	})
	add_corner(fov_circle, 9999)
	add_stroke(fov_circle, C.purple_hi, 1.5, 0.35)

	-- janela
	local main = new("Frame", {
		Name = "Main",
		Size = UDim2.fromOffset(264, 424),
		Position = UDim2.new(0, 16, 0, 72),
		BackgroundColor3 = C.bg,
		BorderSizePixel = 0,
		Parent = screen_gui,
	})
	add_corner(main, 16)
	add_stroke(main, C.purple, 1, 0.55)

	-- escala adaptativa por tamanho de tela
	local ui_scale = new("UIScale", { ScaleFactor = 1, Parent = main })
	local function update_scale()
		local vp = Camera.ViewportSize
		ui_scale.ScaleFactor = math.clamp(math.min(vp.X / 900, vp.Y / 720), 0.72, 1)
	end
	update_scale()
	Camera:GetPropertyChangedSignal("ViewportSize"):Connect(update_scale)

	-- brilho no topo
	local top_glow = new("Frame", {
		Size = UDim2.new(1, -36, 0, 3),
		Position = UDim2.new(0, 18, 0, 0),
		BackgroundColor3 = C.purple,
		BorderSizePixel = 0,
		Parent = main,
	})
	add_corner(top_glow, 2)

	-- header (arrasta a janela)
	local header = new("Frame", {
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundTransparency = 1,
		Parent = main,
	})

	local dot = new("Frame", {
		Size = UDim2.fromOffset(7, 7),
		Position = UDim2.fromOffset(18, 20),
		BackgroundColor3 = C.muted,
		BorderSizePixel = 0,
		Parent = header,
	})
	add_corner(dot, 9999)

	new("TextLabel", {
		Size = UDim2.fromOffset(110, 20),
		Position = UDim2.fromOffset(30, 12),
		BackgroundTransparency = 1,
		Text = "NYX",
		TextColor3 = C.text,
		Font = Enum.Font.GothamBlack,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = header,
	})

	new("TextLabel", {
		Size = UDim2.fromOffset(110, 14),
		Position = UDim2.fromOffset(30, 29),
		BackgroundTransparency = 1,
		Text = "mobile hub",
		TextColor3 = C.muted,
		Font = Enum.Font.Gotham,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = header,
	})

	local min_btn = new("TextButton", {
		Size = UDim2.fromOffset(26, 26),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 11),
		BackgroundColor3 = C.card,
		BorderSizePixel = 0,
		Text = "−",
		TextColor3 = C.muted,
		Font = Enum.Font.GothamBold,
		TextSize = 17,
		AutoButtonColor = false,
		Parent = header,
	})
	add_corner(min_btn, 8)

	-- tab bar
	local tab_bar = new("Frame", {
		Size = UDim2.new(1, -16, 0, 32),
		Position = UDim2.new(0, 8, 0, 50),
		BackgroundColor3 = C.panel,
		BorderSizePixel = 0,
		Parent = main,
	})
	add_corner(tab_bar, 10)

	local tabs = {}
	local order_names = { "aim", "visual" }

	for i, name in ipairs(order_names) do
		local btn = new("TextButton", {
			Size = UDim2.new(0.5, -3, 1, -4),
			Position = UDim2.new((i - 1) * 0.5, 2, 0, 2),
			BackgroundColor3 = C.bg,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			Parent = tab_bar,
		})
		add_corner(btn, 8)

		local label = new("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = name,
			TextColor3 = C.muted,
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			Parent = btn,
		})

		tabs[name] = { btn = btn, label = label }
	end

	-- helper de scroll por aba
	local function make_scroll()
		local scroll = new("ScrollingFrame", {
			Size = UDim2.new(1, -16, 1, -98),
			Position = UDim2.new(0, 8, 0, 90),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = C.purple,
			ScrollBarImageTransparency = 0.4,
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 3,
			ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
			ClipsDescendants = true,
			Visible = false,
			Parent = main,
		})

		local holder = new("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Parent = scroll,
		})
		new("UIListLayout", {
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = holder,
		})
		new("UIPadding", {
			PaddingLeft = UDim.new(0, 2),
			PaddingRight = UDim.new(0, 8),
			PaddingBottom = UDim.new(0, 10),
			Parent = holder,
		})

		return scroll, holder
	end

	local scroll_aim, holder_aim = make_scroll()
	local scroll_vis, holder_vis = make_scroll()
	tabs.aim.scroll = scroll_aim
	tabs.visual.scroll = scroll_vis

	-- aba aim
	make_toggle(holder_aim, 1, "Aimbot", function() return Config.aim_enabled end, function(v)
		Config.aim_enabled = v
		fov_circle.Visible = v
	end)

	make_slider(holder_aim, 2, "FOV", function() return Config.fov end, function(v)
		Config.fov = math.floor(v)
		fov_circle.Size = UDim2.fromOffset(math.floor(v) * 2, math.floor(v) * 2)
	end, 40, 300, function(v) return string.format("%d px", math.floor(v)) end)

	make_slider(holder_aim, 3, "Smooth", function() return Config.smoothing end, function(v)
		Config.smoothing = v
	end, 0.05, 0.9, function(v) return string.format("%.2f", v) end)

	make_slider(holder_aim, 4, "Range", function() return Config.range end, function(v)
		Config.range = math.floor(v)
	end, 100, 1000, function(v) return string.format("%d m", math.floor(v)) end)

	make_toggle(holder_aim, 5, "Team Check", function() return Config.team_check end, function(v)
		Config.team_check = v
	end)

	make_toggle(holder_aim, 6, "Visibility", function() return Config.vis_check end, function(v)
		Config.vis_check = v
	end)

	-- aba visual
	make_toggle(holder_vis, 1, "ESP", function() return Config.esp end, function(v)
		Config.esp = v
	end)

	make_toggle(holder_vis, 2, "Chams", function() return Config.chams end, function(v)
		Config.chams = v
	end)

	make_toggle(holder_vis, 3, "Health Bar", function() return Config.health_bar end, function(v)
		Config.health_bar = v
	end)

	make_slider(holder_vis, 4, "Vis Range", function() return Config.esp_range end, function(v)
		Config.esp_range = math.floor(v)
	end, 100, 1000, function(v) return string.format("%d m", math.floor(v)) end)

	-- troca de aba
	local current_tab = "aim"
	local function select_tab(name)
		current_tab = name
		for key, t in pairs(tabs) do
			local active = key == name
			t.scroll.Visible = active
			t.btn.BackgroundColor3 = active and C.purple or C.bg
			t.label.TextColor3 = active and C.text or C.muted
		end
	end

	for name, t in pairs(tabs) do
		t.btn.Activated:Connect(function()
			select_tab(name)
		end)
	end
	select_tab("aim")

	-- minimizar
	local minimized = false
	local full_size = main.Size
	min_btn.Activated:Connect(function()
		minimized = not minimized
		main.Size = minimized and UDim2.fromOffset(264, 48) or full_size
		tab_bar.Visible = not minimized
		scroll_aim.Visible = (not minimized) and current_tab == "aim"
		scroll_vis.Visible = (not minimized) and current_tab == "visual"
		min_btn.Text = minimized and "+" or "−"
	end)

	make_draggable(main, header)

	-- status do header
	local function refresh_dot()
		local any_on = Config.aim_enabled or Config.esp or Config.chams
		dot.BackgroundColor3 = any_on and C.purple_hi or C.muted
	end
	RunService.Heartbeat:Connect(refresh_dot)

	-- botão rápido flutuante
	local quick = new("Frame", {
		Size = UDim2.fromOffset(62, 62),
		Position = UDim2.new(1, -80, 1, -150),
		BackgroundColor3 = C.bg,
		BorderSizePixel = 0,
		Parent = screen_gui,
	})
	add_corner(quick, 9999)
	add_stroke(quick, C.purple, 1.5, 0.3)

	local quick_label = new("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "AIM",
		TextColor3 = C.muted,
		Font = Enum.Font.GothamBlack,
		TextSize = 12,
		Parent = quick,
	})

	local function refresh_quick()
		quick_label.TextColor3 = Config.aim_enabled and C.text or C.muted
		quick.BackgroundColor3 = Config.aim_enabled and C.purple or C.bg
		quick_label.Text = Config.aim_enabled and "ON" or "AIM"
	end
	refresh_quick()

	make_draggable(quick, quick, function()
		Config.aim_enabled = not Config.aim_enabled
		fov_circle.Visible = Config.aim_enabled
		refresh_quick()
	end)

	-- mantém o botão rápido dentro da tela
	local function clamp_quick()
		local vp = Camera.ViewportSize
		local pos = quick.Position
		local abs_x = pos.X.Offset
		local abs_y = pos.Y.Offset
		if pos.X.Scale > 0 then abs_x = vp.X + abs_x - 62 end
		if pos.Y.Scale > 0 then abs_y = vp.Y + abs_y - 62 end
		quick.Position = UDim2.fromOffset(
			math.clamp(abs_x, 0, math.max(vp.X - 62, 0)),
			math.clamp(abs_y, 0, math.max(vp.Y - 62, 0))
		)
	end
	Camera:GetPropertyChangedSignal("ViewportSize"):Connect(clamp_quick)
end

build_hub()

--══════════════════════════════════════════════════════════
--  LOOP
--══════════════════════════════════════════════════════════
local esp_accum = 0

RunService.RenderStepped:Connect(function(dt)
	-- aimbot
	if Config.aim_enabled then
		local char = local_char()
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			local target = get_target()
			if target then
				set_aiming(true)
				local goal = CFrame.lookAt(Camera.CFrame.Position, target.Position)
				local alpha = 1 - (1 - Config.smoothing) ^ (dt * 60)
				Camera.CFrame = Camera.CFrame:Lerp(goal, alpha)
			else
				set_aiming(false)
			end
		else
			set_aiming(false)
		end
	else
		set_aiming(false)
	end

	-- esp a ~20 Hz
	esp_accum = esp_accum + dt
	if esp_accum >= 0.05 then
		esp_accum = 0
		update_esp()
	end
end)