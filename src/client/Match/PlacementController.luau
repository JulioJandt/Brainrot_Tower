--!strict
-- Clique num slot do mapa → pede ao servidor para colocar a torre selecionada.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local PlacementController = {}

local selectedTower = "" -- escolhido na TowerBar

function PlacementController.select(towerId: string)
	selectedTower = towerId
end

function PlacementController.start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RequestPlaceTower") :: RemoteEvent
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
		local map = workspace:FindFirstChild("Map")
		local slots = map and map:FindFirstChild("Slots")
		if camera == nil or slots == nil then
			return
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { slots }
		local ray = camera:ScreenPointToRay(input.Position.X, input.Position.Y)
		local result = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
		local hit = result and result.Instance
		local slotId = hit and hit:GetAttribute("SlotId")
		-- slot ocupado: o clique é do TowerPanel (melhorar/vender), não de colocar
		local models = workspace:FindFirstChild("MatchModels")
		if type(slotId) == "number" and models then
			for _, m in models:GetChildren() do
				if m:GetAttribute("SlotId") == slotId and not m:GetAttribute("Sold") then
					return
				end
			end
		end
		if type(slotId) == "number" and selectedTower ~= "" then
			remote:FireServer(slotId, selectedTower)
		end
	end)
end

return PlacementController
