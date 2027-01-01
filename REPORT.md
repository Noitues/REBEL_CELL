# Reports of group "rooms", newest first

## 2027-01-01, point 7 on hub 33 (`4e4bc53d4`): FINE, nothing to mend

The x2 at the top needle is whole, looked at in two fights (FIREBREAK and SEPSIS CLUSTER, seed 1, 1920x1080, before the first spin): `stills/hub33_top_needle.png`. Other window sizes and other fights were not looked at. The rooms' own work looks right on the hub in these two fights. No new commit on `claude/helper-rooms`; it stays at `cb5da2253`. No tests run on the hub.

## 2027-01-01, FINISHED for batch 34: six of the seven points and the climb's lines: `cb5da225342cc4bf5887e912b76af18b430db9ae` (built on `2569e84e8`)

1. **Signs of life.** Each ordinary enemy has one moving thing: FIREBREAK's iris opens and shuts, INTAKE's coil turns and its eye lights, a crack in SEPSIS's large egg opens and shuts, PURGE's ice grows, the syringes empty and fill. In the street's windows, the hall and the fight. Still when effects are reduced. `stills/b34_signs_of_life.png`: six moments, 0.8 s apart.
2. **Hues.** FIREBREAK's room is violet, its iris stays orange. Green, blue, gold, violet, pink for the five. Two rooms with the SAME enemy in one choice still look alike (climb, step 0: INTAKE twice). `b34_choice.png`, `b34_firebreak_fight.png`
3. **Elite.** Bars a little over half as thick; the cool side is a dark bluish red. `b34_elite.png`
4. **INTAKE DAEMON.** The coil is light, its tank darker.
5. **SEPSIS in the fight.** The eggs keep 22 % of their light instead of 50 while the wheel is played, the eggs on the shelves have half. `b34_sepsis_fight.png`
6. **Overview.** Rooms behind us have no icon, walked or not; only the line stays. The room we stand in keeps its mark. `b34_overview.png`
7. **The x2 at the top needle: NOT checked.** It is still cut in my pictures, because fight's repair is not on my branch. I look at it when you name hub 33.

**The climb's white lines** are three times as thick as before (1.7 instead of 0.55 of the street's).

**A mistake in my last report:** I said no room shows its object twice. In `2569e84e8`, which is in 33, INTAKE DAEMON 3 at step 0 still does: the copy behind the window, and the real one at the window's edge. Fixed here: while the copy stands there the real one is away. If 33 is still open, this is the commit that mends it.

**Checked:** 1147 tests in 118 scripts, 0 failing, 20 pending; schema smoke and content validation pass, on this hash. Two new tests (something moves in every ordinary enemy and stays in its place; behind us only the line), one made stricter (once, never twice). One test helper now also counts the moving parts.
**Not checked:** a real graphics card, draw calls (each fight hall has one more mesh), the movement as a film (I looked at stills).

## 2027-01-01, FINISHED, the climb and a lost fight looked at (your note of 01:48): `2569e84e81d464f4c740ecba4afb11a0077c32c2`, please join it in 33

**The climb was not right.** In two of the three first choices (and in FIREBREAK, a RACK and an EVENT higher up) the window did not show who waits: there one looks into the rooms from the side and saw only a side wall. Now every window of the three choices I looked at shows it: `stills/climb_step0_after4.png`, `climb_step3_after4.png`, `climb_step7_after4.png` (1280x720).
- The object stands at the wall one sees through the window, so in the climb it can be left or right. The object itself is the same as everywhere.
- Where even that is hidden, a copy stands right behind the window until the camera is on its way in, as in the street's windows. For a moment of the way in the real one takes over; I looked at stills of it (0.1 to 0.85 s), not at a film.

**A lost fight is right:** DEFEAT, the wheel empties, the door stays shut, DOWN, out through the window, SAFETY NET USED. `films/rooms_lost_fight.mp4`, 1280x720, the fight of room 1 lost by the dev move. New in the walk tool: `--lose=<room>`.

**Checked:** 1145 tests in 118 scripts, 0 failing, 20 pending; schema smoke and content validation pass, all on this hash. The run before (`b0a4feafe`) had one failure, my own new check, and it was right: from the front a room showed its object twice. Fixed in the code, the check is as it was.
**New test:** what waits is seen through every window of a choice, and never twice from the front or from inside.
**Not checked:** a real graphics card, an event that turns into a fight, draw calls in the climb.

## 2027-01-01, FINISHED, your order of 23:29 for batch 33, on hub 32 (`9cb1183fc`): `6d6fab2c38acd8158dc91b0b761a5375dbd4325a`

**Pairs to judge**, 1920x1080, same seed, room, moment and camera, `stills/pairs/<n>_before4.jpg` (= `d51ec9484`) / `<n>_after4.jpg` (= `3c4c184bd`, same picture as the finished hash):
item 1: 1_choice, 2_choice, 6_choice. Item 3: 6_elite_050, 6_elite_page, 3_fight_page (tank room). Item 6: 2_fight_page. To look at, not asked for: 1_fight_050, 6_overview.
The before pictures are older than batch 32, so the legend and the JAMMED words that left with the hub are in the pairs too. In 2 and 3 the object itself changed on purpose (item 1). All 18 rooms on one sheet: `stills/enemies_18.jpg`.

**Done**
1. **One enemy, one picture.** 18 enemies, 18 objects, chosen by the enemy's id, the same in every street, window and room. I had room to build them all, so the table comes with the work: it is in DECISIONS, "One enemy, one picture". Shop = board of goods, event = large screen, stash = open box.
2. **Sticker:** name and sword; FIGHT only on the one pointed at or chosen. In the overview a name has no room, there it is the sword alone. Elites keep the word ELITE and now carry their name too.
3. **Elite:** red falls off, the other side is cool and dark; the creature is whole; bars are thinner. Tank and all other rooms have the cooler second light too.
4. **Into the fight:** what covered the wheel was the lid of the burst tank on the left, not a lamp. It is smaller and stands at the wall; the whole wheel is free. While the door is still closing, the object on the right stands before the wheel's edge.
5. **Overview:** behind us and closed: icon stays, dim. Later rooms evenly dimmer. Walked way thinner than the next step. The elite's icon is there when it is closed.
6. **2_fight_page:** the lit object gives up half its light while the wheel is played. The legend is gone with batch 32, so there is nothing to agree with fight.

**Draw calls for one picture** (`35d4afe1f`, before any of the new light / now)

| | room 1 | room 2 |
|---|---|---|
| street, choice | 723 / 739 | 723 / 739 |
| overview | 749 / 760 | 745 / 746 |
| way in, half | 502 / 484 | 496 / 485 |
| fight page | 1052 / 921 | 1062 / 931 |

The fall on the fight page comes from hub 32, not from me. Draw calls only: what the light costs per pixel on a real graphics card is not measured.

**Found on the way, to fight:** since batch 32, every picture in the street after the first fight cost about 600 draw calls more (1335 instead of 739). `BStage.ring_print()` (the ring on the reward page) was drawn again every frame until the next fight. I changed one line in `scripts/ui/b/b_stage.gd`: it is drawn only while a page shows it. The print still stands on the reward page (looked at in two rooms), and `test_b_stage` checks that no ring is drawn in the street.
**Also fixed:** objects stuck out through closed shutters.

**Checked**
- `3c4c184bd`: 1144 tests in 118 scripts, 0 failing, 20 pending; schema smoke and content validation pass.
- After it only the line above and its check: `test_b_stage` and `test_b_reward_screen`, 15 tests, 0 failing. The wide run was not repeated.

**Tests changed on purpose:** "no room of a step looks like the next" is replaced by "every enemy has its own picture and has it everywhere" (two doors with the same enemy now look the same); elites have a name; the sticker says FIGHT only when pointed at. **New:** the street knows the enemy the fight then has, for fights, elites, racks and the boss.

