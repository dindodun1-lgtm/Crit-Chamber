# Phase 5 Implementation Plan
> Execute with superpowers:executing-plans (inline, this session).

**Goal:** branching run map, node effects, gold, deeper pools, weapon art, SFX. **Spec:** ../specs/2026-12-25-phase-5-run-map-design.md
**Constraints:** GDScript; preload new scripts (no class_name); Charm -> Resist -> Vuln and 3-slot uniqueness unchanged; 3x nearest art.
**Review focus:** dead-end or unreachable nodes; overlay clicks firing weapons; Space pressing a focused button; restart resetting gold/map/upgrades; negative gold; hitstop left on across screens.
**Each step:** run, check editor log, exercise it in play, commit `Phase 5.N: ...`, push origin/main.

- [x] 1. `run_map.gd` (generate) and `map_screen.gd` (pick a node); main.gd routes by node type; Shop/Event/Rest pass through until step 2.
- [x] 2. `node_screens.gd`: Shop, Event, Rest; Act Cleared after Boss.
- [x] 3. Gold in main.gd, HUD next to Room; wire into fights, shop, events. (Shop prices show but buying waits for this step.)
- [x] 4. `content_pool.gd`: 4 weapons, 6 charms.
- [x] 5. `weapon_card.gd` sprite name; `player.gd` swaps the pivot sprite.
- [x] 6. `sfx.gd` autoload, placeholder .wav files, hooks.
