# Classic Plus — Perfil Viola (experimental)

[English](VIOLA_BALANCE.md). Selecione ORIGINAL, OHGRIMM (padrão) ou VIOLA nas configurações do gerenciador de cada edição e reinicie completamente. Pré-release/nightly, não estável. Se uma edição estiver em ORIGINAL, as outras ainda podem influenciar o jogo. Progresso e flags do save são compartilhados; preferências são isoladas por perfil. Original desativa a edição selecionada, exceto registros de compatibilidade de itens personalizados e conversão opcional. Não troque perfis durante uma batalha ou script. Faça backup. Original não desfaz itens adquiridos ou eventos completados.

## Filosofia

Melhorar as tarefas rotineiras de deslocamento e inventário, preservando o valor da captura, evolução, bons golpes, economia e acesso ao Pokémon Center.

## Itens e passivos (spoilers)

Vale o maior bônus elegível da mesma família, sem acumulação de stacks. Cinco bolsos físicos separados do painel PASSIVES (Start, ITEM, SELECT). Na Bag: esquerda/direita muda bolso; SELECT troca a posição de itens; START/Y descreve o item. A/SELECT em PASSIVES explica o efeito. Itens não empilháveis, vendáveis nem descartáveis entram em Key Items quando reconhecidos; máquinas e bolas retêm bolsos próprios.

| Efeito | Ohgrimm | Viola |
|---|---:|---:|
| Fator Poké/Great/Ultra/Safari/Master Ball | 10/20/30/40/50% | 5/10/15/20/25% |
| Old/Good/Super Rod: recuperação de fisgada falha | 33/66/100% | 15/30/50% |
| Poké Doll: captura | 2× | 1,20× |
| Poké Doll + bola | comportamento CP | apenas maior bônus |
| Coin Case: pagamento | 10× | 2× |
| Safari Ball com HP cheio | 3× | 1,75× |
| Pedra compatível: peso de encontro | 3× | 1,6× |
| Rare Candy | troca pesos raro/comum | peso mais raro 2× |
| Repels: peso de espécies capturadas | 50/25/0% | 80/50/25% |
| Bottle Cap: DVs selvagens elegíveis | garantido | 20% |
| Gold Bottle Cap: DVs perfeitos selvagens elegíveis | garantido | 25% |
| EXP.ALL | XP base integral por Pokémon + 1,5× opcional | 75% da XP base por Pokémon vivo, solo integral; 1,25× opcional |
| Lucky Egg, se presente | 1,5× | 1,25× |
| Chansey | cura HP/PP/status integral após vitória contra treinador | +25% de HP máximo/status de aliados vivos, sem PP ou reviver |
| Escape Rope bloqueia fuga | ON | OFF padrão (saída reutilizável permanece) |
| Running Shoes | Auto 1,5× | Segurar B 1,5× |
| Bicicleta / Surf | 1,5× / 1,5× | 1,5× / 1× |

Chansey deve estar viva nos slots 4–6 (desde Fix 5). Sem cura após vitórias selvagens ou capturas. Poké Flute desperta automaticamente; Repels sugerem reutilização. Bottle Caps continuam ajustando DVs diretamente. Evoluções de troca via Link Cord. [Novos passivos e atalhos na Fix 5](HOTFIX5_PT-BR.md).

## Recompensas

220 decisões em ClassicPlus_Viola_Questionario_Itens.txt. Flags/locais/identificadores de fonte preservados. Pontos ambíguos ou inacessíveis são ignorados. Não reaparecem itens coletados. Game Corner: 650 moedas ocultas ao todo, respeitando posições e limite. Silph: uma Master Ball. Rota 24: um Nugget. PC inicial: três Potions. Rota 1: duas Potions (sem Bottle Caps precoces). Golden Cap: recompensa de pesca única e achado raro no pós-jogo. Variantes japonesas não validadas oficialmente.

## Preços e cura (moeda virtual)

| Item | Preço Viola | Efeito |
|---|---:|---|
| Poké / Great / Ultra / Safari Ball | 200 / 600 / 1200 / 2000 | efeito nativo |
| Potion / Super / Hyper | 300 / 750 / 1500 | 30 / 65 / 150 HP |
| Fresh Water / Soda Pop / Lemonade | 450 / 750 / 1100 | 40 / 70 / 100 HP |
| Max Potion / Full Restore | 2500 / 3500 | HP integral / HP e status |
| Revive / Max Revive | 1500 / 4000 | nativo |
| Antidote / Burn / Ice / Awakening / Paralyze | 150/250/250/250/200 | nativo |
| Full Heal | 800 | status |
| Ether / Max Ether / Elixer / Max Elixer | 1500/3500/4500/9000 | PP nativo |
| Vitaminas / PP Up | 5000/10000 | nativo |
| Rare Candy | 12000 | principalmente achados e Game Corner |
| Pedras evolutivas / Moon Stone | 2500/5000 | Moon Stone escassa |
| Link Cord / Bottle Cap / Gold Bottle Cap | 3500/12000/75000 | Gold não vendido normalmente |
| Repel / Super / Max | 200/450/750 | 85/170/255 passos |
| Nugget | 10000 | venda pela fórmula nativa, sem passivo |

