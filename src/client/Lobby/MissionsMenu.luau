--!strict
-- Painel do Capitão: abas Trilha e Diárias e o botão "PEGAR RECOMPENSA". Abre por OpenMissions.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared:WaitForChild("Strings")) :: any
local Kit = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("Kit")) :: any
local Missions = require(Shared:WaitForChild("Missions")) :: any
local MissionsConfig = require(Shared:WaitForChild("Config"):WaitForChild("Missions")) :: any

local MissionsMenu = {}

local function corner(parent: Instance)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 10)
	c.Parent = parent
end

local function newLabel(parent: Instance, text: string, size: UDim2, pos: UDim2): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = true
	l.Font = Enum.Font.GothamBold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = text
	l.Parent = parent
	return l
end

local function newButton(parent: Instance, text: string, size: UDim2, pos: UDim2, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextScaled = true
	b.Font = Enum.Font.GothamBold
	b.Text = text
	b.Parent = parent
	corner(b)
	return b
end

local function missionText(mission: any): string
	local template: string = Strings.MissionText[mission.id] or mission.id
	if string.find(template, "%%d") then
		return string.format(template, mission.goal)
	end
	return template
end

function MissionsMenu.start()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local profileSync = remotes:WaitForChild("ProfileSync") :: RemoteEvent
	local openRemote = remotes:WaitForChild("OpenMissions") :: RemoteEvent
	local claimRemote = remotes:WaitForChild("RequestClaimMission") :: RemoteEvent
	local profile: any = nil
	local tab = "trail"

	local gui = Instance.new("ScreenGui")
	gui.Name = "MissionsMenu"
	gui.DisplayOrder = 5
	gui.ResetOnSpawn = false
	Kit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(640, 460)
	frame.BackgroundColor3 = Color3.fromRGB(45, 35, 30)
	frame.Visible = false
	frame.Parent = gui
	corner(frame)

	newLabel(frame, Strings.MissionsTitle, UDim2.fromOffset(500, 48), UDim2.fromOffset(20, 10))
	local closeBtn = newButton(
		frame,
		Strings.Close,
		UDim2.fromOffset(48, 48),
		UDim2.new(1, -60, 0, 10),
		Color3.fromRGB(200, 60, 60)
	)
	local trailTab = newButton(
		frame,
		Strings.TabTrail,
		UDim2.fromOffset(180, 42),
		UDim2.fromOffset(20, 66),
		Color3.fromRGB(230, 130, 40)
	)
	local dailyTab = newButton(
		frame,
		Strings.TabDaily,
		UDim2.fromOffset(180, 42),
		UDim2.fromOffset(210, 66),
		Color3.fromRGB(110, 90, 80)
	)
	local list = Instance.new("Frame")
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromOffset(20, 118)
	list.Size = UDim2.new(1, -40, 0, 250)
	list.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.Parent = list
	local claimBtn = newButton(
		frame,
		Strings.ClaimReward,
		UDim2.fromOffset(300, 60),
		UDim2.new(0.5, -150, 1, -76),
		Color3.fromRGB(70, 180, 80)
	)

	local function row(text: string, progressText: string, color: Color3)
		local r = Instance.new("Frame")
		r.Size = UDim2.new(1, 0, 0, 38)
		r.BackgroundColor3 = color
		r.Parent = list
		corner(r)
		local l = newLabel(r, text, UDim2.new(0.72, 0, 1, -8), UDim2.fromOffset(10, 4))
		l.Font = Enum.Font.Gotham
		local p = newLabel(r, progressText, UDim2.new(0.26, 0, 1, -8), UDim2.new(0.74, 0, 0, 4))
		p.TextXAlignment = Enum.TextXAlignment.Right
	end

	local function refresh()
		for _, c in list:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		trailTab.BackgroundColor3 = if tab == "trail"
			then Color3.fromRGB(230, 130, 40)
			else Color3.fromRGB(110, 90, 80)
		dailyTab.BackgroundColor3 = if tab == "daily"
			then Color3.fromRGB(230, 130, 40)
			else Color3.fromRGB(110, 90, 80)
		if profile == nil then
			claimBtn.Visible = false
			return
		end
		local current = Missions.currentTrail(profile)
		local progress = Missions.trailProgress(profile)
		local canClaim = false
		if tab == "trail" then
			for i, mission in MissionsConfig.Trail do
				local state: string = "future"
				if current == nil or i < (table.find(MissionsConfig.Trail, current) or 0) then
					state = "done"
				elseif mission == current then
					state = "now"
				end
				local right = if state == "done"
					then Strings.Claimed
					elseif state == "now" then `{progress}/{mission.goal}  +{mission.reward}💎`
					else Strings.Locked
				row(
					missionText(mission),
					right,
					if state == "now" then Color3.fromRGB(120, 80, 40) else Color3.fromRGB(70, 55, 50)
				)
				if state == "now" and progress >= mission.goal then
					canClaim = true
				end
			end
			if current == nil then
				row(Strings.TrailDone, "", Color3.fromRGB(60, 120, 60))
			end
		else
			local any = false
			for _, a in Missions.active(profile) do
				if a.kind == "daily" then
					any = true
					local done = a.progress >= a.mission.goal
					local right = if a.claimed
						then Strings.Claimed
						else `{a.progress}/{a.mission.goal}  +{a.mission.reward}💎`
					row(
						missionText(a.mission),
						right,
						if done and not a.claimed
							then Color3.fromRGB(60, 130, 60)
							else Color3.fromRGB(70, 55, 50)
					)
					if done and not a.claimed then
						canClaim = true
					end
				end
			end
			if not any then
				row(Strings.DailyEmpty, "", Color3.fromRGB(70, 55, 50))
			end
		end
		claimBtn.Visible = true
		claimBtn.Active = canClaim
		claimBtn.AutoButtonColor = canClaim
		claimBtn.BackgroundColor3 = if canClaim
			then Color3.fromRGB(70, 180, 80)
			else Color3.fromRGB(100, 100, 100)
		claimBtn.Text = if canClaim then Strings.ClaimReward else Strings.NothingToClaim
	end

	-- Pega a primeira missão pronta da aba atual (o servidor valida tudo de novo).
	claimBtn.Activated:Connect(function()
		if profile == nil then
			return
		end
		if tab == "trail" then
			local current = Missions.currentTrail(profile)
			if current and Missions.trailProgress(profile) >= current.goal then
				claimRemote:FireServer(current.id)
			end
		else
			for _, a in Missions.active(profile) do
				if a.kind == "daily" and not a.claimed and a.progress >= a.mission.goal then
					claimRemote:FireServer(a.mission.id)
					break
				end
			end
		end
	end)
	trailTab.Activated:Connect(function()
		tab = "trail"
		refresh()
	end)
	dailyTab.Activated:Connect(function()
		tab = "daily"
		refresh()
	end)
	closeBtn.Activated:Connect(function()
		frame.Visible = false
	end)
	profileSync.OnClientEvent:Connect(function(p: any)
		profile = p
		refresh()
	end)
	openRemote.OnClientEvent:Connect(function(payload: any)
		if type(payload) == "table" and payload.open == true then
			frame.Visible = true
			refresh()
		end
	end)
	refresh()
end

return MissionsMenu
