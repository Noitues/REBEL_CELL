# Points a to f, on top of the seven

**Ready for 35. Tip: `2265d38c5`**, with hub 34 (`79815c8e0`), the evening by hand and the seven points in it.

| Point | Now | Pair (`films/start/list35/`) |
|---|---|---|
| a OVERVIEW | White verbs (the ways out: OVERVIEW, LEAVE, SKIP, BACK) never shine now, not even in passing. Pink and yellow ones still do, now and then | `a_overview` |
| b Photo over a name | Where a deeper site has its name beside our sign, the photo hangs on the other side | `b_photo_and_name` (city lab) |
| c Second press | In a campaign's first street the chosen room's sticker carries the sign of a choice, beating, until a room was gone into. No words | `c_second_press` |
| d Somebody new | $0 in red, like every price | `d_somebody_new` (price set to 0 by hand) |
| e PATCH at full health | No "+0": the heart is pale, and the clerk's paper gives no number either | `e_patch` |
| f "$0 +$34" | left as it is | |

In `d` the page is the one without the two job prints; with them $0 stands under TAKE, where the price always was. That page is not pictured.

## Checks
Long selection against hub 34 on `929fe68cd`: 1233 tests, **1 failing**, 2 pending. Parse, smoke and content exit 0; lints 18, 0 failing.
The failing one (`test_pnc1_notebook_pages`) held the older rule "what is given has no price" on the stolen goods' page. Your point d replaces that rule, so I changed the test to the new one: whatever costs nothing there says $0, goods too. After that only the four scripts that touch the page (and the two always run) were run again, on the tip: 43 tests, 0 failing. The whole selection was not run a second time.

---

# The blind critic's seven points, on hub 34

First handed back as `cbb9aed11`, hub 34 (`79815c8e0`) merged in without a conflict. The evening by hand (below) is in it too.

Pairs, old = hub 33 (`4e4bc53d4`), same state and camera, 1920x1080, in `films/start/list35/<name>_before.png` and `_after.png`. The new side also contains hub 34.

| Point | Now | Pair |
|---|---|---|
| 1 A shine across a verb at rest (shop left alone) | Two faint lines of gloss lay across JACK IN, CONTINUE, SKIP, TAKE IT, KEEP NOTHING. On words the gloss only passes now. The strong rainbow in our pictures was mostly the passing sweep: it ran by the wall clock, so slow captures caught it nearly every time. It runs by the game's clock now | in `5_stash` (TAKE IT) |
| 2 Keep one thing | KEEP ONE is the only heading. Name and two short lines under each, under the pointed one alone while pointing. Long tip gone, red sign beside the icon, pencil ring behind the sticker | `2_keep_one`, `2_keep_one_pointed` |
| 3 Reward | The words stand under their sticker. The right corner peels, so the cost stays visible. Very long words take the whole page's width | `3_reward_words` |
| 4 City | The picked place's sign stands before +8, which beats once. START HERE ends with an arrow **on our house**: I took that as "the place", as END THERE ends at theirs | `4_plus8`, `4_start_here` |
| 5 Stash | The note lies beside the ring, STASH is whole on its flap | `5_stash` |
| 6 First raid upgrades | YOU CARRY and its empty places come with the first upgrade | `6_first_upgrades` |
| 7 First raid | The roadblock asks alone. Once one stands, the other cards ask, until one of them lies there. Going to START first ends it | `7_roadblock_first`, `7_then_the_traps` |

## My judgement of point 7
**Keep it.** With all three marked the signs say only "these can be used", which their colour says already. With one marked there is one thing to do first, and it is the one whose effect is seen at once (the red route bends). The price: whoever wants to begin with a trap gets no sign for it; the cards work all the same.
In `7_then_the_traps` the pointer still holds the next roadblock. In that picture the traps do **not** carry the sign yet. I mended that afterwards (`e9ea5984b`); it is tested, not pictured.

## New words, all proposals
KEEP ONE · "Holds everybody / 3 steps" (RUBBLE) · "Holds everybody / 2 steps a corner" (GRIDLOCK) · "Nobody walks / it backwards" (ONE WAY) · "Walls up / two streets" · "Two streets / start shut". The numbers come from the rules.

