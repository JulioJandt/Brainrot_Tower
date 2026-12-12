--!strict
-- Nomes centralizados de todos os RemoteEvents/Functions. O servidor cria as instâncias a partir daqui.
-- Adicione novos remotes só via spec (constituição §1, §2).

local Remotes = {
	Events = {
		"RequestPlaceTower",
		"ProfileSync",
		"RequestPlaySolo",
		"RequestCapsuleStage",
		"LeaveCapsule",
		"Notify",
		"MatchEnded",
		"RequestProfileSync",
		"RequestSpin",
		"SpinResult",
		"RequestSetTeam",
		"RequestClaimMission",
		"OpenMissions",
		"RequestBuyProduct",
		"ToggleAutoSpin",
		"RequestUpgradeTower",
		"RequestSellTower",
		"TowerAttacks", -- servidor → todos: ataques do frame, agregados (spec 012)
		"RequestAfterMatch", -- cliente → servidor: "replay" ou "lobby" depois do fim (spec 015)
	} :: { string },
	Functions = {} :: { string },
}

return Remotes