## Mercados (até 10 por balcão)

- Viridian: Poké Ball, Potion, Antidote, Paralyze Heal, Repel.
- Pewter: iguais aos de Viridian e Awakening.
- Cerulean: Poké/Great Ball, Potion/Super Potion, Antidote, Awakening, Paralyze Heal, Repel.
- Vermilion: Poké/Great Ball, Super Potion, Revive, Antidote, Burn Heal, Awakening, Super Repel.
- Lavender: Great Ball, Super/Hyper Potion, Revive, Awakening, Full Heal, Super Repel.
- Fuchsia: Great/Ultra Ball, Hyper Potion, Revive, Full Heal, Super/Max Repel.
- Saffron: Ultra Ball, Hyper/Max Potion, Revive, Full Heal, Super/Max Repel.
- Cinnabar: Ultra Ball, Hyper/Max Potion, Full Restore, Revive, Full Heal, Max Repel.
- Indigo: Ultra Ball, Full Restore, Max Potion, Revive, Max Revive, Full Heal, Max Ether, Max Elixer, Max Repel, Bottle Cap.
- Celadon 2F: Poké/Great Ball, Super/Hyper Potion, Revive, Full Heal, Super Repel.
- Celadon 4F: quatro pedras básicas e Link Cord.
- Celadon 5F: cinco vitaminas e PP Up; outros balcões de TMs e itens X mantidos.
- Game Corner: Pokémon ~20% mais caros, limite 9999 moedas. Moon Stone 500, Link Cord 750, Safari Ball 300, Bottle Cap 1500, Rare Candy 2500, fósseis 4000 cada, Old Amber 6000, Gold Bottle Cap 9000.

## Battle

Preset Custom: metade dos bônus de insígnias, itens apenas de HP/status, SET, IA e atributos progressivos dos oponentes, PP finitos, rematch 24 h. A Fix 6 também inclui No Badge Boost, baseado no Balanced sem o bônus de atributos das insígnias. Tabela de tipos corrigida. Valores personalizados do Viola: Cut 60, Night Shade 65, Dragon Rage 60, Sonic Boom 50, Seismic Toss 65, Psywave 60, Sand Attack 20, Lick 25, Leech Life 35, Absorb 30, Mega Drain 50, Twineedle 30 por acerto, Wrap/Bind/Fire Spin/Clamp 20, Razor Wind 75. Traps: dano residual 1/8, alvo pode agir; captura 1,25×; poison 1,15×, maior bônus apenas. Flash reduz acurácia um estágio, sem evasiva. Sem novos IDs de golpes, tipos ou espécies, sem split de Special.

## Exploration

Mapa local retangular compacto ~25%, inferior esquerdo, cantos suavemente arredondados, opacidade 85%, roxo discreto nos menus e trilhas. World Map sob demanda. Placa de área ON, fog alpha 90, raio 3, sem completar automaticamente. Marcadores de itens ocultos e eventos/trocas OFF. Radar no Start, não contínuo no overworld; 30%, 85% de opacidade, inferior direito. Afinidade do primeiro Pokémon consciente, em vez de vários líderes multiplicativos. Campo, NPCs, recompensas, trocas e desbloqueios mantidos salvo mudanças descritas. Layout e correspondência individual de mapas ainda precisam de testes Android.

## Conversão Original (opcional e permanente)

Três IDs personalizados ficam reservados e inertes. Não há remoção automática. Para conversão compensatória irreversível, Items ORIGINAL > CONVERT CP ITEMS (PERMANENT) > CONVERT, reinicie. KEEP mantém para usar CP depois.

- Link Cord → 2 Rare Candy por unidade.
- Bottle Cap → 1 PP Up por unidade.
- Gold Bottle Cap → 5 Rare Candy por unidade.

Bag e PC independentes; adiciona compensação antes de remover a origem, ignora se não houver espaço. Não há equivalente nativo exato. Não reverte eventos, atributos ou itens usados. Faça backup; save separado recomendado para jogo estritamente original. Limite nativo possivelmente menor; inventários acima do limite não foram validados no dispositivo.
