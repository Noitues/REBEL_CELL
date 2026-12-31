# e5e9d4491: FINISHED (31 December)

Hub batch 18 (e97eec75) is merged. It is ready to join.

- **A click while something plays** ends it and takes the trap under the pointer. In "two" both clicks work at the first try (1.8 and 4.9 s). My first version still failed during the opening although its test passed; the film showed it, both are mended.
- **STEP stays clear** of the sprung sticker, tested at 1280 and 1920. Film `bh3_step_clear.mp4`.
- **KEEP NOTHING** as in the browser. Three rows of CURRENT.md changed.
- **The late, hard raid:** `raid_late.json`, 71 frames, four crew, five traps and the roadblock, three groups, a commander, up to 22 enemies out. Film `bh3_late.mp4`. It plays through to its end.
- **Tests:** 16 scripts (252 tests) on the final code, 0 failing; schema smoke passes. The full suite was not run.
- **My mistake:** `bh3_late.mp4` first went up with 20 MB, over the limit of 15. It is replaced; the large one stays in the history of this branch.

**What cannot be read at a glance** (table L1-L7 in `docs/storyboards/raid/PLAYED_BY_HAND.md`, picture `films/late_crowd.png`). For Walls:
1. Three or four kinds on one corner lie over one another; the commander does not stand out.
2. The small number: which symbol does it count?
3. Violet = walking back the wrong way, and nothing says so.

Mine, small, not mended yet: the yellow ring covers symbols (L4), the route breaks at the crew's beacon (L5), the group's ring lies on a roadblock (L6), a laid trap's sticker under STEP after a container (L7).

**Question:** shall I mend L4-L7 now, or wait for the new symbols of Walls? I would do L5-L7 now and L4 with the symbols, and begin so unless you say otherwise.

---

# cityraid: reports, newest first

## 2026-12-31, finished: efafaae71 (claude/helper-cityraid)

A to F, 9 and 16 are done; the hub up to batch 16 (52ee207f2) is merged in. Batches 17 and 18 are not.

**State of the five raids**, played by hand on the new ground: `docs/storyboards/raid/PLAYED_BY_HAND.md`, second round; films `films/bh2_*.mp4`.
- 19 of 20 points changed, 10 left as agreed. "hand" reaches the same step in 26 s instead of 31.
- Found and mended: after the last event the camera went over the map to the door; REROUTE stayed in hand after STEP; tags of the held over empty ground at the door.
- World's ground: the board reads well on it in all five.

**Still there**
- A click on a trap while the opening or the way back to the map runs only ends that; it needs a second one.
- The big sticker of a trap that is just sprung can touch STEP (first 44.0).

**Checks:** 16 raid test scripts, 244 tests, 0 failing on the merged tree; schema smoke passes. The full suite was not run. Commit 18591e0fc has one failing test of its own, mended in ae78ba8eb. The hub's drafts in docs/handoff/ends_port do not parse (types that do not exist yet); nothing in the game uses them.

**For others**
- hold: `_spread` / `_clear_of_box` in the marks (nobody stands in a container); `under_models` in the beads stops at the door.
- Kit, whole game: VinylSticker, UiFocus, Settings.by_mouse. The focus ring comes only after a key press.
- world, cost of houses and traffic: told them to take raid_board_mesher, _parts, _props, _city and shaders/raid_board. I keep off those. No answer yet.

**CURRENT.md, yours to change:** "Raid: how it opens" (hand and crew come with the order); "Raid: view" and "Raid: camera after a trap" (the camera goes down only on the player's press; what decides a raid always has it).

**Question:** 16 uses your words KEEP and LET GO. The browser's source is not in this repo, so they are not checked against it.
