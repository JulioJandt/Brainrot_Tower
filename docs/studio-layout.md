# Layout do place no Studio (montado via MCP)

O código procura estes nomes. Se mudar no Studio, atualize aqui.

## Lobby: `Workspace.Lobby` (ilha centrada em (0, 0, 400))
- `SpawnPlaza/` com `Floor`, `SpawnLocation` e `WelcomeSign`
- `Arrows/`: setas Neon no chão
  - nomes: `PortalArrow1..4`, `GachaAreaArrow1..4`, `CaptainHouseArrow1..4`
  - cada seta aponta para fora do spawn
- `Portal/`
  - `PortalTrigger`: parte Neon sem colisão; ao ser tocada, abre o menu de fases
  - `Capsules/`
    - `Capsule1..4`: cilindros de vidro sem colisão; atributo `CapsuleId` = 1..4
    - `CapsuleBase1..4`: base de cada cápsula
  - `Sign`
- `GachaArea/`
  - peças: `MachineBase`, `MachineGlobe`, `Egg1..14`, `Knob`
  - `MachineTrigger`: invisível; dá para colocar um ProximityPrompt
  - `Sign`
- `CaptainHouse/`
  - `CapitaoBigorna`: Model, PrimaryPart `Root`
    - peças: `Head`, `AnvilHelmet`, `Cape`, `Mustache`, `HammerHandle`, `HammerHead`
  - paredes, `Roof`, `Sign`

## Partida
- 001 (atual): `Workspace.Map`
  - `Waypoints/1..n`
  - `Slots/SlotN`: atributo `SlotId`
  - `Base` e `EnemySpawn`
- 003 em diante: os mapas vão para `ServerStorage.Maps.<mapId>`, com a mesma estrutura. O modo partida copia o mapa da fase para `Workspace.Map`.
