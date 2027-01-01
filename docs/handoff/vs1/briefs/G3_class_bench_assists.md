# G3: class bench assists (one per class, once per fight, netruns and raids)

Browser prototype task (NOT Godot). SOURCE OF RECORD: `docs/handoff/vs1/sheets/effects_by_class_2026-12-01.html`
(round 3; sections "Bench assists: one per class", "Bench majors", the TRAINER row). Rulings: `docs/DECISIONS.md`
"Designer review of the effects-by-class sheet, round 1" (bench majors modify the bench helper; TRAINER netrun
"benched units can be used twice instead of once") and "... round 2" (2B: each class has ONE fixed bench assist, the
same for all its operatives). State of the build: `tools/proto_web/export/ENGINE_ORDER.md` sections AC to AF, export
README "G1" to "G2", briefs `G1_talent_wheel2.md`, `G1c_talent_raid_lines.md`, `COMMON.md`. Budget: 180 minutes
wall. Page version: next after the base. NO win-rate benches: correctness checks only. A replay set takes about 4
minutes, the export about 12: full export ONCE at the end, one process at a time.

## Master lever `assist2` (CL, 1; 0 = the base page exactly). Numbers below are levers too.
1. **The rule.** Every BENCHED operative (alive, on the roster, not the runner in a netrun / not active in the raid)
   offers its class assist ONCE per fight (each street fight; each raid). Using an assist is a free move: it does not
   end the turn, costs no energy and no credits. One button per benched operative on the fight screen and on the raid
   screen, showing name, class and the line; spent ones are dimmed. Operatives that cannot help (dead, on a pinned
   site if the page has that state: say what you chose) show why in one short line.
2. **The four assists** (netrun | raid):
   SAPPER: put a TIME BOMB on one corp wedge, free | drop a mine on any node.
   HACKER: disable one corp wedge for a turn | jam every unit on one node for 2 ticks.
   GUNNER: deal 4 to one corp wedge | one shot of 4 at any unit in sight.
   FIXER: put 4 GUARD on one of your wedges | fully mend one barricade.
   Reuse the page's existing TIME BOMB, disable, GUARD, mine, jam and mend code paths (state which); the hit of 4 is a
   payload-type hit for shields / damage types (say which type you gave it). Netrun assists respect the page's
   targeting rules (sealed / quarantined wedges; state them). Raid assists: say WHEN they may be used (planning
   only, or between rounds) and list it as a reading; "in sight" = the page's existing line-of-sight / range rule
   from any stationed operative (say which).
3. **Moves**: `assist:OID@TARGET` in fights and raids; legal lists; preview = result (the forecast shows the assist's
   effect before it is confirmed, the same exact-forecast rule as payloads). Bots: fixed rule, stated (default: use
   each assist at the first legal moment on the best target by the page's existing scoring, ties by id).
4. **Bench majors, "its bench assist also"** (today data only, `needs: "assists"`): MENDER's assist also mends 2 on
   your weakest wedge (netrun) or weakest barricade (raid); BANKER's also makes your next payload free (netrun) or
   your next Resupply buy cost 2 less (raid); FAST LEARNER's also draws 1 payload (netrun) or gives one operative
   one more action this round (raid). Ties by lowest index / id.
5. **TRAINER netrun**: each bench assist can be used twice in a fight instead of once (the TRAINER must be the
   runner or benched? Read the sheet row and the wheel2 rule for where a major acts; state the reading).
6. **Lists**: the fight and raid "active from talents" lists gain the bench rows (assist line, uses left).
7. **Scope check**: implants and doctrines do not touch assists in this drop (no "bench implants" yet).

## Checks and output
Own worktree under `D:/rc_tmp/g3` (branch `g3` off the base sha in the prompt); do not commit; `git add -N` new
files; `git diff HEAD --binary > D:/rc_tmp/g3/full.patch`. Goldens: campaign sets pinned `assist2: 0` in sources AND
generated files; fight / raid goldens must not change; `golden_port` and export README env lines gain `assist2:0`.
`replay_golden.js` 0 mismatches on all four sets; the previous commit's goldens replay clean with
`RC_LEVERS_CL='{assist2:0}'`; both fuzzers 10 x 300 clean with the lever on and the assist moves reachable; every
existing fixture exits 0 (pin `assist2` 0 only where a fixture needs it, and say where). New `g3_fixture.js`:
lever-0 identity against the base page; per class and mode one A/B check through the real engine; once per fight
(twice with TRAINER); the three bench-major riders; preview = result on 200 random fights and 200 random raids with
assists used at random legal moments; list = effects applied. Data: `assists.json` (class, netrun / raid line, numbers,
`new_1201: true`), talents rows lose `needs: "assists"` where built. `TAG_CENSUS.md` regenerated if tags moved;
export README "G3"; ENGINE_ORDER.md section; `docs/design/v2/VS1_NEW_TONIGHT.md` section G3.
Do not delete untracked `tests/fixtures/` content you did not create.

## Report (under 35 lines)
Per assist and rider: built / not, the code path reused, readings to confirm; replay counts; patch path; not done.
