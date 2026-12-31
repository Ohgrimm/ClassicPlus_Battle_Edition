# Classic Plus — Battle Edition | Roadmap

**Revision 0.2 — 2026-12-22.** Consolidated from the R19 project-continuity discussion and the initial Battle Edition roadmap. This is a design backlog, not an implementation or release announcement.

## Mission

Create an independent, balanced combat-enhancement module for Gen1Recomp, preserving the identity and baseline progression of the first generation. Difficulty should reward strategy, team building and progression rather than excessive grinding or inflated statistics. Prioritize Gen 1; no Gen 2 work until Gen 1 is tested and approved.

## Current status

- [x] Public repository with initial documentation.
- [x] Consolidated scope and issue-based work breakdown.
- [ ] Validate the actual port version, supported game IDs and mod API.
- [ ] Implement and test the first read-only diagnostic module.
- [ ] Obtain device-test approval before publishing playable builds.

No Battle Edition gameplay features or builds are currently implemented in this repository.

## Milestones and order

| Phase | Work package | Status |
| --- | --- | --- |
| P0 | [Technical baseline and read-only battle observer](https://github.com/Ohgrimm/ClassicPlus_Battle_Edition/issues/2) | **Next** |
| P1 | [Battle mechanics audit and optional fixes](https://github.com/Ohgrimm/ClassicPlus_Battle_Edition/issues/3) | Planned |
| P2 | [Balanced progression, stats and move pools](https://github.com/Ohgrimm/ClassicPlus_Battle_Edition/issues/4) | Planned |
| P3 | [Trainer teams, AI and rematches](https://github.com/Ohgrimm/ClassicPlus_Battle_Edition/issues/5) | Planned |
| P4 | [League progression and persistent full-victory counter](https://github.com/Ohgrimm/ClassicPlus_Battle_Edition/issues/6) | Planned |
| P5 | [Advanced ruleset feasibility: splits and Steel/Dark](https://github.com/Ohgrimm/ClassicPlus_Battle_Edition/issues/7) | Research starts in P0; implementation conditional |
| P6 | [Integrated endgame events and New Game+](https://github.com/Ohgrimm/ClassicPlus_Battle_Edition/issues/8) | Design backlog |

The phase sequence is the proposed delivery order, not a fixed dependency chain: investigate the feasibility of splits, new types and full-League victory detection during P0. Revisit the sequence before final stat/team tuning if changes to core battle mechanics are feasible.

## P0 — first development milestone

**Recommended working version:** 0.1.0-alpha.1 (diagnostic, not yet created).

1. Establish a minimal independent Gen1Recomp module and record actual supported port/API versions and game identifiers. Target Red/Blue/Yellow per R19; confirm other regional variants against the manifest, never assume equivalence.
2. Prove safe observation of battle start/end, type of battle, trainer identifier, outcome, level, HP, moves, DVs and Stat Experience where the API exposes them. Investigate data access and event limitations. No fabricated values.
3. Investigate hooks and data structures needed for move/type corrections, team overrides, AI, rematches, Special Split, Physical/Special Split, expanded types and reliable complete-League victory counting.
4. Check isolated operation with no other edition installed, plus optional co-existence with Exploration and Items when their builds are available.
5. On Android, test a wild and trainer battle, victory, defeat, reset, save/reload, unload/disable and different supported game variants. Record verified output and limitations.

**Acceptance:** no balance or other gameplay changes, no mutation of original save/campaign state, no changes to inventories, encounters or teams. Only proceed to the first isolated gameplay change after diagnostic findings and real-device testing.

## P1 — mechanics and corrections

- Reproduce and classify reported move bugs, accuracy/power inconsistencies and type interactions (including Ghost/Psychic), verifying whether the port already corrects them.
- Separate actual bug fixes from intended changes in balance. Test each independently and document defaults.
- Keep the original rule behavior when optional changes are disabled where feasible; verify damage/status/critical/accuracy cases.
- Capture-ball effectiveness concerns (e.g. Great/Ultra/Safari Ball) are a cross-edition audit: capture and item behavior must not be silently redefined by Battle.

## P2 — balance and progression

- Define a balanced baseline and fair level curve; no artificial grind. Benchmark appropriate stats/HP around levels 15, 30, 50 and 100.
- Review base stats, actual stats, level, DVs (0–15, HP derivation) and Stat Experience (native range and formulas to validate). Preserve meaningful progression; propose rules for trainers and training.
- Review move power, accuracy, move pools, level-up learnsets and TM/HM compatibility where supported. Treat each change as a deliberate design decision, not an inherited assumption.
- Difficulty presets and any numeric overrides must be reviewed before implementation. Consider harder settings later rather than forcing them.
- Moveset management UI belongs to Exploration; machine consumption and training items belong to Items. Battle owns combat rules and balance.

## P3 — trainers and rematches

- Trainer identifiers, team composition, levels, moves, DVs, Stat Experience and strategic coherence.
- AI improvements only if the actual mod API permits them.
- Optional rematches with meaningful progression. Define unlock criteria, rewards and re-challenge policy; avoid endlessly inflating levels.
- Optional read-only rematch state for Exploration map markers; no mandatory dependency.
- Preserve ordinary campaign compatibility and validate repeat/loss/reset behavior.

## P4 — League and post-game challenges

- Progressively stronger League rematches and coherent competitive teams. High levels should remain an achievement.
- Reliable per-save **complete** League victory counter, not individual battles, with clear eligibility semantics and deduplication after reset/reload.
- Decide whether the first League counts and whether different difficulty profiles affect eligibility. Validate interrupted runs, victories, losses and repeated events.
- Optional versioned read-only interface for Items (eligible wins linked to proposed Master Ball purchase rights; proposed price 100,000, subject to money cap and redemption rules) and Exploration (event requirements). Items must track redeemed credits separately to avoid duplication; proposed accumulation pending approval.
- No hard dependence between mods; no automatic alteration of the original save.

## P5 — advanced mechanics (high-priority research, conditional implementation)

- **Special Split:** separate offensive/defensive Special attributes; verify representation, formulas, UI and save compatibility.
- **Physical/Special Split:** categorize moves individually rather than solely by type; validate damage and AI.
- **Steel and Dark:** evaluate expanding type representation and changing effectiveness, assignments and data structures.
- Maintain an explicit fallback if a change cannot be implemented safely. Investigate in P0 and determine target ruleset before final balance. Do not presume the original Gen 1 game contains these systems; no ability system is assumed.

## P6 — integrated late-game design

All items below are proposals, not implemented features:

- Define whether completing the 150 species means caught/owned as registered in the Dex; validate actual event flags.
- Proposed milestone: collection of 150 species and **10 eligible complete League wins** unlock an original narrative route to Mew; previous discussion suggested a clue involving the third starter ball disappearing/retrieval. Determine actual feasibility, eligibility and variant-specific implementation. No glitches as mandatory conditions.
- After registering 151, proposed surprise professor challenge: six opponents at Lv.100, coherent moves and DVs, themed around the unchosen starter with three variants where applicable. Yellow must have its own rules; do not assume the same starting choices.
- Optional Hard Mode, further post-game challenges and Nuzlocke rules are future design options.
- New Game+ only within the same generation and only after save format/integrity investigation. Create a separate new save and preserve the original. Decide whether/how to transfer Dex collection, Party/Box, DVs, levels, stats, moves, items, money and OT/IDs; reset history/badge/flags safely. No automatic cross-version import or Gen 2 port before validation.

## Module boundaries

| Owner | Responsibilities |
| --- | --- |
| Battle | Mechanics, difficulty, trainer rules, rematches, full League victory counter and optional event eligibility interface |
| Exploration | Navigation, encounters and discovery, visual inspection and moveset management UI, optional event/rematch display |
| Items | Item rules, prices, shops, inventory, machine consumption, training-item policy and redemption of purchase credits |

Standalone operation is required. Optional integration must be versioned, documented and have a predictable fallback when a companion mod is absent.

## Work policy and release gates

- Main is the reviewed project baseline; use isolated development branches for risky changes.
- Preserve backups and original saves; no ROMs, original assets, personal files or save distribution.
- Record actual observed results by game version, port version, mod version, device, action and expected/actual behavior. Do not treat static validation as Android playtesting.
- Keep experimental builds private until explicit real-device test approval, despite the public documentation repository. Record all verified changes in CHANGELOG.md, and document known limitations.
- Validate all supported Gen 1 variants and independent as well as combined editions where applicable before a stable release.

## Decisions still open

- Target API/port versions and exact supported variant IDs.
- Exact difficulty settings and numeric balance values.
- Feasibility and sequencing of splits and Steel/Dark.
- Rematch unlocks, frequency and rewards; full-League eligibility and first-win policy.
- Dex definition, count persistence, Mew/professor event availability/variant differences, Master Ball purchasing and redemption policy, New Game+ carryover.
- License for original mod code and release version naming.

## Português — resumo

Começar pela validação técnica em modo somente leitura, sem alterar a campanha, atributos, saves, itens, níveis ou equipes. Depois, corrigir mecânicas, definir o balanceamento, aplicar rematches e planejar pós-jogo. Pesquisar os splits e tipos novos desde o início porque podem exigir mudanças estruturais. O contador de vitórias completas da Liga e interfaces opcionais são peças fundamentais para a integração futura. Nenhuma funcionalidade descrita como proposta está implementada.

