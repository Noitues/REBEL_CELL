# PORT HANDOFF: four-wedge cards + wheel look (art-pass -> build), 2026-12-06

Designer, verbatim (2026-12-06): "Start the godot hand off". Rules the look follows: art-pass docs/DECISIONS.md entries of
2026-12-06 (SEND IT, WV2-WV6, FW20-FW22). Contract: docs/process/PORT_CONTRACT.md. Mechanic: four-wedge rules, played
by the designer v3-v10 (DECISIONS 2026-12-02 .. 12-04), owned by the four-wedge session; art follows its card text.

## What is locked (port these, nothing else)
1. **Cards, 65** — CARD_LOCK.md + rulings since: SOLDER `[mode wedge][stays]`; "<3" = chevron + normal-size 3 inside a
   heart; EXECUTE guillotine = the lock1 image; title colour = the family's type colour (CLOVER hub white, UNIQUE own
   colour, CHANGE-WEDGE wedge colour, POWER orange, NOW its NOW colour). Final sheets: D:/rc_tmp/critic/fw22/.
   Generator: D:/rc_art/fw1 (art/fw1) tools/art_pipeline/fourwedge/ (build_fw22.py, chained libs).
2. **Wheel, direction A** — 12 wedges; our wedges DV8 paint on torn paper, corp wedges clinical plates; ARCHES reach;
   THREAT = corp wedge under a needle, scan ring on that wedge only. Generator: D:/rc_art/wv1 (art/wv1)
   tools/art_pipeline/wheel/ (wv1_lib.js .. wv6.js).
3. **SEND IT animation** — SENDIT_TEXT_REVIEW.md (ruled, all defaults) + WV3/WV4 (corp flash, CORP_FX "wv4", chromatic
   shake 7 px) + WV5/WV6: drips run straight down and pool at the wedge's die-cut edge; wet-paint spin (streaks trail
   the turn, fling a third of WV5, fade 0.4 s; fresh drips grow 0.4 s); spin end: arrow from the needle to the new
   THREAT (no circle), a pen tick on each new corp buff (no arrows). Clips: D:/rc_tmp/critic/wv6/.

## Godot techniques to reuse
- **Drips = `DripPass`** (art/notebook-nb1 @ 9eca36563, scripts/ui/kit/notebook_art/drip_pass.gd): per-pixel, a drip
  roots only at the lowest paint pixel of a column with paint above it, in that pixel's colour (designer: "make sure we
  use the shader approach developed previously"). Wheel needs: the wedge paint mask as input instead of letters, the
  die-cut edge as the stop line, a pool at the stop. Mapping notes: art/wv1 WV1_NOTES.md, section WV6.
- Stickers never go holo; grease pen for paths and marks (STANDING_RULES).

## Contract items (status)
| # | Item | Status |
|---|---|---|
| 1 | Geometry from Godot | 2D: card size, slots and wheel geometry come from the parameter file below; Godot owns them after export. |
| 2 | One parameter file | port/port_params.json (palette, type colours, sizes, die-cut, fonts, wheel geometry, SEND IT timings, drip knobs) — being generated (PK1). |
| 3 | Golden data | port/cards_layout.json (65 cards: slots, icons, numbers, title colour) and port/sendit_motion.json (tween samples at fixed ticks) — PK1. |
| 4 | Reference + bands | port/refs/: one PNG per card, wheel stills (idle, spin end), region masks and proposed bands — PK1. |
| 5 | Unreachable list | port/UNREACHABLE.md — PK1 drafts, designer rules. |
| 6 | Proof before lock | Build side: one card + the wheel rebuilt in a Godot lab, parity_sheet.py against port/refs. Until then these are concept sheets. |
| 7 | Stall rule | contract default (2 h without improvement -> top 3 gaps with crops). |

## Not in this hand-off
Other corps, card text or rules changes (four-wedge session), operative portraits, phone width / gamepad.
