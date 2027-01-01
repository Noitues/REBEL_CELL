# BOSS3: THE WARD: TRIAGE, a playable HQ boss prototype

Browser prototype task (NOT Godot). Read first: `docs/handoff/vs1/briefs/COMMON.md`,
`docs/design/campaign_b/HQ_BOSSES.md` (the header, sections 1 and 2 as worked examples with their "Prototype"
paragraphs, section 3 THE WARD: TRIAGE = the design of record), the designer's words in `docs/DECISIONS.md`
(grep `4. The Ward:`, `3. Triage cards: B`, `Triage: Yes good with switch off`, and `B2:` "two schools of thought
for HQ battles ... give the HQ a health and have a way to cause HQ HP damage (like with triage)"),
`docs/handoff/vs1/briefs/BOSS2_bloom_proto.md` (the method this drop repeats exactly), export README "BOSS2",
"BOSS1b", `tools/proto_web/export/ENGINE_ORDER.md` sections AK and AL, `boss2_fixture.js`.
Budget: 210 minutes wall. Page version: next after the base. NO tuning (B6): the measured table is a report only.
A replay set takes about 4 minutes, the export about 12: full export ONCE at the end, strictly ONE node process at a
time (docs and edit scripts included). This checkout is CRLF: run the export on an LF copy
(`HTML=D:/rc_tmp/boss3/page_lf.html node tools/proto_web/export/export_proto.js`).

## What to build, lever `boss3Proto` (CL, 1; 0 = the base page exactly: no Triage scenario, no new state)
1. **The fight**, real fight engine, real cards, the reference decks, dev scenario group "HQ boss: TRIAGE"
   (`boss3-<build>-<ok|strong>-h<0|3|5>`), as section 3 says:
   - The player owns every wedge except a couple (the current patients). This boss has HQ health (the second
     "school" in ruling B2): win = HQ health 0. State the loss condition you chose from the existing rules (run
     health 0 as in any fight; whether a full wheel of patients also loses is a reading: propose, mark "mine").
   - Incoming patients are shown outside the rim at the wedge each will take at turn end, a turn ahead (phase 2
     rushes two turns ahead). A patient that lands takes the wedge (it becomes a corp wedge: state what it then does
     with the existing wedge rules).
   - Triage cards are shuffled into the deck for this fight only (ruled 3B) and leave after it. Played on one of the
     player's wedges, a triage card blocks the patient heading for it and damages the HQ (`boss3TriageDmg`).
     Blocking EVERY incoming patient in a turn doubles that turn's HQ damage (ruled; replaces severity matching).
   - The player's own cards discharge patients on the wheel (deal its integrity: the wedge returns to the player);
     say whether a discharge also damages the HQ (propose; "mine").
   - Phase 1 a steady trickle; phase 2 waves (quiet turns, then a rush shown two turns ahead) and a patient on the
     wheel spreads virus to the wedges beside it; phase 3 mass casualty: more patients than triage cards every turn.
     The card-stepped wheel is dropped ("ditch that"): the wheel spins as in every fight.
   - Fixed script: which wedge each patient heads for is a fixed, shown order (like Autoclave's quarantine order),
     never the player's deck or build. No unavoidable run-health loss on any turn: a landed patient costs territory.
   - No people in art: a patient is a marker (for example a gurney tag or a chart clip); one-line look note only.
   - Numbers: levers with a `boss3` prefix, placeholders beside the other two bosses'.
2. **Five abilities, one per tier 3 site** (A3..E3 in the order of section 3's ability line), off when held;
   "one triage card fewer in the deck" is confirmed by the designer.
3. **Standing rules.** Exact forecast (preview = result) including the triage cards in the draw order (state where
   they enter the deck and on which stream the shuffle draws: no new stream if the fight's deck shuffle can carry
   it), the boss never reads the deck, every reference build has a winning line at 3 held (by search).
4. **Campaign hook:** `bossPick` "boss3" through the existing BOSS1b / BOSS2 wiring. `boss_pool.json` unchanged, no
   RNG draw added. Loss line: "THE WARD HOLDS. SOLACE STRIKES BACK: defend the HQ."
5. Bench assists: each class assist's effect against an incoming patient, a patient on the wheel and the HQ; state.

## Not in this drop
No change to Autoclave or the Bloom, no other boss, no art, no tuning, no new permanent cards (triage cards exist
only inside this fight; tag them `new_1201`).

## Checks and output
Own worktree under `D:/rc_tmp/boss3` (branch `boss3` off the base sha in the prompt); do not commit; `git add -N`
new files; `git diff HEAD --binary > D:/rc_tmp/boss3/full.patch`. Goldens: campaign sets pinned `boss3Proto: 0` in
sources AND generated files; existing fight / raid goldens must not change; add 3 Triage fight goldens;
`golden_port` and export README env lines gain `boss3Proto:0`. `replay_golden.js` 0 mismatches on all four sets; the
previous commit's goldens replay clean with `RC_LEVERS_CL='{boss3Proto:0}'`; both fuzzers (`G3=1`, 10 x 300) clean
with the lever on; EVERY existing fixture re-run after your last edit and exits 0 (known reds on the base, not
yours: raid, raid_plan, route); `sequence_check.json` violations 0.
New `boss3_fixture.js`: lever-0 identity against the base page; shown patients = what lands; a triage card blocks
and damages; all blocked = exactly double; triage cards gone after the fight (deck identical to before); each phase
rule; each ability on / off; preview = result on 150 random-play fights, every fight ends (state the longest); one
winning line per reference build at 3 held; campaign with `bossPick` "boss3" (held sites off, loss -> retry raid ->
second attempt, win, save / load); determinism.
Report table (no tuning): OK and STRONG decks at 0 / 3 / 5 held, 20 seeds per cell, one node process.
Docs: HQ_BOSSES.md section 3 "Prototype" paragraph (readings each marked "mine"), `boss_triage.json`, export README
"BOSS3", ENGINE_ORDER.md section AM, VS1_NEW_TONIGHT.md section "BOSS3", TAG_READS rows for every new state / step.
Do not delete untracked `tests/fixtures/` content you did not create.

## Report (under 35 lines)
The model as built (HQ health, patients, triage cards, win / loss); phases with numbers; abilities per site; new
states / step kinds; each assist's effect; readings to confirm (most consequential first); the table; replay counts;
patch path; not done.
