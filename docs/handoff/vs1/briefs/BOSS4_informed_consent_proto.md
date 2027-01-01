# BOSS4: INFORMED CONSENT, a playable HQ boss prototype

Browser prototype task (NOT Godot). Read first: `docs/handoff/vs1/briefs/COMMON.md`,
`docs/design/campaign_b/HQ_BOSSES.md` (the header, sections 1 to 3 with their "Prototype" paragraphs as worked
examples, section 4 INFORMED CONSENT = the design of record), the designer's words in `docs/DECISIONS.md` (grep
`5. Informed Consent:`, `4. Informed Consent offers: B`, `Informed Consent: Yes.`),
`docs/handoff/vs1/briefs/BOSS3_triage_proto.md` (the method this drop repeats exactly), export README "BOSS3",
"BOSS2", "BOSS1b", `tools/proto_web/export/ENGINE_ORDER.md` sections AK to AM, `boss3_fixture.js`.
Budget: 210 minutes wall. Page version: next after the base. NO tuning (B6): the measured table is a report only.
A replay set takes about 4 minutes, the export about 12: full export ONCE at the end, strictly ONE node process at a
time (docs and edit scripts included; do not start long count reports like g4_counts). This checkout is CRLF: run
the export on an LF copy (`HTML=D:/rc_tmp/boss4/page_lf.html node tools/proto_web/export/export_proto.js`).

## What to build, lever `boss4Proto` (CL, 1; 0 = the base page exactly: no scenario, no new state)
1. **The fight**, real fight engine, real cards, the reference decks, dev scenario group "HQ boss: INFORMED CONSENT"
   (`boss4-<build>-<ok|strong>-h<0|3|5>`), as section 4 says. Designer: "first we need to punish the player, and
   have the Boss provide trade offs to reduce the punishment but at the cost the final phase is stronger"; "Make
   sure we get 5+ punishments, and only ever get 3 helps (randomly from the 5+ list)".
   - Six conditions, all applied to the player when the fight opens, all shown: SHORT HAND, COPAY, SEDATION, RINSE,
     RESTRAINT, PAPERWORK, each built from existing engine rules where one exists (list what is new). The FORM card
     exists only in this fight (`new_1201`). None is a forced health loss.
   - Each tier 3 site held removes one condition before the fight (site -> condition mapping fixed, A3..E3 in the
     order of the list; the sixth condition has no site, so at least one is always live).
   - Offers: the three liftable conditions are drawn at fight start from the conditions still live after the sites
     pruned the list (ruled: "don't determine the conditions lifted till fight start"), each revealed only when it
     is offered. Fewer than three live = that many offers (confirmed). The draw is the ONLY randomness: one draw
     sequence on the fight's existing stream at a stated position (state it; ties by condition id); the forecast and
     a save / load mid-fight must reproduce it.
   - An offer is a choice on the player's turn: ACCEPT (the condition is lifted now; the final phase gets stronger)
     or DECLINE (nothing changes). Accepting or declining costs no health and no action.
   - Phase 1 Diagnosis, offer 1 at its end. Phase 2 Treatment, offers 2 and 3 at fixed turns. Phase 3 The bill:
     each accepted help adds one wedge that must die last and brings the enrage one turn sooner. "Must die last" on
     this wheel is the first reading to settle: propose the simplest rule with the existing SEALED / protection
     states (for example: a billed wedge cannot be damaged while any other corp wedge stands), mark it "mine".
   - Win = owning every wedge (the Autoclave school), unless the design clearly needs otherwise: say which.
   - Numbers: levers with a `boss4` prefix, placeholders beside the other bosses'.
2. **Standing rules.** Fixed script apart from the one stated draw, exact forecast (preview = result) for every
   condition and for both answers to an open offer, the boss never reads the deck, no unavoidable health loss, every
   reference build has a winning line at 3 held (by search; the search must consider accept and decline).
3. **Campaign hook:** `bossPick` "boss4" through the existing wiring. `boss_pool.json` unchanged, no campaign RNG
   draw added. Loss line: "CONSENT WITHDRAWN. SOLACE STRIKES BACK: defend the HQ."
4. Bench assists: each class assist's effect under each condition (for example SEDATION and a sleeping wedge); state.

## Not in this drop
No change to the other three bosses, no other boss, no art (one-line look notes, no people), no tuning, no new
permanent cards.

## Checks and output
Own worktree under `D:/rc_tmp/boss4` (branch `boss4` off the base sha in the prompt); do not commit; `git add -N`
new files; `git diff HEAD --binary > D:/rc_tmp/boss4/full.patch`. Goldens: campaign sets pinned `boss4Proto: 0` in
sources AND generated files; existing fight / raid goldens must not change; add 3 fight goldens (at least one loss
and one with an accepted offer); `golden_port` and export README env lines gain `boss4Proto:0`. `replay_golden.js`
0 mismatches on all four sets; the previous commit's goldens replay clean with `RC_LEVERS_CL='{boss4Proto:0}'`;
both fuzzers (`G3=1`, 10 x 300) clean with the lever on; EVERY existing fixture re-run after your last edit and
exits 0 (known reds on the base, not yours: raid, raid_plan, route); `sequence_check.json` violations 0.
New `boss4_fixture.js`: lever-0 identity against the base page; each condition does exactly what its line says and
stops when lifted; 0 / 1 / 3 / 5 sites held -> the right conditions and the right number of offers; the offer draw
is the same for the same seed and differs across seeds; an offer is hidden until offered; accept and decline both
match their preview; each accepted help = one more billed wedge and enrage one turn sooner; FORM cards gone after
the fight; preview = result on 150 random-play fights, every fight ends (state the longest); one winning line per
reference build at 3 held; campaign with `bossPick` "boss4" (loss -> retry raid -> second attempt, win, save /
load at an open offer); determinism.
Report table (no tuning): OK and STRONG decks at 0 / 3 / 5 held, 20 seeds per cell, and the share of searches that
accept 0 / 1 / 2 / 3 offers; one node process.
Docs: HQ_BOSSES.md section 4 "Prototype" paragraph (readings each marked "mine"), `boss_consent.json`, export README
"BOSS4", ENGINE_ORDER.md section AN, VS1_NEW_TONIGHT.md section "BOSS4", TAG_READS rows for every new state / step.
Files the export needs for a new fight-only card (`ops/vocabulary.json`, `ops/cards.ops.json`) and a bench script
under `tools/proto_web/balance/` are allowed. Do not delete untracked `tests/fixtures/` content you did not create.

## Report (under 35 lines)
Each condition as built (one line each, what is new); the site mapping; the offer draw (stream, position); the bill
rule; new states / step kinds; assists; readings to confirm (most consequential first); the table; replay counts;
patch path; not done.
