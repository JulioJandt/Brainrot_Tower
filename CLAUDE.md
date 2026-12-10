# Brainrot TD — instruções para o Claude

Tower defense no Roblox com personagens "brainrot" **originais**. Objetivo: publicar e monetizar.
O dono do projeto não programa: Claude escreve o código; o humano aprova specs e testa no Studio.

## Stack
- Luau (`--!strict`), Rojo sincroniza `src/` com o Roblox Studio. Ferramentas via Rokit (`rokit.toml`).
- Testes de lógica pura: Lune (`tests/*.spec.luau`) — rodam fora do Studio, rápidos e baratos.
- Studio MCP (embutido no Studio) só para smoke test/playtest e construção de mapa. Nunca para publicar.

## Fluxo SDD (obrigatório) — ver `docs/sdd.md`
1. `/spec <ideia>` → orquestrador escreve `specs/NNN-nome/spec.md` (status `rascunho`) e pede aprovação.
2. Humano aprova → status `aprovada`.
3. `/build NNN` → agentes `implementer` → `tester` → `reviewer` (máx. 2 rodadas de correção).
4. Tudo verde → status `concluída`, commit, humano faz playtest.
Sem spec aprovada, não se escreve código de feature (correções triviais ficam isentas).

## Regras que mais importam (completas em `docs/constitution.md`)
- Servidor é autoridade: cliente só pede; servidor valida tudo (dinheiro, posição, compra).
- `src/shared/` = lógica pura sem `game`/serviços → testável no Lune. Requires entre eles por string: `require("./X")`.
- `src/server/` e `src/client/` usam requires por instância (`ReplicatedStorage.Shared.X`).
- Números de balanceamento só em `src/shared/Config/`.
- Compras: `ProcessReceipt` idempotente; nunca conceder item antes de salvar.

## Economia de tokens
- Passe aos subagentes **caminhos**, não conteúdo. Eles leem só a spec + arquivos listados nela.
- Relatórios de agentes: ≤ 10 linhas. Nada de colar arquivos inteiros no chat.
- Verificação: `bash scripts/check.sh` (imprime só erros + resumo). Filtrar testes: `bash scripts/check.sh Economy`.
- Specs curtas (≈1 página). Use `Grep` antes de `Read`; leia trechos com offset/limit.

## Comandos
- Formatar: `stylua src tests` · Checar tudo: `bash scripts/check.sh` · Servir para o Studio: `rojo serve`
