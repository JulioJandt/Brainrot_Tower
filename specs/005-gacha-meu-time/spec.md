# 005 — Máquina de Brainrots (gacha) e "Meu Time"

Status: em-andamento
Constituição relevante: §1, §2, §4, §5

## Objetivo
A criança gasta diamantes para tirar brainrots-paródia, sempre vendo as probabilidades e com um Lendário garantido a cada 50 giros. Depois monta um time de até 4 para levar à partida.

## Critérios de aceitação
- AC-1 [lune] `Config/Brainrots` tem 14 brainrots-**paródia** (§5): nome e visual inspirados no estilo brainrot, mas diferentes dos memes famosos.
  - Por raridade: 5 Comuns, 4 Raros, 2 Épicos, 2 Lendários e 1 Secreto.
  - Cada um tem raridade, dano, alcance, cadência, custo e cor.
  - Eles substituem os 3 nomes atuais da 001, próximos demais dos originais.
- AC-2 [lune] `Gacha.roll(rng, pity)`:
  - sorteia a raridade (Comum 60, Raro 30, Épico 9, Lendário 0,99, Secreto 0,01) e depois um brainrot daquela raridade;
  - com `pity = 49`, garante Lendário ou melhor; Lendário ou Secreto zera o pity;
  - as probabilidades do Config somam 100.
- AC-3 [lune] Teste estatístico com rng de semente fixa: em 1 milhão de giros, cada raridade fica a menos de 0,5 ponto percentual da probabilidade. O Secreto aparece pelo menos 1 vez e no máximo 300.
- AC-4 [lune] `Gacha.spin(perfil, quantidade, rng)`:
  - só aceita 1 ou 10, que custam 50 e 450;
  - sem saldo, recusa e não muda nada;
  - brainrot repetido sobe +1 de nível, até `MaxLevel`;
  - devolve a lista dos resultados.
- AC-5 [lune] `Team.set(perfil, ids)` aceita de 1 a 4 brainrots, todos do jogador e sem repetidos. Senão, recusa.
- AC-6 [lune] A função pura `Brainrots.stats(id, nivel)` aplica +`LevelDamageBonus` (10%) de dano para cada nível acima de 1.
- AC-7 [studio] O menu da máquina roxa mostra:
  - os botões 1 giro (50 💎) e 10 giros (450 💎);
  - a tabela de probabilidades com 2 casas decimais;
  - "Lendário garantido em X giros".
- AC-8 [studio] Ao girar:
  - toca a animação de revelação na cor da raridade, com som;
  - o Secreto tem uma animação especial;
  - aparece "NOVO!" ou "NÍVEL +1!".
- AC-9 [studio] "Meu Time" mostra a coleção (nível e raridade) e 4 vagas. Salvar atualiza o time, e a partida usa esse time.

## Design
- O sorteio é feito só no servidor, com `Random.new()`. O cliente só pede "girar 1/10".
- O perfil é salvo (DataService.update) antes de enviar a animação.
- `Config/Gacha.luau` guarda:
  - cores: Comum cinza, Raro azul, Épico roxo, Lendário dourado, Secreto arco-íris;
  - preços, pity, MaxLevel = 25 e o bônus de nível.
- Gancho para a 007: o servidor lê os gamepasses "pular animação" e "giro automático" pelo flag de perfil `passes`. Esta spec só deixa o campo pronto.
- Remotes: `RequestSpin(quantidade)` (rate limit de 1 a cada 2 s) e `RequestSetTeam({ids})`.
- Cliente Lobby: `GachaMenu` e `TeamMenu`, com comemoração (partículas e Tween).

## Arquivos
- Criar:
  - `src/shared/{Gacha,Team,Brainrots}.luau`
  - `src/shared/Config/{Brainrots,Gacha}.luau`
  - `src/server/Lobby/GachaService.luau`
  - `src/client/Lobby/{GachaMenu,TeamMenu}.luau`
- Remover: `src/shared/Config/Towers.luau`. O jogo passa a usar `Config/Brainrots`.
- Alterar:
  - `src/shared/{Match,Remotes,Strings}.luau`
  - `src/server/Match/PlacementService.luau`
  - `src/server/Main.server.luau`
- Testes: `tests/{Gacha,Team,Brainrots}.spec.luau`

## Tarefas
- [ ] T-1 Config Brainrots/Gacha + Brainrots.stats
- [ ] T-2 Gacha.roll/spin + Team
- [ ] T-3 A partida usa Brainrots + nível
- [ ] T-4 GachaService + Remotes
- [ ] T-5 GachaMenu (probabilidades, pity, revelação)
- [ ] T-6 TeamMenu

## Fora de escopo
Loja com Robux (007), troca entre jogadores (proibida), modelos 3D finais.
