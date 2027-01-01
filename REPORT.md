# Report: city (newest first)

# FOR 37, TWO SMALL THINGS: 1413b4bb4 (on top of dfc9db5c1)

- **The RADIO MAST's free trap counts on the map.** The map's cards now use the board's own counting rule, so they say the same numbers. The free one cannot be given back. Last raid: JAM 1 on both.
- **One raid on one place has the thin dashed line** after DEFEND too. The fat arrow and its numbers are gone from the code. In the picture the line still touches the top edge of Dice's small photo; the face is free.

Pictures: `films/pairs/35_23_to_the_posts_after.png` and `35_02_last_raid*_after.png`, made anew.

Files of other groups: `raid_live/raid_of_campaign.gd`, `transition/raid_at_hand_view.gd`, `raid_at_hand_look.gd`, `raid_line.gd`.

Checks: 4 scripts chosen by the change against dfc9db5c1: 32 tests, 0 failing; `test_raid_from_city` passes too. Not run: fast tier, full suite. Nothing open on my side.

# 35, THE MAP IN THE LATER GAME: dfc9db5c1 (base 0ba4a5a98)

Pairs: `films/pairs/35_<point>_before.png` / `_after.png`, same campaign, 1920x1080. Before = untouched 0ba4a5a98. The camera rests differently in some: that is point 7.

| | now |
|---|---|
| 2 | Three red rings before DEFEND, HQ's largest. A thin dashed line each, apart, over no name and not over HQ. The same lines stay after DEFEND in place of the fat arrows. The order says RAID ORDER and all three names, HQ last. |
| 5 | Slash and LOST only where nobody can take it now. What can be won back is an open place with WAS OURS. |
| 6 | Hollow thin yellow ring, no beam. Pointed at or pressed: name, tier, FROM <place>, pencil line from there. No run. |
| 7 | The map moves, and widens if that is not enough, until no place lies under the photos, the row over them or the raid's verb. |
| 10 | Both answers beside the place just won, its name free, RUNS START HERE over no name. No ring until it is answered. |
| 23 | TO THE POSTS covers no name. The map's cards count the whole stock the board begins with. Only what was bought can be given back. |
| 25 | Prices in red grease pencil with a $. |

**What you should know**
- **The three lines are a sketch.** Start and goals are the rules' own; the way between is the map's, along the streets. Who walks where is seen on the board.
- **FROM can name a lost place.** COIL STATION says FROM ANCHOR HARBOR, because only that lost place touches it.
- **While a raid waits, every lost place is crossed out**, because nothing can be taken then.
- **A raid on one place keeps its fat arrow** after DEFEND. In pair 23 it passes over a small photo, as before.
- **The board can say 1 more than the map:** in the last raid JAM 0 on the map, 1 on the board. That is the free trap of our RADIO MAST, which the board counts on top; the stock is the same.
- **Your point 10 turned an older rule round:** the raid was told as news before the question. Now it is not; `test_city_answer` says so. What opened with the run still stays untold until the raid is over.
- **Answers at 10 stand above the photo with a gap:** the nearer sides would cover a sign or a name.

**Files of other groups I changed** (raid board: none): `raid_live/raid_of_campaign.gd`, `raid_from_city.gd`, new `raid_ways.gd`; `transition/raid_at_hand_city.gd`, `_look.gd`, `_view.gd`, `raid_line.gd`; `core/raid_b/raid_b_order.gd` (a copy function), `core/city_news.gd`, `state/city_shown.gd`.

**Checks**
- New `test_city_later.gd`: 9 tests, every point; it sets its campaign up itself. Point 25's only checks the ink. Three older tests changed to the new rulings (`test_b_city_page`, `test_city_campaign`, `test_city_answer`).
- 52 scripts chosen by the change: 504 tests, 0 failing. After that run only `test_city_later` itself changed: 9 of 9.
- Time, headless: placing the camera up to 6 ms, counting the hand up to 10 ms, the three lines 38 ms once. Frame cost on a graphics card: not measured.
- The five earlier map states looked at again: in order. Not run: fast tier, full suite, the won ending.

**Yours to decide:** nothing blocks. If the map should count the RADIO MAST's free trap too, say so.

# FOR 34: dbed4231d (hub 33, 4e4bc53d4, merged into 0b9e6fe86)

- **Merge:** no conflicts. Against hub 33 my branch changes 11 files: the won city in gold, the camera, its tests and one entry in DECISIONS.md.
- **Tests:** 58 scripts chosen by the change against 4e4bc53d4: 630 tests, 0 failing, 8 pending. Fast tier, full suite and cost: not run.
- **Looked at after the merge:** the five map states and the won ending down to the title, as stills. Same as before, no script or shader error.

Nothing open on my side.

# The two endings you asked for (no code changed: 0b9e6fe86 stands)

1. **Nobody left** (`films/pairs/34_nobody_left.jpg`): this is the new camera, just before the file lands. The city is theirs, teal and violet, smoke where our places were; none of our gold or pink is left. No fault seen, also not on the way to the file and the title.
2. **Stopped campaign** (`films/pairs/34_stopped.jpg`): it never goes to the new camera; it stays over the map, where our ground goes out around home, and the new campaign starts there. Nothing changed by my move. No fault seen.

Judged from stills twice a second; no script or shader error in either run. I merge hub 33 when you name it; otherwise I am free.

# FOR 34: 0b9e6fe86 (replaces fabeb4ef3)

`films/34_won_city.mp4` and `films/pairs/34_won_after.jpg` are new; `34_won_before.jpg` is still the look of 55235dc2f.

1. **Night is back:** walls and roofs are dark, only windows, edges and street light are gold. Mean brightness of the city 95 to 102, in the before picture 94 (the gold walls had 117); the brightest spots are the same. Home is done the same way: pink windows on dark walls.
2. **Home stands free** in the lower middle right. I moved the last camera to the south-east of the city; the tower stays nearly where it was, a little smaller. OVERTHROWN is in the sky right of the tower, THEIR FILE is where it was, below home.
3. **Also:** the map's roof words (NOODLES, 24H, ARCADE) showed up at the horizon from the new place; they are hidden there.

**The camera is shared:** the lost campaign, both files and the start of the flight to the title stand there too (`HqPose.far`). I looked at the lost one: no fault seen, and the fire of our HQ is now in the picture before the file lands (`films/34_lost_same_camera.mp4`). Not looked at: the lights-out ending with nobody left, and a stopped campaign.

**The wave** now also runs over the dark quarters in the foreground, which come last. No flash by the same measure.

**Tests:** 58 scripts against 55235dc2f: 614 tests, 0 failing, 8 pending. New check: home is in the lower middle right and neither word lies on it. Fast tier, full suite, cost: not run.

Waiting for the name of hub 33 to merge it.

# FOR 34: fabeb4ef3, the won city in the map's colours (built on 55235dc2f)

Film `films/34_won_city.mp4` (1280x720, 24 pictures a second). Pair, same campaign and camera: `films/pairs/34_won_before.jpg`, `34_won_after.jpg` (1280x720, the size the film gives).

