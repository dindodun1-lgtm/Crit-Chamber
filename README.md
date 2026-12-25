# D&D × Gungeon Roguelike (Working Title)

A fast top-down 2D roguelike built in **Godot 4.8 (GDScript)** blending Enter the Gungeon / Hades combat, Balatro-style left-to-right Charm multipliers, Slay the Spire run progression, and all 13 D&D 5e damage types.

## Core Features (So Far)
- **Movement & Combat:** 8-way WASD movement, mouse aim, dash with invincibility frames.
- **Two Weapon Slots:** The two equipped weapons must have different D&D 5e damage types (Physical, Elemental, Planar).
- **Charm Multiplier Pipeline:** Left-to-right Balatro-style modifiers applied before D&D Resistance (×0.5) and Vulnerability (×2).
- **Branching Run Map:** Each act is a map of 7 columns. Pick a path through Fight, Shop, Event and Rest nodes to reach the Boss, which ends the act.
- **Acts:** Each act has its own theme and map. You keep your build and heal 2 HP on the way down; enemy HP, boss HP and gold scale up. Act 3 is a victory, with endless descent after it.
- **Menus:** Title screen, and a Tab inventory/pause sheet listing weapons and Charms in full.
- **Run Gold:** Fights and events earn gold. Spend it in shops on weapons (50) or charms (75).
- **Events:** Cursed Chest (gold or an ambush), Blood Altar (HP for a Charm), Gambler (gold bet).
- **Rest:** Heal 3 HP, or upgrade one weapon's damage by 2.
- **Rewards:** Fights reward a weapon, a Charm, or healing. New weapons replace a chosen slot.
- **Weapon Art:** Each weapon shows its sprite on the aim pivot.
- **Placeholder SFX:** Shot, hit, enemy death, reload, reward pick and player hurt, routed through the `Sfx` autoload (`assets/sfx/`).

## Controls
- **WASD** — Move
- **Mouse** — Aim
- **Left Click** — Fire / Attack
- **Space** — Dash (i-frames)
- **Q / Right Click** — Swap weapon (or **1 / 2**)
- **R** — Reload the active slot (Gungeon-style, takes time)
- **E** — Interact in Shop, Event and Rest rooms
- **Tab / I** — Inventory and pause

## Running Locally
Open the project folder in **Godot 4.8** and press **F5**.

## Feedback
If you come across this repo and give it a play, I'd love your feedback! Feel free to open an issue with bugs, balance thoughts, or weapon/Charm ideas.

*Built in Godot 4.8 with coding help from Claude via goose.*