## Not perfect
- The peeling corner covers part of the picture of the sticker pointed at (the 2 of OVERDRIVE). Cost and name stay clear.
- The blue paint behind a reward still runs into the first words under it. AIM itself is not in my pictures: I saw the page with OVERDRIVE, BATTERY and SURGE:X.
- Point 1 has no test of its own.
- In the pairs of 3 the book lies a little higher: one more line is kept for the words.

## Checks
Long selection against hub 34, run on the tip itself: 1217 tests, 0 failing, 2 pending. Parse, smoke and content exit 0; lints 18, 0 failing.

`docs/CURRENT.md`: no row changes. Decisions are logged under "Seven points of somebody who never played".

---

# An evening on hub 33, played by hand

**Tip: `29158bab6`**, on hub `4e4bc53d4`. New campaign, first run, elite, shop, first raid, back in the city, then the second raid up to its first step. Most fights were won with a lab key and Heat was raised by hand, so this says nothing about how hard the game is.

Pairs, old = hub 33, same moves in both, in `films/start/evening33/<name>_before.png` and `_after.png`. 1920x1080 except `10_last_turn`.

## Mended

| What a newcomer met | Now | Pair |
|---|---|---|
| **A raid with two people and one post stops dead**: every card grey, no START, nothing says what it waits for. I stood there for a while myself | Who is free carries the two lime chevrons, as the cards do at START. No words | `5_crew_awaited` |
| **The upper half of ROADBLOCK and JAM took no press.** An empty bar of the game's frame lay over them | The whole card takes it | `7_jam_taken` |
| Raid cards could not be dragged, though cards in a fight and people in the city are | They can. Whoever clicks plays as before | by test only |
| **An elite's implant was thrown away by SKIP**, without a word, after I had chosen the card | The one implant is chosen from the start; a press takes it back | `3_elite_reward`, `4_elite_card` |
| A room's sticker vanished for good when the pointer had crossed it | It stays | `1_room_sticker` |
| SHOP and ELITE lay under PAUSE, HQ and CREW | The street's camera rises until they are clear, and only then | `2_shop_elite` |
| TARGET stood on a shut window | It leaves it where there is room close by | by test only |
| JAM's tip lay under PAUSE, its title hidden | Under the tabs | `6_jam_tip` |
| LAST TURN ran under Solace's paper ("AST TURN") when the camera was near | Under the burned end of the bar | `10_last_turn` (see below) |

