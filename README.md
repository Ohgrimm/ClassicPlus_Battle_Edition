# Classic Plus — Battle Edition

**Nightly / experimental prerelease — v0.1.0-alpha.13-fix.2**

[Download Android mod ZIP](dist/ClassicPlus_Battle_Edition_v0.1.0-alpha.13-fix.2.zip) · [Nightly notes](NIGHTLY.md)

Android validation pending; 28 adapted synthetic test suites passed on combined project. Backup save. Install Complete OR individual modules, never both. No base ROM included. 

---

## Prior documentation (historical)

# Classic Plus — Battle Edition

**Alpha 4 · v0.1.0-alpha.4 · Public testing preview / Versão de testes**

Independent, optional Classic Plus add-on for Gen1recomp (native API 3), targeting
American Red, Blue and Yellow. Interface reference: v0.4.17. Actual Android
validation of this exact build is still pending.

## Download

[Download the installable ZIP](dist/ClassicPlus_Battle_Edition_v0.1.0-alpha.4.zip) · [Releases](https://github.com/Ohgrimm/ClassicPlus_Battle_Edition/releases) · [SHA-256](dist/SHA256SUMS.txt)

Import the named release ZIP, **not** GitHub's automatic source-code archive.
See [installation](INSTALLATION.md) and [changelog](CHANGELOG.md).

## Included features

- Classic, Balanced, Competitive (default) and Custom battle presets. Badge boosts, item restrictions, SET rules, enemy training values, trainers and AI options.
- Competitive restricts Bag items against trainers but preserves ordinary wild battles; Balanced permits HP and status recovery, not X items.
- Eligible defeated ordinary trainers can be rematched with a configurable real-time cooldown of 6, 12, 24 hours (default) or unlimited. Availability is exported for Exploration map markers.
- League progression and per-save verified victory counter, used by the compatible Items Rocket merchant.
- One-time Mt. Moon scientist rematch after four badges and the native fossil choice (reward: other fossil); one-time Dojo master rematch after League and native Hitmon choice (reward: other Hitmon). Loss/cancel does not consume the event; unsuccessful reward placement remains claimable.
- Optional DexNav settings integration with Exploration Edition.

## Compatibility and testing

The compatible independent trio is **Exploration R38 + Items Alpha 2 Fix 4 +
Battle Alpha 4** (each optional for its own scope). Their runtime sources and
manifests are byte-for-byte the same as those bundled in Complete Beta 1.
Never enable Complete alongside any standalone editions or older CP01/CP02.
Keep the existing mod ID `classic_plus_battle` when replacing an older revision.

18,610 synthetic assertions passed across the three standalone editions,
including cross-edition integration. The full Complete suites add 5,347
assertions (23,957 total). See [test results](docs/TEST_RESULTS.txt).
These are simulated API and behavior checks, not actual Android gameplay.

On-device battle hooks, team construction, timers, Hall of Fame sequence and both one-time rewards require Android validation. Full Special split, physical/special split, new types and New Game+ remain future work, not included.

## Português (Brasil)

**Versão independente atual: Alpha 4**. Importável separadamente, compatível
com as outras duas edições na combinação indicada acima. Faça backup dos
saves, desative versões antigas e não ative junto da Complete.

- Presets Classic, Balanced, Competitive (padrão) e Custom: insígnias, itens, SET, atributos e IA.
- Competitive bloqueia Bag em lutas contra treinadores, preservando selvagens; Balanced permite cura de HP e status.
- Rematches comuns com intervalo real configurável (6, 12, 24 horas por padrão ou ilimitado) e marcador R integrado à Exploration.
- Progressão da Liga e contador persistente de vitórias verificadas para integração com o vendedor Rocket da Items.
- Rematch único do cientista de Mt. Moon após quatro insígnias e escolha do fóssil; rematch único do Dojo pós-Liga para o Hitmon restante. Recompensa pendente se não houver espaço; perder ou recusar não consome o desafio.
- Configurações adicionais no DexNav com Exploration.

18.610 verificações sintéticas nas três edições separadas; 23.957 incluindo a
Complete. Testes reais em Android ainda pendentes. Em caso de problema, abra uma
[Issue](https://github.com/Ohgrimm/ClassicPlus_Battle_Edition/issues) com versão, jogo, aparelho, módulos ativos, passos para
reproduzir e comportamento observado. Não envie ROMs ou dados privados.

## Other editions

- [Exploration Edition](https://github.com/Ohgrimm/ClassicPlus_Exploration_Edition)
- [Items Edition](https://github.com/Ohgrimm/ClassicPlus_Items_Edition)
- [Complete Edition](https://github.com/Ohgrimm/ClassicPlus_Complete_Edition)

## License / Licença

[Classic Plus Personal Use and Distribution License v1.0](LICENSE).
Free for personal non-commercial use, with private modifications and sharing of
official links permitted. New public redistribution and commercialization need
permission, subject to prior grants and third-party rights. Earlier Exploration
v1.0.2 GPL-3.0-only grants remain unaffected. See [NOTICE](NOTICE.md).
This source-available license is not open source in the OSI sense.

Maintained by [Ohgrimm](https://github.com/Ohgrimm) with AI-assisted development.
Independent fan project, no ROM or original game assets included.
