# PORT CONTRACT — anything made outside Godot that Godot must reproduce (2026-11-18)

Why: outside-Godot prototypes ported well only when a machine-checked contract existed. The rules route (game-v2 web
prototype → golden digests → GDScript) replayed "83 files, 3,241 steps, 0 mismatches". The look route (Cycles plates,
PIL mock-ups, Python city twins) failed repeatedly: geometry lived twice and drifted (frontage median 15 BU vs 24), the
Godot camera was 624 BU and 90° off the plate camera ("every earlier side by side compared two different shots"), bloom
carried 25 % of the plate's energy, and the netrun E kit "was written separately and drifted" (FASTPATH.md, 2026-11-18).
Rule A-202 already says a picture alone is not a hand-off; this file makes it a checklist.

## Default: develop the look in Godot
Look work starts in a Godot lab stage (`addons/rc_look/lab`, `tools/design_lab/`), not in Blender or PIL. Blender is for
assets (glb meshes, textures) and for **mood frames** marked `mood only` in `docs/APPROVED_PLATES.md`. PIL is for sheets.

## A hand-off from outside Godot must carry all of these, or it is not accepted
1. **One geometry source, exported from Godot.** City, seed, camera (position, yaw, FOV, projection) come from the game's
   export; the outside render is made from that export. Never a separate Python city.
2. **One parameter file both sides read.** Palette, exposure, white point, bloom threshold/intensity, fog, grain, layout
   constants: a `.tres` plus its JSON mirror, generated, never hand-copied.
3. **Golden data for anything procedural.** Placement lists, layouts, route points, motion samples (tween values at fixed
   ticks) as JSON with tolerances, checked by a headless test (pattern: `test_*_golden.gd`, `test_street_r2_parity.gd`).
4. **A reference frame with per-region bands.** Region masks (`_id.png`), allowed mean / p99 difference per region,
   checked with `python tools/dev/parity_sheet.py` (ref | Godot | diff heat-map + JSON verdict).
5. **The unreachable list.** Features the outside renderer has and Godot cannot reach at the frame budget (Cycles GI,
   light linking, PIL glow), each with the designer's ruling: drop, approximate, or fake with a named technique.
6. **A proof before lock.** The look is rebuilt from Godot tools once (a lab capture passing 3–4) before the designer
   locks the concept. Until then the plate is `mood only`.
7. **A stall rule.** If parity has not improved for 2 hours of agent work, stop and report the top 3 gaps with crops.

## Rules prototypes (web / JS)
Keep the web prototype for rules and balance. Export levers, content and golden runs with a digest per move
(`tools/proto_web/export/`); replay bit-exact in GDScript (RNG spec, stable sorts, integer rounding, no dictionary
order, no falsy values). Its 2D views are not visual references for 3D screens.