## The tier 3 site without a hack
Nobody will expect one there. It names what its own kind brings: SILK MARKET says ROADBLOCK, "A free roadblock every round" (`9_tier3_no_hack`, unchanged). What was missing was the other side: **HACK itself explained nothing**. It now says "3 hacks open their HQ" until the first is ours (`8_tier3_hack`; my words, the number is the rules'). That line also keeps clear of HQ and MARKET now.

## Found, not mended
1. **A room needs two presses** and nothing says so since GO IN is gone: the first only lifts its sticker. That was decided, so I left it. It is the first thing a newcomer meets in the street.
2. "$0 +$34" in the street (banked, and still at risk) is understood only when BANKED comes.
3. In the city the small photo of whoever stands at a place covers the name of the deeper site there: IRON YARD reads "N YARD" (`found_name_under_photo.png`).
4. MOVE IN and BACK TO HQ explain themselves only under the pointer.
5. The crew on the page of stolen goods has no price, everything else there has one.
6. PATCH at full health is dimmed but still shows "+0".

Good as it is: the line under ELITE, the shop, what is too dear (grey), the red route going round a roadblock, the end of the raid. I closed the game once in the evening, in the city: no crash.

## About the pairs
- `10_last_turn_before` is the evening's own picture (1280x720, camera near). `_after` is another raid in the board's lab at the same size, camera further off: it shows the new place, not the same moment.
- `8` and `9`: the sites before them were given by a lab key.

## Checks
Long selection against `4e4bc53d4`, run on the tip itself: 1126 tests, 0 failing, 2 pending; parse, smoke and content exit 0; lints 18, 0 failing. The run before it had 26 failures, all from one fault of mine in TARGET (a window seen from very far got a negative size); that is mended and the whole selection was run again. The pairs were taken before that last mend.

No test of its own: the sticker that vanished, and the implant's note moved clear of its ring. Both were looked at in the pictures.

`docs/CURRENT.md`: no row changed. `docs/DECISIONS.md`: one entry, 1 January.

Files of others that I touched: raid (`raid_board_view`, `_card`, `_crew`, `_marks`, `_tip`), city (`city_campaign`, `city_view_signs`, `b_city_page`), rooms (`world_route_data`, `street_route_overlay`, `street_route.tres`, `b_reward_screen`), fight (`vinyl_sticker`), the frame (`b_game`, one line).

---

# Your list for the first hour, built on batch 32

**Tip: `a5c5605ad`** (hub `9cb1183fc` is merged into it). It is joined in batch 33. No question is open from me. Your answer about the three lines in the raid is followed: pictures only, no sentence.

Eleven pairs, 1920x1080, same moves in both (the two raid pairs come from the board's lab): `films/start/list/<name>_before.png` and `_after.png`. "Before" is plain hub 32. Most fights were won with a lab key and Heat was raised once by hand, so this says nothing about how hard the game is.

| # | Now | Pair |
|---|---|---|
| 1 | Checked on 32: the words of the card pointed at stand above REROLL | none, it is in 32 |
| 2 | The first choice offers only upgrades that one plain sentence explains (`first_words` in `raid_b_after.tres`), and says that sentence. Later choices as before | `2_first_upgrades` |
| 3 | EVIDENCE under the number at the bar | `3_6_raid` |
| 4 | One of the stolen goods never costs more than the cell has; when all are dearer, the cheapest goes for what there is | none: in both plays the run could pay. By test only |
| 5 | With one thing in the box, it is chosen and TAKE IT is on | `5_stash` |
| 6 | START is white and the cards that can be taken carry the ChoiceMark, until something is placed; START turns pink as soon as the pointer has been there | `3_6_raid` |
| 7 | The guided fight begins with 15, practice too | `7_12_guided_fight` |
| 8 | RUBBLE and GRIDLOCK carry one of theirs with a bead for every step they are held. **Not the roadblock's sticker, as you wrote**: by the rules rubble gives no roadblock, it holds everybody 3 steps (gridlock 2) | `8_keep` |
| 9 | A place that was never ours says in one line what it brings | `9_first_place` |
| 10 | STOLEN GOODS and FOR THIS RAID: grey, not struck | none: nothing was too dear. Not seen in a picture |
| 11 | ELITE: "Harder. More credits and an implant.", until one was fought | `11_13_elite` |
| 12 | The top needle's ×2 stands beside the needle; the words at a room move down below PAUSE, HQ, CREW | `7_12_guided_fight`, `11_13_elite` |
| 13 | TARGET keeps clear of lit signs and of the words at the rooms; the arrows from our house and the line PUT SOMEONE ON A PLACE keep clear of names | `13_first_places`, `11_13_elite` |
| 14 | No ring on the counter's box; SURGE X in plain words after the rule | `14_shop` |
| 15 | Done in 32 | none |
| 16 | PAUSE alone before the first operative is chosen | `16_first_operative` |
| 17 | DECK for SLAP STACK; NODE 1 ROUTER, SERVER RACK > BANK and the elite pool line are out | `17_reward` |
| new | The guide's note lifts and takes a press only while another line follows | test only, not looked at in the game |

2, 4 and 7 hold for campaigns that begin now. The save says so (`plainStart`); older saves are played on as they were.

## What is not done, and what I found
- **The game crashes when it is closed on the reward page after a fight** ("double free or corruption"). Plain hub 32 does it too, with and without pointing at a card, every time I tried from a saved campaign on that page. Seen in the lab that plays the joined game (`b_hour_lab`), not tried with QUIT. Found and mended by doors since (a static held the running campaign), in 33; I have not checked that.
- In the shop an implant that is too dear is still struck: that price is fight's.
- The shop's and an elite's **window** can still lie partly under PAUSE, HQ and CREW. Only their words keep clear; the camera would have to stand lower.
- All new words are proposals.

## Checks
Long selection against `9cb1183fc`: 1879 tests, 2 failing, 3 pending; parse, smoke and content exit 0; lints 18, 0 failing. Both failures were mine and are mended:
- the ×2 had moved on the kit's plate too; it moves only in a live wheel now
- `room_words.gd` was not on the sticker test's list. It draws a handwritten line now; its stickers are the kit's `VinylSticker`, so it went on the list `VIA_VINYL`

After that, those two and their neighbours: 48 tests, 0 failing. **The long selection was not run again on the tip.**

`docs/CURRENT.md`: two rows changed, "What a campaign gives" and "The guided first fight". `docs/DECISIONS.md`: one entry, 31 December. New test: `tests/unit/test_plain_start.gd`.

Files of others that I touched: city (`city_campaign`, `city_good`, `city_hint_line`, `city_view_signs`, `first_night`, `raid_pieces`), raid (`raid_board_view`, `_fuse`, `_card`, `_spoils`, `_pick`, `raid_upgrade_sticker`), rooms (`room_words`, `run_on_street`, `world_route_rig`, `world_route_view`, `street_route_overlay`, `b_offer_view`, `b_reward_screen`), fight (`fw_wheel_svg`, `fw_card_words`), panels (`world_panels`), world (`world_street_builder`), end (`raid_b_gains`, `raid_b_upgrades`).

---

# The first hour again: Ursa, on batch 30

**Tip: `0718d2ca7`**: `64ed33210` (your four points, for batch 32) and three things of mine mended after this hour. For batch 31 `1f6fe702f` stays as you have it.

Played from the title to the doctrine after the first raid, with the mouse only, on my tip `64ed33210` (batch 30 is in it). Most fights were won with a lab key and Heat was raised once by hand (8 to 25), so **this says nothing about how hard the game is**. I played the first raid by hand, with a roadblock and two JAMs, and it was lost.

- `films/start/second_hour.mp4`: the whole hour, four times as fast (3 min 17 s)
- `films/start/second_hour.jpg`: fourteen moments of it
- `films/start/second_hour/`: pairs of what I mended: `needle`, `defend` (1920x1080), `for_this_raid` (1280x720, the size of that lab)

## What works now
Health, credits and sums agree on every page. New campaign, TAKE ONE, GO IN, the price tags in the shop, MOVE IN with RUNS START HERE. On the raid board the red route goes round a roadblock at once: that needs no words.

## Mended by me
| Where | Before | Now |
|---|---|---|
| Guided fight, "Under a needle, a wedge acts twice" | The line went to the top needle; the next line, "Play AMP on it", meant the wedge under another one | To the needle over that wedge |
| Guided fight, lines about our wedges | They ran across the wheel and over TAKE | The note stands right of the wheel, the line goes to the nearest wedge that is meant |
| City, FOR THIS RAID | How many can be bought, and "not enough", lay under the signs HQ, MARKET, CREW: not readable | Right of the cards: ROADBLOCKS 0 OF 3, TRAPS 0 OF 2, NOT ENOUGH CREDITS |

FOR THIS RAID is in `scripts/ui/b/raid_pieces.gd`, on the city's page, not on the raid board; I tell city.

## What is left, the heaviest first
| # | Where | What a newcomer does not know | Proposal | Whose |
|---|---|---|---|---|
| 1 | After a fight | TAKE ONE shows three cards and never what they do, neither pointed at nor chosen. It is asked after every fight | The words of the card pointed at, in the empty lower half of the left page, as on the shop's paper | fight |
| 2 | Before the first raid | A raid upgrade has to be chosen before any raid was seen, in words like SPILL, STAMPEDE, GRIDLOCK, commander | The first choice comes after the first raid | end |
| 3 | Raid | What the bar with 55 is. It falls, the site is lost at 42, and the report says EVIDENCE FOUND 42. Both are right: it is the evidence not yet burnt. Pointing at it says nothing | The word EVIDENCE at the bar; pointed at: "It burns every step. What is left when they get in, they find." | raid |
| 4 | STOLEN GOODS | TAKE ONE, but the implant costs $28 and this run had brought $16: no choice | One of the goods for nothing, or a price a first run can pay | rooms |
| 5 | Stash | TAKE IT is grey with a lock until the only thing in the box is pressed, and that press shows nothing | With one thing in the box it can be taken at once | rooms |
| 6 | Raid, before START | Nothing says that crew and cards can be placed now | One line at START the first time | raid |
| 7 | First street | Health is 5 in the guided fight and 15 after it, without a word | The guided fight begins with 15, or its last line says so | me, if you want it |
| 8 | After a raid | KEEP RUBBLE or KEEP NOTHING: rubble is good for what? | The raid's own note when pointed at | end |
| 9 | City | RELAY as what a place gives; pointing at it says nothing | One line, as for MOVE IN | city |
| 10 | FOR THIS RAID | A price that is too high is struck through so that it cannot be read | Red instead of struck | city |
| 11 | Street | ELITE does not say what it brings more | One line at GO IN | rooms |
| 12 | Street, fight | GO IN, SHOP and the arrow legend lie partly under PAUSE, HQ, CREW; the top needle's x2 is behind the frame. The legend goes with fight's branch | Keep the top right corner free | rooms, fight |
| 13 | Street, city | The arrow TARGET lies over neon signs, Fog Harbor's arrow over its name | Beside them | rooms, city |
| 14 | Shop | The box on the counter gets a ring when pressed and nothing else happens; "SURGE X: +1 per energy": +1 what? | No ring; "+1 damage per energy", if that is the rule | rooms |
| 15 | City | The place that was just won is red, the colour of danger | Your colour rule for 31 covers it | city |
| 16 | First operative | HQ and CREW stand there before anybody was chosen, and go after the first press. Seen in two stills, cause not looked for | Not there before the choice | panels |
| 17 | Words | SLAP STACK, NODE 1 ROUTER, SERVER RACK > BANK, "Elite pool: a power sticker can appear", TO THE POSTS | Plain ones, or none | each their own |

1 to 3 are what I would do first: each comes in every first campaign, and each asks for a choice or shows a loss that cannot be understood.

## Checks on `0718d2ca7`
Parse exit 0; tests of what I touched: 77, 0 failing. The long selection against batch 30: 472 tests, 0 failing, 1 pending; parse, smoke, content exit 0; lints 18, 0 failing.
`docs/CURRENT.md`: no further row than those named below.

**The enemy's name below FIGHT** (my question 1) is decided, (a), and rooms builds it. No question is open from me; the table's proposals wait for you.

---

# After the blind critic: one pencil mark, one target (for batch 32)

**Tip: `64ed33210`.** For batch 31 `1f6fe702f` stays: its long selection is through, 450 tests, 0 failing, 1 pending; lints 18, 0 failing.

| Your point | Now |
|---|---|
| 1 New campaign | The line ends on the tower, at the bend that is ringed in the photo, with a short tick. The photo is taken from further away. The folder has a crease, worn edges and the ring of a cup. Flashes 15.2 % (limit 25 %) |
| 2 First line | One stroke: from the note over AMP to the one wedge that is meant |
| 3 New card | The mouse stands beside the card, clear of the needle's x2, and its stroke touches the card. It comes when the last line is reached |
| 4 RANGE in the hand | Note, line, NEXT and mouse are gone; SKIP GUIDE stays. Dark wedges have no outline and are less dark than those the card cannot go on |

Two things I decided:
- In a **forced** step note and line stay while AMP is held: there they say where it goes.
- "Take every wedge." ran across the count in the hub. By the same rule it now points at a wedge of theirs.

Pictures: the `after` files below are new, `before` is as it was; `films/start/guided/5_after.png` is the new card once the lines are read.
Tests of what I touched: 83, 0 failing; parse exit 0. 

# NEW CAMPAIGN is built; the guided fight; the small rest

Branch `claude/helper-firstnight` at 1f6fe702f, on batch 30 (3aed80c93).

Pairs: same state, same camera, 1920x1080, no captions. Each `before` was taken new, on the state this work began from (batch 29 with my last round).

| Folder in `films/start/` | What |
|---|---|
| `new_campaign/before.png`, `after.png` | a first campaign |
| `new_campaign/later.png` | when another campaign is saved: the seed on the tab |
| `new_campaign/start.mp4` | the file comes in, START, the file goes (9 s) |
| `guided/1_*.png` | first line: OURS and THEIRS |
| `guided/2_*.png` | a line with another one after it: NEXT |
| `guided/3_*.png` | the first card the guide never spoke of |
| `guided/4_*.png` | RANGE in the hand: where it changes nothing it is dark |

# NEW CAMPAIGN
Built as the plan had it, with your changes:
- The photo is another picture than the tower beside it: taken by the game's camera from under the Core, near its windows. It is baked (`tools/transition_lab/core_photo.tscn`, then `core_photo.py`), so it costs nothing in the game. If the Core's look changes, it has to be taken again.
- The red stroke is short and shaky, has no arrow head and ends in the air just past the paper.
- START stands there from the first frame. The empty folder comes first, then the photo is laid on it: in my first version the whole file slid in and was over the limit for flashes (33 %, 25 % are allowed); now it is at 14.9 %, which is the flight alone, the same as the old page. On START the stamp ACTIVE falls and the file goes down while the camera already leaves; no time is added.
- A first campaign has no seed. Later it is the number on the file's tab. **It can be read among CAMPAIGN SLOTS and in the end file, not on PAUSE**: my plan said PAUSE too, that was wrong.

# Guided fight
- **NEXT** instead of `>>`; a press anywhere on the note still goes on.
- **OURS / THEIRS** at the first line only.
- **The right button**: the mouse stands over the first new card until it was pressed there, or that card is gone. The cards in hand can be looked up now; before, a right press there opened nothing.
  **Take this together with fight's branch**: without it the page that opens still describes the old card game.
- **RANGE**: the game plays the turn once with the card and once without it and compares the boards. My first way (who is in reach) was wrong for some wedges; the test found it. It can still be put on a dark wedge.
- fight's words for the first arrow and the end of the legend are fight's; I did not touch either.

# The rest
The wares needed no TAKE any more, batch 30 has the price tag as the button; one sum in shop and event; a save that is refused says why on its slot's paper. **That one was broken in between**: a press on CONTINUE with a bad save would have left an empty title; an old test caught it, and it is mended before you got it. The order over the city is black where the board's is (your 32).

# NETWORK (from the round before, for world): what still needed the old map
Nothing a player needs. What it sends in this campaign, and where that is now:

| Move | Where |
|---|---|
| JACK IN, MOVE IN, BACK TO HQ, MARKET, DEFEND | city |
| Sending somebody to another place, bench and back, sale, second holster, talents | HQ, ROSTER and CREW |
| Doctrines, moving one, mending a cracked wedge | HQ, /root |
| Buying for a raid, armory | city, FOR THIS RAID; HQ |
| SCRUB, Heat terminal, DAEMONS, boosts, unlocks, ring segments, Exploits | belong to the campaign before this one; there is no such move here |
| RECRUIT | no button anywhere, also not on the old map. Whoever joins comes from STOLEN GOODS |

The sticker is gone, and so is its way back, TO THE CITY. **`docs/CURRENT.md`, row "City: the campaign's map": the sentence "Still only on the old page behind NETWORK" can go.**

This is what a player needs. Which scripts still name the old map is world's own count; I have no list of that.

# The first hour, point by point
| # | Where | What a newcomer does not know | Now |
|---|---|---|---|
| 1 | New campaign | SEED 2 on the paper means nothing | **mended**: no number in a first campaign |
| 2 | First operative | What to press is clear; why this one is not (VIRUS TICK, MARKED, DEMO, MASTER before any fight) | with panels, in batch 30 |
| 3 | First operative | A press on the photo did nothing, only on PICK | **mended**: the whole sheet |
| 4 | First operative | Ozzy's face there is not the face on the city's photo | done in batch 29 |
| 5 | City | The arrow of PUT SOMEONE ON A PLACE went home, not to the place | **mended** |
| 6 | Guided fight | "This is what will happen" pointed at a legend without words | **mended**, and NEXT hangs on the note |
| 7 | Guided fight | "Play AMP on it": on what? Wedges it cannot go on looked open | **mended**: they are dark while a card is held |
| 8 | Guided fight | "The corp" here, THEIRS before; gold is ours and blue is theirs is never said | **mended**: OURS and THEIRS once, under the count, in its colours |
| 9 | Fights | What a card does: only by right click, which nobody tells | **mended**: a drawn mouse with its right button lit, at the first new card |
| 10 | Fights | A RANGE that reaches nothing takes its energy and changes nothing | **mended**: such a wedge is dark |
| 11 | After a win | SEND IT stayed lit under VICTORY | **mended** |
| 12 | Street | Three times FIGHT, no reason for one of them | decided: the enemy's name below it, rooms builds it |
| 13 | Street | One press only chose the room | **mended now**: GO IN. My first report said so too early: under the mouse the sign was gone altogether, FIGHT and GO IN. Seen in the new film |
| 14 | After a fight | Nothing said "one of these"; the only button was SKIP | **mended**: TAKE ONE |
| 15 | After a fight | The log lost -4 while the heart lost 2, and stole +0 while the bar rose by 6 | credits **mended**; the health was mended in batch 28 |
| 16 | MAINFRAME | See decision 1. ISSUE on the wares | batch 30: the price tag is the button, no word |
| 17 | MAINFRAME | "0 +24" on the bar: can I pay with it? One can | **mended**: one sum where a price is paid |
| 18 | After the run | Three goods with TAKE each; after the first one all are gone | **mended**: TAKE ONE |
| 19 | City | BACK TO HQ says nothing when pointed at; MOVE IN does (RUNS START HERE) | proposal: what it gives |
| 20 | City | NETWORK opened another game | **gone** |
| 21 | HQ, doctrine | A press on its words closed the book | **mended**: the words pick it up; a press on paper closes nothing |
| 22 | HQ, doctrine | It is picked up, and then? | **mended**: the free places of the wheel light up in its colour |
| 23 | HQ | No way out is shown (Esc, H, or a press beside the book) | done by panels |
| 24 | For this raid | Six cards with names and prices, not what they do | **mended**: the raid's own note, on hover |
| 25 | Raid | The order's triangles and squares | the map tells them on hover; proposal: on the order too |
| 26 | Raid | After one trap in a turn all others are grey, without a reason | **mended**: a press on it says why |
| 27 | Raid | A trap has to be pressed, and nothing says so | **mended**: PRESS |
| 28 | Raid | The empty white grid under the cards says nothing yet | left to those who do the combos |
| 29 | Title | A save that is refused writes its reason over the radio's line: not readable | **mended**: on the slot's paper |
| 30 | STOLEN GOODS | PULSE BEAM is a name on an empty note: what does it do? | weapons are out in batch 30 |
| 31 | After the last fight | The page says 38 CREDITS, BANKED; the counter below still $0 +$38 | with fight |
| 32 | Raid | The order in the city shows the third group, on the raid's board the same line is blacked out | **mended**: black in the city too |
| 33 | After a fight | REROLL's price lies on its last letter | with fight |

19, 25 stay as you decided; 28 is walls'. The second hour is at the top of this page.

## Checks
Before the merge with batch 30: parse, smoke, content exit 0; selected tests 838, 0 failing, 1 pending (no 3D city in tests); lints 18, 0 failing.
After it: parse exit 0, and the tests of what I touched: 85, 0 failing. The long selection on the merged state: 450, 0 failing, 1 pending; lints 18, 0 failing.
Merge: the shop and its test are batch 30's whole; title and its test have both sides.
`docs/CURRENT.md`, for you: the row of the title's new campaign (paper with SEED -> the open file, see above), and the row of the guided fight (NEXT, the drawn mouse).
