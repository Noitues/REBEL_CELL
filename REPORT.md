# Reports of helper 1 (group raidend), newest first

This file lies on `claude/helper-1`, not on a films branch: this session may push to `claude/helper-1` only. Films go to the designer directly.

## `556e5d7dc`: your decision on fight saves is in DECISIONS (one line on `7f48fe819`, text only)
It stood there as an open question. Nothing else changed; no tests run for it. Nothing of mine is open.

## `7f48fe819`: saves from the middle (one commit on hub 33 `4e4bc53d4`)
**All four open and go on**, by the rules in `test_saves_go_on` and in the real game (looked at once, 1280x720):
- **Run:** in the third room of a street. Next move: on to the next door.
- **Fight:** second turn, a card played in each. Next move: SEND IT.
- **Raid:** traps laid, four steps walked. The test takes it up with the same moves, walks it to its end and hands it in.
- **Their HQ:** the boss fight at its start, three hacks. Next move: SEND IT.

A save of batch 33 with two raids behind it is in as well; the test has 13 saves now and takes about 35 s. The states are set up: fights before are settled by `dev:win`, the rest is a few fixed moves. To record them for a later batch: `godot --headless --path . -s tools/raid_b/record_middle.gd -- batch_<n>`.

**Found, and yours to decide: a save does not notice when the fight it stands in comes out otherwise.** What it checks itself against leaves the running fight out. After a change of the fight's rules such a save still opens, perhaps with other numbers on the wheel, and a card that is refused now is passed over in silence. I left it: the only other way I see is to refuse the save, which is worse for the player. The test now fails when a recorded card is refused. It does not fail when only numbers in the running fight differ: with every card 1 dearer the new fight save still opened, and only three older saves were refused.

**Counter-check:** with every card 9 dearer the test fails on the fight save, at the card.

**Limits:** the four are one campaign (number 2). All five new saves have developer moves in them, so they open only where those are allowed.

**Checked:** `check.py pre` against hub 33 (17 tests), and the save, left raid and suite scripts (16 tests): 0 failing. No rule or number of the game changed.

## `35280d372`: the chevrons of GHOST's side streets (one commit on `8aabed6ca`)
- They point down their street, away from the trap, and stand farther out. On a street that is too short the sign stands a little behind its end.
- Checked on every corner of one test raid where a GHOST's FALSE ORDERS can lie: no mark touches another or the trap. That is a test now. The tightest is a corner with four signs, where two are just clear of each other.
- Picture: `docs/storyboards/raid/ghost_side_street.jpg`. The pairs in `stills/pairs/` still show the chevrons of before.
- `check.py pre` against the hub: 20 tests, 0 failing. No rule and no number of the balance changed.
- Next, once 33 is out: a save each from the middle of a run, a fight and a raid.

## `8aabed6ca`: every old save is played on by a test, signatures measured, GHOST pair (base: hub `9cb1183fc`, with `1ed323f75`)
**Signatures: none is worse than nothing that I can see, and all together they hardly change the second raid.** Same 60 second raids, same pieces, same bot: with all signatures off 23 are held, with all on 22. The mean change in evidence left is -0.1, give or take 1.3.

Each pair is off / on. File: `measurements/signatures_same_60_raids.jsonl`, script `measurements/signatures.js`.

| | raids | held | two thirds burned | evidence left | raids with less / same / more left |
|---|---|---|---|---|---|
| **all on** | 60 | 23 / 22 | 48 / 48 | 13.1 / 13.0 | 14 / 30 / 16 |
| CQB alone | 26 | 11 / 11 | 21 / 22 | 12.2 / 12.0 | 2 / 22 / 2 |
| HAGGLE alone | 16 | 5 / 5 | 13 / 13 | 12.9 / 13.5 | 1 / 13 / 2 |
| OVERSEER alone | 19 | 9 / 10 | 16 / 16 | 11.2 / 10.1 | 1 / 18 / 0 |
| RANGEFINDER alone | 23 | 7 / 7 | 16 / 16 | 16.1 / 16.3 | 2 / 16 / 5 |
| SHRAPNEL alone | 16 | 6 / 7 | 14 / 14 | 13.1 / 11.7 | 3 / 12 / 1 |
| STATIC alone | 22 | 6 / 5 | 16 / 18 | 15.0 / 15.6 | 4 / 14 / 4 |
| SWARMTAC alone | 25 | 12 / 12 | 22 / 22 | 12.1 / 12.3 | 2 / 22 / 1 |
| VETHANDS alone | 22 | 9 / 9 | 18 / 18 | 12.0 / 12.0 | 0 / 22 / 0 |
| DEADSHOT alone | 15 | 7 / 8 | 14 / 14 | 10.1 / 7.7 | 3 / 11 / 1 |
| FOREMAN alone | 25 | 9 / 9 | 19 / 19 | 14.8 / 13.6 | 3 / 21 / 1 |
| GHOST alone | 13 | 5 / 5 | 10 / 10 | 11.9 / 12.3 | 0 / 11 / 2 |
| WRECK alone | 18 | 6 / 5 | 13 / 12 | 14.4 / 16.2 | 0 / 16 / 2 |

- I measured each one alone, not only the suspicious ones. With 13 to 26 raids each, a small harm or help would not show. The largest loss, WRECK, is two raids, one of them 0 to 30 left. I have not looked into that raid.
- HAGGLE pays credits, which this does not count. VETHANDS changed none of its 22 raids.
- **What this cannot say:** most signatures change one kind of trap. The bot bought only BLACKOUT in these raids, which only STATIC changes, so the others could work only through traps dealt to the hand or left standing from the first raid. A player who buys for the signature may get more out of it.

**A test opens every campaign save in the repo** (`test_saves_go_on`, 26 s, fast tier): it finds them by itself under `tests/fixtures`, opens each as the game does, makes one more move, saves and opens again. Eight are there; the one of format 6 has to be refused as too old, and is. Counter-check: with the save fix taken out it fails on the saves of batch 30 and 31.
- New: a save of today (`saved_in_batch_32_mended.json`) and the tool that records one: `godot --headless --path . -s tools/raid_b/record_save.gd -- saved_in_batch_<n>`. Your rule for everybody is in DECISIONS and in `docs/process/agent_rules/rules.md`.
- It knows only the saves we have: none stands in the middle of a run or a fight.

**A raid taken up again has the side street that was chosen:** now tested in `test_raid_sides`, by the moves a save holds.

**GHOST's side street for the critic:** `stills/pairs/ghost_{1_laid,2_chosen,3_they_walk}_{before,after}.jpg`, 1920x1080, no captions. Same raid and camera; before = `9cb1183fc`, where nothing can be pressed, so its 1 and 2 show the same. Where I am least sure: three marks close around one trap, and the chevrons point up whichever way the street goes.

**Where the numbers of the report below come from.** I read them all again from the files; they stand:
- 26 in whole campaigns (22 of 60 held, 48 of 60 two thirds, first raid 57, third 1 of 11) and the row "today": `measurements/campaigns_n1.jsonl`, the lines with `upgrades: true`.
- 5 traps a raid: `campaigns_p1.jsonl`. Each only 5 dearer: `campaigns_p2.jsonl`.
- The table of pieces: `pieces_same_60_raids.jsonl`. Raw, held / two thirds of 60: nothing 15 / 39, today 22 / 47, 6 roadblocks and 2 traps 21 / 48, 5 traps 25 / 55, 3 roadblocks and 5 traps 29 / 56.
- 17% before the change (10 of 60): `campaigns_g1.jsonl`.
- "About 4 raids either way" is calculated, not measured: the spread of 22 in 60.
- **Wrong in DECISIONS, corrected:** there are 12 signatures, not 16.

