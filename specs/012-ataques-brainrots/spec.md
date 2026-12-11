# 012 — Ataques temáticos por brainrot, que evoluem com o nível

Status: concluída
Constituição relevante: §1, §2, §5, §6

## Objetivo
Cada brainrot ataca do seu jeito, e o ataque muda de verdade a cada melhoria na partida (níveis 1→2→3), no efeito visual e na mecânica. Exemplos:
- o **Tralelito** solta jatos d'água e, no nível 3, um **TSUNAMI** que varre o caminho;
- o **Jacarelli**, no nível 3, **sobrevoa** o caminho soltando bombas.

## Kit de ataques (Config/Attacks; tudo cartunesco, nada violento demais)

| Brainrot | Nv 1 | Nv 2 | Nv 3 (especial) |
|---|---|---|---|
| Tralelito | jato d'água | bolhas duplas (2 alvos) | **Tsunami**: onda em linha que acerta todos no alcance |
| Pipoquini ✈ | pipoca | pipoca que explode (área) | **Chuva de pipoca** (área grande) |
| Sapatino | chute | chute duplo | **Pisão**: onda de choque em área + lentidão |
| Bananeli | banana | banana bumerangue (2 acertos) | **Casca escorregadia**: área que atordoa 1 s |
| Gelatino | gelatina | gelatina que quica (corrente de 2) | **Poça de gelatina**: área de lentidão |
| Jacarelli | mordida | rabada (área curta) | **Sobrevoo bombardeiro**: voa sobre o caminho e solta 5 bombas em área |
| Tamboreli | batida (onda) | onda forte (atravessa 3) | **Terremoto rítmico**: 3 pulsos em área |
| Cafezini ✈ | grão de café | jato quente (cone) | **Rajada expresso**: 3 tiros por ataque |
| Pinguelli | bola de neve | estilhaço de gelo + lentidão | **Congelar**: atordoa o alvo e os vizinhos 1,5 s |
| Sorvetoni | bola de sorvete | 3 bolas (área) | **Avalanche de sorvete**: área grande + lentidão |
| Chantilina ✈ | giro de chantili | giro duplo (2 alvos) | **Tornado de chantili**: área ao redor da torre |
| Dragonelli ✈ | pizza de fogo | pizza flamejante (área) | **Bafo de fogo**: linha que queima (dano por segundo) |
| Tigrelli | patada | patada dupla | **Bote de lasanha**: corrente de 3 |
| Arcobaleno ✈ | raio arco-íris | prisma (3 alvos) | **Supernova arco-íris**: todos no alcance |

## Critérios de aceitação
- AC-1 [lune] `Config/Attacks` tem um kit de 3 níveis para cada um dos 14 brainrots. Cada nível tem:
  - `kind`: `single`, `multi`, `splash`, `chain`, `line`, `aura` ou `all`;
  - os parâmetros do tipo (`targets`, `radius`, `width`, `hits`, `pulses`);
  - efeitos opcionais: `slow {factor, dur}`, `stun {dur}`, `dot {dps, dur}`;
  - `vfx`, o nome do efeito visual.
- AC-2 [lune] `Attacks.resolve(torre, inimigos, kit)` devolve a lista de inimigos acertados com o dano de cada um:
  - `single`: o alvo do Targeting;
  - `multi n`: os n mais avançados no alcance;
  - `splash r`: o alvo + todos a ≤ r dele;
  - `chain n`: pula para o mais próximo ainda não acertado, a ≤ `ChainRange`;
  - `line`: todos no alcance a ≤ largura/2 da semirreta que sai da torre em direção ao alvo (para a frente);
  - `aura`: todos a ≤ r da torre;
  - `all`: todos no alcance.
  Nunca acerta inimigo morto ou fora do alcance, exceto o splash ao redor do alvo.
- AC-3 [lune] `Match.step` aplica:
  - lentidão (a velocidade é multiplicada; não acumula, vale o maior efeito);
  - atordoamento (o inimigo para);
  - dano por segundo (soma ao longo do tempo e pode matar, dando recompensa).
  Chefões recebem só metade da duração de lentidão e atordoamento (`BossCCResist = 0.5`).
- AC-4 [lune] `Match.step` emite o evento `attack {towerUid, vfx, level, origin, hits=[{pos}]}` a cada ataque. O nível 3 de cada brainrot rende mais dano total esperado que o nível 2, num cenário fixo com 6 inimigos agrupados.
- AC-5 [studio] Os efeitos visuais existem para todos os `vfx` do Config, e cada brainrot tem os 3 níveis visivelmente diferentes. Em especial:
  - o tsunami é uma onda azul que avança pelo caminho;
  - no sobrevoo, o modelo do Jacarelli decola, passa sobre o caminho soltando bombas (explosões de confete/fumaça) e volta;
  - o bafo de fogo deixa chamas por alguns segundos.
- AC-6 [studio] Animação da torre:
  - parada, ela balança de leve;
  - ao atacar, faz um movimento (avanço, giro ou pulo, conforme o kit);
  - os aéreos flutuam.
  Inimigos lentos ficam azulados, atordoados mostram estrelinhas e queimando mostram fumaça. Sem queda de FPS perceptível com 15 torres no nível 3.

## Design
- Puros:
  - `Attacks` (resolve + parâmetros);
  - o `Match` passa a usar `Attacks.resolve`;
  - o `EnemyState` ganha `slowUntil/slowFactor`, `stunUntil` e `dots`.
- Rede:
  - o servidor junta os eventos `attack` de um frame e manda um único `RemoteEvent` `TowerAttacks` para todos;
  - a mensagem é compacta: uid, número do vfx, nível e posições arredondadas;
  - o cliente nunca informa dano.
- Cliente:
  - `src/client/Match/AttackVfx.luau`: uma função por `vfx`, feita com Parts, Tween, ParticleEmitter e Beam, com pool de partes para não pesar;
  - `TowerAnimator.luau`: animações parado/ataque/voo, por Tween no modelo, sem rig.
- Modelos: o `MatchService` usa `ServerStorage.TowerModels.<id>` se existir. Se não existir, usa o bloco colorido de hoje.

## Arquivos
- Criar:
  - `src/shared/{Attacks}.luau`, `src/shared/Config/Attacks.luau`;
  - `src/client/Match/{AttackVfx,TowerAnimator}.luau`.
- Alterar:
  - `src/shared/{Match,Remotes}.luau`, `src/shared/Config/{Brainrots,Sounds}.luau`;
  - `src/server/Match/MatchService.luau`;
  - `src/client/Match/Effects.luau`, `src/client/Main.client.luau`.
- Testes: `tests/Attacks.spec.luau`, mais casos em `tests/Match.spec.luau`

## Tarefas
- [x] T-1 Config/Attacks (14 × 3) + Attacks.resolve
- [x] T-2 Match: slow/stun/dot, eventos attack e resistência de chefão
- [x] T-3 MatchService: batch TowerAttacks + uso de TowerModels
- [x] T-4 AttackVfx: todos os efeitos (pool, limites)
- [x] T-5 TowerAnimator + efeitos de estado nos inimigos
- [x] T-6 (Claude via MCP) Modelos simples dos 14 brainrots em ServerStorage.TowerModels

## Fora de escopo
Rigs com Animation e AnimationGraph, sons por ataque além de 1 som curto por vfx, inimigos voadores.
