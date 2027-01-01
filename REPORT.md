# Reports of the raid-clock helper, newest first

## For batch 36: the rust-red blotches, finished at `cd2f13cc1`

**`cd2f13cc1`** = `aa57a4c62` and one commit, one shared file (a hook): `shaders/raid_board/raid_board.gdshaderinc`, `rb_burning`.

**Where they came from:** light in the wet, not grime. A muzzle flash, a stall's lamps and a fire are all mirrored far off in the puddles, and the weakest step of that light was a dark red.

**What changed:** only that far reflection in the wet is a grey brown now. The dark red ring close round a real fire stays.

**Seen:** SPILL and MUTINY have no red left on the asphalt. I also filmed FLASHOVER, the big fire, with and without the change: it looks the same. Stills in `films/round8/before` and `films/round8/after`. Other moments with a fire or a shot use the same function; I did not film those.

**Checks:** the quick check on this commit: parse clean, 16 tests, 0 failing. It tests no colours. The whole raid set was not run again for it; it passed on `aa57a4c62`. FLASHOVER's flash: 9.4 % light, 1.8 % red, limit 25 %. SPILL and MUTINY were not measured again.

## Batch 35: finished at `aa57a4c62`

**`aa57a4c62`** = hub 34 (`79815c8e0`) + hold's last hash (`17cab459f`) + mine. Whole raid set on it: 790 tests, 0 failing, 1 pending. Import and parse check clean.

**Pairs:** `films/round7/pairs/`, top row old, bottom row new; left the cause, right the result under the name. Single stills at 1280x720 in `films/round7/before` and `films/round7/after`. The old side is hold's `17cab459f` without my work of 34 and 35, filmed again, so name plates, dust and foam are the same on both sides. MUTINY and MARKET DAY are there too. In BLIND PANIC the new cause still is .3 s before the contact and the old one .12 s, because the shot is shorter now.

**Your three mends after the blind round**
1. MUTINY: the hull is whole until the shield has burst; the shot goes through .06 s later and the name comes after that.
2. MARKET DAY: the cable goes from the cart round one leg and on round the other, thin, with separate bulbs. The camera is nearer than in my last cut, but not as near as the old one: that one cut off the head of the machine at the left, and you asked for the second machine's head. If you meant the tighter framing itself, it is `wide` 100 and `at` (.48, .6) in `above.tres`.
3. SPILL: wider, and the awning is clear of EVIDENCE. Before the contact the near roof no longer cuts the bike. To get there the camera went a little higher, not lower: lower, the roof covers more.
- CRUSH: the dents are straight folds with sharp edges now. It changes the two shared dent shaders, only for containers.
- BLIND PANIC's gun under the name: not done. The board has one light for a hit, and it is on the one that was struck.

The stills in `after` for CRUSH, SPILL, MUTINY and MARKET DAY are from this hash. ROADBLOCK FOR GOOD, WIPEOUT and BLIND PANIC are from `782159a5b`; the commits since then do not touch their parts, but I did not film them again.

