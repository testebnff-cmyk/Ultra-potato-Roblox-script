--══════════════════════════════════════════════════════════
--  NYX PAINEL MOBILE v8 PREMIUM  |  Mira + Visual + Movimento
--══════════════════════════════════════════════════════════

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local Workspace        = game:GetService("Workspace")
local Teams            = game:GetService("Teams")

local LocalPlayer = Players.LocalPlayer
repeat task.wait() until Workspace.CurrentCamera
local Camera = Workspace.CurrentCamera

-- garante câmera normal (caso o script antigo tenha deixado Scriptable)
Camera.CameraType = Enum.CameraType.Custom

--══════════════════════════════════════════════════════════
--  PALETA
--══════════════════════════════════════════════════════════
local C = {
	bg        = Color3.fromRGB(7, 7, 11),
	panel     = Color3.fromRGB(15, 15, 22),
	card      = Color3.fromRGB(26, 26, 36),
	card_hi   = Color3.fromRGB(40, 40, 56),
	purple    = Color3.fromRGB(139, 92, 246),
	purple_hi = Color3.fromRGB(176, 102, 255),
	purple_lo = Color3.fromRGB(76, 40, 150),
	text      = Color3.fromRGB(240, 240, 250),
	muted     = Color3.fromRGB(150, 150, 180),
}

local Config = {
	-- mira
	aim_enabled = false,
	fov         = 160,
	strength    = 0.12,
	range       = 600,
	team_mode   = "tag",     -- "tag" | "roblox" | "off"
	vis_check   = true,
	head_only   = true,
	prediction  = true,
	-- visual
	esp         = false,
	chams       = false,
	tracers     = true,
	names       = true,
	distance    = true,
	health_bar  = true,
	esp_range   = 600,
	-- movimento
	speed_enabled = false,
	speed         = 60,
	jump_enabled  = false,
	jump          = 120,
	noclip        = false,
	inf_jump      = false,
}

local TEAM_MODES = {
	{ key = "tag",    text = "TAG" },
	{ key = "roblox", text = "TIMES" },
	{ key = "off",    text = "TODOS" },
}

--══════════════════════════════════════════════════════════
--  ESTADO
--══════════════════════════════════════════════════════════
local esp_entries   = {}
local others        = {}
local tag_cache     = setmetatable({}, { __mode = "k" })
local move_cache    = setmetatable({}, { __mode = "k" })
local noclip_saved  = setmetatable({}, { __mode = "k" })
local was_immaterial = false
local dragging_camera = false

local function local_char() return LocalPlayer.Character end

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

--══════════════════════════════════════════════════════════
--  TIME / ALIADOS
--══════════════════════════════════════════════════════════
local function roblox_teammate(player)
	local lp = LocalPlayer

	if lp.Team ~= nil and player.Team ~= nil and lp.Team == player.Team then
		return true
	end

	if #Teams:GetTeams() > 0
		and lp.TeamColor ~= Enum.TeamColor.White
		and player.TeamColor == lp.TeamColor then
		return true
	end

	for _, k in ipairs({ "Team", "team", "Equipe", "equipe", "Grupo", "grupo", "Time", "time", "Faction", "faction", "Side", "side" }) do
		local a, b = lp:GetAttribute(k), player:GetAttribute(k)
		if a ~= nil and b ~= nil and a == b then return true end
	end

	local lp_char, p_char = local_char(), player.Character
	if lp_char and p_char then
		for _, k in ipairs({ "Team", "team", "Equipe", "equipe", "Time", "time" }) do
			local a, b = lp_char:GetAttribute(k), p_char:GetAttribute(k)
			if a ~= nil and b ~= nil and a == b then return true end
		end
	end

	return false
end

-- coleta todos os textos visíveis em cima do boneco (tags de time, cargo, etc.)
local function collect_tags(character)
	local entry = tag_cache[character]
	if entry and (os.clock() - entry.t) < 2 then
		return entry.set
	end

	local set = {}
	if character then
		for _, d in ipairs(character:GetDescendants()) do
			if d:IsA("BillboardGui") and d.Name ~= "NyxESP" then
				for _, c in ipairs(d:GetDescendants()) do
					if c:IsA("TextLabel") then
						local t = c.Text
						if type(t) == "string" and #t >= 2 and not t:match("^%d+$") then
							set[t] = true
						end
					end
				end
			end
		end
	end

	tag_cache[character] = { set = set, t = os.clock() }
	return set
end

local function shared_tag(a, b)
	for k in pairs(a) do
		if b[k] then return true end
	end
	return false
end

