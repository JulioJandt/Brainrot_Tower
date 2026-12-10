# 010 — 14+ ondas por fase, chefão na última onda e chefão do mundo

Status: concluída
Constituição relevante: §1, §5, §6

## Objetivo
Toda fase do modo história fica mais longa e épica:
- no mínimo 14 ondas;
- a última onda sempre traz um **chefão**;
- a fase 5 de cada mundo traz o **chefão final do mundo**, maior, mais forte e com barra de vida na tela.

## Critérios de aceitação
- AC-1 [lune] `Stages.get(mapId, fase)` devolve no mínimo `MinWaves = 14` ondas em todas as 15 fases. A dificuldade total (vida somada × multiplicador) cresce de fase em fase dentro de cada mundo.
- AC-2 [lune] A última onda de cada fase contém um inimigo com `boss = true`.
  - Nas fases 1 a 4, é o **chefão da fase** do mundo.
  - Na fase 5, é o **chefão do mundo**, que tem `worldBoss = true`.
  - Nenhuma outra onda tem chefão.
- AC-3 [lune] `Config/Enemies` define, para cada mundo (praia, floresta, cidade), 1 chefão de fase e 1 chefão do mundo.
  - Os nomes são originais ou paródias (§5).
  - Cada chefão tem `boss`, `scale` (tamanho do modelo) e um `baseDamage` alto: o chefão do mundo tira pelo menos metade da vida da base.
- AC-4 [lune] As fases 1-1 e 1-2 continuam fáceis. A simulação usa `Match.step` no caminho real da Praia (waypoints (-90,-30) (-30,-30) (-30,30) (30,30) (30,-20) (85,-20)) e um "jogador simples":
  - começa com 2 torres iniciais (brainrot inicial) em posições fixas perto do caminho;
  - a cada onda, se tiver moedas, coloca mais uma torre numa lista fixa de até 8 posições;
  - depois disso, melhora as torres.
  Ele vence a 1-1 perdendo no máximo 20% da base e vence a 1-2.
- AC-5 [lune] `Waves.build` continua validando o número da onda; um número inválido dá erro.
- AC-6 [studio] Quando o chefão entra:
  - aparece o aviso "⚠ CHEFÃO!", com som;
  - o modelo é maior e tem uma coroa;
  - uma barra de vida com o nome dele fica no topo da tela.
  - O chefão do mundo tem uma cor especial e um aviso maior.

## Design
- `Config/Stages.luau`: o plano por fase tem `waveCount` (≥ 14), `health`, `speed`, `bossId` e `worldBoss`.
  - As ondas são geradas pela função pura `Stages.generate(plano, Config)`.
  - A composição (Grunt, Runner, Tank) cresce em quantidade e mistura a cada onda.
  - A última onda = algumas escoltas + o chefão.
- Moedas: `StartCoins` e as recompensas foram mantidos (as recompensas acumulam com as ondas a mais). Na simulação (2 torres iniciais), a 1-1 vence com 17/20 de vida da base.
- HUD da partida: o `Hud` mostra o aviso e a barra do chefão, lendo os atributos `Boss`, `BossName` e `BossHealth/BossMax` que o servidor grava no modelo do chefão.
- O intervalo entre ondas fica em `Config` (WaveGap). Não há botão de pular onda nesta spec.

## Arquivos
- Alterar:
  - `src/shared/Config/{Stages,Enemies,Waves}.luau`, `src/shared/{Stages,Waves,Match,Strings}.luau`;
  - `src/server/Match/MatchService.luau`, `src/client/Match/{Hud,Effects}.luau`.
- Testes: `tests/{Stages,Waves,Match}.spec.luau`

## Tarefas
- [x] T-1 Config dos chefões + Stages.generate (≥ 14 ondas, chefão no final)
- [x] T-2 Rebalancear economia e as fases fáceis (AC-4)
- [x] T-3 Servidor: modelo e atributos do chefão; Hud: aviso e barra; Effects: som

## Fora de escopo
- Habilidades especiais de chefão (invocar, escudo).
- Modelos 3D finais.
- Pular onda.
