# 086eeca94: FINISHED (1 January) - who is bound to a post stays there; for batch 33

One commit, on doors' 77bced6a3 (hub 1ed323f75) merged with my 3d5d2b6c5. **So it brings 3d5d2b6c5 (the campaign remembers what its raids have shown) along; that was not in the hub yet.**

- **Bound:** they cannot be picked up. A press writes "Nell stays at the PISTON GARAGE until this raid is over" beside their photo, in the rules' own words, and START stays. Their photo lies turned away from the start, as for anybody posted elsewhere.
- **A post refuses:** whoever is in the hand falls back to where they were; the reason is written as before.
- **Empty ground:** a press puts back who is in the hand. Cards stay in the hand as before.
- **About START:** I did not see it go by picking somebody up. In the two saved raids with bound people that I opened, START is there when all are bound, and comes only after the last free person has a post when one is free. That second part is the rule and I left it. If doors still sees it go, I need the save.

**Touched outside my files:** `raid_b_crew.gd` (helper 1): the sentence has its own function `bound`; no rule changed. Nothing in _route, _figures, _stage.

**Tests:** 31 scripts, 274 tests, 1 failing: my new one, which looked for START before it had come. Mended in the test; that script then 8 tests, 0 failing. Full suite not run. Not looked at in a picture.

---

# 3d5d2b6c5: FINISHED (31 December) - the campaign remembers what its raids have shown; on hub 32 (9cb1183fc)

**Runend's 36784a73b is merged in** (one commit): it opened the way for the list, I fill it. One conflict, in `raid_live.gd`, kept from both sides. If you join theirs separately, nothing meets.

