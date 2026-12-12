--!strict
-- Ponto de entrada do cliente: inicia os Controllers conforme o modo (atributo Workspace.Mode).
local StoryMenu = require(script.Parent:WaitForChild("Lobby"):WaitForChild("StoryMenu")) :: any
StoryMenu.listen() -- cedo, para não perder o primeiro ProfileSync

if workspace:GetAttribute("Mode") == nil then
	workspace:GetAttributeChangedSignal("Mode"):Wait()
end
local mode = workspace:GetAttribute("Mode")

if mode == "match" then
	local match = script.Parent:WaitForChild("Match")
	require(match:WaitForChild("PlacementController")).start()
	require(match:WaitForChild("Hud")).start()
	require(match:WaitForChild("TowerBar")).start()
	require(match:WaitForChild("TowerPanel")).start()
	require(match:WaitForChild("Effects")).start()
	require(match:WaitForChild("TowerAnimator")).start()
	require(match:WaitForChild("EnemyVisuals")).start()
else
	require(script.Parent:WaitForChild("Lobby"):WaitForChild("LobbyHud")).start()
	require(script.Parent:WaitForChild("Lobby"):WaitForChild("CapsuleController")).start()
	StoryMenu.start()
	require(script.Parent:WaitForChild("Lobby"):WaitForChild("GachaMenu")).start()
	require(script.Parent:WaitForChild("Lobby"):WaitForChild("TeamMenu")).start()
	require(script.Parent:WaitForChild("Lobby"):WaitForChild("MissionsMenu")).start()
	require(script.Parent:WaitForChild("Lobby"):WaitForChild("ShopMenu")).start()
	require(script.Parent:WaitForChild("Lobby"):WaitForChild("QuickTravel")).start()
	require(script.Parent:WaitForChild("Lobby"):WaitForChild("CaptainController")).start()
	require(script.Parent:WaitForChild("Lobby"):WaitForChild("TutorialArrow")).start()
	require(script.Parent:WaitForChild("Lobby"):WaitForChild("TeamStage")).start()
end

print(`[brainrot-td] cliente iniciado (modo {mode})`)
