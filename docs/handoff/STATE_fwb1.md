# FWB1 state: four-wedge core part 1 (handoff list for FWB2)

Done: import (tools/import_fw, content/fourwedge), FwRng / FwWedge / FwState / FwContent / FwFight (setup, corp script, advance with enrage, settle, digest, from_digest), golden harness tests/unit/test_fwb1_golden.gd. Export @ 5310523c9.

Golden steps (28 fights, 502): start digests 28/28 equal; wheel-turn (advance) steps replayed from the step's own board 93/93 equal.
Pending for FWB2 (409):
- 362 card plays: `FwFight` has no play(); every card effect (ENGINE_ORDER B, buff / now / power) is missing. SURGE cost is `cost_x`.
- 28 fight-ending SEND IT and 19 SEND IT whose following wheel turn needs a resolve-written field (PROBE buff, SPOILS / RECYCLE power): need `resolve` (ENGINE_ORDER C: order, activate, doAct, brk, late step, tick, settle use is in place).
- from_digest cannot return `reveal`, wedge `max` for walls, or immunities; FWB2's own replay needs the resolver to carry them.
Then FWB2 replays every step from the previous digest of its own state, not the golden's.
