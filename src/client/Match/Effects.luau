--!strict
-- Sons e efeitos da partida. Observa o que o servidor já publica: modelos em Workspace.MatchModels
-- (torre nova, atributo Level, Sold, Killed/Reward) e o remote MatchEnded (vitória/derrota).
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared:WaitForChild("Strings")) :: any
local Sounds = require(Shared:WaitForChild("Config"):WaitForChild("Sounds")) :: any

local AttacksConfig = require(Shared:WaitForChild("Config"):WaitForChild("Attacks")) :: any
local AttackVfx = require(script.Parent:WaitForChild("AttackVfx")) :: any
local TowerAnimator = require(script.Parent:WaitForChild("TowerAnimator")) :: any

local Effects = {}

local function playSound(id: string, volume: number?)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume or Sounds.Volume
	s.Parent = workspace
	s:Play()
	Debris:AddItem(s, 4)
end

-- Bolinhas que sobem e somem (puf, brilho).
local function burst(pos: Vector3, color: Color3, count: number)
	for _ = 1, count do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.Shape = Enum.PartType.Ball
		p.Material = Enum.Material.Neon
		p.Color = color
		p.Size = Vector3.one * 0.8
		p.Position = pos
		p.Parent = workspace
		local target = pos
			+ Vector3.new(math.random(-30, 30) / 10, math.random(10, 40) / 10, math.random(-30, 30) / 10)
		TweenService
			:Create(p, TweenInfo.new(0.5), { Position = target, Transparency = 1, Size = Vector3.one * 0.2 })
			:Play()
		Debris:AddItem(p, 0.6)
	end
end

