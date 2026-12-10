--!strict
-- Ponto de entrada do servidor: cria os Remotes e inicia os Services.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes")) :: any

local folder = Instance.new("Folder")
folder.Name = "Remotes"
for _, name in Remotes.Events do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = folder
end
for _, name in Remotes.Functions do
	local remote = Instance.new("RemoteFunction")
	remote.Name = name
	remote.Parent = folder
end
folder.Parent = ReplicatedStorage

require(script.Parent:WaitForChild("Common"):WaitForChild("DataService")).start()
require(script.Parent:WaitForChild("MatchService")).start()
require(script.Parent:WaitForChild("PlacementService")).start()

print("[brainrot-td] servidor iniciado")