**Your seven points of 07:37**
1. CRUSH: the foam bank is about a third of what it was and lies behind the container. Crushed flank and dented container are uncovered. Star and sparks are hold's, untouched.
2. ROADBLOCK FOR GOOD: the old staging is back, the truck drives into the container. The buckle is deeper, the dust is less than half, no sparks fly at the bystander. The camera stands steeper, so the front roof no longer covers the contact; the container's near end still stands over that roof's edge.
3. WIPEOUT: bike, broken wheel and torn panel stand free in front, the crown of foam is behind them. No roof in front. No black holes any more (hold's foam shader).
4. SPILL: whole stall, whole bike, both wheels to be seen. The crates go on drifting under the name, with streaks and with shadows on the road. The name plate covers a corner of one crate at the right.
5. BLIND PANIC: no round hole and no glowing rim. A plate is torn open, with bent steel, cut cables and small sparks on two cable ends. A small glow stays at the shooter's muzzle.
6. MUTINY: the same torn plate. A thin thread of smoke hangs from the shooter to the hole. The shards scatter, but only one or two can be seen under the name. The shell is no longer lit white in the cause.
7. MARKET DAY: the cable is one thin line with separate bulbs, its loops lie round both shins. The cart is lifted as it tips, so its wheel no longer sinks into the street.

**Flash** (hold's measure, 24 pictures a second, light, limit 25 %; red at most 0.1 % in the first lengths):

| Combo | old side, first | new, first | new, later |
|---|---|---|---|
| CRUSH | 12.5 % | 15.9 % | not measured |
| ROADBLOCK FOR GOOD | 0.1 % | 0.0 % | not measured |
| WIPEOUT | 10.5 % | 6.3 % | 10.2 % |
| SPILL | 8.7 % | 3.4 % | 5.4 % |
| BLIND PANIC | 15.5 % | 15.5 % | 12.2 % |
| MUTINY | 5.0 % | 3.5 % | 3.2 % |
| MARKET DAY | 17.2 % | 9.9 % | 8.3 % |

The short "again" length is not measured: the combo film cannot play it.

**Hooks (shared files)**
- `5d32fc42b`: `blows`, `figures` (`hit` can strike without sparks, `joint`), shaders `raid_dent.gdshaderinc` and `raid_body.gdshader` (a burn is a dark torn opening); new helpers `raid_board_torn.gd` and `raid_board_after_shot.gd`. It also holds the return of `wreck`, `boxes` and `test_raid_above.gd` to hub 33: that belonged in the next commit.
- `692f970dd`: `boxes` (dents of CRUSH), `for_good`. hold's `_ring` calls are kept.
- `2350a8b69`: `blows`, `torn`.
- `1d09581df`: `raid_dent.gdshaderinc`, `raid_body.gdshader`, `boxes`: the folds of a container.
- In the merge of hub 34, `raid_board_stage.gd`: `SPOTS` comes from `RaidBoardShaders`, as in the hub, and `FIRE_SHADES` stays.

**Tests**
- `test_raid_above.gd` is back to the truck that drives in.
- SPILL's crates: the test asked that they all but stand still; now it asks that they move slowly (.01 to .25) with streaks and a shadow, because you asked for motion.
- MUTINY: the commander has shied back .06 s later than before, because it is struck later; the test asks for that moment now. New in it: no hole while the shield is up.
- New: a coil stays round its limb; MARKET DAY's cable has both legs.
- New: what a shot tears open goes with the hull and is freed; glow and smoke after a shot go by themselves.
- No test of its own yet for: the lifted cart, the scatter of the shards, a hit without sparks. I saw those in the films only.

## Batch 34: the contact belongs to its material, finished at `1172b216b`

**`1172b216b`** = hub 33 (`4e4bc53d4`) + hold's second round (`8f9461eea`) + my seven. Whole raid set on it: 781 tests, 0 failing, 1 pending. Import and parse check clean.

**Pairs:** `films/round6/pairs/`, top row hub 33, bottom row new; left the cause, right the result under the name. Single stills at 1280x720 in `films/round6/before` and `films/round6/after`. In BLIND PANIC the new cause still is .3 s before the contact (old .12 s), because the shot is shorter now.

**What stands under each name**
1. CRUSH: the container's near edge is crumpled where it lies on them, the commander's armour is buckled under its end, a bank of foam is pushed up right behind it.
2. ROADBLOCK FOR GOOD: the container lies tilted ON the crushed bonnet, the truck's tail is up, dust comes out from under it. The truck no longer drives into it or pushes it.
3. WIPEOUT: the bike is nose down in the foam with a crown of thrown foam round it. No metal spark.
4. SPILL: the awning is torn off ragged, seven crates hang in the air, the bike lies free.
5. BLIND PANIC: one short shot, over before the name. A hole with a glowing edge in the back of the one that was hit, its sign dimmed so that the hole is what glows; the floor is warm only while the shot lasts.
6. MUTINY: a burnt spot on the commander's flank, off the line of its own gun.
7. MARKET DAY: the cable is thicker and the brightest thing; the loose strings are nearly dark; the camera stands a little wider, so fewer roofs are cropped.

**Your two remarks**
- BOOMERANG: its loop is as thin as the others down in the street and steps back like them (stills 10 in `after`).
- SPILL: the three dots lie inside the loop, clear of its line.

**Flash** (hold's measure, 24 pictures a second, light, limit 25 %; red at most 0.1 % in the first lengths):

| Combo | hub 33, first | new, first | new, later |
|---|---|---|---|
| CRUSH | not measured | 14.3 % | not measured |
| ROADBLOCK FOR GOOD | not measured | 0.1 % | not measured |
| WIPEOUT | 19.6 % | 8.5 % | 13.4 % |
| SPILL | 20.8 % | 5.8 % | 5.5 % |
| BLIND PANIC | not measured | 16.8 % | 15.7 % |
| MUTINY | not measured | 2.2 % | 2.0 % |
| MARKET DAY | not measured | 9.3 % | 7.0 % |

Why WIPEOUT and SPILL had gone up on the join: I did not trace it to one change. Both worst windows began at about 1.5 s, in the second before the name, where the white metal light stood. That light is gone from both and the figures fell. The short "again" length is still not measured: the combo film cannot play it.

**Hooks (shared files)**
- `20764e293`: `debris` (under a name a flash runs out at double speed and is no longer held; the dust round something heavy waits with the name), `blows` (a dent belongs to the part it is in and goes with it as the body bends), `gunfire` (a shot lights the street at its muzzle only), look data (`flash_goes`).
- `522aa2432`: `wreck`, `boxes`, `for_good`. hold's two `_ring` calls are kept; the ring has a second argument, how far out it starts.
- `2e6ce4d37`: `marks` (`loop_shows`, `own_loop_shows`), `boomerang`.
- SPILL's broken stall is changed in `5ffe70418`.

**Tests rewritten because the rule changed:** the flash is gone under the name instead of held (`test_raid_board_event`); the container lies on the bonnet instead of the truck pushing it (`test_raid_above`); BLIND PANIC's shot ends before its name and leaves a burnt hole (`test_raid_voice`). New tests: the crates and the torn cloth, a dent goes with its part, BOOMERANG's loop, SPILL's dots.

**To look at**
- hold's houses of six metres hid the wheels of the bike in SPILL, so I turned that camera steeper and a little wider; the awning is now cropped at the top under the name. In WIPEOUT a roof covers the lower edge of the foam bank, not the bike.
- ROADBLOCK FOR GOOD: less dust is left under the name than at the blow; most of it lies at the near end.
- CRUSH: the crumpled places are dark grey and small at full picture.

## Later lengths measured at `0e4c89d37`: both under the limit

hold's measure, 24 pictures a second, limit 25 %: MUTINY later 3.4 % light, 0.1 % red. MARKET DAY later 15.4 % light, 0.0 % red. No change to the code. The short "again" length is not measured: the combo film tool does not know it.

Noted for 34: BLIND PANIC's hole and MUTINY's burn stay machine: torn metal, glowing edge, sparks; nothing like a wound. I wait for the joined hash.

## After 33: two real flashes found and mended, finished at `0e4c89d37`; and what will stand under each name

**`0e4c89d37`** = `b3c8f83d5` plus two commits. Whole raid set on it: 717 tests, 0 failing, 1 pending. It changes only MUTINY and MARKET DAY. Whether `end` takes it into the joined state now or with 34 is your call; if not, MUTINY flickers in 33.

**Measured with hold's measure** (`add5c252b`, 24 pictures a second, first length, light, limit 25 %; red is at most 0.1 %):

| Combo | `b3c8f83d5` | `0e4c89d37` |
|---|---|---|
| CRUSH | 16.4 % | not changed |
| ROADBLOCK FOR GOOD | 0.2 % | not changed |
| WIPEOUT | 11.3 % | not changed |
| SPILL | 5.5 % | not changed |
| BLIND PANIC | 9.2 % | not changed |
| MUTINY | **26.0 %** | 4.1 % |
| MARKET DAY | **29.3 %** | 16.1 % |

- MUTINY: a real flicker in every picture. The recoil went on shaking the beam under the name, and new sparks kept coming. Also an older bug: a shard of the shield that had landed jumped between two positions every second picture. It has a test now, which fails without the mend.
- MARKET DAY: the camera move past the wide stripes. The move is shorter and the carts' cloth is duller. The stall's white flash was not the cause, so it stays. The pair 11 on this branch is the new state, so it differs from `b3c8f83d5`; 09 too.
- The later lengths are not measured.

**For 34, what stands under the name** (the flash is over by then; only what it did is lit):
1. CRUSH: the container's lower edge bent in over the commander's buckled back, foam pushed up in a bank right behind it.
2. ROADBLOCK FOR GOOD: the container ON the folded bonnet, the truck's tail up, dust pressed out flat to both sides from under it.
3. WIPEOUT: the front wheel in the foam up to its axle, a crown of thrown foam standing round it, no spark.
4. SPILL: the bike lying free in sight, the awning torn open above it, crates and goods in the air round it.
5. BLIND PANIC: a scorched hole with a glowing rim in the back of the one that bows, the other one shrinking back with its gun dropping, the houses dark.
6. MUTINY: a burnt, dented spot on the commander's flank, clear of its own gun, the other one's gun still pointing at it.
7. MARKET DAY: the cable tight as a rod from cart to leg, the brightest thing there, the leg pulled straight; the loose strings nearly dark.

I take splash, sparks and dust from hold. I begin when you name the joined hash.

## Batch 33: all seven of mine with the contact held, finished at `b3c8f83d5`

**Take `b3c8f83d5`** (it holds `64b87dbeb`). The whole raid set ran once, on the commit before it (`aea1fd2cb`): 716 tests, **1 failing**, 1 pending. The one that failed was my own BLIND PANIC test ("one short shot, no stream of fire"). The last commit mends it and touches only BLIND PANIC, its numbers and that test. After it I ran `test_raid_voice` (35 of 35) and `test_raid_board_event` (24 of 24). I did not run the whole set again on `b3c8f83d5`.

**The rule, for all combos** (`9220de22f`, hook in look data, debris, gunfire, stage, marks, beads): from shortly before the name until it goes, the light and the sparks of the blow go on at 5 % of their pace. The ring is thin, stands half a second and fades to 40 %. The dots have a pale rim and no black ground. answer's and hold's combos get this too, for lights they make with `debris.flash`, `debris.sparks`, `stage.strike` and `gunfire`. I have not looked at theirs.

**The critic's changes:**
1. CRUSH: foam stays round their feet; a light and sparks where the edge lies on the armour.
2. ROADBLOCK FOR GOOD: the truck stays tilted, nose under the container; its sparks stand. There is dust at the hit, but it hardly shows under the name.
3. SPILL: stripes bright, some lamps burn on, the tank is gone. In the still under the name the stall's roof just touches the upper edge.
4. MUTINY: the one who turned has violet signs; the commander's guns are down; larger hit star; no lamp post at the leg. No neon front.
5. BLIND PANIC: the shot stands from muzzle to back under the name; the broken lamp hangs outside the two of them.
6. MARKET DAY: three carts; the lights go round the body as well; loose bulbs are darker than the taut string.
7. WIPEOUT: the light stays where the front wheel sits in the foam.

"The rest a band darker" I did not change: the city steps back as much as before.

**Flash limit, first length, measured at 24 pictures a second** (limit 25 %, light; red is under 1 % in all):

| Combo | worst window | from |
|---|---|---|
| CRUSH | **36.8 %** | 3.83 s, the digits and the camera leaving |
| ROADBLOCK FOR GOOD | 7.2 % | |
| WIPEOUT | **28.1 %** | 1.50 s, foam and bike moving |
| SPILL | 11.2 % | |
| MUTINY | **29.8 %** | 2.62 s, the shield breaks and its pieces fly |
| MARKET DAY | **51.4 %** | 2.00 s, camera move over the striped carts |
| BLIND PANIC | 24.2 % | just under |

In the four that are over, about as many points get brighter as darker in the same picture for most of that second. That fits hold's reading (detail under a moving camera), but it is not proved. One real flash: the stall in MARKET DAY goes white once (21 % of the picture brighter, 0.2 % darker at 1.83 s). The later length was not measured. I changed nothing for the limit.

Hooks: `4e854c909`, `9220de22f`, `365470bf3` (wreck, boxes, broken stall, bulbs). Tests changed: the BLIND PANIC shot may now be seen as long as its name stands, but in its own time it is still under 0.4 s, and it is not seen without the name for longer than that; the truck's tail now ends at `TAIL * STAYS`, not flat; WIPEOUT's tests are rewritten for the new fall; one new test for the rule.

Pairs: `films/round5/after/NNa_` and `NNb_` for 01, 02, 03, 04, 08, 09, 11.

## Batch 32: MARKET DAY, BLIND PANIC and WIPEOUT, finished at `64b87dbeb`

**Take `64b87dbeb`.** Whole raid set on it: 715 tests, 0 failing, 1 pending.

- **MARKET DAY**: two carts roll out of the stall, one throws its cable round a leg and pulls the leg away under the name.
- **BLIND PANIC**: one of them shoots the other in the back, one short shot, and the name lands on it.
- **WIPEOUT**: the bike ploughs a bare way into the foam, the front wheel is stuck in it, the tail comes up and it falls on its side. The foam stands still. No flight, no turn over the bars.
- Hooks: `d4883d7f3` (figures `ankle()`, rig pose key "stands", cues look "caught"), `22ca108a5` (rig doc, voice list), `4e854c909` (marks, stage, voice: a part's `keeps_clear` moves only lamp posts now, foam no longer sinks there).

**WIP, not for 32:** the critic's rule for all combos (the contact stays at its peak under the name, thin ring that fades to 40%, no black ground under the dots) and the changes 1 to 6. All are built and seen in stills; their tests are running. The stills in `films/round5/after` for 01, 02, 04, 08, 09 and 11 already show this unfinished state, and so does 03. WIPEOUT still lacks a held light at the wheel in 03b.

Not done from the list: MUTINY has no neon front yet (that street has none near the camera).

## FINISHED for batch 31: `404d7bb76` (CRUSH, ROADBLOCK FOR GOOD, MUTINY, SPILL)
The whole raid set ran on exactly this hash: **715 tests, none failing, 1 pending**. It holds your hub `3aed80c93` (batch 30, merged plainly, one conflict in `raid_board_look_data.gd`: your numbers for the streets in use, my typed list for the foam) and hold's `1ccac8503`, taken over as a single commit.

- **CRUSH**: the container lies on the walker, no longer beside it; foam blown off the place; brown dust back; ring round all of it. Still open: a few lumps of dust lie on the container's lower edge in 01b, and there is no hard flash at the contact in 01a (the flash comes as it lands, just after that still).
- **ROADBLOCK FOR GOOD**: near end of the container in the frame, the truck's roof light goes dark at the hit, larger dust behind, the robot at the left a band darker.
- **MUTINY**: no black disc, brightest star at the wound, no dust lumps, no sign or lamp post before the walker (one post stands free at the left in 09a), one warm light joins both, ring round both.
- **SPILL**: warm lamps on the breaking stall, those that come down go out; the wet is now long broken streaks with soft ends (it was my own mesh, not world's shader); ring round front wheel, cloth and post. Still open: **no lit shop front in the picture**, and SPILL before a plain roadblock is not filmed.

Hooks: gunfire (a star where a shot strikes), props (a corner's signs unseen), figures (a unit darker), marks and part (`keeps_clear`: no lamp post there), boxes, wreck, parts.

## 07 MARKET DAY and 05 BLIND PANIC are built (WIP, not in the hash above)
- **MARKET DAY**: a cart's cable of bulbs is wound round the leg and tight (left); the cart has pulled the leg from under it, the cable still fast and taut (right). Two carts, no thrown goods, the old traffic light goes as the cart rolls over it.
- **BLIND PANIC**: two machines in the dark, one short shot into the other's back (left); it bows round the hit, arms up, and the shooter's torch falls on it (right). The others' torches are out, a dead street lamp hangs behind them. The old collision of two is gone, so its test is replaced by one for the shot. A lit skylight of a house still shows at the lower edge.

`test_raid_voice` 35 of 35 (before the shot was moved 0.03 s earlier). `test_raid_above` had 1 of 27 failing (the new look "caught" was not on the list of looks); it is on the list now, **not run again yet**. The whole raid set has not run on these two.

All stills: `films/round5/after/` 01, 02, 04, 08, 09, 11, filmed anew after the merge. **For hold**: the way through the foam works in CRUSH, bare road with torn pale edges. Next: 03 WIPEOUT.

## 04 SPILL is built (WIP, 7b4e90286)
Left still: the front wheel is in the post of the stall, the post is bent and breaking, no gap between them. Right still: the bike lies on its side, the striped cloth lies on its nose, the next post sticks through the cloth. The camera now stands beside the road (it turns for this combo), so nothing is before the contact. The long plate and the lying post are out.
The stall that breaks is `RaidBoardBrokenStall`; it stands in for the stall of the MARKET only while the camera is there. Before a plain roadblock the bike strikes and falls without a cloth (not filmed yet). `test_raid_blast` 27 of 27 alone. The whole raid set has not run yet. Stills: `films/round5/after/04a, 04b`. Next: 07 MARKET DAY.

## 02 ROADBLOCK FOR GOOD is built (WIP, 2228183ac)
Left still: the truck is in the side of the container, its tail stands high, its bonnet is still flat. Right still: the tail has come down, the bonnet stands up before the windscreen, the container is bent in and pushed (scrape marks show it). Dust only behind the container, bits to both sides of the nose, no lamp post before it, the trooper stands clear.
The container no longer lands on the cab: it lands, and the truck drives into it. `test_raid_above` 27 of 27 alone. The whole raid set has not run yet. Stills: `films/round5/after/02a, 02b` beside `before`; 01b CRUSH is new too (wider line). Next: 04 SPILL.

## 2026-12-31, 19:35: MUTINY and CRUSH built (WIP)

Stills at the same places as `before/`: `films/round5/after/09a 09b` (MUTINY), `01a 01b` (CRUSH).
- **MUTINY**: the camera now stands to the side, so shooter, shot and commander are next to each other. The commander holds up a shield of light; the shot cracks it (left), it bursts, and the next shot throws the commander back (right). The road glows less than the hit.
- **CRUSH**: the container strikes with its low end, stands steep on the trooper (left), then falls over both (right). Star and trooper's sign stay lit and clear; no dust before them. A dent can no longer cut into a sign.
- "Same camera": raid, frame and moment are the same, but both cameras stand elsewhere, as the grey stills had them.

Hooks: figures (pins that move, `hit`), boxes, part (`all_of` follows who is thrown back), body shader.
Tests run singly: voice 33/33, above 26/26, blows 4/4. **The whole raid set has not run yet**, so this hash is not finished. 01b was filmed before the loop was made a little wider on the left.

Next: ROADBLOCK FOR GOOD, SPILL, MARKET DAY, BLIND PANIC, and WIPEOUT last, on hold's new foam (hold has promised `carve`).

## 2026-12-31, 18:20: four grey stills staged anew

`films/round5/grey2/`: `03a 03b 04a 04b 05a 05b 07a 07b`, file names say nothing.
- **03**: the trench is as deep as a wheel, with a cut edge, the road and its lane marks bare in it, the front wheel in the foam at its end.
- **04**: the wheel is in the post in a; in b the bike lies against the counter under the awning's fallen corner. Black line and long plate are out.
- **05**: two machines only. Both torches cross and pass each other, the street lamp hangs dead from its wire, the shot ends on the victim.
- **07**: two carts with awning, wares, wheels; the cable goes round the leg and is taut from cart to leg, nothing before the leg.

**The consequence helper is pushed, WIP** (`60c9ea051` and before): dent on the hull, one plate, sparks in a narrow fan, the body goes back and leans; the symbol is never touched. Own tests pass; the whole raid set has not run on it yet. answer knows how to call it. I asked hold for a strip without foam; no answer yet.

Building now: 06 MUTINY, 01 CRUSH, 02 ROADBLOCK, in this order.

## 2026-12-31, 17:30: grey stills of all seven, for the critics

`films/round5/grey/`, 1280x720, `NNa` left (just before the name), `NNb` right (with it). Real machines, real camera angle, no city, no effect. Red = the symbol, always on. Made by `tools/raid_board_lab/raid_grey.tscn`, so every place in them can be moved in a minute.

What each should show without a word:
1. **CRUSH** (01): the container comes down steeply tilted, its low corner is on the trooper already; then it lies on both, star and one arm free.
2. **ROADBLOCK FOR GOOD** (02): nose in, rear wheels off the road, bonnet folded; then down, bits out to both sides, scrapes where the container stood.
3. **WIPEOUT** (03): a trench across the picture, the bike large at its near end, a wave of foam before it; then the wave is down and the front wheel is bent.
4. **SPILL** (04): the bike takes the open end of the stall, the pale post snaps; then the awning hangs behind it and the stall leans the way of the blow.
5. **BLIND PANIC** (05): one fires into its comrade's side while both torches point elsewhere, a second fires at nothing; our sign stands behind it all.
6. **MUTINY** (06): the shield in the line of fire, first piece out; then it is in pieces and the commander rears back.
7. **MARKET DAY** (07): three carts, one hit on the leg, three anchored cables; then down on that side. The gap is towards us.

Doubts of my own: in 05 the machine that is hit shows us its front (their backs carry no symbol from this side), so the hit comes from the side, not from behind. In 02 the bent container is not shown yet.

I go on with the consequence helper; the pictures follow these stills once your critics have read them.

## 2026-12-31, 16:50: your four decisions: finished

**Finished hash: `5b37e62ac`** on `claude/helper-raid-clock`. Batch 28 (`446b3f84e`) and cityraid's `37d40fc22` are merged in, conflicts settled.

1. **BACKFIRE_LATER** leaves 1.4 s after its name, and the truck breaks up a little earlier so that this is still seen. answer knows and leaves those lines alone.
2. **The walk.** 0.55 s for the first two steps after START and whenever a trap that is ready, or the site, lies two streets or fewer ahead of anybody; 0.32 s for the rest. A trap they have already passed does not count.
3. **The cutter** is a bolt cutter now: spread yellow grips, dark hinge, big pale jaws, held before the body.
4. **`bitten`** draws no more empty slivers. A test caught the same error in the trap sticker as it begins to curl; mended too. Also mended: a script error in `raid_board_figures.gd` (`slams`), found by the meter.

Also: the parked car behind the bike in SPILL is gone.

**The table once more** (seconds of waiting):

| Raid | Before all this | `63278eb5b` | Now |
|---|---|---|---|
| easy | 40.6 | 34.7 | 34.5 |
| middle | 71.0 | 60.7 | 58.9 |
| late | 57.1 | 47.3 | 46.3 |

**The faster walk brings little: 0.2 to 1.8 s a raid.** Only about a third of the steps are plain by that rule, and each of those saves 0.12 s (0.52 to 0.40 with the button). One street instead of two would save less than another second. I kept your two.

**Checks.** All raid tests on `2cfba861e`: every one passed but `test_raid_from_city` (the sticker polygon), which passes since the fix. After the fix I ran only that one, clock, hold, by_hand and b_fought: all pass. The whole raid set has **not** been run again on `5b37e62ac`. One of the two test processes also ended with an error for leaked resources, though all its 386 tests passed; clock, hold and b_fought alone do not leak, I have not found which script does. No full suite.

**Hooks, own commits:** figures (`b9cda3dcd`), beads (`c83fe386f`), glyphs, manifest (a line for a deleted test, my own merge slip, is out again).

**Films:** `films/round4/round_middle_walk.mp4` (the opening of the middle raid and its first steps with both paces), `busy_hands_first.mp4`, `spill_first.mp4`, `backfire_later.mp4`.

**Next:** the critic's notes are read and I build so: first grey stills of all seven with a clear view of the contact, then the helper (one large plate, three at most; the symbol always on and lit), then WIPEOUT.

## 2026-12-31, 16:30: boards for the critics (plans, nothing built yet)

One line per moment. "Left" is the still just before the name, "right" the one with the name. Rough stills are the present pictures in `films/round5/before/` (`63278eb5b`, untouched from now on); every "after" will be filmed at the same place, 1280x720, no caption.

**1. Consequence, shared by all.** One blow has a place, a direction and a force. At the touch, in this order:
1. The struck side is pushed in: a dark dent with a bright bent rim. It stays as long as the picture does.
2. One to three plates of its own armour tear off at that spot, fly in the direction of the blow, bounce once, and lie on the road.
3. Bits of whatever hit it go the same way, in a narrow fan, not in a ring.
4. The body goes back along the blow, then leans; it does not stand as before.

It stays alive by the rules: no missing limbs. The thing that struck shows it too: the stall's post is broken, the container has a buckled edge.

**2. WIPEOUT** (`03a`, `03b`)
- Touch: the front wheel loses its grip in the foam, the bike is on its side at once.
- Slide: it ploughs a trench through the foam as wide as itself, about four bikes long, walls of foam to both sides, wet black road in the bottom.
- Left: still sliding; at its front a bow wave of foam and sparks under the frame; trench behind it, whole length in the picture.
- Right: it lies at the end of the trench, front wheel bent, one plate beside it, the wave falling. Loop round bike and trench end.
- Out of the picture: the troopers, the parked car.

**3. SPILL** (`04a`, `04b`)
- Road: one glossy smear across the street before the stall, neon in it in long streaks; not many small ovals.
- Slide: one skid cuts through the smear as a dull dark line, splashes to both sides.
- Left: the bike strikes the stall with its wheels: the near post snaps, the awning drops on that side, crates tip away from the blow, wet spray on both.
- Right: the bike lies half under the hanging awning, the stall leans the way the blow went. Loop round both.
- Out: the car behind the bike.

**4. CRUSH** (`01a`, `01b`)
- Left: the container touches: its lower edge is on the commander's shell and the trooper's back, both bent down under it, knees out to the sides.
- Right: it lies ON them, tilted on the shell; legs stick out under the long edge, one plate has burst off forward, the edge of the container is buckled over the shell.
- The foam steps back from the spot, so that the ground under them can be seen.

**5. ROADBLOCK FOR GOOD** (`02a`, `02b`)
- Left: the nose runs into the container: bonnet folds up, windscreen goes white, rear wheels come off the road, the container shifts a hand's width.
- Right: the rear is down again, the bonnet stays folded, steam, both headlamps out, bits lie on the far side of the container. Out: the lamp post and the trooper beside it.

**6. MUTINY** (`09a`, `09b`)
- Left: the burst hits the shield, cracks run from the hit, the first piece breaks out.
- Right: the shield is in pieces that fly away from the shooter, the commander is pushed back a step on scraping feet with a dent in the shell.

**7. MARKET DAY** (`11a`, `11b`)
- Left: carts come in from three sides, tilted by their own speed, the first is against the leg, the light cables pull taut across the body.
- Right: dragged down on one knee by the cables, carts on their sides against it, goods in the direction they came from. Fewer lanterns, warm light only from below: a trap, not a feast.

**8. BLIND PANIC** (`08a`, `08b`; your D, if I read the letters right)
- Camera turned so that shooter, line of fire and victim lie across the picture.
- Left: the muzzle flash on one side, tracers all the way, the victim turning to the wrong side.
- Right: it is hit from behind, plate off, stumbles forward. Our sign stands behind the line, not over it.

**Loop, all.** Never in the left still. Thinner than now (about two thirds), tight round trap and victim together, drawn behind flying bits.

**Who touches what, my proposal:** I: the consequence helper, `raid_board_spill.gd`, `raid_board_laydown.gd`, the WIPE / CRUSH / BLOCK parts in `raid_board_blast.gd`, `raid_board_boxes.gd`. hold: foam and sparks. answer: BUSY HANDS, STAMPEDE, the lightning. Not settled: `raid_board_market.gd` (MARKET DAY was answer's), and MUTINY and BLIND PANIC. I take them unless you say otherwise. For the trench I need one thing of hold's foam: a strip on the road where it does not stand.

**Order:** helper, WIPEOUT, SPILL. I start with the helper now and build the pictures after your critics have read this.

**Since the last hash:** your four decisions are built and pushed as `2cfba861e`, **WIP until the raid tests are through** (one failure is being looked at).

## 2026-12-31, 15:00: the film of all twelve and the 24 stills are pushed

`films/round4/` on this branch, filmed on `63278eb5b`. Your four decisions (BACKFIRE_LATER, the walk, the cutter, `bitten`) are being done now; the next entry has their hash.

## 2026-12-31: cause before name in my five combos, and the raid's tempo: finished

**Finished hash: `63278eb5b`** on `claude/helper-raid-clock`. The hub `64addcd7c` (batch 27) and answer's `cff2440a0` are merged in. It replaces the WIP `51fa02620`.

**Joining to batch 28:** one conflict, `raid_board_look_data.gd`, `heed_reach` / `heed_least`. Take the hub's 170 and 0.26; that side is not mine.

I read your messages of 09:00 to 13:13 only at 13:36, sorry. MARKET DAY, STAMPEDE and BACKFIRE are answer's version, mine are dropped. From now on: a short report after each piece.

### Trap and victim in one picture before the name
- **SPILL.** One camera on the wet road, stall and bike in it from the start. The bike slides up to the stall and stops against it. Long broken neon reflections in the wet.
- **BUSY HANDS.** The scout stands at an open box, cutter in hand. The current runs along a cable you can see and jumps from that box into it. No lightning out of the traffic light. The hacked trooper holds a cutter too.
- **CRUSH, ROADBLOCK FOR GOOD.** The container hangs on hook and cables for half a second, its shadow on them, then falls. In CRUSH the commander lies under it too and no longer vanishes. The dead truck's square goes out in steps and stays out.
- **WIPEOUT.** No ribbons. The bike flies less and slides more, and leaves a black track on the foam.

### Tempo
Meter: `tools/raid_board_lab/raid_tempo.tscn` plays whole recorded raids and presses as soon as STEP is back. Seconds of waiting per round (your three: easy = `first`, middle, late):

| Raid | Until the first press | Round 1 | Round 2 | Round 3 to the report | In all |
|---|---|---|---|---|---|
| easy | 5.1 | 11.7 → 8.5 | 16.0 → 13.4 | 7.9 → 7.6 | 40.6 → 34.7 |
| middle | 3.0 | 9.3 → 6.3 | 17.6 → 15.1 | 41.1 → 36.3 | 71.0 → 60.7 |
| late | 1.3 | 16.3 → 14.4 | 12.2 → 8.4 | 27.2 → 23.2 | 57.1 → 47.3 |

A press while they walk, or once a name has been read, goes on sooner than this. The table counts only waiting for the button.

What was cut:
- STEP is back 0.05 s after a step, not 0.2 (90 steps in the three raids).
- A trap with nobody near it stays on the map: answer's rule, mine was weaker and is dropped.
- A container without a name: the camera leaves 1.6 s after the trap goes off (4.2 → 2.6 s in all).
- The end of a round: 1.8 → 1.25 s, the last one 1.2 → 0.95. Same order of things.
- CRUSH, WIPEOUT and BUSY HANDS, later length: they now leave about 1.4 s after the name begins to land, like the others (before: 1.8 to 1.9). WIPEOUT and BUSY HANDS break up a little earlier, so that this is still in the picture. A test holds that.

Left as it is: the opening, the report, the first length of every combo.

### NEXT under the report
It faded out and could not be clicked. I found and fixed it, and so did cityraid in batch 27, with the same line. Theirs is in; I added a test.

### Checks
Import clean. All raid tests on the merged tree: 709, 0 failing, 1 pending. The settings leak is gone. No full suite.

### For you to decide
1. BACKFIRE_LATER (answer's) still leaves 1.9 s after the name. By your 1.2 s rule it could be half a second shorter. I left it alone.
2. The plain walk (0.55 s a step) is now the largest part of the waiting. Shorter would mean faster walking on the map, which is a matter of feel, so I did not touch it.
3. The cutter in the hacked trooper's hand is small.
4. `raid_board_beads.gd:488` (`bitten`) prints "Invalid polygon data" now and then in the middle raid. It was there before; not mine, not touched.

**Hooks, own commits:** boxes, hook and wreck (`f7d6485f5`); view, NEXT (`cfbdfa8a1`); event, clock, shared and `go_back` (`8957a5cea`).

**Films, all on `63278eb5b`:** `films/round4/twelve_first.mp4` (all twelve in order, 1280), 24 numbered stills beside it (`NNa_cause_*` just before the name, `NNb_name_*` with name and loop), and `sheet_crush_wipeout_spill_busy.jpg`.

**Seen in the stills, not mine:** in `06b_name_stampede` the pack has already run out of the loop; the loop holds mostly dust and light. For answer.

## 2026-12-31: WIPEOUT and BUSY HANDS polished: finished, for the next critics' round

**Finished hash: `f419a48d`** on `claude/helper-raid-clock`. It has your hub batch 24 (`bbf5a785`) merged in, without conflicts, and all six of my combos. It replaces `bf0e7715` (next entry down).

Your messages of 05:06 to 07:18 reached me only after that report, so these two come last instead of first. Sorry for the wait.

- **WIPEOUT.** The foam pushes the trooper aside while the bike is in the air (`WIPE_ROOM`), so the wreck's whole outline stands clear of him, both wheels to us. The loop is where it was.
- **BUSY HANDS.** The hacked trooper stays bent over his trap, gun hand down, until the scout goes to pieces; then he walks on. At the name the camera stands a little further off (165 instead of 125 wide), so he is whole in the picture. The price: the scout is about a quarter smaller. Another turned-back trooper walks past below the loop.
- **STEP:** left to walls, as you say. My tree has batch 23's version.
- **"Your own fire goes":** I have none. BACKFIRE draws with the shared `raid_flame.gdshader`, as batch 23 has it.
- **Tidied:** `blast.tres` held `WIPE_LIES` twice since `75222724` (1.55 and 1.2). The second is gone; the times in the film are the same.

**Checks on the merged tree:** import clean, parse check clean. All raid tests: 668 tests, 0 failing, 1 pending; two are new. **The runner still ends red:** "SETTINGS LEAK test_raid_at_hand.gd: by_mouse". That test leaves `Settings.by_mouse` changed. The file is the hub's, unchanged by me, so I left it. No wide run, for want of memory here.

Films: `films/round3/wipeout_busy_2_first`, `wipeout_busy_2_later`. The stills `wipeout_1..3` and `busy_1..3` are new. In `six_first` and `six_later` these two are still the older version.

## 2026-12-31, 08:00: my six combos by the critics' rule: finished

**Finished hash: `bf0e7715`** on `claude/helper-raid-clock`. It has your hub `6e97064a` (batch 23) merged in. It replaces `d4ffa6dc` and the WIP `75222724`.

In all six the name lands on the victim while it can still be known. In the five where it is destroyed, the digits come after the name has been read.

- **CRUSH.** One trooper sticks out from under the container on his back, chest and red symbol out, of another the legs. The lamps flicker. 1.75 s after the blow all go to digits.
- **ROADBLOCK FOR GOOD.** The container lies a little further forward, so the pressed cab is seen before it. Sparks at the blow and four times after it, fewer each time. The red square and the headlights go on and off, then die at 1.9 s. The loop goes round truck and container, though its line cuts the container's near end. The camera leaves 1.7 s (first) and 1.4 s (later) after the name begins to land.
- **SPILL.** The wet road is a dark sheet with streaks of lamp light, seen before the bike gets there. More sparks. The bike always falls with its saddle to the camera, so it lies flat; the other way round it looked as if it stood. It is held, not destroyed, so there are no digits.
- **BACKFIRE.** The truck rolls onto its side after it lands, its square to the camera, and burns. Loop round it, then digits. The second truck it hit goes with it.
- **WIPEOUT, BUSY HANDS.** As in the WIP entry below. The new hollow red is in: in BUSY HANDS the turned-back troopers have dark chests with a red line.
- **A hit is a light** in all six.

**To look at**
1. BUSY HANDS: without violet the hacked trooper looks like the other turned-back ones. Only his pose, gun down on the trap, says he did it.
2. SPILL, later: the camera leaves 1.0 s after the name begins to land. You asked for 1.2 s only for ROADBLOCK FOR GOOD, so I left it.
3. CRUSH: the legs of the second trooper are hard to tell from the rubble in a small picture. The first one carries it.

**STEP: my question is answered.** Batch 23 hides it in close looks; I took your version whole and dropped mine.

**Hooks, own commits**
- "raid light: ...": `stage.strike(at, reach, tone, seconds)`; stage, figures, four shaders.
- "raid figures: ...": `figures.pins` and `pressed_for` (who is crushed can stay in sight), `wreck.dying(seconds)`; figures, boxes, wreck.

**Conflicts I settled:** batch 21: DECISIONS.md, both sides kept. Batch 23: `raid_board_view.gd` and `test_raid_board_view.gd` yours; `raid_board_stage.gd` both; `raid_body.gdshader` your line and my light.

**Checks on the merged tree:** import clean, parse check clean. All raid tests (60 scripts): 644 tests, 0 failing, 1 pending. Four tests are new. The BACKFIRE test that wanted the trucks gone at the landing now wants them there at the name and gone after it.

**Not done**
- No wide run on this tree. I started one before batch 23: four processes ran out of memory here (one alone held 5.5 GB), so I stopped it. Until then it showed one failing check, "A-217: no SIMULATE art left"; I did not look into it, and none of my changes touch that art.
- No film of all twelve: six are with firstnight. It is best made once both are joined.

Files, all in `films/round3/`: films `six_first`, `six_later`; sheet `sheet_first.jpg` (it stops at the name of BUSY HANDS, the film does not); three stills each: `crush_*`, `roadblock_*`, `spill_*`, `backfire_*`, `wipeout_*`, `busy_*`. `six_later` and WIPEOUT stills 1 and 3 are from before batch 23.

## 2026-12-31: WIPEOUT and BUSY HANDS by the critics' rule: stills to look at (WIP `75222724`, do not join yet)

- **WIPEOUT.** The bike hangs three pictures in the air, comes down at the trooper's feet and lies **on** the foam, both red wheels to us. The name and the loop land on it. After 1.55 s it goes to digits from tail to front.
- **BUSY HANDS.** The hacked trooper has his gun down on the trap that goes off. The scout stands stiff in the arc, and the name lands there. Digits after 1.75 s. No sticker in the loop; the trap we keep is seen again as the camera leaves.
- **A hit is a light** (new, own commit): `stage.strike(at, reach, tone, seconds)` colours street, walls and bodies in three hard steps and is gone in 0.45 s. Foam does not take it.
- **STEP in the close pictures:** it is there on purpose, by a line in DECISIONS.md: "STEP is there again as soon as an event has told its name" (`RaidBoardView.told`). You write that an earlier ruling hides it. **Question:** which of the two holds? I leave it as it is until you say.

Stills: `films/round3/wipeout_1..3`, `busy_1..3`; film `round3/wipeout_busy_first`. test_raid_blast.gd 21/21; no wide run yet. BACKFIRE, CRUSH, SPILL, ROADBLOCK FOR GOOD come next.

## 2026-12-31, 05:10: FOR FIRSTNIGHT and the orchestrator: who has which files

**firstnight: please merge `d4ffa6dc` before you go on.** You started from `3675084d`; after it I changed files you take: `raid_board_voice.gd` (`turns`, `across`, `loop_round`), `voice.tres` (both STAMPEDE lists have `"stand"`; `RUN_SEEN`, `JAM_SEEN`, `RUN_LOOP`), `test_raid_voice.gd`; and shared ones: `raid_board_stage.gd`, `raid_board_view.gd`, `raid_board_cues.gd`, `raid_board_part.gd` (the camera's `stand`), `raid_car.gdshader`. All of it is pushed. From now on I leave alone the files you named.

I take WIPEOUT and BUSY HANDS first, then BACKFIRE, CRUSH, SPILL and ROADBLOCK FOR GOOD, by the critics' new rule (the name lands on the victim while it can still be known, the digits come after). Of the orchestrator's list of 04:20 I read it so that MUTINY, BOOMERANG, BLIND PANIC and MARKET DAY went to firstnight, and ROADBLOCK FOR GOOD and the STEP ghost stay with me.

## 2026-12-31, fifth: STAMPEDE from the side, tail lights, the one fire

**Finished hash: `d4ffa6dc`** on `claude/helper-raid-clock`. It has your hub `45702a2c` (batch 20) **and hold's fire `47460c02` merged in**. It replaces `3675084d`. Your two messages reached me late, so the state you asked for at 03:55 is this entry and the one below.

1. **STAMPEDE, camera.** It turns by 34 degrees and stands 14 lower. The crowd now runs across the picture along a street of neon fronts, with the jam and the crossing behind. The near roof is cut off by the picture's edge. The camera turns to whichever side makes them run more across, so it should hold for streets that run another way; I have a film of one street only.
2. **STAMPEDE, loop.** It holds the first cars of the jam, the dust and the crowd. The front runner stands on the line, as an oval cuts its corners.
3. **Tail lights.** Red and lit, brighter while a car brakes and as long as it stands. This is in every JAM. In STAMPEDE most cars turn their fronts to us, so little of it is seen there.
4. **The one fire.** My flames were always drawn with `raid_flame.gdshader`, so BACKFIRE has hold's fire now. With it they stood too low at the blast, so: 3.6 high instead of 2.2, 0.85 s instead of 0.5, 20 flames instead of 15 (`FLIP_*` in blast.tres). Please look at `still_backfire_peak` once more.
5. **Twelve combos in one run:** done, see the entry below. That film and table are from before this fire and this camera.

Films: `round2/stampede_first_8`, `round2/stampede_later_8`, `package7/backfire_first_8_old_new`, `package7/backfire_later_8`; stills `round2/still_stampede_*`, `still_backfire_*`.

**Hooks, own commits**
- "raid camera: ...": a look in a cue list may say `"stand": Vector2(turned by, lower by)` in degrees; `RaidBoardPart.turns()` says to which side. Without it nothing changes. Stage, view, cues, part.
- "raid traffic: ...": `raid_car.gdshader`.

**Conflicts between batch 20 and `47460c02`, as I settled them:** `raid_body.gdshader` (hold's orange rim, your line with `rb_dark`); `DECISIONS.md` (both entries kept).

**Checks on the merged tree:** parse check and import clean. Wide run: 2039 tests, **2 failing**, 67 pending. Both fail alone too, and both are about files that came with the hub, not mine; I left them:
- `test_no_bare_id_sort.gd`: `took.sort()` in `tools/transition_lab/world_cost.gd`.
- `test_anim_r6_rules.gd`: the settings snapshot does not hold `Settings.by_mouse`.

The log also has two "freed while a signal is being emitted" errors, in the test of a run that shows its last pose at once; not looked into. test_raid_voice.gd 27/27 (three new).

**Questions:** none.

## 2026-12-31, fourth: all twelve named combos in one run

**Finished hash: `3675084d`** on `claude/helper-raid-clock` (your hub of this evening, after batch 18, merged). It replaces `3eb1cceb`. **Do not take `639a2860`**: its WIPEOUT loop is in the wrong place.

Film of the run: `films/round2/twelve_combos_first.mp4`; one still each, 0.8 s after the name: `films/round2/twelve_combos_names.jpg`. New lab scene: `tools/raid_board_lab/raid_combos_film.tscn` (`--mode=first|later`, `--only=CRUSH,SPILL`); it plays them and prints the table.

Seconds from the press. *read* = from the name until the camera leaves; *wide* = metres of city across the picture at the name.

| Combo | hit | name | leaves | read, first | read, later | wide |
|---|---|---|---|---|---|---|
| CRUSH | 0.57 | 2.03 | 4.10 | 2.07 | 1.46 | 76 |
| ROADBLOCK FOR GOOD | 0.37 | 1.93 | 3.23 | 1.30 | **0.80** | 85 |
| WIPEOUT | 0.83 | 2.67 | 4.10 | 1.43 (was 0.93) | 1.03 (was 0.70) | 121 |
| SPILL | 0.03 | 2.00 | 3.47 | 1.47 (was 1.30) | 1.07 (was 0.90) | 76 |
| BACKFIRE | 0.83 | 2.33 | 4.03 | 1.70 | 1.16 | 133 |
| STAMPEDE | 1.07 | 2.33 | 4.30 | 1.97 | 1.46 | 176 |
| BOOMERANG | 0.57 | 2.63 | 4.80 | 2.17 | 1.37 | 140 |
| BLIND PANIC | 0.90 | 2.47 | 4.63 | 2.16 | 1.36 | 150 |
| MUTINY | 1.00 | 2.87 | 6.07 | **3.20** | **2.40** | 127 |
| BUSY HANDS | 0.67 | 2.13 | 3.73 | 1.60 | 1.00 | 82 |
| MARKET DAY | 0.60 | 2.93 | 4.73 | 1.80 | see below | 215 |
| FLASHOVER | 0.60 | **3.90** | 5.97 | 2.07 | 1.56 | 163 |

**The same in all:** the loop starts 0.23 s after the name; the name lies above its loop; camera in 0.3 to 0.55, out 0.2 to 0.3; the picture is still while the name is read, but for a slow pull back in STAMPEDE and MARKET DAY.

**Mended, in my files**
- WIPEOUT: name sooner, and time to read it. The loop went round the empty street and through a trooper who survives; now it is round what is left of the bike. The digits stay as long as the name. The bike slides less far (0.8 of its height, was 1.3), so it stops short of that trooper.
- WIPEOUT: with few pictures a second (seen at 12) the bike came apart in the air, one or two pictures before it was down. Now it comes apart on the road; looked at in films at 12, 30 and 60, with a test.
- SPILL: name 0.15 s sooner.

**For the owners of the rest** (nothing touched)
1. ROADBLOCK FOR GOOD (package 6): shortest to read, 0.8 s later on. It says "out" about a second after the camera has left; all others say it when it leaves or before. The loop cuts through the truck.
2. MUTINY (package 5): longest, 6 s, and 2.4 s to read even later on. The loop is round the commander alone; those who turn on it are outside.
3. BOOMERANG (package 5): the large foam sticker lies over the lower part of the loop.
4. BLIND PANIC (package 5): the only one with two loops; the name stands over the right one only.
5. FLASHOVER: the name comes 3.3 s after the hit, the others take 1.2 to 2.3. It is the grand one, so perhaps meant.
6. MARKET DAY (package 6), later: the camera never comes all the way down (283 m wide at the name). First time it does. Meant?

**Different on purpose, mine:** SPILL's board changes at the press (0.03), because the skid starts on the map; its first film has a fast swing from the wall to the bike. BUSY HANDS moves in on the scout just before the bolt.

**Checks on the merged tree:** parse check and import clean; the tests chosen by the difference to the hub: 66, 0 failing, PASSED; test_raid_voice.gd on its own 24/24. test_raid_blast.gd 20/20 before the last merge (three new) and again in the 66. No full suite run.

**Still open:** BACKFIRE waits for hold's fire; `RaidBoardFlames` in the hub is still mine. HIJACK: understood, no.

**Questions:** none that stop me.

## 2026-12-31, third: the critics' round (BACKFIRE, BUSY HANDS, STAMPEDE)

**Finished hash: `3eb1cceb`** on `claude/helper-raid-clock` (hub 10a6d450, batch 14, merged). Films: `films/package7` and `films/round2`; stills for a new blind reading: `films/round2/still_*.jpg`.

1. **BACKFIRE.** The still the critics saw (critics_O) is the old general scene, from before my part was joined: three trucks parked on the car, no flames. In the joined scene the flames stand high under and between the two trucks at the peak (`still_backfire_peak`). These are still my own flames. I take hold's fire when it is in the hub. Please note: my class is already called `RaidBoardFlames`, in `raid_board_flames.gd`; if hold's has the same name and file, that merge will conflict.
   **The white chequer** was no rendering fault but a rule in `raid_body.gdshader`: the blocks about to come off a machine were painted solid white. Mended for every machine that breaks up, CRUSH and WIPEOUT too: those blocks now carry a white 0 or 1 on dark, so the body turns into digits before the digits fly (`still_backfire_break_up`). I have looked at it in BACKFIRE and BUSY HANDS only, not in CRUSH or WIPEOUT.
2. **BUSY HANDS.** The bolt leaps off the road into the scout's body and runs down from there into the road; the scout is thrown up stiff, flashes and is covered in digits before it breaks. The sticker is drawn at 0.55 of its size during the event. 3.8 s first, 2.9 later, as before.
3. **STAMPEDE.** Before the order they face the jam and shove at it in waves. Then they turn and really run: bent forward, long strides, 69 m/s instead of 52. The camera no longer runs along with them, which had made the run look like standing still: it holds the jam and the crowd in one picture to the end. 4.3 s first, 3.25 later. No old film beside the new one.

**Hooks, own commit "raid units: ..."** (figures, poses, shader; please check): `runs` and `presses` in a part's `stands()`; `run` in RaidBoardPoses; `rb_digit` in raid_board.gdshaderinc. The voice part now answers `looks("maker")` for STAMPEDE.

**Checks on the merged tree:** parse check and import clean; wide run 247 tests, 0 failing, 3 pending, PASSED, no ERROR lines. test_raid_voice.gd 22/22 (two new: the jam and the run in one picture; the running stride), test_raid_blast.gd 17/17 before the merge and in the wide run. No full suite run.

**What I would still doubt in STAMPEDE:** the jam's cars are dark, so a stranger may not see at once that they are what shuts the way. Brighter tail lights would help, but the jam is hold's.

**Questions:** none. Next for me: hold's fire in BACKFIRE when it is there, or your notes.

## 2026-12-31, second: your two notes on package 7 are done

**Finished hash: `5ea697c3`** on `claude/helper-raid-clock` (hub ad1831c2 merged, which has no batch 12 yet, so the three parts are not in the view's list there; I filmed them with `--parts`).

1. **BACKFIRE:** the pencil's loop lies round the burning wreck and the place where the trucks broke up; the name stands above it. The roadblock stands free at the edge. Same length: 4.1 s first, 3.25 later. Films: `backfire_first_8_old_new`, `backfire_later_8`.
2. **BUSY HANDS:** the scout stands in the middle of the trap. The JAM sticker there is drawn at 0.7 of its size while the event is on, and at full size again after it. The scout is held stiff in the arc for 0.36 s (before: 0.14), so it is seen before the digits. 3.8 s first, 2.9 later (0.2 longer each). With the way back, later is 3.5 s, 0.2 over the board. Films: `busy_hands_first_5_old_new`, `busy_hands_later_5`.

The films "again" and "map" are the earlier ones: neither change is made on the map. "Old" in the old/new films is still the state before package 7.

**Checks on the merged tree:** parse check and import clean; wide run 322 tests, 0 failing, 3 pending, PASSED, no ERROR lines (the leak at exit is gone with your batch). test_raid_blast.gd 17/17; two of its checks follow the new behaviour: the loop holds the place where the trucks broke up (before: the roadblock), and the healed sticker is the small one until the event ends. No full suite run.

**Question: which combo is next?** I built none, because none is left in the list. The rules have 12 named combos (`name_order`). Ten have a scene: MUTINY, BLIND PANIC, CRUSH, BACKFIRE, FLASHOVER, SPILL, WIPEOUT, STAMPEDE, BOOMERANG, BUSY HANDS. The other two are MARKET DAY (walls) and ROADBLOCK FOR GOOD (hold). All other combos work silently by the rules, and by your ruling only named ones dive.
- My proposal: **HIJACK** (FALSE ORDERS on a truck stuck in foam: it drives back, rams its own people and parks as our roadblock). It is the strongest story among the silent ones. It would need your ruling that it gets a name, and a recording: no fixture has one.
- Or take me for FLASHOVER's next round (7.3 of 10 in CURRENT.md), or anything else.
I wait for your answer.

## 2026-12-31: raid package 7 finished

**Finished hash: `5c1728a4`** on `claude/helper-raid-clock` (hub 45d1446d merged). Films: `films/package7`.
Parts to join: RaidBoardBusy, RaidBoardBackfire, RaidBoardSpill.

Seconds of the event, first / later / again / map; the camera's way back (about 0.55 s) comes on top.

| Event | Fixture, step | Seconds |
|---|---|---|
| WIPEOUT | first, 32 -> 33 | 3.8 / 3.5 / again and map not measured anew |
| WIPEOUT, two bikes | wipeout, 7 -> 8 | 3.4 first |
| BUSY HANDS | busy, 4 -> 5 | 3.6 / 2.7 / 1.25 / 0.63 |
| BACKFIRE | backfire, 7 -> 8 | 4.1 / 3.25 / 1.25 / 0.63 |
| SPILL | spill, 7 -> 8 | 3.5 / 2.6 / 1.25 / 0.63 |

`busy_hands_again_5` and `busy_hands_map_5` are from before the scout's last change of place, which shows only up close.

**Hooks (commit 9d7edeed), to check:** `RaidBoardPart.met(unit)`, used in `marks.since()`; `view._go_close` keeps a name that is still to come when the event is already on the board.

**Checks:** parse check and import clean; test_raid_blast.gd 17/17. Wide run: 321 tests, 0 failing, 3 pending, but FAILED by "1 resources still in use at exit" in shard 3. With raid_board_blast.gd of 023fe33a (batch 11), test_raid_blast.gd ends without that error; the wide run was not repeated with it. No full suite run.

**Different from the boards:** BACKFIRE: the second truck waits behind the car and breaks as the first lands on it; others stand farther up the street; no smoke column, scorch or landing dust. SPILL: the troopers behind are outside the picture; no red brake flash.

**Questions:** none. Waiting for the notes on the films.
