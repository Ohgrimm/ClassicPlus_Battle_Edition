# Classic Plus — Hotfix 5 (PT-BR)

Pré-release experimental para testes Android. 35/35 suítes sintéticas aprovadas; não é validação em dispositivo. Faça backup do save antes de atualizar, substitua a Fix 4 e reinicie completamente. Instale a Complete OU os módulos individuais, nunca os dois juntos. Os IDs de mod e itens e os namespaces de save anteriores foram preservados.

## Controles e correções

- **MOVE7 (Exploration):** em Summary, página dos golpes, SELECT abre os quatro golpes atuais com tipo, categoria, Power, Accuracy, PP atual/máximo e efeitos; UP/DOWN muda o golpe selecionado. A abre catálogo de golpes aprendíveis; B volta.
- **Nickname (Exploration):** na Party, posicione sobre o Pokémon e SELECT para Status/DVs; nesse painel, SELECT para editar nome, A para MOVE7. Na primeira página do Summary, SELECT também abre Status. O editor permite até dez caracteres, direcional escolhe a tecla, A insere, START salva, B cancela. MOVE7 e Nickname foram removidos do submenu A, sem remover as ações nativas.
- **Bag (Items):** LEFT/RIGHT muda bolso. SELECT sobre um item, UP/DOWN, SELECT ou A para trocar a posição física; B cancela. Segure SELECT e aperte LEFT/RIGHT para mudar a ordem dos cinco bolsos; a ordem é salva por perfil. START/Y explica o item. No Start, ITEM + SELECT abre o painel separado de passivos.
- **Avançado e spoilers:** DEXNAV > MOD SETTINGS > ADVANCED / SPOILER GUIDE. Em EXPLORATION, tela MAP SETTINGS, pressione UP UP DOWN DOWN SELECT. Repita para bloquear. SELECT abre ajudas. A opção NO SPOILERS fica nas configurações avançadas.
- **Itemfinder:** ativação manual abre o mapa local e impõe grid enquanto o detector estiver ativo; não altera a opção de grid salva. A dica SELECT para Radar no Start, com DexNav selecionado, foi para o topo central.
- **Atalhos (Exploration):** DEXNAV > MOD SETTINGS > EXPLORATION > FIELD SHORTCUTS > REGISTERED ITEMS. Páginas OVERWORLD, CAVE, FOREST, SURF, WILD BATTLE, TRAINER BATTLE. Em campo, configure SELECT + direcional/A/B ou X/Y/L2/R2. Contextos de campo podem herdar Overworld (INHERIT) ou desativar a combinação (NONE). O contexto mais específico tem prioridade Surf > Forest > Cave > Overworld. Em batalha, no menu de decisão compatível, START abre atalhos de treinador; em selvagem START abre DVs, SELECT alterna para itens registrados). A abre a Bag nativa focada no item; confirme de modo normal. Não ignora as permissões de uso nem consome o item automaticamente. Controles dependem do mapeamento no Android e do suporte da API.
- **Battle:** mantidas as regras de balanceamento da Fix 4; fornece o perfil ativo ao inspector MOVE7.

<details>
<summary>Spoilers: habilidades passivas da party</summary>

Slots **4, 5 e 6** fixos, não os últimos índices de uma party incompleta. Só Pokémon vivos habilitam passivos, uma instância de cada família vale (mais forte quando aplicável). Os diferentes grupos podem coexistir. Todos os grupos têm controles independentes em Items Edition, ativos por padrão em Ohgrimm e Viola; Original desliga as intervenções sem remover Pokémon ou itens. O painel Status indica o efeito da espécie e se está ativo, desligado ou suprimido.

| Pokémon | Ohgrimm | Viola |
| --- | --- | --- |
| Gastly / Haunter / Gengar | Repel / Super Repel / Max Repel: pesos de espécies já capturadas ×0,50 / ×0,25 / ×0, sem passos nem consumo | ×0,80 / ×0,50 / ×0,25 |
| Abra / Kadabra / Alakazam | Impedem fuga de adversários selvagens por efeito de fuga e na Safari; o jogador ainda pode fugir | Igual |
| Drowzee / Hypno | Adversário selvagem começa dormindo por 3 turnos contabilizados pelo motor | 2 turnos |
| Chansey | Após vitória contra treinador, cura toda a party (HP, status e PP) | Recupera 25% do HP máximo e status dos aliados vivos, sem PP nem reviver |
| Meowth | 25% de chance de um consumível comum após vitória ou captura em batalha normal | 10% |
| Golduck | 25% de resgatar uma fisgada falha, Surf ×1,25 (limite total ×2) e 25% de tesouro aquático após vitória/captura em Surf ou pesca | 15% de resgate, Surf ×1,15 (limite ×2), 10% de tesouro |
| Ditto | Multiplica por 2 o peso das espécies naturalmente mais raras na tabela de encontros | ×1,5 |

A repelência da família Gastly replica o **passivo dos Repels do CP** (espécies já capturadas), não inicia o cronômetro do Repel consumível vanilla. Usa o efeito mais forte, inclusive quando combinado com Repels passivos da Bag. O radar leva em conta esses pesos. Ditto não cria novas espécies e Rare Candy tem precedência. Drowzee/Hypno não substituem status preexistente, nem atuam em treinador, demo ou Safari (regra especial de combate). Meowth/Golduck: no máximo uma recompensa por batalha bem-sucedida (Golduck tem prioridade na água), nenhuma recompensa em fuga/perda/Safari/demo, respeita capacidade da Bag, nunca dá item único. Golduck pode encontrar Fresh Water, Potion, Antidote, Great Ball ou Super Potion. Se não houver espaço, não entrega a recompensa. Não acumula com outra cópia da espécie; chance da pesca usa um único teste de resgate combinado com a melhor vara (se já garante fisgada, permanece 100%).

</details>
