# 001 — Núcleo do tower defense

Status: em-andamento
Constituição relevante: §1, §2, §6

## Objetivo
Uma partida jogável: brainrots inimigos andam por um caminho em ondas; jogadores gastam moedas para
colocar brainrots-torre em espaços fixos; se 10 ondas forem vencidas, vitória; se a base zerar, derrota.

## Critérios de aceitação
- AC-1 [lune] `Waves.build(n)` devolve a lista de inimigos da onda n conforme `Config/Waves`; n inválido → erro.
- AC-2 [lune] `Path.positionAt(waypoints, distancia)` interpola sobre o caminho; distância ≥ comprimento → fim.
- AC-3 [lune] `Targeting.pick(torre, inimigos)` escolhe o inimigo vivo **mais avançado** dentro do alcance; nenhum → nil.
- AC-4 [lune] `Economy.canAfford/spend` nunca deixa moedas negativas; recompensa por abate vem do Config do inimigo.
- AC-5 [lune] `Combat.applyDamage` reduz vida, não passa de 0 e informa se morreu.
- AC-6 [lune] Estado da partida: inimigo que chega ao fim tira `dano` da base; base 0 → `derrota`; onda 10 limpa → `vitoria`.
- AC-7 [lune] Pedido de colocar torre é recusado se: slot ocupado, slot inexistente, torre desconhecida, moedas insuficientes.
- AC-8 [studio] Em playtest, inimigos aparecem, seguem o caminho e somem ao morrer ou chegar ao fim, sem erros no Output.
- AC-9 [studio] Clicar num slot livre com moedas suficientes coloca a torre, que ataca inimigos.

## Design
- Config: `Towers` (3 brainrots: custo, dano, alcance, cadência), `Enemies` (3: vida, velocidade, recompensa, dano à base), `Waves` (10).
- Puros (shared): `Waves`, `Path`, `Targeting`, `Economy`, `Combat`, `Match` (máquina de estados da partida, avança por `step(dt)`).
- Server: `MatchService` roda `Match.step` num loop de `Heartbeat`, cria/move modelos; `PlacementService` valida pedidos.
- Client: `PlacementController` detecta clique em slot e envia o pedido.
- Remotes: `RequestPlaceTower` (slotId: number, towerId: string) → servidor valida (AC-7) + rate limit 5/s.
- Mapa (Studio, pelo humano ou via MCP): pasta `Workspace.Map` com `Waypoints` (Parts numeradas 1..n) e `Slots` (Parts com atributo `SlotId`).
- Modelos provisórios: blocos coloridos com nome; arte brainrot original vem depois.
- Multiplayer: todos no servidor dividem a mesma base; moedas são individuais.

## Arquivos
- Criar: `src/shared/Config/{Towers,Enemies,Waves}.luau`, `src/shared/{Waves,Path,Targeting,Economy,Combat,Match}.luau`,
  `src/server/{MatchService,PlacementService}.luau`, `src/client/PlacementController.luau`
- Alterar: `src/shared/Remotes.luau`, `src/server/Main.server.luau`, `src/client/Main.client.luau`
- Testes: `tests/{Waves,Path,Targeting,Economy,Combat,Match,Placement}.spec.luau`

## Tarefas
- [ ] T-1 Config de torres, inimigos e 10 ondas (valores iniciais simples)
- [ ] T-2 `Path` + `Waves`
- [ ] T-3 `Targeting` + `Combat` + `Economy`
- [ ] T-4 `Match` (estado, step, vitória/derrota, validação de colocação pura)
- [ ] T-5 `MatchService` + `PlacementService` + Remote com validação e rate limit
- [ ] T-6 `PlacementController` (clique em slot → pedido)

## Fora de escopo
UI completa (002), salvamento (003), upgrades/venda (002), monetização (005+), arte final, sons.
