--!strict
-- Texto "2/4 · 12 s" acima de cada cápsula e painel mínimo (Jogar sozinho / Fase 1-1 / Sair).
-- O menu visual de fases completo vem na spec 004.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CapsuleController = {}

local function attachLabel(part: BasePart)
	if part:FindFirstChild("StatusGui") then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "StatusGui"
	gui.Size = UDim2.fromOffset(160, 40)
	gui.StudsOffsetWorldSpace = Vector3.new(0, part.Size.Y / 2 + 2, 0)
	gui.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.4
	label.BackgroundColor3 = Color3.new(0, 0, 0)
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Parent = gui
	local function update()
		label.Text = tostring(part:GetAttribute("Status") or "0/4")
	end
	part:GetAttributeChangedSignal("Status"):Connect(update)
	update()
	gui.Adornee = part
	gui.Parent = part
end

local function makeButton(parent: Frame, text: string, order: number, onClick: () -> ())
	local b = Instance.new("TextButton")
	b.Text = text
	b.LayoutOrder = order
	b.Size = UDim2.new(1, 0, 0, 36)
	b.Font = Enum.Font.GothamBold
	b.TextScaled = true
	b.Parent = parent
	b.Activated:Connect(onClick)
end

function CapsuleController.start()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local solo = remotes:WaitForChild("RequestPlaySolo") :: RemoteEvent
	local stage = remotes:WaitForChild("RequestCapsuleStage") :: RemoteEvent
	local leave = remotes:WaitForChild("LeaveCapsule") :: RemoteEvent
	local notifyRemote = remotes:WaitForChild("Notify") :: RemoteEvent
	notifyRemote.OnClientEvent:Connect(function(message)
		if type(message) == "string" then
			game:GetService("StarterGui")
				:SetCore("SendNotification", { Title = "Brainrot TD", Text = message })
		end
	end)

	local lobby = workspace:WaitForChild("Lobby")
	local capsules = lobby:WaitForChild("Portal"):WaitForChild("Capsules")
	for _, part in capsules:GetChildren() do
		if part:IsA("BasePart") then
			attachLabel(part)
		end
	end
	capsules.ChildAdded:Connect(function(part)
		if part:IsA("BasePart") then
			attachLabel(part)
		end
	end)

	local screen = Instance.new("ScreenGui")
	screen.Name = "CapsulePanel"
	screen.ResetOnSpawn = false
	screen.Enabled = false
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 1)
	frame.Position = UDim2.fromScale(0.5, 0.95)
	frame.Size = UDim2.fromOffset(220, 130)
	frame.BackgroundTransparency = 0.3
	frame.Parent = screen
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame
	makeButton(frame, "Jogar sozinho", 1, function()
		solo:FireServer("praia", 1)
	end)
	makeButton(frame, "Iniciar fase 1-1", 2, function()
		stage:FireServer("praia", 1)
	end)
	makeButton(frame, "Sair da cápsula", 3, function()
		leave:FireServer()
	end)
	screen.Parent = player:WaitForChild("PlayerGui")

	local function refresh()
		screen.Enabled = player:GetAttribute("CapsuleId") ~= nil
	end
	player:GetAttributeChangedSignal("CapsuleId"):Connect(refresh)
	refresh()
end

return CapsuleController