- **Kept:** names of combos, kinds of traps, the opening, and firstnight's PRESS. Saved the moment something is shown.
- **Older save:** loads and has seen nothing. Only the opening is short from its second raid on (runend's rule).
- **Left half-way:** keeps what was shown. A combo already shown in that raid stays on the map after CONTINUE too.
- **New campaign:** empty. A seeded restart keeps the list: my choice, the player has seen it.
- **Practice:** it is one fight and has no raid, so there is nothing to keep. The test only shows that a board outside a campaign leaves no trace in one.
- **Rules:** none reads the list; the digest is the same with and without it. Added key `raid_seen`, no new format number.

**In the real game** (one raid by hand, seed 2) the campaign then held: OPENING, DARK, PRESS, FIRE, FOAM, WALL. I did not play a second raid by hand to time it; that a known name gets the shorter length is tested.

**Tests:** 25 scripts, 272 tests, 0 failing. Full suite not run. New tests set up their state, none plays for it or looks for a seed.

**Nothing open.**

---

# 30322001f: FINISHED (31 December) - take this one instead of 989654888 for the next batch

The caught scene and KEEP's sticker are done (entry below). Only change since: the third group on the city's order is now firstnight's line word for word, and my note on it in DECISIONS is gone, so the two join cleanly. One comment and one line of text: parse check only, no tests run again.

Agreed with helper 1: they build the GHOST's side street (`aim`), with one branch in `_touch` and the new move in `RaidBInput.SAYS`; I keep off both until it is in the hub.

**Nothing open.**

---

# 989654888: FINISHED (31 December) - on top of e36c57b18 (batch 30 merged in, entry below)

**1. The 5.9 s: I had told you the wrong cause.** Nobody was caught in that raid. They had come for our HQ, which lost 9 of 100, and the board told it as if the HQ had **fallen**: lights out, all of it coming apart, no sticker of ours. "Holds" was only ever set in the last raid. Now an HQ that stands is shown hurt in every raid.

| | until NEXT | to the first offer | together |
|---|---|---|---|
| that raid (seed 3, no places), played by hand again | 2.0 s (was 4.7) | 1.2 s | **3.2 s** (was 5.9) |

**2. Somebody really caught,** as you ordered: the catch keeps its 0.9 s, all round it goes faster. On the recorded raid, from STAY to the first offer: **2.3 s** the first time, **1.8 s** later (was 4.0). "First time" is the campaign's first raid. The camera never goes more than twice as fast, so nothing looks cut.

**3. The order in the city** blacks out the same groups as the board. Not looked at in a picture.

**4. KEEP** (runend's find): the offers lie clear of the evidence bar, NEXT, the signs and whoever stands there (`films/bh12_keep.png`). If one has to make way, a thin line leads to its place.

**5. The polygon without area** was still there after batch 30, in a third place: the stripes of a roadblock seen from its edge (`raid_board_wall_marks.gd`, walls' file: one guard). The new test is red on the old code.

**Tests:** 17 scripts, 183 tests: 1 failed, that polygon. Mended; the scripts with it and the board run again: 57 tests, 0 failing. Full suite not run.

---

# e36c57b18: FINISHED (31 December) - batch 30 (3aed80c93) merged in, for batch 31

Holds everything of the two entries below (left raid, PAUSE/HQ/CREW facts, the table under the pointer, the mast's free traps). Seven files had conflicts, all kept from both sides.

- A raid that is left in the campaign's first raid keeps firstnight's PRESS when it goes on.
- The table of streets now reckons with the large sign of the site they come for (walls); same answers as the old way.
- A card lit by the mast says how many it gives; every other lit card at least 1, as in 30.

**Tests:** my raid set, 61 scripts, 604 tests, 0 failing, 1 pending. Full suite and clean-up script not run.

**Next, already begun:** somebody caught in about 4 s and 2.5 s; the third group black on the order in the city; from runend: KEEP's sticker half under the evidence bar.

---

# 8758f23b1: FINISHED (31 December) - on top of 436e3305a (entry below, not joined yet: take this hash); hub up to 2bf1d72aa merged in

**1. What lies under the mouse** (doors' find): one question takes about 0.06 ms here, on the last raid's board. The streets' boxes and roadblock places are kept in a table (`RaidBoardBars`), made anew only when camera, size or raid change. Test: a grid of 576 points, old way against new, on two raids and with the camera closer, moved, turned and in perspective: the same street everywhere. I did not measure doors' own 12 ms case at the last boss; please have them measure it again.

**2. World's find, the only FOAM laid and the mast's free traps locked:** the lock was already gone with 436e3305a (cards follow the rules' own list of corners). World's raid (`game_raid_by_hand -- --win=300 --seed=2`) is now played to its end. New: such a card says how many free traps the mast still gives, not 0.

**3. doors' 54db77f26 and 0528043c3:** the first touches only `mouse_player.gd`; the `raid_burn_row.gd` mend is in 0528043c3. Neither is taken here: they come with batch 30.

**Tests:** 10 scripts, 159 tests, 0 failing. After that one small tidy-up in `raid_board_hands.gd`; its own two tests run again, green. Full suite not run.

**Nothing open for you.** The 5.9 s and the two presses stay, as decided. The drawing error seen once in "a raid is won by hand" did not come again; cause still not found.

---

# 436e3305a: FINISHED (31 December) - your two finds from 17:02; hub up to 1a3cbdab0 (batch 29, with doors d53945a68) merged in

**1. A raid left in the middle goes on where it was left.** Every accepted move goes into the save. CONTINUE does them again and stands at the same picture: no DEFEND, no MARKET, no scene.
- Added key `raid_left`, no new format number; 15 stays raidend's (told). Old saves begin the raid as today.
- Tests: left while planning, between two STEPs and at KEEP, in one raid: same campaign afterwards as without leaving. Seven damaged lists: the raid begins anew, no crash. One real save, written and loaded.
- In the real picture (`films/bh11_continued.png`): 12 of 12 moves, same picture, board there 3.6 s after CONTINUE, most of it the flight. One save takes 1.6 ms.
- If a list is damaged, the player starts at DEFEND's scene again, without the MARKET in between.

**2. PAUSE, HQ and CREW over a campaign's raid** (`bh11_hq.png`, `bh11_crew.png`): traps and roadblocks left and who brings them, combos landed, HQ health, the doctrine wheel, whose site switches off which power of their boss; who stands where, and HURT, AT HQ for whoever is on the bench. **Hearts:** people have no health of their own in these rules, so only our HQ's is shown.

**Also mended:** an error in the log when a raid is left (`raid_board_backfire`); in the merge I kept the MARKET's roadblock lit while they walk.

**Files of others touched:** `b_game.gd`, `b_city_page.gd`, `b_campaign_save.gd`, `b_campaign_session.gd`, `raid_b_fought.gd`, `raid_b_input.gd`, and in `panels/`: panel_layer, panel_facts, hq_page, crew_page, raid_panels.

**Tests:** 30 scripts, 312 tests: 4 failed, all but one from my merge or my new test. Those three are mended and green again. The fourth, "a raid is won by hand", met a rare drawing error (a polygon without area) once and passed in 4 further runs: **cause not found.** Full suite not run.

**Still open for you:** the 5.9 s when somebody is caught (entry below).

---

# ed672354e: FINISHED (31 December) - on hub 1df95d010 (batches 29 and 30 were not on the hub branch yet)

**Holding STEP.** A small white tab with a double arrow sits at STEP's corner (`films/bh10_step.png`) while nobody of theirs is near one of our pieces or the site and nothing is asked. Held, STEP stays pressed in and they walk on; it lets go by itself. By hand: 8 steps in 3.5 s. With all four hurt: 32 s to the end, was 38.

**After the last step.** Their report is now written while the scene at the door plays; nothing of the scene is cut.

| | until NEXT | NEXT to the first offer | together |
|---|---|---|---|
| usual raid | 1.3 to 2.2 s (was 2.2 in the one measured) | 1.2 s | 2.5 to 3.4 s |
| first raid, somebody caught | 4.7 s (was 6.5) | 1.2 s | **5.9 s, over your 4** |

The last one is the scene itself (3.4 s for whoever is caught). A press ends it at once. To get below 4 the scene would have to be shorter: **your decision.** The 5 to 10 s I reported before had about 2.3 s of my tool's own waiting in it.

**The mast's cards and HQ:** four raids with a mast by hand (seeds 8, 9, 12, 15). The tool now watches it in every picture: they never lay over HQ.

**One press or two on the street:** I leave two. The first shows the end of what plays, which has its own test, and after it the camera goes up by itself.

**The raid by hand** has `--hold` now. I touched `raid_live_by_hand.gd`, `city_raid_by_hand.gd` and `game_raid_by_hand.gd`; your ENDED WHAT PLAYED is in another file of the tool, so it should merge.

**Tests:** 14 scripts, 204 tests, 0 failing, among them the won and the lost raid by hand. One check moved in `test_raid_end`: the red cross falls as the report is written, no longer before it. The full suite was not run. No new film.

---

# 6d7158b19: FINISHED (31 December) - on hub 446b3f84e; five more raids by hand

**Two faults a player hits, please take them soon:**
1. **RADIO MAST:** its traps could not be laid once the crew's own of that kind were gone: the card was grey. That is just when they are wanted.
2. **Raid on HQ:** each place has its own traps there, but the board lit every free corner for every trap, and the rules then refused. In one raid my tool tried 56 pieces instead of 18 because of it.

Now only corners that take the trap in hand are lit; a press on another tells whose streets they are.

**Seconds waited per turn (your point 4), before and after:**

| raid | placing a roadblock or trap | STEP, middle | until the last step |
|---|---|---|---|
| on HQ (seed 9) | 2.8 -> 1.1 | 2.5 -> 1.4 | 228 -> 76 |
| the other four | 0.9 to 1.4 | 1.2 to 1.3 | 38 to 113 |

These are headless and include about 0.8 s of the tool's own pointer. The cause at HQ was in the rules: a roadblock was tested against every street for sealing the map (1.6 to 1.8 s). Now only streets somebody needs are tested, 0.25 s, with the same answers. This is in raidend's files (`raid_b_placing`, `raid_b_laying`, `raid_b_field`); I tell raidend.

**Third mended:** the picture is at rest 0.9 s after a step (was 1.6). Signs still slide up to 32 px under a quick pointer.

**Your (1) and (2):** the combo page has a BACK sticker where STEP lies (`films/bh9_combo_page.png`); Esc already worked. The mast's cards are there only while a round is planned, and our HQ is in the picture then. That they never touch HQ I have not checked in a raid with a mast.

**Also:** at KEEP the offers hung over the lower edge; now all are in the picture (`films/bh9_keep.png`).

**Film (3):** `films/bh9_raid_lost.mp4`, a whole lost raid. It is on c22f26bbc, so its KEEP still has the old edge.

**Dull or slow, left as it is:**
- Up to 8 STEPs in a row with nothing to do. Holding STEP runs on, but nothing says so. **Do you want that shown?**
- With all four hurt, nobody can be posted: 38 s of mostly STEP, and nothing may stay.
- One event a raid costs about 3 s before STEP is back; a press ends it.
- After the last step, 5 to 10 s until the first offer.

**Tests:** 11 raid scripts and 2 checks green, among them the raid by hand, won and lost. Three of them (above, walls, b_next) ran before the last change, the one for the RADIO MAST, and not again. One was red on the way: the browser's recording does not know the new list of corners; it is left out there and has its own test (`test_raid_last_hand`). Not run: raid_b_raid_long, the full suite.

---

# 37d40fc22: FINISHED (31 December) - on hub batch 27; the raid played by hand is a test now

**The new test found a second fault, please take it soon.** When a trap sets up a combo, the camera stays down for the second half, and STEP was gone there: nothing said how to go on. STEP is there now, and the camera comes up when a round begins. This is in batch 26 and 27.

- **Test for good:** `test_raid_by_hand` plays one won and one lost raid with real presses from DEFEND to the city. A press that does nothing is a failure. Full tier, 5 minutes.
- **Your point (c), once more:** in the first film a STAMPEDE ran behind houses, with the ring round nobody. In every close picture houses now sink as a unit comes behind them.
- **After DEFEND:** the dashed line goes solid where it lies, no second one. Lamps stay out, the Heat line keeps its mark.
- **Tally:** the report has one line for each combo (STAMPEDE ×1).
- **runend's pieces** go from the city's pile into the board's hand at the posts. raidend's mast fields (ab8aae731) are in.

**Film:** `films/bh8_raid_won.mp4`, the whole WON raid (on 6a88913ce, the same but for STEP over a combo that is set up; that does not come up in it). The lost one is being filmed now.

**Tests:** 120 scripts of raid, city, saves and the climb ran before the merge of 27, in small groups (more at once ran out of memory). One is red: `test_city_pg2`; it is red on the hub 8a4df26e3 too. After the merge: 9 scripts, 123 tests, and the raid by hand, all green. The full suite was not run.

**Seen, not changed:** the mast's four small cards can lie over our HQ on the board while they walk.

---

# 4b2a711c5: FINISHED (31 December) - a won raid no longer gets stuck; framing (a) to (d)

**PLEASE TAKE THIS SOON: batch 26 has the fault.** When a raid ends with an event close by (a trap that burns the last evidence, so most won raids), NEXT stays invisible and takes no press. The player cannot leave the raid. Cause: STEP goes away while the camera is down (e6d820163), and at the door the camera counts as down. Mended, with a test over three ends of a raid. In the game I played one won raid through with the mouse, back to the city.

- **(a) Framing.** Planning: site, ways, posts and traps between the panels. While they walk: them, their ways and the site; the camera eases nearer and never jumps. Symbols grow with it. One turn of the wheel outwards shows the whole raid. Our own traps far from them can lie under the cards while they walk.
- **(b) Ring** only at a stop, only round those meant, gone at the next press. The picture with a ring round everybody was my lab's fault. raidend's units for NEAR, DOOR, MOVE and VOICE are in.
- **(c)** No close picture without somebody in it, tested.
- **(d)** The city goes on to the edge: `films/bh7_words.png`.
- **The way** before DEFEND is the real one, and none is drawn until it is known.
- **runend's lines** for bought pieces are in (ask again at DEFEND, first raid by `raids == 0`).

**Film:** `films/bh7_raid_won.mp4`, a WON raid played with the mouse on a24b9e1fc, up to ALL BURNED. It stops there because of the fault above. The whole one is being filmed now, the lost one after it.

**Tests:** raid, city and world, 58 scripts, 636 tests on a24b9e1fc: 1 failing (`test_raid_walls`, a heap). It measures the picture of the whole raid, so it now asks for that one; its numbers are unchanged. After the last changes only its script, the board's and the live raid's ran again; the board's and walls' (93 tests) are green on the last state. The full suite was not run.

**Stands on** hub batch 25, runend 16ba4eb0d, raidend 452c0bf0d. Next: hub 814cab38e, city's notes (lamps and Heat line right after DEFEND, the line that is drawn twice), the tally on the last sheet, both films.

---

# d1add5bb3: FINISHED (31 December) - a raid of the campaign, from the city and back, in the game

Stands on hub 6e97064a9 (batch 23), runend 7c887ed7e, city 3777e7d1f.

- **It runs in the campaign.** Heat calls the raid, DEFEND on the city's page, their order, TO THE POSTS, the raid by the rules, the report, what may stay, up to the city. One camera, no cut. At the end the campaign gets only what the player did (`raid_b:` + the moves) and plays it again by itself.
- **Film:** `films/bh6_raid_in_the_game.mp4` (played with the mouse; one place lost, HQ 20 to 18). It was made just before your rulings: it still shows the blue STOP box. The new film follows.
- **Your rulings are in:**
  - No STOP box. The piece pulses, those in its reach are ringed. TRUCK BROKE THROUGH and "why not" are one marker line that goes by itself. Tips are post-its: `films/bh6_words.png`.
  - No close picture of a trap without somebody in it.
  - L4: one yellow ring round all on a corner, under walls' small marks (same picture).
- KEEP offers only places in this raid's streets (runend's rule).
- Tests wait for the rules by time, not by frames.
- **Tests:** 9 scripts, 140 tests, 0 failing; schema smoke and content validation pass. The full suite was not run.

**Open**
1. When our HQ falls, the end screen still comes with a cut. The end group hangs the way up there (`RaidOfCampaign.ended(true)`).
2. The rules also stop them near the site, at its door, and when a commander frees somebody. No piece belongs to these stops, so the board shows nothing. My proposal: raidend names the units meant, and I ring them.
3. Before DEFEND the city draws the way from SOLACE HQ, afterwards the real one from where they start. My proposal: the city shows the real one as soon as it is known. I do that next if you do not object.
4. A raid in the middle of a run cannot happen today: the campaign calls raids only in the city. So I did not test it.

---

# 7dc4b7dd7: FINISHED (31 December) - the board on live rules

On top of f894d0a48 (waiting for review). The joined game e6828fa4b is merged in.

- **Proof 1:** the recorded late raid, its inputs played through the rules: all 69 frames are the same (`test_raid_live_replay`). Not compared: four fields of units that are already out.
- **Proof 2:** a whole live raid with the mouse, from the first post to the paper: `films/bh4_live_raid.mp4`. Three other raids were played the same way without a picture. No script errors; what the rules refused was told on the board.
- **The seam:** `RaidLive` takes `RaidBoardView.played(move)` and `go_pressed`, does the move in `RaidB`, appends the next frame to `model.frames` and shows it. A recording gives the board the same `model`. The next frame and what stops them are worked out beside the picture. Mine: `scripts/ui/raid_board`, `scripts/ui/raid_live`. raidend's: `scripts/core/raid_b`, `scripts/state/raid_b_*`.
- **STEP** is one step; held down, they walk until the rules say stop. **START** takes no step for the player when there is something to do first.
- **Words** only for "why they stopped" and "why not".
- Also fixed: the raised corner of a roadblock (error at random in tests), `Settings.snapshot` without `by_mouse`.
- **Tests:** 9 scripts, 135 tests, 0 failing. The full suite was not run.

**Questions**
1. What a trap did ("5 units lose 5 steps between them") is ready as a sentence, but not shown, because of "no hints in the raid". Right?
2. KEEP: the rules may offer a place outside this raid's streets. The board cannot draw it, so today it is left out. My proposal: `RaidBKeep` looks for a place in this raid's streets first. That is runend's file.

**WIP, c240597bf:** from the city map into a live raid and back (`RaidFromCity`), with the report from the campaign's rules and KEEP. Test green, film is being made. Next: into the game, at the place city named (`BCityPage.raid_requested`).

L4 waits for your choice between Walls' small marks and the fan.

---

# f894d0a48: FINISHED (31 December) - L5, L6, L7

On top of e5e9d4491 (approved). Based on hub batch 18.

- **L5:** the crew's light leans 28 degrees aside when the route runs under its sign, and stands straight again when the route turns away. The route is unbroken.
- **L6:** the ring of the next group moves off a roadblock right beside its corner; the number is free. The corner is then at the ring's edge.
- **L7:** the sticker of a trap that is only laid keeps off STEP (ed832be0d).
- Film `bh3_l5_l6.mp4`, picture `l5_l6.png`, film `bh3_l7.mp4`.
- **Tests:** 17 scripts (264 tests), 0 failing; schema smoke passes. The full suite was not run.

**Still open:** L4, with your ruling (round the outside of everything on the corner, under the symbols). It waits until the size of Walls' symbols is settled; Walls tells me. World's hash I merge when it is on the hub.

---

# ed832be0d: FINISHED (31 December)

(It replaces e5e9d4491, which was finished too: one small mend more.)

Hub batch 18 (e97eec75) is merged. It is ready to join.

- **A click while something plays** ends it and takes the trap under the pointer. In "two" both clicks work at the first try (1.8 and 4.9 s). My first version still failed during the opening although its test passed; the film showed it, both are mended.
- **STEP stays clear** of the sprung sticker, tested at 1280 and 1920. Film `bh3_step_clear.mp4`.
- **KEEP NOTHING** as in the browser. Three rows of CURRENT.md changed.
- **The late, hard raid:** `raid_late.json`, 71 frames, four crew, five traps and the roadblock, three groups, a commander, up to 22 enemies out. Film `bh3_late.mp4`. It plays through to its end.
- **Tests:** 16 scripts of the raid on e5e9d4491 (252 tests), and the 8 that the last mend touches run again on this hash (160 tests): 0 failing; schema smoke passes. The full suite was not run.
- **My mistake:** `bh3_late.mp4` first went up with 20 MB, over the limit of 15. It is replaced; the large one stays in the history of this branch.

**What cannot be read at a glance** (table L1-L7 in `docs/storyboards/raid/PLAYED_BY_HAND.md`, picture `films/late_crowd.png`). For Walls:
1. Three or four kinds on one corner lie over one another; the commander does not stand out.
2. The small number: which symbol does it count?
3. Violet = walking back the wrong way, and nothing says so.

Mine: L7 (a laid trap's sticker under STEP) is mended, film `bh3_l7.mp4`. L4 (the yellow ring covers symbols), L5 (the route breaks at the crew's beacon) and L6 (the group's ring lies on a roadblock) are not. They are in `raid_board_marks.gd`, where Walls works on the symbols, and L4 depends on their size.

**Question:** I would do L4-L6 once the new symbols of Walls are on the hub. Until then I have nothing open. Is that right for you, or shall I do L5 and L6 before?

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