local function is_teammate(player)
	if player == LocalPlayer then return true end

	local mode = Config.team_mode
	if mode == "off" then return false end
	if mode == "roblox" then return roblox_teammate(player) end

	-- modo tag: se os dois têm alguma tag igual, é aliado
	local lp_char, p_char = local_char(), player.Character
	if lp_char and p_char then
		local mine = collect_tags(lp_char)
		local theirs = collect_tags(p_char)
		if next(mine) ~= nil and next(theirs) ~= nil then
			if shared_tag(mine, theirs) then return true end
		end
	end

	return roblox_teammate(player)
end

--══════════════════════════════════════════════════════════
--  LINHA DE VISÃO
--══════════════════════════════════════════════════════════
local function has_los(part)
	local origin = Camera.CFrame.Position
	ray_params.FilterDescendantsInstances = { local_char() }
	local hit = Workspace:Raycast(origin, part.Position - origin, ray_params)
	if hit == nil then return true end
	if hit.Instance:IsDescendantOf(part.Parent) then return true end
	if hit.Instance.Transparency >= 0.85 or not hit.Instance.CanCollide then
		return true
	end
	return false
end

--══════════════════════════════════════════════════════════
--  MIRA AUTOMÁTICA
--══════════════════════════════════════════════════════════
local function aim_part(character)
	if Config.head_only then
		return character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart")
	end
	return character:FindFirstChild("UpperTorso")
		or character:FindFirstChild("Torso")
		or character:FindFirstChild("HumanoidRootPart")
end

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
			local part = aim_part(character)

			if part and humanoid and humanoid.Health > 0 then
				local skip = is_teammate(player)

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

local function aim_point(part)
	local pos = part.Position
	if Config.prediction then
		local vel = part.AssemblyLinearVelocity
		pos = pos + Vector3.new(vel.X, 0, vel.Z) * 0.05
	end
	return pos
end

--══════════════════════════════════════════════════════════
--  ESP / CHAMS / TRAÇO
--══════════════════════════════════════════════════════════
local esp_layer

