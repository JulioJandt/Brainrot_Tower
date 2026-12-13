--!strict
-- Clique na própria torre → painel perto dela (melhorar/vender) + círculo de alcance no chão.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared:WaitForChild("Strings")) :: any
local Upgrades = require(Shared:WaitForChild("Upgrades")) :: any
local Towers = require(Shared:WaitForChild("Config"):WaitForChild("Brainrots")) :: any
local Theme = require(Shared:WaitForChild("Config"):WaitForChild("Theme")) :: any
local Kit = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("Kit")) :: any

local ENABLED = "success"
local DISABLED = "disabled"
local SELL = "gold"

local TowerPanel = {}

function TowerPanel.start()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local upgradeRemote = remotes:WaitForChild("RequestUpgradeTower") :: RemoteEvent
	local sellRemote = remotes:WaitForChild("RequestSellTower") :: RemoteEvent
	local targetRemote = remotes:WaitForChild("RequestSetTargeting") :: RemoteEvent

	local gui = Instance.new("ScreenGui")
	gui.Name = "TowerPanel"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local frame = Kit.panel(gui, UDim2.fromOffset(250, 330))
	frame.AnchorPoint = Vector2.new(0.5, 1)
	frame.Visible = false
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Parent = frame

	local title = Kit.label(frame, "", UDim2.new(1, -16, 0, 32))
	title.LayoutOrder = 1
	local stars = Kit.label(frame, "", UDim2.new(1, -16, 0, 26))
	stars.LayoutOrder = 2
	local upBtn = Kit.button(frame, "", "success", UDim2.new(1, -16, 0, Theme.MinButtonHeight))
	upBtn.LayoutOrder = 3
	local sellBtn = Kit.button(frame, "", "gold", UDim2.new(1, -16, 0, Theme.MinButtonHeight))
	sellBtn.LayoutOrder = 4
	local selected: BasePart? = nil
	local damageLabel = Kit.label(frame, "", UDim2.new(1, -16, 0, 26))
	damageLabel.LayoutOrder = 5
	local modesRow = Instance.new("Frame")
	modesRow.LayoutOrder = 6
	modesRow.Size = UDim2.new(1, -16, 0, 64)
	modesRow.BackgroundTransparency = 1
	modesRow:SetAttribute("KitSkip", true)
	modesRow.Parent = frame
	local modesLayout = Instance.new("UIGridLayout")
	modesLayout.CellSize = UDim2.new(0.5, -3, 0, 30)
	modesLayout.CellPadding = UDim2.fromOffset(6, 4)
	modesLayout.SortOrder = Enum.SortOrder.LayoutOrder
	modesLayout.Parent = modesRow
	local modeButtons: { [string]: TextButton } = {}
	for i, mode in { "primeiro", "ultimo", "forte", "perto" } do
		local b = Kit.button(modesRow, Strings.TargetModes[mode], "background", UDim2.fromOffset(100, 30))
		b.LayoutOrder = i
		modeButtons[mode] = b
		b.Activated:Connect(function()
			local part = selected
			if part then
				targetRemote:FireServer(part:GetAttribute("TowerUid"), mode)
			end
		end)
	end

	local ring = Instance.new("Part")
	ring.Name = "RangeRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 220, 60)
	ring.Transparency = 0.55

	local highlight = Instance.new("Highlight")
	highlight.Name = "SelectHighlight"
	highlight.FillTransparency = 0.8
	highlight.FillColor = Color3.fromRGB(255, 220, 60)
	highlight.OutlineColor = Color3.fromRGB(255, 255, 255)

	-- contorno só na torre selecionada: o modelo bonito (se houver) ou o bloco
	local function highlightFor(part: BasePart)
		local models = workspace:FindFirstChild("MatchModels")
		local target: Instance = part
		if models then
			for _, m in models:GetChildren() do
				if m:IsA("Model") and m:GetAttribute("TowerUid") == part:GetAttribute("TowerUid") then
					target = m
					break
				end
			end
		end
		highlight.Adornee = target
		highlight.Parent = workspace
	end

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
		highlight.Adornee = nil
		highlight.Parent = nil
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
			Kit.setColor(upBtn, DISABLED)
		else
			upBtn.Text = string.format(Strings.TowerUpgrade, price)
			Kit.setColor(upBtn, if coins >= price then ENABLED else DISABLED)
		end
		local refund = Upgrades.refund((part:GetAttribute("Spent") :: number?) or 0)
		sellBtn.Text = if confirming
			then Strings.TowerSellConfirm
			else string.format(Strings.TowerSell, refund)
		Kit.setColor(sellBtn, if confirming then "danger" else SELL)
		damageLabel.Text =
			string.format(Strings.TowerDamage, (part:GetAttribute("DamageDealt") :: number?) or 0)
		local current = (part:GetAttribute("Targeting") :: string?) or "primeiro"
		for mode, b in modeButtons do
			Kit.setColor(b, if mode == current then "gold" else "background")
		end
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
			highlightFor(hit :: BasePart)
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
		highlight:Destroy()
		finished = true
	end)
end
return TowerPanel
