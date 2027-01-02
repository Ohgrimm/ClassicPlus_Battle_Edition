# Classic Plus — Fix 7 Preview 1 (experimental)

**Não é uma versão estável. Faça backup do save antes de importar a build.** Não instale Complete junto aos módulos separados. Fix 6 permanece disponível; Items continua na Fix 5. A Fix 6 teve 35/35 suítes sintéticas registradas; essa contagem é histórica, não foi repetida integralmente nesta prévia.

## Nuzlocke (Battle + Exploration ou Complete)
DEXNAV > MOD SETTINGS > NUZLOCKE. OFF por padrão, CLASSIC, HARDCORE e CUSTOM. Cada regra é configurável: primeiro encontro por ID de mapa nativo, memorial de desmaios, apelidos, Dupes Clause (família evolutiva), limite manual de nível 5–100, Shiny Clause, itens em batalha, lendários identificados, derrota total e trava de regras. O gerenciador de mods também tem NUZLOCKE (NEW GAME) para semear o modo no novo save antes do DexNav.
- Primeiro encontro elegível consome a oportunidade mesmo se fugir ou vencer. O uso de Poké Balls é bloqueado no caminho nativo documentado quando o encontro é inelegível; o banner de área e o menu mostram OPEN/USED/CAUGHT.
- A regra de apelido e o limite de nível são de fiscalização ao entrar em batalha, sem modificar XP ou renomear automaticamente. Memorial nunca remove Pokémon ou ajusta HP: bloqueia Revive quando o alvo pode ser identificado e registra falha quando um membro memorial reconhecido volta ao combate. Reconhecimento após reload depende de UID nativo estável; não se tenta adivinhar por espécie ou DVs. Derrota total marca o desafio FAILED, não apaga a campanha.
- Escopo: batalhas comuns wild/trainer; Safari, link, demos, presentes, trocas, desmaios fora da batalha e caminhos de captura não mediados por item.use não são garantidamente fiscalizados. Não é um modo anti-cheat. Desativado, não impõe novas regras.
- A trava opcional entra em vigor após o início do desafio e não é um bloqueio do save nativo. Comece uma campanha separada se desejar reiniciar o desafio. Não combine uso de checkpoints/save states com desafio estrito.

## Protagonista (Exploration / Complete)
DEXNAV > MOD SETTINGS > PLAYER PROFILE. PLAYER AVATAR: MALE/FEMALE. SUGGESTED NAME: OHGRIMM, ARTHUR, RED no masculino; VIOLA, GREEN, LUNA, IRIS no feminino. KEEP NAME mantém a escolha nativa personalizada. Escolher sugestão não renomeia automaticamente; APPLY NAME + confirmação é explícito. Nomes até 7 letras. No gerenciador de mods, NEW GAME AVATAR e NEW GAME NAME SUGGESTION semeiam o perfil de um save novo; a tela nativa de nomeação permanece intacta.
- Três folhas de sprites femininos **originais**, caminhada/bicicleta/surf, 16×96, seis poses cada, registrados no host. Não são sprites da Green oficial e nenhum arquivo de jogo é incluído. Compatibilidade de renderização ainda precisa de confirmação Android; volte para MALE se o port não suportar a troca. PLAYER ART indica presença dos registros, não comprova o aspecto final. A introdução nativa, o sprite de batalha e Trainer Card ainda não têm substituição específica.
- Desenho e código novos pertencem a esta contribuição; nenhum pacote de avatar de terceiros foi incorporado.

## New Game Plus (Exploration / Complete)
DEXNAV > MOD SETTINGS > NEW GAME PLUS. Normal após vencer a Liga, Developer antes disso após desbloquear as configurações avançadas (Exploration: CIMA CIMA BAIXO BAIXO SELECT).
- Escolha dinheiro, moedas do Game Corner, configurações de mapa e perfil de protagonista. Padrão apenas configurações/perfil. Selecione PREPARE NEW GAME e confirme **somente após realizar backup externo**. O mod não pode verificar automaticamente o arquivo de backup. Retorne ao título e escolha NEW GAME nativo sem encerrar o aplicativo: a transferência preparada é de uso único. CANCEL PREPARATION cancela; reiniciar o app perde a preparação.
- Não reinicia o jogo por conta própria, não escreve nem apaga o save anterior, não transfere equipe/PC, itens, insígnias, HMs, eventos, progresso ou histórico do desafio. O save nativo atual poderá ser sobrescrito ao salvar a nova campanha. Use saves separados e backup externo. Indisponível se o host não fornecer save.new_game.

## Validação
112 verificações novas passaram em 3 suítes: 81 controlador/perfil/NG+, 18 menu DexNav, 13 entrada Battle incluindo No Badge Boost. Sintaxe Lua dos três runtimes validada. O teste histórico test_battle.lua baixado da branch contém uma falha pré-existente (expected=10 got=15) reproduzida também no ZIP Fix 6; não está sendo contado como aprovado. Nenhuma validação de renderização ou campanha Android foi realizada nesta prévia.
