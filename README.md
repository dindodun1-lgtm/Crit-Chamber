# Crit & Chamber

A fast top-down 2D roguelike built in **Godot 4.8 (GDScript)** blending Enter the Gungeon / Hades combat, Balatro-style left-to-right Charm multipliers, Slay the Spire run progression, and all 13 D&D 5e damage types.

![Main menu](GIFs/main_menu_title.gif)

## Features

### Combat
- 8-way movement, mouse aim, and a dash with invincibility frames.
- **Two weapon slots.** The two equipped weapons must have different damage types. You start with a Crossbow (piercing) and a Handaxe (slashing); 13 weapons cover all 13 types.
- Gungeon-style manual reload.
- **Weapon upgrades** have two tracks. Damage: +1 per level, up to +3. Speed: 19% faster fire per level (compounding, up to +10), with one more charge and a quicker reload.
- **Charms** (up to 5) apply left to right, then Resistance (×0.5) or Vulnerability (×2).
- Enemies crouch and blink for about 0.2 s before they bite or fire: red for a bite, violet for a shot.
- Charm chips in the top-left light up left to right as they apply to a hit.
- Walls, pillars and crates block movement, shots and melee for both sides. Enemies path around them.

![Fighting an ogre and its goblins with the Venom Needle](GIFs/combat.gif)

### A run
- Each act is a branching map of 7 columns: Fight, Shop, Event and Rest nodes leading to a Boss.
- Beating a boss lets you descend: you keep your weapons, Charms and gold, and heal 2 HP. Each act has a new map and theme (stone, mossy, cracked or blood).
- Clearing Act 3 is a victory, and you can keep descending endlessly.
- Enemy HP (×1.45), boss HP (×1.6) and fight and chest gold (+25% of the Act 1 amount) scale per act.
- Enemies also get more aggressive: speed, bolt speed and attack rate rise to 115% in Act 2 and 130% in Act 3, and shooters start leading their aim.

![Dodging and beating the Act 2 boss](GIFs/boss_fight.gif)

### Fight rooms
- 10 layouts: open halls, pillars, central obstacles, split rooms and cramped rooms.
- Room types include chaser packs, ranged rooms, mixed rooms and an elite ogre with its goblins.
- An act's first fight has *act + 1* enemies; each later fight has 1.5× the one before (rounded up), with no cap.
- Fights with more than 8 enemies arrive in waves, one every 15 seconds, with a countdown at the top of the screen. The room is cleared when the last wave is dead.
- Rewards: a weapon you don't already carry, a Charm (or +3 max HP once your 5 Charm slots are full), or healing.

### Other rooms
Walk up and press **E**. Every room plays short cutscenes; press **E**, **Space** or **left click** to skip one.
- **Shop:** weapons (50 gold), Charms (75) and one speed tune-up (60, +30 per speed level already on that weapon). Buying a weapon you already carry gives it +1 damage level and costs 50, 90, then 130.
- **Events:** a Cursed Chest (gold or an ambush), a Blood Altar (3 HP for a Charm) or a Gambler (bet 20 gold to win 50).
- **Campsite:** heal 3 HP, or give one weapon a damage or speed level.

**Cursed Chest**

![Opening the Cursed Chest for gold](GIFs/cursed_chest_opening.gif)

**Blood Altar**

![Offering three hearts to the Blood Altar for a Charm](GIFs/blood_altar_offering.gif)

**Campsite**

![Tuning a weapon on the campsite anvil](GIFs/campsite_anvil.gif)

**Shop**

![The dwarf hammering a weapon on his anvil](GIFs/shop_blacksmith.gif)

## Controls
| Input | Action |
|---|---|
| **WASD** | Move |
| **Mouse** | Aim |
| **Left click** | Attack |
| **Space** | Dash |
| **Q / Right click** | Swap weapon |
| **1 / 2** | Pick a weapon |
| **R** | Reload |
| **E** | Interact |
| **Tab / I** | Inventory and pause |

## Running locally
Open the project folder in **Godot 4.8** and press **F5**. The game starts at the main menu.

## Project layout
| Path | Contents |
|---|---|
| `scenes/` | Main menu, game, player and enemy scenes |
| `scripts/` | Game code. `main.gd` runs the room flow; `act_scaling.gd` holds enemy counts, wave timing and per-act scaling; `room_layouts.gd` and `room_themes.gd` hold room data; `fx.gd` draws all combat effects; `cutscene.gd` holds the shop, event and campsite cutscenes |
| `assets/` | 0x72 Dungeon Tileset II, UI theme and placeholder sounds. `assets/fx/` and `assets/props/` hold our own effect and workshop sprites, drawn by `tools/make_fx.py` |
| `tests/` | Unit tests, run with the test runner of the Godot AI plugin in `addons/` |
| `docs/superpowers/` | Design specs and plans for each phase |

## Roadmap
**Done**
- [x] Branching map with Fight, Shop, Event, Rest and Boss rooms
- [x] 13 weapons covering all 13 damage types, plus Charms and weapon upgrades
- [x] Multi-act runs with scaling enemies, timed waves and endless descent
- [x] Room layouts, act themes and pixel art
- [x] Animation pass, and cutscenes for the shop, event and campsite rooms

**Next**
- [ ] Procedural maps with objects and scenery, and a distinct biome for each act: cave, forest, underwater and cloud skies
- [ ] HUD overhaul: slimmer corner boxes, a trailing HP bar, a 5-slot Charm strip, sleeker weapon cards and a cleaner inventory
- [ ] Balance playtest of Acts 1-3: enemy speed, dash cooldown and weapon speed upgrades

**Later**
- [ ] Audio pass: new sounds for hits, crits, reloads, weapon swaps, dashes and menus, plus a looping dungeon track
- [ ] More enemy variety, and a distinct boss for each of Acts 1-3
- [ ] Easy-to-read weakness and resistance badges on enemies
- [ ] Decide whether to slow enemy growth in endless acts (currently uncapped)
- [ ] Free playable demo, once the audio is in place

The detailed list is in [TODO.md](TODO.md). Ideas are welcome, see below.

## Feedback
If you come across this repo and give it a play, I'd love your feedback! Feel free to open an issue with bugs, balance thoughts, or weapon/Charm ideas.

*Built in Godot 4.8 with coding help from Claude via goose.*
