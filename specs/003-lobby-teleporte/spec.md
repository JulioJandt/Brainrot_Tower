# 003 — Lobby e partida no mesmo place + teleporte

Status: concluída
Constituição relevante: §1, §2, §3

## Objetivo
Um único place serve de lobby e de partida, sem precisar criar outro place. Do lobby, o jogador vai jogar sozinho ou num grupo de até 4 amigos. No fim da partida, volta ao lobby.

## Critérios de aceitação
- AC-1 [lune] `ServerMode.detect({privateServerId, ownerId, forcedMode})` devolve `"match"` quando o servidor é reservado (id não vazio e dono 0) e `"lobby"` nos outros casos. `forcedMode` ("lobby"/"match") vence, para testar no Studio.
- AC-2 [lune] `MatchRequest.validate(dados, perfil, Config)` exige que o mapa e a fase existam e estejam liberados no perfil do líder. Senão, recusa com o motivo.
- AC-3 [lune] `Capsule` (lógica pura do elevador):
  - aceita até 4 jogadores e recusa o 5º; quem sai libera a vaga;
  - a contagem de 15 s começa quando o líder escolhe a fase e é cancelada se a cápsula esvaziar;
  - se o líder sai, o próximo da fila vira líder (cancela a contagem e a fase; o novo líder escolhe de novo).
- AC-4 [lune] No fim da contagem, `Capsule.step` devolve o evento `launch` (jogadores e fase) uma única vez.
- AC-5 [studio] Entrar na cápsula mostra "2/4 · 12 s" acima dela. O botão "Jogar sozinho" leva só você.
- AC-6 [studio] Teleporte:
  - fora do Studio: `ReserveServer` do **mesmo** PlaceId + `TeleportAsync` com o grupo inteiro numa chamada só;
  - no Studio: teleporte simulado, com `warn` e sem erro.
- AC-7 [studio] No modo partida, o servidor lê `GetJoinData().TeleportData` e valida pelo AC-2. Dados inválidos levam o jogador de volta ao lobby. No Studio, o atributo `Workspace.ForceMode = "match"` testa a fase 1-1.

## Design
- Até a 004, o cliente fixa mapa "praia" / fase 1 nos pedidos (botões provisórios do `CapsuleController`).
- Um `default.project.json` só.
- Servidor:
  - `src/server/Main.server.luau` decide o modo e inicia `Common/*` e depois `Lobby/*` **ou** `Match/*`;
  - os arquivos da 001 vão para `src/server/Match/`.
- O servidor grava o atributo `Workspace.Mode`. `src/client/Main.client.luau` lê esse atributo e inicia `Lobby/*` ou `Match/*`.
- Mundo:
  - a ilha do lobby fica em `Workspace.Lobby`;
  - os mapas de partida ficam em `ServerStorage.Maps.<mapId>`;
  - o modo partida copia o mapa da fase para `Workspace.Map` e destrói `Workspace.Lobby`.
- Lobby:
  - `CapsuleService`: 4 cápsulas em `Workspace.Lobby.Capsules`, com Touched e debounce;
  - `TeleportHelper`: `pcall` + retry.
- Remotes: `RequestPlaySolo(mapId, stage)`, `RequestCapsuleStage(mapId, stage)` (só o líder) e `LeaveCapsule()`. Todos validam os tipos e o AC-2, com limite de 2 pedidos/s.
- Partida: no fim (vitória ou derrota), todos voltam ao lobby público do mesmo place depois de 8 s.

## Arquivos
- Criar:
  - `src/shared/{ServerMode,MatchRequest,Capsule}.luau`
  - `src/server/Lobby/{CapsuleService,TeleportHelper}.luau`
  - `src/client/Lobby/CapsuleController.luau`
- Mover:
  - `src/server/{MatchService,PlacementService}.luau` → `src/server/Match/`
  - `src/client/PlacementController.luau` → `src/client/Match/`
- Alterar: `src/server/Main.server.luau`, `src/client/Main.client.luau`, `src/shared/Remotes.luau`, `src/server/Match/MatchService.luau`
- Testes: `tests/{ServerMode,MatchRequest,Capsule}.spec.luau`

## Tarefas
- [x] T-1 ServerMode + reorganizar pastas + Mains por modo (check verde)
- [x] T-2 MatchRequest + Capsule (puros)
- [x] T-3 CapsuleService + TeleportHelper + Remotes
- [x] T-4 Partida: carregar o mapa de ServerStorage, validar TeleportData, voltar ao lobby
- [x] T-5 CapsuleController (texto acima da cápsula)

## Fora de escopo
Menu visual de fases (004), Party do Roblox, matchmaking com desconhecidos.
