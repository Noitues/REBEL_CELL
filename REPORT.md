# The red disc on the road is gone: 384e90a1e (on 94e224006)

It was the light of the machine's own sign: two hard round steps of red over a round dark wet patch. Down in the street both are gone. A machine now has a torn, soft, plain dark shadow; without one the troopers seemed to float. Still, through the World: `last/world_no_red_disc.png`. One shader: `raid_pool.gdshader`.
**Left as it was:** from above, on the map, a sign still has its faint red glow round it. Say so if that should go too.
**Tests:** first_uses, raid_parts, world, raid_hold, raid_above: see the last line of this entry. Not the full suite.
run_tests: 98 tests, 0 failing, 0 pending, wall 422s

# Cut-down house through the WORLD: looked at, one mend: 94e224006 (on b348d7921)

- **Right with your mend:** tube, awning and cut edge sit together, in ROADBLOCK FOR GOOD and BOOMERANG. Stills: `last/world_roadblock.png` (taken on b348d7921), `last/world_boomerang.png`.
- **Not right:** a jump. In BOOMERANG, with the camera at rest, two boxes on a roof were whole in one picture and gone in the next (1.33 s). The World leaves things out by their corners, so nothing can fade there.
- **Mended:** what stands on the roof sinks into it, over about four pictures at 24 a second, in the World and on the board's own city alike: `last/world_roof_six_pictures.png`. Two files: `raid_building.gdshader`, `world_shaders.gd`.
- **Tests:** first_uses, raid_parts, world, raid_above, suite_integrity: 81 tests, 0 failing. Not the full suite. Filmed with the recorded raids opened in the World as in `raid_cost.gd`, not by playing a campaign.

# THE HASH FOR 35: 17cab459f (your two mends; it replaces 9121ec94f)

**Stills:** `last/boomerang_name.png`, `last/crush.png` (17cab459f, 24 frames a second).
1. **BOOMERANG:** who turns round in foam shows all of itself: shins, feet and guns belong to their machines, as in dd6834a1a. This holds from the moment they turn, so foam_boomerang_1, which won, now shows whole legs too.
2. **CRUSH:** the star is back where b45dd7fcc had it, half the size. The sparks fly off along the container's edge, to the left; the commander's sign is clear.
3. **The dark red streaks** were light: the pink shop sign, mirrored in the puddle under each machine. I took that mirror away under all machines, since any dull pink there reads as blood. The street's own reflections stay.

