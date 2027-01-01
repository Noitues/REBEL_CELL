# V59a: netrun fight targets (designer C1-C6, 2026-11-30)

Browser prototype task (NOT Godot). Page v58-3 -> `v59-1`. Read the designer's answers in `docs/DECISIONS.md`
("2026-11-30 Designer playtest (HQ boss) + VS1 balance sheet answers", C1-C6), `docs/design/v2/VS1_BALANCE.md`
sections 2a, 2b and "V57", `docs/design/v2/POWER_GROWTH_AUDIT.md` section 3 (FIRE, POWER gaps) and
`docs/handoff/vs1/briefs/COMMON.md`. Budget: 90 minutes wall. "Reference deck" = the hand-made OK deck per tier in
the bench (`bench.js fights`, 30 seeds x builds). The corp never scales off the player's build; fights stay fixed on
the corp side (opening + loop + enrage); exact forecast; no unavoidable health loss.

## Targets (OK deck win %, 30 seeds per cell)
| # | designer | target |
|---|---|---|
| C6 | tier 2 losable | tier 1 stays 100; tier 2 about 95 (93-97), with real health loss (report it) |
| C1 | tier 3 harder | t3a / t3b 85 (83-88) |
| C2 | HQ boss harder | boss 85-90; the STRONG deck still wins >= 98 |
| C5 | four harmless tier 3 wheels | firewall, gyro, bunker, noise: raise each, one at a time, until the OK deck loses to each at least 5 % (and no wheel above 25 %) |
| C3 | FIRE weakest | first ONE new FIRE card or implant (designer picked "new content first"), then numbers, until the FIRE build wins >= 65 % on t3a and t3b |
| C4 | POWER and DISABLE never lose | BOTH: one counter corp wheel for each (existing counter-wheel slot), AND lower their card numbers; target: each loses 5-15 % at tier 3 and loses real health at the boss; every other build's win % must not drop more than 3 points because of the counter wheels |

## Rules for changes
- Corp side first (plan rows, segment integrity, walls), each change a lever with the old value; player card numbers
  only for C3 and C4. At most 16 number changes in total; list every one.
- New content (C3: 1 item; C4: 2 corp wheels): data in existing tables and existing effect kinds / plan step kinds;
  a new step kind only if nothing fits, and then it is listed as a new mechanic. Every new id carries
  `new_1130: true`; master lever `gap1130` (1; 0 = nothing new offered or rolled, numbers at v58-3). Each goes in
  `docs/design/v2/VS1_NEW_TONIGHT.md` under a new heading "2026-11-30": id | name | what the player sees | slot | art
  needed | new mechanic?
- A counter wheel counters the build by what it does on the wheel (for example segments immune while a POWER is in
  play have a fixed, visible answer; a wheel that punishes disabled segments), never by reading the deck. It appears
  in the normal tier 3 roll with a fixed share (lever), masked like any fight type.
- GLITCH is gone from corp plans (junkGlitch 0): do not bring it back.

## Checks and output
Do not commit (the hook's Godot tests fail in agent worktrees): `git add -N` new files and write
`git diff HEAD --binary > D:/rc_tmp/v59a/full.patch`. Export regenerated; fight goldens re-recorded; campaign goldens
re-recorded or pinned (say which); `replay_golden.js` 0 mismatches on main, `campaigns_layout`, `campaigns_gap0`,
`golden_port` (README env line gains `gap1130:0` and old values); fuzz 10 x 300 clean; fingerprint at old values
f30973ea. `VS1_BALANCE.md` section "V59a": tables 2a (OK / WEAK / STRONG by tier and wheel) and 2b (every build at
t3a / t3b / boss) before and after; `BASELINE.md` fights tables replaced.

## Report (under 40 lines)
Each target: before -> after; levers old -> new; new ids; builds whose win % moved more than 3 points; cells still
off and why; export schema deltas; goldens; patch path; not done.
