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
- `GachaArea/` (inclui `GachaSpawn`: plataforma neon onde o botão "🥚 Girar" deixa o jogador)
  - peças: `MachineBase`, `MachineGlobe`, `Egg1..14`, `Knob`
  - `MachineTrigger`: invisível; dá para colocar um ProximityPrompt
  - `Sign`
- `CaptainHouse/`
  - `CapitaoBigorna`: Model, PrimaryPart `Root`
    - peças: `Head`, `AnvilHelmet`, `Cape`, `Mustache`, `HammerHandle`, `HammerHead`
  - paredes, `Roof`, `Sign`

- `Decor/` e `Decor2/`: só enfeites, que o código não usa.
  - palmeiras, nuvens, caminhos, flores, anel do portal, enfeites da máquina, toldo e bigorna da casa;
  - pilares e balões da praça, lago com ponte, cogumelos, bancos e barco.
- Iluminação: Atmosphere, ColorCorrection e Bloom no Lighting. O Baseplate virou mar (Glass azul).

## Partida
- Fonte do mapa: `Workspace.Map` (001; fallback se `ServerStorage.Maps.<mapId>` não existir)
  - `Waypoints/1..n`
  - `Slots/SlotN`: atributo `SlotId`
  - `Base` e `EnemySpawn`
- 003 em diante: `ServerStorage.Maps.<mapId>`, com a mesma estrutura, mais `Ground` e `Deco*`. O modo partida copia o mapa da fase para `Workspace.Map`.
  - Mapas já montados: `praia` (10 slots), `floresta` (14 slots) e `cidade` (18 slots).
  - `Workspace.Map` foi removido do place.

Modo: o servidor grava `Workspace.Mode` ("lobby"/"match"). No Studio, `Workspace.ForceMode = "match"` testa a fase 1-1 do mapa `praia`.
O servidor grava o atributo `Status` (ex.: "2/4 · 12 s") em cada `CapsuleN`; o cliente desenha o texto.
