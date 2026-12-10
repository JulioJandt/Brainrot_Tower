---
name: spec
description: Cria a spec SDD de uma nova feature do jogo em specs/NNN-nome/spec.md a partir de uma ideia. Use quando o usuário pedir uma feature nova.
argument-hint: <ideia da feature>
---
Ideia: $ARGUMENTS

1. Veja o próximo número livre em `specs/` e leia `docs/roadmap.md` para contexto.
2. Leia só o necessário do código (Grep/Glob) para saber o que já existe.
3. Copie `specs/_template.md` para `specs/NNN-nome-curto/spec.md` e preencha, cerca de 1 página:
   AC testáveis (prefira `[lune]`), lista exata de Arquivos, tarefas pequenas, Fora de escopo.
   Coloque números de balanceamento como valores iniciais em Config, não espalhados.
4. Mostre ao usuário um resumo em linguagem simples (sem código): o que o jogador vai ver,
   os AC e o que ficou de fora. Pergunte se aprova. Só mude para `Status: aprovada` após o "sim".
