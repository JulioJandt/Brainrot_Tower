--!strict
-- Efeitos visuais dos ataques (spec 012). Cartunescos: água, confete, fumaça colorida; nada violento.
-- Tudo feito com Parts de um pool (no máx. MaxLiveParts vivas ao mesmo tempo) + Tween.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Attacks")) :: any
local Theme =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Theme")) :: any

local AttackVfx = {}

export type Attack = {
	vfx: string,
	level: number,
	origin: Vector3,
	hits: { Vector3 },
}

local folder: Folder? = nil
local free: { Part } = {}
local live = 0

local function getFolder(): Folder
	local f = folder
	if f == nil or f.Parent == nil then
		f = Instance.new("Folder")
		f.Name = "AttackVfx"
		f.Parent = workspace
		folder = f
	end
	return f :: Folder
end

-- Geração: AttackVfx.clear() a incrementa e invalida tudo que ainda estava agendado.
-- ctx = contexto do ataque em curso (nível e orçamento de threads), herdado pelos later aninhados.
type Ctx = { gen: number, level: number, budget: number }
local generation = 0
local ctx: Ctx = { gen = 0, level = 3, budget = 0 }

-- task.delay do ataque: ignorado se a geração mudou ou o orçamento de threads acabou.
local function later(delay: number, fn: (...any) -> (), ...: any)
	local mine = ctx
	if mine.gen ~= generation or mine.budget <= 0 then
		return
	end
	mine.budget -= 1
	local args = table.pack(...)
	task.delay(delay, function()
		if mine.gen ~= generation then
			return
		end
		local previous = ctx
		ctx = mine
		fn(table.unpack(args, 1, args.n))
		ctx = previous
	end)
end

local function acquire(): Part?
	if live >= Config.MaxLiveParts then
		return nil
	end
	-- perto do limite, só o nível 3 tem prioridade
	if live > Config.MaxLiveParts * Config.LowPriorityCut and ctx.level < 3 then
		return nil
	end
	local p = table.remove(free)
	if p == nil then
		p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
	end
	live += 1
	return p
end

local function release(p: Part)
	live -= 1
	p.Parent = nil
	table.insert(free, p)
end

