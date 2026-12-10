# 009 — Melhorar e vender torres na partida + sons e efeitos

Status: em-andamento
Constituição relevante: §1, §2, §6

## Objetivo
Durante a partida, a criança clica numa torre que já colocou para **melhorar** (gasta moedas e a torre fica mais forte) ou **vender** (recebe parte das moedas de volta). Sons e efeitos deixam cada ação divertida: colocar, melhorar, derrotar inimigo, vencer e perder.

## Critérios de aceitação
- AC-1 [lune] `Upgrades.cost(towerDef, nivelAtual)`:
  - devolve o preço do próximo nível pela fórmula do `Config/Upgrades`;
  - o nível máximo é 3, então no nível 3 devolve `nil`.
- AC-2 [lune] `Upgrades.stats(towerDef, nivelBrainrot, nivelPartida)` soma o bônus do nível da coleção (005) com o da partida, conforme `Config/Upgrades`:
  - nível 2: +40% de dano;
  - nível 3: +90% de dano e +15% de alcance.
- AC-3 [lune] `Match.upgrade(m, jogador, slotId)` recusa em 4 casos e não muda nada quando recusa:
  - slot vazio;
  - a torre é de outro jogador;
  - já está no nível máximo;
  - faltam moedas.
  Quando aceita: cobra, sobe o nível e devolve o evento `upgraded`.
- AC-4 [lune] `Match.sell(m, jogador, slotId)`:
  - devolve 60% (`SellRefund` no Config) de tudo o que foi gasto na torre (colocação + melhorias), arredondado para baixo;
  - libera o slot e devolve o evento `sold`;
  - torre de outro jogador ou slot vazio → recusa.
- AC-5 [lune] Depois de vender, o slot aceita uma torre nova. As moedas nunca ficam negativas em nenhuma sequência de colocar, melhorar e vender.
- AC-6 [studio] Clicar na própria torre abre um painel pequeno perto dela com:
  - nome e nível (⭐ por nível);
  - botão "⬆ Melhorar (💰 X)", que fica cinza sem moedas ou no máximo;
  - botão "💰 Vender (+Y)", que pede para clicar de novo para confirmar;
  - o alcance aparece como um círculo no chão enquanto o painel está aberto.
- AC-7 [studio] Efeitos:
  - ao melhorar, a torre cresce um pouco, brilha e ganha uma estrela em cima;
  - ao vender, a torre some com um "puf";
  - cada ação toca um som curto;
  - ao derrotar inimigo, aparece "+💰" flutuando;
  - vitória tem confete e som de festa; derrota tem um som triste e engraçado (nada assustador).

## Design
- `Config/Upgrades.luau` guarda:
  - `MaxLevel = 3`;
  - custo de cada nível = custo base × {0,7; 1,2};
  - bônus por nível e `SellRefund = 0.6`.
- Puros (shared):
  - `Upgrades` (custo e atributos);
  - `Match.upgrade` e `Match.sell`.
  - `TowerState` ganha `level` e `spent`.
- `Config/Sounds.luau` concentra os ids de som (sons gratuitos do Roblox). Nenhum id fica espalhado pelo código.
- Remotes:
  - `RequestUpgradeTower(slotId)` e `RequestSellTower(slotId)`;
  - o servidor valida o tipo, se a torre é do jogador e as moedas;
  - limite de 4 pedidos/s por jogador.
- Servidor: `PlacementService` trata os dois pedidos. `MatchService` atualiza o modelo da torre (tamanho, brilho, estrela) e o atributo `Level`, e destrói o modelo na venda.
- Cliente:
  - `TowerPanel` (painel e círculo de alcance);
  - `Effects` (sons, "+💰", confete e puf), que escuta os eventos de partida já enviados pelo servidor.

## Arquivos
- Criar:
  - `src/shared/Upgrades.luau`, `src/shared/Config/{Upgrades,Sounds}.luau`;
  - `src/client/Match/{TowerPanel,Effects}.luau`.
- Alterar:
  - `src/shared/{Match,Remotes,Strings}.luau`;
  - `src/server/Match/{PlacementService,MatchService}.luau`;
  - `src/client/Match/PlacementController.luau`, `src/client/Main.client.luau`.
- Testes: `tests/Upgrades.spec.luau`, mais casos em `tests/Match.spec.luau`

## Tarefas
- [ ] T-1 Config/Upgrades + Upgrades (puro)
- [ ] T-2 Match.upgrade / Match.sell + TowerState.level/spent
- [ ] T-3 Remotes + PlacementService (validação e rate limit) + visual da torre no MatchService
- [ ] T-4 TowerPanel (painel, confirmação de venda, círculo de alcance)
- [ ] T-5 Config/Sounds + Effects (sons, +💰, confete, puf)

## Fora de escopo
- Modelos 3D finais dos brainrots.
- Música de fundo.
- Melhorias permanentes fora da partida (isso já é o nível da coleção, 005).
- Habilidades especiais por torre.
