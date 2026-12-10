# 008 — HUD do lobby: diamantes, Meu Time e objetivo

Status: concluída
Constituição relevante: §1, §2

## Objetivo
No lobby, a criança sempre vê quantos diamantes tem, quem está no seu time e o que fazer a seguir, sem precisar abrir nenhum menu.

## Critérios de aceitação
- AC-1 [lune] `LobbyHud.view(perfil, Config)` devolve:
  - `diamonds`;
  - `team`: 4 posições, cada uma `{id, name, rarity, color, level}` ou `nil` (vaga vazia);
  - `objective`: texto da missão atual da Trilha, ou da primeira diária não concluída; `nil` se não houver nenhuma;
  - `pity`: giros que faltam para o Lendário garantido.
- AC-2 [lune] Funciona com perfil novo, com time incompleto, com id de brainrot desconhecido (a vaga fica vazia) e com a Trilha concluída.
- AC-3 [studio] Barra do topo:
  - 💎 com o saldo; o número "pula" (Tween) quando muda;
  - à direita, a caixa "🎯 Objetivo: …".
- AC-4 [studio] Painel "Meu Time" à esquerda, sempre visível:
  - 4 cartões com a cor da raridade (borda), o nome e "Nv X";
  - vaga vazia mostra "+";
  - clicar em qualquer cartão abre o TeamMenu.
  - Em tela pequena (celular), o painel encolhe para ícones.
- AC-5 [studio] Os botões Meu Time e 🛒 ficam numa coluna à esquerda, grandes, com ícone antes do texto. Não podem sobrepor o painel do time nem os controles do celular.
- AC-6 [studio] O botão "🥚 Girar" na coluna leva o jogador até a Máquina de Brainrots (peça `GachaArea.GachaSpawn`), com espera de 1 s entre usos. (Pedido do humano depois da conclusão.)

## Design
- Pura: `src/shared/LobbyHud.luau`, que lê Config/Brainrots, Config/Gacha e Config/Missions.
- Cliente: `src/client/Lobby/LobbyHud.luau`, que escuta o ProfileSync e respeita o `Player.SpinPending` (não estraga a revelação do giro).
- Os botões que já existem (Meu Time e 🛒) passam a ficar no layout do HUD.
- Os textos ficam em Strings.luau.

## Arquivos
- Criar: `src/shared/LobbyHud.luau`, `src/client/Lobby/LobbyHud.luau`
- Alterar: `src/client/Main.client.luau`, `src/client/Lobby/{TeamMenu,ShopMenu}.luau` (posição dos botões), `src/shared/Strings.luau`
- Testes: `tests/LobbyHud.spec.luau`

## Tarefas
- [x] T-1 LobbyHud.view (puro)
- [x] T-2 HUD do cliente: topo, painel do time e coluna de botões

## Fora de escopo
Visual 3D do lobby (feito no Studio via MCP), avatares 3D dos brainrots no painel.
