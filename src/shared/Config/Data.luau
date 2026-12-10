--!strict
-- Configuração de persistência. Tempos em segundos.
local Data = {
	StoreName = "PlayerData_v1",
	LockTimeout = 600,
	AutoSave = 120,
	LockRetries = 5,
	LockRetryDelay = 3,
	SaveRetries = 4,
	ReleaseRetries = 8,
	CloseTimeout = 25,
	StarterBrainrot = "Tralelito",
	StarterStage = "1-1",
}

return Data
