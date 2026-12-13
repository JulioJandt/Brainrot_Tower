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
  - `Ground` (Part: limites do chão) e `HighGround/` (lugares altos, ver abaixo); o código não usa mais `Slots`
  - `Base` e `EnemySpawn`
- 003 em diante: `ServerStorage.Maps.<mapId>`, com a mesma estrutura, mais `Ground` e `Deco*`. O modo partida copia o mapa da fase para `Workspace.Map`.
  - Mapas já montados: `praia` (10 slots), `floresta` (14 slots) e `cidade` (18 slots).
  - `Workspace.Map` foi removido do place.

Modo: o servidor grava `Workspace.Mode` ("lobby"/"match"). No Studio, `Workspace.ForceMode = "match"` testa a fase 1-1 do mapa `praia`.
O servidor grava o atributo `Status` (ex.: "2/4 · 12 s") em cada `CapsuleN`; o cliente desenha o texto.

### Lugares altos (spec 011)
- Cada `ServerStorage.Maps.<mapId>` tem a pasta `HighGround/`. Cada item é uma Part:
  - nome `HighGround1..n`, tamanho 12×8×12, apoiada no chão (y = 0);
  - atributo `TopY` = 8 (altura do topo);
  - filhos: `Top`, a tampa colorida sem colisão, e `Step` (degraus decorativos).
- Plataforma para o código: `center` = Position (x, z), `size` = Size (x, z), `topY` = atributo TopY.
- Quantidade: praia = 5, floresta = 6, cidade = 6.
- A pasta `Slots/` antiga não é mais lida pelo código (011); pode ser apagada dos mapas.

## Cenário dos mapas e modelos das torres (spec 012)
- `ServerStorage.Maps.<mapa>.Scenery` (Folder): só decoração. Todas as partes têm CanCollide/CanQuery/CanTouch = false, e o código não depende dela. A pasta antiga `Deco1..8` foi removida.
- `ServerStorage.TowerModels.<brainrotId>` (Model, 14 modelos): o PrimaryPart é `Root`, invisível, 3×0.2×3, centrado na origem, no pé do modelo. A frente do modelo fica para −Z (LookVector). O atributo `Flying=true` marca os aéreos.
- `ServerStorage.TowerModelsOld`: modelos antigos de peças (substituídos na spec 013), guardados até a aprovação.
- `ServerStorage.GeneratedLib`: malhas geradas por IA (originais), usadas para montar os modelos.

## Reforma visual (spec 015)
- Iluminação por mapa: `ServerStorage.Maps.<mapa>.Lighting` (Folder, opcional). Ao iniciar a partida, o `MatchService` aplica ao `Lighting` do servidor:
  - filhos `Atmosphere`, `ColorCorrectionEffect`, `BloomEffect` e `Sky`: o clone substitui o efeito da mesma classe que já estava no `Lighting`;
  - atributos da pasta `ClockTime` e `Brightness` (número), `Ambient` e `OutdoorAmbient` (Color3): copiados para o `Lighting`.
  - Sem a pasta, nada muda.
- No lobby o servidor copia `ServerStorage.TowerModels` para `ReplicatedStorage.TowerModels` (retratos do HUD "Meu Time"). O palco do lobby foi removido a pedido do dono (2026-12-12).
- Atributos dos inimigos comuns em `Workspace.MatchModels`: `HpMax` e `Hp`, só de leitura para o cliente (barra de vida e números de dano).
- Remote `RequestAfterMatch("replay" | "lobby")`: só vale depois do fim da partida, uma vez por jogador. "replay" leva só o jogador para a mesma fase.
- Cores, tamanhos e limites da interface: `src/shared/Config/Theme.luau`. UI nova usa `src/client/Ui/Kit.luau`.
- Inimigos: `ServerStorage.EnemyModels.<id>` (Model, PrimaryPart `Root` no pé, frente −Z). Ids: `Grunt`, `Runner`, `Tank`, `BossPraia`, `BossFloresta`, `BossCidade`. Os `*Mundo` usam o modelo do mapa, ampliado pela razão das escalas do Config.
  - No modo partida o servidor copia `EnemyModels` e `TowerModels` para `ReplicatedStorage`.
  - O cliente (`Match/EnemyVisuals`) esconde o cubo localmente e mostra o clone seguindo-o. Sem modelo, o cubo fica visível.
- Retratos: `Kit.portrait` usa um ViewportFrame com `ReplicatedStorage.TowerModels.<id>` (hotbar e "Meu Time").

## Mecânicas do gênero (spec 016)
- Modelos novos dos inimigos em `ServerStorage.EnemyModels`: `Fantasminha` (fofo), `Morcegao` (morcego roxo) e `TartarugaBlindada` (casco de metal). Mesmo padrão: PrimaryPart `Root` no pé, frente −Z. Sem modelo, o cubo fica visível. O Morcegão voa a 5 studs (`flyHeight` no Config).
- Atributos em `Workspace`: `MatchSpeed`, `PlayerCount`, `SkipVotes`, `SpeedVotes`, `CanSkip`, `SkipBonus`.
- Atributos no bloco da torre: `Targeting` e `DamageDealt`. Em cada jogador: `Placed_<id>` (cópias em campo).
- Atributos nos inimigos especiais: `Hidden`, `Flying`, `Armor`.
- Remotes novos: `RequestSetTargeting(uid, modo)`, `RequestSkipWave()` e `RequestSpeed(1|2)`. O payload de `MatchEnded` ganhou `top` (3 torres que mais causaram dano).
