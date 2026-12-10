--!strict
-- Capitão Bigorna no cliente: fala curta ao chegar perto, "!" quando há recompensa e pulo ao pegar.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared:WaitForChild("Strings")) :: any
local Missions = require(Shared:WaitForChild("Missions")) :: any

local CaptainController = {}

local function makeBillboard(
	root: BasePart,
	name: string,
	offset: number,
	size: UDim2
): (BillboardGui, TextLabel)
	local gui = Instance.new("BillboardGui")
	gui.Name = name
	gui.Adornee = root
	gui.Size = size
	gui.StudsOffset = Vector3.new(0, offset, 0)
	gui.AlwaysOnTop = true
	gui.Parent = root
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Parent = gui
	return gui, label
end

function CaptainController.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local profileSync = remotes:WaitForChild("ProfileSync") :: RemoteEvent
	local openRemote = remotes:WaitForChild("OpenMissions") :: RemoteEvent
	local npc = workspace:WaitForChild("Lobby"):WaitForChild("CaptainHouse"):WaitForChild("CapitaoBigorna")
	local root = npc:WaitForChild("Root") :: BasePart

	local bangGui, bangLabel = makeBillboard(root, "ClaimMark", 7, UDim2.fromOffset(60, 60))
	bangLabel.Text = "❗"
	bangGui.Enabled = false
	local speechGui, speechLabel = makeBillboard(root, "Speech", 10, UDim2.fromOffset(280, 60))
	speechLabel.TextSize = 24
	speechLabel.BackgroundTransparency = 0.2
	speechLabel.BackgroundColor3 = Color3.fromRGB(60, 40, 30)
	speechGui.Enabled = false

	local speechId = 0
	local function say(text: string)
		speechId += 1
		local mine = speechId
		speechLabel.Text = text
		speechGui.Enabled = true
		task.delay(4, function()
			if mine == speechId then
				speechGui.Enabled = false
			end
		end)
	end
	local function randomLine(): string
		local lines: { string } = Strings.CaptainLines
		return lines[math.random(1, #lines)]
	end

	local jumping = false
	local function jump()
		if jumping then
			return
		end
		jumping = true
		task.spawn(function()
			local base = npc:GetPivot()
			local height = Instance.new("NumberValue")
			local conn = height.Changed:Connect(function(h)
				npc:PivotTo(base + Vector3.new(0, h, 0))
			end)
			for _ = 1, 2 do
				local up = TweenService:Create(
					height,
					TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Value = 3 }
				)
				up:Play()
				up.Completed:Wait()
				local down = TweenService:Create(
					height,
					TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
					{ Value = 0 }
				)
				down:Play()
				down.Completed:Wait()
			end
			conn:Disconnect()
			height:Destroy()
			npc:PivotTo(base)
			jumping = false
		end)
	end

	profileSync.OnClientEvent:Connect(function(profile: any)
		bangGui.Enabled = type(profile) == "table" and Missions.hasClaimable(profile)
	end)
	openRemote.OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" then
			return
		end
		if payload.claimed then
			jump()
		end
		if payload.open or payload.claimed then
			say(randomLine())
		end
	end)

	-- fala ao chegar perto (uma vez por aproximação)
	local near = false
	task.spawn(function()
		while root.Parent do
			local character = Players.LocalPlayer.Character
			local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local isNear = hrp ~= nil and (hrp.Position - root.Position).Magnitude < 14
			if isNear and not near then
				say(randomLine())
			end
			near = isNear
			task.wait(0.5)
		end
	end)
end

return CaptainController
