# The first run's guided fight has a place; the first night and practice are in the joined game

Branch `claude/helper-firstnight` at d4a6c74e7. It holds doors 96e4d0f27 and the hub's batch 26 (814cab38e).

- `films/start/first_start.mp4` (77 s): **from the title through the guided fight, won, to the first fight of the run's own**
- `films/start/first_fight_house.mp4`: only the way in, and from VICTORY on
- `films/start/first_fight_skipped.mp4`: left by SKIP GUIDE
- `films/start/house.jpg`: the way in, the fight, the ring it was won with, the street after it
- `later_start.mp4`, `practice.mp4`, `practice_left.mp4`, `four.jpg`: from the round before, older than batch 26 and with the old small tag

## The guided fight (was: black, with a hard cut)
- It has a house of its own, the first of the street, before the run's own rooms. In by the window, the ring on the door, out into the same street; the pencil's ways to the first three rooms begin at that house. No cut.
- Why the street and not our own room: every flight was there already, and the fight comes after JACK IN.
- Won, the ring breaks and the store behind it stands open, as after every fight; nothing is given, because this fight pays nothing. Skipped or lost, the door stays shut. The house counts as walked in every case.
- Rules, seeds and saves are untouched: the house exists in the picture only (`RunOnStreet.DOOR`).

## Found on the way, mended for every fight in the street
The ring that broke after a win was the one from before the last turn, with its TAKE marks. In the guided fight the whole page also turned white for about 0.3 s. Both had one cause (`BStage._ring_now`). After it, one guided and one ordinary won fight were filmed: clean. A lost one was not filmed.

## The two small ones
- END THERE's ring no longer covers the S of SOLACE HQ.
- PRACTICE is larger (0.85 instead of 0.5) and beside the enemy's name, off the wheel. It is seen at the start of `practice_left` only in my own check film, not in the films here.

## Checks
- Parse, schema smoke, content validation: pass.
- Selected against the hub, -j 2: 180 scripts, 1312 tests, 0 failing, 3 pending: PASSED. `test_no_bare_id_sort` and `test_visual_lint_static` run on their own as well: pass.
- New test: `test_b_stage`, the guided fight skipped and won.
- Flash limit (25 %): first_start light 14.9 %, red 0.2 %.

## Not mended
- When the game is left, our house's wall stays a little paler than the houses round it.
- After JACK IN the $0 beside MARKET stays a moment longer than the two stickers. Not from here.

## For joining
- `scripts/ui/b/b_stage.gd` and `scripts/ui/rooms/run_on_street.gd` are changed; doors knows.
- docs/CURRENT.md: a new row, "The guided first fight".
- Waiting, not started: BOOMERANG's red signs in the foam, BLIND PANIC's empty loop (you gave the next round to others).