local function build_esp(player, character)
	if esp_entries[character] or not character or not character.Parent then return end

	local root = character:WaitForChild("HumanoidRootPart", 5)
	local humanoid = character:WaitForChild("Humanoid", 5)
	if not root or not humanoid or not character.Parent or esp_entries[character] then return end

	-- A camada visual é criada durante a montagem da interface.
	local wait_started = os.clock()
	while not esp_layer and character.Parent and os.clock() - wait_started < 10 do
		task.wait()
	end
	if not esp_layer or not character.Parent then return end

	local highlight = Instance.new("Highlight")
	highlight.Name = "NyxChams"
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.FillColor = C.purple
	highlight.FillTransparency = 0.5
	highlight.OutlineColor = C.purple_hi
	highlight.OutlineTransparency = 0
	highlight.Enabled = false
	highlight.Parent = character

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "NyxESP"
	billboard.Size = UDim2.fromOffset(140, 56)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0)
	billboard.AlwaysOnTop = true
	billboard.Adornee = root
	billboard.Enabled = false
	billboard.Parent = character

	local name_label = Instance.new("TextLabel")
	name_label.Size = UDim2.new(1, 0, 0, 18)
	name_label.BackgroundTransparency = 1
	name_label.Font = Enum.Font.GothamBold
	name_label.TextSize = 13
	name_label.TextColor3 = C.purple_hi
	name_label.TextStrokeTransparency = 0.3
	name_label.Text = player.DisplayName
	name_label.Parent = billboard

	local dist_label = Instance.new("TextLabel")
	dist_label.Size = UDim2.new(1, 0, 0, 15)
	dist_label.Position = UDim2.new(0, 0, 0, 18)
	dist_label.BackgroundTransparency = 1
	dist_label.Font = Enum.Font.Gotham
	dist_label.TextSize = 12
	dist_label.TextColor3 = C.text
	dist_label.TextStrokeTransparency = 0.3
	dist_label.Text = ""
	dist_label.Parent = billboard

	local health_bg = Instance.new("Frame")
	health_bg.Size = UDim2.new(1, -24, 0, 5)
	health_bg.Position = UDim2.new(0, 12, 0, 40)
	health_bg.BackgroundColor3 = C.purple_lo
	health_bg.BorderSizePixel = 0
	health_bg.Parent = billboard

	local health_fill = Instance.new("Frame")
	health_fill.Size = UDim2.fromScale(1, 1)
	health_fill.BackgroundColor3 = C.purple_hi
	health_fill.BorderSizePixel = 0
	health_fill.Parent = health_bg

	local tracer = Instance.new("Frame")
	tracer.Name = "NyxTracer"
	tracer.AnchorPoint = Vector2.new(0, 0.5)
	tracer.BackgroundColor3 = C.purple_hi
	tracer.BorderSizePixel = 0
	tracer.Visible = false
	tracer.ZIndex = 1
	tracer.Parent = esp_layer

	esp_entries[character] = {
		highlight = highlight, billboard = billboard,
		name_label = name_label, dist_label = dist_label,
		health_bg = health_bg, health_fill = health_fill,
		tracer = tracer,
		humanoid = humanoid, root = root, player = player,
	}

	character.Destroying:Connect(function()
		local e = esp_entries[character]
		if e then
			e.highlight:Destroy()
			e.billboard:Destroy()
			e.tracer:Destroy()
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
Players.PlayerAdded:Connect(function(p) rebuild_others(); hook_player(p) end)
Players.PlayerRemoving:Connect(rebuild_others)

local function update_esp()
	local cam_pos = Camera.CFrame.Position
	local limit = Config.esp_range
	local vp = Camera.ViewportSize
	local cx, cy = vp.X * 0.5, vp.Y * 0.5

	for character, e in pairs(esp_entries) do
		local hum, root = e.humanoid, e.root
		local alive = character.Parent ~= nil
			and hum ~= nil and hum.Parent ~= nil
			and root ~= nil and root.Parent ~= nil
			and hum.Health > 0

		if not alive then
			if character.Parent == nil then
				if e.highlight then e.highlight:Destroy() end
				if e.billboard then e.billboard:Destroy() end
				if e.tracer then e.tracer:Destroy() end
				esp_entries[character] = nil
			end
			e.highlight.Enabled = false
			e.billboard.Enabled = false
			e.tracer.Visible = false
		else
			local friendly = is_teammate(e.player)
			local dist = (root.Position - cam_pos).Magnitude
			local show = dist <= limit and not friendly

			e.highlight.Enabled = Config.chams and show
			e.billboard.Enabled = Config.esp and show
			e.name_label.Visible = Config.names
			e.dist_label.Visible = Config.distance
			e.health_bg.Visible = Config.health_bar

			if Config.tracers and show then
				local screen, on_screen = Camera:WorldToViewportPoint(root.Position + Vector3.new(0, 2, 0))
				if on_screen and screen.Z > 0 then
					local dx, dy = screen.X - cx, screen.Y - cy
					local length = math.sqrt(dx * dx + dy * dy)
					e.tracer.Position = UDim2.fromOffset(cx, cy)
					e.tracer.Size = UDim2.fromOffset(length, 1.5)
					e.tracer.Rotation = math.deg(math.atan2(dy, dx))
					e.tracer.Visible = true
				else
					e.tracer.Visible = false
				end
			else
				e.tracer.Visible = false
			end

			if Config.esp and show then
				e.dist_label.Text = string.format("%d studs", math.floor(dist))
				local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
				e.health_fill.Size = UDim2.fromScale(ratio, 1)
			end
		end
	end
end

--══════════════════════════════════════════════════════════
--  MOVIMENTO
--══════════════════════════════════════════════════════════
local function apply_movement()
	local char = local_char()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end

	local orig = move_cache[hum]
	if not orig then
		orig = {
			speed = hum.WalkSpeed,
			jump = hum.JumpPower,
			use_jump_power = hum.UseJumpPower,
		}
		move_cache[hum] = orig
	end

	hum.WalkSpeed = Config.speed_enabled and Config.speed or orig.speed

	if Config.jump_enabled then
		hum.UseJumpPower = true
		hum.JumpPower = Config.jump
	else
		hum.UseJumpPower = orig.use_jump_power
		hum.JumpPower = orig.jump
	end
end

local function set_noclip_state(char, on)
	if not char then return end

	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") then
			if on then
				if noclip_saved[d] == nil then
					noclip_saved[d] = d.CanCollide
				end
				d.CanCollide = false
			else
				local orig = noclip_saved[d]
				if orig ~= nil then
					d.CanCollide = orig
					noclip_saved[d] = nil
				end
			end
		end
	end
end

UserInputService.JumpRequest:Connect(function()
	if not Config.inf_jump then return end
	local char = local_char()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		hum.Jump = true
	end
end)

task.spawn(function()
	while true do
		if Config.speed_enabled or Config.jump_enabled then
			apply_movement()
		end
		task.wait(0.08)
	end
end)

--══════════════════════════════════════════════════════════
--  INPUT: detecta dedo arrastando a câmera (pra pausar a mira)
--══════════════════════════════════════════════════════════
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	local t = input.UserInputType
	if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
		dragging_camera = true
	end
end)

UserInputService.InputEnded:Connect(function(input)
	local t = input.UserInputType
	if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
		dragging_camera = false
	end
end)

