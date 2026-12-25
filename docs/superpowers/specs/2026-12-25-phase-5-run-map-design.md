# Phase 5: run map, gold, pools, weapon art, SFX (design)
**Status:** approved (Cursed Chest changed to an enemy ambush).
**Intent:** a run with route choices (Slay the Spire) and something to spend on, without changing combat rules.
**Approaches:** (a) new preloaded scripts for map data and node screens, UI built in code; main.gd only routes: chosen; (b) everything in main.gd/main.tscn: fewer files, but main.gd roughly doubles.
**Map:** 7 columns, one act. Column 1: Fights. Columns 2-5: 2-3 nodes of Fight/Shop/Event/Rest, at least one Shop on the map. Column 6: Rest. Column 7: Boss. Forward links between neighbouring columns only, no crossing, every node reachable. HUD "Room" = column; enemy count scales with it as now.
**Gold:** starts 0; Fight +20 to +30; none for Boss. Shop: 2 weapons at 50, 1 charm at 75, Leave. Weapons use the existing slot-replace step; no charm sale at 5 charms.
**Events** (one at random, can always Leave; event HP costs never go below 1):
- Cursed Chest: 60% +40 gold, 40% an enemy bursts out (kill it, back to the map, no gold or reward).
- Blood Altar: -3 HP, gain a random unowned Charm.
- Gambler: pay 20 gold, 50% win 50.
**Rest:** heal 3, or give one slot's weapon +2 base damage (stacks; lost if the weapon is replaced).
**Boss:** same boss fight, then "Act Cleared"; Enter/click starts a new run.
**Pools:** 4 weapons, the only unused types: Thunder, Poison, Psychic, Force (all 13 then covered). 6 charms using the existing 5 effects with new values; DamageCalc unchanged.
**Weapon art:** all 13 weapons get a weapon_ sprite on the aim pivot, swapping with the active slot.
**SFX:** generated placeholder .wav files in assets/sfx/, played through an `Sfx` autoload (shot, hit, enemy_death, reload, reward_pick, player_hurt).
