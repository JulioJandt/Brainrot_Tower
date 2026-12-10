--!strict
-- Acende (pisca) as setas da Praça que levam à área da missão atual da Trilha; apaga as outras.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Missions = require(Shared:WaitForChild("Missions")) :: any

local TutorialArrow = {}

local PREFIX: { [string]: string } = {
	portal = "PortalArrow",
	gacha = "GachaAreaArrow",
	captain = "CaptainHouseArrow",
}
local OFF = 1
local ON = 0.1

function TutorialArrow.start()
	local profileSync = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ProfileSync") :: RemoteEvent
	local arrows = workspace:WaitForChild("Lobby"):WaitForChild("Arrows")
	local activePrefix: string? = nil
	local blinkOn = true

	local function apply()
		for _, part in arrows:GetChildren() do
			if part:IsA("BasePart") then
				local lit = activePrefix ~= nil and string.sub(part.Name, 1, #activePrefix) == activePrefix
				part.Transparency = if lit and blinkOn then ON else OFF
			end
		end
	end

	profileSync.OnClientEvent:Connect(function(profile: any)
		local current = if type(profile) == "table" then Missions.currentTrail(profile) else nil
		activePrefix = if current then PREFIX[current.area] else nil
		apply()
	end)
	apply() -- sem perfil ainda: tudo apagado
	task.spawn(function()
		while arrows.Parent do
			blinkOn = not blinkOn
			apply()
			task.wait(0.5)
		end
	end)
end

return TutorialArrow
