--!strict
-- Clique num slot do mapa → pede ao servidor para colocar a torre selecionada.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local PlacementController = {}

local selectedTower = "Tralala" -- provisório; seleção por UI vem na spec 002

function PlacementController.select(towerId: string)
	selectedTower = towerId
end

function PlacementController.start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RequestPlaceTower") :: RemoteEvent
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.UserInputType ~= Enum.UserInputType.MouseButton1 then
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
		local loc = UserInputService:GetMouseLocation()
		local ray = camera:ViewportPointToRay(loc.X, loc.Y)
		local result = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
		local hit = result and result.Instance
		local slotId = hit and hit:GetAttribute("SlotId")
		if type(slotId) == "number" then
			remote:FireServer(slotId, selectedTower)
		end
	end)
end

return PlacementController
