Historical development notes (read the current README first; compatible Items Fix 4 supersedes Fix 3).

# Classic Plus — Battle Edition
## v0.1.0-alpha.3-fix.3 | Gameplay Preview | 30/12/2026

Build experimental privada, independente da Exploration Edition e Items Edition.
Substitui a alpha.3-fix.2 e anteriores com o mesmo ID `classic_plus_battle`, API 3, games red/blue/yellow.
**Testada com simulador e parser Lua; ainda não validada no Gen1Recomp Android.** As
integrações foram escritas a partir dos contratos do código público da branch dev; a
versão instalada (referência histórica 0.4.17) pode ter menos hooks. Não force a instalação
se o importador rejeitar a API. Nenhum arquivo de save, ROM, sprite ou música acompanha o mod.

## Configuração

Abra o gerenciador de mods do Gen1Recomp, selecione Classic Plus - Battle Edition e OPTIONS.
O preset padrão é COMPETITIVE. As opções são lidas ao início de cada batalha, não
precisam de nova campanha. Em CUSTOM é possível escolher as opções individuais.
As opções CUSTOM aparecem separadas apenas quando CUSTOM está selecionado em
portagens que suportam visible_if.

| Regra | Classic | Balanced | Competitive (padrão) |
|---|---|---|---|
| Badge Boost | Nativo | +6,25% (17/16) | OFF |
| Battle Items | Nativo | Apenas HP/status | OFF contra treinadores; nativo contra selvagens |
| Poké Balls | Nativo | Nativo | Nativo (exceção de captura) |
| Battle Style | Nativo | Nativo | SET bloqueado |
| DVs inimigos (treinadores) | Nativo | 8–15 progressivos (HP derivado) | 15 |
| Stat Experience inimigos (treinadores) | Nativo | 0–65.535 progressivo | 65.535 |
| IA de treinadores | Nativa | Camadas progressivas | Camadas progressivas |
| PP dos adversários | Nativo | Nativo | Finito |
| Rematches | ON | ON | ON |

As curvas de Balanced, a exceção de captura e PP finito são propostas conservadoras da
build; os parâmetros podem ser alterados em Custom. Wild mons não recebem DVs/Stat Exp
máximos para não alterar o sistema de captura/treino sem autorização.

- Balanced aceita poções, bebidas de HP, Full Restore e antídotos/curas de status.
  Não permite X Items, Dire Hit, Guard Spec., Revive, Ether, Elixir, Poké Flute em batalha.
- Competitive bloqueia os itens da Bag apenas contra treinadores, sem consumo ou turno.
  Contra selvagens, o uso e o consumo seguem as regras nativas do jogo. Poké Balls
  continuam sujeitas à legalidade nativa de captura. Safari e demonstrações mantêm suas
  regras especiais; multiplayer não é alterado. Fora de batalha, uso nativo.
- SET é imposto pelo hook battle.style, e a linha do menu normal é bloqueada se a
  API expuser ui.options.rows. O valor original no save não é substituído.
- Os atributos de treinamento são aplicados apenas aos adversários temporários do
  combate contra treinador, não à Party ou aos Pokémon capturáveis do jogador.

## Rematches e Liga

Fale novamente com um treinador comum derrotado elegível e aceite REMATCH?.
A alpha restringe isso a classes comuns e registros explícitos de vitória, sem acionar
a rotina de recompensas de história do NPC. Os dados das equipes vêm dos rosters da
classe na versão ativa e suas evoluções permitidas. Sorteio a cada revanche sem duplicatas
quando há opções suficientes; tamanho cresce até seis, com nível máximo 100.
Não reutiliza cenários, sprites ou equipes fixas de jogo no ZIP.

- Antes da Liga: insígnias elevam tamanho e nível.
- Depois da primeira vitória completa: 50 + 5 níveis por vitória, com teto 100.
- 10 vitórias: nível 100 para a progressão pós-Liga, sem escalada adicional.
- Golpes: seleção ponderada nos dados de level-up e, mais tarde, TM/HM compatíveis.
  Há variedade entre conjuntos ofensivos e com utilidade; não promete estratégia perfeita.
- Liga: tenta alterar equipes nas novas passagens pelos treinadores da Elite e pelo
  campeão onde o identificador do mapa for reconhecido. Primeira Liga preserva equipe/nível
  original; treinamento segue o preset. Não cria ou reseta a Liga por conta própria.
- Contador: vitória do campeão seguida do novo registro nativo no Hall da Fama,
  observada via screen.pushed. A primeira vitória observada conta. Não conta lutas
  individuais nem tenta reconstruir vitórias anteriores da partida pelo tamanho do Hall.
  Persiste no namespace do mod quando o jogo salva normalmente.
- Exports versionados: leagueWins(), postgameEligible(), status(), rematchAvailable().
  Não há vendedor, preço de item ou evento Mew/Professor nesta build.

## Instalação

1. Faça backup dos saves e preferências das três versões; mantenha a alpha.1.
2. Importe este ZIP como um mod separado (substitua apenas a versão anterior da Battle se presente).
3. Comece por Red, de preferência em um save de teste ou cópia. Ative e abra OPTIONS.
4. Teste regras uma de cada vez; consulte o checklist em docs/TESTES_E_FEEDBACK.md.
5. Só depois teste Blue/Yellow e compatibilidade com os módulos irmãos. Desative o mod
   e recarregue a cópia se ocorrer regressão. Não publique como estável.

