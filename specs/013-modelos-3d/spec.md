# 013 — Modelos 3D dos brainrots fiéis aos memes

Status: rascunho
Constituição relevante: §5 (atualizada em 2026-12-10: visual fiel ao meme, nomes-paródia), §1

## Objetivo
Trocar os 14 modelos de peças, feios demais, por modelos caprichados. Quem tem meme de origem fica visualmente fiel a ele.

Método:
- gerar as peças principais com o gerador de malhas 3D por IA do Studio (`generate_mesh`);
- completar com partes simples (pernas, acessórios);
- montar cada brainrot como um Model em `ServerStorage.TowerModels.<id>`.

Protótipo aprovado internamente: o Tralelito (corpo de tubarão gerado + 3 pernas + 3 tênis gerados).

## Mapeamento (os nomes no jogo continuam os de hoje)

| Brainrot | Visual |
|---|---|
| Tralelito Tralali | Tralalero Tralala: tubarão azul de 3 pernas com tênis |
| Jacarelli Bumbum | Bombardiro Crocodilo: crocodilo com corpo de avião bombardeiro |
| Chantilina Rodopia ✈ | Ballerina Cappuccina: bailarina com cabeça de xícara de cappuccino |
| Cafezini Pinguelo ✈ | Cappuccino Assassino: xícara de café ninja (versão infantil, sem lâminas realistas) |
| Tamboreli Tum Tum | Tung Tung Tung Sahur: tora de madeira com rosto e taco |
| Bananeli Bonitão | Chimpanzini Bananini: chimpanzé dentro de uma banana |
| os outros 8 (Pipoquini, Sapatino, Gelatino, Pinguelli, Sorvetoni, Dragonelli, Tigrelli, Arcobaleno) | sem meme de origem: mantêm o conceito atual, refeitos no mesmo estilo (malha gerada, olhos grandes, cores vivas) |

## Critérios de aceitação
- AC-1 [studio] Os 14 Models existem em `ServerStorage.TowerModels` e seguem o contrato de `docs/studio-layout.md`:
  - `Root` no pé;
  - frente para −Z;
  - `Flying` nos aéreos;
  - todas as partes Anchored, com CanCollide/CanQuery/CanTouch = false;
  - cerca de 5 studs de altura, sem nenhum maior que 8.
- AC-2 [studio] Cada modelo tem no máximo 25 partes e 20 mil triângulos somados. Partida com 15 torres sem queda de FPS perceptível.
- AC-3 [studio] Os 6 brainrots com meme são reconhecíveis numa captura de tela, sem legenda. Os 14 ficam bem de frente e de cima, na câmera da partida.
- AC-4 [studio] O TowerAnimator e o AttackVfx continuam funcionando com os modelos novos (ataque, crescimento no upgrade, voo do Jacarelli), sem erros no console.
- AC-5 [lune] Nenhuma mudança de código é obrigatória. Se houver, os testes continuam verdes.

## Tarefas
- [~] T-1 (Claude via MCP) Gerar e montar os 14 modelos — feitos os 6 com meme (Tralelito, Jacarelli, Chantilina, Cafezini, Tamboreli, Bananeli); faltam os 8 sem meme; trocar em `ServerStorage.TowerModels` (guardar os antigos em `ServerStorage.TowerModelsOld` até a aprovação)
- [ ] T-2 (Claude via MCP) Capturas de cada modelo e partida de teste com todos
- [ ] T-3 Limpar as gerações soltas no Workspace; salvar o place

## Fora de escopo
Animações com rig/esqueleto, mudar nomes, sons novos.
