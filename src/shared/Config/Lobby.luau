--!strict
-- Lobby, cápsulas e teleporte. Tempos em segundos.
local Lobby = {
	CapsuleCount = 4,
	CapsuleMaxPlayers = 4,
	CapsuleCountdown = 15,
	TouchDebounce = 1,
	RequestsPerSecond = 2,
	ReturnToLobbyDelay = 8,
	TeleportFailedMessage = "Não foi possível teleportar. Tente de novo.",
	TeleportRetries = 3,
	TeleportRetryDelay = 2,
}

return Lobby