local function floatText(pos: Vector3, text: string)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = pos
	anchor.Parent = workspace
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(90, 36)
	gui.AlwaysOnTop = true
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.fromRGB(255, 220, 60)
	label.Text = text
	label.Parent = gui
	TweenService:Create(anchor, TweenInfo.new(0.9), { Position = pos + Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(0.9), { TextTransparency = 1 }):Play()
	Debris:AddItem(anchor, 1)
end

local function confetti()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Confetti"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	for _ = 1, 60 do
		local f = Instance.new("Frame")
		f.Size = UDim2.fromOffset(math.random(8, 14), math.random(8, 14))
		f.Position = UDim2.fromScale(math.random(), -0.05)
		f.BackgroundColor3 = Color3.fromHSV(math.random(), 0.8, 1)
		f.Rotation = math.random(0, 360)
		f.BorderSizePixel = 0
		f.Parent = gui
		TweenService:Create(
			f,
			TweenInfo.new(1.5 + math.random() * 1.5),
			{ Position = UDim2.fromScale(math.random(), 1.05), Rotation = math.random(0, 720) }
		):Play()
	end
	Debris:AddItem(gui, 3.5)
end

-- Estados dos inimigos (atributos Slowed/Stunned/Burning gravados pelo servidor):
-- lento = azulado; atordoado = estrelinhas; queimando = fumaça.
local function watchEnemyStates(part: BasePart)
	local original = part.Color
	local stars: BillboardGui? = nil
	local smoke: ParticleEmitter? = nil

	local function refresh()
		part.Color = if part:GetAttribute("Slowed") == true
			then original:Lerp(Color3.fromRGB(110, 190, 255), 0.6)
			else original
		if part:GetAttribute("Stunned") == true then
			if stars == nil then
				local gui = Instance.new("BillboardGui")
				gui.Size = UDim2.fromOffset(70, 30)
				gui.StudsOffset = Vector3.new(0, part.Size.Y / 2 + 1, 0)
				gui.AlwaysOnTop = true
				local label = Instance.new("TextLabel")
				label.Size = UDim2.fromScale(1, 1)
				label.BackgroundTransparency = 1
				label.TextScaled = true
				label.Text = "⭐⭐⭐"
				label.Parent = gui
				gui.Parent = part
				stars = gui
			end
			(stars :: BillboardGui).Enabled = true
		elseif stars then
			stars.Enabled = false
		end
		if part:GetAttribute("Burning") == true then
			if smoke == nil then
				local emitter = Instance.new("ParticleEmitter")
				emitter.Color = ColorSequence.new(Color3.fromRGB(255, 160, 60), Color3.fromRGB(150, 150, 160))
				emitter.Size = NumberSequence.new(1.2, 2.5)
				emitter.Transparency = NumberSequence.new(0.2, 1)
				emitter.Lifetime = NumberRange.new(0.6, 1)
				emitter.Rate = 14
				emitter.Speed = NumberRange.new(2, 4)
				emitter.EmissionDirection = Enum.NormalId.Top
				emitter.Parent = part
				smoke = emitter
			end
			(smoke :: ParticleEmitter).Enabled = true
		elseif smoke then
			smoke.Enabled = false
		end
	end
	for _, name in { "Slowed", "Stunned", "Burning" } do
		part:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()
end

local function watchModel(part: Instance, existing: boolean)
	if not part:IsA("BasePart") then
		return
	end
	if part:GetAttribute("OwnerId") ~= nil then
		-- torre: colocada, melhorada ou vendida
		if not existing and part:GetAttribute("OwnerId") == Players.LocalPlayer.UserId then
			playSound(Sounds.Place)
		end
		part:GetAttributeChangedSignal("Level"):Connect(function()
			playSound(Sounds.Upgrade)
			burst(part.Position, Color3.fromRGB(255, 230, 90), 8)
		end)
		part:GetAttributeChangedSignal("Sold"):Connect(function()
			playSound(Sounds.Sell)
			burst(part.Position, Color3.fromRGB(240, 240, 240), 12)
		end)
	else
		watchEnemyStates(part)
		local announced = false
		local function announceBoss()
			if announced or part:GetAttribute("Boss") ~= true then
				return
			end
			announced = true
			-- chefão entrou: som de alerta e brilho (o aviso na tela é do Hud)
			playSound(Sounds.BossAlert)
			burst(
				part.Position,
				Color3.fromRGB(255, 200, 60),
				if part:GetAttribute("BossWorld") == true then 30 else 14
			)
		end
		part:GetAttributeChangedSignal("Boss"):Connect(announceBoss)
		task.defer(announceBoss)
		part:GetAttributeChangedSignal("Killed"):Connect(function()
			playSound(Sounds.Kill)
			local reward = (part:GetAttribute("Reward") :: number?) or 0
			floatText(part.Position + Vector3.new(0, 2, 0), string.format(Strings.KillPopup, reward))
		end)
	end
end

function Effects.start()
	local models = workspace:WaitForChild("MatchModels")
	models.ChildAdded:Connect(function(child)
		-- atributos são gravados logo após a criação; espera um frame para ler
		task.defer(watchModel, child, false)
	end)
	for _, child in models:GetChildren() do
		watchModel(child, true)
	end
	-- ataques (um pacote por frame): {uid, vfx, nível, ox, oy, oz, x, y, z, ...}
	local lastAttackSound = 0
	local attacks = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("TowerAttacks") :: RemoteEvent
	attacks.OnClientEvent:Connect(function(batch: any)
		if type(batch) ~= "table" then
			return
		end
		local soundPlayed = false
		for _, msg in batch do
			if type(msg) ~= "table" or #msg < 6 or (#msg - 6) % 3 ~= 0 then
				continue
			end
			local valid = true
			for i = 1, #msg do
				if type(msg[i]) ~= "number" or msg[i] ~= msg[i] or math.abs(msg[i]) > 1e5 then
					valid = false
					break
				end
			end
			local vfx = if valid then AttacksConfig.VfxList[msg[2]] else nil
			if type(vfx) ~= "string" then
				continue
			end
			local origin = Vector3.new(msg[4], msg[5], msg[6])
			local hits: { Vector3 } = {}
			for i = 7, #msg - 2, 3 do
				table.insert(hits, Vector3.new(msg[i], msg[i + 1], msg[i + 2]))
			end
			AttackVfx.play({ vfx = vfx, level = msg[3], origin = origin, hits = hits })
			TowerAnimator.onAttack(msg[1], vfx, hits)
			local now = os.clock()
			if not soundPlayed and now - lastAttackSound >= Sounds.AttackMinInterval then
				soundPlayed = true
				lastAttackSound = now
				local kind = (AttacksConfig.ByVfx[vfx] :: any).kind
				local id = if msg[3] >= 3
					then Sounds.AttackSpecial
					elseif kind == "single" or kind == "multi" or kind == "chain" then Sounds.Attack
					else Sounds.AttackArea
				playSound(id, Sounds.AttackVolume)
			end
		end
	end)
	local ended = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("MatchEnded") :: RemoteEvent
	ended.OnClientEvent:Connect(function(info: any)
		AttackVfx.clear()
		TowerAnimator.stop()
		if type(info) == "table" and info.result == "vitoria" then
			playSound(Sounds.Victory)
			confetti()
		else
			playSound(Sounds.Defeat)
		end
	end)
end

return Effects
