# Phase 7: menu, UI, two weapons, acts (design)
**Status:** approved (user's Phase 7 brief).
**Scaling:** keep `canvas_items` + `expand`. Camera limits plus a tiled rock backdrop and dark clear colour, so no grey at any aspect.
**UI:** one project theme (`assets/ui/dungeon_theme.tres`): obsidian/slate, muted gold border. `scripts/ui.gd` builds popups; every popup label and button autowraps.
**Weapons:** 2 slots (Crossbow, Handaxe). Q / right-click swap, 1/2 pick, R reload, E interact only. Club moves to the reward pool so bludgeoning stays in the game.
**HUD:** top-left act/room, HP bar, gold, charm chips; bottom-left weapon widget, hidden on map and menu. Tab / I pauses with full weapons and charms, Resume, Main Menu.
**Menu:** `scenes/main_menu.tscn` is the main scene: PLAY, CONTROLS, QUIT. Game over: Retry, Main Menu.
**Acts:** boss clear offers "Descend" (+2 HP, keep gear and gold), new theme and map. Enemy HP x1.45, boss HP x1.6 per act (compounding); fight and chest gold +25% of base per act. Shop prices and the gambler are unchanged. Act 3 clear is "Victory" with an endless option.

## Follow-ups after playtesting
These replace the enemy counts in the Phase 6A spec (6A.1 to 6A.3).
- **Counts:** an act's first fight has act + 1 enemies; each later one has 1.5x the previous, rounded up, uncapped.
- **Waves:** groups of at most 8, one every 15 s whether or not the last is dead, with an on-screen countdown.
- **Room mixes:** ranged-only rooms need 4 enemies or fewer; elite rooms are one ogre plus goblins.
- **Shop:** buying an equipped weapon upgrades it (+2 damage, full charges).
- **Shrine:** drawn altar sprite.
