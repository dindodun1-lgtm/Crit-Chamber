# Phase 6A Implementation Plan
> Execute with superpowers:executing-plans (inline, this session).

**Goal:** room layouts, act themes, enemy room types, distinct non-fight rooms. **Spec:** ../specs/2026-12-25-phase-6a-room-variety-design.md
**Constraints:** GDScript; preload new scripts (no class_name); Charm -> Resist -> Vuln, 3-slot uniqueness and reload unchanged; 3x nearest art; HUD, map, title and reward cards untouched.
**Review focus:** unreachable floor; enemies stuck on corners; shooting through solids; spawning inside solids; solids left behind in the next room.
**Each step:** run, check editor log, exercise it in play, screenshot, commit `Phase 6A.N: ...`, push origin/main.

- [x] 1. `room_layouts.gd` (data), `room_nav.gd` (line of sight, paths, spawns), `room_solid.gd` (body and art); main.gd and enemy.gd use them; tests/test_room_layouts.gd.
- [x] 2. Act theme table: floor and wall art.
- [x] 3. Enemy room types.
- [x] 4. Non-fight rooms.