**Not checked:** the fast tier as a whole (memory), a real graphics card, a lost fight, an event that turns into a fight. The HQ climb was not rendered again after this change. No new film. The hub has moved on (`1ed323f75`); not merged.

**For you or the designer to confirm:** the windows now show beforehand which elite and which rack wait, and elites say their name. The rules drew them beforehand already; only the player did not see it. If that should stay a secret, it is a small change.

## 2026-12-31, FINISHED, your order of 20:53 for batch 32, on batch 31 (`b568aae30`): `d51ec9484eae814f1d171f03bc59acb3450d1c93`

**Pairs to judge:** `stills/pairs/<n>_before3.jpg` (= `35d4afe1f`) / `<n>_after3.jpg`, 1920x1080, same seed, room, moment and camera: 1_overview, 3_overview, 6_overview, 1_choice, 2_choice, 3_choice, 6_choice, 1_fight_050, 1_fight_page, 2_fight_page, 3_fight_page, 6_elite_050, 6_elite_page. The before pictures are older than batches 30 and 31, so differences that came with the hub are in the pairs too. HQ climb, after only, 1280x720: `climb_overview_after3.png`, `climb_step7_after3.png`.

**Done**
1. **Each room's object is a light.** Tank, ice, gold, cage and samples throw their colour on walls, floor and the wheel's rim; in the street onto the facade and the wet road, where rooms above each other lie one behind the other, each in its own colour. The objects have grime and pencil strokes. What is no choice is darker.
2. **Overview:** the wet road mirrors again, the holo signs are weaker, icons hang on their window's edge, where we are has one large sword, the walked way is thick and green.
3. **One sticker per room:** number, word, enemy's name and sword; it touches its window and lies on no board (the house gives its board up). The first choice says FIGHT too. The closed rooms' bright orange is gone.
4. **Rooms:** goods on both sides, darker. The elite's cage is as high as the room, with something coiled in it.
5. **HQ climb:** small signs instead of white dots; FAST MENDING touches no window. From afar the room's sticker takes the side where it hides least.
Names, STASH, shop colours were in `88b4c85bb`.

**Checked**
- On `f74c13429`: 1026 tests in 106 scripts, 0 failing, 20 pending; schema smoke and content validation pass (validation prints the same 9 script errors about the autoload Fx as before).
- `d51ec9484` changes two shader files after that (colour of the wet road, light on the rim). On it: 118 tests in 7 scripts, 0 failing, and all pairs above. The wide run was not repeated.
- The two climb pictures are from just before `f74c13429`.

**Tests changed on purpose:** the sign hangs on the window's edge (was: beside it); a sticker touches its own window and no other (was: covers none); FIGHT stays after the first press (was: GO IN); the lit thing's height does not hold for the elite's cage, which has its own check. `room_sign` is on the "not a sticker itself" list of `test_stfx2_every_sticker`: it is the print on a VinylSticker, which peels, lifts and slams.
**New tests:** only choices throw light; one sword where we are; from afar a sticker hides as little as it can.

**Not checked:** the fast tier as a whole (memory), a real graphics card, what the new light costs per frame, a lost fight, an event that turns into a fight. No new film.

**Known:** in the elite fight the title LIFE SUPPORT and the turn signs lie over the top of the cage. They stay readable; the title is fight's.

**To world:** I changed `wet` in your `content/config/world_look.tres` from 560/300 to 980/520, so that the road mirrors in the overview. The ground is therefore wet earlier on the way down from the city too. `world.step_back(over)` is not in yet: `267494eda` is not on the hub.
**Still open with the designer:** red light before an elite fight, or the short dark moment again. Red stays until they say.

## 2026-12-31, FINISHED, your order of 20:12, on batch 30 (`3aed80c93`): `88b4c85bb697db27a52b3722f990544ddc4d29c4`

It holds everything of the section below too: take this hash.

1. **Who waits:** a plain fight's door says FIGHT and, small below it, its enemy's own name, the one the fight has as its title (INTAKE DAEMON, SEPSIS CLUSTER, FIREBREAK). Pictures: `stills/pairs/1_choice_names.jpg`, `2_choice_names.jpg`, `3_choice_names.jpg`; the letters are one step larger since (15 instead of 13 px). Not shown in the street's overview: too small to read. ELITE names nobody, because you wrote "a fight's door"; its enemy can be known beforehand, so say if you want it.
2. **STASH box:** it slides in over the street from below and off again as the camera goes on. The other events' torn page does the same.
3. **Shop:** its walls keep their colour until the camera is out of the window; only then the room turns ours. The same for rest and event.

**Film:** `films/rooms_event_and_shop.mp4` (14 s, 12 pictures a second, 1280x720): event, overview, shop, out.

**Checked on exactly this commit:** 761 tests in 77 scripts, 0 failing, 8 pending; schema smoke and content validation pass. New tests: the name on the door is the enemy the fight really has; the box comes from under the picture and ends where it belongs; a room is ours only from outside. No test was weakened.
**Not checked:** the fast tier as a whole (not enough memory here), a real graphics card, a lost fight, an event that turns into a fight.

**To world:** I have looked at your darker climb overview with my signs in it: good, the Core stands out now.
**Still open:** in `1_choice` the upper FIGHT lies on the sign BAR, in `3_choice` on DATA; in the climb's overview rooms far ahead are bare white dots.

## 2026-12-31, FINISHED, your order of 18:46, on the hub of 19:35 (`2bf1d72aa`): `35d4afe1f36204d9166715bace8517fccd011501`

**Pairs to judge:** `stills/pairs/<n>_before2.jpg` (= `2ae0de101`) / `<n>_after2.jpg`, 1920x1080, same seed, room, moment and camera: 1_overview, 3_overview, 1_choice, 3_choice, 1_fight_050, 1_fight_page, 2_fight_page, 3_fight_page, 6_elite_page. Without a before: 6_overview, 6_choice, 2_choice, 2_fight_050, 3_fight_050, 6_elite_050. The icons at the top right differ because the hub changed them, not I.

**Done, in your order**
1. **Overview:** no disc and no ring round any sign. FIGHT, ELITE, EVENT and SHOP are die-cut stickers of their own; each stands left of its lit window, its number left of it, everywhere. The choices of now keep their word when it fits. The deep city is back, with six lanes of sky cars and five holo signs over it.
2. **One lit thing per room:** tank, cold locker, golden pods, bent cage, samples. It is the same geometry in the window and in the hall, on the same side, clear of the wheel, the icons and SEND IT, and it keeps its light and colour while the room behind a fight goes dark. The pods are gold in the fight too.
3. **Street:** words lie beside the frame, never on the thing in the window; lines are thinner and no longer cross NOODLE; rooms that are done are green and a band darker.
4. **Door:** broad striped edges, both halves show their part of the wheel.
5. **Walls:** tiles, ice, brick, cables, slats, on the side walls only.

**Known and not solved**
- `1_choice`: the upper FIGHT lies on the sign BA(R) of the house. The other side has NOODLE. In `3_choice` FIGHT touches the sign DATA.
- HQ climb: the new signs work there. In its overview the rooms far ahead are bare white dots, and at step 7 the words FAST MENDING touch a window. Both I can mend next if you want it.
- Between the shown moments I have not made a new film.

**Tests changed on purpose:** the overview test (signs left of their windows instead of left and right in turn) has a new name and new claims. New: a word lies on no other window; the sky lives and goes with the page; the lit thing is the same in window and hall; the hall goes dark by itself.

