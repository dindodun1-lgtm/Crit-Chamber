# Crit & Chamber

A fast top-down 2D roguelike built in **Godot 4.8 (GDScript)** blending Enter the Gungeon / Hades combat, Balatro-style left-to-right Charm multipliers, Slay the Spire run progression, and all 13 D&D 5e damage types.

## Features

### Combat
- 8-way movement, mouse aim, and a dash with invincibility frames.
- **Two weapon slots.** The two equipped weapons must have different damage types. You start with a Crossbow (piercing) and a Handaxe (slashing); 13 weapons cover all 13 types.
- Gungeon-style manual reload.
- **Charms** (up to 5) apply left to right, then Resistance (×0.5) or Vulnerability (×2).
- Walls, pillars and crates block movement, shots and melee for both sides. Enemies path around them.

### A run
- Each act is a branching map of 7 columns: Fight, Shop, Event and Rest nodes leading to a Boss.
- Beating a boss lets you descend: you keep your weapons, Charms and gold, and heal 2 HP. Each act has a new map and theme (stone, mossy, cracked or blood).
- Clearing Act 3 is a victory, and you can keep descending endlessly.
- Enemy HP (×1.45), boss HP (×1.6) and fight and chest gold (+25% of the Act 1 amount) scale per act.

### Fight rooms
- 10 layouts: open halls, pillars, central obstacles, split rooms and cramped rooms.
- Room types include chaser packs, ranged rooms, mixed rooms and an elite ogre with its goblins.
- An act's first fight has *act + 1* enemies; each later fight has 1.5× the one before (rounded up), with no cap.
- Fights with more than 8 enemies arrive in waves, one every 15 seconds, with a countdown at the top of the screen. The room is cleared when the last wave is dead.
- Rewards: a new weapon, a Charm (or +3 max HP once your Charms are full), or healing.

### Other rooms
Walk up and press **E**.
- **Shop:** weapons (50 gold) and Charms (75). Buying a weapon you already carry upgrades it by +2 damage and refills it.
- **Events:** a Cursed Chest (gold or an ambush), a Blood Altar (3 HP for a Charm) or a Gambler (bet 20 gold to win 50).
- **Campsite:** heal 3 HP, or upgrade one weapon's damage by 2.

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
| `scripts/` | Game code. `main.gd` runs the room flow; `act_scaling.gd` holds enemy counts, wave timing and per-act scaling; `room_layouts.gd` and `room_themes.gd` hold room data |
| `assets/` | 0x72 Dungeon Tileset II, UI theme and placeholder sounds |
| `tests/` | Unit tests, run with the test runner of the Godot AI plugin in `addons/` |
| `docs/superpowers/` | Design specs and plans for each phase |

See [TODO.md](TODO.md) for what's next.

## Feedback
If you come across this repo and give it a play, I'd love your feedback! Feel free to open an issue with bugs, balance thoughts, or weapon/Charm ideas.

*Built in Godot 4.8 with coding help from Claude via goose.*
