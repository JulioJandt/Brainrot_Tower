--!strict
-- Anima o modelo inteiro da torre (spec 012), sem rig: só PivotTo de um CFrame por frame.
-- Parada: balança de leve (aéreos flutuam). Ataque: avanço, giro ou pulo (kit.anim), virada para o
-- alvo (frente do modelo = −Z). Sobrevoo (kit.fly): decola, passa sobre os alvos e volta.
-- Os modelos são os Models que o servidor põe em Workspace.MatchModels com o atributo TowerUid.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Attacks")) :: any

local TowerAnimator = {}

type Anim = { kind: string, start: number, dur: number }
type Flight = { start: number, points: { Vector3 }, times: { number } }
type Tracked = {
	model: Model,
	base: Vector3, -- posição do pé (pivô)
	facing: CFrame, -- rotação atual (virada para o último alvo)
	phase: number,
	flying: boolean, -- aéreo: flutua
	anim: Anim?,
	flight: Flight?,
	lastOffset: Vector3?,
	lastYaw: number,
	lastRoll: number,
}

local ANIM_DURATION = { lunge = 0.25, spin = 0.45, hop = 0.35 }
local tracked: { [Model]: Tracked } = {}
local byUid: { [number]: Tracked } = {}

local function track(model: Instance)
	if not model:IsA("Model") or tracked[model] ~= nil then
		return
	end
	local uid = model:GetAttribute("TowerUid")
	if type(uid) ~= "number" then
		return
	end
	local pivot = model:GetPivot()
	local t: Tracked = {
		model = model,
		base = pivot.Position,
		facing = pivot.Rotation,
		phase = math.random() * math.pi * 2,
		flying = model:GetAttribute("Flying") == true,
		anim = nil,
		flight = nil,
		lastOffset = nil,
		lastYaw = 0,
		lastRoll = 0,
	}
	-- sombra circular no chão (some junto com o modelo; fica no Workspace, fora de MatchModels)
	local extents = model:GetExtentsSize()
	local diameter = math.clamp(math.max(extents.X, extents.Z) * 1.1, 2, 7)
	local shadow = Instance.new("Part")
	shadow.Name = "TowerShadow"
	shadow.Shape = Enum.PartType.Cylinder
	shadow.Anchored = true
	shadow.CanCollide = false
	shadow.CanQuery = false
	shadow.CanTouch = false
	shadow.CastShadow = false
	shadow.Color = Color3.fromRGB(0, 0, 0)
	shadow.Transparency = 0.6
	shadow.Material = Enum.Material.SmoothPlastic
	shadow.Size = Vector3.new(0.1, diameter, diameter)
	shadow.CFrame = CFrame.new(pivot.Position.X, pivot.Position.Y + 0.08, pivot.Position.Z)
		* CFrame.Angles(0, 0, math.rad(90))
	shadow.Parent = workspace
	tracked[model] = t
	byUid[uid] = t
	model.Destroying:Connect(function()
		shadow:Destroy()
		tracked[model] = nil
		if byUid[uid] == t then
			byUid[uid] = nil
		end
	end)
end

local function flightPosition(f: Flight, now: number): Vector3?
	local elapsed = now - f.start
	local n = #f.times
	if elapsed >= f.times[n] then
		return nil
	end
	for i = 2, n do
		if elapsed <= f.times[i] then
			local span = f.times[i] - f.times[i - 1]
			local a = if span > 0 then (elapsed - f.times[i - 1]) / span else 1
			a = a * a * (3 - 2 * a) -- suaviza
			return f.points[i - 1]:Lerp(f.points[i], a)
		end
	end
	return nil
end

