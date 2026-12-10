--!strict
-- Ponto de entrada do cliente: inicia os Controllers conforme o modo (atributo Workspace.Mode).
if workspace:GetAttribute("Mode") == nil then
	workspace:GetAttributeChangedSignal("Mode"):Wait()
end
local mode = workspace:GetAttribute("Mode")

if mode == "match" then
	require(script.Parent:WaitForChild("Match"):WaitForChild("PlacementController")).start()
else
	require(script.Parent:WaitForChild("Lobby"):WaitForChild("CapsuleController")).start()
end

print(`[brainrot-td] cliente iniciado (modo {mode})`)
