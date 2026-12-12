# 015 — Reforma visual completa

Status: concluída
Constituição relevante: §1 (crianças 7–12, mobile primeiro), §5 (tudo original: só padrões do gênero, nada copiado de jogo específico)

## Objetivo
O jogo hoje parece amador. Adotar o "padrão visual" dos tower defense de sucesso do Roblox:
- interface cartoon grande e colorida;
- muito retorno visual em cada ação;
- mapas com caminho óbvio e clima;
- lobby com palco.
Tudo feito por nós.

## Critérios de aceitação
- AC-1 [lune] `Config/Theme` define a paleta (primária, sucesso, perigo, ouro, diamante, fundo), os tamanhos e o arredondamento.
  Teste: o contraste do texto branco com contorno escuro sobre cada cor de botão é ≥ 3:1 (função pura `Theme.contrast`).
- AC-2 [studio] Toda tela usa o mesmo kit (`Ui.button/panel/label`):
  - cantos arredondados, contorno grosso escuro e gradiente de cima para baixo;
  - botão afunda ao toque (escala 0,92 → 1);
  - nenhuma tela antiga fica com o visual cinza padrão.
- AC-3 [studio] Mobile primeiro: botões ≥ 56 px de altura no celular; nada escondido sob a barra do Roblox (Device Simulator: iPhone SE e tablet).
- AC-4 [studio] Partida — hotbar de torres embaixo, em cartões com:
  - retrato colorido por raridade (cor + brilho do Secreto);
  - preço com ícone de moeda;
  - cartão cinza quando falta dinheiro.
- AC-5 [studio] Partida — retorno visual:
  - números de dano saltando (crítico/área em amarelo, maior);
  - barra de vida em cada inimigo (verde→vermelho) e barra grande no chefão;
  - moedas voando do inimigo morto até o contador, que "pula";
  - aviso grande "ONDA X" entre ondas.
- AC-6 [lune] `Feedback.damageStyle(dano, tipo)` e `Feedback.hpColor(frac)` são puras e testadas; limite de números na tela em `Config/Theme` (padrão 30).
- AC-7 [studio] Telas de vitória e derrota, com estrelas que aparecem uma a uma, recompensas contando e os botões "Jogar de novo" e "Lobby".
- AC-8 [studio] Mapas (via MCP):
  - caminho com borda/meio-fio contrastante e setas no início;
  - chão com material/textura;
  - por mapa: Lighting e Atmosphere próprios, ColorCorrection leve e Bloom suave;
  - spawn e base com brilho.
- AC-9 [studio] Lobby (via MCP): palco com holofotes onde giram os 3 brainrots do "Meu Time"; caminhos e placas mais visíveis.
  - Código: no lobby o servidor copia `ServerStorage.TowerModels` para `ReplicatedStorage.TowerModels`; o cliente (`Lobby/TeamStage`) mostra os 3 do time sobre `Workspace.Lobby.TeamStage.Slot1..3` (topo = `Position.Y + Size.X/2`), girando devagar e atualizando quando o time muda. Sem TeamStage, não faz nada.
- AC-10 [studio] Modelos na partida:
  - idle (respirar/balançar) e sombra circular no chão;
  - contorno de destaque (Highlight) só na torre selecionada;
  - alcance mostrado como anel colorido.
- AC-11 [studio] Efeitos de ataque: projéteis maiores e com rastro; o nível 3 tem cor e brilho próprios para se diferenciar dos níveis 1–2.
- AC-12 [studio] Desempenho: partida com 15 torres e 40 inimigos ≥ 50 FPS no Studio (MicroProfiler) e sem erros no console.
- AC-13 [studio] Inimigos deixam de ser cubos (achado no playtest de 2026-12-11):
  - modelos em `ServerStorage.EnemyModels.<id>` (Grunt=cacto bravo, Runner=pato roxo, Tank=golem de pedra, BossPraia=caranguejo, BossFloresta=cogumelo, BossCidade=robô aspirador; os *Mundo* usam o do mapa, maiores);
  - o servidor copia para `ReplicatedStorage.EnemyModels` no modo partida;
  - o cliente esconde o cubo localmente e mostra o modelo seguindo-o, virado na direção do movimento, com quique ao andar;
  - sem modelo, o cubo continua visível.
