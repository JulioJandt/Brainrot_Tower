--!strict
-- STUB da spec 003: só o mapa "praia" com fases 1-5. A spec 004 expande (mapas, fases, ondas).
-- A chave da fase no perfil é "<world>-<stage>" (ex.: "1-1").
local Stages = {
	Maps = {
		praia = { world = 1, stages = { 1, 2, 3, 4, 5 } },
	} :: { [string]: { world: number, stages: { number } } },
}

return Stages
