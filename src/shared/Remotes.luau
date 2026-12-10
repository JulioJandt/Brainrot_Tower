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
	} :: { string },
	Functions = {} :: { string },
}

return Remotes
