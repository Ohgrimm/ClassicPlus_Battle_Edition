# Classic Plus — Viola profile (experimental)

[Português do Brasil](VIOLA_BALANCE_PT-BR.md) · [Fix 5 support abilities](HOTFIX5_EN.md)

All profile selection is in the mod manager settings. Restart the game fully
after switching. Each edition independently offers ORIGINAL, OHGRIMM (default)
and VIOLA. This is a nightly candidate, not a stable release. If an edition is
ORIGINAL, other active CP editions can still affect gameplay in their own scope.
The save-related progression and flags are shared; the selectable preferences
are isolated by profile. Original disables the selected edition, except Items'
compatibility registrations for custom item IDs and optional conversion.
Do not switch profiles mid-battle or mid-script. Make a backup. Original mode
on an existing modded save cannot undo already acquired items or map events.

## Viola philosophy

Make mundane travel and inventory management convenient, but preserve the value
of a capture, an evolution, a good move, an economy and the next Pokémon Center.

### Items and passive mechanics (spoilers)

Only the strongest eligible item within each family counts; no duplicate stack
boosts. The five physical pockets are separate from the PASSIVES inspection
screen (Start menu, highlight ITEM, SELECT). Normal Bag LEFT/RIGHT switches
only the five real pockets. SELECT swaps slots within the pocket; START or Y
shows the selected item's description. A/SELECT in Passives explains the item.
Items marked non-stackable, non-sellable and non-tossable enter Key Items when
recognized; machines and balls keep their own pockets.

| Effect | Ohgrimm | Viola |
|---|---:|---:|
| Ball factor: Poké/Great/Ultra/Safari/Master | 10/20/30/40/50% | 5/10/15/20/25% |
| Rod: Old/Good/Super, recovery of failed bite | 33/66/100% | 15/30/50% |
| Doll catch factor | 2x | 1.20x |
| Doll and ball bonus combined | existing CP behavior | strongest only |
| Coin Case payout | 10x | 2x |
| Full-HP Safari Ball bonus | 3x | 1.75x |
| Stone matching encounter weight | 3x | 1.6x |
| Rare Candy | swap rare/common weight | 2x rarest weight |
| Repels, owned species weight | 50/25/0% | 80/50/25% |
| Active normal Bottle Cap wild DV improvement | guaranteed for eligible encounters | 20% chance |
| Active Gold Bottle Cap wild perfect DVs | guaranteed for eligible encounters | 25% chance |
| EXP.ALL | full base each + optional 1.5x | 75% base per living member, solo full; optional 1.25x |
| Lucky Egg (if available) | 1.5x | 1.25x |
| Chansey | 100% HP/PP/status after trainer win | +25% max HP and cure status for living teammates only; no PP or revive |
| Escape Rope flee prevention | ON | OFF default (reusable field exit remains) |
| Running | Auto 1.5x template | hold B 1.5x |
| Bicycle / Surf | 1.5x / 1.5x | 1.5x / 1x |

Chansey must be conscious in party slots 4–6 (Fix 5 onward). No healing on wild victories or
captures. Poké Flute auto wake and Repel auto-reuse retained. Bottle Cap and Gold
direct use still maximize one/all DVs. Trade evolutions via Link Cord remain.

### Reward philosophy

220 decisions listed in ClassicPlus_Viola_Questionario_Itens.txt. Existing
collection flags, locations and source identities retained. The runtime skips
ambiguous or inaccessible points. Never respawn already collected items.
Game Corner: 650 total hidden coins; actual live positions and cap respected.
Master Ball at Silph: one. Route 24: one Nugget. Starting PC: three Potions.
The Route 1 gift is two Potions, not early Bottle Caps. Golden Cap remains a
single fishing reward and a rare postgame cache in each version. No new
unverified points. Japanese variants not officially validated.

### Prices (in-game currency) and healing
| Item | Viola price field | Effect |
|---|---:|---:|
| Poké / Great / Ultra / Safari Ball | 200 / 600 / 1200 / 2000 | respective native ball behavior |
| Potion / Super / Hyper Potion | 300 / 750 / 1500 | 30 / 65 / 150 HP |
| Fresh Water / Soda Pop / Lemonade | 450 / 750 / 1100 | 40 / 70 / 100 HP |
| Max Potion / Full Restore | 2500 / 3500 | full HP / full HP + status |
| Revive / Max Revive | 1500 / 4000 | native |
| Antidote / Burn / Ice / Awakening / Paralyze | 150/250/250/250/200 | native |
| Full Heal | 800 | status |
| Ether / Max Ether / Elixer / Max Elixer | 1500 / 3500 / 4500 / 9000 | native PP |
| Vitamins / PP Up | 5000 / 10000 | native |
| Rare Candy | 12000 | mainly finds and Game Corner, not normal mart stock |
| Evolution stones / Moon Stone | 2500 / 5000 | Moon Stone is kept scarce rather than ordinary mart stock |
| Link Cord / Bottle Cap / Gold Bottle Cap | 3500 / 12000 / 75000 | gold is not normal mart stock |
| Repel / Super / Max | 200 / 450 / 750 | 85/170/255 steps |
| Nugget | 10000 | sale price determined by native sell formula, no passive |

