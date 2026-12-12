# APPROVED PLATES — the reference image per screen (designer-owned)

One row per screen: the image the designer approved as the look target. A session matches this plate; deviating needs
the designer's approval. The 2026-11-18 review counted 14 prompts asking a session to go back to an approved plate
("I want the original approved color city plates. Nothing you have made", 2026-11-19), and the designer "had to fish
for it in the raid topic". Rows marked TO CONFIRM are candidates found in the logs; the designer confirms or replaces them.

Rules: a plate is rendered from Godot's own city export (same seed, same camera; `docs/process/PORT_CONTRACT.md` §1),
so a side-by-side compares the same shot. Mood frames that Godot cannot reach are marked `mood only` and are never
a parity target.

| Screen | Plate (path in the art-pass clone unless noted) | Approved | Kind | Notes |
|---|---|---|---|---|
| HQ (Rebel cell) | `docs/concepts/.../hq_rebel_cell_decision.png` | TO CONFIRM (cited 2026-11-16) | parity | |
| City map (day / night) | the "original approved color city plates" | TO CONFIRM (2026-11-19) | parity | |
| Golden plate set | `docs/concepts/golden_plates/INDEX.md` (18 plates, 2026-10-18) | TO CONFIRM which rows still stand | parity | Cycles renders: list the unreachable features per plate |
| Netrun street | | | | restarted as a lit 3D diorama (A-212) |
| Raid (Breach) | `docs/concepts/raid_breach_r9/BPC_50_plan.png`, `BPC_50_exec.png`, `BPC_50_action.png` (generator fw1 11ad6f048 `tools/art_pipeline/raid/raid_r9_looks.py`; notes art-pass `docs/handoff/art_fw1/RAID_IDEAS.md` R9) | APPROVED as look target, designer 2026-12-12 ("A. This look is finally where I want it") | parity once rebuilt in Godot | Blueprint lines in building colour over the real city at 50 %, BP1-blue grid / site block. Supersedes "raid v5 holo planning board" (A-211). Road width open. |
| Combat (four-wedge fight) | `docs/handoff/art_fw1/port/refs/wheel/idle.png` (+ the other 4 stills in refs/wheel; UI layer refs/vector/wheel/idle/ui.svg) | TO CONFIRM (designer 2026-12-11 asked for the stylized SEND IT sticker back) | parity | Superseded parts: header + legend = NF28 (refs/fight_header), boss panel = NF41 (refs/boss_doc), talent / weapon art per later kits. Still binding: SEND IT sticker, OPERATIVE panel, energy pips, wheel. |
| Title / menus | | | | |
