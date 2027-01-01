# G1c: the talent raid lines left, the raid "active from talents" list, two pick moves

Browser prototype task (NOT Godot). Finishes G1 / G1b (`docs/handoff/vs1/briefs/G1_talent_wheel2.md`,
`G1b_talent_netrun_forms.md`: their rules, readings and checks apply). SOURCE OF RECORD:
`docs/handoff/vs1/sheets/effects_by_class_2026-12-01.html` (round 3). State of the build:
`tools/proto_web/export/ENGINE_ORDER.md` sections AC, AD and the export README "G1" / "G1b" sections. Budget: 180
minutes wall. Page version: next after the base. NO win-rate benches. Everything inside lever `wheel2`.
A replay set takes about 4 minutes, the export about 12: full export ONCE at the end, one process at a time.

## Build, in this order
1. **Raid lines of the majors**: QUICK DRAW (acts on tick 0, before the corp moves; the old extra tick-1 action is
   gone for wheel2 operatives), CHAIN RUNNER (after it kills a unit it acts once more at once; state the cap per tick
   so it cannot loop: once per kill, the extra action cannot itself trigger another), OVERRIDE (when a jam wears off
   a unit, that unit takes 3), FORTIFIER (a barricade next to it cannot be broken in round 1: it stops at 1
   integrity), TRAINER (one more option whenever you choose an upgrade: say exactly which offers count; raid-side
   Resupply and weapon offers at least).
2. **Raid lines of the minors**: EDGE (its first hit each round +1), RELAY (devices it stands next to reach +1),
   STAR POWER / TRACER / ACID / SPIKE (what the signature hits is left EXPOSED / MARKED / loses 1 armor / is slowed;
   use the C6 unit states where one fits: say which), and any other minor row of the sheet whose raid cell still
   runs the pre-wheel2 effect with a different number: list each with sheet text vs built.
3. **Raid "active from talents" list**: per stationed operative, name + raid line (+ the netrun line dimmed), same
   component as the fight list; sticker text on the operative page shows the current mode's line first.
4. **SECOND HOLSTER pick**: a move on the operative page that chooses the payload that always starts in the opening
   hand (stored on the operative; default = first deck payload by id; bots keep the default). The fight shows it.
5. **MENDER "of your choice"**: after any netrun or raid a benched MENDER repairs 1 /root integrity on the wedge the
   player picks (a pick move when more than one wedge is cracked; bots pick the lowest index; no cracked wedge = no
   move). BANKER and FAST LEARNER after "any netrun or raid" as the sheet says (FAST LEARNER: each operative that
   took part gains 1 XP).
6. **Sheet differences G1b reported, to resolve as follows**: AP ROUNDS netrun text becomes what is built ("your
   payload hits ignore shields, ADAPT and dampening on corp wedges") in data and on the sticker; GHOST netrun text
   becomes "a disabled corp wedge cannot counterattack" (drop the second clause); CROSS-TRAINED forms stay as G1b
   built them, each with its own one-line text in data.

## Checks and output
Own worktree under `D:/rc_tmp/g1c` (branch `g1c` off the base sha in the prompt); do not commit; `git add -N` new
files; `git diff HEAD --binary > D:/rc_tmp/g1c/full.patch`. All checks of the G1 brief; `g1_fixture.js` gains one
A/B check per raid line built here through the real raid engine, preview = result on 200 random raids with random
full wheels, raid list = effects applied, the two pick moves (legal list, apply, bot default), CHAIN RUNNER cannot
loop. No fight / raid / campaign golden may change (campaign sets stay pinned `wheel2: 0`); replay 0 mismatches on
the four sets; `lever_fingerprint` with `wheel2:0` unchanged against the base page (38cf8975); both fuzzers 10 x 300
clean with the lever on and the new moves reachable. `talents.json` / `talent_wheel2.json` texts = the sheet's lines
(or the resolved text of item 6). Export README "G1c"; ENGINE_ORDER.md section.

## Report (under 35 lines)
Items completed; per line that differs from the sheet: sheet text, built, why; replay counts; patch path; not done.
