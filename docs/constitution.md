# Constituição do projeto

Regras permanentes. Specs não podem contrariá-las; para mudar uma regra, edite este arquivo primeiro.

## 1. Arquitetura
| Pasta | Vai para | Conteúdo | Pode usar `game`? |
|---|---|---|---|
| `src/shared/` | ReplicatedStorage.Shared | lógica pura, tipos, Config | **Não** (testável no Lune) |
| `src/shared/Config/` | ReplicatedStorage.Shared.Config | tabelas de dados: torres, inimigos, ondas, preços | Não |
| `src/server/` | ServerScriptService.Server | Services (autoridade): partida, economia, dados, compras | Sim |
| `src/client/` | StarterPlayerScripts.Client | UI, input, efeitos visuais | Sim |

- Um `Main.server.luau` e um `Main.client.luau` inicializam os módulos; o resto é ModuleScript.
- Lógica de jogo (dano, alvo, ondas, custos) mora em `shared/` como funções puras; Services só orquestram.
- Comunicação via `shared/Remotes.luau` (nomes centralizados). Nunca criar RemoteEvent solto.
- Mapa e modelos são feitos no Studio e salvos no place (publicado no Roblox, que guarda versões).

## 2. Segurança (anti-exploit)
- Todo RemoteEvent/Function valida no servidor: tipos, faixas, rate limit, posse de dinheiro, slot livre.
- Cliente nunca informa dano, dinheiro, resultado ou preço. Só intenções ("colocar torre X no slot 3").
- Sem `loadstring`, sem `HttpService` para URLs não listadas aqui, sem módulos de terceiros não revisados.
- Nada de cookies, `.ROBLOSECURITY` ou chaves de API no repositório.

## 3. Dados (DataStore)
- Toda chamada de DataStore em `pcall` com retry e backoff; salvar no `PlayerRemoving` e em `BindToClose`.
- Trava de sessão para evitar duplicar itens entre servidores (spec dedicada antes de lançar).
- Esquema versionado (`version` no perfil) com migração.

## 4. Monetização
- Gamepasses: `UserOwnsGamePassAsync` em cache por sessão + `PromptGamePassPurchaseFinished`.
- Developer Products: `ProcessReceipt` **idempotente** (registrar `PurchaseId` processado no perfil),
  retornar `PurchaseGranted` só depois de salvar; em erro, `NotProcessedYet`.
- Itens aleatórios pagos (ovos/gacha): mostrar probabilidades e checar
  `PolicyService:GetPolicyInfoForPlayerAsync().ArePaidRandomItemsRestricted`.
- Sem pay-to-win que quebre a partida de outros jogadores; vender conveniência, cosméticos, velocidade.
- IDs de produtos/passes só em `src/shared/Config/Products.luau`.

## 5. Conteúdo e direitos
- Personagens brainrot: **nomes-paródia** (ex.: "Tralelito Tralali"), com **visual fiel ao meme** de internet em que
  cada um se inspira (decisão do dono do projeto em 2026-12-10, ciente do risco de denúncia/moderação).
  Os modelos são feitos por nós (gerados ou modelados no Studio): não copiar arquivos, imagens ou modelos de terceiros
  nem de outros jogos. Mudar os nomes para os exatos dos memes continua exigindo pergunta ao dono.
- Respeitar as Community Standards e a classificação de maturidade do Roblox.

## 6. Código
- `--!strict` em todo arquivo; tipos exportados para dados de Config.
- Desconectar conexões e destruir instâncias ao fim da partida (sem vazamento).
- Sem `wait()`/`spawn()` legados: usar `task.*`.
- Formatação StyLua, lint Selene sem erros, testes Lune verdes antes de concluir qualquer tarefa.
