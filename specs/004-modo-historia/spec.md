# 004 — Modo história, seletor de mapas e HUD da partida

Status: em-andamento
Constituição relevante: §1, §2, §3, §5

## Objetivo
3 mapas com 5 fases cada. A criança escolhe a fase num menu grande no Portal da Aventura, vê seu progresso (cadeados e estrelas) e ganha diamantes ao vencer.

## Critérios de aceitação
- AC-1 [lune] `Stages.get(mapId, fase)` devolve as ondas e o multiplicador de vida/velocidade conforme `Config/Stages`. As fases ficam mais difíceis em sequência. Fase inexistente → nil.
- AC-2 [lune] `Progress.complete(perfil, mapId, fase, estrelas)`:
  - libera a fase seguinte; a fase 5 libera a fase 1 do mapa seguinte;
  - guarda o maior número de estrelas;
  - devolve os diamantes: primeira vitória = `FirstClear[fase]`, repetida = `RepeatClear`.
- AC-3 [lune] `Progress.isUnlocked` e `Progress.stars` respondem certo para um perfil novo (só 1-1) e para um perfil avançado.
- AC-4 [lune] `Stars.from(vidaFinal, vidaMax)` dá 3 estrelas sem dano, 2 com vida ≥ 50% e 1 com menos que isso.
- AC-5 [lune] A vitória conta para todos os jogadores da partida. A recompensa é calculada só no servidor da partida e salva via DataService antes de avisar o cliente.
- AC-6 [studio] Ao tocar no portal azul, abre o menu com os mapas em cartões e as fases 1–5, cadeados e estrelas. "Jogar sozinho" chama o Remote da 003. Fechar com o X ou longe do portal.
- AC-7 [studio] O HUD da partida mostra moedas, vida da base, onda X/Y e a barra das torres do "Meu Time" (no máximo 4). No fim, aparece a tela de vitória (estrelas + diamantes ganhos) ou de derrota ("Tente de novo!").

## Design
- Config:
  - `Config/Maps.luau`: 3 mapas originais — Praia Pirulito, Floresta Chiclete e Cidade Biscoito —, cada um com nome, cor e ícone.
  - `Config/Stages.luau`: ondas, multiplicadores e diamantes de cada fase. As fases 1-1 e 1-2 são bem fáceis.
- Puros: `Stages`, `Progress` e `Stars`. O `Match` (001) recebe a definição da fase em vez do Config fixo.
- Strings: `src/shared/Strings.luau`, com todo o texto em PT-BR num lugar só.
- Partida: `Workspace.Maps.<mapId>` com Waypoints e Slots. O `MatchService` usa o mapa escolhido.
- Cliente Lobby: `StoryMenu` (cartões, botões grandes, ícone antes do texto).
- Cliente Partida: `Hud` + `TowerBar`. O pedido de colocar torre passa a enviar o brainrot escolhido na barra, e o servidor confere se ele está no time do jogador.

## Arquivos
- Criar:
  - `src/shared/{Stages,Progress,Stars,Strings}.luau`, `src/shared/Config/{Maps,Stages}.luau`;
  - `src/client/Lobby/StoryMenu.luau`, `src/client/Match/{Hud,TowerBar}.luau`.
- Alterar: `src/shared/Match.luau`, `src/server/Match/{MatchService,PlacementService}.luau`, `src/client/Match/PlacementController.luau`, `src/client/Lobby/Main.client.luau`, `src/shared/Remotes.luau`.
- Testes: `tests/{Stages,Progress,Stars}.spec.luau` (e ajustar `tests/Match.spec.luau`)

## Tarefas
- [ ] T-1 Config Maps/Stages + Strings
- [ ] T-2 Stages, Progress, Stars (puros)
- [ ] T-3 Match recebe a fase; MatchService carrega o mapa da fase
- [ ] T-4 Recompensa no fim (servidor) + Remote `MatchEnded` para o cliente
- [ ] T-5 HUD + TowerBar + telas de fim
- [ ] T-6 StoryMenu no lobby

## Fora de escopo
Upgrade/venda de torres (007), arte final dos mapas, sons finais (placeholders simples do Roblox).
