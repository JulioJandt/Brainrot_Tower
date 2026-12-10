---
name: build
description: Executa uma spec aprovada com os agentes implementer, tester e reviewer, e faz o commit. Use quando o usuário pedir para implementar a spec NNN.
argument-hint: <NNN>
---
Spec: $ARGUMENTS

1. Confirme que `specs/$ARGUMENTS-*/spec.md` está com `Status: aprovada`; senão, pare e avise.
   Mude para `em-andamento`. Garanta árvore git limpa (commit ou avise o usuário).
2. Agente `implementer`: "Implemente a spec $ARGUMENTS." Se `bloqueado`, resolva ou pergunte ao usuário.
3. Agente `tester`: "Teste a spec $ARGUMENTS."
4. Agente `reviewer`: "Revise a spec $ARGUMENTS." (pode rodar em paralelo com o tester se o
   implementer já deixou o check verde)
5. Se houver falhas de teste ou problemas alta/média: mande ao `implementer` **só** a lista PROBLEMAS
   e repita 3–4. Máximo 2 rodadas; depois, explique ao usuário em linguagem simples e peça decisão.
6. Tudo verde: `Status: concluída`, `git add -A && git commit` com mensagem `feat(NNN): <título>`.
7. Diga ao usuário, sem jargão, o que testar no Studio (os AC `[studio]` / manuais), passo a passo.
