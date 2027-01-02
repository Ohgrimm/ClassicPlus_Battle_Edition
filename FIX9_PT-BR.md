# Classic Plus — Fix 9 (publicação em main)

A Fix 9 integra as versões Nightly aprovadas pelo autor e mantém o save e a campanha existentes. Os testes desta build são sintéticos; a validação da nova build no Android permanece pendente.

## Golpes de campo
Em DexNav > Config. do Mod > Exploração > Atalhos de Campo, configure DIG e TELEPORT separadamente:
- CLASSIC: exige golpe aprendido.
- EXIGE TM (padrão): admite membro compatível e TM real na Bag ou no PC sem ensinar.
- LIVRE: admite membro compatível sem TM. Golpes aprendidos continuam válidos em todos os modos.

Os dois golpes podem ser registrados diretamente em atalhos contextuais de campo (nunca em batalha), acessados no menu HMs e, quando utilizáveis, pelo submenu da Party. Não gastam TM, PP ou slot de golpe. Usam a animação/warp nativo e exigem ponto de retorno válido, preservando as regras de mapa da edição, com proteção da Liga, Safari e ações em andamento.

## Controles
- L2 afasta e R2 aproxima a visão local. Pressionar ativa modo manual e tamanho fixo, inclusive no preview Local do START quando disponível. Com a configuração de zoom ligada, ela tem prioridade sobre atalhos registrados nos gatilhos; desligue para usá-los como atalhos.
- SELECT + L1/R1 alterna Classic/Dragon. As ações padrão de mudança de velocidade nos ombros/gatilhos não podem mais ser disparadas por acidente; ajuste a velocidade pelo menu nativo. Remapeamentos que não são de velocidade continuam disponíveis.
- ITEMFINDER: use o item na Bag ou pelo atalho registrado, para ciclar VISÍVEL > OCULTO > DESLIGADO. O modo automático dos primeiros seis slots foi desativado, inclusive nas configurações antigas. Na migração para Fix 9 os indicadores de ativação são desligados uma vez; os demais ajustes e itens são preservados.

## Configurações
O código ↑ ↑ ↓ ↓ SELECT agora é executado diretamente em DexNav > Config. do Mod. Abra Avançado / Spoilers para menus completos de Exploração, Items, Battle e Nuzlocke, além de ferramentas de desenvolvimento e checklist. As páginas normais permanecem compactas. Bloquear novamente não altera as escolhas já feitas. Aplique New Game Plus somente após backup. Em standalone, apenas as edições instaladas aparecem.
Os atalhos básicos, organização da Bag, presets de dificuldade, perfil do jogador e ajuda continuam acessíveis. A Fix 8 Preview 2 (painel SELECT com atributos, DVs, Stat EXP, MOVE7 e renomear) continua integrada.

## Distribuição
Complete e Exploration incluem as novas funções. Items fornece a política de fuga já existente pela ponte entre módulos; demais dados e regras de itens não mudam. Battle mantém o runtime Fix 7 Preview 1, agora promovido para main junto com a documentação de compatibilidade. Não carregue Complete ao mesmo tempo que edições standalone.

760 execuções de asserções sintéticas aprovadas (423 verificações distintas, executadas em variantes), incluindo 87 verificações do painel SELECT por variante e testes antigos de Bag, NG+, Nuzlocke e Battle. Não representa teste real de controle Bluetooth ou Android. A antiga falha de fixture Battle preexistente permanece fora da contagem.
