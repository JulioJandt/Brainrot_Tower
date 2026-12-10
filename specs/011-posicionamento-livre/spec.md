# 011 — Colocar torres em qualquer lugar + lugares altos para torres aéreas

Status: em-andamento
Constituição relevante: §1, §2, §6

## Objetivo
A criança coloca brainrots onde quiser no mapa, sem precisar dos quadrados fixos.
- Fora do caminho, os brainrots terrestres podem ir em qualquer chão livre.
- Os brainrots **aéreos** só podem ficar em **lugares altos** (morros, torres e plataformas do mapa).

## Critérios de aceitação
- AC-1 [lune] `Placement.validate(pos, tipo, mapa, torres, Config)` devolve `(ok, motivo?)`. Os motivos de recusa são:
  - `fora-do-mapa`: fora dos limites do chão;
  - `no-caminho`: a menos de `PathClearance` do caminho;
  - `muito-perto`: a menos de `TowerSpacing` de outra torre.
  Além disso:
  - torre terrestre sobre um lugar alto → `lugar-alto`;
  - torre aérea fora de um lugar alto → `precisa-lugar-alto`.
- AC-2 [lune] A altura final é calculada no servidor: chão para terrestres, topo da plataforma para aéreas. O cliente envia só x e z.
- AC-3 [lune] `Config/Brainrots` tem o campo `placement = "ground" | "air"`. Pelo menos 4 dos 14 brainrots são aéreos (os que voam), incluindo 1 Épico e 1 Lendário. Torre aérea ganha `AirRangeBonus` (+20%).
- AC-4 [lune] `Match.placeAt(m, jogador, x, z, towerId, mapa)` valida pelo AC-1 e cobra as moedas.
  - Devolve o id numérico da nova torre.
  - `Match.upgrade` e `Match.sell` passam a usar esse id.
  - Depois de vender, a área fica livre.
  - Os testes da 009 continuam passando, adaptados ao id.
- AC-5 [studio] Ao escolher um brainrot na barra:
  - aparece um "fantasma" que segue o mouse: verde onde pode colocar e vermelho onde não pode, com o círculo de alcance;
  - os lugares altos brilham quando o brainrot escolhido é aéreo;
  - clicar coloca a torre.
  - No celular: toca para posicionar o fantasma e depois no botão "✔ Colocar".
- AC-6 [studio] Cada um dos 3 mapas tem pelo menos 3 lugares altos (pasta `HighGround`) espalhados perto do caminho. Os quadrados verdes antigos (`Slots`) são removidos.

## Design
- Mapa (puro): `MapInfo` = limites do chão, waypoints e lista de plataformas `{center, size, topY}`. O `MatchService` monta essa lista a partir de `Workspace.Map.Ground` e `Workspace.Map.HighGround`.
- O Config de colocação fica em `Config/Placement.luau` (PathClearance = 4, TowerSpacing = 3,5, AirRangeBonus).
- Remotes: `RequestPlaceTower(x, z, towerId)` substitui o pedido por slot. O servidor valida o tipo, os números finitos, o time e o rate limit (5/s, como já é hoje).
- Cliente: `PlacementController` cuida do fantasma, das cores, do alcance e da confirmação no toque. O `TowerPanel` continua abrindo ao clicar numa torre.
- Studio (o Claude monta via MCP):
  - `HighGround` com plataformas de pedra ou torres coloridas e rampa visual;
  - os `Slots` são apagados dos 3 mapas.

## Arquivos
- Criar: `src/shared/Placement.luau`, `src/shared/Config/Placement.luau`
- Alterar:
  - `src/shared/{Match,Remotes,Strings}.luau`, `src/shared/Config/Brainrots.luau`;
  - `src/server/Match/{MatchService,PlacementService}.luau`;
  - `src/client/Match/{PlacementController,TowerPanel,TowerBar}.luau`;
  - `docs/studio-layout.md`.
- Testes: `tests/Placement.spec.luau` (reescrito), `tests/Match.spec.luau` (adaptado)

## Tarefas
- [ ] T-1 Config/Placement + Placement.validate (puro)
- [ ] T-2 Match.placeAt e ids de torre; adaptar upgrade/sell e os testes
- [ ] T-3 Brainrots com `placement` + bônus aéreo
- [ ] T-4 Servidor: MapInfo, Remote novo e altura calculada
- [ ] T-5 Cliente: fantasma verde/vermelho, destaque dos lugares altos, confirmação no toque
- [ ] T-6 (Claude via MCP) HighGround nos 3 mapas, remover Slots

## Fora de escopo
- Inimigos voadores.
- Torres que só atacam o ar.
- Girar ou mover uma torre já colocada.
