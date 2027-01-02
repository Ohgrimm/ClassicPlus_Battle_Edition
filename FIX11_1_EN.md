# Classic Plus — Battle | 0.1.0-alpha.13-fix.7-preview.1-fix.11-compat

Fix 11 compatibility repack of Battle Fix 7 Preview 1. Gameplay logic unchanged; only the version label and documentation changed. Compatible target: Items 11.1 and Exploration 11.1. No new battle mechanic.

**Validation:** 361 passing synthetic assertions; Lua syntax and ZIP integrity checked. Historical fixture failures also reproduce on the unchanged predecessor: test_battle.lua: expected 10 got 16; test_rematch_cooldown.lua: expected 10 got 15. Android testing pending. Back up a save that still has the custom items; items already deleted by save validation cannot be automatically reconstructed. Install only Complete OR the standalone editions.
