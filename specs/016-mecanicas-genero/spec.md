# 016 — Mecânicas clássicas do gênero TD

Status: concluída
Constituição relevante: §1 (crianças), §2 (servidor autoridade), §5 (mecânicas de gênero, nada copiado)

## Objetivo
Dar ao jogador as escolhas que todo tower defense famoso do Roblox tem:
- escolher o alvo da torre;
- acelerar a partida;
- enfrentar inimigos que pedem estratégia;
- respeitar um limite por torre;
- ver quanto cada torre ajudou.

## Critérios de aceitação
- AC-1 [lune] Modo de alvo por torre: `primeiro` (padrão), `ultimo`, `forte` e `perto`.
  - `Targeting.pick(tower, enemies, mode)` escolhe, nesta ordem: o maior `distance`, o menor `distance`, a maior vida ou a menor distância até a torre.
  - O modo vale também para a ordem do `multi`.
  - Remote `RequestSetTargeting(uid, mode)`: o servidor valida o dono da torre e o modo.
- AC-2 [lune] Pular a espera:
  - Entre ondas (`IntermissionTime`), `RequestSkipWave` registra um voto. Com a maioria dos jogadores da partida (solo = 1), a próxima onda começa já.
  - Cada jogador ganha `SkipBonus` moedas (Config/Waves, valor inicial 15 + 2 × número da onda).
  - Um voto por jogador por intervalo; não dá para pular antes da onda 1 nem depois da última.
- AC-3 [lune] Velocidade 2x:
  - `RequestSpeed(1|2)` vota; a velocidade muda com a maioria e volta a 1x quando a partida acaba.
  - O servidor roda `Match.step(m, dt * speed)`, então animações e efeitos usam o atributo `MatchSpeed`.
  - Os testes confirmam que, com 2x, uma onda dura metade do tempo e dá as mesmas moedas.
- AC-4 [lune] Inimigos especiais (Config/Enemies):
  - `Fantasminha` (`hidden=true`): só é alvo de torres com detecção. Em Config/Brainrots, o campo `detectLevel` diz o nível em que a torre passa a detectar: Cafezini 1, Arcobaleno 1, Dragonelli 2, Tralelito 3, Sapatino 3. Os outros não detectam.
  - `Morcegão` (`flying=true`): só é alvo de torres aéreas (✈) ou com `hitsAir=true` (Pinguelli, Tamboreli).
  - `Tartaruga Blindada` (`armor=8`): cada golpe perde 8 de dano, com no mínimo 1.
  - Splash, corrente e aura também respeitam escondido e voador.
- AC-5 [lune] As ondas das fases 3–5 de cada mapa passam a ter os especiais. Pelo menos uma onda de cada tipo aparece antes do chefão.
  - As fases 1-1 e 1-2 não mudam: o teste do "jogador simples" da spec 010 continua vencendo.
  - Novo teste: um time só de torres sem detecção perde vidas para o Fantasminha, e com o Cafezini não perde.
- AC-6 [lune] Limite de cópias por brainrot no mapa, por jogador: Comum 6, Raro 5, Épico 4, Lendário 3, Secreto 2 e Vaquina Saturnina 2 (Config/Placement).
  - Ao passar do limite, `placeAt` devolve `limite`; o cartão da hotbar mostra "3/3".
- AC-7 [lune] Estatísticas: `Match` soma o dano causado por torre e por jogador.
  - O painel da torre mostra "Dano causado".
  - A tela de fim lista as 3 torres que mais causaram dano de cada jogador.
- AC-8 [studio] HUD:
  - botões grandes "⏩ 2x" e "⏭ Pular (+N 💰)", com a contagem de votos ("1/2") em partidas com mais gente;
  - seletor de alvo com 4 ícones no painel da torre;
  - ícones sobre os inimigos especiais (👻 🦇 🛡).
  - Inimigo escondido fica semitransparente para quem não tem detecção no alcance.
- AC-9 [studio] Modelos dos 3 inimigos novos em `ServerStorage.EnemyModels` (fantasminha fofo, morcego roxo e tartaruga com casco de metal). O Morcegão voa a 5 studs do chão.
- AC-10 [lune] `bash scripts/check.sh` verde.

## Design
- Funções puras:
  - `Targeting.pick(…, mode)`, `Targeting.canSee(tower, enemy, level)`;
  - `Combat` aplica `armor`;
  - `Match`: `targeting` por torre, `damageDealt`, votos (`skipVotes`, `speedVotes`), `limitOf(def)`.
- Config:
  - Enemies: `hidden`, `flying` e `armor`, mais os 3 inimigos;
  - Brainrots: `detectLevel` e `hitsAir`;
  - Waves: `SkipBonus`;
  - Placement: `Limits`;
  - Stages: especiais nas fases 3–5.
- Remotes (servidor valida tudo):
  - `RequestSetTargeting(uid: number, mode: string)`: valida o dono e o modo;
  - `RequestSkipWave()`: valida que está no intervalo;
  - `RequestSpeed(n: number)`: só 1 ou 2.
- Cliente: Hud (botões 2x e pular), TowerPanel (alvo e dano causado), EnemyVisuals (ícones e transparência), Feedback (top 3 na tela de fim).

## Arquivos
- Alterar:
  - `src/shared/{Targeting,Attacks,Combat,Match,Remotes,Strings}.luau`;
  - `src/shared/Config/{Enemies,Brainrots,Waves,Placement,Stages}.luau`;
  - `src/server/Match/MatchService.luau`;
  - `src/client/Match/{Hud,TowerPanel,TowerBar,EnemyVisuals,Feedback,TowerAnimator,AttackVfx}.luau`;
  - `docs/studio-layout.md`.
- Testes: `tests/Targeting.spec.luau`, `tests/Match.spec.luau`, `tests/Combat.spec.luau`, `tests/Waves.spec.luau`, `tests/Mecanicas016.spec.luau`.

## Tarefas
- [x] T-1 Alvo por torre (puro + remote + seletor).
- [x] T-2 Escondido, voador e blindado (puro + config + ondas 3–5).
- [x] T-3 Pular onda e 2x, com votos (puro + remotes + HUD).
- [x] T-4 Limite por brainrot e estatísticas de dano (puro + HUD + tela de fim).
- [x] T-5 (Claude via MCP) Modelos dos 3 inimigos; smoke test.

## Fora de escopo
- Gamepass de velocidade 3x: fica para a spec de gamepasses; a 2x é grátis.
- Caminhos múltiplos, torres que geram dinheiro e habilidades ativas.
