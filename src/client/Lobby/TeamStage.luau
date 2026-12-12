--!strict
-- Palco do lobby (spec 015, AC-9): os brainrots do "Meu Time" do jogador local giram sobre os
-- cilindros Workspace.Lobby.TeamStage.Slot1..3. Só visual; sem TeamStage/Slot/modelos, não faz nada.
-- Os modelos vêm de ReplicatedStorage.TowerModels (o servidor copia no lobby).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local TeamStage = {}

local SPIN_SPEED = 0.8 -- rad/s
local MAX_SLOTS = 3
local SLOT_ORDER = { 2, 1, 3 } -- o 1º do time fica no centro (Slot2, mais alto)

function TeamStage.start()
	local lobby = workspace:WaitForChild("Lobby", 10)
	local stage = lobby and lobby:WaitForChild("TeamStage", 10)
	local templates = ReplicatedStorage:WaitForChild("TowerModels", 10)
	if stage == nil or templates == nil then
		return
	end
	local slots: { [number]: BasePart } = {}
	for _, p in stage:GetChildren() do
		local i = p:GetAttribute("Slot")
		if p:IsA("BasePart") and type(i) == "number" and i >= 1 and i <= MAX_SLOTS then
			slots[i] = p
		end
	end

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local sync = remotes:WaitForChild("ProfileSync") :: RemoteEvent
	local request = remotes:WaitForChild("RequestProfileSync") :: RemoteEvent

	local shown: { [number]: Model } = {}
	local angle = 0
	local spin: RBXScriptConnection? = nil

	local function clear()
		if spin then
			spin:Disconnect()
			spin = nil
		end
		for i, m in shown do
			m:Destroy()
			shown[i] = nil
		end
	end

	local function top(slot: BasePart): Vector3
		-- cilindro deitado com eixo X para cima: o topo fica em Position.Y + Size.X/2
		return Vector3.new(slot.Position.X, slot.Position.Y + slot.Size.X / 2, slot.Position.Z)
	end

	local function rebuild(team: any)
		clear()
		if type(team) ~= "table" then
			return
		end
		for i = 1, MAX_SLOTS do
			local slot = slots[SLOT_ORDER[i]]
			local id = team[i]
			local template = if type(id) == "string" then templates:FindFirstChild(id) else nil
			if slot and template and template:IsA("Model") and template.PrimaryPart then
				local model = template:Clone()
				for _, d in model:GetDescendants() do
					if d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = false
						d.CanQuery = false
						d.CanTouch = false
					end
				end
				model:PivotTo(CFrame.new(top(slot)))
				model.Parent = stage
				shown[i] = model
			end
		end
		if next(shown) ~= nil then
			spin = RunService.RenderStepped:Connect(function(dt)
				angle += SPIN_SPEED * dt
				for i, m in shown do
					local slot = slots[SLOT_ORDER[i]]
					if slot and m.Parent then
						m:PivotTo(CFrame.new(top(slot)) * CFrame.Angles(0, angle, 0))
					end
				end
			end)
		end
	end

	sync.OnClientEvent:Connect(function(data)
		if type(data) == "table" then
			rebuild(data.team)
		end
	end)
	request:FireServer()
end

return TeamStage
