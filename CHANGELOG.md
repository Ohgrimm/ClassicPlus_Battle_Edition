# 0.1.0-alpha.13-fix.7-preview.1-fix.11-compat

- Fix 11 compatibility repack of Battle Fix 7 Preview 1. Gameplay logic unchanged; only the version label and documentation changed. Compatible target: Items 11.1 and Exploration 11.1. No new battle mechanic.
- 361 passing synthetic assertions. Historical fixture failures also reproduce on the unchanged predecessor: test_battle.lua: expected 10 got 16; test_rematch_cooldown.lua: expected 10 got 15. Android validation pending.

# Fix 9 — main publication

- See bilingual FIX9 notes and synthetic test report. Battle runtime and ZIP unchanged; main updated.

# Fix 7 Preview 1 — experimental

- Configurable Nuzlocke, player profile, original avatar sheets, and developer NG+ preparation according to installed modules. See HOTFIX7_EN.md / HOTFIX7_PT-BR.md for scope and limitations.
- No Android validation; existing Fix 6 retains its published status.

# Hotfix 6 — 0.1.0-alpha.13-fix.6

- Exploration: controle e atalhos em guia bilíngue, acessível antes do desbloqueio.
- Battle: No Badge Boost (Balanced sem bônus de atributos de insígnias).
- CP Items unchanged (Fix 5). 35/35 synthetic suites passed; Android pending.
- [PT-BR](HOTFIX6_PT-BR.md) / [EN](HOTFIX6_EN.md)

# Hotfix 5 — 0.1.0-alpha.13-fix.5 (experimental)

- Correções de interface, atalhos, Bag e novos passivos configuráveis nas edições correspondentes.
- UI, contextual shortcuts, inventory fixes and configurable party support in the corresponding modules.
- [PT-BR](HOTFIX5_PT-BR.md) / [EN](HOTFIX5_EN.md)
- 35/35 synthetic suites passed; Android pending.

# Battle 0.1.0-alpha.13 — experimental

Corresponds to Complete Beta 15. Carries Beta 11; aligns stale explicit damage category when known moves are retyped. Existing numeric balance, Ghost/Psychic, Dragon/Ghost category-by-type, Flash, TMs/HMs retained. No full physical/special or SpA/SpD split. Carries Beta 12; Dojo tutor adds compatible Fighting moves from native level-up and machine data, without duplicates; keeps existing unlock, elemental punches and post-League egg tutor. Existing capture heal/XP, trap, poison, rematches and HUD retained. No new move/species IDs or gender mechanic.

Standalone only. Do not install alongside Complete. Back up saves. Android pending.

# Changelog — Battle

## 0.1.0-alpha.11 (experimental)

- Flash continua Normal/Status, sem poder de dano, com 100% de precisão nominal e 20 PP. Em combate, ao acertar, reduz Accuracy do alvo em dois estágios e aumenta Evasion do usuário em um estágio (limites nativos -6/+6). Mist/Substitute podem bloquear a redução; os dois efeitos são independentes. A habilidade de campo HM Flash, suas exigências e iluminação de cavernas permanecem intactas.

Validação: fixtures sintéticas do efeito primário, limites de estágio e ficha MOVE7; teste real em Android ainda pendente. Sem novos golpes, tipos ou splits.

## 0.1.0-alpha.10 (experimental)

- Sonic Boom: Electric/Special, 60 de base power, precisão 90 e 20 PP.
- Seismic Toss: Fighting/Physical, 75 de base power, precisão 100 e 20 PP.
- Psywave: Psychic/Special, 65 de base power, precisão 100 e 15 PP.
- Os três mantêm ID, nome, animação, precisão e PP da versão anterior; passam da rotina de dano fixo/variável à fórmula de dano convencional (STAB, imunidade, efetividade, crítico e estatísticas). Dragon Rage e Night Shade mantêm as mudanças anteriores. Super Fang, Counter, Bide e os efeitos OHKO permanecem nativos.
- Mantém todas as alterações da Beta 6 / Battle Alpha 9; sem novos golpes, tipos ou splits.

## 0.1.0-alpha.9 (experimental)

- Night Shade: Ghost/Special, 80 de base power, 100 de precisão e 15 PP. Remove o dano fixo por nível e passa à fórmula normal de dano, com STAB, crítico, imunidades, efetividade e modificadores de Special. Preserva ID, nome e animação. Seismic Toss e demais efeitos de dano fixo não solicitados permanecem nativos. Sem adição de golpes, tipos ou splits.
- Mantém todas as alterações da Beta 5 / Battle Alpha 8.

## 0.1.0-alpha.8 (experimental)

