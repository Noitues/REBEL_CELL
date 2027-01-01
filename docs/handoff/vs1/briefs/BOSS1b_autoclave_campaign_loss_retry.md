# BOSS1b: Autoclave in the campaign, losing it, the Heat 100 retry raid, bench assists in the boss fight

Browser prototype task (NOT Godot). Read first: `docs/handoff/vs1/briefs/COMMON.md`,
`docs/design/campaign_b/HQ_BOSSES.md` section 1, `docs/handoff/vs1/briefs/BOSS1_autoclave_proto.md` and
`FX1_autoclave_rulings_tag_reads.md` (what exists: a dev fight scenario, levers `bossProto`, `boss1Ruled`; the
campaign's HQ fight is still the stub), export README "BOSS1", "FX1", "G3", "G4", ENGINE_ORDER.md (the boss section
and the last section AJ). Rulings in `docs/DECISIONS.md`: grep `B4 B`, `B5 "Kinda want`, `P2:`, `P3:`, `R6 "Heat 100`
and the 2026-12-01 entry "Designer rulings on the wheel / doctrine / implant / assist readings" (assists are NETRUN
ONLY, once per fight, everyone except the runner can assist).
Budget: 180 minutes wall. Page version: next after the base. NO win-rate benches (B6), no raid tuning (B3):
correctness checks only. A replay set takes about 4 minutes, the export about 12: full export ONCE at the end,
strictly ONE node process at a time (no second process for docs scripts). This checkout is CRLF: run the export on an
LF copy (`HTML=D:/rc_tmp/boss1b/page_lf.html node tools/proto_web/export/export_proto.js`).

## What to build, lever `boss1Camp` (CL, 1; 0 = the base page exactly: the HQ fight is the stub)
1. **The HQ fight is AUTOCLAVE.** With the lever on, the campaign's final HQ fight runs the existing Autoclave fight
   (as ruled in FX1) instead of the stub. Core rule B4: each tier 3 site the player HOLDS when the fight starts
   switches off one boss ability, the fixed mapping the prototype already has; read the real held sites instead of
   the dev default, and show which abilities are off before the fight starts (the HQ approach page; short labels).
2. **Bench assists in the boss fight.** The G3 / G4 assist rule applies unchanged (one per class, once per fight,
   everyone except the runner). Every assist must have a defined effect against the boss's own pieces (barrier,
   quarantined wedges, the core): state each, exact forecast holds. No boss-only assist is added.
3. **Losing the boss fight** (B5): no campaign end and no "netrun back in". The runner is lost like in any lost
   netrun (standing ruling: runner loss is permanent; overnight default, flag it), the boss is restored to full, and
   an immediate **retry raid** starts: a Heat 100 raid on the HQ built by the existing Heat 100 raid builder plus
   `retryWaveAdd` 1 more wave and every wave `retryWavePct` 125 % of its unit count (P3: "not only another wave,
   but also tune each wave to maybe have more in it"; round up; ties by unit id). No raid slot is added; the player
   plans it like any raid.
   - Raid held (HQ integrity above 0): the player gets another boss attempt with another operative (a normal HQ
     approach; shops between as the campaign already allows). No operative left = campaign lost.
   - Raid lost (HQ integrity 0): campaign lost.
   - Each further boss loss repeats this; the retry raid does not grow again (state it; lever `retryStack` 0).
   - The loss screen says in one line what happens next ("AUTOCLAVE HOLDS. SOLACE STRIKES BACK: defend the HQ.");
     no wall of text.
4. Winning the boss fight wins the campaign as the stub does today (same end state fields, so saves and the bot keep
   working). The campaign bot must be able to play the fight, the loss and the retry raid (it may play badly).

## Not in this drop
No change to the Autoclave fight rules themselves, no new boss, no tuning, no art, no new corp units. The other four
bosses and "one boss picked at random per campaign" come later.

## Checks and output
Own worktree under `D:/rc_tmp/boss1b` (branch `boss1b` off the base sha in the prompt); do not commit; `git add -N`
new files; `git diff HEAD --binary > D:/rc_tmp/boss1b/full.patch`. Goldens: campaign sets pinned `boss1Camp: 0` in
sources AND generated files; fight / raid goldens must not change; `golden_port` and export README env lines gain
`boss1Camp:0`. `replay_golden.js` 0 mismatches on all four sets; the previous commit's goldens replay clean with
`RC_LEVERS_CL='{boss1Camp:0}'`; both fuzzers (`G3=1`, 10 x 300) clean with the lever on; every existing fixture
exits 0 (known reds on the base, not yours: raid, raid_plan, route). New `boss1b_fixture.js`: lever-0 identity
against the base page; a scripted campaign reaches the HQ and the Autoclave fight starts with the abilities of the
held tier 3 sites off (0, 1, 2, 3 sites held); each class assist used in the boss fight, preview = result; a forced
loss -> runner gone, boss full, retry raid has exactly one more wave and ceil(1.25 x) units per wave vs the plain
Heat 100 raid of the same seed; raid held -> second attempt playable and winnable -> campaign won; raid lost ->
campaign lost; no operative left -> campaign lost; save / load at each of those points; determinism; 3 full bot
campaigns to an end state with no throw. Docs: HQ_BOSSES.md section 1 (a "Campaign" paragraph), export README
"BOSS1b", ENGINE_ORDER.md section AK, VS1_NEW_TONIGHT.md section "BOSS1b" with readings to confirm.
Do not delete untracked `tests/fixtures/` content you did not create.

## Report (under 30 lines)
The site -> ability mapping as read; each assist's effect on the boss; the loss / retry flow as built with the wave
numbers of one example seed; readings to confirm; replay counts; patch path; not done.
