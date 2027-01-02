# Classic Plus — Fix 7 Preview 1 (experimental)

**Not stable. Back up the native save first.** Install Complete or standalone modules, not both. Fix 6 remains available; Items stays at Fix 5. The previous 35/35 synthetic suites are historical, not a full Fix 7 rerun.

## Nuzlocke (Battle + Exploration or Complete)
DEXNAV > MOD SETTINGS > NUZLOCKE. OFF by default; CLASSIC, HARDCORE and CUSTOM. Each rule is individually configurable: first eligible encounter per native map ID, faint memorial, nicknames, evolutionary-family Dupes Clause, manually adjustable level cap 5–100, Shiny Clause, no battle items, identified legendaries, team wipe and rule lock. NUZLOCKE (NEW GAME) in the mod manager seeds a fresh save before DexNav.
- Fleeing or defeating the eligible wild encounter consumes its opportunity. Illegal ball uses are blocked on the documented native item.use path; the area banner and menu show OPEN/USED/CAUGHT.
- Nicknames and level caps are audited on battle participation, not forced by altering XP or names. The memorial never deletes creatures or changes HP. Revive is blocked when the target is identified; reuse of a known fallen member invalidates the run. Durable recognition requires a native stable UID, without guessing from species or DVs. Wipe marks FAILED without erasing the campaign.
- Ordinary wild/trainer battles only. Safari, link, demos, gifts, trades, field faints and capture paths outside item.use are not guaranteed. Not an anti-cheat system. OFF adds no restrictions. The optional lock changes challenge settings only, not the native save. Use a separate campaign to restart and avoid checkpoint/save-state use for a strict challenge.

## Player (Exploration / Complete)
DEXNAV > MOD SETTINGS > PLAYER PROFILE. MALE/FEMALE. Suggested names: OHGRIMM, ARTHUR, RED; VIOLA, GREEN, LUNA, IRIS. KEEP NAME preserves the native custom name. APPLY NAME + confirmation is the only rename action (7 letters max). NEW GAME AVATAR and NEW GAME NAME SUGGESTION in the mod manager seed new saves; the native naming screen is unchanged.
- Original female walking/cycling/surfing sprite sheets, 16×96, six poses each, registered with the host. No official Green assets or game files are bundled. Android rendering is unverified; select MALE to recover. PLAYER ART reports asset registration, not proven on-device rendering. Native introduction, battle sprite and Trainer Card art are not separately replaced yet.
- No third-party avatar pack is redistributed.

## New Game Plus (Exploration / Complete)
DEXNAV > MOD SETTINGS > NEW GAME PLUS. Standard after League victory; Developer access before that when advanced settings are unlocked (Exploration: UP UP DOWN DOWN SELECT).
Select money, Game Corner coins, map settings and player profile (defaults: settings/profile only). PREPARE NEW GAME requires explicit confirmation of an external save backup; the mod cannot verify that backup. Return to title, choose the native NEW GAME without closing the app. Preparation is one-shot and in-memory; CANCEL PREPARATION cancels it, restarting clears it.
Does not start, write or delete an existing save. The next normal save may overwrite the previous campaign. No party/PC, story items, badges, HMs, flags or challenge history carry over. Unavailable when the host lacks save.new_game.

## Validation
112 new checks passed across three synthetic suites: 81 controllers/player/NG+, 18 DexNav UI, 13 actual Battle entrypoint checks including No Badge Boost. All three Lua runtimes pass syntax checks. The branch's older test_battle.lua fails with expected=10 got=15 on both Fix 6 and this preview; it is not counted as passing. No Android campaign or rendering validation performed.