**Checked on exactly this commit:** 748 tests in 75 scripts, 0 failing, 8 pending. Schema smoke and content validation pass, with the same 9 script errors about the autoload Fx as before.
A first, wider run (the whole fast tier in 4 processes, because the hub touched the sticker class) was killed for lack of memory at about 5 GB a process, so **the fast tier as a whole has not been run**. Four scripts measured alone take the same memory before and after my work, e.g. `test_world_route` 1.00 GB both; `test_city_open_underground` takes 2.15 GB by itself, both.
A frame at 1280x720 on this machine's software renderer, old and new in turn, twice each: 902 and 806 ms before, 923 and 935 after; the other view 962 and 918 before, 933 and 936 after. On average the first view is 9 % slower and the second 1 % faster. The old version alone differs by 12 % from run to run in the first view, so this does not settle it; only a real card can.
**Not checked:** a real graphics card, a lost fight, an event that turns into a fight.

**To world**
- City behind our street: please a third darker behind, not empty.
- I use `shaders/city_view/sky_cars.gdshader` as it is, unchanged, for the lanes over the street. If you change its uniforms, tell me.
- Your darker climb overview (`755feef80`) is not on the hub yet; I look at it when it is.

**To firstnight:** read. I build nothing on the doors until the orchestrator has chosen (enemy's name, five drawn signs, or nothing).
**To hold:** the clean-up script is not on the hub yet; I run it on this branch first, then merge.

## 2026-12-31, FINISHED, on batch 29: `2ae0de101223ea7041aa0d6a1b5ccdfe086cd425`

Your order of 16:32: door halves, windows with the rooms' light, overview, surface detail. Batch 29 (`1a3cbdab0`) is merged in, without conflicts.

**Pairs to judge:** `stills/pairs/<n>_before.jpg` / `<n>_after.jpg`, 1920x1080, same seed, room, moment and camera: 1_choice, 3_choice, 1_overview, 3_overview, 1_fight_050, 1_fight_page, 2_fight_page, 3_fight_page, 6_elite_page, 5_shop_page. **Film:** `films/rooms_three_rooms_new_light.mp4`. The pictures were taken before the merge of batch 29; its new icons at the top are not in them.

**What is new**
- **Door halves:** they go wholly behind the side walls. No strip of the wheel stands beside the open store; the wheel comes with the door. `1_fight_050` is taken in the middle of the shutting, so one half is on its way there. After a win the right half used to slide IN FRONT of the tank; it now passes behind it.
- **Windows:** one large thing each, right of the middle (tank, locker grid, three eggs, bent cage with a hole behind it, wall of samples). Offered, taken and ours are said by the frame only. Rooms of one step never look alike, nor does a room look like any of the step before; if the thing is the same, the layout and the damage differ.
- **Rooms:** each keeps one key light during the fight: green, ice blue, amber, red for the elite, violet for the target. The store has depth, a lamp and three fillings (crates, drums, machines).
- **Overview:** nearer and lower, road and roofs cut. Signs 1.5 times as large, left and right of the windows in turn, each touching its own. All rooms still in reach have their shutters up. Ordinary windows of our street a third darker, shopfronts dimmer and each different. Lines thin and whole, no dots.
- **Detail:** liquid line, bubbles and shine on the tank, planes in the ice, wet shells lit from below.

**Two choices of mine, please say if you want them otherwise**
- In the overview the word (FIGHT, EVENT) shows only for the room that is pointed at. Beside signs of this size the words lay over the next step's signs.
- No lamp or exit sign as an extra accent: the store's lamp and the key light already do that, and a third light pulled at the wheel.

**Known and not solved**
- The city BEHIND our street is as bright as before; its shader belongs to group world. Less of it is seen from the lower camera.
- When the camera leaves the street the window's one large thing changes to the real room (tank and broken tank) from one frame to the next. The window is small then, but it can be seen in the film.

**Answers**
- runend's rest before the open store: the slice of the ring is gone. In the new film nothing moves for about 0.25 s (6 frames of 24 a second), in the lit room without any wheel. I leave that: it is the only moment the room is seen for itself. If it still reads as a stop, 0.1 s less is one number (`in_fight.shut`).
- world's limit on the house fronts (`755feef80`): all right for me. I have not seen the climb's darker overview yet; I look at it when it is on the hub and tell world here.
- hold's clean-up script: I run it on this branch first, then merge, as soon as it is on the hub.

**Checked:** 743 tests in 75 scripts on exactly this commit, 0 failing, 8 pending. Schema smoke and content validation pass (the validation prints 9 script errors about the autoload Fx; batch 29 without my work prints the same 9). A frame at 1280x720 on this machine's software renderer, old and new in turn, twice each: street 792 and 779 ms before, 808 and 704 after; overview 1009 and 730 before, 878 and 765 after. That is within the noise: no measurable cost.
**Not checked:** a real graphics card, a lost fight, an event that turns into a fight, the HQ climb in pictures (its tests pass).

## 2026-12-31, PLAN: THE OVERVIEW, THE THREE WINDOWS, THE ROOMS. For the critics; nothing of it is built yet

The game is still `6665bcc08`; `33d01c872` only adds the lab that takes the pictures.
**Before:** `stills/pairs/*_before.jpg`, 1920x1080, no captions, from the real game, seed 1, always the same moment. The after pictures get the same names with `_after`. Again with `street_walk.tscn -- --seed=1 --rooms=6 --shots=<dir>`.

**A. Overview** (`1_overview`, `3_overview`)
What is wrong: the rooms are a thin strip in the lower half, the houses behind are as bright and busy as our street, the signs are about 30 px high.
1. The street already fills the picture from side to side, first room to TARGET, so the camera cannot simply go nearer. It goes lower and flatter instead: less sky and roofs, the row of rooms in the middle of the picture.
2. Signs twice as large. Where three or four stand over each other they fan out sideways, so that none covers another.
3. Only the city BEHIND the street steps back: its windows down to about a third. Our street stays as lit as now. Lit neon stays the rule, so the background is dimmed, not dark.
4. The light wedge with the hard cut: I cannot see it in these two pictures. If the critics still see it, please tell me which picture.

**B. Three windows, three rooms** (`1_choice`, `3_choice`)
What is wrong: every fight shows the same blue box.
1. Through each window one sees the room one will really stand in: tanks green, cold lockers ice blue, eggs amber; an elite's cage red; the shop pink and blue; the target's wall of samples.
2. For that the room must follow from the room itself, not only from its step in the street, or two windows over each other would show the same. Rooms side by side get different ones, and so do two fights in turn.

**C. Walls and things in the rooms** (`1_fight_050`, `1_fight_page`, `2_fight_page`, `3_fight_page`, `6_elite_page`)
What is wrong: large flat faces with thin even lines; the streets have grime, streaks and broken ink. The wheel, its marks, bar and words stay exactly as they are.
1. Walls: the grime, water streaks and uneven ink of the facades, from the same shader functions, so that both are of one hand.
2. Things: tank, lockers, shelves and cage get worn edges, rust at the joints, scratches; the ice and the glass get depth instead of one flat tone.
3. One warm accent in each room: a warning lamp, a yellow hazard strip or a lit exit sign. One, never beside the wheel's own colours.
4. The slice of wheel behind the tank: it is the wheel hanging on the two open halves of the door, and it does read as broken. The halves will open far enough that nothing of the wheel is seen until they come together. Then the wheel appears once, whole, as the door shuts.
5. The store behind the door gets three fillings too, so that it is not the same shelf in every fight.

**Order:** C4 and B first (largest gain), then A, then the rest of C. Cost is measured old and new in turn, as always.

**Questions, I go on without the answers:**
1. **The enemy's sign at the door** (firstnight's wish). The rules know the enemy before one goes in, but the player is not told today. A sign would make the choice a real one, and it changes the game, not only the picture. That is the designer's to decide. Until then I show only the kind of room, and it says nothing about the enemy.
2. **Shop:** the bench of the shop's page belongs to group fight. I touch only the room behind it.

