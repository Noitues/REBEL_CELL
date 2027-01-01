# G1: the talent wheel as ruled (signature + 3 majors + 6 minors) and every talent effect

Browser prototype task (NOT Godot). SOURCE OF RECORD for every effect line: `docs/handoff/vs1/sheets/
effects_by_class_2026-12-01.html` (round 3; read its tables as data: sections "Signatures", "Majors", "Bench majors",
"Minors"). Rulings: `docs/DECISIONS.md` entries "Designer review of the effects-by-class sheet, round 1" and
"... round 2" (grep the headings). Also read `docs/handoff/vs1/briefs/V54_talent_wheel.md` (the wheel being
replaced), `docs/handoff/vs1/briefs/C2_talents_both.md` (the scaffolding being retired), `tools/proto_web/export/
ENGINE_ORDER.md` sections N and Y, `docs/handoff/vs1/briefs/COMMON.md`. Budget: 240 minutes wall. Page version: next
after the base. NO win-rate benches (designer B6): correctness checks only.
Designer rules that bind: "I want each talent, implant, and such to have a unique effect on the game"; talents are
the OPERATIVE (its signature, its behavior in netruns, in raids, on the bench); majors are rule changes, minors are
pluses (+1 number, +1 reach, +tag); no adjacency; exact forecast (preview = result); the corp never scales off the
player's build; no unavoidable health loss; one short line per effect; US English.

## Master lever `wheel2` (CL, 1; 0 = the base page exactly)
With `wheel2` 1 the C2 scaffolding is off (treat `c2Net`, `c2Raid`, `benchTalentPct` as 0; `talentBoth` stays for the
tags) and the V54 adjacency rules are off (minor boosts, W_CHAIN seam).

## Build, in this order (hand back what is complete if the budget ends; each step must leave every check green)
1. **Wheel shape.** Core = signature (level 2, pick 1 of the class's 3). Inner thick ring = 3 MAJOR slots. Two outer
   thin rings = 3 MINOR slots each. Levels 3, 4, 5 each give a sheet of 1 major + 2 minors (so a full wheel is 3 + 6).
   A sticker goes in any free slot of its kind; position has no effect. Full ring: the sheet is still offered, place
   over an old sticker or discard (the V59b rule). View: the smallest workable wheel, thick ring / thin rings.
   Data: `talent_wheel_config.json` gains the new ring kinds; `talents.json` rows keep ids where the name survives;
   retired ids carry `retired_wheel2: true`; new ids carry `new_1201: true`. Give the id map (old -> new) in the report.
2. **Signatures (12).** Raid form = today's. Netrun form = the sheet's line, in the real fight engine, for the runner
   that holds it. Each signature exposes ONE number and ONE reach in data (`sig_n`, `sig_reach`) for minors to add to.
3. **Majors (14 + 3 bench).** Each line of the sheet, both modes. CROSS-TRAINED is twelve stickers, one per signature,
   never offered to that signature's own class; it gives the named signature at half strength (state the rounding).
   EXECUTIONER + DEADSHOT on one operative: threshold 3. Lines that need bench assists (TRAINER netrun, the "its
   bench assist also" column of the bench majors) are DATA ONLY here (`needs: "assists"`), built in G3; TRAINER raid
   ("one more option whenever you choose an upgrade") and the three "while benched" rules are built now.
4. **Minors (18).** Six add to the signature (+1 `sig_n`, +1 `sig_reach`, +tag on what the signature hits); twelve
   add to the operative, both modes, as the sheet says. Same minor twice on one wheel stacks.
5. **"Active from talents" list.** In a fight and in a raid, one compact list of the lines that apply right now from
   the runner's / each stationed operative's wheel (name + the short line), so the player never opens four places.
6. Bots: pick by raid power as today, place in the first free slot; say what changed.
Where a sheet line is ambiguous against the engine (what "behind" a wedge is, what "one wedge further" is from, what
counts as a signature "hit"), take the simplest reading, implement it, and LIST it in the report as a reading to
confirm. Do not invent effects that are not on the sheet.

## Checks and output
Own worktree under `D:/rc_tmp/g1` (branch `g1` off the base sha in the prompt); do not commit; `git add -N` new files;
`git diff HEAD --binary > D:/rc_tmp/g1/full.patch`. Goldens: campaign sets pinned `wheel2: 0` in sources AND
generated files (main 7, `campaigns_layout`, `campaigns_gap0`); fight / raid goldens built from reference scenarios
must not change (reference crews keep their recorded wheels under `wheel2` 0; say how scenarios pin it); `golden_port`
and export README env lines gain `wheel2:0`. `replay_golden.js` 0 mismatches on all four sets (port set with the full
README env line); the previous commit's goldens (git archive) replay clean with `RC_LEVERS_CL='{wheel2:0}'`; both
fuzzers 10 x 300 clean WITH the lever on (wheel moves included); `tag_check.js`, `tag_reads_check.js`, `c1`, `c2`,
`c4`, `c5`, `c6`, `boss1`, `charge`, `wheel` fixtures exit 0 (pin `wheel2` 0 where a fixture tests the old wheel);
`sequence_check.json` violations 0; new `g1_fixture.js`: lever-0 identity against the base page; one check per
signature per mode; one per major per mode; one per minor; CROSS-TRAINED never offered to its own class; preview =
result in 200 random raids and forecast = result on every END TURN of 200 random fights with random full wheels; the
active list equals the effects applied. Export README "G1" section; ENGINE_ORDER.md section for where each talent
hook runs. Do not delete untracked `tests/fixtures/` content you did not create.

## Report (under 45 lines)
Steps completed; the id map; the readings to confirm; anything on the sheet that could not be built and why; replay
counts; patch path; not done.