- **Last view:** our gold over all ground, home the one pink quarter, no green. Blue and violet only in the small groups where no district is: two or three, far back on the right.
- **The wave:** when the camera rests, the gold runs out from the tower's foot over all that was not ours, about 1.5 s. What was ours is gold already as we draw back. In this campaign that is a lot, so the wave shows mostly behind and to the left of the tower. Say so if it should also run over our own quarters; they would then be dark before it.
- **No flash:** measured over the wave at 24 pictures a second, no spot goes up and down twice within a second; the mean brightness rises from 0.33 to 0.35.
- **Then** the crew and OVERTHROWN, each 0.75 s earlier than before.
- **Reduced motion:** gold at once (tested as the end state, not filmed).
- **Their file** keeps the same gold. On the flight down to the title it changes to the title's own colours, in well under a second. The title itself is as it was.

**Files of others touched, few lines each:** `scripts/ui/hq_edge/hq_won.gd`, `hq_case_file.gd`, their look data, `scripts/ui/world/world.gd` (`set_won`), `world_look_data.gd`, `shaders/world/world_low.gdshaderinc`.

**Tests:** 58 scripts chosen by the change against 55235dc2f: 614 tests, 0 failing, 8 pending. New checks in `test_hq_edges.gd`. Fast tier, full suite and cost: not run.

Batch 33 is not on a branch I can see yet; I merge it when it is out.

# FOR 33: 55235dc2f (replaces 2e394c8d9), and the three looks in motion

Films in `films/`, 1280x720, 12 pictures a second. I judged them from single pictures taken out of the films, not by watching them run, so I say nothing about smoothness.

1. **A new place joins** (`33_place_joins.mp4`): street, the climb, the gold quarter with its light way to home, our line growing round both, MOVE IN / BACK TO HQ. No fault seen. The upgrade sheet at the end is the hub's, now without our chevrons on it.
2. **SOLACE falls, campaign won** (`33_solace_falls_and_end.mp4`): the tower goes out, comes back in our colours with the orange beam, OVERTHROWN, their file, title. No fault seen. In the last view from afar our city is pink, violet and yellow, not the map's gold with one pink quarter. Left alone: it is the finale's own look. Say so if you want the map's.
3. **Campaign lost** (`33_campaign_lost.mp4`): **fault found and fixed.** The fire over our HQ stood as a giant flame across the title and its menu (`33_campaign_lost_title_before.mp4`). It now obeys the same limit as the other smoke: what would fill the picture fades out. At the title only small smoke is left far off; the fire on the map looks the same as before (state 4 rendered again and compared).

**Not a game fault as far as I can see:** the first picture of film 3 shows the map's signs over the title's view. The lab jumps straight into the city there; it lasts one picture. I cut it and did not check CONTINUE from the title for it.

**Tests:** 38 scripts chosen by the change against hub 32 (9cb1183fc): 387 tests, 0 failing. The fire fix is in a shader and has no test of its own, only the film. Fast tier and full suite: not run. Cost not measured again since 491340e54 (about 15 % over 9f936b9b1).

Nothing else is open on my side.

# FOR 33: 2e394c8d9 (hub 32 merged, four small things)

Stills in `films/pairs/*_after.jpg`, 1920x1080 (before = 491340e54).

1. **HQ hurt:** marker inside our border, below the fire, short line, off the pink, larger than the yellow discs. It assumes that the quarter south of home is ours; if it is not, the marker hangs over nobody's ground there.
2. **Our gold:** the two darker steps are farther apart, same hue.
3. **Free city:** single dim lights between the neon groups; the groups are less solid; no violet within 1900 m of home.
4. **Words:** about a third smaller, dimmer, standing along the roofs, slanted with the houses.

**Merge of 9cb1183fc:** one conflict, `city_view_signs.gd` (your words without `tr()`, my place of SOLACE HQ); both kept.

**Found after the merge, fixed:** our HQ's green chevrons lay over the new sheet UPGRADES // PICK 1 OF 3. They are hidden while the sheet is there (`b_city_page.gd`, two lines, with a test). The lab scene of the five states now takes none of the offers, else the sheet covers the map.

**Tests:** 38 scripts chosen by the change against hub 32: 387 tests, 0 failing. Before the merge, 75 scripts against the older hub: 727 tests, 0 failing. Please do not take c9c464c49: I pushed it with my own new test failing; 2e394c8d9 mends that. My new tests set up their state, no seeds searched, no bot. Fast tier and full suite: not run.

**Next:** the three short films (a new place joining, SOLACE falling, the end of a campaign).

# ONE WINDOW-GOLD, LAST ROUND: 491340e54

Your six points on top of d0f1a5f2d. Pairs in `films/pairs/`, 1920x1080, no captions, before = d0f1a5f2d. You asked for HQ HURT and LATE; the other three states are there too. For HQ HURT also `4_hq_hurt_before_2c3e772d8.jpg`, the older picture.

1. **Ours is one gold** in every state. Quarters differ by brightness (four steps, never the same side by side) and by their windows: close together, whole lit floors, or few. No other hue is left on our ground but the pink of home.
2. **HQ hurt:** health strip back to full size; marker off the pink, on the outer side; the ground beside the fire darker, the rest of ours a step darker, so that the fire is the brightest. The line to the marker is longer for it, and it crosses the pink.
3. **Late:** the disc and its name are on SOLACE's side, left of the foot. While it can be taken, the tower burns bright green, whatever powers it has lost, with its beam.
4. **After a win:** the glow is about a third of before; windows are visible. The bright edge stays.
5. **Raid announced:** the thin first stretch runs straight, round our ground. It no longer follows the streets.
6. **Nobody's ground:** at most 12 neon groups, blue or violet, calm between them; three signs to read on the first evening (NOODLES, ARCADE, 24H). They are real signs in the 3D city, far from every place's name, and go out when the ground there is ours or close to ours. HOTEL lies outside the picture.

**Where I am least sure:**
- Late, the quarters are apart but close; hue was what told them apart best.
- The three words are mine. They are shops, not places. One list in `city_neon.gd` changes them.

**Tests:** 75 scripts chosen by the change against hub 1a3cbdab0: 727 tests, 0 failing, 9 pending. New: neon groups off every place, ours one hue, no detour. Fast tier and full suite: not run, for your gate.

**Cost** (software renderer, both states twice in turn): 702 / 696 ms a picture against 637 / 579 ms for 9f936b9b1, about 15 % more, within the scatter of the last rounds (12 to 16 %).

**Looked at as well:** title, street from low, raid map: no script or shader errors.

**Not looked at in motion:** the glow of a new place joining, the ending after SOLACE falls, the end of a campaign.

**Merge:** on my branch as it is, no hub merged. The blinking red ring is runend's, on batch 32; I have not touched `_follow` or `draw_way_again` this round.

# NEON BACK, OURS DEEPER: d0f1a5f2d

Your six points on top of 2c3e772d8. Pairs in `films/pairs/`, 1920x1080, no captions. Before = the five stills taken at 8a74cbf17; 2c3e772d8 after it changed only the raid preview, which none of the five shows.

1. **Nobody's ground:** small clusters of blue and violet windows and signs, a house or a corner each, never a quarter. No pink, gold, green or red there. Late and during a raid the ground outside is darkened less than before.
2. **Ours:** amber, gold, a dark bronze (new) and warm white, darker between the houses. With four tones no two quarters side by side share one (tested on the one city). When a raid is announced our ground is a step darker too.
3. **Places one can take:** broader white edge than any other disc. The yellow itself is unchanged.
4. **After a win:** a bright edge round the new place, and a stronger glow inside it. Not shown while a raid is announced or SOLACE HQ can be attacked: then that one thing counts.
5. **HQ hurt:** disc further off the quarter, health strip about a third smaller, our ground beside the fire a band darker.
6. **Late:** the disc hangs beside the tower's foot, its light lies on the foot.
7. **Raid's line:** the first stretch is thicker and stronger.