### Market stock (maximum 10 per counter)
- Viridian: Poké Ball, Potion, Antidote, Paralyze Heal, Repel.
- Pewter: Viridian selection plus Awakening.
- Cerulean: Poké/Great Ball, Potion/Super Potion, Antidote, Awakening, Paralyze Heal, Repel.
- Vermilion: Poké/Great Ball, Super Potion, Revive, Antidote, Burn Heal, Awakening, Super Repel.
- Lavender: Great Ball, Super/Hyper Potion, Revive, Awakening, Full Heal, Super Repel.
- Fuchsia: Great/Ultra Ball, Hyper Potion, Revive, Full Heal, Super/Max Repel.
- Saffron: Ultra Ball, Hyper/Max Potion, Revive, Full Heal, Super/Max Repel.
- Cinnabar: Ultra Ball, Hyper/Max Potion, Full Restore, Revive, Full Heal, Max Repel.
- Indigo: Ultra Ball, Full Restore, Max Potion, Revive, Max Revive, Full Heal, Max Ether, Max Elixer, Max Repel, Bottle Cap.
- Celadon 2F general: Poké/Great Ball, Super/Hyper Potion, Revive, Full Heal, Super Repel.
- Celadon 4F: four basic evolution stones and Link Cord.
- Celadon 5F vitamins: five vitamins and PP Up. Other CP TM and X-item counters retained.
- Game Corner prizes: Pokémon prices approximately 20% higher, capped to 9999 coins. Item costs Moon Stone 500, Link Cord 750, Safari Ball 300, Bottle Cap 1500, Rare Candy 2500, fossils 4000 each, Old Amber 6000, Gold Bottle Cap 9000.

### Battle
Custom preset: half badge boost, only HP/status healing items allowed, SET,
progressive enemy stats and AI, finite enemy PP, 24h rematch. The separate No Badge Boost preset uses Balanced rules with badge stat bonuses disabled. Keep existing
type-chart corrections. CP move values except these Viola adjustments:
Cut 60, Night Shade 65, Dragon Rage 60, Sonic Boom 50, Seismic Toss 65,
Psywave 60, Sand Attack 20, Lick 25, Leech Life 35, Absorb 30, Mega Drain 50,
Twineedle 30 per hit, Wrap/Bind/Fire Spin/Clamp 20, Razor Wind 75. Trap residual
retains the 1/8 mechanic and target can act. Trap catch factor 1.25x and poison
1.15x; strongest only in Viola. Flash uses one accuracy stage down, no evasion.
No new move IDs, type IDs, species IDs or Special split.

### Exploration
Viola's compact rectangular Local Map uses about 25% scale setting,
bottom-left, slight rounded corners, 85% opacity with a restrained purple
menu/trail palette. World Map available on demand (no second map crowding
the overworld by default). Area banner ON; fog alpha 90, reveal radius 3,
no auto-completion. Hidden item and gift/trade marker defaults OFF.
Radar available in Start, not continuously on the overworld; 30% scale,
85% opacity, bottom-right. First conscious lead affinity, rather than
multiple multiplicative leaders. Existing world content, field moves,
NPC rewards, trades and unlocks otherwise retained except stated prices.
Physical screen layout, visibility and all native map matches need Android testing.

### Original conversion (optional, permanent)
The loader retains inert definitions for three custom item IDs. It does not
automatically delete anything. For a one-way compensatory conversion, choose
Items ORIGINAL, then set CONVERT CP ITEMS (PERMANENT) to CONVERT and fully
restart. Leave KEEP to preserve them for later CP use.
- Link Cord -> 2 Rare Candy per unit.
- Bottle Cap -> 1 PP Up per unit.
- Gold Bottle Cap -> 5 Rare Candy per unit.

Conversion applies to Bag and PC independently, attempts to add compensation
before removing the source, and skips when storage lacks space. No exact vanilla
equivalent exists. It does not reverse completed events, player-stat changes or
items already used. Back up the save; a separate clean save is recommended
for strictly original gameplay. Native Bag size may be smaller than CP's;
existing over-cap inventories have not been tested on device.

