# 002 — Dados do jogador

Status: em-andamento
Constituição relevante: §1, §2, §3, §6

## Objetivo
O progresso da criança (diamantes, brainrots, time, fases, missões, garantia do gacha) fica salvo entre sessões e entre lobby e partida, sem duplicar nem perder nada.

## Critérios de aceitação
- AC-1 [lune] `Profile.new()` cria o perfil padrão: `version=1`, 0 diamantes, 1 brainrot inicial (Config) no nível 1 e já no time, só a fase 1-1 liberada, pity 0.
- AC-2 [lune] `Profile.migrate(dados)` aceita perfil antigo/incompleto e preenche os campos que faltam sem apagar os existentes; `version` maior que a atual → erro.
- AC-3 [lune] `Profile.addDiamonds/spendDiamonds`: valor ≤ 0 ou não inteiro → recusado; saldo nunca negativo.
- AC-4 [lune] `SessionLock.tryAcquire(registro, jobId, agora)`: livre ou expirado (> `LockTimeout` do Config) → adquire; travado por outro servidor e válido → recusa; mesmo jobId → renova.
- AC-5 [lune] `SessionLock.release(registro, jobId)` só libera se a trava for do mesmo jobId.
- AC-6 [studio] Ao entrar, o perfil carrega; ao sair, salva. Sem acesso ao DataStore (place não publicado), usa memória e avisa no Output com `warn`, sem erro.

## Design
- Puros (shared): `Profile` (esquema, padrão, migração, operações de diamantes), `SessionLock` (regras da trava, tempo injetado).
- Config: `Config/Data.luau` (LockTimeout = 1800 s, AutoSave = 120 s, nome do DataStore, brainrot inicial).
- Server (comum aos 2 places): `src/server/Common/DataService.luau`.
  - Chave `User_<UserId>` e `userIds` em `SetAsync`/`UpdateAsync` (permite apagar os dados a pedido do jogador, RTBF).
  - `UpdateAsync` com a trava dentro do registro, `pcall` + retry com backoff.
  - Salva no `PlayerRemoving`, no `BindToClose` e no autosave.
  - Se a trava estiver presa a outro servidor: espera e tenta de novo até 5 vezes; se não conseguir, kick com mensagem amigável.
- API do DataService para outros serviços: `get(player)`, `update(player, fn)` e o sinal `Changed`. Envia ao cliente uma cópia só-leitura via Remote `ProfileSync` (servidor → cliente).

## Arquivos
- Criar: `src/shared/{Profile,SessionLock}.luau`, `src/shared/Config/Data.luau`, `src/server/Common/DataService.luau`
- Alterar: `src/shared/Remotes.luau`, `src/server/Main.server.luau`, `default.project.json` (pasta Common)
- Testes: `tests/{Profile,SessionLock}.spec.luau`

## Tarefas
- [ ] T-1 Config/Data + Profile (padrão, migração, diamantes)
- [ ] T-2 SessionLock
- [ ] T-3 DataService (carregar, trava, salvar, autosave, fallback em memória)
- [ ] T-4 ProfileSync para o cliente

## Fora de escopo
Compras com Robux, ranking, UI (as specs seguintes mostram os dados).