--══════════════════════════════════════════════════════════
--  HELPERS DE UI
--══════════════════════════════════════════════════════════
local function new(class, props)
	local obj = Instance.new(class)
	if props then
		for k, v in pairs(props) do obj[k] = v end
	end
	return obj
end

local function add_corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

local function add_stroke(parent, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local pointer = { input = nil, move = nil, finish = nil }

UserInputService.InputChanged:Connect(function(input)
	if not pointer.input or not pointer.move then return end
	local active_type = pointer.input.UserInputType
	local changed_type = input.UserInputType
	if input == pointer.input
		or (active_type == Enum.UserInputType.MouseButton1
			and changed_type == Enum.UserInputType.MouseMovement) then
		pointer.move(input.Position)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if pointer.input == input then
		local finish = pointer.finish
		pointer.input, pointer.move, pointer.finish = nil, nil, nil
		if finish then finish() end
	end
end)

local function make_draggable(target, handle, on_tap)
	handle.Active = true
	handle.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= Enum.UserInputType.Touch and t ~= Enum.UserInputType.MouseButton1 then return end
		if pointer.input then return end

		local start_input = input.Position
		local start_pos = target.Position
		local moved = false

		pointer.input = input
		pointer.move = function(pos)
			local d = pos - start_input
			if math.abs(d.X) > 6 or math.abs(d.Y) > 6 then moved = true end
			if moved then
				target.Position = UDim2.new(
					start_pos.X.Scale, start_pos.X.Offset + d.X,
					start_pos.Y.Scale, start_pos.Y.Offset + d.Y
				)
			end
		end
		pointer.finish = function()
			if not moved and on_tap then on_tap() end
		end
	end)
end

local function build_column(scroll)
	local holder = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		Parent = scroll,
	})
	local y = 0

	local function push(gui, height)
		gui.Size = UDim2.new(1, 0, 0, height)
		gui.Position = UDim2.new(0, 0, 0, y)
		gui.Parent = holder
		y = y + height + 8
		return gui
	end

	local function finish()
		holder.Size = UDim2.new(1, 0, 0, y)
		scroll.CanvasSize = UDim2.new(0, 0, 0, y + 16)
	end

	return push, finish
end

--══════════════════════════════════════════════════════════
--  WIDGETS
--══════════════════════════════════════════════════════════
local function make_section(push, text)
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundTransparency = 1,
	})
	push(row, 18)

	new("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = C.muted,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})

	return row
end

local function make_toggle(push, label_text, get, set)
	local row = new("TextButton", {
		BackgroundColor3 = C.card,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
	})
	add_corner(row, 10)
	add_stroke(row, C.purple, 1, 0.86)
	push(row, 44)

	local bar = new("Frame", {
		Size = UDim2.fromOffset(3, 20),
		Position = UDim2.new(0, 8, 0.5, -10),
		BackgroundColor3 = C.purple,
		BorderSizePixel = 0,
		Parent = row,
	})
	add_corner(bar, 2)

	new("TextLabel", {
		Size = UDim2.new(1, -80, 1, 0),
		Position = UDim2.new(0, 20, 0, 0),
		BackgroundTransparency = 1,
		Text = label_text,
		TextColor3 = C.text,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})

	local track = new("Frame", {
		Size = UDim2.fromOffset(42, 22),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		BackgroundColor3 = C.purple_lo,
		BorderSizePixel = 0,
		Parent = row,
	})
	add_corner(track, 11)

	local knob = new("Frame", {
		Size = UDim2.fromOffset(18, 18),
		Position = UDim2.fromOffset(2, 2),
		BackgroundColor3 = C.muted,
		BorderSizePixel = 0,
		Parent = track,
	})
	add_corner(knob, 9)

	local function refresh(animate)
		local on = get()
		local pos = on and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2)
		local track_color = on and C.purple or C.purple_lo
		local knob_color = on and C.purple_hi or C.muted

		if animate then
			TweenService:Create(knob, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = pos }):Play()
			TweenService:Create(track, TweenInfo.new(0.14), { BackgroundColor3 = track_color }):Play()
			TweenService:Create(knob, TweenInfo.new(0.14), { BackgroundColor3 = knob_color }):Play()
		else
			knob.Position = pos
			track.BackgroundColor3 = track_color
			knob.BackgroundColor3 = knob_color
		end
	end
	refresh(false)

	row.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
			row.BackgroundColor3 = C.card_hi
		end
	end)
	row.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
			row.BackgroundColor3 = C.card
		end
	end)
	row.Activated:Connect(function()
		set(not get())
		refresh(true)
	end)

	return row, function() refresh(false) end
end