**Checked:** `check.py pre` against the hub (19 tests) and the save, upgrade and side street scripts (28 tests): 0 failing. No rule or number of the game changed since `1ed323f75`.

## `1ed323f75`: old saves open again, GHOST's side street, what makes pieces worth it (base: hub batch 32 `9cb1183fc`)
**First: batch 32 refuses campaigns saved in batch 30 or 31 once they have a raid behind them.** I tried four real saves in `9cb1183fc`: all four say "The save no longer replays to the same campaign". A save replays its moves, and both the signatures (my fault, I missed it) and 62 → 26 change the raids in it. This hash opens them. **If 32 is not out yet, take the save fix with it. If it is, 33 should come soon**; I did not find that the refused saves are changed, but I did not check that either.
- Raids already fought are replayed as they were; every raid after loading is a new one. The save now says so (`raidsFrom`), no new format number.
- A batch 32 save has the new raids without saying it, so a save without the key is tried the old way first, then today's way.
- Tested with real saves made by the code of batch 30, 31 and 32 (`tests/fixtures/raid_b/saved_in_batch_*.json`).
- Your `BROWSER_EVIDENCE` is gone: the browser's row now stands beside ours as `wave_evidence_before`, because the replay needs it too. The parity tests read it there.

**GHOST's side street is built** (`docs/storyboards/raid/ghost_side_street.md`, one picture). FALSE ORDERS laid by a GHOST light up the side streets of their corner; an arrow lies on the one they take now, `ChoiceMark` on the others, a press picks one. Agreed with cityraid; the choice is a move of the raid like any other, so a raid left in the middle should keep it, but no test does exactly that. Not looked at by critics.

**26 holds in whole campaigns** (60, same bot, buying): second raid held in 22 of 60 (37%), two thirds burned in 48 of 60 (80%). First raid 57 of 60, third 1 of 11.

**What makes pieces worth it?** With 26, buying already helps: the same 60 second raids are held in 25% with nothing bought and in 37% with today's five pieces. What is bought matters more than how many:

| Second raid, same 60 raids replayed, credits ignored | held | two thirds burned |
|---|---|---|
| nothing bought | 25% | 65% |
| today's most: 3 roadblocks, 2 traps | 37% | 78% |
| 6 roadblocks, 2 traps | 35% | 80% |
| no roadblocks, 5 traps | 42% | 92% |
| 3 roadblocks, 5 traps | 48% | 93% |

| Whole campaigns, credits as they are, 60 each | first raid held | second held | second two thirds | credits left before the second |
|---|---|---|---|---|
| today: 2 traps a raid, each 10 dearer than the last | 57 | 22 | 48 | 82 |
| 5 traps a raid | 52 | 25 | 53 | 10 |
| 5 traps a raid, each only 5 dearer | 55 | 18 | 51 | 9 |

- **My advice: change nothing now.** More roadblocks do nothing. More trap places spend the credits, but in whole campaigns the gain is within chance (about 4 raids either way).
- **Cheaper alone cannot help the second raid:** the bot already buys all five.
- **Stronger pieces I did not measure**; that needs a rule, not a number.
- If the 80 unspent credits bother you, 5 trap places is the one change I would try: it gives them a use without making the second raid much easier.
- In the two rows with 5 places the bot also mixed its traps instead of buying only BLACKOUT, so they differ in that too.

**Is one of the signatures worse than nothing?** **Not measured, so I cannot say.** Correction: the first version of this report (`2c543ef43`) gave averages with and without signatures here. No run of mine made that comparison; please disregard those numbers. It can be measured (the same campaigns with signatures off and on, then each one alone) if you want it. The raid won by hand was a random search that met a different raid; your version of that test is the one in this hash.

**Checked:** `check.py pre` passes against the hub. Before the last merge all 67 raid, save and golden scripts ran; the four red scripts among them were three of mine (the new key was in the frames compared with the browser) and the by-hand test, mended and run again (250 tests, 0 failing). After the merge: the ten closest scripts (67 tests) and the save scripts again (41 tests), 0 failing. Not the whole fast tier.

## `4add6d31a`: the second raid measured, signatures work in raids (base: hub batch 30 `3aed80c93`)
**Yours to decide: one number.** I propose **`wave_evidence`, second value, 62 → 26** (about 117 → 81 evidence in the second raid). Not changed. With it the second raid is held in 36% and two thirds burned in 80% of tries. No single value meets both of your aims (40% and 70%):

| Second raid, same 60 raids | held | two thirds burned |
|---|---|---|
| 62, as it is | 17% | 42% |
| 38 | 22% | 68% |
| 32 | 30% | 77% |
| **26** (59 raids) | **36%** | **80%** |
| 20 (59 raids) | 42% | 90% |

**Is the browser's second raid as hard? Yes.** Its own bot, in its own 27 campaigns, holds 9 (33%) and burns two thirds in 16 (59%). Our second raids, given the browser's upgrades and crew, come out at 27% and 59% (44 raids). Evidence and units are about the same. The difference is what is carried in: upgrades first (that swap alone takes 7% held to 18%), then the crew (7% to 9%). It brings five people; here four fight, five with SAFEHOUSE.

