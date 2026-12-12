--!strict
-- Menu do Portal da Aventura: cartões de mapas, fases 1–5 com cadeados/estrelas e botões grandes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared:WaitForChild("Strings")) :: any
local Kit = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("Kit")) :: any
local Progress = require(Shared:WaitForChild("Progress")) :: any
local MapsConfig = require(Shared:WaitForChild("Config"):WaitForChild("Maps")) :: any
local StagesConfig = require(Shared:WaitForChild("Config"):WaitForChild("Stages")) :: any

local StoryMenu = {}

local profile: any = { stages = { ["1-1"] = true }, stars = {} }
local onProfile: (() -> ())? = nil

-- Chamar cedo (antes de start) para não perder o primeiro ProfileSync.
function StoryMenu.listen()
	local event = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ProfileSync") :: RemoteEvent
	event.OnClientEvent:Connect(function(data)
		if type(data) == "table" then
			profile = data
			if onProfile then
				onProfile()
			end
		end
	end)
	local requestSync = ReplicatedStorage.Remotes:WaitForChild("RequestProfileSync") :: RemoteEvent
	requestSync:FireServer()
end

local function corner(parent: Instance)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = parent
end

local function newButton(parent: Instance, text: string, size: UDim2, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.BackgroundColor3 = color
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextScaled = true
	b.Font = Enum.Font.GothamBold
	b.Text = text
	b.Parent = parent
	corner(b)
	return b
end

local function colorOf(def: any): Color3
	return Color3.fromRGB(def.color.r, def.color.g, def.color.b)
end

function StoryMenu.start()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local solo = remotes:WaitForChild("RequestPlaySolo") :: RemoteEvent
	local startStage = remotes:WaitForChild("RequestCapsuleStage") :: RemoteEvent
	local leave = remotes:WaitForChild("LeaveCapsule") :: RemoteEvent
	local trigger =
		workspace:WaitForChild("Lobby"):WaitForChild("Portal"):WaitForChild("PortalTrigger") :: BasePart

	local selectedMap = MapsConfig.Order[1] :: string
	local selectedStage = 1

	local gui = Instance.new("ScreenGui")
	gui.Name = "StoryMenu"
	gui.DisplayOrder = 5
	gui.ResetOnSpawn = false
	gui.Enabled = false
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(760, 460)
	frame.BackgroundColor3 = Color3.fromRGB(35, 35, 60)
	frame.Parent = gui
	corner(frame)

	local title = Instance.new("TextLabel")
	title.Position = UDim2.fromOffset(20, 10)
	title.Size = UDim2.fromOffset(600, 56)
	title.BackgroundTransparency = 1
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextScaled = true
	title.Font = Enum.Font.GothamBlack
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = Strings.MenuTitle
	title.Parent = frame

	local close = newButton(frame, Strings.Close, UDim2.fromOffset(56, 56), Color3.fromRGB(200, 60, 60))
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 10)
	close.Activated:Connect(function()
		gui.Enabled = false
	end)

	local mapsColumn = Instance.new("Frame")
	mapsColumn.Position = UDim2.fromOffset(20, 80)
	mapsColumn.Size = UDim2.fromOffset(240, 280)
	mapsColumn.BackgroundTransparency = 1
	mapsColumn.Parent = frame
	local mapsLayout = Instance.new("UIListLayout")
	mapsLayout.Padding = UDim.new(0, 10)
	mapsLayout.Parent = mapsColumn

	local stagesRow = Instance.new("Frame")
	stagesRow.Position = UDim2.fromOffset(280, 120)
	stagesRow.Size = UDim2.fromOffset(460, 150)
	stagesRow.BackgroundTransparency = 1
	stagesRow.Parent = frame
	local stagesLayout = Instance.new("UIListLayout")
	stagesLayout.FillDirection = Enum.FillDirection.Horizontal
	stagesLayout.Padding = UDim.new(0, 8)
	stagesLayout.Parent = stagesRow

	local actions = Instance.new("Frame")
	actions.AnchorPoint = Vector2.new(0.5, 1)
	actions.Position = UDim2.new(0.5, 0, 1, -16)
	actions.Size = UDim2.fromOffset(720, 70)
	actions.BackgroundTransparency = 1
	actions.Parent = frame
	local actionsLayout = Instance.new("UIListLayout")
	actionsLayout.FillDirection = Enum.FillDirection.Horizontal
	actionsLayout.Padding = UDim.new(0, 10)
	actionsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	actionsLayout.Parent = actions
	local playBtn =
		newButton(actions, Strings.PlaySolo, UDim2.fromOffset(300, 70), Color3.fromRGB(60, 170, 90))
	local startBtn =
		newButton(actions, Strings.StartWithFriends, UDim2.fromOffset(200, 70), Color3.fromRGB(60, 120, 200))
	local leaveBtn =
		newButton(actions, Strings.LeaveCapsule, UDim2.fromOffset(200, 70), Color3.fromRGB(150, 90, 60))

	local refresh: () -> ()

	local function rebuild()
		for _, c in mapsColumn:GetChildren() do
			if c:IsA("TextButton") then
				c:Destroy()
			end
		end
		for _, c in stagesRow:GetChildren() do
			if c:IsA("TextButton") then
				c:Destroy()
			end
		end
		for _, mapId in MapsConfig.Order do
			local def = MapsConfig.List[mapId]
			local firstStage = StagesConfig.Maps[mapId].stages[1]
			local open = Progress.isUnlocked(profile, mapId, firstStage)
			local card = newButton(
				mapsColumn,
				`{if open then def.icon else Strings.Locked} {def.name}`,
				UDim2.new(1, 0, 0, 80),
				if open then colorOf(def) else Color3.fromRGB(90, 90, 100)
			)
			if mapId == selectedMap then
				local stroke = Instance.new("UIStroke")
				stroke.Thickness = 4
				stroke.Color = Color3.new(1, 1, 1)
				stroke.Parent = card
			end
			card.Activated:Connect(function()
				selectedMap = mapId
				selectedStage = 1
				rebuild()
			end)
		end
		for _, stage in StagesConfig.Maps[selectedMap].stages do
			local open = Progress.isUnlocked(profile, selectedMap, stage)
			local stars = Progress.stars(profile, selectedMap, stage)
			local text = if open
				then `{Strings.StageLabel} {stage}\n{string.rep(Strings.Star, stars)}{string.rep(
					Strings.NoStar,
					3 - stars
				)}`
				else `{Strings.Locked}\n{Strings.StageLabel} {stage}`
			local b = newButton(
				stagesRow,
				text,
				UDim2.fromOffset(84, 120),
				if open then colorOf(MapsConfig.List[selectedMap]) else Color3.fromRGB(90, 90, 100)
			)
			if stage == selectedStage then
				local stroke = Instance.new("UIStroke")
				stroke.Thickness = 4
				stroke.Color = Color3.new(1, 1, 1)
				stroke.Parent = b
			end
			b.Activated:Connect(function()
				selectedStage = stage
				rebuild()
			end)
		end
		refresh()
	end

	refresh = function()
		local open = Progress.isUnlocked(profile, selectedMap, selectedStage)
		local inCapsule = player:GetAttribute("CapsuleId") ~= nil
		playBtn.Visible = not inCapsule
		playBtn.Active = open
		playBtn.AutoButtonColor = open
		playBtn.BackgroundColor3 = if open then Color3.fromRGB(60, 170, 90) else Color3.fromRGB(90, 90, 100)
		startBtn.Visible = inCapsule
		leaveBtn.Visible = inCapsule
	end

	playBtn.Activated:Connect(function()
		if Progress.isUnlocked(profile, selectedMap, selectedStage) then
			solo:FireServer(selectedMap, selectedStage)
		end
	end)
	startBtn.Activated:Connect(function()
		startStage:FireServer(selectedMap, selectedStage)
	end)
	leaveBtn.Activated:Connect(function()
		leave:FireServer()
	end)
	player:GetAttributeChangedSignal("CapsuleId"):Connect(function()
		refresh()
		if player:GetAttribute("CapsuleId") ~= nil then
			gui.Enabled = true
		end
	end)
	onProfile = rebuild
	rebuild()
	Kit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	trigger.Touched:Connect(function(hit)
		local character = player.Character
		if character and hit:IsDescendantOf(character) and not gui.Enabled then
			rebuild()
			gui.Enabled = true
		end
	end)
	RunService.Heartbeat:Connect(function()
		if not gui.Enabled or player:GetAttribute("CapsuleId") ~= nil then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and (root.Position - trigger.Position).Magnitude > MapsConfig.MenuCloseDistance then
			gui.Enabled = false
		end
	end)
end

return StoryMenu