local function make_cycle(push, label_text, get, set, options)
	local row = new("TextButton", {
		BackgroundColor3 = C.card,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
	})
	add_corner(row, 10)
	add_stroke(row, C.purple, 1, 0.86)
	push(row, 44)

	local bar = new("Frame", {
		Size = UDim2.fromOffset(3, 20),
		Position = UDim2.new(0, 8, 0.5, -10),
		BackgroundColor3 = C.purple,
		BorderSizePixel = 0,
		Parent = row,
	})
	add_corner(bar, 2)

	new("TextLabel", {
		Size = UDim2.new(1, -110, 1, 0),
		Position = UDim2.new(0, 20, 0, 0),
		BackgroundTransparency = 1,
		Text = label_text,
		TextColor3 = C.text,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})

	local chip = new("Frame", {
		Size = UDim2.fromOffset(76, 24),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		BackgroundColor3 = C.purple_lo,
		BorderSizePixel = 0,
		Parent = row,
	})
	add_corner(chip, 8)

	local chip_label = new("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		TextColor3 = C.purple_hi,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		Parent = chip,
	})

	local function refresh()
		local current = get()
		for _, opt in ipairs(options) do
			if opt.key == current then
				chip_label.Text = opt.text
				return
			end
		end
	end
	refresh()

	row.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
			row.BackgroundColor3 = C.card_hi
		end
	end)
	row.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
			row.BackgroundColor3 = C.card
		end
	end)
	row.Activated:Connect(function()
		local cur = get()
		local idx = 1
		for i, opt in ipairs(options) do
			if opt.key == cur then
				idx = i
				break
			end
		end
		idx = (idx % #options) + 1
		set(options[idx].key)
		refresh()
	end)

	return row
end

local function make_slider(push, label_text, get, set, min, max, fmt)
	local row = new("Frame", {
		BackgroundColor3 = C.card,
		BorderSizePixel = 0,
	})
	add_corner(row, 10)
	add_stroke(row, C.purple, 1, 0.86)
	push(row, 58)

	new("TextLabel", {
		Size = UDim2.new(1, -90, 0, 20),
		Position = UDim2.new(0, 14, 0, 8),
		BackgroundTransparency = 1,
		Text = label_text,
		TextColor3 = C.text,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})

	local value_label = new("TextLabel", {
		Size = UDim2.new(0, 76, 0, 20),
		Position = UDim2.new(1, -88, 0, 8),
		BackgroundTransparency = 1,
		TextColor3 = C.purple_hi,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = row,
	})

	local track = new("Frame", {
		Size = UDim2.new(1, -28, 0, 8),
		Position = UDim2.new(0, 14, 0, 40),
		BackgroundColor3 = C.purple_lo,
		BorderSizePixel = 0,
		Parent = row,
	})
	add_corner(track, 4)

	local fill = new("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = C.purple,
		BorderSizePixel = 0,
		Parent = track,
	})
	add_corner(fill, 4)

	local knob = new("Frame", {
		Size = UDim2.fromOffset(18, 18),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		BackgroundColor3 = C.purple_hi,
		BorderSizePixel = 0,
		Parent = track,
	})
	add_corner(knob, 9)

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
		AutoButtonColor = false,
		Parent = row,
	})

	hit.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= Enum.UserInputType.Touch and t ~= Enum.UserInputType.MouseButton1 then return end
		if pointer.input then return end

		local start_pos = input.Position
		local last_x = start_pos.X
		local lock = nil

		pointer.input = input
		pointer.move = function(pos)
			last_x = pos.X
			local dx, dy = pos.X - start_pos.X, pos.Y - start_pos.Y

			if lock == nil then
				if math.abs(dx) < 8 and math.abs(dy) < 8 then return end
				if math.abs(dx) > math.abs(dy) * 1.2 then
					lock = "slide"
					apply(pos.X)
				else
					lock = "scroll"
				end
			elseif lock == "slide" then
				apply(pos.X)
			end
		end
		pointer.finish = function()
			if lock == nil then apply(last_x) end
		end
	end)

	return row
end

--══════════════════════════════════════════════════════════
--  CONSTRUÇÃO DO PAINEL
--══════════════════════════════════════════════════════════
local fov_circle
local screen_gui

-- Mantém todas as rotinas apontando para a câmera atual após respawn/troca de câmera.
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	local new_camera = Workspace.CurrentCamera
	if new_camera then
		Camera = new_camera
		if fov_circle then
			fov_circle.Size = UDim2.fromOffset(Config.fov * 2, Config.fov * 2)
		end
	end
end)

