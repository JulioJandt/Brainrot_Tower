--!strict
-- Botão do HUD que leva o jogador até a Máquina de Brainrots (Workspace.Lobby.GachaArea.GachaSpawn).
-- Mover o próprio personagem é permitido ao cliente: não dá vantagem nem mexe em dados.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Strings = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Strings")) :: any

local QuickTravel = {}

local COOLDOWN = 1

function QuickTravel.start()
	local player = Players.LocalPlayer
	local column = player:WaitForChild("PlayerGui"):WaitForChild("LobbyHud"):WaitForChild("Column") :: Frame

	local btn = Instance.new("TextButton")
	btn.Name = "GachaTravel"
	btn.LayoutOrder = 2
	btn.BackgroundColor3 = Color3.fromRGB(160, 60, 230)
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.Font = Enum.Font.FredokaOne
	btn.TextScaled = true
	btn.AutoButtonColor = true
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = btn
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(255, 255, 255)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = btn
	btn.Parent = column

	local function fit()
		if column:GetAttribute("Small") == true then
			btn.Text = Strings.GachaTravelIcon
			btn.Size = UDim2.fromOffset(56, 44)
		else
			btn.Text = Strings.GachaTravelButton
			btn.Size = UDim2.new(1, 0, 0, 56)
		end
	end
	column:GetAttributeChangedSignal("Small"):Connect(fit)
	fit()

	local last = 0
	btn.Activated:Connect(function()
		if os.clock() - last < COOLDOWN then
			return
		end
		last = os.clock()
		local lobby = workspace:FindFirstChild("Lobby")
		local area = lobby and lobby:FindFirstChild("GachaArea")
		local target = area and area:FindFirstChild("GachaSpawn")
		local character = player.Character
		if not (target and target:IsA("BasePart") and character) then
			warn("[brainrot-td] GachaSpawn ou personagem ausente")
			return
		end
		character:PivotTo(target.CFrame * CFrame.new(0, 4, 0))
	end)
end

return QuickTravel
