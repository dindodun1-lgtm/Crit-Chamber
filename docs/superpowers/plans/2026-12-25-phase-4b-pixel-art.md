# Phase 4B Implementation Plan
> Execute with superpowers:executing-plans (inline, this session).

**Goal:** 0x72 pixel art and three HUD fixes. **Spec:** ../specs/2026-12-25-phase-4b-pixel-art-design.md
**Constraints:** 3x scale, Nearest filter, no gameplay changes beyond boss body/hit radius.
**Review focus:** sprites clipped by walls; boss hits passing through; shared collision shape resized for all enemies; dash with no input after removing look_at; long charm list overflowing backdrop.

- [x] 1. `scripts/sprites.gd`: `Sprites.make(prefix) -> AnimatedSprite2D` (idle/run); Nearest setting.
- [x] 2. `player.gd`: sprite, flip_h by mouse X, sword on aim pivot, dash uses aim direction.
- [x] 3. `enemy.gd`, `main.gd`: sprites, flip_h, flash shader, `hit_radius`, boss shape, z order.
- [x] 4. `arena_floor.gd` tiled floor; `hud.gd` readability and backdrop.
- [x] 5. Run; game_eval collisions, flip_h, flash, hit_radius, time_scale; logs clean. No commit of code (4A is still uncommitted).
