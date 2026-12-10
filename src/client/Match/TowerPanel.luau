--!strict
-- Clique na própria torre → painel perto dela (melhorar/vender) + círculo de alcance no chão.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared:WaitForChild("Strings")) :: any
local Upgrades = require(Shared:WaitForChild("Upgrades")) :: any
local Towers = require(Shared:WaitForChild("Config"):WaitForChild("Brainrots")) :: any

local ENABLED = Color3.fromRGB(60, 170, 90)
local DISABLED = Color3.fromRGB(110, 110, 110)
local SELL = Color3.fromRGB(210, 120, 40)

local TowerPanel = {}

function TowerPanel.start()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local upgradeRemote = remotes:WaitForChild("RequestUpgradeTower") :: RemoteEvent
	local sellRemote = remotes:WaitForChild("RequestSellTower") :: RemoteEvent

	local gui = Instance.new("ScreenGui")
	gui.Name = "TowerPanel"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 1)
	frame.Size = UDim2.fromOffset(240, 190)
	frame.BackgroundColor3 = Color3.fromRGB(40, 40, 70)
	frame.BackgroundTransparency = 0.1
	frame.Visible = false
	frame.Parent = gui
	local corner = Instance.new("UICorner")
	corner.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Parent = frame

	local function makeLabelOrButton(class: string, height: number, order: number): any
		local o = Instance.new(class)
		o.LayoutOrder = order
		o.Size = UDim2.new(1, -16, 0, height)
		o.TextColor3 = Color3.new(1, 1, 1)
		o.TextScaled = true
		o.Font = Enum.Font.GothamBold
		o.Parent = frame
		local c = Instance.new("UICorner")
		c.Parent = o
		return o
	end
	local title = makeLabelOrButton("TextLabel", 32, 1)
	title.BackgroundTransparency = 1
	local stars = makeLabelOrButton("TextLabel", 26, 2)
	stars.BackgroundTransparency = 1
	local upBtn = makeLabelOrButton("TextButton", 50, 3)
	local sellBtn = makeLabelOrButton("TextButton", 50, 4)

	local ring = Instance.new("Part")
	ring.Name = "RangeRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(120, 200, 255)
	ring.Transparency = 0.7

	local selected: BasePart? = nil
	local renderConn: RBXScriptConnection? = nil
	local confirming = false
	local finished = false

	local function close()
		if renderConn then
			renderConn:Disconnect()
			renderConn = nil
		end
		selected = nil
		confirming = false
		frame.Visible = false
		ring.Parent = nil
	end

	local function refresh()
		local part = selected
		if part == nil or part.Parent == nil or part:GetAttribute("Sold") then
			close()
			return
		end
		local def = Towers[part:GetAttribute("TowerId")]
		local level = (part:GetAttribute("Level") :: number?) or 1
		if def == nil then
			close()
			return
		end
		title.Text = string.format(Strings.TowerLevelTitle, def.name, level)
		stars.Text = string.rep(Strings.Star, level)
		local price = Upgrades.cost(def, level)
		local coins = (player:GetAttribute("Coins") :: number?) or 0
		if price == nil then
			upBtn.Text = Strings.TowerUpgradeMax
			upBtn.BackgroundColor3 = DISABLED
		else
			upBtn.Text = string.format(Strings.TowerUpgrade, price)
			upBtn.BackgroundColor3 = if coins >= price then ENABLED else DISABLED
		end
		local refund = Upgrades.refund((part:GetAttribute("Spent") :: number?) or 0)
		sellBtn.Text = if confirming
			then Strings.TowerSellConfirm
			else string.format(Strings.TowerSell, refund)
		sellBtn.BackgroundColor3 = if confirming then Color3.fromRGB(220, 60, 60) else SELL
		local range = (part:GetAttribute("Range") :: number?) or def.range
		ring.Size = Vector3.new(0.2, range * 2, range * 2)
		ring.CFrame = CFrame.new(part.Position.X, part.Position.Y - part.Size.Y / 2 + 0.1, part.Position.Z)
			* CFrame.Angles(0, 0, math.rad(90))
		ring.Parent = workspace
		local screen, onScreen = workspace.CurrentCamera:WorldToViewportPoint(
			part.Position + Vector3.new(0, part.Size.Y / 2 + 1, 0)
		)
		frame.Visible = onScreen
		frame.Position = UDim2.fromOffset(screen.X, screen.Y - 30)
	end

	upBtn.Activated:Connect(function()
		local part = selected
		if part then
			upgradeRemote:FireServer(part:GetAttribute("TowerUid"))
		end
	end)
	sellBtn.Activated:Connect(function()
		local part = selected
		if part == nil then
			return
		end
		if confirming then
			sellRemote:FireServer(part:GetAttribute("TowerUid"))
			close()
		else
			confirming = true
			refresh()
			task.delay(3, function()
				if confirming and selected == part then
					confirming = false
					refresh()
				end
			end)
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if
			processed
			or (
				input.UserInputType ~= Enum.UserInputType.MouseButton1
				and input.UserInputType ~= Enum.UserInputType.Touch
			)
		then
			return
		end
		local camera = workspace.CurrentCamera
		local models = workspace:FindFirstChild("MatchModels")
		if finished or camera == nil or models == nil then
			return
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { models }
		local ray = camera:ScreenPointToRay(input.Position.X, input.Position.Y)
		local result = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
		local hit = result and result.Instance
		if hit and hit:GetAttribute("OwnerId") == player.UserId and not hit:GetAttribute("Sold") then
			selected = hit :: BasePart
			if renderConn == nil then
				renderConn = game:GetService("RunService").RenderStepped:Connect(refresh)
			end
			confirming = false
			refresh()
		elseif selected ~= nil then
			close()
		end
	end)

	local ended = remotes:WaitForChild("MatchEnded") :: RemoteEvent
	ended.OnClientEvent:Connect(function()
		close()
		ring:Destroy()
		finished = true
	end)
end
return TowerPanel