local function update(t: Tracked, now: number)
	local offset = Vector3.zero
	local roll = 0
	local yaw = 0
	local sway = math.sin(now * 2 + t.phase)
	if t.flying then
		offset += Vector3.new(0, 1.5 + 0.5 * math.sin(now * 2.4 + t.phase), 0)
	end
	roll = sway * 0.05
	-- respirar: sobe e desce de leve (idle)
	offset += Vector3.new(0, 0.12 * math.sin(now * 3 + t.phase), 0)

	local flight = t.flight
	if flight then
		local p = flightPosition(flight, now)
		if p then
			local dir = p - t.model:GetPivot().Position
			local flat = Vector3.new(dir.X, 0, dir.Z)
			if flat.Magnitude > 0.05 then
				t.facing = CFrame.lookAt(Vector3.zero, flat.Unit)
			end
			t.lastOffset = nil
			t.model:PivotTo(CFrame.new(p) * t.facing * CFrame.Angles(0, 0, roll * 2))
			return
		end
		t.flight = nil
	end

	local anim = t.anim
	if anim then
		local p = (now - anim.start) / anim.dur
		if p >= 1 then
			t.anim = nil
		elseif anim.kind == "lunge" then
			offset += t.facing.LookVector * math.sin(math.pi * p) * 1.3
		elseif anim.kind == "spin" then
			yaw = p * math.pi * 2
		elseif anim.kind == "hop" then
			offset += Vector3.new(0, math.sin(math.pi * p) * 2.2, 0)
		end
	end
	if
		t.lastOffset ~= nil
		and (offset - t.lastOffset).Magnitude < 0.01
		and math.abs(yaw - t.lastYaw) < 0.002
		and math.abs(roll - t.lastRoll) < 0.002
	then
		return -- mudança desprezível: não mexe no modelo
	end
	t.lastOffset, t.lastYaw, t.lastRoll = offset, yaw, roll
	t.model:PivotTo(CFrame.new(t.base + offset) * t.facing * CFrame.Angles(0, yaw, roll))
end

-- Chamado a cada ataque (decodificado do TowerAttacks): vira para o alvo e toca o movimento.
function TowerAnimator.onAttack(uid: number, vfx: string, hits: { Vector3 })
	local t = byUid[uid]
	local kit = Config.ByVfx[vfx]
	if t == nil or kit == nil then
		return
	end
	local now = os.clock()
	local target = hits[1]
	if target then
		local flat = Vector3.new(target.X - t.base.X, 0, target.Z - t.base.Z)
		if flat.Magnitude > 0.05 then
			t.facing = CFrame.lookAt(Vector3.zero, flat.Unit)
		end
	end
	if kit.fly == true and t.flight == nil and #hits > 0 then
		local F = Config.Flight
		local up = Vector3.new(0, F.height, 0)
		local first = hits[1] + up
		local last = hits[#hits] + up
		if (last - first).Magnitude < 4 then
			last = first + t.facing.LookVector * 6
		end
		t.flight = {
			start = now,
			points = { t.base, first, last, t.base },
			times = { 0, F.out, F.out + F.pass, F.out + F.pass + F.back },
		}
		return
	end
	local dur = ANIM_DURATION[kit.anim] or 0.25
	t.anim = { kind = kit.anim, start = now, dur = dur }
end

local heartbeat: RBXScriptConnection? = nil
local childAdded: RBXScriptConnection? = nil

local function untrack(model: Model)
	local uid = model:GetAttribute("TowerUid")
	local t = tracked[model]
	tracked[model] = nil
	if type(uid) == "number" and byUid[uid] == t then
		byUid[uid] = nil
	end
end

-- Fim da partida: para de animar e solta as conexões.
function TowerAnimator.stop()
	if heartbeat then
		heartbeat:Disconnect()
		heartbeat = nil
	end
	if childAdded then
		childAdded:Disconnect()
		childAdded = nil
	end
	table.clear(tracked)
	table.clear(byUid)
end

function TowerAnimator.start()
	local models = workspace:WaitForChild("MatchModels")
	childAdded = models.ChildAdded:Connect(function(child)
		task.defer(track, child) -- atributos e pivô já chegaram; espera um frame
	end)
	for _, child in models:GetChildren() do
		track(child)
	end
	heartbeat = RunService.Heartbeat:Connect(function()
		local now = os.clock()
		for model, t in tracked do
			if model:GetAttribute("Sold") == true then
				untrack(model)
			else
				update(t, now)
			end
		end
	end)
end

return TowerAnimator
