# BOSS1: AUTOCLAVE HQ boss, playable browser prototype (designer 2026-11-30, overnight)

Browser prototype task (NOT Godot). Read `docs/design/campaign_b/HQ_BOSSES.md` (section 1 and the header),
`docs/design/campaign_b/PORT_SPEC.md` section 18, `docs/handoff/vs1/briefs/COMMON.md`, and how the current boss stub
and the dev fight scenarios work in `tools/proto_web/campaign_auto.html` (reference decks: `refDeck`, scenarios
`ref-<build>-<band>-boss`). Budget: 180 minutes wall. Page version: next `-N` after the base page's.

## What to build
A dev fight scenario group "HQ boss: AUTOCLAVE" in the main page, played with the real fight engine, real cards and
the reference decks. NOT wired into the campaign: the campaign's HQ fight stays the stub. Master lever `bossProto`
(CL, 1; 0 = the scenarios are hidden and no new code path runs; every existing golden replays unchanged at 1 and 0).

Rules (designer's words are in HQ_BOSSES.md; where it is silent, pick the simplest reading and list it):
1. **Barrier.** A fixed barrier between the two wedges at 3 o'clock; it never moves. When the wheel turns, a wedge
   that crosses it is cleansed: every status, mark and buff on it is removed, on both sides (the player's marks and
   virus on corp wedges, plating and buffs on the player's wedges, and the corp's own buffs and shields). Shown on
   the wheel; the forecast names what the next turn's crossing will strip.
2. **Quarantine.** A set of wedges is outlined a turn ahead; at turn end they are sealed (no one can target them,
   they do not act). Fixed order, no rng.
3. **Three phases on one wheel**, changing in place at integrity thresholds or wedge counts (your choice, shown):
   phase 1 one barrier, two wedges outlined, seals last one turn; phase 2 the outline order is readable three turns
   ahead, seals last two turns, a sealed corp wedge repairs a little each turn; phase 3 a second barrier at 9 o'clock
   then a third at 12, quarantine grows to four then six wedges, and the core can only be damaged while it is in the
   open (unsealed) part of the wheel.
4. **Five abilities, one per tier 3 site.** Held site = ability OFF. A panel on the fight screen (and a start option)
   with five toggles named after five tier 3 sites, so the designer can play with 0-5 sites held: a second barrier
   from the start | seals last one turn longer | a cleansed corp wedge regains half its integrity | sealed corp
   wedges repair twice as fast | the barrier defuses the player's delayed charges. Default: three sites held (which
   three is fixed and shown).
5. **Standing rules.** Fixed script (opening, loop, enrage), no rng beyond what the screen shows, exact forecast
   (preview = result), the boss never reads the player's deck, no unavoidable health loss on any turn.
6. **Bench assists**: stub only if cheap (one button per benched class, one use: GUNNER burst at the wedge under a
   pointer, HACKER cancels one corp action this turn, SAPPER plants a charge, FIXER repairs or redraws); otherwise
   leave them out and say so. Losing the fight and the retry raid are out of scope.
Use existing state and step kinds where they exist (seals, the CHARGED state and `charge.detonate` hook, statuses);
list every new step kind or state as a new mechanic. All numbers are levers with a `boss1` prefix.

## Tuning target (measure, small moves only)
Bench: every reference build, OK and STRONG bands, 30 seeds, with 0, 3 and 5 sites held. Aim: OK deck mean about
85-90 % with 3 sites held, clearly harder at 0 and easier at 5; STRONG at least 95 % with 3. Report the table by build
(a build far below the others is a finding, not something to tune around tonight).

## Checks and output
Own worktree under `D:/rc_tmp/boss1` (branch `boss1` off the base sha in the prompt); do not commit, do not switch
the game-v2 worktree's branch; `git add -N` new files; `git diff HEAD --binary > D:/rc_tmp/boss1/full.patch`.
`replay_golden.js` 0 mismatches on all four sets (main, `data/golden/campaigns_layout`, `data/golden/campaigns_gap0`
with `RC_LEVERS_CL='{gap1129:0}'`, `golden_port` with the README env line plus `bossProto:0`); no existing golden
changes; add 2-3 fight goldens for the new scenarios (0 and 3 sites) and a fixture that checks the barrier cleanse
and the quarantine order. Both fuzzers clean. Export: the boss plan and its levers as data (`boss_abilities.json`
rows for the five abilities with their template tags, a new `boss_autoclave.json` for phases / barrier positions /
quarantine order), README "BOSS1" section, ENGINE_ORDER.md section. `docs/design/campaign_b/HQ_BOSSES.md` section 1
gets a "Prototype (build id)" paragraph: what was built, the numbers, the readings you chose.
Open the scenario in a browser (preview of the page) and play at least five turns by clicks to check that the
barrier, the outline, the toggles and the forecast draw and that the console is clean; say what you saw.

## Report (under 40 lines)
How to open it (exact clicks), rules as built, readings you chose, new mechanics, levers, the win table by build x
band x sites, replay counts, the browser check, patch path, not done.