**Held and burned, pieces on and off** (60 campaigns each, the browser's careful bot plays the raids by our rules):

| | Raid 1 held / two thirds | Raid 2 held / two thirds | Raid 3 held / two thirds |
|---|---|---|---|
| Upgrades, pieces bought | 57 / 60 of 60 | 10 / 25 of 60 | 3 / 6 of 11 |
| Upgrades, nothing bought | 50 / 60 of 60 | 11 / 21 of 60 | 2 / 3 of 11 |
| No upgrades, pieces bought | 47 / 60 of 60 | 0 / 1 of 60 | 0 / 1 of 15 |
| No upgrades, nothing bought | 38 / 57 of 60 | 0 / 0 of 60 | 0 / 0 of 17 |

- **Buying hardly helps in the second raid.** The bot buys all it may, five pieces, and still has about 80 credits left.
- **Which upgrades are chosen matters most.** With the first one on offer always taken, only 3 of 58 second raids were held.
- **The first raid is easier than your 6 in 10** for this strong player (95% held). The weak bot of my last report held 11 raids of 92, all of them first or third raids. I would leave it.
- **Limits:** a strong bot, not a person; every fight is won for it; it takes no fifth person. The lever was measured by replaying the same second raids with less evidence, not whole campaigns. My last report's numbers came from a weak player that bought nothing: use these instead.

**Fixed on the way**
- **Signatures did nothing in a raid.** Everybody is drafted with one, but only their wheel knew it. All 16 with a raid rule work now. On average this moved nothing measurable (second raid, same seeds: 46 evidence left before, 51 after, within chance).
- **GHOST can choose the side street of its FALSE ORDERS**: the rule was there, no move reached it. `{"do": "aim", "corner", "to"}` is the move. **The board has no control for it yet**, so a player still gets the first side street. Shall I build it? cityraid knows that `is_whole` needs the word when we join.
- **Rank II and III cards**: all 15 upgrades have whole sentences, not only LIGHTS OUT.
- **Black badge**: it is drawn by code, so nothing for walls; it has the sticker's own colour now. That goes for every upgrade with a class badge, not only STICKY.

**Checked:** `check.py pre` passes (33 tests). The raid, save, board and golden scripts pass too: 134 tests before the GHOST move went in, 43 after it. Not the whole fast tier.
**To repeat it:** `tools/raid_b/run_campaigns.py` with `--more=--careful=1 --more=--tries=1 --more=--buys=1 --more=--levels=1 --more=--picks=1`; single changes with `tools/raid_b/raid_orders.js`.

## `a9180cccb`: batch 30, raid upgrades in, weapons and traits out, health words gone (base: hub batch 29 `1a3cbdab0`)
**Please look at first**
- **Every page before and after:** `docs/storyboards/raid/gains.md`, pictures in `gains/`, 1920x1080, same campaign, no captions, ready for the critics.
- **Four defaults of mine, in DECISIONS, not ruled by the designer:** the pick before the first raid is asked only after the first run (the browser asks at once); TAKE NONE is allowed; the ARMORY sells pieces before a raid is called too; who has no room chooses what goes.
- Tests: 621 in 88 scripts, 0 failing (all scripts that make a city campaign, open these pages or load a save, and all goldens). Not the whole fast tier.

**What changed for a new campaign.** `upgrades_won` is on. One of three upgrades: before the first raid, for a tier 2 or 3 site, for a very good raid. The sheet lies over the city and nothing else can be pressed under it; clicked through in the running game. Nothing sells or pays a weapon, device, slot, INVENTORY, DEPOT or VAULT; FAST LEARNER and TRAINER are not offered.
**An old save** (format 14 or less) opens unchanged, with its weapons and its Armory, and stays so when saved again. `test_raid_b_upgrades` holds both, `test_raid_gain_sheet` the pages.
**Health:** HP is gone from ROSTER and from the class line in the ARCHIVE. OVERVOLT has no health sentence on any page. ECHO CHAMBER, FIRST STRIKE and heals were right already.
**BENCH / FIELD stays:** who is benched is not in the raid, helps in fights and pays through BENCH talents.
**Panels' question, by name:** BARRICADE, MINE, TAR, SHOCK FENCE, DECOY, BEACON, SENTRY, INVENTORY, DEPOT, VAULT: no effect anywhere but in the old raid. All out. REPAIR HQ and DEFLECT HEAT work and stay. Panels has the same answer; ROSTER's cells and the first operative's page needed nothing.

**Easier or harder? A little easier.** So far 40 of 100 seeds, each played with the switch on and off (80 campaigns; the rest is running and will be added here). Every fight is won for the bot, every raid is the best of 40 tries by rule.

| | on | off |
|---|---|---|
| Campaigns won | 40 of 40 | 40 of 40 |
| Raids held (all burned) | 11 of 92 | 7 of 95 |
| First raid: two thirds or more burned | 36 of 40 | 33 of 40 |
| First raid / second raid: evidence left | 8.2 / 73.0 | 10.9 / 76.6 |
| HQ left at the end, of 20 | 11.4 | 10.2 |

- **"Campaign won" says nothing here:** with fights won for it the bot always gets there.
- **The second raid was never held, nor two thirds burned, with or without upgrades.** The bot meets it with a full crew of four, but with 270 to 400 credits unspent: it buys no pieces. Whether pieces turn it is the next thing I measure.

**Open**
- The sheet's rank II words lose their subject: LIGHTS OUT says only "They last longer or reach further still." They come from the raid's word book. I left them.
- STICKY's card has a round black badge (a bomb): older than this batch, but the designer wants no black circles.
- The ARCHIVE has no file UPGRADES yet.
- Every weapon still is drawn when somebody is made, unseen: else the dice of the crew would move.
- The exported game's whole raid and run: world has offered to play it and I agreed. My walk is `tools/playtest/exported_walk.py`.
- hold's clean-up script: no hash seen yet, so not run.

## `668d65554`: the exported game runs; uniques and healing tell the truth (base: hub batch 28 `1df95d010`)
**Please look at first**
- **One test is red until your `Png16` move is in:** `test_export_no_tools_reads` names exactly that class and nothing else. With the file moved to `scripts/city3d/` (tried, not committed) it is green, and the game was exported that way. Everything else that `check.py pre` chose is green.
- **Batch 30 is read and comes next.** This was nearly done when it arrived, so I closed it first.

**1. The export: two programs built here with the official templates**, Linux 301 MB, Windows 337 MB (built, not started: no Windows here; and built before the last fixes). The Linux one ran from an empty folder: title, new campaign, crew, guided fight, street, a fight (lost: the random player), the pictures of the lost run, the next street. No script error.

| Found | Who sees it | Now |
|---|---|---|
| `Png16` in `tools/` | nothing starts | yours, in 29 |
| **1,327 pictures of the fight's kit** (boss paper, fight header, guide, weapon cards, talent wheel) were read as raw files; an exported game has only the imported ones | **every exported game, silently without them** | `FwKit.load_png` takes the imported picture; the same pixels |
| START in the 0.9 s before the camera lands: the page came back with another seed, and one had to press again | any quick player, from source too | counts at once |
| The fonts' licences did not go along, though they ask for it | nobody, but it is a duty | in all three presets, which are now equal |
| The dev list of boss scenarios reads `tools/` | the dev menu only: an empty list | left, listed in the test |

- The test now catches classes as well as paths, differing presets, and kit pictures that would not look the same.
- `scripts/dev/export_smoke.tscn` says ok, but the finished program ignores a scene on its command line: start it with `godot --main-pack`.
- Not tried: a won fight and its reward, a raid, HQ, the shop and saving in the exported game; macOS; a real graphics card (drawn in software here).

**2. The playtest bridge** could no longer start a campaign in a window: it pressed START before the page was there. Mended. Still open, for runend: it does not know TO THE CITY on the picture after a lost run and offers the city's moves underneath, after which the next fight never comes. A person just clicks.

**3. Uniques** show the four-wedge fight's own card, rule and COST in the POWER pick, shop, deck page and archive (`BCardText.of`, `UniqueCard`); all 14 checked by test and by eye.

**4. Healing:** `StreetSession.heal_gives(n)` = what the bar goes up by, for every health value, in 1,194 checks. MED PATCH, SERVER RACK, first aid and events use it. Fight had already put them on the right scale; I changed one line in each. Rooms still ahead keep the usual number. ARMOR, KILL and Black market: my readings are with fight.

**My mistake:** when merging batch 28 I committed `b_campaign_loader.gd` with conflict marks in it (`470dc0baa`); `6f9265730` has it right. Of the two ways to keep a copy of an old raid save I kept mine: it copies when the campaign is opened, not when the title only looks at it.

## `8a564d7b8`: the city is kept on disk; which words promise health that does nothing; the spender for everybody
**Please look at first**
- **The MAINFRAME sells stickers that do nothing.** The four-wedge fight takes from the old deck only the uniques; the shop's three stickers (309 for sale in 15 campaigns played by the bot, no unique among them) and the POWER pick after a tier 3 vault are the old fight's. The money is gone and no fight changes. By reading, the same holds for upgrading an old sticker. This is a bigger empty promise than health. My proposal: both offer what a won fight offers (`FwLoot`). Whose is it: fight's or run's?
- **An exported game does not compile.** `scripts/city3d/id_capture.gd` names `Png16`, which lives in `tools/`, and `tools/` is left out of the export; the city, street and room scripts that depend on it fail too. The hub `1df95d010` has it as well. Moving `png16.gd` into `scripts/city3d/` should do; I have not touched it (world's folder).

**1. Words about health, with the switch off** (for the designer's answer "leave it, take away the promises")

| Where | Says | Is | Proposal |
|---|---|---|---|
| Class, level: crew book, new hire | HP 15 for everybody | true, but tells nobody apart | **out**, except while they are on a run ("HP 11 / 15") |
| ECHO CHAMBER (`U_ECHO`), archive and POWER pick | max health 4 lower on every street | nothing; the real price is another | "COST: Your wedges start every fight with 2 less health." |
| FIRST STRIKE (`U_ENERGY`), same places | max health 3 lower | the same | "COST: Your wedges start every fight with 1 less health." |
| The other uniques, same places | the old fight's rules, some with "costs you 1 health" | the new fight has its own text for each | show the fight's own line and cost (`FwPerkData.line`, `cost_line`): one change for all |
| OVERVOLT, the hack | +8 operative health on the HQ street | nothing | **out**. No page shows the sentence, only the name on the end page |
| MED PATCH in the shop | +6, "you 22/30" | about +3 of 15 | "+3 HEALTH, you 11 / 15" |
| SERVER RACK | restore 6, "22 > 28 / 30" | about +3 of 15 | "RESTORE 3, 11 > 14 / 15" |
| First aid in the stash, events | +5 | 2 or 3 of 15 | the number it gives, on the same scale |

- **Not empty:** healing works, only its numbers are on another scale than the bar. Talents and implants about a wedge's health are all real.
- The healing numbers need one function in the rules (what this heal gives now); with the switch on they are a flat 3. I can do table and function in one go when the designer has answered.
- **My mistake, corrected in DECISIONS:** I had taken the max-health line for the price of ECHO CHAMBER and FIRST STRIKE. The fight has charged them all along. Turned on as it is, `health_counts` would charge them twice.
- By reading: the hacks ARMOR, KILL and Black market only change the old fight too. Floor plans works.

**2. CONTINUE without the city's model** (agreed with world: I the data, they the rest)
- The campaign's map data is written to `user://city` after the first build, 210 KB, and read on the loader's worker. World's wishes are in: the name covers all scripts and content; what is read equals what was built for four seeds, types included.
- **The real game, software drawing, one run each, from BREACH to the campaign: 17.5 s the first time, 6.1 s after that**; the saved campaign afterwards is the same to the byte. A file cut in half: built again, written over. Played on to the fight: no error, the model was never built.
- Finding the name costs about 0.2 s on the worker, also in an exported game (tried).
- A changed game builds each city once more. A new campaign still builds once; with one fixed city this file can be shipped.
- NETWORK, and what `BGame._prefetch_after` starts, are world's.

**3. The spender is a tool now:** `FwLabPlayer` (`tools/fw_lab/fw_lab_player.gd`), CAREFUL and SPENDER, one call for a move. There were no shared balance tools to put it into; my lab uses it, and 30 streets are the same as before.

**Checks:** parse; 33 tests picked by the change, 0 failing; before that the store, map and manifest tests alone. Not the whole suite.

## `0b6fc839c`: health at 9, a dearer wedge, a second player; CONTINUE does not need the city's model
Only the lab and two lines of DECISIONS are new; nothing in the game. **900 streets, the same dice in every way.**

**1. Health.** Won in %, *today* (15) / *nine* (about 9 with the classes' differences, +1 a level) / *dear* (15 with them, a lost wedge costs 2):

| Level | FIXER | GUNNER | HACKER | SAPPER | All | All, the spender |
|---|---|---|---|---|---|---|
| 1 | 36 / 31 / 29 | 23 / 18 / 14 | 50 / 41 / 37 | 53 / 51 / 47 | 41 / 36 / 32 | 48 / 42 / 38 |
| 2 | 78 / 78 / 76 | 75 / 75 / 68 | 72 / 70 / 70 | 73 / 73 / 73 | 74 / 74 / 72 | 78 / 75 / 73 |
| 3 | 91 / 91 / 89 | 82 / 82 / 82 | 89 / 89 / 89 | 87 / 87 / 84 | 87 / 87 / 86 | 88 / 88 / 88 |
| 4 | 93 / 93 / 93 | 98 / 98 / 95 | 96 / 96 / 93 | 98 / 98 / 98 | 96 / 96 / 95 | 97 / 96 / 95 |
| 5 | 100 / 100 / 100 | 95 / 95 / 95 | 98 / 98 / 98 | 98 / 98 / 98 | 98 / 98 / 98 | 98 / 98 / 97 |

The *spender* is a second player: while more than 3 wedges can still be lost it hurts the corp first and lets its own wedges take the hits. It plays better than the careful one (82% against 79%).

| | Careful, nine | Careful, dear | Spender, nine | Spender, dear |
|---|---|---|---|---|
| Streets lost that are won today, of 900 (won that are lost today) | 10 (0) | 25 (0) | 19 (0) | 35 (1) |
| Losses because health ran out (today 28%, spender 36%) | 58% | 74% | 64% | 77% |
| FIXER's health for HACKER's turns a street, level 1 (180) | 8 | 7 | 9 | 11 |
| The same, levels 2 to 5 (720) | 2 | 2 | 3 | 5 |

- **Both ways make health the thing people die of, but mostly those who were losing anyway.** They make level 1 harder, where it is hardest already, and hardly touch levels 3 to 5.
- **The difference between two classes stays small:** 4 to 6 streets in 100 at level 1, under 1 in 100 later, even for somebody who spends health on purpose.
- **For the designer:** if health shall tell classes apart, differences of 1 or 2 are too small at any of these scales. Larger ones (say 4 between FIXER and HACKER) or something to buy with health in a fight would do more. Neither is measured. Of the two, *dear* bites harder.
- Limits as before: bots that look one move ahead; levels 2 to 5 came from netruns won by the developer's move.

**2. The city's model at CONTINUE** (world leads; they have all this from me).
- Built from nothing: plan 2 to 2.6 s, streets, parcels and buildings 4.5 to 4.7, layout rules 3.4, the rest under 1.
- **The campaign does not need it, only the map data drawn from it: about 220 KB on disk, read in 18 ms.** The World draws every page but NETWORK.
- Tried in a throwaway copy, in the real game with software drawing, one run each: from BREACH to the campaign **22 s to 6.4 s**, to playable 63 to 36 s. The model was never built on the way, and two campaigns are the same after each of 2,252 steps. Expect the order of size, not these numbers, on a real computer.
- Open: NETWORK opened before the model is there. A new campaign still builds once.
- I asked world who builds what, and start nothing before they answer.

**3. Save format:** 15 stays with the raid upgrades, 16 is fight's if they ask. If both join in the same batch, one step is better: tell us.
**4.** fight knows about `test_fw_wheel_parts` and the two files.

**Checks:** the lab's remembered choices against none remembered: 14 streets the same; its "today" gives last time's table again. `test_suite_integrity` and `test_health_counts` pass. No other code changed since `aba9d70a2`.

## `aba9d70a2`: the twelve talents' words, health counts (off), a faster CONTINUE
**Take `aba9d70a2`** (the commit before this report). Hub batch 27 is merged in. No golden and no save format changed.

**The title's loader did go past `BOldRaidSave`: fixed.** `BCampaignLoader` called `load_save` itself. It opens through `BOldRaidSave.open` now, and `BGame.take_campaign` keeps the copy of the file before it takes the campaign over. That is one line in doors' file; please tell them.

**1. The twelve cross-trained talents:** "Puts one BLAST in your deck." and so on, through page, export and import. A test compares each sentence with the card the rules add. `talent_wheel_look.json` still holds the old sentences; nothing on the screen reads them.

**2. Max health counts: behind `health_counts` in `fw_seam_config.tres`, off.**
- **Rounding, my proposal: each part alone, towards none.** FIXER 16, HACKER 14, GUNNER and SAPPER 15, a level +1, OVERVOLT +4, U_ENERGY (3) -1, U_ECHO (4) -2. Then every text has one true number. Rounded as one sum, a unique of 3 costs 1 for one class and 2 for another. FIXER 17 would mean rounding away from none, and then HACKER is 13.
- **Heals, my proposal: whole numbers.** 6 and 5 both give 3, for everybody.
- **The table: the odds do not move.** 60 seeds, 900 streets, each played twice with the same dice, off and on:

| Level | Streets | Full health, on | Won, off | Won, on | Left at the end, off | On |
|---|---|---|---|---|---|---|
| 1 | 180 | 14 to 16 | 41% | 41% | 11.3 | 11.2 |
| 2 | 180 | 15 to 17 | 74% | 74% | 14.0 | 15.0 |
| 3 | 180 | 16 to 18 | 87% | 87% | 14.5 | 16.5 |
| 4 | 180 | 17 to 19 | 96% | 96% | 14.4 | 17.4 |
| 5 | 180 | 18 to 20 | 98% | 98% | 14.7 | 18.6 |

| Won, off = on | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| FIXER (45 each) | 36% | 78% | 91% | 93% | 100% |
| GUNNER (44) | 23% | 75% | 82% | 98% | 95% |
| HACKER (46) | 50% | 72% | 89% | 96% | 98% |
| SAPPER (45) | 53% | 73% | 87% | 98% | 98% |

- **Not one street of 900 ended otherwise**, so I looked for a fault first. There is none: fights are lost with the last wedge on the wheel, not with the last health. Level 1, 90 streets, by full health:

| Full health | 5 | 8 | 11 | 15 | 60 |
|---|---|---|---|---|---|
| Won of 90 | 18 | 28 | 35 | 37 | 38 |

- **For the designer:** from 15 up, health is worth almost nothing to this bot. If it shall matter, the scale has to be about 8 to 10, or a lost wedge has to cost more of it; turning the switch on alone changes a number, not a fight.
- **Limits of the table:** a simple bot that looks one move ahead; someone who trades health for wedges may feel it more. Levels 2 to 5 got theirs from netruns won by the developer's move, with the first card and implant taken each time; the tier changes with the level (1, 2, 3, 1, 2), so compare off with on, not level with level.
- Before it goes on: format 15, and the three health texts. The offers still speak in the 30s ("+6 RUN HEALTH", "24/30") beside a fight in 15s, as today.

**3. A late campaign's CONTINUE.** Two campaigns of 1,150 and 1,100 moves, best of eight: **0.80 to 0.53 s and 0.76 to 0.45 s.** After every one of the 2,252 steps the campaign, fight, log, archive and crew book are the same, bit for bit.
- **Placing the sites on the city** (0.19 to 0.05 s, new campaigns too): it looked at the street beside every building before asking whether it is nearer. The same buildings win at 300 random points in three cities.
- **After a card or SEND IT** nothing outside the fight is read again, and a fight no longer makes its list of statuses anew for each wedge. The second also makes fights and forecasts faster. It touches `fw_resolver.gd` and `fw_content.gd`: please tell fight.
- **No raid is in these two campaigns** (the bot never got one). Ten late raids took 0.64 s in all, measured apart.
- **What a player waits for is not the replay:** the model of the city takes 11 to 12 s in this container, on the workers. The loader asks for it while the title shows. That is where the next saving is, if doors or city want it.

**Checks:** parse, smoke, validate pass. 68 scripts (all four-wedge, streets, saves, campaigns, goldens): 529 tests, 1 failing: `test_fw_wheel_parts`, only after other fight scripts, alone it passes. It fails the same without parts 2 and 3; it is fight's. The browser's 127 golden files replayed the same after part 1; parts 2 and 3 do not touch the browser. The whole fast tier was not run.

## `cec999d72`: the classes' lines, "out" prepared (off), old raids in saves
**Take `cec999d72`** (the commit before this report). No golden and no save format changed.

**1. ARCHIVE, the four classes** (page, export, import; `check_import` passes, 127 golden files replay the same in the browser): SAPPER "in raids: FOAM, CAR FIRE", GUNNER "in raids: two JAMs", HACKER "in raids: FALSE ORDERS, BLACKOUT", FIXER "in raids: a copy of another's trap". Short, because the page cuts at two lines.

**2. "Out", behind `upgrades_won`, off.** On: start page, ROSTER and ARCHIVE show no traits and no raid weapons, OUR CELL has no ARMORY line. The dice still draw both, so no stream moves (tested over 12 campaigns).
- **Left out of the offers: FAST LEARNER and TRAINER.** They do nothing at all today. The list is data (`talents_out`).
- **BANKER and MENDER: I kept them, your call.** By the letter of your order they go too (nothing in the raid, nothing in a fight), but from the bench they pay 4 credits and mend 1 of /root after each netrun and raid.
- Stay without a RAID line, they work in fights: CHAIN RUNNER, HEADHUNTER, SECOND HOLSTER, LONG SHOT, WARM BARREL and the twelve cross-trained ones. The words of those twelve are wrong ("holds X at half strength"): each puts a card in the deck. Not touched.
- **Relics: nothing to do.** Only the end of an old raid offers any; the new raid offers none of any kind.
- Before the switch goes on, the save has to say it (format 15).

**3. Saves made in an old raid** (`BOldRaidSave`, used by CONTINUE). In the middle, also between two stops: opens at the brief before that raid, nothing of it done. On the page after: finished by the rules, no relic taken, a waiting level stays for CREW, then the city. The file is kept beside as `<save>.old_raid`, never over another copy; if the copy cannot be written the save is not opened. Three recorded saves, seen in the real game: the city, DEFEND, the arrow.
- **For fight: only the screens can go, not the rules of the old raid.** A save is its moves played again, so every campaign that ever had an old raid needs them.
- `b_game.gd` still names `BRaidView` for the brief; it shows when the city is off (headless tests). That line needs another view before the file goes.
- `test_b_raid_flow` expected LOAD to open the raid screen; it now shows that screen directly. It goes with the screens.
- runend's `b_save_ahead.gd` loads by itself: it has to call `BOldRaidSave.open` (told them).

**4. The three health texts: not touched.** The fight group says no number would be true: every run starts at 15 of 15 whatever the maximum is. I read the same in the code. It waits for your rule.

**Checks.** Part 1 and 2: parse, smoke, validate, rules pass; the full selection did not finish here (585 s, memory), so I ran the 43 scripts that touch it: 300 tests, 0 failing. Part 3: 33 scripts, 286 tests, 2 failing, both that LOAD expectation; after the change its script and two more: 20 tests, 0 failing, and the quick check passes. The whole fast tier was not run.

## 2026-12-31: The talents' words; the 18 traits; winning upgrades, switched off

**Green hash: `c0911eb28`** (on `2d1675fe5`, hub batch 26). The commit after it is only this report. Pre-commit check in full: parse, smoke, validate, rules pass, 268 tests, 0 failing, 1 pending. Not run: the whole fast tier (too slow in this container).

- **Talents:** the ROSTER, the ARCHIVE and the talents at HQ now say NETRUN and RAID, the raid half as the raid of today plays it. Looked at in a picture: the longest text fits its note. The level-up sheet gets the same words. The old raid's own pages keep theirs. panels knows the three files we both change.
- **Talents on the wheel that do nothing in the new raid** (no RAID line): BANKER, CHAIN RUNNER, HEADHUNTER, SECOND HOLSTER, LEARN, MENDER, LONG SHOT, TRAINER, WARM and the twelve cross-trained ones. The browser no longer offers most of these. PACK RAT deals its card more, but does not allow a second one to be burned, as it did in the browser. EXPOSED LINES and COUNTERWEIGHT have a raid rule here, but the game's wheel does not have them.
- **Traits:** all 18 do nothing, in a fight, on a netrun and in the new raid. They only decide which starter weapon can be drawn, and that has no use either. The start page, ROSTER and ARCHIVE still promise what they did in the old raid. List: end of `docs/storyboards/PORT_WEAPONS.md`. Nothing changed.
- **Upgrades:** offers of three, picks after a raid and for a site of tier 2 or 3, four carried, three ranks, replacing one. Eight recorded campaigns of the browser, 92 offers with refused picks among them: the same offers, answers and upgrades. The switch is `upgrades_won` in `content/config/raid_b_after.tres`, **off**; the campaign does not call it, so no save and no golden changes. To join it: call it after a netrun, a raid and at the start, keep `RaidBWins` with the campaign, save format 15, the sheet to pick from (`RaidBoardPick` is there).

**For the designer, when it suits:** what becomes of the traits (a rule each, or out)? And of the talents above that do nothing in a raid?
**Also wrong, not touched:** the ARCHIVE's lines on the four classes ("mans gun nests in raids") are the old raid's. They are imported content, so the import has to change. Say if I shall.

## 2026-12-31: One page on weapons and upgrades; your three corrections; hub batch 26

**Green hash: `2d1675fe5`**, hub `814cab38e` merged; it contains `ab8aae731` (RADIO MAST) and `903eb5771`. **REPORT.md is not in it**: it comes back in the commit after it, which is the one not to merge. 158 tests, 0 failing (raid rules, live raid, board, save, campaign, run end, city page).

- **The page:** `docs/storyboards/PORT_WEAPONS.md`. No code. What the upgrades do is ported; getting them is not (offers, picks, what sites and raids pay). Behind a switch no golden changes, and old saves replay without it.
- **For the designer, beside your question:** in the browser upgrades are only won, never sold, and J2.13 is balanced on that. I would not sell them in the Armory; it can sell the pieces for one raid. "Lockers give one": no locker on the street gives a weapon today, so that would be a new source.
- **Found on the way, wrong today:** HQ, ROSTER and ARCHIVE say what the talents did with weapons in the old raid. The right words are in `content/raid_b/talent_*.tres`; no page of the campaign reads them. The traits do nothing in the new raid. Say who shall put the talents' words right; I can.
- **Tree 27 will be red without this hash:** `test_raid_live_replay` came with batch 26 and reads the plays' numbers right after a replay; since `903eb5771` a replay counts them only when asked. The campaign asks, the test did not. It does now, and compares every play that can be kept: what it cost them, who is out, how many. Left out: what an act gained us (`bought`), which only the live report reads.
- **GDD 7.3** now says the pieces are bought on the city map while the raid waits. That is runend's `53adc9571`, which batch 26 does not have yet: merge the two together.

## 2026-12-31: The RADIO MAST in the board's frames (asked for by cityraid and raid-hold)

**Green hash: `ab8aae731`** (it contains `903eb5771` below; take this one). The commit after it is only this report. 86 tests of the raid and its board, 0 failing.

`extras.radio.left` and `free` on a trap laid with one of the mast's. The two lines in `export_fixtures.js` are those of `claude/helper-raid-hold` (`858c18f93`), word for word, so the merge will not clash. Recorded anew: `campaign_1_0`, `campaign_2_0`, `early_3_0` and `raid_late.json` (seven frames with such a trap); apart from the new fields and the build's name nothing in them changed. The other recordings of the raid board lab are as they were.

## 2026-12-31: Loading a save with ten late raids; the GDD's raid chapter

**Green hash: `903eb5771`**, with hub `561ea7fa9` (batch 25) and helper-runend `d4efbc68f` merged. The commit after it is only this report.

**Checked:** parse, smoke and validate pass; 182 tests run, one failing: `test_city_pg2` (building heights). It fails the same way on the hub alone (`561ea7fa9`), so it is not from here, but somebody should look. The whole fast tier was **not** run to its end: pre-commit gave up after 570 s, and with two processes 72 of 471 scripts took 20 minutes in this container. I ran all raid rules (short and long), save, campaign, run end, levels, live raid and the integrity tests instead.

**Loading** (`time_replay.gd`, ten late raids, this container):

| | before | now |
|---|---|---|
| nothing kept | 2.6 to 3.0 s | 0.6 s |
| the best play kept after each | 5.9 s | 1.1 to 1.3 s |

- A raid of a save is played without reports, and nobody asks before each step whether it is decided already. What a play cost them is counted only for the kinds the player kept (`RaidBState.again`).
- The districts of the one city were drawn again for every raid (about 45 ms each). Now once (`RaidBFought.city`).
- The search for raid 4's streets drops a try as soon as the first group does not fit; the dice are thrown as before. 164 recorded questions, 0 differ.
- **The same result:** the raid tests now play every recorded raid a second time as a save does, and want the same end and the same best plays.
- **Not covered by the table:** its bot makes 20 to 42 moves a raid. Seven recorded raids of 72 to 126 moves, which is nearer to a person, take 0.09 to 0.17 s each for their moves alone. By that, ten such raids come to about 2 s, and about 3.5 s with a play kept after each: an estimate, not measured as a save. In two of the seven, keeping a STEEL GATE would cost about 2 s more, because the look ahead must follow the crowd for 250 steps. runend's reading ahead on the title (`78ea0ad3f`) covers this; I have not merged it.

**GDD** (please read chapter 7, 1.3, 3.1 to 3.4, 11, 13): the raid is J2.13's with what the port added. DECISIONS has one entry. For you to check:
- `DECISIONS` of 2026-12-29 says GDD 7 stays until the designer adopts the browser's raid. I took their ruling of the same day (the old raid retires for it) as that; the GDD says they have not played it in the game.
- RAID_RULES.md has older numbers in places (STAY BEHIND 8% and 4%, evidence without `wave_evidence`). The GDD has those of the data.
- After a clean raid 4 the browser's rule gives 0 kept plays, the port's `keeps` makes it 1. The GDD says one after every raid.
- **Open for the designer:** the new raid knows no weapons, so 5.3 and the Armory have no use in it. Listed in GDD 13.
- The lists A.8 to A.10 are generated and still those of the old raid; the appendix says so now.

## 2026-12-31: RUN's stops say whom they are about (asked for by cityraid)

**Green hash for batch 25: `452c0bf0d`** (in place of `ddc310e0c` below), hub `bbf5a785b` merged. cityraid has the names.

**The search for RUN's stops** stays as it is. In the 13 longest recorded raids it takes 0.13 s a step on average and 1.1 s at most; the worst ever seen is 6 s, once, in a late campaign raid. I tried ending the second search early: no gain, since nearly all the time goes into steps where nothing is found. Going further would mean leaving something out of the search, and then RUN would stop elsewhere than in the browser. I need nothing decided; tell me what you want next.

`RaidBStop.units` is filled for NEAR (all who are close), MOVE (who would turn round), VOICE (who is freed) and DOOR (who walks in). New beside it: MOVE has `block` and `block_to` (the roadblock and its new street), DOOR has `pieces` (what would still win a step). `use` stays empty for these four. When RUN stops, where, and the words are as before. Checked on 188 such stops in the 56 recorded raids; the judge asks for it in every raid from now on.

## 2026-12-31: What the board says before a click (RAID_RULES 12.2)

**Green hash for batch 25: `ddc310e0c`**, with the hub as it was at `bbf5a785b` (batch 24, so `6e97064a9` too) merged. The commit after it is only this report. Pre-commit against the hub: 96 tests, one failing (my new number sort was not on the list of allowed ones); listed since, that test passes. Only the test list conflicted.

All in the core, nothing on the board yet; **cityraid** can call these on `raid.state`, they change nothing:

| Before | Call | Answer |
|---|---|---|
| placing or moving a roadblock | `RaidBWarnings.of_block(s, street, from)` | "TROOPER 9: 11 shorter. Nobody would pass any more: FOAM." or ""; `shorter` and `missed` give the same as numbers, for marks |
| a container, a bridge | `RaidBWarnings.of_shut(s, street)`, `missed_shut` | the same for traps nobody would pass |
| springing a trap that would turn nobody back | `RaidBWarnings.silenced(s, corner)` | the commander they hear, or null |
| hovering a trap | `RaidBTrapWords.on_corner(s, corner)` | how long it lasts there and what makes it so, and whom it does nothing to |
| a piece in hand | `RaidBPartners.of(s, piece, corner, most)` | the nearest corners and streets it would make a combo with, and which |
| the last sheet | `RaidBTally.of(s.rules, s.combos)` | one line a named combo, the best first (words: `RaidBTales.combo`) |

Why a piece may not go somewhere, and who a trap leaves out, were there already (`no_block`, `no_trap`, `why`, `spared`).

**Against the browser:** 106 raids, 9,483 moves, every question asked after every move with dice of its own: 0 differ. Two of the raids stay as fixtures. `raid_record.js` asks them with `--warn`.

**Schema:** one number more in `raid_b.tres`, `wall_worth` 10 (the order of the combos on the last sheet).

**Two sentences of the page are still only there:** how many roadblocks in hand belong to which site or ground, and "this one waits for the next planning". They change no rule; the numbers are in the state. Otherwise every chapter of RAID_RULES that is a rule is in the core.

What I would do next unless you say otherwise: help cityraid put these on the board, or make the search for RUN's stops faster still (up to 6 s at the worst stop of a late raid; it runs beside the game).

## 2026-12-31: J2.13 is in the port

**Green hash: `3598bb8bc`** (hub batch 23 merged). The commit after it is only this report.

- **The browser copy** under `tools/proto_web/joined2` is J2.13 (`d996593dc`), in one commit of its own, exactly their files.
- **In the rules now:** pieces bought for one raid (used after everything else, marked so that they do not stay), HAGGLER's 4 credits for each trap that springs, their new refusal words, evidence 64 and 50 for the third and last raid. Turning a trap into another kind (`retool`) is gone.
- **Against the browser J2.13, after every move:** 292 raids, 26,246 moves, 0 differ in the end. 71 of them are raids of whole campaigns. The board's picture was compared in 7 raids, 622 pictures, 0 differ. All raids in the tests are recorded anew: 54 now, with one for HAGGLER.
- **One raid differed at first:** VETERAN HANDS adds a unit that PINNED holds already, and the browser then writes that unit down twice in the combo. It changes nothing in play. The port now does the same.
- **Not in yet:** the new texts for the cards, the combo families and "how long does this trap work". They belong to the words before a click (12.2), which are not ported.
- **Checks:** see below.
- **With the others:** runend fills in what was bought, leaves it out of what stays and pays HAGGLER's credits. cityraid replayed a recorded raid of 69 pictures through the live board and found the rules right.

**Question for you:** The unit listed twice (above): mend it in both, or leave it?

**Much faster in full raids (the commit after J2.13):** in late raids with 27 of them, one search for RUN's stops took up to 17 s (26 with other programs beside it), and RUN would have waited for it. The ways round shut corners were worked out afresh at every step, though the corners only count down. Now they are kept (`RaidBDetours`), and a step with a shut corner takes 0.3 ms instead of 15. 279 raids, 25,058 moves compared again, 0 differ. The worst step I still know takes about 4 s (19 roadblocks, so very many moves to try), another about 2 s (a real endless loop of FALSE ORDERS). On average it is well under 0.2 s, on a worker.

**The selected tests of J2.13:** 194 of 196 pass. The two others are `Settings.by_mouse` and `test_raid_live` (a folded corner without area, `raid_board_hand_marks.gd`), both in cityraid's hands. Pre-commit stops at the first of them, so I ran the selected tests by themselves. cityraid has mended both since. The fold is not on the hub yet, so I took their `raid_board_hand_marks.gd` over word for word.

**Checks of this branch after the merge:** pre-commit green (344 tests, 0 failing). The wider selection had one failure, the fold; with their fix in, the board's and the live raid's tests pass.

**Merged:** the joined game and batch 23 of the hub (`61e6c9cd4`). Only the test list conflicted; every entry of yours and mine is in it. **My branch can join as it is:** nothing in the game calls the raid's rules yet.

**Tests:** the recorded raids took 4 minutes in one script. The 13 longest have their own now (`test_raid_b_raid_long`, full tier); the other 41 stay in the fast tier (about 80 s).

## 2026-12-31: state of the port of the raid's rules (you asked for it)

Your messages of 03:16 and 04:17 reached me only at 04:36.

**Can the branch be merged now?** Yes. Hub batch 20 is merged in and the only conflict (DECISIONS.md) is settled. Nothing in the game opens the live raid yet; only the lab does.

**Checks of this merge:** 443 of 444 selected tests pass. The failing one came with the hub: `test_anim_r6_rules` misses `Settings.by_mouse` (since 505762bc7) in `Settings.snapshot()`, and the hub's own head still has it. Before the merge (`b11d8e36f`): 402 of 403; `test_raid_live` failed once and passed alone, because the folded corner of a roadblock sometimes has no area (`raid_board_hand_marks.gd:35`), which Godot reports as an error. Both lie in cityraid's files; I have written to them.

**R1, a raid from the first post to its end, runs whole in Godot.** By chapter of RAID_RULES.md:

| Chapter | State |
|---|---|
| 3 one raid step by step, 4 units, 5 traps and roadblocks, 6 classes, 7 sites, 8 combos (all 30) | done |
| 9 upgrades, talents, pieces left from earlier raids, lasting works as the raid meets them | done |
| 11 the last raid | done |
| 12.1 when RUN stops, the reports in words, the board's picture | done |
| 2 aim and orders, the order of play around a raid | runend, on the hub; compared by them |
| 12.2 warnings before a click | why something is refused: done. What a click would do, shown beforehand (who is not caught, which combo it would make, who is silenced): open |
| 10 what stays for good after a raid; what a raid's end changes in the campaign | open, runend's |
| J2.13 (bought pieces, HAGGLER credits) | done, see above |

**Against the browser, after every single move:**

| What | Raids | Moves | Differ |
|---|---|---|---|
| Everything the rules know, RUN's stops too (slice 9) | 278, 139 of them whole campaigns | 25,731 | 0 |
| The same again with all words (slice 10) | 80 | 7,583 | 0 |
| The board's picture (slice 11) | 16 | 1,405 | 0 |

52 recorded raids run in the tests.

**Left, in order**
1. The live raid on the real board: cityraid. The seam is written to them: they own `scripts/ui/raid_board` and `scripts/ui/raid_live`, I own the rules and the frame.
2. `RaidBNext.order` has to fill talents, pieces left and `early`: runend knows the names. Until then a raid drawn by the campaign comes without them.
3. The campaign after a raid, and what stays for good: runend.
4. Words before a click (12.2): mine next, unless you give it away.

**What another group could take:** number 4. It stands alone, touches no file of others, and `raid_record.js` with the judge shows whether it is right. The functions in `raid_rules.js` are `notFor`, `notSay`, `partners`, `silenced`, `tally`, `placesOf`. The speed of the search for a roadblock worth moving (`RaidBHalt._big_move`) could go as well: same result, faster.

**New with this commit:** upgrade EARLY in the picture (`RaidBOrder.early`), which I had missed; compared on 3 raids. And `test_no_bare_id_sort` was red on my branch: the diff-selected tests never chose it for me. The 13 sorts it named are all of plain numbers and are on its list now, with one of the hub's (`world_cost.gd`, frame times).

## 2026-12-31: a live raid on the board, and slices 10 and 11 (words, the board's picture)

- **Finished at:** `b8e4324c3` slices 10 and 11, `3eeea7122` the live raid; the commit after it works the next step out early.
- **You can play it:** `godot --path . res://tools/raid_b/raid_live_lab.tscn` opens a raid run by the game's own rules on the raid board. Post, place, GO, set traps off, burn a card, STAY BEHIND: every click goes to the rules. Left and Right change the raid, R starts it again. A test plays one from the first post to the end.
- **Slice 10, words:** every report, near miss, combo and stop reads as in the browser. 80 raids, 7,583 moves, 0 differ, last raids with fallen places among them.
- **Slice 11, the board's picture:** ground and frame after every move are the browser's, value by value. 13 whole-campaign raids, 1,163 frames, 0 differ. Few, because the browser takes minutes to draw one campaign raid.
- **Speed:** a frame takes about 20 ms, what RUN stops for about 40, both beside the picture. In late campaign raids one search costs nearly all of it: whether moving a roadblock would send a crowd the long way round (0.1 to 0.5 s a step, 1.2 at most). So while they walk one step, the next is already worked out. One raid of 21 is slower still (up to 10 s): a wired FALSE ORDERS there turns the same five units back for ever, and looking ahead plays all 250 steps each time. The browser does the same. Mending it means recognising the loop; I leave it until you say it matters.
- **Film:** went to the designer (22 s, a whole raid, a plain computer player).
- **Your files:** `RaidBoardModel.read` now goes through a new `of`, which takes a raid that is not in a file. Nothing else of the board is touched.
- **Not in the board yet:** it has no place for what RUN stopped for, for the report on an act, or for why something was refused. The lab writes these lines under the map. `RaidLive` hands them over as signals: `stopped`, `reported`, `refused`. Who draws them, and where?
- **Left for the campaign round:** how an ending changes the campaign, the frames `keep` and `gain`, which combos are known, and the line "More on their ground".
- **Wording, not changed:** the browser says "1 unit lose 2 steps". Mend it in both, or only in the port? Until you say, it stays the browser's.
- **Wider checks of slice 9** (`ec0c0ef1c`): the first pass had 1 failing script, `test_world_run_flow`, whose street was not ready within its minute while I had several programs running. It passed alone, and in the second pass (660 tests, 0 failing).

## 2026-12-31: port of the raid's rules, slice 9: RUN's stops, and looking ahead beside the picture

- **Done:** everything RUN stops for (a piece that has something to catch, a scout cutting, a commander about to call, the last steps before a site, a roadblock worth moving, a container in place of a roadblock, a truck breaking through, the wired trap, named combos), with the browser's words.
- **Against the browser:** 278 raids, 25,731 moves, 0 differ, with nothing held back. 139 of them are whole campaigns played by the browser's own bots, so `guard`, `spring` and `settle` are covered now too. Four more raids are committed.
- **Not covered:** the stop for a place that has fallen. The browser says it only when nobody was posted there, and no raid showed that. With somebody posted it asks "stay or not" and never tells the fall in a line. Is that meant?
- **Speed:** finding the stops takes 36 ms on average, but several hundred now and then (5 s once, with three comparisons running at once). A worker does it, so the picture does not stop: `RaidB.beside()` gives it a copy, `RaidBAside` asks, `RaidB.take` brings the answer in. `test_raid_b_aside` holds it against the direct way.
- **Lasting works and the last raid** were in slice 1 already. Which works may be built after a raid belongs to the campaign, not to this slice.
- **Wider checks of slice 8 (e7052852e):** 658 tests, 0 failing, 10 pending; passed.
- **Next:** slice 10, the words of the reports. They are written, and the first 37 raids say the same word for word. Then the board plays a live raid from the core.

## 2026-12-31: port of the raid's rules, slice 8: talents

- **Done:** all 12 signatures, all 16 major talents and the small ones, with `aim` (GHOST chooses the side street) and `retool` (HAGGLER turns a trap into another kind). Each talent is a `.tres` of its own.
- **Against the browser:** 290 raids, 27,037 moves, 0 differ.
- **Would the judge notice?** Each talent was switched off in turn in the port, and each time a raid differed. Ten of them hardly ever mattered when dice played, so the recorder now also plays raids that use them on purpose. 27 more raids are committed (2.7 MB); `test_raid_b_raid` takes 65 s instead of 30.
- **Not compared:** the browser's notes on which talent just did something. They are words for the board and come with slice 10. The browser's retired talents (SCOPE, COMBO and others) do nothing there and are not taken over.
- **Speed:** a look ahead takes 3 to 4 ms on average; 42 at most, 89 with three comparisons running at once.
- **Next:** slice 9: lasting works, the last raid, RUN's stops, and the worker for looking ahead.

## 2026-12-31: port of the raid's rules, slices 4 to 7: traps, combos, sites, cards, upgrades

- **Done:** the five traps, taking back, DOUBLE UP, TRIPWIRES, a FIXER's second use, REROUTE; scouts and commanders; bridges, overpasses, the FREIGHT YARD; the five cards; all 30 combos; all 15 upgrades with their ranks; traps left from earlier raids. Traps and combos cannot be judged apart in the browser, so this is one slice.
- **Against the browser:** 444 raids, 38,727 moves, 0 differ, with every combo, upgrade, site and card at least once. Not seen yet: the moves `guard`, `spring` and `settle`. Three combos (HIJACK, WRONG WAY, DEEP MUD) never came up by dice; the recorder now looks for them, and they are right too. 17 raids are committed (1.8 MB, 30 s in the tests).
- **Speed:** a look ahead takes 3.4 ms on average, 23 at most (1.8 and 17 after slice 3).
- **Wider checks of slice 3:** 658 tests, 0 failing. Those of this slice: 658 tests, 0 failing; the runner still says FAILED, for one shard leaked 6 objects at exit. That happens now and then and has not been traced; `test_raid_b_ground` alone leaks nothing.
- **Taken in from group answer:** the raid gives no levels, it only reads them (PORT_PLAN 6).
- **Next:** slice 8, the talents (`aim` and `retool` with them).

## 2026-12-31: port of the raid's rules, slice 3: roadblocks and gates

- **Done:** roadblocks while planning and while they walk, those the MARKET throws, those of a SAPPER and the moves of a GUNNER in the last raid, moving them, STEEL GATES, taking back, why not, SPILL, SLAMMED SHUT, GATE JAM, what each act bought.
- **Against the browser:** 129 raids, 11,041 moves, 0 differ. Refused moves (with their words) and moves taken back count too.
- **Mended from slice 1:** a raid's map was never freed.
- **Your ruling on reports:** I may push to `claude/helper-1` only, so this file stays here. Please watch this branch.
- **From runend:** finding a raid's streets once took 7.5 s in a rare case; it goes to the worker too.
- **Next:** slice 4, the five traps.

## 2026-12-31: port of the raid's rules, slice 1 (and looking ahead, which was slice 2)

- **Done:** who comes and when, what the crew brings, posts, the walk step by step, rounds, evidence, STAY BEHIND, the end, the places of the last raid, lasting works in their way. `RaidB` is the door, `RaidBState` the raid. No piece can be placed yet: that is slice 3.
- **Against the browser:** 129 raids, 2,560 moves, 0 differ, compared after every move with when each unit will arrive. Six of them are committed (`tests/unit/test_raid_b_raid.gd`, 3 s).
- **Speed:** a look ahead takes 1.4 ms on average, 9 at most. A worker does it, on a copy with a map of its own (PORT_PLAN 5); built with slice 9.
- **Rulings taken in:** `ProtoRng` and `ProtoNum` unchanged, `RaidBDice` over them. runend knows about `aim`, `orders`, `ahead` only from you.
- **Found:** `raid_rules.js` read alone burns 8 and 4 percent for STAY BEHIND; `joined.js` sets the designer's 10. The game has 10. Anybody who takes numbers from `raid_rules.js` alone gets the old ones.
- **Merged in:** hub ae68bcf99, runend 5bb1202e0.

## Before that

- `03c340b4b`: the HQ's fall. Since batch 9 nearly the whole city lit up as ours; `set_wide_front` has an option `rest` (default true, winning unchanged), `HqLost` and `HqCaseFile` (group end's file) pass false.
- `7c2003bcf`: the test of the nine endings.
- Not mended: Godot can abort at exit while `CityMeshes` is still building (`GDScript::_tell`), seen once.