## Limitações importantes

A API documentada da branch dev pode diferir do Android 0.4.17; a presença do hook não
prova seu funcionamento no dispositivo. A tela SET, o retorno do menu de itens, a
montagem de equipes pela API 3, o fluxo Hall da Fama e o encaixe com outros mods precisam
de teste real. Se trainer.party não produzir exatamente a equipe solicitada, o rematch
comum é recusado em vez de tentar alterar flags ou tabelas nativas. Treinadores de história,
ginásios e NPCs especiais ainda não têm rematch manual. Não há garantia de que todos os
chefes ou classes do port estejam cobertos.

Special Split, Physical/Special Split completo, tipos Steel/Dark, auditoria/correção
Ghost vs Psychic e demais golpes, evento Mew/Professor e New Game+ permanecem backlog.
Não há menus ou eventos fictícios anunciados como se existissem.


## Alpha 3 — integração com DexNav

Com Exploration R27 ativa, abra DEXNAV > MOD SETTINGS > BATTLE EDITION. O submenu usa o mesmo modelo de regras existente (presets e opções CUSTOM). Não alteramos os parâmetros de combate desta versão. Veja CP_EDITION_INTEGRATION.txt.

## Alpha 3 Fix 1
Mantém a integração DexNav da Alpha 3 e restaura a consulta de disponibilidade de rematch da Alpha 2 Fix 1, sem alterar parâmetros de combate ou a rotina de diálogo. A consulta é somente leitura e funciona mesmo enquanto o START está aberto. Exploration R27 usa essa informação para o marcador amarelo vivo. 233 asserções Battle e 64 de integração de marcadores passaram em simulação; Android pendente.

## Alpha 3 Fix 2 — 30/12/2026
Corrige a abrangência de itens no Competitive: batalha contra treinador continua
restrita; batalha selvagem comum retorna à rotina nativa de uso de itens.
Balanced, Classic e Custom preservam as regras anteriores; integração DexNav,
rematches e contador da Liga não foram alterados. 290 asserções sintéticas
passaram; Android ainda não validado.


## Alpha 3 Fix 3 — cooldown de rematches

- REMATCH COOLDOWN em OPTIONS e DEXNAV > MOD SETTINGS > BATTLE EDITION:
  6 HOURS, 12 HOURS, 24 HOURS (padrão) e UNLIMITED; disponível em todos os presets.
- Cada treinador comum elegível recebe um intervalo independente, iniciado
  após a vitória na revanche (não na primeira batalha da campanha).
  Recusa, derrota e falha de construção não consomem oportunidade.
- Horário real do aparelho via os.time; o tempo decorre mesmo com o jogo
  fechado. Para persistir o registro, salve normalmente após vencer.
  Alterar o relógio do aparelho pode afetar a duração. A primeira
  revanche de um treinador sem registro anterior fica disponível.
- O horário da última vitória fica no namespace do próprio save.
  A opção UNLIMITED permite repetir sem espera; a última vitória ainda
  é registrada para quando escolher novamente um intervalo.
- A consulta read-only já utilizada pela Exploration R32/R33 aplica a
  mesma elegibilidade: amarelo vivo se disponível, branco se aguardando.
  Durante o intervalo, fala nativa do NPC. Não altera Liga, recompensas
  de história, rosters, preços ou regras de itens.
- Se relógio ou namespace de save não estiver acessível, a regra com
  intervalo não libera a revanche; UNLIMITED continua disponível.
- Validado em simulação: 234 novas asserções com relógio controlado e
  consulta dos marcadores reais da Exploration, 290 testes Battle
  anteriores e suites conjuntas. Android ainda precisa de teste.

## Alpha 4 — rematches únicos (Exploration R38)
- Mt. Moon: após 4 insígnias e escolha nativa do fóssil, desafio especial
  (Grimer 25, Voltorb 26, Koffing 27, Muk 30). Prêmio: o outro fóssil.
- Dojo: após a Liga e escolha nativa do Hitmon, desafio final (Primeape 55,
  Poliwrath 55, Machamp 58, Hitmonlee 57, Hitmonchan 57). Prêmio: o outro
  Hitmon no nível 30.
- Recusar/perder não consome o evento. Vitória desbloqueia a recompensa
  uma única vez. Bag/PC cheio conserva o direito ao prêmio; falar novamente
  apenas resgata o prêmio. As escolhas e flags nativas não são modificadas.
- Os demais treinadores mantêm o cooldown configurável de 24 horas por
  padrão. As regras de batalha atuais também valem nos desafios especiais.
- Marcador R via API de rematches existente. R38 reconhece a conclusão
  nativa dos dois eventos. Não depende de Items para os eventos.
- Estado persistente vinculado ao save nativo Gen1recomp; importação/exportação
  de save de cartucho não preserva flags de mods. Android ainda pendente.

Também compatível com Items Alpha 2 Fix 3, que acrescenta apenas o efeito
passivo de recompensa virtual do Game Corner ao Coin Case.