- A divisão por tipo da Gen 1 permanece: Ghost passa a Special (usa Special para atacar e defender); Dragon passa a Physical (Attack/Defense). Outros tipos mantêm suas categorias anteriores. Golpes de status e efeitos de dano fixo não solicitados permanecem nativos.
- Dragon Rage mantém ID, nome, animação, precisão e PP; passa a 75 de base power, tipo Dragon/Physical e fórmula comum de dano, com STAB, efetividade, crítico e modificadores de Attack/Defense. Remove o efeito de dano fixo de 40 HP. Não introduz golpes, tipos nem splits.
- Lick: Ghost/Special, 30 de base power; mantém o efeito nativo de paralisia.
- Mantém todas as alterações da Beta 4 / Battle Alpha 7.

## 0.1.0-alpha.7 (experimental)

- Modernizar poder, PP, precisão numérica, tipo existente e prioridade dos golpes originais (referência Gen 9; último registro de golpe legado quando indisponível). Valores próprios do Classic Plus têm precedência. Não são adicionados golpes, tipos, split físico/especial ou split de Special. Efeitos originais não solicitados continuam nativos, inclusive mecânicas especiais de dano.
- Sand Attack: Ground, poder 30, precisão 100, redução garantida de um estágio de Accuracy após acertar; respeita imunidade, Substitute e Mist.
- Cut: poder 75, precisão 100, chance alta de crítico. Twineedle: 40 por acerto (dois acertos). Karate Chop/Gust/Razor Wind e demais ajustes da Beta 3 preservados.
- Bind, Wrap, Fire Spin e Clamp: poder 25; alvo pode agir, mas não trocar voluntariamente ou fugir por 4–5 turnos; dano residual de 1/8 do HP máximo (mínimo 1), inclusive no turno do acerto. Termina se a fonte sai ou desmaia. Roar/Whirlwind forçados mantêm o efeito nativo.
- Focus Energy: desativa o bug de crítico do motor original; mantém a fórmula de crítico Gen 1 corrigida.
- Tabela moderna de efetividade projetada apenas sobre os 15 tipos existentes, incluindo Ghost super efetivo contra Psychic. Não inclui Dark, Steel ou Fairy; Bite permanece Normal.
- TMs/HMs: amplia a compatibilidade original com registros documentados de aprendizado por máquina das gerações 1–9, considerando a linhagem evolutiva. Só aplica a golpes que tenham uma TM/HM real no catálogo carregado; não altera numeração, inventário, slots ou as permissões originais. Charizard mantém Fly.
- Dojo: tutor gratuito/repetível com os nove golpes Fighting originais e Fire Punch, Ice Punch, Thunder Punch, restritos à espécie compatível. Libera após vencer a segunda batalha do mestre e receber o prêmio do rematch.
- Indigo Plateau Lobby: tutor gratuito/repetível de Egg Moves documentados das gerações 2–9, limitado a golpes e espécies existentes, liberado após a primeira vitória da Liga. NPC dinâmico em tile livre seguro. Os tutores permitem aprender ou substituir um golpe não-HM, não transferem PP Ups nem repõem PP durante substituição.
- Poison no overworld: para em 1 HP; status não é curado automaticamente e não causa nocaute fora de combate. Poison em batalha continua nocauteando.

Referências factuais dos parâmetros e compatibilidade: PokeAPI (moves.csv, type_efficacy.csv, types.csv, pokemon_species.csv) e Pokémon Showdown (learnsets.ts e data/mods/gen2/learnsets.ts). Os dados são reduzidos aos IDs e valores mecânicos relevantes; nenhuma ROM, sprite, som, texto de jogo ou mapa é incluído. A lógica usa a API 3 de Gen1recomp v0.4.17.

Validação: fixtures sintéticas da API e testes de integração das edições. Não foi possível executar o jogo Android, validar a aparência/posição do NPC em cada ROM ou testar retomada no meio da batalha/link. A regra de aprisionamento vale para batalhas solo regulares, não Safari, demo ou link. Faça backup; reinicie o jogo ao atualizar.

## 0.1.0-alpha.6

- Pokémon newly caught and stored in party or PC receive native full healing (HP, PP, status, sleep counter); other party members unchanged. Configurable in Battle settings.
- First trainer win records the individual rematch cooldown (24 hours by default); subsequent victories reset it. Older saves lacking a timestamp remain eligible because the original date is unknown.
- Karate Chop Fighting, 50 power, high crit. Gust Flying; Razor Wind Flying, original power and no charge turn.
- Charizard compatible with HM Fly in all supported versions; no duplicated move if already compatible.
- Leech Life and Absorb power 40, Mega Drain power 60. Seed and Toxic each deal floor(max HP/8), minimum 1, every native residual tick. Toxic is fixed, ordinary poison and burn unchanged; seed no longer shares the Toxic multiplier/counter. Native switching and other status behavior remain.


## 0.1.0-alpha.5
- Adds toggleable XP on successful combat captures (not Safari/demo/link), native owned-species marker and original compact XP progress bar in the player battle HUD.
- Existing battle rules/rematches retained. No gender data guessed for Gen 1.
- Experimental, no live Android validation.

Prior releases remain unchanged.
