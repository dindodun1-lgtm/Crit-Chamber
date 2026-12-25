# Phase 7 Implementation Plan
> Execute with superpowers:executing-plans (inline, this session).

**Goal:** fullscreen-safe themed UI, two weapon slots, charm sheet, main menu, multi-act runs. **Spec:** ../specs/2026-12-25-phase-7-menu-hud-acts-design.md
**Constraints:** GDScript; preload new scripts (no class_name); Charm -> Resist -> Vuln, unique damage types, reload, layouts, themes and room logic unchanged.
**Review focus:** clipped text at odd aspects; input leaking through pause or popups; state lost or leaked between acts; stuck pause/time_scale after leaving a run; click-through dismissing end screens.

- [x] 1. Display, theme, autowrap (`ui.gd`, `reward_screen.gd`).
- [x] 2. Two weapon slots, swap input, compact weapon widget.
- [x] 3. Status bar and Tab/I inventory.
- [x] 4. Main menu and end screens.
- [ ] 5. Acts (`act_scaling.gd`, tests).