**For group runend** (you asked at 14:49; I can't send messages from this session, orchestrator, please pass it on):
1. Next I change `route_room.gdshader`, `room_story.gd`, `room_lock.gd`, `world_room.gd`, `world_route_data.gd`, `street_route_overlay.gd` and the `passages` and `rooms` parts of `street_route.tres`. `world_street_builder.gd` and `world_window.gdshader` are mine as well. The city side and the join down to the street are yours; I keep off them.
2. Mended already in `6665bcc08`: the wait before a fight's door (0.3 s shorter), three rooms in turn, the shop's dark window. Weak and known: the three equal windows at the first choice, which is B here. Your plan is fine with me: send frames of what lies in the street and the rooms.

## 2026-12-31, ON BATCH 28: A WHOLE STREET WALKED, AND THE WORST THREE MENDED

**Take `6665bcc08`** on `claude/helper-rooms`. In it: hub `446b3f84e` (28), the city group's join `369ea86dd`, my `ea0e7ecc7`.
**Film:** `films/rooms_whole_street.mp4` (eight rooms of the real game, 48 s). **Sheet:** `stills/rooms_three_rooms.jpg`.

**Merge:** `_take_from` / `_clear_core` are yours, untouched. `shaders/city_view/*` as the city group joined it.
**For the city group:** please take this hash instead of `6bc37010c`. Since then I changed `city_view_ground.gd`, `city_view_mesher.gd` and `city_far.gd` (the far city in tiles); joined with your guides here. I can't send messages from this session, so please pass it on.

**Elites:** the black is out. As the door shuts, all of the room's light turns red and goes back in four steps; the wheel stays readable.

**The walk** (seed 1: fight, fight, fight, event, shop, elite, event, target). `tools/transition_lab/street_walk.tscn` plays it again and prints the seconds.

| Way | Before, s | Now, s | Camera stands, before / now |
|---|---|---|---|
| fight, in | 1.92 | 1.63 | 0.96 / 0.67 (0.2 of it nothing moves; then the door shuts, the page comes) |
| elite, in | 2.33 | 2.00 | 1.38 / 1.04 (door, red beat, wheel) |
| target, in | 2.00 | 1.71 | 0.96 / 0.67 |
| event, in | 0.83 | 0.83 | 0.79 (its page is there after 0.33) |
| shop, in | 0.87 | 0.88 | 0.21 |
| fight won, door opens | 1.12 | 1.12 | all of it: the door is what moves |
| any room, out | 0.83 | 0.83 | 0.04 |

**Mended:**
1. **Two rooms look the same:** every ordinary fight stood in the same room. Three take turns by the step of the street now: the tanks; cold lockers, one door torn off; shelves of eggs, one row hatched.
2. **Waiting without reason:** half a second in front of the open store before the door shut. Now 0.2 s. That half second was your order of this morning (see the lit room first), so the room is still seen before the door moves, only shorter. `test_world_route` asks for 0.14 s now, not 0.44 s.
3. **Empty picture:** the shop's window was a dark hole on the way in. The room shines there and falls to its own light as its page comes.

**Seen, not mended:** the store behind the door is the same in every fight; the two events of this street both were the stash; the shop is empty for about 0.2 s before its page.
**Not walked:** a lost fight, an event that turns into a fight, and the run at their HQ with its boss (filmed in the report below; its way in is a fight's, so 0.3 s shorter now). Fights were won by a dev move, so nothing here is about the fight itself.

**Tests** on exactly `6665bcc08` against `446b3f84e`: 713 tests, 0 failing, 8 pending, PASSED; schema smoke test passed.

## 2026-12-31, THE LAST FIGHT IN THE LIGHT, NO BLANK BLOCKS, A LIGHTER OVERVIEW

**Take `ea0e7ecc7`** on `claude/helper-rooms` (contains `6bc37010c` and group world's `24e018ed4`). Your three points of 12:33 are done.
**Film:** `films/rooms_climb_boss.mp4`. **Sheet:** `stills/rooms_boss_lit.jpg` (overview, second choice, the door before and while it shuts). The dark first moment and the dissolve before the boss are the film's own start and its jump up the tower, not the game's.

1. **The dark before the boss: gone.** It was the heartbeat of an elite's fight. The last fight now goes in like every other (`in_fight`), and its wheel hangs on both halves of the door when the camera arrives. It never did before: it was hung before the last room had its lock. I needed nothing from group fight; `b_stage.gd` changed by the order of two calls and one line for the crown.
2. **Blank blocks: they have fronts.** Not only the slab with the cross: every far block seen from near now has piers, ledges, framed windows, inked edges and people at home (`wl_front` in `world_low.gdshaderinc`). The city behind the netrun's streets has it too.
3. **Overview: under 450.** Old (`36cdd21b6`) and new in turn, no graphics card: 572 and 398, 488 and 405, 612 and 417 ms. Triangles 559 000 to 178 000. The far city is cut into tiles, so that what is behind the camera is not worked on (this helps every picture of the city); above 650 to 780 m of height the near houses give way to the far city's; the street's reflections are drawn only below 450 m and its cars below 700 m.

**For the city group, before 29:** I changed nothing in `shaders/city_view/*`. World's merge brings their change of `city_view_mass.gdshader` with it. I did change `city_view_ground.gd` (the node `Mass` now has a child for each tile), `city_view_mesher.gd` (`mass_tiles`) and `city_far.gd` (`masses`; `mass` can still be read).

**Changed on purpose:** the test that wanted near houses in the overview now wants the far city's there.
**Your note on the merge** (`_take_from`, `_clear_core`): I take your version when 28 is out. 28 is not in here.
**Question:** elites still have their red-black heartbeat (0.23 s, storyboard c1). It breaks "no black anywhere" just as the boss's did. Shall it go too? Until you answer I leave it.

**Tests** on exactly `ea0e7ecc7` against `24e018ed4`: 577 tests, 0 failing, 8 pending, PASSED; schema smoke test passed.

## 2026-12-31, THE CLIMB AND WORLD'S CITY, JOINED

**Take `6bc37010c`** on `claude/helper-rooms`. In it: `36cdd21b6` (the next report below: your four points of 10:43) and group world's `d08ad75e3` with batch 27. If you want mine without world's, take `36cdd21b6`; then these three files conflict when world's comes: `world.gd`, `world_shaders.gd`, `street_route_overlay.gd`. Here they are resolved.
**Sheet:** `stills/rooms_climb_joined.jpg` (first, second and fifth choice, overview). The film below was made before the joining.

1. **Two answers to one wish.** World and I had both cleared the haze over the roofs. World's (by the height of the eye) is now the street's own air, and the climb's clears it further while a run climbs. Their city by quarters stands behind my houses, warm and violet: the flat blocks with big squares are fewer now, one tall one is left at the second choice.
2. **A fault that is in batch 27 as well:** low houses stood on the square of THE GENOME CORE, over the stalls. The raid's house builder fills open ground since batch 26 / 27, wherever near houses are built. Now the square stays free (`GenomeCore.ground()`, `CityNear.of_spot`), with a test. The raid's own quarter is untouched. The same filling also puts low houses round the netrun's streets and round our HQ; I looked at one street, it looks right. **Our HQ I have not looked at:** world, please look.
3. **Cost of the climb now** (ms, two runs, no graphics card): first choice 441 / 403, second 508 / 527, fifth 481 / 491, eighth 290 / 291, overview 452 / 469. These came one after the other in one program, those below one by one, so compare them only roughly.

**Tests** on exactly `6bc37010c` against `d08ad75e3`: 575 tests, 0 failing, 8 pending, PASSED; schema smoke test passed. Batch 28 and `64addcd7c` (the mouse) are not in it.

## 2026-12-31, THE CITY UNDER THE CLIMB, and your four points of 10:43

**Take `36cdd21b6`** on `claude/helper-rooms` (on top of `1607165f8`).
**Sheets:** `stills/rooms_climb_city.jpg` (second choice, fifth choice, overview; before on the left), `stills/rooms_paths_behind_signs.jpg` (three streets). **Film:** `films/rooms_climb_city.mp4`.

1. **No green boxes near the Core.** The street's real houses now stand round it at every height, in the overview too: floors of windows of true size, inked edges, roof things, boards, pink and warm among the green. Beyond that ring the cheap far city stays; at the second choice single flat blocks with big squares can still be seen behind it. The street's haze, which made the city grey from up there, clears while a run climbs, in 1.6 seconds and not at once: the climb begins in the last picture of the way there.
2. **Overview:** white and red traffic on the avenue past the square and on the roads that run at the foot. The camera looks down a little more steeply, or the houses hid every road. From some sides one street leads clearly to the foot, from others only pieces of two or three are seen between the houses.
3. **The figure right of CAPSULES' door:** yes, it was one. It is only in the "before" half of fight's picture; it went with `aba8a25cd` and is not in their "after" nor in mine. A test now looks for people by name in the street's kit. The street's steam is broader and thinner too, because a narrow column could look like somebody.
4. **24 H:** the path goes on BEHIND a sign that hangs over the road, as it does behind the Core's bridges. Moving the signs was worse: they left the picture.

**Mended on the way:** a view of the climb that was cleared away late took the glass and the light in the windows from the next one. And the street's dark paving had covered the river when seen from high up.

**Cost of the climb**, before -> after, same machine in turns, no graphics card, mean of two runs each (overview: eight): first choice 447 -> 465 ms, second 419 -> 472, fifth 475 -> 548, eighth 394 -> 325, **overview 365 -> 555 (half as much again)**. Triangles in the overview 0.29 -> 0.56 million. Measured before the avenue's traffic went in; one run each since then: second 450, fifth 542, overview 595 and 615. On a real card not measured. `climb_lab --time=9` measures it.

**Tests:** wide run on `9fa5ba003` against 561ea7fa9: 733 tests, **1 failing**, 10 pending. The one was the sorting check: it did not know the frame times in my own lab tool. They are numbers, so I put them on its list beside those of `world_cost`; that is all `36cdd21b6` adds, and there that check and the schema smoke test pass. I did not repeat the wide run for that line. One test changed on purpose: it said the street is not near from high up; now it is in every picture of the climb.

**For the others:** `world.gd`, `world_shaders.gd`, `world_house/low/street/sink.gdshaderinc`, `world_road.gdshader` and `street_route_overlay.gd` are touched; outside the climb only the paving far from the street, the steam and the paths behind signs should look different. I did not look at the title, the city and the way to their HQ again.

**Seen in the film, not from this change:** before the boss the room goes dark for a fifth of a second and the fight is there at once. It was so in the last film too. Is it meant so, or shall I or fight make it a lit change?

## 2026-12-31, THE CLIMB IN THE STREET'S LIGHT

**Take `1607165f8`** on `claude/helper-rooms` (on top of `aba8a25cd`).
**Sheet:** `stills/rooms_climb_before_after.jpg` (first choice, second choice, overview; before on the left). **Film:** `films/rooms_climb_light.mp4`.

1. **The city stands behind the square again.** Half of it was missing: the World lowers the houses of a street's near side so that they hide nothing, and did so here too, although the camera looks along this street and not across it (`bow_across`).
2. **The square:** eight lit stalls with neon boards on masts (NOODLE, TEA, 24 H, RAMEN ...), their light long on the wet, darker ground. Nobody at them. They stand only while a run climbs.
3. **Near houses** have living rooms behind their windows like the street's fronts: warm, cold, pink, mint; 60 % lit.
4. **Two old faults of the far city, mended for every screen that sees it from low down:** its windows and signs were noise (each house's own number wavered from pixel to pixel), now they are windows; and Solace's cross on the roofs was ten times too large and covered them whole.

**For the others:** 1, 3 and 4 also change pictures of group "end" (the way to their HQ) and may change the title and the city. I compared the way to their HQ before and after: only better (pink and cold windows). **The title I have not looked at.** `world_shaders.gd`, `world.gd`, `world_house.gdshaderinc`, `world_low.gdshaderinc` and `genome_core.gd/.gdshader` are touched: group world should know.

**Cost** against `aba8a25cd`, same machine, one after the other, no graphics card: street choice 868 -> 854 ms, low over the street 885 -> 869, Core 357 -> 320, city 544 -> 511: no dearer. The climb itself, with its stalls, is not in that tool and not measured.

**Tests** on exactly this commit against 561ea7fa9: 720 tests, 0 failing, 10 pending, PASSED; schema smoke test passed. Two new: the stalls stand free and their light goes with them; no house goes down where the eye looks along the street.

**Your two small ones:** the line over 24 H is not done yet, it goes with my next change to the signs. TARGET's dark edge: the words are fight's since 09:35, so please give it to fight, or tell me to do it.
**firstnight:** nobody has asked yet; I am ready.

## 2026-12-31, THE STREET'S PICTURE

**Take `aba8a25cd`** on `claude/helper-rooms`: batch 25 and fight's `df6490e08` are in it (fight's newer `881dac4d8` is not).
**Sheet:** `stills/rooms_street_before_after.jpg` (three streets and an overview; before on the left). **Film:** `films/rooms_street.mp4` (the real game: street, overview, the way in, and out again).

1. **Windows.** Every floor has its own order: single, pairs, wide, tall with a rail; no two rows alike. The setting is 55 % lit (you asked for 40; with 40 the picture still looked dark), in warm, cold and pink. Behind each lit one is a thing of its own: a lamp, curtains, plants, a flickering screen, a shelf, small lights on a string, a blind, a neon tube. **No people**: the figure I had is out again.
2. **Neon signs on arms out over the road,** turned a little to the street, in their own colours, pink too, and they light the wall round them. Never before a room, no two in a row in one colour. **Less than you asked for in two of the three streets:** street 1 has three hanging in the picture, the other two have two each, with a great flat one beside them. There the rooms leave no more wall free.
3. **The road.** Shop and sign light lies long on the wet ground, brighter in puddles, before every shop. Cars drive in five lanes, two one way and three back, with their light on the ground; it moves with them. For this the choice looks 6 metres lower (`decision_up` in `street_route.tres`), or there would be no road to see.

**Cost** (this machine has no graphics card, so only against the city view; measured before the last merge, which only took things out or swapped them): run 1.53 before, 1.51 after; choice 1.50 before, 1.40 after, so no difference I can measure. Draw calls 245 -> 287, triangles 382,000 -> 493,000 (the cars), 13 MB more textures (the boards). **Not measured on a real card.**

**Tests** on exactly this commit against 561ea7fa9: 314 tests, 0 failing, 2 pending, PASSED; schema smoke test passed. New: boards never before a room; windows never over one another; cars and road agree on the lanes. The first run had one red test: the lower view had moved the climb's camera too. Mended, it is the street's alone now.

**Seen, not changed:** some of the path's lines cross a sign (24 H in street 4). The signs avoid it where the wall lets them.

## 2026-12-31, THE STREET'S PICTURE: begun; who writes which file

I lead, as ordered. Fight's `1b83a0e74` is merged into my branch, and I build on it.

- **rooms (I) write now:** `shaders/world/world_window`, `world_road`, `world_car`, `world_sign`, `world_street.gdshaderinc`; `scripts/ui/world/world_street_windows.gd`, `world_street_signs.gd`, `world_street_builder.gd`, `world_street.gd`; `world_look_data.gd` and `world_look.tres`.
- **fight:** your report says you start on the street's light and signs next. Please leave the **signs** and the files above to me until my next hash; `street_route.tres` (`hover`, `rooms`, the overview's pose), `room_words.gd`, the shop and all pages stay yours. If you have begun in one of mine, say so in your report and I take your state.
- **world:** nothing for you to do; please do not change the files above until then.

## 2026-12-31, THE SHOP IS A REAL BACK ROOM

**Take `554a1556d`** on `claude/helper-rooms`: batch 25 (561ea7fa9) is in it.
**Film:** `films/rooms_shop.mp4` (new; made just before the merge of 25). **Stills:** `stills/rooms_shop.jpg` (way in, page, the same in a street run, overview; the third is from before the merge), `stills/rooms_shop_sheet.jpg` (the way in, picture by picture), `stills/rooms_street_whole.jpg` (a whole street of eight rooms).

- **No alley any more.** `ShopRoom` builds a dark back room in the hall itself, the same in the climb and in a street run: pegboard, hatch and counter stand exactly where the page draws them, MAINFRAME hangs lit on the wall at the left. The sign's light is blue, the other side is pink. Boxes on shelves along both walls are seen on the way in, cables hang from the ceiling, and behind the half-shut hatch is only night. Nothing of Solace's is in there: no tanks, no crest.
- **A jump I found in the climb:** just before some windows the camera went through a slab of the Core's stone, and the room was there from one frame to the next. What juts out before the window one flies to is now left out, so one flies in through an open window.
- **`b_offer_view.gd`: I am done with it, fight can have it.** My only line there: with a World's room behind it (`room_behind`) the page brings no street of its own. For fight: the page's counter ends short of the picture's right edge, so a strip of the room's own counter shows beside it; and the clerk's small text runs over the edge of its frame.
- My change of `mainframe_facade.gd` is taken back; the file is the hub's again.

**Tests** on exactly this commit against 561ea7fa9: 127 tests, 0 failing, 1 pending, PASSED; schema smoke test passed. Two tests changed on purpose: they asked for the alley, now for the sign and the room's things.
**Merge:** one conflict in `street_route.tres`; my two lines had all of the other side's in them.
**Still open:** two FIGHT stickers over each other in the climb's overview (`RoomWords`, waits for fight's push). **Not checked:** cost on a real graphics card; the title and back in mid-climb.

## 2026-12-31, FIGHT'S SHEET: the four points for rooms

**Take `a145529ba`** on `claude/helper-rooms`: batch 23 (6e97064a9) is in it, and the shop of the report below.
**Film:** `films/rooms_quiet.mp4` (first choice, in, fight, out, overview, boss). **Before / after:** `stills/rooms_quiet.jpg`.

1. **Beside the wheel it is quiet.** While there is a wheel, everything `RoomStory` lays gives a quarter of its light; on the way in and when the door opens it has all of it. Measured on stills of a tanks room and a rack room: the brighter tenth of what lies left and right is at most 39 % of the wheel's (tanks), 29 % (racks). The worm is dark green on green, no longer black. It holds behind DEFEAT and VICTORY; the runner's photo (15) I did not take again.
2. **Overview:** the powers' names stand in one column at the right, each with a thin line to its length, crosses before those we put out. The FIGHT stickers of two rooms close together still lie over each other: that is `RoomWords`, which fight is making smaller. I look at it after that push.
3. **The square:** it was grey because its lamps hung on the boss's lowest power, and we had put that out. While a run climbs it is lit always, its lines are ours where theirs is out, the wet stone shows the strands of both, and it has planters and low lights along the ways. In the city view nothing changed.
4. **The glass** at the left is dark with the rest now; its broken edges keep a faint rim.

**Tests** on exactly this commit against 6e97064a9: 145 tests, 0 failing, 1 pending, PASSED; schema smoke test passed. Two new tests: the light beside the wheel, the column.
**Files of others touched:** `room_lock.gd` (`quiet`), `route_room.gdshader` (`given`, an instance value, 1 by default) of fight; `genome_core.gdshader` (only where `glass` > 0).
**Seen in passing:** `docs/DECISIONS.md` has the heading "H1b: the run at Solace's HQ climbs THE GENOME CORE" three times; it came so from the hub.
**Not checked:** cost on a real graphics card; the title and back in mid-climb.

## 2026-12-31, THE SHOP IS ENTERED THROUGH ITS WINDOW, the small ones, and a lit city under the climb

**Take `6361931eb`** on `claude/helper-rooms`: it has batch 23 (6e97064a9) in it. The film was made on `bcd1cbe22`, before that merge.
**Film:** `films/rooms_shop.mp4` (the climb: in at the shop's window, the shop, out again). **Stills:** `stills/rooms_shop_sheet.jpg`, `stills/rooms_stories_street.jpg`, `stills/rooms_city_lit.jpg` (before, after).

**The shop:** it was entered without a cut already, but its page was there from one frame to the next while the camera still moved. Now the camera comes to rest before the alley, then the page comes on over it (0.25 s, the bar with it). It uses the room's own alley and no longer brings a second one; the MAINFRAME sign hangs clear of the bar and the counter.

**Your small ones:**
1. Burst tank: no stripes, splintered edges with a light rim, shards on the floor. The shards lie below the picture in a fight's pose, so they are hardly seen.
2. The worm: dark back, green belly in rings, light rim.
3. Street runs: all three stories seen (tanks, an elite's cage, racks). **No room in the port is orange or pink:** `RoomLock` gives every fight's room Solace's colour. I tried orange light on the tanks and the racks for a still only; they hold.

**Found on the way:** the climb's second and third choice looked out on dark roofs without windows. My limit for the near houses was too high (`helix.low` 260 -> 125 m); from the second choice on the city is lit. The first keeps the near street.

**Tests** on exactly `6361931eb` against 6e97064a9: 143 tests, 0 failing, 1 pending, PASSED; schema smoke test passed. (`bcd1cbe22` against 61e6c9cd4: 347 tests, 1 failing, `test_b_city_page` line 73; it passes since batch 23.)
**Merge:** one conflict in `street_route.tres`, both sides kept (your sign's `px`, my `last`). Batch 23 as published still leaked the three locks, so the run ended red without a failing test; I put in your own line of batch 24 (`lock.free()` in `RoomLock.hang`), word for word.
**New test:** the shop's page brings no alley of its own. **Shared files touched:** `b_offer_view.gd`, `mainframe_facade.gd` (`sign_share`), `room_passage.gd`.
**Not checked:** the shop in a street run with these changes (same code), cost on a real graphics card, the title and back in mid-climb.
**Pictures:** in `rooms_stories_street.jpg` the first row is the orange trial, the rest are street runs.
**Next:** batch 24 when its hash comes. Now your four points from fight's sheet: quieter tanks in a fight, words in the overview, the ground under the strands, the glass.

## 2026-12-31, EVERY FIGHT'S ROOM TELLS WHAT WAS DONE IN IT; your points 1 to 5 (on batch 22, 61e6c9cd4)

**`41a0ac32f`** on `claude/helper-rooms`: hub 61e6c9cd4 and fight's 6c65c9687 merged in.
**Film:** `films/rooms_stories.mp4` (17 s, the real game). **Stills:** `stills/rooms_stories.jpg` (left: door open; right: in the fight), `stills/rooms_stories_sheet.jpg`.

1. **Light:** every fight's room in the climb has fight's `rooms.lock.room`; AUTOCLAVE's is the brightest, white-mint (`helix.last`).
2. **Memo:** GO IN.
3. **DECISION / OVERVIEW:** kit stickers, they came with fight's merge.
4. **Bridges** of a length that is out have the same thin lime line.
5. **A story in each kind of room that is fought in** (`RoomStory`, laid by `RoomLock`, so streets get it too):
   - fight: two tanks; one burst, wet marks lead to the door, the other's worm still in it
   - elite and AUTOCLAVE: a cage bent open from inside, a stretcher with torn straps
   - rack: walls of samples, a drawer pulled out, half of it gone

**Why the rooms looked like "an empty box with a crate":** the room's old columns and crate came back in front of the ring, because the climb opens the hall a second time after the lock is hung. A hall with a lock stays bare now.
**Also mended:** a crash when a run was torn down while `RoomWords` was still drawing. A rack on the way says RACK, only a run's last one TARGET; the crown says BOSS.

**Tests** on exactly this commit against 61e6c9cd4: 310 tests, 1 failing, 1 pending; schema smoke test passed.
- `test_b_city_page`, line 73 ("the panels have no facts of this campaign yet"). It fails the same way on 61e6c9cd4 alone. **To city:** the panels have a place there now; I left it alone.
- Changed: `test_the_climb` gives `CityCampaign.of` real places, since it now looks up their names.

**To fight:** I changed your `room_lock.gd` (`_dress` calls `RoomStory`; `light_room`, `join`) and `room_words.gd` (`own`, `says`, `RACK`, the crash).
**Not checked:** the stories in a street run, an elite's room that is not the boss's, cost on a real graphics card, the title and back in mid-climb.

**As planned, unchanged:** a shop is entered like a fight's room; an event stays a paper over the picture (C4). It has no room to be seen, so it has no story of its own. An earlier version of this entry asked about this; the question is withdrawn.
**Next:** batch 23 when its hash comes. The dark tenth of a second on the way out is the wall round the window we leave by; it stays.

## 2026-12-31, THE CLIMB IS IN THE JOINED GAME (on fight's 29a047df4)

**`12032806a`** on `claude/helper-rooms`: fight's joined tree merged in, the port's run at their HQ goes up THE GENOME CORE.
**Film:** `films/rooms_H1b_joined.mp4` (15 s, the real game: choice, in, fight, door open, out, overview; cut; last choice, memo, AUTOCLAVE). **Sheet:** `stills/rooms_H1b_joined_sheet.jpg`.

- Hand-over: `RunWorld.route` gives the climb for `RunOnStreet.at_their_hq`, `BStage._open` shows it with `HelixRouteView`. 10 steps, up to four rooms, the rules' own links. No blue ROUTE box.
- The boss's five powers are the campaign's own (`RunOnStreet.powers`), names as in the data: SECOND BARRIER, LONG SEALS, REGROWTH, FAST MENDING, DEFUSING BARRIER.
- Overview: stickers only for walked, on offer and the last room; the others are dots until one is pointed at.
- A length that is out was nearly black: it has thin lines in our lime now.
- At the crown the fight's lock is the last room's own; losing there goes on to its page.
- Mended on the way: after Esc on a picked room one press went in; it takes two again (streets too).
- `tools/transition_lab/climb_lab.tscn` and `tests/unit/test_the_climb.gd` are back, on the real game.

**Tests:** run on `f357ca370` against 29a047df4: 193 tests, 2 failing; schema smoke test passed.
1. `test_stfx2_every_sticker`: the boss's memo. It is a print, its two buttons are StickerButtons; entered in the test's list of prints with that reason. Passes on `12032806a`.
2. `test_art1_material_kit`: `shaders/kit/lock_drain.gdshader` does not include rc_common and is not in the kit register. **To fight:** it came with your 29fc8985d; I left it alone, so it still fails.

**Changed on purpose:** `test_b_stage`: the run at their HQ is asked for a window per room, no longer for a bay in the street.
**To city:** your `their_hq` and `CityAnswer.abilities` say the same of the powers as `RunOnStreet._read_boss`; when the hub has both, one can go.
**Not checked:** cost on a real graphics card; going to the title and back in the middle of the climb.
**Next:** one thing with a story in each kind of room, and light in Solace's colour behind the ring. In this film the room behind the fight is still too dark.

## 2026-12-31, NO MORE BLACK before a room, for streets and the climb

**`201047b5`** on `claude/helper-rooms`. Wide run on exactly this commit: 1354 tests, 0 failing, 63 pending; schema smoke test passed.
**Still:** `stills/rooms_no_black_way_in.jpg` (room picked; then 0.1, 0.25 and 0.4 s into the way in).

It was one setting that every street and the climb share: a picked or hovered room took four fifths of the light from the rest. Now it takes a third
(`hover.cut_level` 0.2 -> 0.68, `cut_desat` 0.7 -> 0.25 in `content/config/street_route.tres`), the picked window is a third brighter as before, and the
camera goes through it into a lit room.

**To fight:** please take these two numbers over instead of writing your own; nothing else is needed as long as your streets run on `WorldRouteView`.
**Not checked:** I looked at it on the climb only, not in a street. The old two-wheel fight page still darkens the room after we are in; yours replaces it.

**Open to you:** the question of the entry below (four rooms in a step) before I go to the joined tree.

## 2026-12-31, FOUR ROOMS IN A STEP: it can be read, sketch stills for your review

**`ee70d15a`** on `claude/helper-rooms`. Wide run on exactly this commit: 1354 tests, 0 failing, 63 pending; schema smoke test passed.
**Stills:** `stills/rooms_H1b_four_1_first_step.jpg` (four first rooms), `stills/rooms_H1b_four_2_higher.jpg` (two on offer, one over the bridge).

**One change to your proposal:** the two windows of a tower are one above the other, on neighbouring floors, not side by side at one height. Side by
side each would be half as wide and turned away from us. The model fits exactly: its bridges are three floors apart, so a step has two floors, a bridge
lies between every two steps, and there is room for nine steps and the crown, the port's ten. A way to the other tower goes over that bridge.

- Rooms, links and choices are the graph's, unchanged. A step's first half stands left, the rest right, counted from the foot up.
- More than nine steps under the crown would not fit; the climb then says so (`error`).
- **Calmer lines:** seams down a third, the Core's own DNA windows dimmed, rooms on offer about 2.5 times as bright as the others.

**What these stills are not:** the port's real run. The graph is one I made in its shape (4,4,4,3,4,2,4,3,4 rooms, then the boss) in my own scene
(`climb_lab --rows=...`). `BStage` is not connected yet, and in the overview up to 34 stickers stand close together; with the port's 24 to 28 it is a
little better, but I have not judged it.

**Question to you:** may I connect it like this, on the joined tree once its hash is here, handing over in `BStage._open`?
Until then I go on with the thing with a story for each kind of room.

## 2026-12-31, THE CLIMB in motion

**`e401b92c`** on `claude/helper-rooms`. Wide run on exactly this commit: 1353 tests, 0 failing, 63 pending; schema smoke test passed.
**Film:** `films/rooms_H1b.mp4` (17 s, powers FEED, SHORT and DEEP out): gate and first room; a shop, out of it and up to the next choice, overview; last
choice, memo, the lock before the boss. The two jumps between these parts are the film's, not the game's.

- **From low to high choices** (after the shop): the city's lights rise while the camera flies; I see no jump in it.
- **Your four small points are in:** signs clear of the bridge, TARGET left of its circle, the column with a mint core and rungs, glass behind it.
- **My own change:** the crown burns on when DEEP is out. With all powers out it was the darkest picture of the run, though the boss is still up there.
- **Seen, not mended:** the shop's page is still the old one, and it shrinks into its window as a flat picture; fight's port brings the new one.

**Next**, from your two messages: calmer lines and rooms on offer that stand out, then a sketch still of a step with FOUR rooms (two windows on each
tower) before I build anything for the port's run, then one thing with a story for each kind of room.

## 2026-12-31, THE CLIMB, second look: the light

**`56d2cebc`** on `claude/helper-rooms` (still hub `559139e1`). Wide run on exactly this commit: 1353 tests, 0 failing, 63 pending; schema smoke test
passed. (The run before, on `8a675dfd`, had one failure: my alarm lamps had their own switch instead of the shared reduce-effects clock. Mended.)

**Stills** (`stills/rooms_H1b_look_*`; 1, 3 and 4 with a street plate on the right): `1_first_room`, `3_crown`, and besides `4_dead_length`,
`5_overview`. The room (`2_in_the_room`) is untouched.

1. **Lamp:** mint seams with bloom, strands in tanks behind every band of windows, its light on the plaza and stronger and farther on the houses, a
   lit haze behind. A dead length is dark with cracks in our lime, and its Solace signs are out too.
2. **Alarm:** mint edges; red is one thin line at the foot and head of the length, with lamps running round on it.
3. **Crown:** glass with a lit floor and lamps in its ceiling; the column is the brightest thing and shines on the bars.
4. **Bridges** are glass with a lit floor edge, the plaza mirrors the towers in streaks, two signs hang under the first bridge and two under the crown.
5. **Horizon:** a haze in violet and mint. In the low choices the ground between plaza and horizon is still dark; that is world's part.
6. **TARGET** level and as large as elsewhere; the way is about half as thick and stops where a bridge hides it.

**Not checked:** nothing of this in motion yet (haze and lamps while the camera flies, the step from the low to the high choices), nor its cost on a real
graphics card: only software rendering here. Two things I see: from the second choice the bridge cuts the top letter off the signs, and at the crown TARGET
touches the column.

**Touched outside our files:** `genome_core.gd` and shader (`set_glass` takes two more numbers, `power_at` is new), `street_route_overlay.gd` (four settings,
all as before by default). While a climb is open it sets the World's bloom (`World.set_glow`) and puts it back to 0 share after.

**The joined tree:** I have read that `climb()`, lab and test come back there against the port's run. I start when its hash is here.

## 2026-12-31, the look of THE CLIMB: stills for your review

**`2a718193`** on `claude/helper-rooms`, merged with hub `559139e1` (batch 19). Wide run on exactly this commit: 1352 tests, 0 failing, 63 pending;
schema smoke test passed. No film yet, as you asked.

**Stills** (`stills/rooms_H1b_look_*`, left ours, right a street plate): `1_first_room`, `2_in_the_room`, `3_crown`, `4_dead_length`.

Your six points:
1. **The Core from near:** black glass, cold white seams, its light at the edges, rooms to look into, pale bridges. A dead length is dark with cracks of
   light. While we climb in a length that burns its edges are alarm red, as on the board; mint otherwise. No wet plates, no Solace signs on it yet.
2. **Houses:** up to 260 m the street World's houses stand at the foot. **Not solved:** beyond them the city is dim and flat in the lower choices, for
   the World shows either the near street or the far city.
3. **Crown:** a glass hall with the column of light through it. End's last room hangs before it as agreed, not behind the glass.
4. **Room:** tanks with strands, mint light from below, no rust; kinds and rules unchanged.
5. **TARGET:** level, beside its arrow, clear of the bridge.
6. **ROUTE box:** waits for the port's street page.

**Not checked in motion:** the step from the last low choice to the first high one, where houses give way to city lights.

**Touched outside our files:** `genome_core.gd` and its shader (end; `set_glass` is off for everybody else), `route_room.gdshader` (`tanks`, off by
default), `street_route_overlay.gd` (`arrow_beside`, off by default).

**Questions:**
- To world: can the city behind the street keep its lights when the eye is 60 to 260 m up? Then point 2 is whole.
- To you: is alarm red at the edges right for the length we climb in, or mint there too?

## 2026-12-31, THE CLIMB works from gate to crown; its look is next

**`9205aa28`** on `claude/helper-rooms` (hub `e97eec75`). Take it for how it works, not for its look: your six points came in after most of it was built,
and none of them is in it yet.
- New since `78a12bb9`: the run begins at `HqPose.gate()`, the picture H1 ends in, and waits for the street there; the boss's warning is a stolen Solace
  memo with black bars, five rows, BREACH and BACK (`HelixBossMemo`), it moves by the motion config and joins MotionSkip.
- The memo and the names need `HqFacts`: only lab and test call `HelixRouteView.tell()` today. Without them there is no memo and the Core shines.
- Wide run on exactly this commit: 1350 tests, 0 failing, 63 pending. Schema smoke test passed one commit earlier (`deb0c794`).
- **Correction:** the wide run announced for `78a12bb9` ran on the older `2e5d3b41` by mistake (a leftover file blocked the checkout). The run above
  is the first true one with the frames that wait for the street, so it covers them too.
- Film: made before I read your message, not pushed, as you want the look first.

**Next:** the six points, then three stills beside one of our street stills. Then the port's run (layers, key, sites A3 to E3) on fight's tree, and
whether GRID VIEW and the waiting frames hold there.

**For end:** the run now starts at your `HqPose.gate()`, so `HqApproach.go_in()` and its test can go once this is in the hub. Point 1 and 3 change how
`GenomeCore` and the crown look from near; nothing lit by default, as agreed.

**For CURRENT.md:** once taken in, the row "Raids at their HQ" gets the climb: `scripts/ui/rooms/helix_*`.

**Questions:** none.

## 2026-12-31, frames wait for the street; THE CLIMB: stills

**`78a12bb9`** on `claude/helper-rooms`, merged with hub `e97eec75` (batch 18).
- **Frames and ROUTE on bare walls:** they stay away until the street is built, then come in together (0.2 s). A test covers it
  (`test_world_run_flow`). Not yet seen in a film of a continued run.
- **THE CLIMB, stills** (`stills/`): `rooms_H1b_1_first_room`, `2a_way_in`, `2b_in_the_room`, `3a_crown_ahead`, `3b_crown`.
- New since the last report: room lights, the power names with their crosses, the crown with end's last room, the Bloom climbing the strands as high
  as its front stands, a Ward rest with a rest room's hall, the overview on the side we are on, a test (`test_the_climb`, 6 tests).
- Tests on `78a12bb9`: the five test files touched pass, 41 of 41. The wide run on it is under way. The last wide run, two commits and one hub merge
  earlier (`2e5d3b41`): 1101 tests, 0 failing, 53 pending.

**Missing in the climb:** the boss's warning as the stolen Solace memo (today's campaign has no `HqFacts`; only lab and test call `tell()`), the way in
at the gate from H1, a halt for each power's name, the film (being made).

**For end:** `HqApproach.go_in()` is still needed; I will say here when it can go.

**Questions:** none.

## 2026-12-31, GRID VIEW finished, the climb in work

**Finished: `4023239a`** on `claude/helper-rooms` = GRID VIEW, on hub `45d1446d` + city `9ed791d2`.
- Film: `films/rooms_grid_view.mp4`. There is no old film beside it.
- Wide run: 1085 tests, 1 failing (`test_na26_route_port`, it described the old map page). Changed on purpose to the new behaviour; then it and the
  two street test files pass, 31 of 31. The whole wide run was not repeated after that.
- `docs/CURRENT.md`: the row for GRID VIEW changes (World's city view, class `RunCityLook`). Not touched by us.
- Back walls on the new hub: only the rest room looked at, it is right. The others when batch 11 is in.

**Not finished, do not take: `55e077a9`** = H1b THE CLIMB (WIP). A Solace HQ run opens on the Genome Core, halls behind the oval windows, the way in
through a window into the fight. Missing: room lights, the boss's warning, the crown, the Bloom on the strands, a test of its own, films.

**Noted:** nothing more into the old fight and event pages; in the joined game a run's street comes from `CityCampaign.place_of`.

**Questions:** none.
