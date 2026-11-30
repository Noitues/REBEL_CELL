# V54: talent sticker wheel (port PTT2a / PTT2b)

Read `docs/handoff/vs1/briefs/COMMON.md` first; it applies in full. Build id -> `v54-1`. Base: the head V53 left.
Port: DECISIONS headings "PTT2a", "PTT2b" (about lines 17836-17902; 17926 is view only);
`content/config/b_talent_wheel_config.tres` (offer_n 3, sheet_minors 2, ring_counts 3/3/3, ring_offsets 0/60/0,
minor_max 2, chain_max 3, tier / tag pool), `content/talent_wheel/*.tres` (13 files: 12 signatures, 8 MINORs as the
port has them), and the core code (grep `talent_wheel`, `W_CHAIN`, `sheet_minors` under scripts/core).

## Item 0 (parity fix found by the port's PV1 replay @ b673c4e37; do it first, its own page commit)
DEAD MAN'S SWITCH: the page's `flip()` (near line 1068) tests `!ev.fresh` before it sets `ev.dm`. The port
(`scripts/core/.../takeover_hooks.gd`, ONCE_END about line 138) spends the once on a fresh lost wedge, which then does
not fire. Mirror the port: drop the fresh test. No lever (it is a bug against the implant text). Re-record the goldens
it changes and name them (the port expects `fights/02_ref_fire_strong_boss.json` move 42 to change); `golden_port` must
still replay 0 mismatches.

## Items (master lever `wheelRule` 1; 0 = v53: the flat pick 1 of 3 list)
1. Level 2: pick 1 of 3 signature cores. Levels 3-5: a sheet of 1 MAJOR + 2 MINOR each, placed on the 3x3 rings
   (geometry: ring counts and offsets from the config; adjacency and overlap exactly as the port computes them).
2. A MINOR boosts same-tag talents it touches (max `minor_max`); overlapping non-MINOR chain roles add W_CHAIN: +1
   damage per hit (max `chain_max`). Mirror the port's function; property test: 200 random legal placements give the
   same boost / chain totals as a direct transcription of the port's GDScript function (state how you checked).
3. Hook the result into raid power (the AM operative calc) and anything else the port feeds from the wheel.
4. Reference crews: `export/data/ref_crews.json` carries a flat `lv` + `talents` list. Add wheel placements for the 180
   reference crews with a deterministic policy (state it), keep the flat list for `wheelRule` 0.
5. Bot placement policy: deterministic, greedy by forecast raid power, ties by ring then slot index.
6. View: the smallest workable wheel (rings as slots, click to place); no art, no panel of text.

## Data
`export/data/talent_wheel_config.json` and `export/data/talent_wheel.json` (one row per .tres, port field names). The
prototype owns these values from this build on.

## Bench
`role`, `spread`, `site` 10 seeds, `campaign` 20 seeds, before / after. Report raid power per level 1-5 for each class,
flat list against wheel (best placement and bot placement).
