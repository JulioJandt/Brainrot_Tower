# 013 — Modelos 3D dos brainrots fiéis aos memes

Status: aprovada
Constituição relevante: §5 (atualizada em 2026-12-10: visual fiel ao meme, nomes-paródia), §1

## Objetivo
Trocar os 14 modelos de peças, feios demais, por modelos caprichados. Quem tem meme de origem fica visualmente fiel a ele.

Método:
- gerar as peças principais com o gerador de malhas 3D por IA do Studio (`generate_mesh`);
- completar com partes simples (pernas, acessórios);
- montar cada brainrot como um Model em `ServerStorage.TowerModels.<id>`.

Protótipo aprovado internamente: o Tralelito (corpo de tubarão gerado + 3 pernas + 3 tênis gerados).

## Mapeamento (os 6 primeiros mantêm o nome de hoje)

| Brainrot | Visual |
|---|---|
| Tralelito Tralali | Tralalero Tralala: tubarão azul de 3 pernas com tênis |
| Jacarelli Bumbum | Bombardiro Crocodilo: crocodilo com corpo de avião bombardeiro |
| Chantilina Rodopia ✈ | Ballerina Cappuccina: bailarina com cabeça de xícara de cappuccino |
| Cafezini Pinguelo ✈ | Cappuccino Assassino: xícara de café ninja (versão infantil, sem lâminas realistas) |
| Tamboreli Tum Tum | Tung Tung Tung Sahur: tora de madeira com rosto e taco |
| Bananeli Bonitão | Chimpanzini Bananini: chimpanzé dentro de uma banana |

Os outros 8 viram memes também (pedido do dono em 2026-12-11). Ganham **nome-paródia novo** só na tela;
o id interno não muda (inventário salvo continua valendo). Mesmo tipo de ataque e mesmos números; só o tema do efeito muda.

| id (fica) | Nome novo na tela | Visual (meme) | Tema do ataque |
|---|---|---|---|
| Pipoquini ✈ | Gansini Bombini | Bombombini Gusini: ganso-caça a jato | ovos-bomba → chuva de ovos |
| Sapatino | Patapino Brr Brr | Brr Brr Patapim: macaco-árvore de pés enormes | chute → pisão (igual) |
| Gelatino | Ambalino Boneco | Boneca Ambalabu: sapo com corpo de pneu | pneu que quica → poça de lodo |
| Pinguelli | Frigolino Camelo | Frigo Camelo: camelo dentro de geladeira | bola de gelo → congelar (igual) |
| Sorvetoni | Burbalino Lulilo | Burbaloni Luliloli: capivara num coco | cocos → avalanche de cocos |
| Dragonelli ✈ | Vaquina Saturnina | La Vaca Saturno Saturnita: vaca-planeta com anel | meteoro → raio cósmico que queima |
| Tigrelli | Tigrolino Frutone | Tigroligre Frutonni: tigre de frutas | patada → corrente de frutas |
| Arcobaleno ✈ | Girafina Celestina | Girafa Celestre: girafa espacial | raio estelar → supernova (igual) |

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
- AC-5 [lune] `bash scripts/check.sh` verde.
- AC-6 [lune] Os 8 nomes novos da tabela aparecem em `Config/Brainrots` (campo de nome); ids e tipos de ataque não mudam.
  Os efeitos (`vfx`) dos 8 ganham nomes e cores do tema novo (ovos, lodo, cocos, cosmos, frutas, estrelas).
- AC-7 [lune] **Vaquina Saturnina (id Dragonelli) é bem mais forte que os outros** (pedido do dono em 2026-12-11):
  - raridade Lendário; preço 900;
  - dano 380, alcance 30, recarga 1,2 s (≈317/s, acima dos 300/s da Girafina);
  - nível 3: raio cósmico em linha com largura 10, mult 1,2 e queimadura de 60/s por 3 s;
  - teste: o dano por segundo dela no nível 1 é o maior de todos os 14 (a Girafina, Secreta, acerta todos e segue útil em área).

## Tarefas
- [~] T-1 (Claude via MCP) Gerar e montar os 14 modelos — feitos os 6 com meme (Tralelito, Jacarelli, Chantilina, Cafezini, Tamboreli, Bananeli); faltam os 8 sem meme; trocar em `ServerStorage.TowerModels` (guardar os antigos em `ServerStorage.TowerModelsOld` até a aprovação)
- [ ] T-2 (Claude via MCP) Capturas de cada modelo e partida de teste com todos
- [ ] T-4 (implementer) Nomes novos, vfx dos 8 com tema novo (`Config/Attacks`, `AttackVfx` STYLES) e números da Vaquina (`Config/Brainrots`, `Config/Attacks`); ajustar testes que citam os nomes antigos
- [ ] T-3 Limpar as gerações soltas no Workspace; salvar o place

## Fora de escopo
Animações com rig/esqueleto, sons novos, mudar ids internos.
