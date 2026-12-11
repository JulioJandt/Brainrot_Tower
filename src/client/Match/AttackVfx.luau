--!strict
-- Efeitos visuais dos ataques (spec 012). Cartunescos: água, confete, fumaça colorida; nada violento.
-- Tudo feito com Parts de um pool (no máx. MaxLiveParts vivas ao mesmo tempo) + Tween.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Attacks")) :: any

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
local function puff(pos: Vector3, color: Color3?, count: number, spread: number?)
	local s = spread or 3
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
	fx(BALL, color, Vector3.one * size, CFrame.new(from), { Position = to }, dur)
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
	pipoca = { style = "shot", color = C(255, 245, 200), size = 0.9 },
	pipoca_explosiva = { style = "splash", color = C(255, 235, 140), size = 1 },
	chuva_pipoca = { style = "rain", color = C(255, 245, 190), size = 1 },
	chute = { style = "melee", color = C(205, 140, 95) },
	chute_duplo = { style = "pair", color = C(205, 140, 95) },
	pisao = { style = "ring", color = C(200, 150, 100) },
	banana = { style = "shot", color = C(255, 225, 60), size = 1.1 },
	bumerangue = { style = "pair", color = C(255, 225, 60) },
	casca = { style = "pool", color = C(255, 235, 90) },
	gelatina = { style = "shot", color = C(255, 120, 190), size = 1.2 },
	gelatina_quica = { style = "chain", color = C(255, 120, 190) },
	poca_gelatina = { style = "pool", color = C(255, 100, 180) },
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
	bola_sorvete = { style = "shot", color = C(255, 190, 220), size = 1.3 },
	tres_bolas = { style = "rain", color = C(255, 190, 220), size = 1.4 },
	avalanche = { style = "rain", color = C(255, 235, 245), size = 2 },
	giro = { style = "shot", color = C(250, 250, 255), size = 1.2 },
	giro_duplo = { style = "shot", color = C(250, 250, 255), size = 1.2 },
	tornado = { style = "pulses", color = C(245, 240, 255) },
	pizza_fogo = { style = "shot", color = C(255, 140, 50), size = 1.4 },
	pizza_flamejante = { style = "splash", color = C(255, 100, 40), size = 1.5 },
	bafo_fogo = { style = "flames", color = C(255, 120, 30), size = 4 },
	patada = { style = "melee", color = C(255, 200, 60) },
	patada_dupla = { style = "pair", color = C(255, 200, 60) },
	bote_lasanha = { style = "chain", color = C(255, 190, 60) },
	raio = { style = "bolts", size = 0.8 },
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
	rain(target, c, kit.radius or 6, if a.vfx == "tres_bolas" then 3 else 8, s.size or 1)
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

RUN.nova = function(a, s)
	blob(a.origin + Vector3.new(0, 2, 0), rainbow(), 14, 0.7)
	ring(a.origin, rainbow(), 20, 0.8)
	for _, p in a.hits do
		bolt(muzzle(a), p + Vector3.new(0, 1, 0), rainbow(), s.size or 1, 0.5)
		puff(p, nil, 3, 2.5)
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

RUN.wave = function(a, s)
	local c = s.color or rainbow()
	local far = a.hits[1]
	for _, p in a.hits do
		if (p - a.origin).Magnitude > (far - a.origin).Magnitude then
			far = p
		end
	end
	if far == nil then
		return
	end
	local from = a.origin + Vector3.new(0, 0.2, 0)
	local dir = (far - from) * Vector3.new(1, 0, 1)
	if dir.Magnitude < 0.5 then
		return
	end
	local to = from + dir.Unit * (dir.Magnitude + 3)
	local width = (kitOf(a) and kitOf(a).width or 4) + 1
	wave(from, to, c, width, s.size or 2, 0.9)
	for _, p in a.hits do
		puff(p, c, 2, 2)
	end
end

RUN.flames = function(a, _s, kit)
	local far = hitAt(a, 1)
	for _, p in a.hits do
		if (p - a.origin).Magnitude > (far - a.origin).Magnitude then
			far = p
		end
	end
	local from = a.origin + Vector3.new(0, 2, 0)
	local dir = far - from
	local orange, yellow = C(255, 120, 30), C(255, 210, 60)
	for i = 1, 6 do
		later(0.07 * i, function()
			local t = i / 6
			local pos = from + dir * t
			fx(
				BALL,
				if i % 2 == 0 then orange else yellow,
				Vector3.one * (1 + t * 2),
				CFrame.new(pos),
				{ Size = Vector3.one * (2 + t * 3), Transparency = 0.8 },
				0.5
			)
		end)
	end
	-- chamas que ficam alguns segundos nos alvos
	for i, p in a.hits do
		if i > 4 then
			break
		end
		lingering(p, orange, (kit.width or 6) * 0.45, 3)
	end
end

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
				Vector3.one * 1.6,
				CFrame.new(from),
				{ Position = target },
				F.bombFall
			)
			later(F.bombFall, function()
				-- explosão de confete e fumaça colorida
				blob(target, C(255, 200, 80), (kit.radius or 7) * 0.6, 0.4)
				puff(target, nil, 6, 5)
				puff(target, C(200, 200, 215), 3, 4)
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
end

function AttackVfx.liveParts(): number
	return live
end

return AttackVfx