**For your critic, where I am least sure:**
- In 3 the raided place is one of the warm white quarters. It is dimmed, but it is still the palest thing on our ground; the red ring reads clearly on it to my eye.
- In 5 amber and bronze are the closest two tones.

**Tests:** 74 scripts chosen by the change against hub 1a3cbdab0: 716 tests, 0 failing, 9 pending. One test changed: it allowed one short border with the same tone on both sides (three tones); it now allows none. Fast tier and full suite: not run, for your gate.

**Cost** (software renderer, both states twice in turn): 688 / 704 ms a picture against 605 / 643 ms for 9f936b9b1, about 12 % more. The runs scatter by several per cent, so read it as "no dearer than the last round", not as a gain.

**Looked at as well:** title, street from low, raid map: no script or shader errors. New stills of title and raid map are in `films/pairs/`.

**Not looked at in motion:** the glow of a new place joining, the ending after SOLACE falls, the end of a campaign.

**Merge:** hub 31 not merged yet, I wait for its name. runend's 9d888d998 is not in here.

# A COLOUR BELONGS TO AN OWNER: 2c3e772d8

New pairs in `films/pairs/`, before = d2247e70a, 1920x1080, no captions.

- **Pink:** our home's quarter only, brighter than the rest of ours. Findable at once in 4 and 5.
- **Ours:** amber, gold, warm white, told apart by brightness and grain.
- **SOLACE:** green, whole, round the tower. Its light gets weaker with its lost powers, but the green has no gaps.
- **Nobody's:** fine dim windows, few signs, single lit towers. No quarter in one colour. On the map no red roof lamps and no red tail lights: red is danger only.
- **Late:** only the ground outside is darker; the marker sits at the tower's foot with its light on it; the camera is back just enough that the tower is clear of the Heat bar.
- **After a win:** the new place keeps a warmer edge until the next win or a loss.
- **Raid announced:** their start is clear of DEFEND (the camera now takes it in as soon as the rules have found it). A thinner red line leads from SOLACE HQ, round our ground, to that start. That line is a picture, not a rule: the raid still starts where the rules say. The ground outside is a step darker.
- **HQ hurt:** disc nearer, on the inland side, short line. The HQ button is scorched but readable.

**One more fault, found by runend, fixed:** the preview of a raid that a run would bring drew a way from SOLACE HQ that the rules did not know; the real one could come from elsewhere. Now it rings the place and draws no way (`raid_preview_after.jpg`).

**Tests:** on 8a74cbf17 (all the colours) 74 scripts chosen by the change against hub 1a3cbdab0: 715 tests, 0 failing, 9 pending. After that came only the preview fix, 2c3e772d8: the 8 scripts round it pass, the wide run was not repeated. Fast tier and full suite: not run, for your gate.

**Cost** (software renderer, both states twice in turn): the city takes about 16 % more a picture than the old state 9f936b9b1; before the colours it was about 13 %.

**Title and street** are as before. **Raid map:** our ground there is amber and gold now as well.

**Not looked at in motion:** the glow of a new place joining, the ending after SOLACE falls, the end of a campaign.

**For the merge:** runend's 9d888d998 touches `b_city_page.gd` and `city_hand.gd` too; I have not merged it.

# ALL FIVE POINTS DONE: d2247e70a

New pairs in `films/pairs/`, before = 9f936b9b1, 1920x1080, no captions. Hub 1a3cbdab0 is merged in, its `ChoiceMark` is used.

- **Their land:** lights in clusters, each in its quarter's colour: towers with window bands, shop streets, a skyline right of the middle. Yards are fewer, larger, one cool paint.
- **Home is pink** on map, street and title. The title is pink night again.
- **Gold:** walls less yellow, the light sits in streets and shops.
- **Solace: 1.5 times, not 1.7.** At 1.7 its base would lie on two or three more streets. 1.5 is the largest that fits. It is the same everywhere: map, street, title, climb. On the first evening its top clears the Heat bar.
- **Finale:** yellow shafts out, marker beside the foot. In the late picture the top of the tower still touches the Heat bar; clearing it there means pulling the camera back. Your call.
- **Our HQ hurt:** no pencil ring; the disc lifts off, fire, a tall leaning smoke column, the block round it dark, the HQ sticker scorched and flickering. The upgrade badge is hidden meanwhile.
- **PUT SOMEONE ON A PLACE:** never crosses a coin, a "gives" sign or our HQ's bar; it goes round. I looked at all five places of seed 2.
- **No black circles** left on the badge or the "gives" signs.
- **Title camera:** I aimed two title stands a little higher, or the taller tower lost its ring at the top edge.

**Tests:** 69 scripts chosen by the change against the hub: 668 tests, 0 failing, 9 pending, on d6e808a1d. After that only three camera numbers of the title changed (d2247e70a); I ran 8 scripts round the title and the way into the game again, all pass. The fast tier and the full suite have NOT been run: the fast tier did not finish here in useful time, so I stopped it. That is for your gate.

**Cost** (software renderer, so only the comparison counts; both states measured twice in turn): the city takes about 655 ms a picture, the old state 9f936b9b1 about 580, so **some 13 % more**. Draw calls went from 15 to 80, triangles up 4 %. *Corrected: the first version of this report said "671, before 707"; that 707 was a state in between, not the old one.*

**Looked at:** the five states, title, approach to Solace, crown, climb, raid map. **Not looked at in motion:** the ending after Solace falls, the end of a campaign, the dive film.

**World:** the skyline patch goes on d2247e70a. Start picture once, at the very end.

# PAIRS FOR POINTS 1, 2 AND 3 (speckle, our colours, lost land): 37a85623f

The `_after.jpg` in `films/pairs/` are new. Still old in them: the tower, HQ hurt, the black badge.

- **Our colours:** amber, hot pink, gold, nothing else; violet-pink is one tube in fifteen. Walls a third darker, streets and shop fronts brighter.
- **One exception to "never on neighbours":** three hues cannot do it in this city, I searched all ways. One short border has the same hue on both sides, with ink between; it is the shortest there is.
- **One hue everywhere:** map, street, title and raid board read the same (`raid_map_after.jpg`, `title_after.jpg`). Our HQ's quarter is amber, so **the title turned from plum to amber-brown**. If you want the title pink again, HQ's quarter has to be the pink one, on the map too: one number. Your call.
- **Lost land:** charcoal, hatched where the fire ran, embers, one column of smoke. It lies in the ground.

**Tests:** the ones of the city view, far city, campaign and lints pass on this state. **The wide run of point 1 is void:** I had not imported the second worktree it ran in, and the machine ran out of memory. A new one follows for the finished round, please do not merge before it.

**For world:** `cv_evening` ends with the map now (your one line, `* on_map`), in 37a85623f. Nothing to do about the hues: `cv_warm`, `cv_neon`, `cv_tube` give them, names and arguments are the same. The start picture has to be taken again after this.

Next: Solace, then HQ hurt and the badge.

# PAIRS FOR POINT 1, SPECKLE AND EMPTY PLATES: c5148f8d6

