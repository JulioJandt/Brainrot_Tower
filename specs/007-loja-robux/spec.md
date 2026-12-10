# 007 — Loja: diamantes por Robux + gamepasses de giro

Status: em-andamento
Constituição relevante: §2, §3, §4

## Objetivo
A loja vende pacotes de diamantes e dois gamepasses: pular a animação do giro e girar automaticamente. A compra segue as regras do Roblox para itens aleatórios pagos.

## Critérios de aceitação
- AC-1 [lune] `Receipts.process(perfil, recibo, Config)`:
  - concede os diamantes do produto uma única vez por `PurchaseId`, registrado no perfil;
  - produto desconhecido → `NotProcessedYet`;
  - o histórico de PurchaseIds guarda só os últimos 100.
- AC-2 [lune] `Shop.visibleItems(policy)`: com `ArePaidRandomItemsRestricted = true`, os pacotes de diamantes não aparecem e não podem ser comprados. Os gamepasses continuam aparecendo.
- AC-3 [lune] `AutoSpin.next(estado, perfil)` repete giros de 10 enquanto:
  - houver saldo;
  - o jogador não pedir para parar;
  - não sair um Lendário ou Secreto.
  Quando uma dessas condições falha, ele para sozinho.
- AC-4 [studio] `ProcessReceipt`:
  - devolve `PurchaseGranted` só depois de `DataService` salvar;
  - em erro, devolve `NotProcessedYet`.
- AC-5 [studio] A loja abre por um botão 🛒. As probabilidades da máquina aparecem na mesma tela antes de comprar diamantes.
- AC-6 [studio] Gamepasses:
  - quem tem "Pular animação" vê o resultado na hora;
  - quem tem "Giro automático" ganha o botão "AUTO" na máquina.
  - A posse é verificada com `UserOwnsGamePassAsync` e fica em cache por sessão, atualizado por `PromptGamePassPurchaseFinished`.

## Design
- IDs só em `Config/Products.luau` (§4).
- O Claude cria os itens via Open Cloud depois da primeira publicação e com confirmação do humano. Os itens são criados desativados, porque não podem ser apagados.
- A política vem de `PolicyService:GetPolicyInfoForPlayerAsync` (em pcall, no servidor). Em caso de erro, trata o jogador como restrito.
- Pacotes iniciais: 100 💎, 550 💎 (+10%) e 1200 💎 (+20%). Os preços em Robux ficam no Config e o humano decide.
- Remotes: `RequestBuyProduct(id)` (o servidor confere a política e chama `PromptProductPurchase`) e `ToggleAutoSpin(bool)`.

## Arquivos
- Criar:
  - `src/shared/{Receipts,Shop,AutoSpin}.luau`
  - `src/shared/Config/Products.luau`
  - `src/server/Lobby/ShopService.luau`
  - `src/client/Lobby/ShopMenu.luau`
- Alterar:
  - `src/shared/{Remotes,Strings,Profile}.luau`
  - `src/server/Lobby/GachaService.luau`
  - `src/client/Lobby/GachaMenu.luau`
- Testes: `tests/{Receipts,Shop,AutoSpin}.spec.luau`

## Tarefas
- [ ] T-1 Config/Products + Receipts (idempotente)
- [ ] T-2 Shop (política) + AutoSpin
- [ ] T-3 ShopService (ProcessReceipt, posse de passes, política)
- [ ] T-4 ShopMenu + botão AUTO + pular animação

## Humano
- Ligar as permissões do MCP (o Claude informa quais).
- Publicar o jogo.
- Aprovar os preços.
- Declarar "itens aleatórios pagos" no questionário de maturidade.
- Testar em Test → Player Emulator com um país restrito.

## Fora de escopo
Ofertas por tempo limitado, VIP, 2x velocidade (009).
