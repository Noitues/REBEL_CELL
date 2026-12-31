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