`films/pairs/1_…5_…_before.jpg` (9f936b9b1) and `_after.jpg`: same state, same camera, 1920x1080, no captions. **Only point 1 is in them**: khaki, red, the tower and the black badge are still the old ones.

- **Windows** of theirs burn only in the hearts of quarters, as bands of lit floors, no longer as dots. Each heart has the light of its shops: teal, blue, pale, one in four warm sodium.
- **Planes** between are two steps above black, ink edges stay.
- **Empty plates:** the city has 141 blocks without a house, that was the slab beside Solace and the black area at the right. They are yards now, and so are the bare pieces of other blocks: rows of containers, sheds, half-built houses, cranes, pits, floodlights.
- **High houses** in four clusters, not two or three: the fourth stands beside the way from our HQ to Solace, else the title lost its skyline. Everywhere else 50 m at most.
- The water holds a little more light.

**It is the same city everywhere**, so the title changes too: other towers right of Solace, a crane in the distance (`films/pairs/title_after.jpg`). For world: the start picture has to be taken again.

**Cost of the city view:** 293 000 triangles (247 000 before), 80 draws (15 before, by rooms' tiles), 707 ms against 704 ms at 9f936b9b1 on the software renderer.

**Tests:** the ones for the far city pass (11 of 11, two new). The wide run is on its way. Next: our hues and the lost land.

# PLAN FOR THE FIVE POINTS (nothing built yet, for the critics)

**First, the join:** ce65cc13b is through its tests: 834 chosen by the difference to 9f936b9b1, 0 failing, 8 pending (they need a window). The full suite was not run.

**1. Speckle on ground that is not ours**
- Windows burn only in the hearts of lit quarters, none between them. In a lit block they are short bands of light by floor instead of single dots, so there are fewer edges.
- Between: flat dark planes, two tones (roof and wall), one thin outline for each block instead of each house.
- The middle of the city: eight to twelve taller houses with a lit and a dark side that can be seen, warm light along two or three avenues through it, the river a step brighter.

**2. Our colours**
- One family: amber, gold, hot pink, violet-pink. No red, no khaki. Red means danger or loss, nowhere else on the map.
- Walls and roofs of ours half as bright as now; streets, edges and lit clusters brighter. The colour comes from the light, not from the paint.
- The same hue for a district on the map, in the street and on the raid's board.

**3. Our HQ hurt** (3 tenths or less)
- Smoke and fire at the house, two of three lamps out in its quarter, a red pencil ring round the house.
- All open discs and their light a step back.
- The HQ door, where REPAIR is, gets the same red ring. No words.

**4. SOLACE**
- The tower two and a half times as large on the map only; its real size in street and title. Thicker strands, light on the ground round it.
- The map's camera moves so that tower and beam's foot stand clear below the Heat bar. That makes the rest of the city a little smaller; I will show how much.
- Its land one green with an edge line of its own, thinner than our lime.
- Finale: the disc stands beside the foot of the tower and covers nothing of it.

**5. Lost land**
- Nearly black, no lamps, burnt gaps, hatched with a grease pencil in dark red. A little smoke. The rest of the red goes.

**Also:** no black circles: the chevron over our HQ and the three signs of what a place gives stand straight on lime.

**Questions for the critics**
- Is a tower larger than life on the map right, or does it lie about the city?
- Hatching by pencil (our hand) or burnt into the ground (their fire)?

**For world: where to read our hue.** `cv_quarter(p).rgb` in `city_view.gdshaderinc`, from the uniform `our_quarters[32]`; w is the scar. The near houses' materials do not get that uniform yet. I put it on the list in `world.gd` that hands `quarter_map` to them and let `cv_warm` give it for our ground, so world need not change anything.

**Pairs:** from the next report on, `films/pairs/<state>_before.jpg` and `_after.jpg`, 1920x1080, no captions, before = 9f936b9b1.

# THE WHOLE JOIN: ce65cc13b (its tests still run)

9f936b9b1 + rooms ea0e7ecc7 + world 99a0b1b17 + walls 7b4272948, on hub 446b3f84e. The five stills are the same as at 9f936b9b1; no script or shader error in them or in the other views. 72 test scripts chosen by the difference are running, more than half are through, none has failed. The result comes here next.

**Solved:** `b_stage` has the hub's condition and rooms' later `_bake_hand`. The far city is in rooms' tiles and keeps my main roads as guides. `raid_board_look_data` has walls' `use_...`, without the older `heed_reach`. `raid_mirror` stays the hub's.

**To look at:** rooms' new fronts ("no blank blocks round the Core", `wl_near`) reach the title's skyline and the far houses of Solace's quarter as well: paler walls and more warm windows there. See `films/city_join_other_views.jpg`. I left it, it is rooms' to say.

# WHERE THE JOIN IS (31 Dec, 16:06 UTC)

**You can take 9f936b9b1 now:** hub 446b3f84e + rooms 6bc37010c + world 716231bd6 + walls cb6478dff, tested, report below. **Missing in it:** what is newer in rooms ea0e7ecc7, world 99a0b1b17 and walls 7b4272948.
I am taking those three now as a second step. About an hour, nearly all of it tests; if 29 cannot wait, leave them for the next batch.

# THE JOIN STANDS: 9f936b9b1

On ddaaea53a, with hub batch 28 (446b3f84e), rooms 6bc37010c, world 716231bd6 and walls cb6478dff merged in. **Nothing of your new five points is in it yet;** they come next.

**Pictures:** `films/city_five_states.jpg` (the joined city), `films/city_join_before_after.jpg` (left ddaaea53a, right the join), `films/city_dive_joined.mp4` (JACK IN down to the street), `films/city_join_other_views.jpg` (title, Solace's quarter, a street, a raid's map).

**What comes from whom**
- One map of quarters: world's `CityQuarters`. My two noise patterns are gone. It stands in `raid_board.gdshaderinc` with its colours, and the raid's board gets the same picture, so city view, street and raid board read one source.
- Ours on the map: my hue for each district, lime line, landmarks, scar. The small lights now cluster by world's quarters.
- Theirs on the map: the green quarter, neon quarters and guides of 87eb7a85f, with windows clustered by the same map.
- Calm round every place, the dive (dark wet roads, lamps, light that keeps together near by) and the climb: as world and rooms made them. The map's look fades out between 4200 and 2200 metres of picture width.
- My helper for the hues is called `CityHues` now; `CityQuarters` is world's. `cv_pair`, `cv_cold`, `cv_warm`, `cv_neon` and `cv_calm` keep their names and arguments.

**Conflicts solved:** `world_look_data` and `test_the_climb` keep both sides. `raid_mirror` is the hub's version, it differed from walls' in one name only.

**Not the same yet:** a district of ours has my one hue on the map, but world's two colours in the street and on the raid's board.

**Tests:** 886 chosen by the difference to the hub, and 727 more (all raid tests, the climb, lints; many are in both). The same single one failed in both: `test_no_bare_id_sort`, because of world's new `card_minute.gd`. It sorts frame times, so I put it on the test's list of proven cases, and the test passes by itself. 8 and 1 pending. The full suite was not run.

**Cost of the city view:** 15 draw calls, 247 000 triangles, as before. On the software renderer, in turn with ddaaea53a: 666 and 671 ms, 676 and 704 ms. The street and the raid's board were not measured after the join.

**The blurred check:** first picture ours 106, Solace 75, bay 50; last picture ours 62, Solace 47, bay 52.

**Seen in your messages, not in this join:** runend's `_post_of` and `fade` (claude/helper-runend) and cityraid 37d40fc22. The black circle under the chevron goes with the next round.

# THE MAP LEADS: ddaaea53a

On 87eb7a85f. **For the critics:** `films/city_five_states.jpg`, single pictures in `films/city_states/`. **For you:** `films/city_before_after.jpg` (left 87eb7a85f, right now), `films/city_before_after_blurred.jpg`, and `films/city_win_line.mp4` (a win told, with the new line).

**1. The climax.** When SOLACE HQ can be attacked its disc is the largest on the map (radius 33), with a yellow shaft round the green tower and a big yellow name. All the rest of the city is a quarter darker while it waits, ours too. The top of the tower and of the shaft leave the picture behind the Heat bar.

**2. Our ground.**
- Each quarter keeps one warm hue (amber, pink, orange-red, warm white); no two neighbours share one, and a test checks that.
- About half of the small lights are gone (the shader's lamp share is 46 % of before); the rest stand in clusters on 29 % of the ground. Counted as bright pixels the drop is smaller, 14 % in the last picture and 27 % in the fourth, because that count also takes lit roofs for lights.
- Great blocks of ours are landmarks with a line of light round each step. Ink lies between quarters.
- One lime line runs round all that is ours, along the bank. It closes round a new place once our light is all over it. The lime is only this line, not lights at the edge.

**3. Hurt.** House's bar is half as large again. At 3 tenths or less, house and bar flicker red 1.5 times a second (limit 3); reduce motion: steady red. A place the last raid took lies in a dark red scar with embers. It stays until the next raid is over or the place is won back; I took that as "the next turn", say if you mean the next run.

**4. Raid waiting.** DEFEND is 1.5 times as large and pink, NETWORK white.

**5. Signs.** SOLACE HQ's name is larger and white while shut. TIER is a size larger. My proposal, built: a place out of reach has no disc until it is pointed at, then it says why. A lost place has the red slash, its name and LOST in red. LOST is a new word on the map: yours to approve.

**6. The hint's arrow** ends at the nearest place ahead, here NORTH MAST.

**The blurred check,** brightness of 255: first picture ours 116, Solace 85, bay 50. Last picture ours 59, Solace 47, bay 52. Before this round the last was 74, 53, 58: the quarter of darkness costs that, and our lead over Solace fell from 21 to 12. If the critics call the last picture dull, turn `finale_dark` (0.25) down first.

**Found and fixed on the way:** the line made errors down in the street, where half of it lies behind the camera. It is drawn on the map only.

**Tests:** 558 chosen by the difference and 140 more, 0 failing, 8 pending (they need a window), at e3b407d0f. After the last change (two shader files) 160 again, 0 failing. The full suite was not run.

**Cost:** 15 draw calls and 247 000 triangles, as before. On the software renderer, old and new shaders in turn: 598 and 647 ms, 687 and 707 ms. So 3 to 8 % slower, about as much as two runs differ. Measured before the last shader change; not measured on a real graphics card.

**Other views looked at,** as stills before the last change, which acts on the map only: title, Solace's quarter, a street, a raid's map. Nothing wrong. Not looked at: the first night, the end of a campaign, a saved run taken up again, the red flicker in motion (tested only).

**Numbers** in `CityViewLookData`: our_hues, our_line, quarter_ink, finale_*, shaft, home_*. The clusters are in the shader (`cv_our_blocks`).

**A fault of mine:** my last reports went to the bottom of this file, not the top. They are in order now, newest first.

# THE LIT CITY HAS SHAPES: 87eb7a85f

On f56132e27. **For the critics:** the new sheet `films/city_five_states.jpg`, single pictures in `films/city_states/`. **For you:** `films/city_before_after.jpg` (left f56132e27, right now) and `films/city_before_after_blurred.jpg` (the same, blurred by 40 px).

**1. The speckle:** windows on ground that is not ours keep together: quarters lit, quarters nearly dark, patches of about 600 m; their roof lights and small signs follow. Counted in the first picture: lit area 23 % less in the east, 33 % less by Solace. The contrast from block to block rose from 0.25 to 0.65 and from 0.35 to 0.62.

**2. Five main roads** shine as guides, white-green on theirs, warm on ours. The game picks them from the city: the longest straight runs with houses on both sides. From the slant the houses hide the road itself, so its light also lies on the walls and roofs beside it. **Not fully what you asked:** by Solace and through the teal quarter they read as one line; in the east high houses still break them into pieces.

**3. Neon** is half as strong again.

**4. The last picture** keeps its blue quarters and its water: the water holds 80 % more light everywhere, the bank more of the city's.

**The blurred check,** brightness of 255 in the first picture: ours 104 and warm, Solace 85 and cold, nobody's east 38, the bay 50. In the last: ours 74, Solace 53, the bay 58. So ours leads in both, but **in the last picture the bay is a little brighter than Solace,** which has lost its powers by then. The coast reads in all five. If Solace should stay second to the end, raise `core_least`.

**Numbers** in `CityViewLookData`: their_blocks, guide_life, neon_life, water_life, bank_life, core_quarter, our_gain. How many roads: `CityGuides.MANY`. The size of the patches is in the shader (`cv_blocks`).

**Cost:** still 15 draw calls and 247 000 triangles. A picture takes 551 and 594 ms on the software renderer; the shaders of f56132e27 took 583 in the same hour, so no difference I can measure. Finding the roads takes about 50 ms once, on the thread that builds the city. Not measured on a real card.

**Other views looked at,** as stills: title, Solace's quarter from the street's height, a street, a raid's map. Nothing wrong there. Not looked at: the first night and the end of a campaign in motion.

**Tests:** 5 scripts by diff, 57 tests; then 16 scripts with title, world, first night, tower and all that scan the sources, 157 tests; 0 failing in both. New test for the main roads. Full suite not run.

**Still open, cityraid's:** right after DEFEND the lamps of two places flash, the Heat line says RAID AT 50 and their way is drawn again as an arc.
# A LIT CITY, BEFORE AND AFTER: f56132e27

On 54d5078cf. **Look at** `films/city_before_after.jpg` (left before, right after, the five states from top to bottom). Single pictures: `films/city_states/`; new sheet `films/city_five_states.jpg`; `films/city_alive.mp4` (5 s, the traffic moves).

**1. What is not ours,** all cold and a step below ours:
- Solace's quarter glows green-white from its tower. It sinks with each power taken, so a late city also shows how weak they are.
- Their main streets: a pale ribbon with moving head and tail lights.
- A few quarters in neon: blue, violet, teal. No pink or amber there, those are ours.
- The bank lies in the water, green before their tower.

**2. First evening:** our ground is the warmest thing and warms the houses round it. The extra warmth fades as we grow and is gone at seven places. Less smoke while we are small; it had covered half of our ground.

**3. SOLACE HQ:** the beam is green and weaker there. Lengths of the tower without power now stand in dim green instead of grey, so the whole tower can be read; what burns is clearly brighter. The light at its foot stays yellow: it can be taken.

**Cost:** 15 draw calls and 247 000 triangles, before and after. Time of a picture on the software renderer: 530 ms before, 550 and 556 after (4 to 5 %). Not measured on a real card.

**The same light is in every view of the one city.** I looked at the title's skyline with the tower, a street, a room's door and a raid's map: nothing wrong there. Not looked at: the first night and the end of a campaign in motion.

**All of it can be turned** in `CityViewLookData`: core_quarter, neon_life, traffic_life, bank_life, our_glow, their_beam.

**Tests:** 7 scripts chosen by diff, 96 tests; then 16 with title, first night, world, tower and all that scan the sources, 140 tests; 0 failing in both. Full suite not run.

# THE RAID IS ANNOUNCED IN RED, AND FIVE STILLS OF THE CITY: 54d5078cf

On batch 26 (814cab38e).

**For the critics:** `films/city_five_states.jpg`, no captions, read row by row: first evening, after a win, raid announced, HQ hurt, late campaign. The single pictures lie in `films/city_states/`. Places are won and the raid is called by the campaign's own rules; credits, Heat and the damage are set by the lab (`b_city_states.tscn`). The game's own words are in the pictures.

**Film:** `films/city_raid_way.mp4` (new, 7 s). In it the name still stands 7 px higher and grazes the ring; the stills show it as it is now.

**The announcement**
- The pencil draws their real way, then **red light flares once on the place they want** (1.1 s) and its sign grows with it. I read "red flare" as light on the ground, like the flare of the open places, not as a rocket. Say so if you meant one.
- Once for each raid, not again after buying or closing a panel. Reduce motion: only the end picture.

**Two faults the film showed, mended**
- The arrow ran over the sign of the place. It was laid while the camera still moved, and it ended where the streets end, not at the ring. It now stays on the ground and stops outside the ring.
- The arrow crossed the name. The name stands under the ring now, as in cityraid's picture after DEFEND.

**Still open, cityraid's (told):** right after DEFEND the lamps of RAVEN MAST and CRANE YARD come on for a moment, the Heat line says RAID AT 50, and the way is drawn a second time as an arc.

**Tests:** chosen by diff against 814cab38e: 14 scripts, 132 tests, 0 failing (on 14c3d346b). After the last move of the name: 11 scripts, 112 tests, 0 failing, with all that scan the sources. Full suite not run.

# FOR BATCH 26: TAKE 2882cc454, NOT 8b31adc74

**Correction:** 8b31adc74 was not green. test_visual_lint_static was red (two `Color.TRANSPARENT` in raid_board_tip.gd and raid_board_words.gd, from cityraid's merge). A selection by diff did not pick that test, so my wide run had not shown it. Mended, both take `Palette.CLEAR`; cityraid is told.

**New in 2882cc454,** both seen in the film `films/city_raid_way.mp4` (9 s):
- While a raid is at hand DEFEND and NETWORK hang in the lowest corner, where JACK IN is else. NETWORK had covered the place their way starts from.
- The sign of a waiting level is away while a raid runs. It had stood loose over the city and over the raid board.
- The red way starts at SILK MARKET before and after DEFEND. **Still open, cityraid's:** before it is a wavy line, after DEFEND that is wiped and drawn again as an arc.

**Tests:** 13 scripts, 111 tests, 0 failing: city page, raid from the city, city view, level way, panels' raid, and the 8 that scan the sources (lints, tokens, sorts). The wide run of the entry below stands on 34b9eb590; it was not repeated for this small change. Full suite not run.

# FOR BATCH 26: 8b31adc74 IS GREEN

On batch 25 (561ea7fa9), with cityraid 66c545ac3 (the map shows the way a raid really takes, none before it is known).

**The wide run** (206 scripts, on 34b9eb590; 8b31adc74 adds one line to a test):
- 0 failing tests. Two shards ran to their end (137 scripts, 1059 tests, 15 pending).
- The third was killed by the system: **out of memory** (kernel log: this process 5 GB, all three 14 GB on a 15 GB machine). Its scripts were then run one by one: all pass. That very likely explains the broken shard of the run before too. On these machines a wide run wants `-j 2`.
- test_panels_pages left the setting `by_mouse` changed, on the hub as well: one line puts it back. Green now.
- Full suite not run.

**Not seen on film yet:** the red way before DEFEND, now that it is the real one.
**Merge note:** `raid_board_for_good.gd`: your new block kept, with cityraid's guard `view._what.is_empty()` in the condition after it.

The films of the entry below still show this state's row and doors.

# STICKER DOORS, WHAT MOVE IN SHOWS, A RAID FROM THE CITY: 2648d58c7

On batch 24 (bbf5a785b), with cityraid d1add5bb3 merged in. **Its wide run is going; take it only when the result stands here.**

**The wide run on b692360b1 (119 scripts) was not green.** Take 2648d58c7 instead. What it found:
- test_b_city_page: the sign of our HQ was drawn far off the screen and the engine complained. Mended: signs off the screen are not drawn.
- test_the_climb: (a) runend's end of a run took over a fight lost on the climb, which its own comment rules out ("their HQ has no street"); one condition added in `b_run_end.gd`. (b) a lock left behind: your own line of batch 24.
- One shard broke off while test_b_city_page ran; its other scripts passed alone. Cause not found; it may be the crash you gave to end.

**Films:** `films/city_doors.mp4` (HQ, MARKET, the table; 12 s) and `films/city_round_joined.mp4` (new).

**Done**
- HQ and MARKET are white stickers, the corner peels, credits in lime beside them.
- **Key H:** the HQ tab at the top has the same key and opened the ARCHIVE. On the city both now open the table of notebooks (the ARCHIVE is one of them) and close it again. Two small additions in panels' files (`PanelPlace.hq`, `PanelLayer.open`).
- MOVE IN: only RUNS START HERE. The places were not hollow yet while it was pointed at; now their lamps go out then.
- The way up ends with any press, as before (test_b_city_page's flows end it that way).
- City to raid and back: in cityraid's film (`bh6_raid_in_the_game.mp4`) there is no cut on the way home, the places come up again and flare. Next cityraid gives the map the real start and way, so the red way is the same before and after DEFEND.

**Tests so far on this state's parts:** city page 10, climb 13, each 0 failing, both before batch 24 was merged.

# HQ AND MARKET, THE TABS, AND PAINT THAT TRAVELS: b692360b1

On batch 23 (6e97064a9), with panels b29ad80f1 merged in. For batch 25.

**Films:** `films/city_round_joined.mp4` (a whole round with the new row; made at 3777e7d1f, before the paint and batch 23) and `films/wedge_paint_spin.mp4` (two turns of the four-wedge fight, b692360b1; the wheel spins at about 0:10).

**What is new**
- Lower left: HQ and MARKET are doors, the credits stand beside them. HQ opens the table of notebooks, MARKET opens it at WAR CHEST. The hand is always the people. The MENU sticker is gone.
- PAUSE, HQ and CREW come only when the news of a run are told.
- Leaving says "CONTINUE on the title picks it up", no BREACH.
- **Paint:** a wedge of ours is painted once, where it stands then; blots, torn edge, splashes and drips turn with it. No jump, at most the number of pictures of before. The blurred icon under the sign stays upright.

**Questions**
1. The drips turn with the wedge, as dried paint, so after a spin they no longer run down; pools can stand at the outer rim. I would keep it: running them anew would be the jump again. Fine?
2. Seen in the spin film, old, not from this change: **the numbers and our icons stand still while the wedges turn below them**, and jump over at the end. Cause: `FwSvgText.draw_item` sets the drawing back to no turn after each text, and the crisp icons drawn after it lose the turn too. Mending it changes the look of the fight (the hub must then be kept still), so I left it to fight and told them.

**Tests**
- 8 scripts (city page, run's end, the bot, wheel paint, fight flow, id sort, suite): 50 tests, 0 failing. Schema smoke test: exit 0.
- An earlier run before batch 23 (140 scripts, stopped with one of three shards unfinished) had three red scripts: test_tools1_bot, test_no_bare_id_sort (panels had mended both) and test_b_run_end (I took runend's own two lines). All three are green now.
- The wide run on b692360b1 is going; its result comes here.
- Not seen on film: the table of notebooks opened from the city, and the flare after a raid (waits for cityraid). Full suite not run.

## 31 Dec, 06:35: A WHOLE ROUND WITHOUT A CUT

**`6eb7bfa85`** on `claude/helper-city`: hub e6828fa4b, runend abb1f997e and fight 6c65c9687 are merged in.

**Film: `films/city_round_joined.mp4`, 37 s:** city, down into the street, a room, its fight, reward, out of the room, the street turns ours, TAKEN, the loot over the street, up into the city, MOVE IN. No cut, no wall. Still true: one room is played and won by the test key, then the rest of the street counts as cleared.

**Your four points**
1. The cut after a won site: gone, with runend's part.
2. The flare after a raid on film: waits for cityraid. They build slice 4 on `c82e81646`; I told them where to join.
3. MENU, ROSTER and ARCHIVE of old are still in this film: they go with batch 23. Then I do HQ and MARKET with the credits, the rule that all of it waits for the news, and look that none is left.
4. `test_sc4a_dev_strip`: **491 s before, 69 s now**. After every spin each of our wedges was painted anew, pixel by pixel, because the paint hung on the wedge's number: 518 paintings in 506 moves. Now it belongs to the place on the ring and the type, and is kept: at most about 60. The painting itself is a quarter faster, byte for byte the same (60 compared). **The player gains too:** that was a stop of up to some seconds here after a turn. What changes to the eye: after a spin a wedge has the blots of its new place. Not 20 s: the rest is 60 first paintings, 19 rooms and the rules' own test. The manifest says 69 now. Files of fight: `fw_wheel_view.gd`, `fw_wedge_paint.gd`.

**Words:** done in the port's map (MOVE IN, BACK TO x), the bar and the loss page (NETRUN), the bots' lists. Open: one line in `exit_dialogs.gd` ("BREACH on the title picks it up"); panels rewrote it, so I do it on batch 23. "Run health" and "runs the street" I left.

**Seen in the film, not mine alone:** the bar over the loot says Heat 3 already, the city then starts at 0 and counts to 3. Runend's bar or my count should give way; I would let the bar over the loot keep the old number.

**Tests.** 14 scripts round the join: 120 tests, 0 failing. The quick check against `c82e81646`: parse, smoke, content green, tests **red by one**: `test_raid_live` failed in its shard and passed alone. With five of the city's and raid's scripts before it, it passed as well (38 tests). It waits 600 frames for steps worked out on a side thread, so a busy machine may be the reason; not proven. For cityraid. Full suite not run.

## 31 Dec, 05:30: slice 3 joined with slice 1, their HQ, the level rule, the critics' four points

**Finished: `bb7cd13f7`** on `claude/helper-city`: fight's 6cd214a44 and answer's bd7335123 are merged in. Fight's newer d0dab7c60 (hub batches 19, 20) is not in yet: it is my next step.

**Films (12 pictures a second)**
- `films/city_round_joined.mp4`, 32 s: city, street, one room with its fight, reward, city. On slice 1's street; the purple street is gone.
- `films/city_to_their_hq.mp4`, 22 s: storyboard H1 in the game, three powers out, then the first room.
- `films/city_run_lost.mp4`, 15 s: somebody does not come back, credits are counted down.

**Is it a round without a cut? Not wholly.** City to street to room: none. Two places are left, both at the end of a run:
1. The reward page after a won site has its own background: a hard cut there.
2. The way home then starts inside the closed room and goes through its wall for some frames. Runend's last picture belongs exactly there; I leave both to them.

Only the first room is played, its fight won by the test key; the rest of the street is cleared at once.

**The critics**
1. Until the first run has started: PUT SOMEONE ON A PLACE in marker beside the photo, which lifts. Tabs are larger, credits always stand beside them.
2. Words, below.
3. New film, above.
4. The way up takes 1.7 s instead of 2.2 s; when the city is the player's again, every open place flares once. MOVE IN / BACK TO HQ are there as soon as the camera stands. Part of the waiting they saw was my film script. After a raid the flare comes too, but I have not seen it on film.

**Words: one per act**

| Act | Found | My pick |
|---|---|---|
| start a netrun | JACK IN (city, port's map); "SEND" as my own tab | JACK IN. The tab is CREW now |
| end a turn in the fight | SEND IT | SEND IT, for nothing else |
| move to a site | MOVE IN (city); GO, "move up to", "Move X up" (`b_map_view.gd` 790 to 858) | MOVE IN; the port's map should say it too |
| stay where one was | BACK TO x (city); STAY, "hold x" (port's map) | BACK TO x |
| the run itself | netrun (most pages); "run" (bar) | NETRUN |
| start or go on with the game | "BREACH on the title picks it up" (`exit_dialogs.gd` 49, 50; `b_title_view.gd`) | doors' START / CONTINUE; BREACH goes |
| an enemy's wheel | BREACHER, BREACH (standing) (`b_wheel_breach.tres`, generated) | leave it: then breach means only this |

Changed by me: SEND to CREW. The others lie in files of others; say who does it.

**Their HQ:** up the Core, our struck lengths and their burning ones, the gate, then its first rooms in the street at the Core.

**Questions**
1. **The climb does not fit the port's rules as it stands.** The port's run there is an ordinary street: 10 steps, up to 3 rooms side by side, 24 to 28 rooms (4 seeds). H1b and rooms' `HelixRouteData` have two strands. Which gives way? My proposal: a third window per floor, since the rules are the port's. Until you say so it stays in the street.
2. Who won a site, and who fell at their HQ, is not shown on the way there: it needs end's crew book (slice 5). Fine as it is until then?

**Batch 15's rule** (an owed event waits): the port has events only in rooms, none at our HQ. Nothing to guard.

**Tests.** `c9aa3f640` against 6cd214a44, 169 scripts: one failure, `test_import_b` (answer's two level numbers written into a generated file). Fixed, passes now. One of three processes was killed for want of memory; all its scripts then passed alone. `bb7cd13f7` against that: 149 tests, 0 failing. The quick precommit check against c9aa3f640: parse, smoke, content and tests all green. Full suite not run; taking up a saved run is not tested.
`test_sc4a_dev_strip` takes about 500 s instead of the 20 s in the manifest, on fight's 6cd214a44 as well: not from here, but it makes every wider run slow.

**Files of others touched:** `b_game.gd`, `b_stage.gd` (`leave(keep)`), `run_bridge.gd` (`takes`), `run_on_street.gd` (comment), `hq_approach.gd` (`go_in(to)`), `answer_view.gd` (credits), `b_cell_config.tres`.

## 31 Dec, 03:35: slice 3, first part. `claude/helper-city` at fdc3f054e

The city is the map of the joined game. The branch is a real merge of fight's c9ce90689 with ours; it does not contain slice 1 or the hub's batches 13 and later.

**Film:** `films/city_round_joined.mp4` (28 s, the real `BGame`): place, person, JACK IN, down, the port's street page, its reward page, up, the news, MOVE IN. The rooms are left out: the run is won by a call of the rules' own end of a street. It replaces `port_rounds.mp4`, which was made from recorded facts.

**What works**
- `BCityPage` (`scripts/ui/b/b_city_page.gd`) stands for the screens `map` and `brief`. Every press is a move of the port's rules.
- MOVE IN / BACK TO … hang at the place just won. Nothing else can be pressed until then, as in the rules.
- A called raid stands in the city as DEFEND and opens the port's raid page.
- NETWORK opens the port's own map (moving people between posts, HQ, workshop); TO THE CITY leads back.
- A run taken up from a save is told from the save on (written, not tested).

**Tests:** selection against c9ce90689: 689 tests, 0 failing, 9 pending. Schema check passes. Not run: full suite, precommit.

**Not there yet**
- The street page is the port's, so there is a cut at the bottom of the way down and before the way up. Slice 1 closes it: `BStage` should take over at `BCityPage.in_street`, and give me the run's end for `round.run_over`.
- The run at Solace's HQ: the port's page comes at once.
- Title to city: a cut, the title is still the port's (slice 5).
- A length of the Core lighting up again after a raid: waits for `EndCampaign` in the tree.
- MENU is a sticker of mine only until the panels know the campaign (slice 2). Credits are seen under MARKET only.
- The answer's level rule is not in: I took their adapter from before it (0fa1dc182).
- Nothing shows at which place somebody is posted; the hand looks the same.

**Seen in the port's rules, for the designer:** a run starts from the runner's post. After MOVE IN with only one operative, Crane Yard and North Mast are out of reach and their lamps go out. That is right by the rules, but the city does not say why. My proposal: tell it on the MOVE IN sticker's hover. Shall I?

**Files of others I touched**
- fight: `b_game.gd` (choice of the page, the ground under the screens, NETWORK), `run_world.gd` (street from `CityCampaign.place_of`), `run_bridge.gd` (page changes as callbacks for the three ways of batch 12).
- answer: `city_answer.gd` moved in, one function added; `tier` in `city_view_model.gd`.

**Next:** when slice 1 is up I merge it and join both ends of the street, then Solace's HQ.


## 31 Dec: to the group "end", about the five lengths of the Core
- **Already in:** since 8ac0adca7 (claude/helper-city) `CityCampaign` fills `powers` from the port's boss table, A3 to E3, from the foot up; the README's wrong line is gone. I read your `EndCampaign.powers` (claude/helper-end): same table, same order, same rule, so city and H1 / H3 agree today.
- **One source:** yes. When both files are in the joined tree, `CityCampaign` takes `out` from `EndCampaign.powers` and my own lines go. Not before, so that neither folder needs the other.
- **A length that burns again after a raid:** I show it, in the city, when the raid's losses are told (slice 3). `GenomeCore` can already run a length up. You need do nothing.

Waiting for the joined tree on claude/helper-fight (not there at 02:00 UTC).

## 31 Dec: correction from the group "answer" taken in (8ac0adca7, claude/helper-city)
I had written that the five bars on their tower mean nothing in the port. Wrong: AUTOCLAVE has five abilities, each off while its tier 3 site is ours. `CityCampaign` now shows that, and also repairs waiting at our HQ, and a raid that is due while "stay or move in" is still open. In the port's tree: 9 of 9 of mine, 11 of 11 of answer's on top of it. The handoff folder only; the running game is unchanged, cf7afb49 stays.
The film `port_rounds.mp4` was made before this: in it the tower's third-run bar does not go out.
Slice 3 also gets the boss run's street or way in at their compound (agreed with fight).

## 31 Dec: film of the port's campaign on the city (c4bbe3ee9, claude/helper-city)
**`films/port_rounds.mp4`**, 50 s: the first three runs of seed 2 (Raven Mast, Iron Yard, Iron Yard again deeper), crew growing after each, and the raid that the third run was said to bring stands at the place shown. The facts are the port's own: its bot played by the rules and what the city was told was recorded; the fights are left out. It is a lab scene (`port_rounds_lab.tscn`), not the joined game.
- **Correction:** this report was up for about a quarter of an hour before the film was, and spoke of brown columns on the third way up. They are the smoke over our own ground; the camera rises close past it, and for a moment it looks like flat shapes. Small; world may want to fade it near the camera.
- fight and rooms have been told about the street table. The posts question is open in DECISIONS.
- cf7afb49 stays the hash to join; what came after it is only the handoff folder, this lab and two notes.

I rest until the joined tree is on claude/helper-fight.

## 31 Dec: the port's campaign on the city, first half (9327a34f1, claude/helper-city)
`docs/handoff/city_port/` (README there): `CityCampaign` filled from `BCampaignSession`, with its places and its test. 7 of 7 pass in the tree of `port-campaign-b`; a wrong raid target makes the test fail. Nothing in the running game changed, so **cf7afb49 stays the hash to join**.
- The drawn city fits: five districts beside our HQ for tier 1, five at the edge for tier 3. Only three in the middle, so chains A and C have two sites in their outer district, one after the other.
- **For fight / rooms:** the run's street must come from `CityCampaign.place_of`, not `RunWorld.place_of`, or the camera dives to one district and the run stands in another.
- What CityView needs from `BGame` is in the README, for fight.

**Questions (nothing waits for them yet)**
1. In the port a posted person can still be sent, and starts from their post. I follow that; J2.12 locks them. Right?
2. "Stay or move into the site" after a won run: my proposal is that the city asks it, at the place just won. Agreed?

**Waits for:** the joined tree on a branch I can fetch. Then: the city as `BGame`'s map, the way down and home, films.

## 31 Dec, 00:45 UTC: finished hash cf7afb49 (claude/helper-city)
The city is the campaign's map in the real game, `city_view.on` = true. In it: hub ae68bcf9, doors 577ba6bb, raidend 023fe33a.
- **Before/after of the first map:** `films/city_life_before_after.jpg` (left before, right now; top first round, bottom mid campaign). Measured on a patch that is not ours: 28 to 39, 36 to 45 (of 255). One number: `their_life`.
- **Films:** `campaign_map`, `campaign_home` new, with the lit city; `campaign_left`, `campaign_pages` older.
- **A tide raid waits:** nobody can be sent, no JACK IN is offered, DEFEND opens the raid (tested). Any other refused JACK IN shows its reason as a note over the city.
- **What NETWORK still holds:** `docs/CURRENT.md`.
- **Tests:** 1923 run, 2 failing. `test_art11_campaign_end` line 304 fails on the hub too. `test_art9_4a_shop` passes alone, failed after others with "Parameter material is null" in the dummy renderer; not checked on the hub.
- **Headless** the city counts as off: the older HQ tests test the old page. The city is covered by `test_city_campaign`, `test_city_campaign_map`, `test_title_and_city` and the films. So no `refused` switch was needed.
- **Files of other groups touched:** hq_scene, netrun_scene, run_world; run_bridge, title_city, title_scene; run_end_stage, end_world; world.gd, world_house.gdshaderinc, world_lab.
- **Not done:** raids keep their old pages and city; the boss run its old covers.

Next: `CityCampaign` from `port-campaign-b`, by fight's JOIN_PLAN.
