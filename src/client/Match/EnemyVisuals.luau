--!strict
-- Inimigos com modelo (spec 015, AC-13): o servidor continua movendo o cubo (a autoridade); aqui o
-- cubo some só neste cliente e um clone de ReplicatedStorage.EnemyModels.<id> o segue, virado para onde
-- anda e com quique. Sem modelo para o id, o cubo continua visível. Chefões "*Mundo" usam o modelo do mapa.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Enemies = require(Shared:WaitForChild("Config"):WaitForChild("Enemies")) :: any
local Towers = require(Shared:WaitForChild("Config"):WaitForChild("Brainrots")) :: any
local Strings = require(Shared:WaitForChild("Strings")) :: any
local Players = game:GetService("Players")

local BOUNCE_HEIGHT = 0.35
local BOUNCE_RATE = 9 -- rad/s
local TURN_SPEED = 12 -- suavização da virada

local EnemyVisuals = {}

type Visual = { part: BasePart, model: Model, yaw: number, last: Vector3, phase: number }

local visuals: { [BasePart]: Visual } = {}
local folder: Folder? = nil
local started = false
local lastHiddenCheck = 0

local function templateFor(id: string): (Model?, number)
	local models = ReplicatedStorage:FindFirstChild("EnemyModels")
	if models == nil then
		return nil, 1
	end
	local t = models:FindFirstChild(id)
	local ratio = 1
	if t == nil then
		local base = string.gsub(id, "Mundo$", "")
		t = models:FindFirstChild(base)
		local def, baseDef = Enemies[id], Enemies[base]
		if def and baseDef and def.scale and baseDef.scale then
			ratio = def.scale / baseDef.scale
		end
	end
	if t and t:IsA("Model") and t.PrimaryPart then
		return t, ratio
	end
	return nil, 1
end

-- Ícones sobre os especiais (👻 🦇 🛡), lidos dos atributos do cubo do servidor (spec 016).
local hiddenParts: { [BasePart]: boolean } = {}

local function decorate(part: Instance)
	if not part:IsA("BasePart") then
		return
	end
	local icons = ""
	if part:GetAttribute("Hidden") == true then
		icons ..= Strings.IconHidden
		hiddenParts[part] = true
		part.Destroying:Connect(function()
			hiddenParts[part] = nil
		end)
	end
	if part:GetAttribute("Flying") == true then
		icons ..= Strings.IconFlying
	end
	if part:GetAttribute("Armor") ~= nil then
		icons ..= Strings.IconArmor
	end
	if icons == "" or part:FindFirstChild("SpecialIcons") then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "SpecialIcons"
	gui.Size = UDim2.fromOffset(70, 36)
	gui.StudsOffset = Vector3.new(0, part.Size.Y / 2 + 2.5, 0)
	gui.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Text = icons
	label.Parent = gui
	gui.Parent = part
end

-- Escondido: semitransparente, a menos que uma torre minha com detecção o alcance.
local function updateHidden()
	local me = Players.LocalPlayer
	local models = workspace:FindFirstChild("MatchModels")
	if models == nil then
		return
	end
	local mine: { { pos: Vector3, range: number } } = {}
	for _, child in models:GetChildren() do
		if child:IsA("BasePart") and child:GetAttribute("OwnerId") == me.UserId then
			local def = Towers[child:GetAttribute("TowerId")]
			local level = (child:GetAttribute("Level") :: number?) or 1
			if def and def.detectLevel and level >= def.detectLevel then
				table.insert(
					mine,
					{ pos = child.Position, range = (child:GetAttribute("Range") :: number?) or def.range }
				)
			end
		end
	end
	for part in hiddenParts do
		local seen = false
		for _, t in mine do
			if (t.pos - part.Position).Magnitude <= t.range then
				seen = true
				break
			end
		end
		local mod = if seen then 0 else 0.7
		local v = visuals[part]
		if v then
			part.LocalTransparencyModifier = 1
			for _, d in v.model:GetDescendants() do
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = mod
				end
			end
		else
			part.LocalTransparencyModifier = mod
		end
	end
end

local function drop(part: BasePart)
	local v = visuals[part]
	if v then
		visuals[part] = nil
		v.model:Destroy()
	end
end

local function watch(part: Instance)
	if not part:IsA("BasePart") or part:GetAttribute("OwnerId") ~= nil or visuals[part] ~= nil then
		return
	end
	local template, ratio = templateFor(part.Name)
	if template == nil or folder == nil then
		return
	end
	local model = template:Clone()
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	if ratio ~= 1 then
		model:ScaleTo(model:GetScale() * ratio)
	end
	part.LocalTransparencyModifier = 1 -- esconde o cubo só aqui
	model.Parent = folder
	visuals[part] =
		{ part = part, model = model, yaw = 0, last = part.Position, phase = math.random() * 6.28 }
	part.Destroying:Connect(function()
		drop(part)
	end)
	part:GetAttributeChangedSignal("Killed"):Connect(function()
		task.delay(0.15, drop, part)
	end)
end

function EnemyVisuals.start()
	if started then
		return
	end
	started = true
	local f = Instance.new("Folder")
	f.Name = "EnemyVisuals"
	f.Parent = workspace
	folder = f
	task.spawn(function()
		local models = workspace:WaitForChild("MatchModels")
		models.ChildAdded:Connect(function(child)
			task.defer(function()
				decorate(child)
				watch(child)
			end) -- o nome já vem certo; espera um frame pelos atributos
		end)
		for _, child in models:GetChildren() do
			decorate(child)
			watch(child)
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		local clock = os.clock()
		if clock - lastHiddenCheck > 0.2 then
			lastHiddenCheck = clock
			updateHidden()
		end
		local now = os.clock()
		for part, v in visuals do
			if part.Parent == nil then
				drop(part)
				continue
			end
			local pos = part.Position
			local feet = Vector3.new(pos.X, pos.Y - part.Size.Y / 2, pos.Z)
			local delta = Vector3.new(pos.X - v.last.X, 0, pos.Z - v.last.Z)
			if delta.Magnitude > 0.001 then
				-- frente do modelo = −Z; yaw que aponta −Z para a direção do movimento
				local target = math.atan2(-delta.X, -delta.Z)
				local diff = (target - v.yaw + math.pi) % (2 * math.pi) - math.pi
				v.yaw += diff * math.min(1, TURN_SPEED * dt)
			end
			v.last = pos
			local bounce = math.abs(math.sin(now * BOUNCE_RATE + v.phase)) * BOUNCE_HEIGHT
			v.model:PivotTo(CFrame.new(feet + Vector3.new(0, bounce, 0)) * CFrame.Angles(0, v.yaw, 0))
		end
	end)
end

return EnemyVisuals
