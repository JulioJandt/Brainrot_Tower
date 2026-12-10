--!strict
-- Barra das torres do "Meu Time" (máx. 4). O servidor publica o time no atributo Player.Team.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared:WaitForChild("Strings")) :: any
local Towers = require(Shared:WaitForChild("Config"):WaitForChild("Brainrots")) :: any
local PlacementController = require(script.Parent:WaitForChild("PlacementController")) :: any

local MAX_SLOTS = 4

local TowerBar = {}

function TowerBar.start()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "TowerBar"
	gui.ResetOnSpawn = false
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.fromScale(0.5, 0.98)
	bar.Size = UDim2.fromOffset(4 * 120 + 3 * 8, 100)
	bar.BackgroundTransparency = 1
	bar.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 8)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = bar

	local buttons: { [string]: TextButton } = {}
	local function selectTower(id: string)
		PlacementController.select(id)
		for otherId, b in buttons do
			b.BackgroundColor3 = if otherId == id
				then Color3.fromRGB(255, 200, 40)
				else Color3.fromRGB(60, 60, 90)
		end
	end

	local function rebuild()
		for _, b in buttons do
			b:Destroy()
		end
		table.clear(buttons)
		local text = tostring(player:GetAttribute("Team") or "")
		local count = 0
		local firstId: string? = nil
		for id in string.gmatch(text, "[^,]+") do
			local def = Towers[id]
			if def and count < MAX_SLOTS then
				count += 1
				firstId = firstId or id
				local b = Instance.new("TextButton")
				b.Size = UDim2.fromOffset(120, 100)
				b.BackgroundColor3 = Color3.fromRGB(60, 60, 90)
				b.TextColor3 = Color3.new(1, 1, 1)
				b.TextScaled = true
				b.Font = Enum.Font.GothamBold
				b.Text = `{Strings.Coins} {def.cost}\n{def.name}`
				b.Parent = bar
				local corner = Instance.new("UICorner")
				corner.Parent = b
				b.Activated:Connect(function()
					selectTower(id)
				end)
				buttons[id] = b
			end
		end
		if firstId then
			selectTower(firstId)
		end
	end
	player:GetAttributeChangedSignal("Team"):Connect(rebuild)
	rebuild()
	gui.Parent = player:WaitForChild("PlayerGui")
end

return TowerBar
