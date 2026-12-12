--!strict
-- Inimigos com modelo (spec 015, AC-13): o servidor continua movendo o cubo (a autoridade); aqui o
-- cubo some só neste cliente e um clone de ReplicatedStorage.EnemyModels.<id> o segue, virado para onde
-- anda e com quique. Sem modelo para o id, o cubo continua visível. Chefões "*Mundo" usam o modelo do mapa.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Enemies = require(Shared:WaitForChild("Config"):WaitForChild("Enemies")) :: any

local BOUNCE_HEIGHT = 0.35
local BOUNCE_RATE = 9 -- rad/s
local TURN_SPEED = 12 -- suavização da virada

local EnemyVisuals = {}

type Visual = { part: BasePart, model: Model, yaw: number, last: Vector3, phase: number }

local visuals: { [BasePart]: Visual } = {}
local folder: Folder? = nil
local started = false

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
			task.defer(watch, child) -- o nome já vem certo; espera um frame pelos atributos
		end)
		for _, child in models:GetChildren() do
			watch(child)
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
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
