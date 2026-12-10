--!strict
-- Texto "2/4 · 12 s" acima de cada cápsula e notificações. O menu de fases é o StoryMenu (spec 004).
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

function CapsuleController.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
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
end

return CapsuleController