local function build_hub()
	local player_gui = LocalPlayer:WaitForChild("PlayerGui")
	local old_gui = player_gui:FindFirstChild("NyxHub")
	if old_gui then old_gui:Destroy() end

	screen_gui = new("ScreenGui", {
		Name = "NyxHub",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player_gui,
	})

	esp_layer = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Active = false,
		ZIndex = 1,
		Parent = screen_gui,
	})

	fov_circle = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(Config.fov * 2, Config.fov * 2),
		BackgroundTransparency = 1,
		Active = false,
		Visible = false,
		ZIndex = 2,
		Parent = screen_gui,
	})
	add_corner(fov_circle, 9999)
	add_stroke(fov_circle, C.purple_hi, 2, 0.25)

	local main = new("Frame", {
		Size = UDim2.fromOffset(276, 436),
		Position = UDim2.new(0, 14, 0, 64),
		BackgroundColor3 = C.bg,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = screen_gui,
	})
	add_corner(main, 16)
	add_stroke(main, C.purple, 1.5, 0.35)

	local function scaled_height()
		local vp = Camera.ViewportSize
		local k = math.clamp(math.min(vp.X / 860, vp.Y / 700), 0.85, 1)
		return math.floor(436 * k)
	end

	local top_glow = new("Frame", {
		Size = UDim2.new(1, -40, 0, 4),
		Position = UDim2.new(0, 20, 0, 0),
		BackgroundColor3 = C.purple,
		BorderSizePixel = 0,
		Parent = main,
	})
	add_corner(top_glow, 2)

	local header = new("Frame", {
		Size = UDim2.new(1, 0, 0, 50),
		BackgroundTransparency = 1,
		Parent = main,
	})

	local dot = new("Frame", {
		Size = UDim2.fromOffset(9, 9),
		Position = UDim2.fromOffset(18, 21),
		BackgroundColor3 = C.muted,
		BorderSizePixel = 0,
		Parent = header,
	})
	add_corner(dot, 9999)

	new("TextLabel", {
		Size = UDim2.fromOffset(130, 20),
		Position = UDim2.fromOffset(34, 12),
		BackgroundTransparency = 1,
		Text = "NYX",
		TextColor3 = C.text,
		Font = Enum.Font.GothamBlack,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = header,
	})

	new("TextLabel", {
		Size = UDim2.fromOffset(130, 16),
		Position = UDim2.fromOffset(34, 30),
		BackgroundTransparency = 1,
		Text = "painel mobile",
		TextColor3 = C.purple_hi,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = header,
	})

	local badge = new("Frame", {
		Size = UDim2.fromOffset(62, 18),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -46, 0, 16),
		BackgroundColor3 = C.purple_lo,
		BorderSizePixel = 0,
		Parent = header,
	})
	add_corner(badge, 9)

	new("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "PREMIUM",
		TextColor3 = C.purple_hi,
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		Parent = badge,
	})

	local min_btn = new("TextButton", {
		Size = UDim2.fromOffset(28, 28),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 11),
		BackgroundColor3 = C.card,
		BorderSizePixel = 0,
		Text = "−",
		TextColor3 = C.text,
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		AutoButtonColor = false,
		Parent = header,
	})
	add_corner(min_btn, 8)
	add_stroke(min_btn, C.purple, 1, 0.8)

	local drag_handle = new("TextButton", {
		Size = UDim2.new(1, -44, 0, 50),
		Position = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Parent = header,
	})
	drag_handle.ZIndex = 0
	make_draggable(main, drag_handle)

	local tab_bar = new("Frame", {
		Size = UDim2.new(1, -20, 0, 36),
		Position = UDim2.new(0, 10, 0, 52),
		BackgroundColor3 = C.panel,
		BorderSizePixel = 0,
		Parent = main,
	})
	add_corner(tab_bar, 10)

	local tabs = {}
	local tab_names = { "mira", "visual", "movimento" }
	local tab_count = #tab_names

	for i, name in ipairs(tab_names) do
		local btn = new("TextButton", {
			Size = UDim2.new(1 / tab_count, -3, 1, -4),
			Position = UDim2.new((i - 1) / tab_count, 1.5, 0, 2),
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
			Text = string.upper(name),
			TextColor3 = C.muted,
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			Parent = btn,
		})
		tabs[name] = { btn = btn, label = label }
	end

	local function make_scroll()
		local scroll = new("ScrollingFrame", {
			Size = UDim2.new(1, -16, 1, -104),
			Position = UDim2.new(0, 8, 0, 96),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 4,
			ScrollBarImageColor3 = C.purple,
			ScrollBarImageTransparency = 0.3,
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.None,
			ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
			ScrollingEnabled = true,
			ClipsDescendants = true,
			Visible = false,
			Parent = main,
		})
		local push, finish = build_column(scroll)
		return scroll, push, finish
	end

	local scroll_aim, push_aim, finish_aim = make_scroll()
	local scroll_vis, push_vis, finish_vis = make_scroll()
	local scroll_mov, push_mov, finish_mov = make_scroll()
	tabs.mira.scroll = scroll_aim
	tabs.visual.scroll = scroll_vis
	tabs.movimento.scroll = scroll_mov

	--════ aba MIRA ════
	make_section(push_aim, "ALVOS")
	local _, refresh_aim_toggle = make_toggle(push_aim, "Mira automática", function() return Config.aim_enabled end, function(v)
		Config.aim_enabled = v
		fov_circle.Visible = v
	end)
	make_slider(push_aim, "FOV", function() return Config.fov end, function(v)
		Config.fov = math.floor(v)
		fov_circle.Size = UDim2.fromOffset(Config.fov * 2, Config.fov * 2)
	end, 40, 300, function(v) return string.format("%d px", math.floor(v)) end)
	make_slider(push_aim, "Força", function() return Config.strength * 100 end, function(v)
		Config.strength = v / 100
	end, 2, 60, function(v) return string.format("%d%%", math.floor(v)) end)
	make_slider(push_aim, "Alcance", function() return Config.range end, function(v)
		Config.range = math.floor(v)
	end, 100, 1000, function(v) return string.format("%d m", math.floor(v)) end)

	make_section(push_aim, "FILTROS")
	make_cycle(push_aim, "Filtro de time", function() return Config.team_mode end, function(v)
		Config.team_mode = v
	end, TEAM_MODES)
	make_toggle(push_aim, "Só visíveis", function() return Config.vis_check end, function(v)
		Config.vis_check = v
	end)
	make_toggle(push_aim, "Só cabeça", function() return Config.head_only end, function(v)
		Config.head_only = v
	end)
	make_toggle(push_aim, "Predição", function() return Config.prediction end, function(v)
		Config.prediction = v
	end)
	finish_aim()

	--════ aba VISUAL ════
	make_section(push_vis, "RENDERIZAÇÃO")
	make_toggle(push_vis, "ESP", function() return Config.esp end, function(v)
		Config.esp = v
	end)
	make_toggle(push_vis, "Chams", function() return Config.chams end, function(v)
		Config.chams = v
	end)
	make_toggle(push_vis, "Traço", function() return Config.tracers end, function(v)
		Config.tracers = v
	end)

	make_section(push_vis, "INFORMAÇÕES")
	make_toggle(push_vis, "Nomes", function() return Config.names end, function(v)
		Config.names = v
	end)
	make_toggle(push_vis, "Distância", function() return Config.distance end, function(v)
		Config.distance = v
	end)
	make_toggle(push_vis, "Barra de vida", function() return Config.health_bar end, function(v)
		Config.health_bar = v
	end)
	make_slider(push_vis, "Alcance visual", function() return Config.esp_range end, function(v)
		Config.esp_range = math.floor(v)
	end, 100, 1000, function(v) return string.format("%d m", math.floor(v)) end)
	finish_vis()

	--════ aba MOVIMENTO ════
	make_section(push_mov, "MOVIMENTO")
	make_toggle(push_mov, "Velocidade", function() return Config.speed_enabled end, function(v)
		Config.speed_enabled = v
		apply_movement()
	end)
	make_slider(push_mov, "Velocidade", function() return Config.speed end, function(v)
		Config.speed = math.floor(v)
		if Config.speed_enabled then apply_movement() end
	end, 16, 250, function(v) return string.format("%d ws", math.floor(v)) end)

	make_toggle(push_mov, "Força do pulo", function() return Config.jump_enabled end, function(v)
		Config.jump_enabled = v
		apply_movement()
	end)
	make_slider(push_mov, "Pulo", function() return Config.jump end, function(v)
		Config.jump = math.floor(v)
		if Config.jump_enabled then apply_movement() end
	end, 50, 300, function(v) return string.format("%d jp", math.floor(v)) end)

	make_section(push_mov, "FÍSICA")
	make_toggle(push_mov, "Atravessar paredes", function() return Config.noclip end, function(v)
		Config.noclip = v
	end)
	make_toggle(push_mov, "Pulo infinito", function() return Config.inf_jump end, function(v)
		Config.inf_jump = v
	end)
	finish_mov()

	--════ troca de aba ════
	local current_tab = "mira"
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
		t.btn.Activated:Connect(function() select_tab(name) end)
	end
	select_tab("mira")

	--════ minimizar ════
	local minimized = false
	local function sync_size()
		local h = scaled_height()
		if minimized then
			main.Size = UDim2.fromOffset(276, 50)
		else
			main.Size = UDim2.fromOffset(276, h)
		end
	end
	sync_size()
	Camera:GetPropertyChangedSignal("ViewportSize"):Connect(sync_size)

	min_btn.Activated:Connect(function()
		minimized = not minimized
		tab_bar.Visible = not minimized
		scroll_aim.Visible = (not minimized) and current_tab == "mira"
		scroll_vis.Visible = (not minimized) and current_tab == "visual"
		scroll_mov.Visible = (not minimized) and current_tab == "movimento"
		min_btn.Text = minimized and "+" or "−"
		sync_size()
	end)

	--════ status do cabeçalho ════
	task.spawn(function()
		while main.Parent do
			local any_on = Config.aim_enabled or Config.esp or Config.chams
				or Config.speed_enabled or Config.noclip
			dot.BackgroundColor3 = any_on and C.purple_hi or C.muted
			task.wait(0.15)
		end
	end)

	--════ botão rápido ════
	local quick = new("TextButton", {
		Size = UDim2.fromOffset(64, 64),
		Position = UDim2.new(1, -82, 1, -160),
		BackgroundColor3 = C.bg,
		BorderSizePixel = 0,
		Text = "MIRA",
		TextColor3 = C.muted,
		Font = Enum.Font.GothamBlack,
		TextSize = 11,
		AutoButtonColor = false,
		ZIndex = 6,
		Parent = screen_gui,
	})
	add_corner(quick, 9999)
	add_stroke(quick, C.purple, 2, 0.2)

	local function refresh_quick()
		quick.TextColor3 = Config.aim_enabled and C.text or C.muted
		quick.BackgroundColor3 = Config.aim_enabled and C.purple or C.bg
		quick.Text = Config.aim_enabled and "ATIVA" or "MIRA"
	end
	refresh_quick()

	make_draggable(quick, quick, function()
		Config.aim_enabled = not Config.aim_enabled
		fov_circle.Visible = Config.aim_enabled
		refresh_aim_toggle()
		refresh_quick()
	end)
