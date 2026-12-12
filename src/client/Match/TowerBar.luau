--!strict
-- Hotbar de torres do "Meu Time" (máx. 4), em cartões (spec 015): retrato na cor do brainrot, borda na
-- cor da raridade (Secreto brilha), preço com moeda e cartão cinza quando falta dinheiro.
-- O servidor publica o time no atributo Player.Team e as moedas em Player.Coins.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared:WaitForChild("Strings")) :: any
local Theme = require(Shared:WaitForChild("Config"):WaitForChild("Theme")) :: any
local Towers = require(Shared:WaitForChild("Config"):WaitForChild("Brainrots")) :: any
local PlacementController = require(script.Parent:WaitForChild("PlacementController")) :: any
local Kit = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("Kit")) :: any

local MAX_SLOTS = 4
local CARD_W = 104
local CARD_H = 116
local GAP = 8

type Card = { button: TextButton, stroke: UIStroke, price: TextLabel, cost: number, rarity: string }

local TowerBar = {}

function TowerBar.start()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "TowerBar"
	gui.ResetOnSpawn = false
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -8)
	bar.Size = UDim2.fromOffset(MAX_SLOTS * CARD_W + (MAX_SLOTS - 1) * GAP, CARD_H)
	bar.BackgroundTransparency = 1
	bar.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, GAP)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = bar

	local cards: { [string]: Card } = {}
	local selectedId: string? = nil

	local function refreshCards()
		local coins = (player:GetAttribute("Coins") :: number?) or 0
		for id, card in cards do
			local affordable = coins >= card.cost
			local selected = id == selectedId
			Kit.setColor(
				card.button,
				if not affordable then "disabled" elseif selected then "gold" else "background"
			)
			card.price.TextColor3 = if affordable
				then Color3.fromRGB(255, 230, 90)
				else Color3.fromRGB(255, 120, 120)
			if card.rarity ~= "Secreto" then
				card.stroke.Color = Kit.rarityColor(card.rarity)
			end
			card.stroke.Thickness = if selected then Theme.StrokeThickness + 3 else Theme.StrokeThickness
		end
	end

	local function selectTower(id: string)
		selectedId = id
		PlacementController.select(id)
		refreshCards()
	end

	local function rebuild()
		for _, c in cards do
			c.button:Destroy()
		end
		table.clear(cards)
		selectedId = nil
		local text = tostring(player:GetAttribute("Team") or "")
		local count = 0
		local firstId: string? = nil
		for id in string.gmatch(text, "[^,]+") do
			local def = Towers[id]
			if def and count < MAX_SLOTS then
				count += 1
				firstId = firstId or id
				local b = Kit.button(bar, "", "background", UDim2.fromOffset(CARD_W, CARD_H))
				b.LayoutOrder = count
				local stroke = b:FindFirstChildOfClass("UIStroke") :: UIStroke
				stroke.Color = Kit.rarityColor(def.rarity)
				local models = ReplicatedStorage:FindFirstChild("TowerModels")
				local portrait = Kit.portrait(
					b,
					models and models:FindFirstChild(id),
					Color3.fromRGB(def.color.r, def.color.g, def.color.b)
				)
				portrait.Position = UDim2.fromOffset(8, 8)
				portrait.Size = UDim2.new(1, -16, 0, 56)
				local name = Kit.label(b, def.name, UDim2.new(1, -12, 0, 22))
				name.Position = UDim2.fromOffset(6, 66)
				local price = Kit.label(b, `{Strings.Coins} {def.cost}`, UDim2.new(1, -12, 0, 22))
				price.Position = UDim2.fromOffset(6, 88)
				b.Activated:Connect(function()
					selectTower(id)
				end)
				cards[id] =
					{ button = b, stroke = stroke, price = price, cost = def.cost, rarity = def.rarity }
			end
		end
		if firstId then
			selectTower(firstId)
		else
			refreshCards()
		end
	end
	player:GetAttributeChangedSignal("Team"):Connect(rebuild)
	player:GetAttributeChangedSignal("Coins"):Connect(refreshCards)
	-- Secreto: contorno em arco-íris
	RunService.RenderStepped:Connect(function()
		local hue = (os.clock() * 0.4) % 1
		for _, card in cards do
			if card.rarity == "Secreto" then
				card.stroke.Color = Color3.fromHSV(hue, 0.7, 1)
			end
		end
	end)
	rebuild()
	gui.Parent = player:WaitForChild("PlayerGui")
end

return TowerBar
