# Phase 4B: pixel art + HUD readability (design)
**Intent:** readable, real-dungeon look with unchanged gameplay (reload, reward, hitstop, shake, rooms/boss).
**Approaches:** (a) build SpriteFrames in code from frame files: one helper, chosen; (b) hand-made .tres SpriteFrames: more files, no gain.
**Design:** 3x nearest-filtered sprites (knight_m + knight sword on aim pivot, goblin, necromancer, big_demon with ~60x72 body);
shader hit-flash; per-enemy hit radius (boss larger, the one gameplay change); floor_1 tiled and darkened, dark walls, same colliders;
bright slot text with dimmed inactive border/fill; backdrop behind Room/HP/Charms; numbers and HP bars on higher z.
