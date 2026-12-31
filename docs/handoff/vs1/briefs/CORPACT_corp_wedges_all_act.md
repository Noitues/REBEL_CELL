# CORPACT: every corp wedge acts each turn, a pointed corp wedge acts twice

Browser prototype task (NOT Godot). Ruling (designer, 2026-12-02, this repo's `docs/DECISIONS.md` entry "corp wedges
act like yours"): "Option B. I thought that was clear before. It will be clear and obvious every turn this way."
The 2026-11-26 Option B (every wedge acts every turn; a pointed wedge acts twice) applies to CORP wedges too.
Read first: `docs/handoff/vs1/briefs/COMMON.md`; how the player side does it today (levers `allAct`, `pointedActs`:
grep them in the page, export README and `tools/proto_web/export/ENGINE_ORDER.md`); how the corp side works today
(a pointer on a corp wedge ARMS its type and every wedge of that type fires once; escalation arms extra types).
Budget: 210 minutes wall. Page version: next after the base. NO tuning and no win-rate targets (the balance pass
re-checks fights later); the measured table below is a report. A replay set takes about 4 minutes, the export about
12: full export ONCE at the end, strictly ONE node process at a time. This checkout is CRLF: run the export on an LF
copy (`HTML=D:/rc_tmp/corpact/page_lf.html node tools/proto_web/export/export_proto.js`).

## What to build, lever `corpAllAct` (same lever family as `allAct`; 1; 0 = the base page exactly: arm-by-type)
1. Each END TURN every corp wedge runs its protocol ONCE; a corp wedge under a pointer runs it TWICE (two full
   activations in a row, no doubled number), exactly as the player's wedges do under `allAct` / `pointedActs`.
   Order: state it and keep it deterministic (the existing corp resolution order, wedge id ties); the second
   activation of a pointed wedge follows its first directly unless the player-side rule does otherwise (mirror it).
2. Defaults ruled with it (log each as built): a disarmed, SEALED, STUNNED / JAMMED or otherwise switched-off corp
   wedge or type still does not act; escalation, which armed extra types, becomes "those types act twice"; the
   corp's fixed opening + loop + enrage script stays the script (state what the plan steps now mean when every
   wedge already acts).
3. Counterattacks, the corp plan steps and anything else that is not a wedge protocol are unchanged.
4. Every preview and hint follows the new rule: the END TURN forecast, the per-wedge intent markers (a pointed corp
   wedge shows x2), the pointer hint text, the tooltip lines. Exact forecast: preview = result. Short labels only.
5. The three HQ bosses run on the same rule; their own pieces (quarantine / SEALED, buds, patients) keep their
   rules. Say what changes for each in one line.
6. Standing rulings to check and REPORT, not to tune around: the opening rule (`sequence_check.json` violations with
   the lever on: give the count and the rows if not 0) and "no forced health loss" (name every turn of the opening
   where the player cannot avoid damage with the lever on, per reference deck, if any).

## Checks and output
Own worktree under `D:/rc_tmp/corpact` (branch `corpact` off the base sha in the prompt); do not commit;
`git add -N` new files; `git diff HEAD --binary > D:/rc_tmp/corpact/full.patch`. Goldens: ALL existing fight,
campaign and boss goldens are pinned `corpAllAct: 0` in sources AND generated files (follow how `allAct` was pinned
when it arrived) and must replay with 0 mismatches unchanged; `golden_port` and the export README env lines gain
`corpAllAct:0` in the right lever object; add 6 new fight goldens with the lever on (two reference decks x
normal / elite / boss). `replay_golden.js` 0 mismatches on all four sets; both fuzzers (`G3=1`, 10 x 300) clean with
the lever on; EVERY existing fixture re-run after your last edit and exits 0 (pin the lever 0 in their base-identity
loops where needed; known reds on the base, not yours: raid, raid_plan, route).
New `corpact_fixture.js`: lever-0 identity against the base page on 100 seeded fights and 2 bot campaigns; with the
lever on: every live corp wedge acts once per END TURN (count activations per wedge over 100 fights); a pointed one
exactly twice; a switched-off one zero times; escalated types twice; preview = result on 200 random-play fights
including the three bosses; the intent markers equal what happens; save / load mid-turn; determinism.
Report table (no tuning): the reference decks (OK, STRONG) x normal / elite / final-rack fights at tiers 1 to 3,
20 seeds per cell, win % and mean run health lost with the lever 0 vs 1; one node process.
Docs: export README "CORPACT", ENGINE_ORDER.md new section (next free letter pair), VS1_NEW_TONIGHT.md section
"CORPACT" with readings to confirm, TAG_READS rows if a read changes.
Do not delete untracked `tests/fixtures/` content you did not create.

## Report (under 35 lines)
The rule as built (order, second activation, switched-off cases, escalation, plan steps); what changed per boss;
the opening-rule and forced-health-loss findings; the 0 vs 1 table; readings to confirm; replay counts; patch path;
not done.
