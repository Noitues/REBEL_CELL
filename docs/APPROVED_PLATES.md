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
| City (every view: title, map, raid, netrun zoom and street) | `docs/concepts/round33_ui_chrome/title_screen.png` (the title's city) | APPROVED 2026-11-23 | parity | The final look is the title plate's city; `golden_plates/city_a2_night.png` is the density and layout reference (fixed landmark, highway and terrain positions, from `content/city/city_A2.json`), not the look target (designer: "the big zoomed out city of that plate is only a reference"). Streets not colored, only fast traffic; Solace HQ, not the pyramid |
| Golden plate set | `docs/concepts/golden_plates/INDEX.md` (18 plates, 2026-10-18) | TO CONFIRM which rows still stand | parity | Cycles renders: list the unreachable features per plate |
| Netrun street | the city plate's look (`city_a2_night`), at street scale; `street_overview` / `street_decision` (same aaa2 look) TO CONFIRM | APPROVED 2026-11-23 (look) | parity | Plus the underground and the added street details (A-212 diorama) |
| Raid planning | raid v5 holo planning board | TO CONFIRM (A-211) | | |
| Combat | | | | |
| Title / menus | `docs/concepts/round33_ui_chrome/title_screen.png` (locked option A) | APPROVED 2026-11-23 | parity | Close iso view of the same procedural city, tilt-shift blur; Solace HQ in place of the pyramid |
