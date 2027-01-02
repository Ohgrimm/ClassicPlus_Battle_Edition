# Classic Plus — Hotfix 5 (EN)

Experimental Android playtest pre-release. 35/35 synthetic suites passed; actual device behavior is not yet verified. Back up your save, replace Fix 4, and fully restart. Use Complete OR the standalone editions, never both. Existing mod IDs, item IDs and save preference namespaces are retained.

## Controls and fixes

- **MOVE7 (Exploration):** SELECT on the Summary moves page opens the current four moves, including types, damage categories, Power, Accuracy, current/max PP and effects. UP/DOWN selects the move, A opens the learnable moves catalogue, B returns.
- **Nickname (Exploration):** SELECT on a party member opens Status/DVs. SELECT there opens the name editor, A opens MOVE7. SELECT on the first Summary page also opens Status. Use D-pad and A to enter up to ten characters, START to save, B to cancel. Both custom entries were removed from the A-on-Pokémon submenu without removing native actions.
- **Bag (Items):** LEFT/RIGHT switches pockets; SELECT an item, UP/DOWN, then SELECT or A to swap physical positions. B cancels. Hold SELECT + LEFT/RIGHT to reorder the five pockets. Order persists per profile. START/Y displays item details. Start-menu ITEM + SELECT opens the separate Passives panel.
- **Advanced / spoilers:** DEXNAV > MOD SETTINGS > ADVANCED / SPOILER GUIDE. In Exploration's MAP SETTINGS screen enter UP UP DOWN DOWN SELECT. Repeat to lock. SELECT provides help; NO SPOILERS is in advanced settings.
- **Itemfinder:** manually activating it opens the Local Map and forces a visible grid while active without permanently changing the saved grid setting. With DexNav selected on Start, the Radar SELECT hint is top-centered.
- **Context shortcuts (Exploration):** DEXNAV > MOD SETTINGS > EXPLORATION > FIELD SHORTCUTS > REGISTERED ITEMS. OVERWORLD, CAVE, FOREST, SURF, WILD BATTLE, TRAINER BATTLE. Field combos use SELECT + D-pad/A/B or X/Y/L2/R2. INHERIT uses Overworld; NONE disables the combo. Priority Surf > Forest > Cave > Overworld. On supported battle decision menus START opens trainer shortcuts; wild START opens the DVs panel and SELECT switches to registered items. A opens the native Bag focused on the item and normal confirmation is required. Item eligibility is not bypassed. Gamepad mapping and battle hook availability depend on the installed Android port.
- **Battle:** Fix 4 balancing retained; exports active profile to the MOVE7 inspector.

<details>
<summary>Spoilers: party support abilities</summary>

Fixed slots **4, 5 and 6**; no overlap with lead slots or dynamic shorter-party indexing. Living Pokémon only; strongest same-family effect only. Different groups may coexist. Each has an independent Items toggle, enabled by default in Ohgrimm and Viola. Original disables interventions without removing Pokémon or items. The Status panel displays species ability and active/off/suppressed state.

| Pokémon | Ohgrimm | Viola |
| --- | --- | --- |
| Gastly / Haunter / Gengar | Repel / Super Repel / Max Repel: owned species weights ×0.50 / ×0.25 / ×0, unlimited steps, no consumption | ×0.80 / ×0.50 / ×0.25 |
| Abra / Kadabra / Alakazam | Prevent wild enemy escape moves and Safari flight; player can still escape | Same |
| Drowzee / Hypno | Normal wild foe starts asleep with a 3-turn engine counter | 2-turn counter |
| Chansey | Full party HP/status/PP after trainer victory | Living allies +25% max HP/status only |
| Meowth | 25% chance of one common consumable after successful normal battles or captures | 10% |
| Golduck | 25% failed bite recovery, Surf ×1.25 (total cap ×2), 25% aquatic treasure after successful Surf/fishing encounters | 15% failed bite recovery, Surf ×1.15 (cap ×2), 10% treasure |
| Ditto | Rarest naturally occurring species weight ×2 | ×1.5 |

Ghost family replicates the **CP item passive repel** (owned species weights), not vanilla's timed native Repel. Only the strongest repel effect applies, including Bag passives; Radar reflects the weights. Ditto never adds species to the local table; Rare Candy takes precedence. Sleep does not overwrite an existing status and excludes trainers, demos and Safari's special encounter rules. Meowth/Golduck: at most one reward per successful battle, aquatic Golduck has priority; no rewards for run, defeat, Safari or demos, respects Bag capacity, no unique items. Aquatic loot: Fresh Water, Potion, Antidote, Great Ball or Super Potion. Full Bag prevents the reward. Duplicates never multiply their own ability. Golduck combines the failed-bite recovery probability with the best active rod in a single roll; guaranteed bites remain guaranteed.

</details>