- AC-14 [studio] Cartões da hotbar e do "Meu Time" mostram o retrato do brainrot (ViewportFrame com o modelo), não um quadrado liso.
- AC-15 [studio] No palco do lobby, o 1º do time fica no Slot2 (centro, mais alto).

## Design
- Funções puras (shared):
  - `src/shared/Config/Theme.luau` (cores, tamanhos, limites);
  - `src/shared/Feedback.luau` (damageStyle, hpColor, contrast).
- Cliente:
  - `src/client/Ui/Kit.luau`: fábrica de botão, painel, rótulo e cartão, com UICorner, UIStroke, UIGradient e animação de toque;
  - `src/client/Match/Feedback.luau`: números de dano, barras de vida, moedas voando, aviso de onda, telas de fim.
- Servidor: só o que faltar para o cliente saber dano/morte/recompensa (reusar `TowerAttacks`; se precisar, evento novo `EnemyKilled(uid, coins)` só de leitura, sem nada que o cliente decida).
- Studio (MCP): mapas, Lighting por mapa (`ServerStorage.Maps.<mapa>.Lighting` aplicado pelo MatchService), palco do lobby.

## Arquivos
- Criar: `src/shared/Config/Theme.luau`, `src/shared/Feedback.luau`, `src/client/Ui/Kit.luau`, `src/client/Match/Feedback.luau`.
  - Acrescentados na implementação: `src/client/Lobby/TeamStage.luau`; alterados `src/server/Main.server.luau` (cópia dos modelos no lobby) e `src/client/Main.client.luau`; novo remote `RequestAfterMatch` (botões da tela de fim).
- Alterar:
  - todos em `src/client/Lobby/*.luau`;
  - `src/client/Match/{Hud,TowerBar,TowerPanel,Effects,AttackVfx,TowerAnimator,PlacementController}.luau`;
  - `src/server/Match/MatchService.luau`, `src/shared/Remotes.luau`;
  - `docs/studio-layout.md`.
- Testes: `tests/Theme.spec.luau`, `tests/Feedback.spec.luau`.

## Tarefas
- [x] T-1 Theme + Feedback (shared) + testes.
- [x] T-2 Kit de UI e migração do lobby (todas as telas).
- [x] T-3 HUD da partida, hotbar em cartões, painel da torre.
- [x] T-4 Retorno visual: dano, barras, moedas, aviso de onda, telas de fim.
- [x] T-5 Idle, sombra, Highlight, anel de alcance; efeitos mais legíveis.
- [x] T-6 (Claude via MCP) Mapas: caminho, materiais, Lighting por mapa; palco do lobby.
- [x] T-8 Inimigos com modelo (AC-13), retratos nos cartões (AC-14), ordem do palco (AC-15), correções da revisão.
- [x] T-7 (Claude via MCP) Smoke test + capturas + checagem de FPS no Device Simulator.

## Fora de escopo
- Copiar ícones, imagens, layout exato ou modelos de qualquer jogo existente.
- Imagens enviadas (decals) feitas por artista: usamos formas, gradientes e emoji/ícones do próprio Roblox.
- Música nova; mudar números de balanceamento.
- Modelos novos dos brainrots (já feitos na 013).

## Notas de implementação
- Um mapa por servidor: o Lighting do mapa é aplicado ao iniciar a partida e não é restaurado (o servidor de partida vive uma única partida).
- Retorno ao lobby: quem já pediu "Jogar de novo"/"Lobby" não é teleportado de novo pelo retorno automático. Se o teleporte falhar, o pedido é liberado após 3 s.