-- Pega uma Part do pool, configura, anima até `goal` e devolve ao pool depois de `dur`.
local function fx(
	shape: Enum.PartType,
	color: Color3,
	size: Vector3,
	cf: CFrame,
	goal: { [string]: any },
	dur: number,
	material: Enum.Material?
): Part?
	local p = acquire()
	if p == nil then
		return nil
	end
	p.Shape = shape
	p.Material = material or Enum.Material.Neon
	p.Color = color
	p.Transparency = 0
	p.Size = size
	p.CFrame = cf
	p.Parent = getFolder()
	TweenService:Create(p, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
	local g = generation
	task.delay(dur + 0.05, function()
		if g == generation then
			release(p)
		end
	end)
	return p
end

local BALL = Enum.PartType.Ball
local BLOCK = Enum.PartType.Block
local CYL = Enum.PartType.Cylinder

local function rainbow(): Color3
	return Color3.fromHSV(math.random(), 0.7, 1)
end

-- Confete / fumaça colorida subindo e sumindo.
-- Feito com partículas (não gasta Parts do pool); `particles` é ligado mais abaixo, depois de `emit`.
local particles: ((pos: Vector3, color: Color3?, count: number, spread: number) -> ())? = nil
local function puff(pos: Vector3, color: Color3?, count: number, spread: number?)
	local s = spread or 3
	local p = particles
	if p then
		p(pos, color, count, s)
		return
	end
	for _ = 1, count do
		local target = pos
			+ Vector3.new((math.random() - 0.5) * s, 1 + math.random() * s, (math.random() - 0.5) * s)
		fx(
			BALL,
			color or rainbow(),
			Vector3.one * 0.7,
			CFrame.new(pos),
			{ Position = target, Transparency = 1, Size = Vector3.one * 0.2 },
			0.5
		)
	end
end

-- Esfera que cresce até o raio e some (explosão de área).
local function blob(pos: Vector3, color: Color3, radius: number, dur: number?)
	fx(
		BALL,
		color,
		Vector3.one * 0.5,
		CFrame.new(pos),
		{ Size = Vector3.one * radius * 2, Transparency = 0.85 },
		dur or 0.45,
		Enum.Material.ForceField
	)
end

-- Anel achatado que se expande (onda de choque, redemoinho).
local function ring(pos: Vector3, color: Color3, radius: number, dur: number?)
	fx(
		CYL,
		color,
		Vector3.new(0.4, 1, 1),
		CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		{ Size = Vector3.new(0.4, radius * 2, radius * 2), Transparency = 1 },
		dur or 0.5
	)
end

-- Projétil: sai de `from`, chega em `to` e chama `onHit`.
local function shot(from: Vector3, to: Vector3, color: Color3, size: number, dur: number, onHit: (() -> ())?)
	local vfx = Theme.Vfx
	local big = size * vfx.ProjectileScale
	local tint = color
	if ctx.level >= 3 then
		-- nível 3: maior, mais dourado e com brilho no ponto de saída
		big *= vfx.Level3Scale
		tint = color:Lerp(
			Color3.fromRGB(vfx.Level3Tint.r, vfx.Level3Tint.g, vfx.Level3Tint.b),
			vfx.Level3TintAmount
		)
		blob(from, tint, big * 1.5, 0.25)
	end
	-- rastro: risco fino entre a saída e o alvo que some rápido
	local len = (to - from).Magnitude
	if len > 0.5 then
		fx(
			BLOCK,
			tint,
			Vector3.new(big * vfx.TrailThickness, big * vfx.TrailThickness, len),
			CFrame.lookAt((from + to) / 2, to),
			{ Transparency = 1, Size = Vector3.new(0.05, 0.05, len) },
			dur + vfx.TrailSeconds
		)
	end
	fx(BALL, tint, Vector3.one * big, CFrame.new(from), { Position = to }, dur)
	if onHit then
		later(dur, onHit)
	end
end

-- Raio fino entre dois pontos (corrente, raio arco-íris).
local function bolt(a: Vector3, b: Vector3, color: Color3, thick: number, dur: number?)
	local len = (b - a).Magnitude
	if len < 0.1 then
		return
	end
	fx(
		BLOCK,
		color,
		Vector3.new(thick, thick, len),
		CFrame.lookAt((a + b) / 2, b),
		{ Transparency = 1, Size = Vector3.new(thick * 0.3, thick * 0.3, len) },
		dur or 0.4
	)
end

-- Onda larga que avança de `from` até `to` (tsunami, batida, bafo).
local function wave(from: Vector3, to: Vector3, color: Color3, width: number, height: number, dur: number)
	local dir = to - from
	if dir.Magnitude < 0.5 then
		return
	end
	local p = fx(
		BLOCK,
		color,
		Vector3.new(width, height, 1.5),
		CFrame.lookAt(from + Vector3.new(0, height / 2, 0), to + Vector3.new(0, height / 2, 0)),
		{
			CFrame = CFrame.lookAt(
				to + Vector3.new(0, height / 2, 0),
				to + dir + Vector3.new(0, height / 2, 0)
			),
		},
		dur,
		Enum.Material.Glass
	)
	if p then
		TweenService:Create(p, TweenInfo.new(dur, Enum.EasingStyle.Linear), { Transparency = 0.7 }):Play()
	end
end

-- Chamas / poça que ficam um tempo no chão.
local function lingering(pos: Vector3, color: Color3, radius: number, dur: number, shape: Enum.PartType?)
	fx(
		shape or CYL,
		color,
		Vector3.new(0.2, radius * 1.4, radius * 1.4),
		CFrame.new(pos + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		{ Transparency = 0.9 },
		dur,
		Enum.Material.Neon
	)
end

-- Peças caindo do céu em volta de `pos`.
local function rain(pos: Vector3, color: Color3?, radius: number, count: number, size: number)
	for i = 1, count do
		later(0.07 * i, function()
			local a = math.random() * math.pi * 2
			local r = math.sqrt(math.random()) * radius
			local ground = pos + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			fx(BALL, color or rainbow(), Vector3.one * size, CFrame.new(ground + Vector3.new(0, 14, 0)), {
				Position = ground,
			}, 0.35)
			later(0.35, puff, ground, color, 2, 1.5)
		end)
	end
end

-- Partículas (não contam no pool de Parts): um emissor por tipo, movido até o ponto e disparado com Emit.
-- As partículas vivem no mundo (LockedToPart = false), então o mesmo emissor serve para vários pontos.
local TEX = "rbxasset://textures/particles/"
type Preset = {
	tex: string,
	life: NumberRange,
	speed: NumberRange,
	size: NumberSequence,
	transp: NumberSequence?,
	accel: Vector3?,
	drag: number?,
	spread: number?,
	light: number?,
	rot: NumberRange?,
	color: ColorSequence?,
}
local function seq(a: number, b: number, c: number?): NumberSequence
	if c then
		return NumberSequence.new({
			NumberSequenceKeypoint.new(0, a),
			NumberSequenceKeypoint.new(0.4, b),
			NumberSequenceKeypoint.new(1, c),
		})
	end
	return NumberSequence.new(a, b)
end
local PRESETS: { [string]: Preset } = {
	sparkle = {
		tex = TEX .. "sparkles_main.dds",
		life = NumberRange.new(0.4, 0.7),
		speed = NumberRange.new(8, 16),
		size = seq(1.2, 0),
		drag = 5,
		spread = 180,
		light = 0.6,
	},
	water = {
		tex = TEX .. "sparkles_main.dds",
		life = NumberRange.new(0.6, 0.9),
		speed = NumberRange.new(14, 24),
		size = seq(1, 0.3),
		accel = Vector3.new(0, -60, 0),
		spread = 35,
		light = 0.3,
		color = ColorSequence.new(Color3.fromRGB(200, 240, 255), Color3.fromRGB(80, 170, 255)),
	},
	foam = {
		tex = TEX .. "smoke_main.dds",
		life = NumberRange.new(0.6, 1),
		speed = NumberRange.new(3, 7),
		size = seq(2, 5),
		transp = seq(0.15, 1),
		spread = 180,
		color = ColorSequence.new(Color3.new(1, 1, 1)),
	},
	fire = {
		tex = TEX .. "fire_main.dds",
		life = NumberRange.new(0.45, 0.8),
		speed = NumberRange.new(4, 9),
		size = seq(3.6, 2.2, 0.3),
		transp = seq(0.4, 0.5, 1),
		accel = Vector3.new(0, 10, 0),
		spread = 25,
		light = 0.75,
		rot = NumberRange.new(-90, 90),
		color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 200, 60)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 110, 20)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(210, 40, 30)),
		}),
	},
	smoke = {
		tex = TEX .. "smoke_main.dds",
		life = NumberRange.new(0.9, 1.4),
		speed = NumberRange.new(2, 5),
		size = seq(2, 6),
		transp = seq(0.3, 1),
		accel = Vector3.new(0, 3, 0),
		spread = 180,
		rot = NumberRange.new(-60, 60),
	},
	confetti = {
		tex = TEX .. "sparkles_main.dds",
		life = NumberRange.new(0.9, 1.4),
		speed = NumberRange.new(14, 22),
		size = seq(0.8, 0.5),
		accel = Vector3.new(0, -30, 0),
		drag = 2,
		spread = 60,
		light = 0.6,
		rot = NumberRange.new(-360, 360),
	},
	snow = {
		tex = TEX .. "sparkles_main.dds",
		life = NumberRange.new(0.8, 1.2),
		speed = NumberRange.new(4, 9),
		size = seq(0.9, 0.2),
		accel = Vector3.new(0, -12, 0),
		spread = 180,
		light = 0.5,
		color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 230, 255)),
	},
	vortex = {
		tex = TEX .. "forcefield_vortex_main.dds",
		life = NumberRange.new(0.6, 0.9),
		speed = NumberRange.new(0, 1),
		size = seq(3, 9),
		transp = seq(0.2, 1),
		light = 0.6,
		rot = NumberRange.new(-400, 400),
	},
}
local pfolder: Folder? = nil
local emitters: { [string]: ParticleEmitter } = {}
local function emitter(kind: string): ParticleEmitter?
	local pf = pfolder
	if pf == nil or pf.Parent == nil then
		pf = Instance.new("Folder")
		pf.Name = "AttackParticles"
		pf.Parent = workspace
		pfolder = pf
		emitters = {}
	end
	local e = emitters[kind]
	if e and e.Parent then
		return e
	end
	local pr = PRESETS[kind]
	if pr == nil then
		return nil
	end
	local anchor = Instance.new("Part")
	anchor.Name = kind
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2
	anchor.Parent = pf
	local pe = Instance.new("ParticleEmitter")
	pe.Enabled = false
	pe.Texture = pr.tex
	pe.Lifetime = pr.life
	pe.Speed = pr.speed
	pe.Size = pr.size
	pe.Transparency = pr.transp or NumberSequence.new(0, 1)
	pe.Acceleration = pr.accel or Vector3.zero
	pe.Drag = pr.drag or 0
	pe.SpreadAngle = Vector2.new(pr.spread or 180, pr.spread or 180)
	pe.LightEmission = pr.light or 0
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = pr.rot or NumberRange.new(0, 0)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Parent = anchor
	emitters[kind] = pe
	return pe
