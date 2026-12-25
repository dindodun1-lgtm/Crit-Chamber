# Prompt: Phase 5 for the Godot roguelike

Copy everything below the line into a new chat.

---

You are working on a top-down 2D roguelike built in Godot 4.8 (GDScript). The project lives at `/var/home/charlie/new-game-project`. It is a git repo on branch `main`, and the latest commit is `c79564e` (Phase 4B complete).

## Game design (read first)

- Blends Hades/Gungeon combat, Balatro-style left-to-right Charm multipliers, Slay the Spire run structure, and all 13 D&D 5e damage types.
- Signature hook: 3 fixed weapon slots. Every equipped weapon must be a different D&D damage type. Gungeon-style manual reload (R). Reward weapons replace a chosen slot, and duplicate damage types are locked out.
- Damage pipeline: Charm multipliers apply left-to-right, then Resist (×0.5), then Vulnerable (×2).

## Already built (do not break)

- Phase 1: 8-way movement, mouse aim, dash with i-frames.
- Phase 2: WeaponCard and Charm resources, all 13 damage types, Chaser and Shooter enemies with HP bars and floating damage numbers, player HP and restart.
- Phase 3: Room cleared → Reward Overlay (weapon, charm, or heal) → boss every 3rd room. Fixed 3-slot reload and replacement.
- Phase 4A: damage-type colours, camera shake, hitstop, hit flash, knockback, walled arena.
- Phase 4B: 0x72 DungeonTileset II art (3× nearest-neighbour sprites, tiled floor, tiled walls), HUD readability, top-left backdrop.

Key files: `scripts/main.gd` (room flow, rewards, arena), `scripts/player.gd`, `scripts/enemy.gd`, `scripts/deck_manager.gd`, `scripts/weapon_card.gd`, `scripts/charm.gd`, `scripts/damage_calc.gd`, `scripts/content_pool.gd`, `scripts/hud.gd`, `scripts/sprites.gd`, `scripts/arena_floor.gd`, `scripts/wall_tiles.gd`. Design docs are in `docs/superpowers/`.

## Your task: Phase 5

Build the following, in this order. Commit after each numbered item so each step can be reviewed and reverted on its own.

1. **Branching run map (Slay the Spire style).** Replace the linear "room N, boss every 3rd room" flow with a generated map: a few columns of nodes, connected forward, where the player picks a path. Node types: Fight, Shop, Event, Rest, Boss. The Boss node ends the act. Keep the current reward overlay for Fight nodes.
2. **Node effects.**
   - Fight: existing combat and reward flow.
   - Shop: spend run currency on weapons or charms.
   - Event: a short choice with a risk and a reward.
   - Rest: heal, or upgrade one slot's weapon.
   - Boss: existing boss, then the act ends.
3. **Run currency.** Gold earned from fights and events, spent in shops. Show it in the HUD next to Room.
4. **Deeper pools.** Add more Elemental and Planar weapons and more Charms in `content_pool.gd`. Each new weapon must have a distinct damage type from the 13 D&D types, and must respect the 3-slot uniqueness rule.
5. **Weapon sprites.** Use 0x72 art in `assets/0x72_DungeonTilesetII_v1.7/frames/` (names beginning `weapon_`). Attach to the aim pivot the same way the knight sword is done in `player.gd`.
6. **SFX.** Add simple placeholder sounds for: shot, hit, enemy death, reload, reward pick, and player hurt. If there are no sound files, generate short placeholder `.wav` files or leave clearly named hooks that play nothing. Route them through one `sfx.gd` autoload so they are easy to swap.

## Constraints

- GDScript only. Use typed variables where the existing code does.
- Do not change the damage formula order (Charm → Resist → Vuln) or the 3-slot uniqueness rule.
- Keep the 3× nearest-filter art setting. Use `Sprites.SCALE` and `Sprites.DIR` for art paths.
- Never use `class_name` for a new script unless you then run a filesystem scan. Preloading the script is safer (see `main.gd` for `WALL_TILES`).
- After every change, run the game and check the editor log for parse errors. Fix them before moving on.
- Do not add features not listed above.

## Definition of done

For each item: the game runs with no editor errors, the new behaviour works in play, and the change is committed and pushed to `origin/main` with a short message such as `Phase 5.1: branching map`.

Before starting, read `docs/superpowers/specs/` and `docs/superpowers/plans/` for the style of the earlier phases, and write a short Phase 5 spec and plan in the same style. Ask me if any design choice is unclear before you build it, such as map size, gold amounts, or the Event choices.
