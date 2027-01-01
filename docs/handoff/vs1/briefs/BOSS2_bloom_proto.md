# BOSS2: THE BLOOM, a playable HQ boss prototype

Browser prototype task (NOT Godot). Read first: `docs/handoff/vs1/briefs/COMMON.md`,
`docs/design/campaign_b/HQ_BOSSES.md` (the header, section 1 as the worked example, section 2 THE BLOOM = the
design of record with the designer's rulings quoted), `docs/handoff/vs1/briefs/BOSS1_autoclave_proto.md` and
`BOSS1b_autoclave_campaign_loss_retry.md` (the method and the campaign wiring this drop repeats), export README
"BOSS1", "FX1", "BOSS1b", `tools/proto_web/export/ENGINE_ORDER.md` sections W and AK, `boss1_fixture.js`.
Budget: 210 minutes wall. Page version: next after the base. NO win-rate tuning (B6): the measured table below is a
report, no number is tuned to it. A replay set takes about 4 minutes, the export about 12: full export ONCE at the
end, strictly ONE node process at a time (docs scripts included). This checkout is CRLF: run the export on an LF copy
(`HTML=D:/rc_tmp/boss2/page_lf.html node tools/proto_web/export/export_proto.js`).

## What to build, lever `boss2Proto` (CL, 1; 0 = the base page exactly: no Bloom scenario, no new state)
1. **The fight**, on the real fight engine with real cards and the reference decks, as a dev scenario group
   "HQ boss: THE BLOOM" (`boss2-<build>-<ok|strong>-h<0|3|5>`), exactly as section 2 says:
   - Start: the mass owns every wedge but one small player wedge. Win = owning every wedge (as Autoclave: no core).
   - Cycle divide -> consume -> rest, fixed and shown: the next step and its numbers are always visible a turn ahead.
   - Divide: the mass splits off a bud (a normal corp wedge, position fixed by a stated rule). Kill it: yours.
   - Consume: the mass reaches for the player wedge next to it with a number shown a turn ahead; integrity + guard at
     least that number holds, less is absorbed (the wedge returns to the mass, the mass gains its integrity).
     No damage to the runner from a consume: it costs territory, never forced health loss.
   - Rest: the mass does nothing and takes extra damage (`boss2RestPct`).
   - Phase 2: two buds per divide, two reaches per consume, an absorbed wedge also heals the mass.
   - Phase 3 (ruled: "Bud is exactly like a timebomb, does a set value damage and if it overcomes our wedge, then
     take it over. Defense and Wedge HP is the counter"): each bud carries a visible countdown and a damage value;
     at zero it hits the player wedge beside it; more than that wedge's defense + integrity = taken over. Reuse the
     existing CHARGED / delayed-charge state where it fits. Seeds on the player's far side (second front) as proposed.
   - What "the mass" is on a 12-wedge wheel is the first reading to settle: propose the simplest model that keeps the
     wheel, the pointers and the existing wedge rules working (for example: mass wedges are ordinary corp wedges
     sharing one integrity pool shown once), state it, and mark it "mine".
   - Phase thresholds, numbers: levers with a `boss2` prefix, placeholders set beside Autoclave's.
2. **Five abilities, one per tier 3 site** (A3..E3 in the order of section 2's ability line), off when the site is
   held; same data shape as `boss_abilities.json`.
3. **Standing rules.** Fixed script, no rng beyond what the screen shows, exact forecast (preview = result), the boss
   never reads the player's deck, no unavoidable health loss on any turn, every reference build must have a winnable
   line at 3 sites held (prove one winning line per build by search, not a rate target).
4. **Campaign hook, lever `bossPick`** (CL, default "boss1"): "boss2" makes THE BLOOM the campaign's HQ fight through
   the BOSS1b wiring (held sites read at fight start, assists, loss -> retry raid, win). Add "boss2" to NOTHING else:
   `boss_pool.json` stays `["boss1"]` and no RNG draw is added (the random pick is the designer's switch later).
   Loss line: "THE BLOOM HOLDS. SOLACE STRIKES BACK: defend the HQ."
5. Bench assists: each class assist has a defined effect against the mass, a bud and a countdown; state each.

## Not in this drop
No change to Autoclave, no other boss, no art (one-line look notes only, no people), no tuning, no new cards.

## Checks and output
Own worktree under `D:/rc_tmp/boss2` (branch `boss2` off the base sha in the prompt); do not commit; `git add -N`
new files; `git diff HEAD --binary > D:/rc_tmp/boss2/full.patch`. Goldens: campaign sets pinned `boss2Proto: 0` in
sources AND generated files; existing fight / raid goldens must not change; add 3 Bloom fight goldens (like 63-65);
`golden_port` and export README env lines gain `boss2Proto:0` (bossPick stays at its default there).
`replay_golden.js` 0 mismatches on all four sets; the previous commit's goldens replay clean with
`RC_LEVERS_CL='{boss2Proto:0}'`; both fuzzers (`G3=1`, 10 x 300) clean with the lever on; every existing fixture
exits 0 (known reds on the base, not yours: raid, raid_plan, route); `sequence_check.json` violations 0.
New `boss2_fixture.js`: lever-0 identity against the base page; the cycle order and every shown number = what
happens; consume holds at equal and absorbs at one less; a killed bud becomes the player's; phase 3 countdown lands
on the exact turn; each ability on / off; preview = result on 150 random-play fights, every fight ends (no stall:
state the longest fight); one winning line per reference build at 3 held; campaign with `bossPick` "boss2": fight
starts with the held sites' abilities off, loss -> retry raid -> second attempt, save / load; determinism.
Report table (no tuning): OK and STRONG decks at 0 / 3 / 5 held, 20 seeds per cell, fight search, one node process.
Docs: HQ_BOSSES.md section 2 "Prototype" paragraph (numbers, readings each marked "mine"), `boss_bloom.json`,
export README "BOSS2", ENGINE_ORDER.md section AL, VS1_NEW_TONIGHT.md section "BOSS2", TAG_READS rows for any new
state or step kind (list every new mechanic).
Do not delete untracked `tests/fixtures/` content you did not create.

## Report (under 35 lines)
The mass model as built; the cycle with its numbers; abilities per site; new states / step kinds; each assist's
effect; readings to confirm (most consequential first); the table; replay counts; patch path; not done.
