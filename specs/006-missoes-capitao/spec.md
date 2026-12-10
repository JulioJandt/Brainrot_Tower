# 006 — Missões e Capitão Bigorna

Status: concluída
Constituição relevante: §1, §2, §5

## Objetivo
O Capitão Bigorna guia a criança com a Trilha do Iniciante e dá 3 missões diárias. As missões pagam diamantes, e o primeiro giro sai em menos de 5 minutos de jogo.

## Critérios de aceitação
- AC-1 [lune] A Trilha do Iniciante (Config) tem 8 missões em sequência; só a atual avança. A ordem é:
  1. falar com o Capitão (+50 💎, que já paga 1 giro);
  2. girar a máquina 1 vez;
  3. montar o time;
  4. vencer a 1-1;
  5. vencer a 1-2;
  6. girar 10 vezes;
  7. ganhar 3 estrelas numa fase;
  8. vencer a 1-5.
- AC-2 [lune] `Missions.onEvent(perfil, evento, qtd)` soma progresso nas missões ativas do mesmo tipo. Os tipos são: `talk`, `spin`, `setTeam`, `win`, `winStage`, `stars3`, `defeat_enemies` e `place_towers`.
- AC-3 [lune] `Missions.claim(perfil, missionId)`: só se concluída e não pega antes. Dá os diamantes uma vez. Pegar 2 vezes → recusa.
- AC-4 [lune] `Daily.ensure(perfil, agoraUtc)`: troca de dia UTC (`floor(t/86400)`) gera 3 missões novas do pool. O sorteio usa semente = dia + UserId, então é estável no mesmo dia, e as diárias anteriores somem.
- AC-5 [lune] `Missions.hasClaimable(perfil)` → true se existe alguma missão pronta para pegar.
- AC-6 [studio] Na casa vermelha e amarela, o NPC original (bloco com capa, martelo de brinquedo gigante e bigode) tem:
  - um ProximityPrompt "Falar", que abre o painel com as abas Trilha e Diárias e o botão "PEGAR RECOMPENSA";
  - uma fala curta aleatória e um pulo comemorando ao pegar a recompensa;
  - um "!" flutuante quando há algo para pegar.
- AC-7 [studio] A seta no chão da Praça do Spawn aponta para a área da missão atual da Trilha. Depois da Trilha, ela some.

## Design
- Visual próprio, sem semelhança com personagens existentes (§5):
  - capacete de bigorna, capa laranja e martelo de borracha verde-limão;
  - bordão original: "Pela bigorna sagrada… ops, tropecei!".
- Eventos de missão vêm dos serviços que já existem:
  - `talk`: o Capitão;
  - `spin` e `setTeam`: o GachaService;
  - `win`, `winStage`, `stars3`, `defeat_enemies` e `place_towers`: o servidor da partida (004), que atualiza o perfil no fim.
  - `defeat_enemies` e `place_towers` contam também na derrota (bom para crianças).
- Config: `Config/Missions.luau`, com a trilha, o pool de diárias (com valores) e as recompensas. As diárias valem de 20 a 40 💎 cada.
- Remotes: `RequestClaimMission(id)` (rate limit de 2/s). Para falar com o Capitão, o servidor usa `ProximityPrompt.Triggered`, sem Remote, e manda `OpenMissions` ao cliente.
- Cliente Lobby: `MissionsMenu`, `CaptainController` (falas, "!", animação) e `TutorialArrow`.

## Arquivos
- Criar:
  - `src/shared/{Missions,Daily}.luau`, `src/shared/Config/Missions.luau`;
  - `src/server/Lobby/MissionService.luau`;
  - `src/client/Lobby/{MissionsMenu,CaptainController,TutorialArrow}.luau`.
- Alterar: `src/shared/{Remotes,Strings}.luau`, `src/server/Main.server.luau`, `src/server/Lobby/GachaService.luau`, `src/server/Match/MatchService.luau`.
- Testes: `tests/{Missions,Daily}.spec.luau`

## Tarefas
- [x] T-1 Config/Missions + Missions (eventos, claim, hasClaimable)
- [x] T-2 Daily (renovação UTC)
- [x] T-3 MissionService + ligar eventos no Gacha e na Partida
- [x] T-4 MissionsMenu + CaptainController
- [x] T-5 TutorialArrow

## Fora de escopo
Missões semanais, passe de temporada, recompensas pagas.
