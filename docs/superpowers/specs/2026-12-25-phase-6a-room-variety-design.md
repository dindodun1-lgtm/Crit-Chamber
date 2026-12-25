# Phase 6A: room variety (design)
**Status:** approved.
**Intent:** rooms that look and play differently, like Hades' floors: one major theme per act, several room designs inside it.
**Approaches (enemy movement):** (a) `AStarGrid2D`, used only when the straight line is blocked: chosen; (b) sliding round corners: less code, sticks on long walls; (c) NavigationRegion2D: too much setup for static rooms.
**6A.1 layouts:** 10 static designs, two each of open, pillars, central obstacle, split with corridor, cramped. A fight never repeats the previous kind. Columns 1-2 use open or pillars. Boss, ambush and non-fight rooms stay open.
**Solids:** block movement, player bolts, melee and enemy bolts, outer walls included. Anything added later that is not solid (water, waterfall) does not block.
**Enemies:** chasers path round solids; shooters path until they have line of sight, then behave as before.
**Spawns:** player at the layout's spawn point; enemies on open floor over 300px away.
**No trapping:** rooms have no exit (they end on the last kill), so a test checks that all open floor is reachable from the spawn and no gap is under 96px.
**6A.2 themes:** one table (`room_themes.gd`): stone, mossy, cracked, blood. The game has one act, so each run is an act and gets its own major theme, never the same twice running. Each room varies its floor pattern and wall decorations inside that theme.
**6A.3 enemy rooms:** columns 1-2 unchanged; later pack (4-7 chasers), ranged (2-4 shooters), elite (one ogre, 18 HP) or mixed. Boss unchanged.
**6A.4 non-fight rooms:** walkable rooms: shopkeeper at the top, chest in the middle (crypt), altar (shrine), gambler (candle-lit), campsite that changes with the theme. Walk up and press E to open a small choice box over the visible room. Prices and outcomes unchanged; Leave closes the box and returns to the map as today.
