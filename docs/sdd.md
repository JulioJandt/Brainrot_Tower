# SDD — Spec-Driven Development do projeto

## Papéis
| Papel | Quem | Modelo | Faz | Não faz |
|---|---|---|---|---|
| Orquestrador | sessão principal | Opus | escreve spec, despacha agentes, decide | implementar em massa |
| `implementer` | subagente | Sonnet | código das tarefas da spec | testes de aceitação, mudar a spec |
| `tester` | subagente | Haiku | testes Lune a partir dos critérios (AC); smoke no Studio | corrigir código de produção |
| `reviewer` | subagente | Sonnet | revisa o diff contra spec + constituição | editar arquivos |
| Humano | você | — | aprova spec, faz playtest, publica | — |

O tester escreve testes a partir da **spec**, não do código — assim pega erros que o implementer não viu.

## Ciclo de uma feature
```
/spec ideia ─► spec.md (rascunho) ─► humano aprova ─► /build NNN
   implementer ─► tester ─► reviewer ─┬─ OK ─► concluída + commit ─► playtest humano
                     ▲                └─ problemas ─► implementer (máx. 2 rodadas) ─► senão: humano decide
```

## Formato da spec (`specs/NNN-nome/spec.md`)
Use `specs/_template.md`. Regras:
- Critérios de aceitação numerados `AC-1…`, cada um verificável e marcado `[lune]` (teste automático)
  ou `[studio]` (smoke/playtest). Prefira `[lune]`: é mais barato e confiável.
- Seção **Arquivos** lista exatamente o que cada agente pode ler/alterar.
- Tarefas `T-1…` pequenas (≤ ~150 linhas cada).
- Status: `rascunho` → `aprovada` → `em-andamento` → `concluída` (ou `bloqueada: motivo`).

## Contrato de relatório (todos os agentes)
```
STATUS: ok | falhou | bloqueado
FEITO: T-1, T-2 (ou AC-1 ✓, AC-2 ✗)
ARQUIVOS: caminho1, caminho2
PROBLEMAS: (≤5 linhas, com arquivo:linha)
```

## Regras de economia de tokens
1. Agentes recebem só o número da spec; leem `spec.md` e os arquivos da seção Arquivos.
2. Nunca reler a constituição inteira: as specs citam as seções relevantes (ex.: "§2, §4").
3. `scripts/check.sh` só imprime falhas; não rodar Lune/Selene/StyLua separados sem motivo.
4. Reviewer lê `git diff`, não arquivos inteiros.
5. Correções: o orquestrador repassa ao implementer só a lista PROBLEMAS do reviewer/tester.