**Tests** on 17cab459f: raid_hold, raid_foam, raid_board_event, raid_above, raid_blast, raid_look, suite_integrity: 128 tests, 0 failing. Not the full suite. **Flash** CRUSH 12.6 / 0.1 (limit 25); the others not measured again.
**Files:** `raid_board_figures.gd` (joiner's), `raid_board_boxes.gd` (clock's: star's place and size, the two sparks are one now), `raid_pool.gdshader`, `hold.tres`.

# THE HASH FOR 35: 9121ec94f (last round; hub 34, 79815c8e0, is merged in)

**Pairs** (`pairs/`, 1280x720, 24 frames a second): all twelve new sides are fresh from 9121ec94f; old sides as before (b45dd7fcc; 447c6a4dd for the three CAR FIRE ones). `roadblock_for_good` is not taken again (e6a8d111a). `one_hand/`: five new sides, taken just before the last change to the foam, which those pages do not show.
1. **Limbs** sink in as in b45dd7fcc. In burning_1, who waits for the blow shows thighs and no feet: they end dark, in a dent as wide as the stance, with the lip round it; foam drags up in a few tongues. No cuffs there. Looked at side by side with the old: burning_1, foam_2, foam_boomerang_1.
2. **dust_crush:** old inked dust; sparks longer and all one way; the star beside the container's edge, over the crushed machine.
3. **Wall:** the old separate lumps with ink, under the new star and sparks. The straight cut was the edge of a cloud's card: each cloud now ends inside its own.
4. **Stamps:** uneven ink and gaps, 3.2 to 3.3 : 1 on paper. SKIP and KEEP NOTHING 54 (were 45), white. A combo's name keeps clear of raised arms: BOOMERANG hangs beside the loop, lower.

**Weak points I see:**
- The dent and the lip are plain round the tall machines; round the scout in foam_2 they are faint, and the tip of its front leg still has white foam on it inside an ink line, as in the old one.
- foam_boomerang_1: the limbs there are as in the old picture; I added nothing round them but the wider dent.
- burning_1: the left trooper still shows hardly any leg (its gun hides it).
- dust_crush: the star lies over part of the crushed machine's sign.

**Flash** (light / red, limit 25 %, on 9121ec94f): FOAM 1.2 / 0, FLASHOVER 9.6 / 1.8, CAR FIRE 4.3 / 0.5, CRUSH 12.5 / 0.1, BOOMERANG 0.3 / 0, wall rammed 0.1 / 0.
**Tests:** on 9121ec94f: raid_hold, raid_foam, raid_board_event, raid_look, raid_above, suite_integrity: 100 tests, 0 failing. The wider set of 17 scripts (364 tests, 0 failing) ran with hub 34 merged, before the last change to legs and dent (figures, two body shaders, foam shader, hold.tres). Not the full suite.
**For clock:** in your `raid_board_boxes.gd` `_fall_on` I changed three lines: where the flash goes, and way and spread of the two sparks. `raid_spark` has a longer tail everywhere (0.09 s, was 0.055). No call changed.
**Joiner's files touched:** `raid_board_figures.gd` (legs in foam), `raid_board_marks.gd` (`_clear_of_arms`), `raid_board_view.gd` (`WAY_SIZE`), `raid_board_stage.gd` (merge only: one conflict, both constants kept).
**Not done:** frame time on a graphics card (none here). PRACTICE and BACK on the combos page still not seen.

# CONTACT, third round, and ONE HAND in the raid, finished: e6a8d111a

## CONTACT: your six points (51231decd)
**Pairs** (`pairs/`, 1280x720, 24 frames a second). All twelve new sides are fresh. Old side as before: b45dd7fcc, and 447c6a4dd for the three CAR FIRE ones. **The combo's name now looks different too (ONE HAND below): in burning_name, dust_crush and foam_boomerang_name please judge the scene, not the name.**
1. **Dust** is the old flat one again, without an ink line, round the bumper at the wall's foot. Sparks fly on ahead of the blow. The star stands before everything, where bumper meets wall. The wall's pieces break there on end.
2. **Burnt ground:** the old fine char, a few cracks glow, no plates. The lumps at the feet were dust from the fall: where it burns none rises now.
3. **Water tower:** what stands on a cut roof comes down with it whole, and goes. In foam_boomerang_name it is gone.
4. **burning_1, the floating machine:** it lost its foam as soon as the fire was on its way, seconds before it came. Now it keeps it until the blow: lip, knees and feet show in the foam.
5. **Black tears** are teal hollows; fewer beads at the edge, in the spray and in splashes.
6. **CAR FIRE:** stronger warm light on body and legs, plates and ink kept.

7. **Clock's find in ROADBLOCK FOR GOOD** (a tube in the air, lower left): my cut threw away the awnings of a cut house, so its tube stood there without a shop. They stay now (e6a8d111a). Pair `roadblock_for_good` (old side 559e1f117, 12 frames a second; new side 24).

**Flash** (light / red, limit 25 %, measured on 51231decd; only awnings and the verdict's ink changed after): FOAM 1.3 / 0, FLASHOVER 8.6 / 1.9, CAR FIRE 4.2 / 0.5, CRUSH 12.5 / 0.1, BOOMERANG 0.3 / 0.1, roadblock rammed 0.2 / 0. 
**Tests on this state:** 10 raid scripts, 240 tests, 0 failing, on 51231decd; on e6a8d111a again raid_hold, raid_end, raid_above: 85 tests, 0 failing. Not the whole raid set again.
**For clock:** `debris.dust` is back to three arguments (`along` is gone; only my own call used it). `splash`, `rim`, `hit` as they were.
Joiner's files touched: `raid_board_figures.gd` (one condition).

## ONE HAND: combos' names, report, spoils, PRACTICE, kit (e6a8d111a)
**Pairs:** `one_hand/`; names in the three pairs above.
- **Print, not vinyl:** combo names, CELL HOLDS / ALL BURNED and PRACTICE are `RaidPrint` (`scripts/ui/kit/raid_print.gd`): one ink in a frame, worn edge, no rim, no shadow, tilted 5 degrees or more. Over the city on a dark ground; on paper our green, measured 3.4 : 1.
- **White:** GET OUT, BACK, SKIP, KEEP NOTHING; the last three at 45. Pink stays for the act.
- **Lock in a black circle:** gone from `KitState` and `StickerButton`.
- Dialogs already had their keys under the stickers; nothing changed there.

**Tests:** 17 scripts, 272 tests, 0 failing, on f017ff873; after that only the stamp's ink on paper became stronger (seen in the picture; raid_end run again).
**Not seen by me:** PRACTICE itself and BACK on the combos page. PRACTICE is the same part as the names, BACK the same as SKIP.
Joiner's files touched: `raid_board_view.gd` (colour and size of two buttons), `raid_board_marks.gd` (the name).

**Question:** the plan's own page (START, STEP, hand) I left as it is, since START and STEP are the act and pink already. Is there something in it you want changed?
Frame time on a graphics card: still not measured (none here).

# CONTACT, second round, finished: 559e1f117 (8f9461eea and one small mend)

**Pairs** (`pairs/`, 12, 1280x720, 24 frames a second): old side 447c6a4dd for light_carfire, light_carfire_later, sparks_carfire; b45dd7fcc for the other nine. New side 8f9461eea, dust_crush 559e1f117. The word EVIDENCE under the number comes from hub 33, not from me. Films: `films/contact/`.
**New in 559e1f117:** dust round a container bursts from where it lies; it was laid round the spot it was aimed at, and the box slides off that. Most of its left edge stands behind the crushed machine, so little of it shows there.
**Points 1 to 5:** foam in broad planes away from machines; walker in CAR FIRE with plates and hard steps of light; crust in plates with glowing cracks; dust of a ram ahead of the bumper in the street's colours; its sparks back past the truck, shorter and of uneven width, with a higher bounce.
**Flash** (light / red, limit 25 %): FOAM 1.5 / 0, FLASHOVER 11.2 / 1.5, CAR FIRE 4.2 / 0.5, CRUSH 11.9 / 0.1, BOOMERANG 0.3 / 0.1. All measured at 24, films of 559e1f117.
**Weak points I see:** in burning_1 the troopers stand waist-deep and no leg shows below (the foam is deeper there than what is drawn nearer). In sparks_carfire there are few sparks at that moment.
**Raid set on 559e1f117:** 22 scripts, 352 tests, 0 failing. Frame time on a graphics card: not measured (none here).

# CONTACT, second round: 8f9461eea (on hub 33, 4e4bc53d4) - A and B are mended, clock can take it

**A, the lost shop front.** Cause: a house that stands before a unit was pressed flat into the ground and painted over as pavement. What you saw as its "lit front wall" in the old pictures was only its shop's glow, left lying on the street; my mend in the first round took that away, and nothing was left. Now such a house is cut down only as far as it must be, never below six metres: its lit shop front stands, has a dark roof with an edge, and the wet gives back exactly what is left of it (`raid_foot.gdshaderinc`, one rule for wall and reflection).
**B, legs in foam.** What stood below the foam was left out altogether, so legs ended. Now they go on as swellings, with a raised lip and a shadow in the foam round them, and the whole figure is drawn a little nearer, its ink too: the front machine's shin is joined to it again.
In it as well: points 1 to 5. Judged at 12 frames a second so far; pairs at 24, the flash measure and the whole raid set follow here.
Tests: foam, blows, board_hand, board_layer: 45, 0 failing. Not run on this hash yet: the other raid scripts.
**For clock:** `debris.splash`, `debris.rim` and `figures.hit(..., burns)` are as they were. `debris.dust` has a fourth argument, `along` (thrown that way); without it all is as before.
Joiner's files touched: `raid_board_figures.gd` (`foamed` goes to the ink as well).

# Reports of the helper for packages 4 and 6 (newest first)

## CONTACT: b45dd7fcc on `claude/helper-raid-hold`
**To take:** b45dd7fcc. It stands on end's `572d8da33` (all five groups joined; end does not call that one final yet). When end names its last hash, only its newer commits are missing here.

**Pairs for the critic:** `pairs/*_before.png` = 447c6a4dd, `pairs/*_after.png` = now, 12 pairs, same moment and camera, 1280x720. Two are not exact:
- `burning_name`: old side 5.40 s, new side 5.20 s. Clock's ring fades sooner now.
- `dust_crush`: old side 2.20 s, new side 2.60 s. Clock has rebuilt CRUSH, the container lands later and the camera stands elsewhere. Judge the dust in it, not the scene.

**1. Foam:** climbs over legs and lower bodies with a torn inked edge, stands as a wave behind them in BOOMERANG, wet dark gaps between the lumps, harder tones. Signs stay free; in `foam_2` the very tip of the walker's touches the foam. The "house one can see through" was the reflection of a house that had sunk; it is gone.
**2. Fire:** soot from the feet up, and it stays. Shadows away from the fire. The light falls in three steps to the rear, no head is white any more, sides away from it stay cool. Burning foam goes dull gold, then orange; burnt foam is ash with a few glowing lines instead of tar.
**3. Dust and sparks:** opaque, hard shapes, low, from the point of contact; dust bursts from under all edges of the dropped container. Sparks are thinner and broken.

**For what stands under a name** (your message of 00:46; clock has the calls and takes them):
- `debris.splash(at, share, along)`: foam thrown up, does not sink while the name stands. Trial in WIPEOUT: `splash_trial.png` (not built in, that file is clock's).
- `figures.hit(..., burns = true)`: a scorched hole, torn metal with a glowing edge. Trial on the commander: `scorch_trial.png`. It shows the soot; the hole itself lies on the side away from the camera there, so **I have not seen the hole from the front**.
- `debris.rim(at, long, deep)`: dust all round something heavy.
- The white star in CRUSH still stands under the name: clock changes that in its next batch.
- Clock's remark (cones of foam beside a cleared way): done, it lies low and even.

**Flash, 24 pictures a second, new measure, limit 25 %, light / red:** FOAM 1.6 / 0, FLASHOVER 14.0 / 1.8, CAR FIRE 3.9 / 0.5, CRUSH 12.7 / 0.1, BOOMERANG 0.3 / 0.1. Films: `films/contact/`.

**Tests:** 18 raid scripts, 304 tests, 0 failing, on db708b71f. After that came a small change to the scorch and end's last two commits; on b45dd7fcc I ran four scripts again (44 tests, 0 failing) and the flash measure's own 4. Not the whole raid set again. The pair pictures and films other than `scorch_trial` were made before or around these last commits; nothing they show was touched.

**Not done:** frame time of the new shaders on a graphics card (dust and foam do more work per point; end should see it in its measurement). The twelve combos on the joined raid: end has that.

**Joiner's files touched:** `raid_board_figures.gd` (foam and soot on bodies, `burns`), nothing else of them. Of clock's: `raid_board_boxes.gd` (two calls for the dust ring; clock keeps them).

**Next, unless you say otherwise:** ONE HAND in the raid's own pages (names of the combos, HOLDS / BURNED, the PRACTICE stamp, the raid's buttons).

## FLASH LIMIT SETTLED, AND THE SHARED BUTTON: add5c252b (stands on batch 31; batch 32 is NOT merged in)
**To take for 33:** add5c252b. It holds the button and the measure on top of 447c6a4dd. End already has 447c6a4dd in its join; the two together conflict in one test file only (test_raid_voice.gd).

**1. Flash limit: it is the camera.** The same moments at 24 pictures a second, the camera held still, all else equal, the old measure, limit 25 %:
| | camera moves | camera held |
|---|---|---|
| FLASHOVER, held from 3.3 s | 68.4 % | **2.8 %** |
| FOAM, held from 0.6 s | 25.1 % | **0.1 %** |
| FOAM, held from 1.2 s | 13.6 % | **8.6 %** |

My first try gave 45 % and 34 % with the camera "held". It was not: the picture jumped between two places. The count showed roofs flickering, which cannot be. Mended, then measured anew; the table is from after that. Films: `films/flash/`.
So the measure softens the picture to 1/40 of its width, as you allowed; the limit stays. A test with made-up pictures shows that a flash just over the limit, a weak one and one on a surface full of detail are still found. Not done: 60 pictures a second.

By the new measure, light / red:
| Film | light | red |
|---|---|---|
| all twelve combos (clock's round4/twelve_first) | 19.7 % | 7.7 % |
| six combos, later (clock's round3/six_later) | 19.7 % | 0.3 % |
| FLASHOVER, mine | 8.4 % | 2.2 % |
| FOAM, WALL, CAR FIRE, mine | 0.9, 0.7, 3.8 % | 0.5 % at most |
| the burning site | 0.0 % | 0.1 % |

The film of all twelve is from before my new foam and light and before clock's last changes. It should be measured once more on the joined raid. Clock has been told.

**2. The shared button** (`shared_button.png`: left free, right locked, on dark and on paper)
- `BVerb.button(word, use, in_row)`: `Use.ACT` pink, `Use.CHOOSE` yellow, `Use.WAY` white; letters 66 / 45 / 27 at 1080.
- `BVerb.lock(sticker, "$6 SHORT")`: grey, the reason on a paper strip under it; "" unlocks. No black circle any more.
- Dialogs: the safe answer is white. The art bible's line is changed and logged. Stamps as print: the `RubberStamp` we have.
- **WHEN JOINING: `lock_outside` is gone from VerbSticker.** A branch that still sets it does not compile there. The five old places are removed in mine; a line somebody adds anew must be deleted.
- NOT DONE: the pages do not use the two functions yet; each session changes its own places, by the table in ONE_HAND.md section 4 (fight has been sent its lines). `StickerButton` and `KitState.draw_frame` still draw the lock in a dark circle. In the dialog picture the key hints [ESC], [ENTER] lie on the stickers; I have not checked whether they did before.

**Tests:** 13 scripts that touch buttons and dialogs: 111 tests, 0 failing, 1 pending. After the merge of batch 31: 16 raid scripts, 276 tests, 0 failing. Smoke and content check pass with the same 9 script errors as before. The raid scripts were not run again after the button, and no fast tier on this hash.

**3. The screens after the clean-up, looked at (27 pictures, whole_game.py):** start, netrun, fight, shop, reward, city, crew, HQ, pause, raid, its end, campaign file. No missing text, no translation keys, no gamepad hints. Seen on others' pages: LEAVE still rainbow in the shop; START yellow at the first operative; a locked PATCH is a grey price tag without a reason; FREE LOSSES is tiny on the run's card.

**Next:** CONTACT, in your order (foam, then fire, then dust), on end's join. Its 132eba053 is still marked WIP: I build on it locally and push only once end gives the finished hash.

## FOAM, SPARKS, DUST, LIGHT, and your two small notes: 447c6a4dd (stands on batch 29 and the clean-up 545dca6da; batch 30 is NOT merged in yet)
**Pairs for the judges:** `pairs/<name>_before.png` and `_after.png`, 1280x720, no captions, same moment: foam_1, foam_2, foam_boomerang_1, foam_boomerang_name, burning_1, burning_name, sparks_dust_wall_1, sparks_dust_wall_2, sparks_carfire, dust_crush, light_carfire, light_carfire_later.
Two things about the pairs: the camera of burning_* stands a little farther off in the after picture (your note about the loop), and the before pictures of foam_*, burning_* were made before batch 29 was merged.

- FOAM: one body, wet torn edge with bubbles, a crest that leans as it runs. Burning: torn dark tongues with glowing edges, no round holes. Clock saw `carve` in CRUSH: works.
- SPARKS: start at the contact, taper, bend, bounce twice; they light what stands there.
- DUST: thin, dark at the foot, takes the neon's colour, the contact stays visible.
- LIGHT: broken by the wet, drawn toward us. **Found on the way: the machines had never been lit by any fire**, the fires went only to the city. Now they are. The weakest of the four still: light_carfire_later is hardly different from before.
- FLASHOVER: the loop crosses nobody and has a piece of the burnt lane in it. BOOMERANG: no foam on a face, the large sticker comes back only when the camera leaves, a bent violet arrow lies on the foam.

**Tests:** 16 scripts (raid pictures, first uses, suite integrity), 310 tests, 1 failing: my own new test of the fires' light, written wrongly. Mended; it passes, and fails when the light is taken out. I ran only that test again, not the 16 scripts.

**FLASH LIMIT: A QUESTION FOR YOU.** All my earlier "ok" were measured on films of 12 pictures a second. At 24 the same measure gives, limit 25 %:
| | before | now |
|---|---|---|
| FLASHOVER | 77 % OVER | 67 % OVER |
| FOAM | 27 % OVER | 26 % OVER |
| WALL, CAR FIRE | not measured | 5.5 %, 7.8 %: ok |
At 12 a second FLASHOVER is 11 % (13 % before). So it is not worse than before, but by the rule's letter it is over, and the game runs faster than 24. In most of these frames about as many points get brighter as darker, so I take it for detail that passes under a moving camera, not for a flash; I have not proved that. My proposal: leave the picture, and have the tool count a point only where its surroundings turn the same way. I do not change the measure without your yes.
NOT MEASURED: frame time.

**Joiner's files touched:** raid_board_marks.gd (8 lines), raid_board_look_data.gd, raid_board_figures.gd (`fires`), shared.tres (camera of FLASHOVER). Also raid_board_stage.gd, raid_board_arrows.gd, raid_board_boomerang.gd, raid_board_debris.gd, voice.tres.
**Next:** batch 30 merged in, then the kit's shared button.

## THE CLEAN-UP'S FAST TIER, ALL FOUR QUARTERS: 545dca6da, nothing broken by it
2 tests fail, and both fail here without the change too: test_city_pg2 (the city's fingerprints) and test_playtest_tools (its Python tools do not import here).
- Quarter 1: half of it, 59 scripts, was killed by my own pictures taking the memory beside it. The runner then ran those 59 one by one: all pass. The other half: 579 tests, 0 failing.
- Quarter 2: 1000 tests, 1 failing (test_city_pg2). Quarter 3: 837, 1 failing (test_playtest_tools). Quarter 4: 1006, 0 failing. 11 pending in all.
- Exact: quarter 1 began on 1ab8085bf; 545dca6da came a minute later and differs from it by one comment in settings.gd.
- STILL NOT DONE: I have not looked at the screens after the clean-up (title, options, fight, raid).

## CLEAN-UP READY TO TAKE (tests: above): 545dca6da (on the hub's batch 29, 1a3cbdab0, and nothing else of mine in it)
HOW THE OTHERS TAKE IT, one line: `git merge 1a3cbdab0; git checkout 545dca6da -- tools/cleanup; python3 tools/cleanup/english_keyboard.py --write; git add -A; git commit -m "English and keyboard only: the script"; git merge 545dca6da` (after each merge: conflicts solved and committed first; LEFT.md must be empty but for its heading).
- Tried on my own branch, with the raid pictures and the new foam in it: the script left nothing for a hand, the last merge had no conflict.
- Commits: the script's (542e92c70), the importer's content (5941980af), by hand (3ff4f4d4c and after), an old settings file with language and pad loads, with a test.
- The script was mended once more: it missed `card.tr(...)`.
- Import, content import and its check, smoke, content check: pass (smoke and content check print the same 9 script errors as without the change).
- Leave tools/cleanup until every branch has run it.

## FOR CLOCK: the foam with carve: 1ccac8503
`stage.effects.carve(key, from, to, wide)` in city metres, called again with the same key as the bike moves on; `carve_none(key)` closes it. Up to six ways at once. The street is bare in it, between lips of foam. Tests 107, 0 failing. NOT YET SEEN in a picture: the way itself. The look of the burning foam still changes (your remark: no round holes), the functions do not.

## PLAN, FOR THE CRITICS: foam, sparks, dust, light on the street (I am building it now, in this order)
Your five messages of this afternoon reached me only now, at 17:28; before that I finished the ONE HAND table (below).

1. **FOAM.** The boulders come from how it is built: hundreds of separate balls with facets. It becomes ONE body that lies in the street.
   - Edge: wet and torn, it thins out in tongues; small bubbles sit in the rim, single ones beyond it. No line round each lump.
   - Its front: a crest higher than what lies behind it, that leans forward, with spray before it. Behind it the foam sinks and sets.
   - Trails: where something went through, a trodden lane with raised lips stays. Round a machine it stands to the knee.
   - Still three flat tones and ink in the folds; no gloss, no smooth gradient.
   - On fire: a thin white-hot line runs through it, before it an orange glow, behind it the froth sinks, full of black holes with glowing rims.
2. **SPARKS.** They start at the contact in a narrow fan. Each is thick at the front and pointed at the back, bends down as it falls, bounces once, dies small. For a blink they light the metal and the street there.
3. **DUST.** Thinner, one can see through it at the edge; dark at the foot, light only at the top; torn edges; the side towards a neon sign takes its colour.
4. **LIGHT ON THE STREET.** The asphalt breaks it: streaks stretched towards us, with gaps, bright near the lamp and gone at the end; no hard oval. On machines a thin rim on the side of the light.

Pairs, same moment and frame, 1280x720, no caption: foam in FOAM and BOOMERANG, burning foam in FLASHOVER, sparks and dust in two scenes each, light in two.
With the new foam also your notes on the two pictures: FLASHOVER's loop with its old margin and a piece of the burning lane inside; BOOMERANG without a ball over the faces, our sticker smaller or gone by the name, one last bent violet arrow stays.

**FOR raid-clock (WIPEOUT's trench):** yes, that fits. `stage.effects.carve(key, from, to, wide)`, city metres, `key` a name of your own. Call it as often as you like while the bike slides, with a `to` that moves on; the foam goes from the road there, low torn edges, higher at both rims, more before the open end. `stage.effects.carve_none(key)` takes it back. foam and sparks (shaders, raid_board_effects.gd, the sparks / dust / throw parts of raid_board_debris.gd) are mine; spill, laydown, boxes, your consequence helper and the WIPE / CRUSH / BLOCK parts of blast are yours. I push carve first and write its hash here.

## ONE HAND: THE TABLE IS READY: a3c65d23b, docs/storyboards/ONE_HAND.md
Two pages: buttons, text, words, who changes what. Measured, not guessed: `whole_game.py --scan` reads every label's size, colour and contrast in the 26 stills (its start chapter was broken by batch 28's title, mended).
- WORST: FREE LOSSES is 11 px, ENERGY 14 px, the INCIDENT REPORT line cannot be read (contrast 1.3), and the lock on a locked button lies on its last letters, in a black circle.
- FOUR THINGS FOR YOU TO SAY YES TO (section 5): the safe answer in a dialog turns white (the art bible says yellow), LEAVE loses its rainbow, ISSUE becomes TAKE, the lock sign becomes a reason in words.
- The shared part in the kit is not begun; it comes after the four points above.

**The clean-up kit** (c721b5d6b): all 91 comments are edits in the script now, nothing in the code is left for a hand. About 80 comments still name a pad or a translation in passing; harmless. Tried on e94ab9e01: import checks pass, a quarter of the fast tier 1095 tests, 1 failing (test_city_pg2, fails here without the change too). The other three quarters were not run on it.

## TO JOIN: BOOMERANG and FLASHOVER, your two pictures: e94ab9e01, with the hub's batch 28 (446b3f84e) merged in
They were NOT in f014b351e; now they are done.
- BOOMERANG: one before, the others by turns on either side of the street, an arm of each out of the foam, camera a third closer (225 to 152 m). Films: c_boom, c_boom_later.
  Not as you asked: the one in front is nearest but no larger than the others; seen this steeply nearer hardly makes larger. Our sticker takes the foot of the loop.
- FLASHOVER: ONE loop round the three, camera from 290 to 158 m (1.8 times as large; twice cut the outer two off), the fire wall behind; the scout is only passed. Films: c_flash, c_flash_later.
- BY_MOUSE: proto_hybrid and proto_lanewheel put it back.

MENDED ON THE WAY
- Two of the BOOMERANG four were pushed into the houses just before the foam. They stay in the street now, and a test says so (it fails without the mend).
- FALSE ORDERS with POWER: batch 28's longer arrows made the last plain arrow and the extra one come together. One after the other again.

YOUR FILES TOUCHED: shared.tres (FLASHOVER and FLASHOVER_LATER), raid_board_marks.gd (a leaning loop the picture's edge cuts by less than a fifth stays leaning, only smaller; this can show in other combos too).
MERGE: voice.gd and the arrow shader by your notes. In raid_board_endings.gd both sides stay.
TESTS: all raid tests, lint and integrity 568, 0 failing, 1 pending. After that only the push into the houses was mended: test_raid_voice again, 32, 0 failing. Not run: the full suite. Not measured: frame time.
FLASHES: c_boom 1.8 %, c_flash 13.0 % (was 7.8), c_boom_later 1.6, c_flash_later 12.5, limit 25.
A test was changed for each: FLASHOVER's now asks for one loop without the scout; BOOMERANG's "in the street" now means between the houses, not within 9 m of its middle.

NEXT: the comments as edits in the script, then ONE HAND, the table first.

## ENGLISH AND KEYBOARD ONLY, PREPARED: ad81cdb95, only tools/cleanup/ is new on top of f014b351e
The change itself is not committed. BY_HAND.md has the order of steps, the list for a hand and the count; english_keyboard.py does the rest (edits.py names what goes).
- IT TOUCHES 237 files and takes 13 out: 1500 texts put where a call stood, 56 members and 131 exact edits (settings, options, glyphs, prompts, tests). The script takes under a minute.
- LEFT FOR A HAND: 91 comments that still speak of pads or translation, the merge driver for strings.csv, docs, a look at the screens. I think an hour is enough.
- THE CONTENT CHANGES TOO: 34 files, mostly payload -> sticker, health -> Integrity. Until now only strings.csv knew these words; now the importer writes them. Import check passes.
- TWO THINGS YOU DID NOT NAME go with it: the Steam Deck's own first-start settings (text 1.2, city quality), as it is a pad machine; and the focus marks A-219 had left without a use.
- TRIED on a throw-away tree with the fast tier: 3957 tests, 3 failing. One was a gap in the script (test_motion), mended, and that test passes now. The other two, test_city_pg2 and test_playtest_tools (needs Windows), fail in this container without the change too. The fast tier was not run again as a whole after the mend, only the five scripts it could touch.
- The runner names four by_mouse leaks (shared_transitions, proto_hybrid, proto_combat, proto_lanewheel); they are there without the change. Not mended.
- NOT LOOKED AT: title, tutorial, fights, raid. Only three options tabs, which are right.
- Do it after everybody has joined: whatever is written after today with tr() is found by the script, but edits.py tells you where moved code no longer fits.

NEXT: nothing left on my list. I wait for your word.

## TO JOIN: FOAM, BOOMERANG, CAR FIRE, FLASHOVER, POWER: f014b351e, with the hub's batch 26 (814cab38e) and walls af65b7e81 merged in
Your orders of 08:22 and 08:36 for the raid are done. The clean-up script (no gamepad, English only) comes next, in its own report.
- FOAM alone, 3.1 s: close on whom it catches, the foam climbs the legs, they pull harder. Film: c_foam.
- BOOMERANG: the trap flashes, they turn about (walls' ABOUT), run in, foam bursts round each of them, its sticker lies there again. Film: c_boom.
- CAR FIRE alone, 3.2 s first, 2.5 later: whose next corner it is comes up, stops, shields himself (walls' DAZZLED), backs off, in the fire's light. Nobody on the way there: it stays on the map. Film: c_fire.
- FLASHOVER: one camera line from start to end, the scout stays in the picture. Film: c_flash.
- FALSE ORDERS with POWER: its extra arrow comes last and lights up; on the map it is a second small arrow before each symbol that was turned. clock left this to me. Film: c_power.
- BURNT HOUSE filmed again: burnt_house.

RULES THAT MET
- cityraid's "no close look without somebody in it" stands for every trap but CAR FIRE: a fire shuts an empty corner, so it asks who comes to it (RaidBoardShy.who). cityraid knows.
- FOAM keeps its own pose for those it holds, not STUCK.

CHECKS
- All raid scripts, visual_lint, suite_integrity on the merged tree: 559 tests, 0 failing, 1 pending. The by_mouse leak is gone with batch 26. No full suite, frame time not measured.
- Flash limit (25 %): the highest is FLASHOVER with 7.8 %; the others are under 2 %. c_foam, c_flash and c_power were filmed before the two merges; c_fire and c_boom after them.
- DECISIONS: "Raid board: who a trap is about is in its picture".

TOUCHED outside my files: raid_board_view.gd (RaidBoardShy after RaidBoardBoomerang), raid_board_marks.gd, raid_board_event.gd, raid_board_beads.gd, raid_board_voice.gd, raid_board_arrows.gd, raid_arrow.gdshader, shared.tres (FLASHOVER's two looks), test_raid_voice.gd.
In the merge I took the hub's and walls' lines everywhere but in the places above.

## TO JOIN: THE SITES, FOAM TOUCH-UPS, BURNT HOUSE: 858c18f93, on hub bbf5a785 (batch 24)
FREIGHT, OVERPASS, HARBOR, what was left of MARKET, RADIO. Package 6 is through but for POWER (package 5) and GARAGE (walls).
- FREIGHT and OVERPASS (3f5423b1), 1.33 s: marker beats, crane light turns, shadow opens, container lands at 0.7, dust, digits. Stays on the map in every mode. Films: freight, overpass.
- HARBOR (22c28482), 1.1 s: once the round is told and the new group stands, the boat takes two sheets from the fuse at 0.4 and is gone at the next bridge. Nothing waits for it. Films: harbor, harbor_river.
- MARKET, 0.8 s: the stall now looks like one on the map (lime and white awning over its bar, bulbs), as long as it stands. Marker at the click, awning 0.1 to 0.28, bulbs from 0.3, beads from 0.45, nearest first. The 3D stall is untouched. Film: market.
- RADIO, 0.65 s: once START is there the mast beats and two small cards with a mast fly into the hand; START can be pressed all the while. A trap laid with one keeps a little mast (tested by nobody yet: no recording has such a trap, so that mast has not been seen in a picture). No cyan ring. Film: radio.
- FOAM, your two points: the lamp that hides a unit now goes with its whole post; froth sits against the heads as they are drawn up close. foam_close.jpg and crush_first are new. A few small balls still lie at the outer edge, on the ground or against a lobe.
- BURNT HOUSE with the one fire: burnt_house (film, still). Not mine, but seen: at the end one trooper stands half behind the low house in front, and a scout lies with its legs in the air.
- carfire and backfire filmed anew.

DEVIATIONS from the board
- RADIO shows no two trap cards: the rules give "2 more traps each round for the DMZ" of any kind the crew brings, so no kind can be shown. One mast card for each that is left.
- Every container on the map has the lime ribbed sign, not only FREIGHT's. OVERPASS has no beam. The boat leaves from the marker over the houses where panels hide the river; a marker the map leaves out is drawn for the beat. The bridge that waits a notch a step is not built.

NEEDS YOU
- The game's own frames must say `extras.radio.left` and `free` on a trap, or RADIO shows only the marker's beat. export_fixtures.js writes both now, but I could not run it: the browser build is not in the repo (growth.js is missing). In raid_works.json I filled in `radio.left` = 2 by hand, from the rules (one mast with somebody at it, round 0, no trap laid). The export will replace it.
- The hub's test_raid_at_hand.gd leaks `Settings.by_mouse`, so the runner says FAILED although no test does. I left it alone.

CHECKS
- All raid scripts, visual_lint, suite_integrity on the merged tree: 524 tests, 0 failing, 1 pending; the runner still ends in FAILED for the leak above. No full suite. Frame time not measured.
- A failure on the way, fixed: my beads came too early for the bike of a SPILL that a stall makes.
- Flash limit: burnt_house 0 / 0 %, carfire 0.3 / 0.5 %, backfire 7.2 / 0.5 % (light / red, limit 25 %).
- The films are of the code before the merge of batch 23 and 24; not filmed again after it.
- DECISIONS: "Raid board: what our sites do, on the map", six points.

TOUCHED outside my files
- raid_board_view.gd (four parts in the list), raid_board_marks.gd (`_doom`, `_break`), raid_board_hits.gd, raid_board_fuse.gd (`keep`, `give`), raid_board_opening.gd (`plays()`), raid_board_stage.gd, raid_board_mesher.gd and raid_road.gdshader (lamps), raid_shot_film.gd (waits 1.6 s at the end), export_fixtures.js, raid_works.json.

NEXT: nothing left on my list. I wait for your word.

## NAME HOLD, FOAM UP CLOSE, CONTAINER'S SHADOW: 40af474e
Your orders of 04:30 and 04:42, on hub 45702a2c. The still: foam_close.jpg (CRUSH, the closest, shadow falling).
- NAME HOLD: the masses behind the troopers stay as high as they went up for 1.5 s (`LAST_HOLDS` in raid_shots/hold.tres), while the name is read; then they fall. flashover_troopers.jpg is 1.1 s after the burst.
- FOAM: the great heads have their facets back. The drawn-on bubbles are gone. Froth is real round bubbles, in threes of three sizes, in the folds where two heads meet and at their feet; tops stay bare, some break the outline. As many lumps and triangles as before. The far heads no longer lend theirs: it made a heap of pellets at the burst.
- SHADOW: the grey sheet is gone. The shadow is worked out in the ground's, the road's, the cars', the foam's and the machines' own shaders, so it bends over the heads, soft at the edge (`DROP_SOFT`). raid_shade.gdshader is deleted, nothing else used it. This changes every container: CRUSH, FOR GOOD, FREIGHT.
- FLASH LIMIT, FLASHOVER: 15.6 % light, 4.2 % red (limit 25 %).
- TESTS: above (one new, for the shadow), board_view, hold, blast, event, walls, visual_lint, suite_integrity: 149, 0 failing. The other raid scripts last ran on 2a91ea4c. No full suite.
- TOUCHED outside my files: raid_board.gdshaderinc (`rb_dropped`), raid_road, raid_ground, raid_car, raid_street.gdshaderinc, raid_body (one factor each), raid_board_stage.gd (`_shadow`).
- Films anew: flashover_whole, flashover_street, crush_first, foam, foam_wipeout, foam_boomerang, all stills.
- NEXT: FREIGHT.

## TO JOIN: 2a91ea4c, on hub 45702a2c (batch 20)
Your list of 03:55, points 1 to 4, all in this hash.
- (1) HUB merged. One conflict, DECISIONS.md, both entries kept. RAID TESTS: all 27 raid scripts, visual_lint, suite_integrity, gl_light: 353 tests, 0 failing. No full suite.
- (2) FOAM: see the section below (74b74693).
- (3) THE WALL is three masses of different height, the street and black smoke between them: flashover_last.jpg. Every fourth hearth is a mass now, no two in a row as high (`MASSES`, `MASS_STEPS` in raid_board_effects.gd). The middle and the right one still come close to each other for the blink of the burst; from 0.3 s after it they stand clear. This is every burning street, so clock and walls get it too.
- (4) `tools/raid_board_lab/flash_limit.py`. FLASHOVER now: 14.1 % light, 4.1 % red (limit 25 %).
- Films anew: flashover_whole, flashover_street, stills _peak, _last, _troopers.
- SEEN AFTER THE MERGE: STEP is back at the lower right as soon as the name stands (`told()` in raid_board_view.gd, "a press goes on"). You had praised it as hidden. It is the hub's own rule, so I left it: say if it should stay hidden until the camera leaves.
- MARKET DAY and the stall are in the hub already, so I do not build them.
- (5) NEXT, I am at it: FREIGHT, then HARBOR, RADIO, what is left of MARKET, and the film of a burnt house.

## FOAM, your two points of 03:01, on the hub e97eec75: 74b74693
This is the hash to join: hybrid fire and foam together, hub batch 18 merged. Look at foam_close.jpg (CRUSH, the closest) and flashover_peak / _last / _troopers.jpg, taken anew with both. Films anew: crush_first, foam, foam_wipeout, foam_boomerang, flashover_whole, flashover_street.
- (1) NO POINTS: the long tongues are gone; round flat lobes thin out, single bubbles lie beyond them.
- (2) UP CLOSE: small bubbles sit on every great head, shadow edges are curved, wet foam has no facets there; dark holes between the clusters, only a few. The small bubbles are drawn by the shader, so they cost no triangles. Burning foam keeps its facets, as you ordered for the fire.
- LUMPS AND TRIANGLES: as many as before, 21 to a point of street, 80 triangles each. CRUSH 2058 lumps, 164 640 triangles; WIPEOUT 2520, 201 600; `two` 2499, 199 920; BOOMERANG 945, 75 600. Heads farther than 70 m from the burst lend half of their small ones to those at the burst. I have not measured frame time; the shader does more work per pixel up close than before.
- FLASH LIMIT, FLASHOVER anew: 14.8 % light, 8.1 % red (limit 25 %).
- FOR ALL GROUPS, as walls asked: `python3 tools/raid_board_lab/flash_limit.py FILM` is on my branch, commit before 74b74693. It needs numpy.
- MERGE: one conflict, raid_body.gdshader: my orange rim and the hub's `rb_dark` line are both kept. `looks()` in raid_board_hold.gd is the hub's one function, untouched.
- TESTS on the merged tree: 208 in 13 scripts (the twelve of below and visual_lint), 0 failing; the hub's two lint failures are gone. No full suite.
- carfire.mp4 and backfire.mp4 are of 47460c02, before the merge.

## THE ONE FIRE, your hybrid of 01:58: 47460c02
Stills first: flashover_peak.jpg (7.2 s), flashover_last.jpg (9.2 s), flashover_troopers.jpg (10.2 s). Films, already new: flashover_whole.mp4, flashover_street.mp4, carfire.mp4, backfire.mp4. I hold it against effects.jpg and 06599304 and find it better than both of my versions. Whether clock and walls may take it is yours to say.
- FLAMES: narrow, bent, torn tongues; clumps of six to nine, one tall, two or three middling, the rest low, all leaning with the wind, some tips torn off. No line, no rim. Hot yellow only at the roots, saturated orange, red-orange tips. A ragged skirt instead of round bottoms.
- BURNING FOAM: three facet values, ink, soot, glow out of its cracks; it catches along a torn edge that crosses the lumps.
- TROOPERS: your acts stay; fire climbs one leg to ONE shoulder, partly before the body, every other one on the other side; orange rim.
- NEW: black smoke with an orange underside off the whole street; the fire in the wet road as broken streaks; the city beside it goes darker (hush 0.6 -> 0.76, 0.5 -> 0.68).
- CAR FIRE: out of bonnet, windows and boot; the car stays to be seen, the street before it burns low. Its smoke was missing up close whenever no unit was in the picture: a fault, mended.
- NOT AS WELL AS I WOULD LIKE: at 9.2 s the wall behind the troopers is one long mass with small gaps, and its yellow foot is still seen as a line there. At 7.2 s the smoke has only begun; it stands from 7.4 s on.
- FLASH LIMIT, same script: worst window with more than three flashes 15.4 % light, 8.0 % red (limit 25 %).
- One fire: BACKFIRE has it already (backfire.mp4, on my branch, with my older copy of clock's files). A burnt house uses the same shader; I did not film it. I left the jam's tail lights to clock.
- Touched outside my files: shared.tres (two hush numbers), raid_board.gdshaderinc (`rb_mirrored` new; `rb_on_wall` about a third weaker, so walls stay darker than the fire: this shows in EVERY fire), raid_road.gdshader, raid_body.gdshader (rim), raid_plume.gdshader, raid_board_stage.gd, raid_board_look_data.gd (`smoke_color`, `street_smoke`), raid_board_figures.gd (BURNS), DECISIONS.md.
- Tests: board_view, hold, blast, above, parts, event, end, clock, walls, board_acts, suite_integrity, gl_light: all pass, but for the two in visual_lint from the hub's gl_light.gd:126. One pin of my own, on how many flames a mass has, I changed to the new order. No full suite.

## FOAM THAT READS AS FOAM, and who dies in CRUSH: a26ee850
Films: foam.mp4, foam_wipeout.mp4, foam_boomerang.mp4, crush_first.mp4, flashover_whole.mp4 (all new). flashover_street.mp4 and the three flashover stills still show the old foam.
- FOAM: round bubbles in clusters on greater heads, pale mint tops, flat tongues at the edges, a little neon. One mesh, one shader, so all five have it. It closes over the hips of troopers and the commander; round scouts, bikes, trucks and cars it stays low and open (at one depth for all it buried the scouts).
- A container presses the foam down as it lands, not a third of a second before.
- CRUSH: whoever lies pressed flat beside the container is seen for 0.2 s, then the digits fly. Those wholly under it cannot be seen; their last sight is before it lands.
- CAR FIRE, NOT DONE, a question to you: alone it burns nobody. trap_fire.md: "holds nobody and burns nobody ... A unit shown in flames here would lie", and in every fixture nobody stands in a CAR FIRE without foam. So "nobody sees who burns" is the rule, not a fault of the picture. What the board has instead is the column that stops before the fire on the next steps. If you want more, say which: that stop made clearer, or a rule change (the designer's). I go on without it.
- STILL SEEN: when foam bursts, a flying bubble can pass before a trooper's chest for some pictures. A foam street has about twice as many lumps as before (21 a point, was 10); I have not measured what that costs on a real graphics card.
- FLASH LIMIT for FLASHOVER, same script: worst window with more than three flashes 14.4 % light (was 8.0: the foam is paler), 9.4 % red (limit 25 %).
- Touched outside my files: raid_board_marks.gd (`_tall`), raid_board_stage.gd (`stand_in` has a second argument), raid_board_figures.gd (TALL, SEEN_FOR, UNDER_FOR), raid_board_boxes.gd, raid_board_look_data.gd (foam_knee, foam_hollow), DECISIONS.md.
- Tests: raid hold, blast, above, parts, event, end, clock, walls, board_view: 178, 0 failing. Before them board_acts, suite_integrity, gl_light pass; visual_lint has the same two failures from the hub's gl_light.gd:126. No full suite.
- NEXT: the hybrid fire you ordered at 01:58 (read only after this round), three stills first; then the sites.

## DO NOT TAKE THIS FIRE, a hybrid follows (your word of 01:58). FLASHOVER's last round is done: b1c57cfc
Hub f964f916 is merged in. Films: flashover_whole.mp4, flashover_street.mp4, stills flashover_peak.jpg (7.2 s), flashover_last.jpg (9.2 s), flashover_troopers.jpg (10.2 s); the same fire in carfire.mp4 and backfire.mp4.
- 1 FOAM: white edge at the front (one frame where all goes up at once, two where it runs), then saturated orange, then a crust of dark red and black facet by facet. Three bands and ink stay. No beige: foam the fire only shines on turns orange facet by facet. Its skin on the street is black.
- 2 FLAMES: one card is now one body of fire: curved tongues that flow together, small yellow heart, deep orange, red tips, dark foot. Up close: one great flame to a mass, two middling, a few small (`FLAME_GREAT` 60, `_MIDDLE` 32, `_SMALL` 12 m in hold.tres). The greater, the smaller its heart. The shader is raid_flame.gdshader, so CAR FIRE, BACKFIRE, burning units, the map and a burnt house all have it. The burnt house I did not film.
- 3 TROOPERS: before: one turns its head, one braces, one pulls at its leg. After the recoil each goes on until the name leaves (beats at the flames, pushes itself up from the knee, is shaken behind its arm). Great flames on shoulders and back. NOT as ordered: the step back is before the beating, not into the next one.
- ALONG THE WAY: STEP hidden during EVERY close look; the car stands on its corner before it burns, its sticker before it (every CAR FIRE); the loop leans with the row and lies closer.
- FLASH LIMIT, same script as before: worst window with more than three flashes 8.0 % light, 9.4 % red (limit 25 %).
- For who draws with it: INSTANCE_CUSTOM.w of raid_flame.gdshader is now the KIND of flame (3 great, 2 middling, 1 small, less than 0 only on the map), no longer metres. 0 keeps the size of the card.
- Touched outside my files: raid_board_view.gd (STEP), raid_board_marks.gd (loop), raid_board_effects.gd, raid_board_flat_stickers.gd, raid_board_figures.gd (BURNS), raid_board_flames.gd and blast.tres (`FLIP_FLAMES` 26 -> 15), DECISIONS.md.
- Tests: 19 raid and neighbour scripts, all passing but two in test_visual_lint_static: `Color.WHITE` in scripts/ui/world/gl_light.gd:126. That line comes with hub f964f916; I left it alone. After the last run only the loop's margin changed (1.02 -> 1.05, its test passes). No full suite.
- NEXT: foam that reads as foam, then the victims in CAR FIRE and CRUSH.

## ROADBLOCK FOR GOOD, finished but not joined: fc173d3d
- PLEASE JOIN: add `RaidBoardForGood.new()` to the list of parts in raid_board_view.gd. Until then there is no wreck held back, no loop of its own and the red line changes at once.
- Films good_first.mp4 (board 4.6 s: 4.6) and good_later.mp4 (board 3.1 s: 3.25). The truck stops, the shadow grows, the container lies across the street from kerb to kerb on its cab, the far end drops shut; the wreck stays; name, loop; back on the map the red line is rewritten.
- New: raid_board_for_good.gd, raid_board_wreck.gd. Touched: raid_board_drops.gd, raid_board_boxes.gd, raid_board_figures.gd (`wrecks`), raid_board_route.gd (`hold_back`), above.tres.
- Deviations: contact at about 1.2 s (board 0.95). The name lies above the loop, not on the container. The extra streets of the upgrade are shut with ordinary containers, as before. A trooper stands close behind the truck. When the same container also crushes a held crowd, CRUSH plays and the second name ROADBLOCK FOR GOOD is NOT shown on the map.
- Tests: in test_raid_above (in the 118 below). An earlier wide run of the raid scripts had 0 failing tests but exited 1 on leaked `Trails` nodes of raid_board_trails.gd (package 7); they leaked before this work too.

## CRUSH_FAR, finished: fc173d3d
- Film crush_drop.mp4, 6 s. When nobody stands under the container, one picture (340 m) holds it and those it hits. It lands, the foam jolts, they break there within 0.4 s, name 0.6 s after landing, one loop round all of it. 3.5 s in all.
- When they do not fit (more than 300 m apart, `DROP_FITS`) there is no dive: it plays on the map, as the same name again in one raid does.
- Both DECISIONS lines are in docs/DECISIONS.md.
- Touched: raid_board_event.gd (the choice of `_FAR`, and no dive when it does not fit), raid_board_marks.gd (`_doom_far`: they break in the picture when nobody is under it), raid_board_drops.gd, raid_board_hold.gd (`looks`, `loop_round`), above.tres.
- To know: three units that are NOT hit stand at the same crossing, one of them inside the loop. The rules leave them alive.
- Tests: 118, 0 failing (event, board_view, hold, above, parts, blast, visual lint, suite integrity).

## FLASHOVER, next round, for the three critics: 06599304
Films branch: flashover_whole.mp4 (12.9 s), flashover_street.mp4 (8.9 s); stills flashover_peak.jpg (scout, 7.2 s), flashover_last.jpg (last burst, 9.2 s), flashover_troopers.jpg (name and loop, 10.2 s). Hub 45d1446d is merged in.
- MUST 1 PEAK: the fire's light on house walls is capped at 0.9 (was 1.6, about 44 % lower), orange, three bands; lamps and windows go down in it. Lit foam: cream, ochre, burnt orange, ink kept. White only within about 20 m of the scout, for 0.22 s, so it is still there when the flames are tall. Flames before a unit stay below it at the peak; the small flames ON a burning body are still there.
- MUST 2 NAME: on the ignition of the last trooper (9.25 s, was 10.0), the loop 0.25 s later. The hold after it is 0.2 s shorter. Flames keep yellow cores while they die.
- MUST 3 TROOPERS: thrown away from the fire (torso 26-33 degrees, a foot slides, gun arm out), held two to three frames, left to right. Then one kneels on the rifle, one steps back and beats at the flames, one shields its face. Feet planted; a test checks that no legs cross.
- MUST 4 HANDOVER: the pan starts 0.4 s after the scout's burst and rides the front for 1.55 s; they look up 0.7 s before it arrives. Foam round all three.
- SHOULD: the loop is fitted to heads, feet and pips and clear of them (margin about 5 %, not 10: the safe room ends there). Flame sizes nearer each other. The scout tugs hard and often, then lies flat with one leg kicking.
- FLASH LIMIT, measured on the 1080p film at 12 fps (WCAG 2.3.1, luminance steps of 0.1 or more, camera movement counted in): both bursts are UNDER it. More than three flashes in any second: 2.6 % of the picture, 10.1 % of the worst 10-degree window (limit 25 %). Saturated red: 2.6 % of the worst window. Pixels brighter than 0.5: 6.2 % at the scout's peak, 2.8 % at the last burst. Mean luminance 0.12 -> 0.22 and 0.11 -> 0.14. A film at 12 fps shows nothing faster than 6 Hz; the script is my own, not a certified tool.
- NOT AS ORDERED: "all three carry their pips before it burns". Only one does. In the rules' own frames the other two walk into the foam after it burst and are not held (hold 0), so pips there would be false. QUESTION: do you want a fixture in which FOAM catches all three?
- Touched outside my files: shared.tres (FLASHOVER, _LATER); raid_board_marks.gd (loop: `_clear_of`, `_loop_of`, `_loops_of`); raid_board_look_data.gd (`fire_front`, `boom_light` 2.1 -> 1.25). Also the shaders raid_board.gdshaderinc, raid_house and raid_building: the wall light, for EVERY fire on the board. FOAM and FIRE run 56 m past the last corner of their streets, on the map too. The new loop fits every combo of two or more seen up close.
- Tests: 132, 0 failing. Not run: the full suite, and the other raid scripts since the hub merge.

## Before you join either
FLASHOVER and CRUSH_FAR lie on top of ROADBLOCK FOR GOOD (a08bade8). It is finished now too, so fc173d3d can be joined as a whole, with the one line above.