end

-- Dispara `n` partículas do tipo em `pos`. Cor opcional (senão a do preset).
local function emit(kind: string, pos: Vector3, n: number, color: Color3?, dir: Vector3?)
	local pe = emitter(kind)
	if pe == nil then
		return
	end
	local pr = PRESETS[kind]
	if color then
		pe.Color = ColorSequence.new(color)
	else
		pe.Color = pr.color or ColorSequence.new(Color3.new(1, 1, 1))
	end
	local anchor = pe.Parent :: BasePart
	if dir and dir.Magnitude > 0.01 then
		anchor.CFrame = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(-math.pi / 2, 0, 0)
	else
		anchor.CFrame = CFrame.new(pos)
	end
	pe:Emit(n)
end

-- Confete de várias cores (cada cor um Emit).
local CONFETTI = {
	Color3.fromRGB(255, 90, 120),
	Color3.fromRGB(255, 210, 70),
	Color3.fromRGB(90, 200, 255),
	Color3.fromRGB(130, 230, 120),
	Color3.fromRGB(200, 130, 255),
}
local function confetti(pos: Vector3, n: number)
	local each = math.max(1, math.floor(n / #CONFETTI))
	for _, c in CONFETTI do
		emit("confetti", pos, each, c)
	end
end

particles = function(pos: Vector3, color: Color3?, count: number, spread: number)
	local at = pos + Vector3.new(0, 1, 0)
	if color then
		emit("sparkle", at, count * 3, color)
		emit("smoke", at, math.max(1, math.floor(count / 2)), color)
	else
		confetti(at, count * 4)
	end
	if spread >= 4 then
		emit("smoke", at, 2, Color3.fromRGB(235, 235, 245))
	end
end

-- Repete `fn(t)` a cada `step` segundos por `dur` segundos numa só thread (t de 0 a 1).
local function loop(dur: number, step: number, fn: (number) -> ())
	local g = generation
	local mine = ctx
	task.spawn(function()
		local t0 = os.clock()
		while g == generation do
			local t = (os.clock() - t0) / dur
			if t > 1 then
				break
			end
			local previous = ctx
			ctx = mine
			fn(t)
			ctx = previous
			task.wait(step)
		end
	end)
end

local function hitAt(a: Attack, i: number): Vector3
	return a.hits[i] or a.hits[#a.hits] or a.origin
end

local function muzzle(a: Attack): Vector3
	return a.origin + Vector3.new(0, 3, 0)
end

local function kitOf(a: Attack): any
	return Config.ByVfx[a.vfx]
end

-- Estilos reutilizáveis; cada vfx do Config aponta para um com cor/tamanho.
type Style = { style: string, color: Color3?, size: number? }

local C = Color3.fromRGB
local STYLES: { [string]: Style } = {
	jato_agua = { style = "shot", color = C(90, 190, 255), size = 0.9 },
	bolhas = { style = "shot", color = C(190, 235, 255), size = 1.4 },
	tsunami = { style = "wave", color = C(40, 120, 255), size = 6 },
	ovo_bomba = { style = "shot", color = C(255, 250, 225), size = 0.9 },
	ovo_explosivo = { style = "splash", color = C(255, 235, 170), size = 1 },
	chuva_ovos = { style = "rain", color = C(255, 250, 215), size = 1 },
	chute = { style = "melee", color = C(205, 140, 95) },
	chute_duplo = { style = "pair", color = C(205, 140, 95) },
	pisao = { style = "ring", color = C(200, 150, 100) },
	banana = { style = "shot", color = C(255, 225, 60), size = 1.1 },
	bumerangue = { style = "pair", color = C(255, 225, 60) },
	casca = { style = "pool", color = C(255, 235, 90) },
	pneu = { style = "shot", color = C(70, 90, 50), size = 1.2 },
	pneu_quica = { style = "chain", color = C(80, 110, 55) },
	poca_lodo = { style = "pool", color = C(95, 120, 45) },
	mordida = { style = "melee", color = C(90, 210, 120) },
	rabada = { style = "ring", color = C(90, 210, 120) },
	bombardeiro = { style = "bomber", color = C(70, 70, 90) },
	batida = { style = "wave", color = C(255, 150, 90), size = 2 },
	onda_forte = { style = "wave", color = C(255, 120, 60), size = 3 },
	terremoto = { style = "pulses", color = C(190, 130, 90) },
	grao = { style = "shot", color = C(140, 95, 60), size = 0.7 },
	jato_quente = { style = "wave", color = C(255, 170, 110), size = 2.5 },
	rajada = { style = "burst", color = C(150, 100, 65), size = 0.7 },
	bola_neve = { style = "shot", color = C(245, 250, 255), size = 1.2 },
	estilhaco = { style = "splash", color = C(150, 225, 255), size = 1 },
	congelar = { style = "pool", color = C(140, 225, 255) },
	coco = { style = "shot", color = C(140, 95, 60), size = 1.3 },
	tres_cocos = { style = "rain", color = C(140, 95, 60), size = 1.4 },
	avalanche_cocos = { style = "rain", color = C(165, 120, 80), size = 2 },
	giro = { style = "shot", color = C(250, 250, 255), size = 1.2 },
	giro_duplo = { style = "shot", color = C(250, 250, 255), size = 1.2 },
	tornado = { style = "pulses", color = C(245, 240, 255) },
	meteoro_cosmico = { style = "shot", color = C(150, 90, 255), size = 1.4 },
	meteoro_grande = { style = "splash", color = C(120, 80, 255), size = 1.5 },
	raio_cosmico = { style = "flames", color = C(170, 100, 255), size = 4 },
	fruta = { style = "melee", color = C(255, 140, 60) },
	fruta_dupla = { style = "pair", color = C(255, 90, 90) },
	corrente_frutas = { style = "chain", color = C(255, 170, 50) },
	raio_estelar = { style = "bolts", size = 0.8 },
	prisma = { style = "bolts", size = 1 },
	supernova = { style = "nova", size = 1.2 },
}

local RUN: { [string]: (a: Attack, s: Style, kit: any) -> () } = {}

RUN.shot = function(a, s)
	local c = s.color or rainbow()
	for i = 1, math.min(#a.hits, 3) do
		local target = a.hits[i]
		shot(muzzle(a), target, c, s.size or 1, 0.25, function()
			puff(target, c, 3, 2)
		end)
	end
end

RUN.melee = function(a, s)
	local c = s.color or rainbow()
	local target = hitAt(a, 1)
	blob(target, c, 2, 0.3)
	puff(target, c, 4, 2.5)
end

RUN.pair = function(a, s)
	local c = s.color or rainbow()
	local target = hitAt(a, 1)
	for i = 0, 1 do
		later(0.18 * i, function()
			blob(target, c, 2, 0.3)
			puff(target, c, 3, 2)
		end)
	end
	shot(muzzle(a), target, c, 1, 0.2, nil)
end

RUN.splash = function(a, s, kit)
	local c = s.color or rainbow()
	local target = hitAt(a, 1)
	shot(muzzle(a), target, c, s.size or 1, 0.3, function()
		blob(target, c, kit.radius or 4, 0.45)
		puff(target, nil, 6, kit.radius or 4)
	end)
end

RUN.rain = function(a, s, kit)
	local c = s.color
	local target = hitAt(a, 1)
	rain(target, c, kit.radius or 6, if a.vfx == "tres_cocos" then 3 else 8, s.size or 1)
end

RUN.pool = function(a, s, kit)
	local target = hitAt(a, 1)
	local c = s.color or rainbow()
	local r = kit.radius or 5
	blob(target, c, r, 0.35)
	lingering(target, c, r, 2.5)
	puff(target, c, 5, r)
end

RUN.ring = function(a, s, kit)
	local c = s.color or rainbow()
	ring(a.origin, c, kit.radius or 6, 0.5)
	puff(a.origin, c, 5, kit.radius or 6)
end

RUN.pulses = function(a, s, kit)
	local c = s.color or rainbow()
	for i = 1, kit.pulses or 2 do
		later(0.25 * (i - 1), function()
			ring(a.origin, c, kit.radius or 8, 0.55)
			puff(a.origin, c, 3, kit.radius or 8)
		end)
	end
end

RUN.chain = function(a, s)
	local c = s.color or rainbow()
	local from = muzzle(a)
	for i, p in a.hits do
		local to = p + Vector3.new(0, 1, 0)
		later(0.12 * (i - 1), function()
			bolt(from, to, c, 0.7, 0.35)
			blob(p, c, 1.5, 0.3)
			from = to
		end)
	end
end

RUN.bolts = function(a, s)
	for _, p in a.hits do
		bolt(muzzle(a), p + Vector3.new(0, 1, 0), rainbow(), s.size or 1, 0.4)
		puff(p, nil, 2, 2)
	end
end

-- SUPERNOVA: estrela que pulsa, anéis arco-íris e raios em todos os alvos.
RUN.nova = function(a, s)
	local center = a.origin + Vector3.new(0, 3, 0)
	fx(
		BALL,
		Color3.new(1, 1, 1),
		Vector3.one * 2,
		CFrame.new(center),
		{ Size = Vector3.one * 6, Transparency = 1 },
		0.5
	)
	emit("vortex", center, 2, C(255, 160, 255))
	for i = 0, 2 do
		later(0.12 * i, function()
			ring(a.origin, Color3.fromHSV(i / 3, 0.7, 1), 8 + i * 6, 0.6)
			emit("sparkle", center, 12, Color3.fromHSV(math.random(), 0.6, 1))
		end)
	end
	for _, p in a.hits do
		bolt(center, p + Vector3.new(0, 1, 0), rainbow(), s.size or 1, 0.5)
		emit("sparkle", p + Vector3.new(0, 1, 0), 6, rainbow())
		confetti(p + Vector3.new(0, 1, 0), 5)
	end
end

RUN.burst = function(a, s)
	local c = s.color or rainbow()
	for n = 0, 2 do
		later(0.08 * n, function()
			for i = 1, math.min(#a.hits, 3) do
				local target = a.hits[i]
				shot(muzzle(a), target, c, s.size or 0.7, 0.15, function()
					puff(target, c, 2, 1.5)
				end)
			end
		end)
	end
end

-- Ponto mais distante entre os acertos (onde a onda/o fogo termina).
local function farthest(a: Attack): Vector3
	local far = hitAt(a, 1)
	for _, p in a.hits do
		if (p - a.origin).Magnitude > (far - a.origin).Magnitude then
			far = p
		end
	end
	return far
end

type GroupPart = {
	shape: Enum.PartType,
	color: Color3,
	size: Vector3,
	off: CFrame,
	mat: Enum.Material?,
	tr: number?,
}

-- Move um grupo de partes juntas de cf0 até cf1 (cada uma com seu offset local) e some no fim.
local function group(parts: { GroupPart }, cf0: CFrame, cf1: CFrame, dur: number)
	for _, d in parts do
		local p = fx(d.shape, d.color, d.size, cf0 * d.off, { CFrame = cf1 * d.off }, dur, d.mat)
		if p then
			p.Transparency = d.tr or 0
			local info = TweenInfo.new(
				dur * 0.25,
				Enum.EasingStyle.Linear,
				Enum.EasingDirection.In,
				0,
				false,
				dur * 0.75
			)
			TweenService:Create(p, info, { Transparency = 1 }):Play()
		end
	end
end

-- Onda simples (batida, jato quente): placa que avança + fumaça colorida.
local function simpleWave(a: Attack, s: Style)
	local c = s.color or rainbow()
	local far = farthest(a)
	local from = a.origin + Vector3.new(0, 0.2, 0)
	local dir = (far - from) * Vector3.new(1, 0, 1)
	if dir.Magnitude < 0.5 then
		return
	end
	local to = from + dir.Unit * (dir.Magnitude + 3)
	local kit = kitOf(a)
	local width = (if kit and kit.width then kit.width else 4) + 1
	wave(from, to, c, width, s.size or 2, 0.7)
	loop(0.7, 0.12, function(t)
		emit("smoke", from:Lerp(to, t) + Vector3.new(0, 1, 0), 2, c)
	end)
	for _, p in a.hits do
		emit("sparkle", p + Vector3.new(0, 1, 0), 5, c)
	end
end

-- TSUNAMI: paredão d'água com crista curvada e espuma que varre o caminho, com spray e respingos.
local function tsunami(a: Attack)
	local far = farthest(a)
	local from = Vector3.new(a.origin.X, far.Y - 1, a.origin.Z)
	local dir = (far - from) * Vector3.new(1, 0, 1)
	if dir.Magnitude < 0.5 then
		return
	end
	local to = from + dir.Unit * (dir.Magnitude + 6)
	local kit = kitOf(a)
	local width = (if kit and kit.width then kit.width else 6) + 4
	local h = 7
	local deep, mid, light = C(30, 110, 230), C(60, 160, 255), C(150, 220, 255)
	local glass = Enum.Material.Glass
	local parts: { GroupPart } = {
		{
			shape = BLOCK,
			color = deep,
			size = Vector3.new(width, h, 3),
			off = CFrame.new(0, h / 2, 1.5),
			mat = glass,
			tr = 0.15,
		},
		{
			shape = BLOCK,
			color = mid,
			size = Vector3.new(width, h * 0.6, 2.5),
			off = CFrame.new(0, h * 0.3, 4),
			mat = glass,
			tr = 0.25,
		},
		{
			shape = BLOCK,
			color = light,
			size = Vector3.new(width, h * 0.3, 2),
			off = CFrame.new(0, h * 0.15, 6),
			mat = glass,
			tr = 0.35,
		},
		{
			shape = CYL,
			color = mid,
			size = Vector3.new(width, 4, 4),
			off = CFrame.new(0, h, -0.3),
			mat = glass,
			tr = 0.1,
		},
		{
			shape = CYL,
			color = light,
			size = Vector3.new(width - 1, 2.4, 2.4),
			off = CFrame.new(0, h + 0.4, -1.8),
			mat = glass,
			tr = 0.1,
		},
	}
	for k = 0, 4 do
		local x = -width / 2 + 1 + k * (width - 2) / 4
		table.insert(parts, {
			shape = BALL,
			color = Color3.new(1, 1, 1),
			size = Vector3.one * 1.8,
			off = CFrame.new(x, h + 1.6, -0.8),
			mat = Enum.Material.SmoothPlastic,
		})
	end
	local dur = 1.1
	local cf0 = CFrame.lookAt(from, from + dir)
	local cf1 = CFrame.lookAt(to, to + dir)
	group(parts, cf0, cf1, dur)
	local right = cf0.RightVector
	loop(dur, 0.08, function(t)
		local front = from:Lerp(to, t)
		for k = -1, 1 do
			local p = front + right * (k * width * 0.35)
			emit("water", p + Vector3.new(0, h + 1, 0), 3)
			emit("foam", p + Vector3.new(0, 0.6, 0), 1)
		end
	end)
	local total = (to - from).Magnitude
	for i, p in a.hits do
		local d = ((p - from) * Vector3.new(1, 0, 1)).Magnitude
		later(math.clamp(d / total * dur, 0, dur), function()
			emit("water", p + Vector3.new(0, 0.5, 0), 10)
			emit("foam", p, 4)
			if i <= 3 then
				ring(p, light, 4, 0.4)
			end
		end)
	end
	later(dur, function()
		emit("water", to + Vector3.new(0, 1, 0), 20)
		emit("foam", to, 8)
	end)
end

RUN.wave = function(a, s)
	if a.vfx == "tsunami" then
		tsunami(a)
	else
		simpleWave(a, s)
	end
end

-- BAFO DE FOGO: jato de fogo em cone até o alvo e chamas que ficam queimando no chão.
RUN.flames = function(a, _s, kit)
	local far = farthest(a)
	local from = a.origin + Vector3.new(0, 3, 0)
	local dir = far + Vector3.new(0, 1, 0) - from
	loop(0.5, 0.04, function(t)
		for k = 1, 4 do
			local u = (k / 4) * math.min(1, t * 2 + 0.2)
			emit("fire", from + dir * u, 3, nil, dir)
		end
	end)
	later(0.25, function()
		emit("sparkle", far + Vector3.new(0, 1, 0), 8, C(255, 200, 80))
	end)
	local spots: { Vector3 } = {}
	for i, p in a.hits do
		if i > 4 then
			break
		end
		table.insert(spots, p)
		ring(p, C(255, 150, 60), (kit.width or 6) * 0.6, 0.4)
	end
	loop(3, 0.15, function()
		for _, p in spots do
			emit("fire", p + Vector3.new((math.random() - 0.5) * 2.5, 0.5, (math.random() - 0.5) * 2.5), 2)
			if math.random() < 0.3 then
				emit("smoke", p + Vector3.new(0, 2, 0), 1, C(120, 110, 120))
			end
		end
	end)
end

-- SOBREVOO: o Jacarelli voa (TowerAnimator) e solta bombas com pavio aceso;
-- cada bomba explode em fogo, fumaça colorida e confete.
RUN.bomber = function(a, s, kit)
	local F = Config.Flight
	local bombs = kit.pulses or 5
	for i = 1, bombs do
		local at = F.out + F.pass * (i - 1) / math.max(1, bombs - 1)
		local target = hitAt(a, ((i - 1) % math.max(1, #a.hits)) + 1)
		later(at, function()
			local from = target + Vector3.new(0, F.height + 4, 0)
			fx(
				BALL,
				s.color or C(70, 70, 90),
				Vector3.one * 1.8,
				CFrame.new(from),
				{ Position = target },
				F.bombFall
			)
			loop(F.bombFall, 0.05, function(t)
				emit("sparkle", from:Lerp(target, t) + Vector3.new(0, 1.2, 0), 1, C(255, 200, 80))
			end)
			later(F.bombFall, function()
				local r = kit.radius or 7
				blob(target, C(255, 200, 80), r * 0.7, 0.35)
				ring(target, C(255, 150, 60), r, 0.45)
				emit("fire", target + Vector3.new(0, 1, 0), 14)
				emit("smoke", target + Vector3.new(0, 1.5, 0), 6, C(255, 170, 210))
				emit("smoke", target + Vector3.new(0, 1.5, 0), 4, C(200, 200, 230))
				confetti(target + Vector3.new(0, 1, 0), 20)
			end)
		end)
	end
end

-- Toca o efeito do ataque. Desconhecido → só um puf colorido (nunca erro).
function AttackVfx.play(a: Attack)
	ctx = { gen = generation, level = a.level, budget = Config.MaxThreadsPerAttack }
	local style = STYLES[a.vfx]
	if style == nil then
		puff(hitAt(a, 1), nil, 3, 2)
		return
	end
	local run = RUN[style.style]
	if run then
		run(a, style, kitOf(a) or {})
	end
end

-- Estilo de cada vfx (para testes/ferramentas).
AttackVfx.Styles = STYLES

-- Fim da partida: cancela o que estava agendado e limpa as partes (pool zerado).
function AttackVfx.clear()
	generation += 1
	live = 0
	table.clear(free)
	if folder then
		folder:Destroy()
		folder = nil
	end
	if pfolder then
		pfolder:Destroy()
		pfolder = nil
		emitters = {}
	end
end

function AttackVfx.liveParts(): number
	return live
end

return AttackVfx
