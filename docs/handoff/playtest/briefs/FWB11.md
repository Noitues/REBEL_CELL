# FWB11 (B5a): four-wedge core sync to export v20 - talents and implants as fight rules

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-fw @ 110bdf201 (FWB10). Continue on port-fw. Pattern: FWB4 / FWB5 commits + DECISIONS entries.
Export: claude/four-wedge-proto-abf076 @ edcf467a7, tools/proto_web/export_fourwedge (README; ENGINE_ORDER.md section G is
the spec; DECISIONS there 2026-12-07 "talents and implants in the fight": designer "use your defaults"). Read with
`git show` / `git archive`; never check that branch out. Re-run tools/import_fw; never hand-edit generated content.
What landed (four-wedge session):
1. data/talents.json: 12 signatures -> 12 families (signature names the fight's family, its card is in the starter deck),
   17 majors, 18 minors, CROSS-TRAINED rows (deck input). data/implants.json: 54 rows, ids I_ + port id. Each row: state,
   n, n2, line, hook {trigger, filters, verb, scaler} in hooks.json words (describes; the rule is section G).
2. States: FIGHT = 72 engine rules (8 majors, 18 minors, 46 implants), passed as newFight(..., {perks, holster, enBonus,
   mode}). INPUT = CROSS (deck), DEEP WELL (enBonus). SEAM = campaign only (PACK RAT, 4 bench majors). NEEDS_LINE = QUICK
   DRAW, RESONANCE, LONG SHOT. NOT_BUILT = DEAD MAN'S SWITCH. WAIT / DROP = 5 implants. Only FIGHT / INPUT are rules here.
3. data/uniques.json: all 14 NEEDS_LINE: import, never offered.
4. New state pk, tk, fk, cred, disc; the digest gains five fields BEFORE the board (README). tk.plays / tk.spent / tk.takes
   / fk.takes count in EVERY fight, so every old golden's digest changed. Fight output s.cred (HEADHUNTER, TILL).
5. Goldens NN_..._perks.json carry perks, holster, en_bonus (some cfg amp); index.json perks_proven = perks whose removal
   changes that fight. 60 fights / 1106 steps in all.
6. New event kind ["perk", -1, "", 0] (TRACKER at the start of SEND IT).
Items:
1. Import + schema (talents / implants / uniques data, perk state on each row; schema_smoke + DECISIONS line per change).
2. Rules per section G: the 72 FIGHT perks + the two INPUT ones, through FwFight's new inputs; digest + event per the README.
3. Golden: 60/60 end states, 1106/1106 steps, each under its perks / holster / en_bonus / cfg. Test perks_proven: removing
   each listed perk changes that fight's end digest. Forecast = result still holds with perks.
4. Fix what the new digest / state breaks in the existing four-wedge tests and the scene (FwWheelModel, FwSenditPlayer
   should ignore or pass through the "perk" event; no view work beyond keeping them green).
5. DECISIONS "2026-12-07 FWB11". The street seam (FWB9) is NOT changed here: B5b wires the operative's talents into perks.
Owns / Not: as FWB5 (+ item 4's minimal view pass-through). Not: street_session / FwStreetAdapter (B5b).
Done when: `check.py pre --base 110bdf201` green; test_fwb1_golden, test_fwb4_status, test_fwb5_medic, test_fwb10_modes,
test_fwb7_*, test_fwb8_*, test_fwb9_* and the new perk tests pass.
Stop when: 2.5 h or 140k context -> commit, HANDOFF with the perks done / left. A golden that disagrees after 2 attempts:
report fight, step, field, perk; continue with the others.
Report: the RESULT block of common.md, <= 15 lines.
