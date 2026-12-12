# 014 — Modo Infinito, Desafio do Dia e Ranking

Status: rascunho
Constituição relevante: §1, §2, §3, §6

## Objetivo
Dar motivo para jogar todo dia depois do modo história, como nos TDs mais jogados do Roblox:
- **Modo Infinito**: ondas sem fim que ficam cada vez mais difíceis; o objetivo é bater o próprio recorde.
- **Desafio do Dia**: uma fase com uma regra maluca que muda todo dia e dá um prêmio grande uma vez por dia.
- **Ranking**: uma placa no lobby com os melhores do Infinito ("quero aparecer ali").

## Critérios de aceitação
- AC-1 [lune] `Infinite.unlocked(profile, mapId)` só é verdadeiro depois de vencer a fase 3 daquele mapa.
- AC-2 [lune] `Infinite.wave(mapId, n)` funciona para qualquer n ≥ 1, e a vida total da onda cresce sempre com n
  (`Config/Infinite.healthGrowth` por onda). As ondas múltiplas de 10 têm um chefão; n < 1 ou não inteiro dá erro.
- AC-3 [lune] `Infinite.reward(waveReached)` dá `diamondsPer10` a cada 10 ondas completas. O total do dia
  respeita `dailyDiamondCap`: a função recebe o que já foi ganho hoje e devolve só o que ainda cabe.
- AC-4 [lune] `Challenges.ofDay(dayNumber)` é determinístico: o mesmo dia dá sempre a mesma fase e o mesmo modificador,
  e dias seguidos não repetem o modificador. Só sorteia fases que o jogador já desbloqueou
  (sem nenhuma, cai na fase 1-1).
- AC-5 [lune] Os modificadores (`Config/Challenges`) viram `healthMult`/`speedMult`/`startCoinsMult`/`extraBoss`
  aplicados ao `StageDef` sem alterar o Config original.
- AC-6 [lune] Prêmio do desafio: `Challenges.claim(profile, dayNumber)` concede uma vez por dia; a segunda vez é recusada.
- AC-7 [lune] O perfil sobe para a `version` 2 com os campos `infiniteBest: {[mapId]: number}`,
  `infiniteToday: {day, diamonds}` e `challengeDay: number`. A migração da v1 mantém todos os dados antigos.
- AC-8 [lune] `MatchRequest.validate` aceita `mode = "story" | "infinite" | "challenge"`. Recusa infinito em mapa
  bloqueado e desafio de outro dia.
- AC-9 [studio] No Portal da Aventura, o menu tem 3 abas grandes: **História | Infinito | Desafio do Dia**.
  - Mapas sem infinito liberado mostram cadeado e "Vença a fase 3".
  - O desafio mostra o ícone e a frase da regra (ex.: "🐢➡️🐇 Inimigos turbo!").
- AC-10 [studio] No Infinito, o HUD mostra "Onda 23 · Recorde 31". Ao perder, a tela mostra a onda alcançada,
  os diamantes ganhos e "NOVO RECORDE!" com festa quando bater o recorde.
- AC-11 [studio] A placa "🏆 Mestres do Infinito" no lobby mostra o top 20 (nome + onda) e se atualiza a cada ~60 s.

## Design
- Config novo:
  - `Config/Infinite`: `healthGrowth = 1.08`, `speedGrowth` com teto, `bossEvery = 10`, `diamondsPer10 = 15`,
    `dailyDiamondCap = 300`, `unlockStage = 3`.
  - `Config/Challenges`: cerca de 8 modificadores divertidos e não frustrantes (turbo, gigantes, chefão duplo,
    moedas pela metade, só brainrots voadores…), cada um com ícone, frase curta para criança e prêmio
    (`diamonds = 100`).
- Puros: `Infinite.luau` (geração de ondas sob demanda usando `Stages`/`Waves`, recompensa, desbloqueio)
  e `Challenges.luau` (sorteio por dia via `Daily`, aplicar o modificador, claim).
- `Match`: no modo infinito, sem vitória; as ondas vêm de uma função geradora em vez de uma lista fixa.
  Mudar `Match.luau` só o mínimo para aceitar esse gerador e `startCoinsMult`.
- Servidor:
  - `MatchService` lê `mode` do TeleportData, que é validado de novo (§2).
  - No fim da partida, salva o recorde e os diamantes do dia e do desafio (§3: salvar antes de avisar o cliente).
  - `LeaderboardService` (lobby): OrderedDataStore `InfiniteBest` com a melhor onda de qualquer mapa,
    leitura em cache a cada 60 s e escrita só quando bater o recorde.
- Cliente: abas no `StoryMenu`, HUD de onda/recorde e tela de fim do infinito; placa do ranking no lobby
  (SurfaceGui num modelo montado via MCP).
- Remotes: reaproveitar o pedido de partida existente adicionando o campo `mode`.

## Arquivos
- Criar: `src/shared/Config/{Infinite,Challenges}.luau`, `src/shared/{Infinite,Challenges}.luau`,
  `src/server/Lobby/LeaderboardService.luau`, `src/client/Lobby/LeaderboardBoard.luau`
- Alterar: `src/shared/{Profile,MatchRequest,Match,Strings}.luau`, `src/server/Match/MatchService.luau`,
  `src/server/Main.server.luau`, `src/client/Lobby/StoryMenu.luau`, `src/client/Match/Hud.luau`,
  `src/client/Main.client.luau`
- Testes: `tests/{Infinite,Challenges,Profile,MatchRequest}.spec.luau`

## Tarefas
- [ ] T-1 Config Infinite + Challenges (valores iniciais acima)
- [ ] T-2 `Profile` v2 + migração
- [ ] T-3 `Infinite.luau` (ondas, recompensa com teto diário, desbloqueio)
- [ ] T-4 `Challenges.luau` (sorteio do dia, modificadores, claim)
- [ ] T-5 `MatchRequest` com `mode` + `Match` com gerador de ondas/sem vitória/startCoinsMult
- [ ] T-6 `MatchService`: modos, salvar recorde/diamantes/desafio
- [ ] T-7 Abas no `StoryMenu` + HUD e tela de fim do infinito
- [ ] T-8 `LeaderboardService` + placa no lobby

## Fora de escopo
Traços/evolução de brainrots, índice de coleção, passe de temporada, raids (specs futuras do roadmap).
Troca entre jogadores: **não** teremos (público infantil, risco de golpes).