end

--══════════════════════════════════════════════════════════
--  EXECUÇÃO
--══════════════════════════════════════════════════════════
local ok, err = pcall(build_hub)
if not ok then
	warn("[NyxHub] erro ao montar: " .. tostring(err))
	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	if pg then
		local gui = Instance.new("ScreenGui")
		gui.Name = "NyxHubErro"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 1000
		gui.Parent = pg

		local box = Instance.new("TextLabel")
		box.Size = UDim2.new(1, -40, 0, 94)
		box.Position = UDim2.new(0, 20, 0, 40)
		box.BackgroundColor3 = Color3.fromRGB(30, 0, 0)
		box.TextColor3 = Color3.fromRGB(255, 120, 120)
		box.Font = Enum.Font.Code
		box.TextSize = 12
		box.TextWrapped = true
		box.Text = "NyxHub erro:\n" .. tostring(err)
		box.Parent = gui
	end
end

--══════════════════════════════════════════════════════════
--  MIRA: empurrão suave após a câmera normal, sem travar
--══════════════════════════════════════════════════════════
RunService:BindToRenderStep("NyxAim", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if not Config.aim_enabled or dragging_camera then return end

	local char = local_char()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end

	local target = get_target()
	if not target then return end

	local cam_pos = Camera.CFrame.Position
	local goal = CFrame.lookAt(cam_pos, aim_point(target))
	local alpha = math.clamp(Config.strength * dt * 60, 0, 0.45)
	Camera.CFrame = Camera.CFrame:Lerp(goal, alpha)
end)

--══════════════════════════════════════════════════════════
--  LOOP: noclip + ESP
--══════════════════════════════════════════════════════════
local esp_accum = 0

LocalPlayer.CharacterAdded:Connect(function(character)
	was_immaterial = false
	task.spawn(function()
		local hum = character:WaitForChild("Humanoid", 10)
		if hum and character == LocalPlayer.Character then
			apply_movement()
			if not Config.noclip then
				set_noclip_state(character, false)
			end
		end
	end)
end)

RunService.RenderStepped:Connect(function(dt)
	local should_be_immaterial = false
	if Config.noclip then
		local char = local_char()
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and hum.Health > 0 and root then
			local moving = hum.MoveDirection.Magnitude > 0.05
				or math.abs(root.AssemblyLinearVelocity.Y) > 1
			should_be_immaterial = moving
		end
	end

	if should_be_immaterial then
		set_noclip_state(local_char(), true)
		was_immaterial = true
	elseif was_immaterial or not Config.noclip then
		set_noclip_state(local_char(), false)
		was_immaterial = false
	end

	esp_accum = esp_accum + dt
	if esp_accum >= 0.05 then
		esp_accum = 0
		update_esp()
	end
end)