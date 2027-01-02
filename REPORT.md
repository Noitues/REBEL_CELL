# Report: fight (newest first)

## The fight late in the game (evening 35, points 4, 11, 17, 20): `d1f922594` on `claude/helper-fight`

Base `0ba4a5a98`. Wheel, colours, places, hub and background are untouched, and so is every hand of up to five cards.

**4 A long hand.** From six cards on the hand takes the whole way from ENERGY to SEND IT, and each card wears its cost and arrow closer to its own picture. From eight on the cards are a step smaller: 88 % at 8, 71 % at 10.
- Every card shows its cost, picture, arrow and name at rest. The test measures every card with a kit face, in the worst order, for 6 to 10 cards.
- OVERDRIVE's name hangs out to the right on its face. In a long hand it comes to the middle.
- Pointed at, a card is as large as in a short hand. Where two cards overlap, the nearer one hears the mouse.
- At ten cards the names are small. They read, and pointing enlarges them.
- Pictures: `pairs/late_hands` (6, 8, 10; left before, right now), `states/late_hand_06`, `_08`, `_10`.

**11 ENERGY.** Energy above the three dots has a small dot each, in a second row. 8 / 3 is three large and five small. Same pictures.

**17 Why not.** A few words in our marker on a strip of tape, over the card they are about: NOT ON THIS WEDGE, NOT ENOUGH ENERGY, YOUR WEDGES ONLY, SEALED: NOTHING GETS IN, and so on.
- It is said on picking up when no wedge lights up: NO WEDGE FOR IT, ALREADY IN PLAY. A card for the whole wheel (BREACH) says ANYWHERE ON THE WHEEL.
- The guided fight says none of this on picking up; its own words say where.
- Picture: `pairs/late_reasons`.

**20 BARRIER.** Beside a needle the word turns along the rim to the free side. The right one also ends before the boss's sheet now; it lay on the A of AUTOCLAVE. The test takes all twelve places with one to three needle tags. Picture: `pairs/late_barrier`.

**Tests:** new `test_fight_late` (8). Wide run, 44 groups: one failure, `test_playtest_tools`, which needs Windows (known).
- One group ran into my 50-minute limit in its last script, `test_raid_walls`. Run alone to the end it passes, 51 of 51.
- **For the raid board's group:** `test_raid_walls` takes about 22 minutes on this machine; the manifest says 3 seconds and "fast". It is as slow on `0ba4a5a98` without my change (not finished there after 9 minutes, same pace).

**To take the pictures again:** `tools/fight_lab/hand_lab.tscn -- --out=<dir>`. Four old pairs (shop_x, shop_y, fight_turn_2_x, fight_turn_2_y) left the folder to stay under 15 MB.

## Hub 33 is merged, ONE HAND is on the fight and the shop, and the price table: `8363e0d80` on `claude/helper-fight`

**Merge:** `4e4bc53d4` by name. Conflicts in seven files, both sides kept (your `plainStart` / `raidsFrom` / `_fw_seed` / uniques, my `firstEliteHp` / `cardChanges`).

**ONE HAND, my lines of its table**
- Fight: FREE LOSSES 21 px (was 17), ENERGY 22 px with an ink rim, the keys under the hand 21 px. CONTINUE is **NEXT**, pink, 66 px.
- Shop: **LEAVE is white**, the rainbow is gone. The open deck's blue CLOSE is a white **BACK**. The clerk's paper is at least 21 px. RUN HEALTH is INTEGRITY. ISSUE and "uncommon" were already gone.
- Still open from the table: the tags round the wheel (ATK, VIR, AMP). I left them, because you closed the look of the fight. Say so if you want them larger.
- Pictures: `states/turn_1_hand`, `states/victory`, `states/shop`.

**An implant's price:** I find no struck price in the shop any more. An implant hangs on the same tag as the stickers, which went grey instead of struck in `2b36451e7`; firstnight played batch 30, before that. Picture: `states/too_dear` ($32 with $14 in hand). If firstnight still sees one on batch 33, I need the page.

### The five weak goods at $18, $12 and $9 (paper only, nothing changed)
MOMENTUM, DEADLINE, AMPLIFIER, CARRIER, INCUBATE. 160 campaigns, 3 operatives, levels 1 to 3: 1440 streets; 867 of them reach a shop. The purchase is set up: the good is put on the first shop's board and is bought if the purse allows, nothing else is bought. Each is compared with the same street without it.

| | $18 | $12 | $9 |
|---|---|---|---|
| Can pay at the first shop, level 1 | 47% | 89% | 89% |
| Can pay, levels 2 and 3, nothing spent before | 100% | 100% | 100% |
| Can pay, all levels, only with what this street brought | 37% | 77% | 78% |
| Run ends with one of them, if it is bought whenever it lies there, level 1 | 5.6% | 9.2% | 9.2% |
| The same, all levels | 10.8% | 12.0% | 12.0% |
| Streets won where a shop was reached (88% without) | -0.6 ±1.3 | -0.2 ±1.5 | -0.2 ±1.5 |
| The same, level 1 (77% without) | +0.1 ±1.9 | +1.4 ±2.9 | +1.4 ±2.9 |

- **A lower price does not make them good buys.** No price moves the share won by more than chance. The five do not differ from each other either.
- **$9 does nothing that $12 does not.** At the first shop almost nobody has between $9 and $12.
- **The board decides, not the price:** one of the five lies there in only about one run in eight.
- **$12 has one real effect:** at level 1 nearly twice as many can pay. That is a choice more on the first evening, not more wins.
- **My advice: leave the price at $18.** If they should be worth buying, they need a stronger effect, as CAPACITOR got.
- Not measured: what else the money would have bought, and what such a good is worth on later streets, where it stays in the deck. Having one from the start was worth +1 to +3 (my last table).
- To repeat it: `lab/price_of_five_lab.patch`, `lab/armsP.json`, `lab/ptab.py`.

**Tests:** wide run of 44 groups, green but for `test_playtest_tools`, which needs Windows.

**Next:** nothing open on my side but the two lines above (tags round the wheel, firstnight's page).

## Both decisions are built: `ef59471c1` on `claude/helper-fight` (two commits on `2b36451e7`, which you have in 33)

Hub 33 was not out when I pushed, so this is not merged with it yet.

**1 First street.** Elites and racks have 2 less health on each wedge on the first street of a campaign. From the second street on, and for later recruits, nothing changes. One number: `first_street_elite_hp` in `fw_seam_config.tres`. The wheel shows the smaller numbers from the start.

**2 The eight goods.** They cost 0 and draw 1. CAPACITOR also gives 1 energy each turn, DEEP SCAN 1 card each turn, SIDE EFFECT deals 2. One switch: `card_changes`; the numbers and words are in `fw_card_changes.tres`. Pictures: `states/shop_eight`, `states/shop_eight_book`.

**Measured first, as you asked:** exactly this mix, one of the eight in the deck, levels 1 and 2, the same 360 streets each. Each difference is right to about 2.5 points.

| In the deck | Streets won | Against none |
|---|---|---|
| none of them | 62% | |
| CAPACITOR | 78% | +16 |
| SIDE EFFECT | 71% | +9 |
| DEEP SCAN | 68% | +6 |
| MOMENTUM | 65% | +3 |
| DEADLINE | 65% | +3 |
| AMPLIFIER | 65% | +3 |
| CARRIER | 64% | +2 |
| INCUBATE | 64% | +1 |

- **Your limit of 70 does not fit these streets.** It was the deck without any of the eight in my first 112 streets; over 360 streets that deck wins 62%. I took your sentence as meant, "worse than not having it". None of them is, so I built all eight.
- **Five of them are only as good as not having them.** They are no longer a trap, but at $18 no good buy either. If you want more, a lower price would be the next thing to try. I changed no price.

**Your conditions**
- **New campaigns only:** two added keys in the save, `firstEliteHp` and `cardChanges`, no new format. Without them a campaign has neither. One save recorded with the code from before is added (an elite on the first street, CAPACITOR in play) and replays unchanged.
- **Export and golden runs:** untouched. The changes lie over copies.
- **Words and faces:** each text is one or two short sentences; the sticker shows 0, SIDE EFFECT a 2.
- DECISIONS has the figures, GDD 4.3 the rule.

**Files of other groups, one or two lines each** (the stickers need to know the campaign): `b_stage.gd`, `b_event_page.gd`, `b_dossier_screen.gd`, `sticker_sheet.gd`. At a merge: `BRewardSticker.setup` has a fifth, optional argument; leave it in.

**Tests:** the wide run is green but for `test_playtest_tools`, which needs Windows. The schema check is green.

**Next:** name me hub 33 and I merge it, with ONE HAND where it is in there.

## Stronger goods for the shop, and level 1: the table (nothing changed)

**In short**
- **Level 1:** yes, it is the first evening of every campaign, and it is the hardest. One number helps: **on that first street, elites and racks have 2 less health on each of their wedges.** That lifts it from about 43% to about 60%.
- **Stronger goods do not reach your 8 to 10 points.** With eight goods made much stronger, buying sensibly is worth **+4 ±1** over buying nothing; today it is +2 ±1.
- **What is taken after a fight decides, not what is bought:** taking sensibly is worth **+13 ±2** today, and +20 at level 1.

### Correction to my earlier table
I had reported that buying makes no difference. Two things were wrong with that:
- The bot looks one turn ahead, so it never played powers, energy or extra cards. About 30 goods were dead cards to it, and "the dearest first" bought mostly those. It now plays them when it draws them.
- The result hangs on the campaign: level 1 was 36% in one set of campaigns and 48% in another. So everything below compares the same streets with each other.

### 1 How one buys and takes: share of streets won
75 campaigns, 3 operatives, 4 levels: 900 streets per row. In brackets: the difference to the first row.

| | Level 1 | 2 | 3 | 4 | All | Bought |
|---|---|---|---|---|---|---|
| Buys nothing, takes the first | 48 | 76 | 91 | 94 | **77** | 0 |
| Buys the dearest first | 40 | 73 | 88 | 96 | **74** (-3 ±2) | 3.7 |
| Buys sensibly | 47 | 80 | 93 | 97 | **79** (+2 ±1) | 0.9 |
| Takes sensibly, buys nothing | 67 | 96 | 99 | 100 | **91** (+13 ±2) | 0 |
| Both sensibly | 69 | 94 | 99 | 100 | **90** (+13 ±2) | 0.9 |
| *With the 8 stronger goods:* buys sensibly | 51 | 80 | 97 | 98 | **82** (+4 ±1) | 1.2 |
| *With the 8 stronger goods:* both sensibly | 71 | 98 | 100 | 99 | **92** (+15 ±2) | 1.3 |

"Sensibly" = by a list of how much each sticker helped in a test of its own, made on other campaigns than these. "Bought" is the running average per operative over the four streets.

### 2 The eight goods
All are rare powers at $18. They are weak for one reason: they cost a card and an energy, and the fight is over before that pays. Levels 1 and 2, about 112 streets each, the same ones; **without any of them: 70%.** Each figure is ±4.

All eight would **cost 0 and draw 1 card when played**, and also:

| Good | Now | Would | Won now | Won then |
|---|---|---|---|---|
| CAPACITOR | Unspent energy carries over | and +1 energy each turn | 60 | 79 |
| MOMENTUM | FOLLOW-UP gives two more actions | three more | 59 | 74 |
| SIDE EFFECT | Each status on a corp wedge deals 1 | deals 2 | 64 | 74 |
| INCUBATE | Virus on corp wedges does not fade | grows by 1 each turn | 62 | 73 |
| CARRIER | A breaking wedge passes its virus on | passes it on +1 | 63 | 73 |
| DEADLINE | Late actions +1 | +2 | 61 | 73 |
| AMPLIFIER | Your statuses +1 | +2 | 65 | 73 |
| DEEPSCAN | Shows where the needles land next turn | and 1 more card each turn | 59 | 70 |

- **The bigger number alone** gave CAPACITOR 19 points, DEEPSCAN 10, SIDE EFFECT 8 and the other five 4 or less (±6). Cost 0 is worth about 9 points, drawing a card 2 to 4 more.
- **Today each of them makes the deck worse** than not having it, by 5 to 11 points.
- Good as they are, leave them: WIDEBAND, FOCUS, REFLECT, OVERDRAW, BLAST, NUDGE, BELT, BATTERY, MARK.
- Left out: SOLDER, LIFELINE, FEEDBACK. They stay at or under 70% even so.

### 3 Why level 1 is so hard
- The deck is the bare starting one, there is no talent and no implant. At level 2 one street's stickers, its implants and a talent are there: 76%.
- Most are lost in ordinary fights, above all FIREBREAK (44 of 263) and SEPSIS (21 of 264). But an elite or a rack is lost more often when it comes, up to 8 of 19 (ISOLATION).
- By operative: GUNNER 38%, FIXER 47%, HACKER 52%, SAPPER 54%.

| One number, first street only | 60 campaigns | 75 others | Together |
|---|---|---|---|
| As it is | 36 | 48 | **43** |
| Elites and racks: 1 less health per wedge | 48 | 57 | **53** |
| **Elites and racks: 2 less** | 57 | 62 | **60** |
| Every fight: 1 less | 69 | 68 | **69** |
| Enrage 2 turns later | 52 | - | - |
| One more signature sticker in the deck / two | 47 / 56 | - | - |

A player who takes sensibly stands higher than this bot: 67% at level 1 already without any change.

### What I would do
1. Level 1: elites and racks 2 less health on the first street of a campaign.
2. The eight goods: cost 0 and draw 1, and the "Would" column only for CAPACITOR, DEEPSCAN and SIDE EFFECT. That is one rule instead of eight, and it takes away the trap that the dearest ware harms. I have not measured this exact mix.
3. Not chase 8 to 10 points in the shop. A street brings about one good purchase into a deck of 12 to 25 cards, so single goods cannot carry that much.

### For you to decide
- Shall the first-street help also hold for a recruit's first street later in the campaign? I measured only the first of a campaign.
- Which of 1 and 2 shall I build?

**How far to trust it:** this is a bot that looks one turn ahead and plays powers on sight, not a player. The order of the goods is firmer than the figures. To repeat it: `lab/` on this branch (a patch on `b18919c40`, lab only).

## Your six last things are built: `2b36451e7` on `claude/helper-fight`, one commit on `698f7e752`

| Point | Now |
|---|---|
| 1 tally | Nothing at one turn, strokes from two on (`states/jammed`) |
| 2 virus and its number | White edge on our wedges (`states/turn_2_hand`) |
| 3 VICTORY | Under the wheel, centred on it, covers no wedge. No shine runs over CONTINUE (`states/victory`) |
| 4 shop | What is too dear stands in the dark: sticker, spray, tag and the chip on the right. The grey price can still be read (`states/shop`, $14) |
| 5 page | "won in N turns" is gone; only "2 health lost" when there is any. A sticker with a spray has a wider white rim (`states/page_hurt`) |
| 6 turn 1 with cards | `states/turn_1_hand` |

**In the dark, not see-through:** at half transparency the layers of a sticker showed through each other.
**Tests:** the fight, page, shop, tag and lint groups: green. I did not repeat the wide run for this commit; it was green on `698f7e752` and only drawing changed.
**ONE HAND** (raid package 4): its sizes for FREE LOSSES and ENERGY, and CONTINUE as NEXT, are not in here. I take them from the hub once it is there.

**Still running:** the table for stronger goods and level 1.

## The critic's small points are built: `698f7e752` on `claude/helper-fight` (for 32 if it still fits, else 33)

It lies on `b18919c40`, still on the hub as of batch 30. One commit.

| Point | Now |
|---|---|
| Turns jammed | One small red stroke for each turn under the struck picture, no figure and no chip (`states/jammed`: 1, 2 and 3 turns) |
| Struck pictures | The stroke is about half as thick |
| x2 at the top needle | Whole |
| Orange scribbles | Lines at 60%. The "+1" of helping wedges near the hub are gone: the new number already counts them in |
| Two figures in a wedge | The new number stands where the old one stood; the old one is small and struck beside it. A status on its way is its picture alone, how many is on the right button |
| Dark smudges | **They were a bug:** the shadow of the virus picture, whose picture was never drawn, with a bare number beside it. Now the picture is there and the shadow is gone |
| Tags under needles | About a fifth larger |
| VICTORY | The strip lies under the wheel and past its edge at the left, the whole wheel can be seen; 12:0 is 1.7 times as large; CONTINUE about a quarter larger |
| Page | A spray beside a neighbour is narrower, not cut. One line at the left: "won in 2 turns, 2 health lost" (`states/page_hurt`); the heart beside the wheel is gone |
| REROLL | "You have $N" is gone. **It needs your b_game.gd from 32**: without it nothing on the page says what the cell has |
| Shop | Too dear: the price is grey, not struck. The sprays on the dark board are much lighter (gold instead of brown) |

**Pairs:** the old side of every pair is now `b18919c40`, same seed, same moment. New are `fight_y`, `fight_turn_2_x`, `victory_x`, `page_y`, `shop_x`. Older films made room for them.

**Tests:** wide run, 43 groups on `698f7e752`: green but for `test_playtest_tools` (Windows only).

**Still running:** the table for stronger goods and level 1. It comes as the next entry.

## For batch 31: `b18919c40` on `claude/helper-fight`: the fight, VICTORY and the page after it, with your seven points of 18:43

It lies on the hub as of `3aed80c93` (batch 30, merged plainly; the clean-up script was not run). It replaces `45b89fb3b` of the entry below; what that entry says still holds but for the points here.

| Your point | Now |
|---|---|
| 1 one rule for all wedges | A number = it acts, "1" too. Quiet at rest, full under a needle. A red stroke = jammed, and no number beside it any more. **On the page's small wheel there are no numbers at all:** the critic's plan takes them off the won wheel, so nothing there can be misread |
| 2 jam | The stroke; the small JAM chip only when it outlasts this turn, with the turns left after it |
| 3 VICTORY | On its strip above the hub, clear of the score |
| 4 the page | Health lost: a small heart and the number beside the wheel (`states/page_hurt`). One figure for credits, what was stolen; the runner's card shows none then. So that nobody pays blind, pointing at REROLL says "You have $N." |
| 5 black disc | The hub is dark blue, on the page and at VICTORY. In the running fight it is black as approved |
| 6 shop | TAKE out of reach is darker |
| 7 too dear | The cost is red, the rest of the sticker fades |
| SKIP | Goes on at once |
| POWER hack | At no site of a new campaign |

**What the POWER hack changes:** the site that would have had it gives no hack. Four of the five chains have one now and the HQ still wants three, so the choice of chains is a little narrower. The save says `powerHack` (an added key, no new format); a campaign begun before keeps its hack.
**Uniques:** the sentence about max health is not shown any more (raidend's text is in).
**The first arrow's line in the guide:** I left it to firstnight; their anchor from batch 30 is unchanged.
**Level 1 again:** 39% for the bot that buys and takes what fits its deck, 35% for the one that only buys so, 33% for the dearest first, 36% for the one that buys nothing. 108 streets each, so these are the same within chance. The table over all levels is in the entry below.

**Pairs:** `victory`, `page` and `shop` have the newest picture on the new side; the sides and the key are as in the entry below. `fight_turn_2_x/_y` is the running second turn with red needles that you asked for. Both `fight` pairs were taken before points 1 and 2; only the jammed wedges look different since (`states/jammed`). At the top right the old side has the old buttons.

**Tests:** wide run of all groups on `194feb741`: green but for `test_playtest_tools` (Windows only). After it one commit (the heart's size); the tests of the page, the card and the wheel were run again: green.

**Open, nothing waits for it:** stronger goods for the shop: a proposal as a table with bot numbers before anything is changed? Shall another site get a hack in the POWER one's place?

## The critic's points are built, batch 30 is joined, pairs X / Y are there: `45b89fb3b` on `claude/helper-fight`

**The ten rows:** `7db1eef1c` holds all ten, and it is in batch 30 already. `45b89fb3b` lies on top of the hub as of `3aed80c93`.

**Pairs** (`films/pairs/`, 1920x1080, no captions, same seed and same moment): `fight_x/_y`, `fight_turn_2_x/_y`, `victory_x/_y`, `page_x/_y`, `shop_x/_y`. The side of the new one changes from pair to pair; the key is the last line of this entry, please do not hand it to the critic. Single states of the new one in `films/states/`: `too_dear`, `under_pointer`, `page_told`, `defeat`. The pairs were taken before I joined batch 30, so both sides have the old buttons at the top right; the states (but `defeat`) have the new ones. The old `pair_*` files, `round3` and `netrun_sheet` are deleted for room.

### What was built
| Point | Now |
|---|---|
| A1 hand | 150 px, 180 under the pointer. One number at the top, the cost in cobalt; the key on a small grey cap under the sticker. Too dear: the whole sticker fades, only the cost stays; a click shakes the energy pips |
| A2 tags | Always to be seen under the three needles, the others only under the pointer. THREAT words, type words and hover sentences are gone |
| A3 JAMMED | No word: a red slash through the action's picture. The pale red number beside it is how many turns it stays jammed |
| A4 health | 40 px in its box, no drip over it |
| A5 turn | Only on the calendar. The ring with the 6 and the arrow legend are deleted, with their pictures |
| B end | Room dark, numbers and signs leave the wheel, our colours lit; lost: they go out one after another. The word on a torn strip above the hub, the score stays in the hub. CONTINUE takes a click or key 0.5 s after |
| C page | Stickers 1.7 times as large, one line for the one pointed at, above REROLL. One figure for the credits, what was stolen in lime. Spray means rarity, on the page as in the shop: none on a common one |

**Found while looking:** at the start of a fight the hand could show plain dark plates with a name until the stickers were made. Now the place stays empty and the sticker appears when it is ready.
**Not perfect:** on the page a drip of the rare spray can touch the told line (`page_told`). It stays readable.

### The texts
Five changed at the source (`joined2/fw.js`), in the export's data and imported again; REGULATOR stays as it is, not offered. **One limit:** `replay_golden.js` cannot run on this branch, because the page it reads (`four_wedge.html`) is not in it. Instead: the import check passes, the port's golden fights are green in the wide run, and the prototype's own check is green in the part I ran (`check.js shape`, 3303 tests). Only the `line` field of five rows changed.

### Does a bot win more when it buys only what fits its deck? No.
Same 432 streets in each row, share of sites taken. "Fits" = the deck already has a sticker of that family (the basic ones do not count).

| buys | level 1 | 2 | 3 | 4 | all | health left | bought |
|---|---|---|---|---|---|---|---|
| all it can pay, dearest first | 33% | 78% | 79% | 91% | 70% | 24.3 | 3.6 |
| only what fits | 35% | 75% | 83% | 94% | 72% | 24.9 | 2.4 |
| only what fits, and takes what fits after a fight | 39% | 68% | 76% | 94% | 69% | 24.4 | 1.9 |
| nothing | 36% | 76% | 82% | 93% | 72% | 24.8 | 0 |

**The differences are too small to tell the rows apart: buying nothing does as well as any way of buying.** So by what you said the shop needs stronger goods, not more of them. The limit of this: the bot plays by a fixed script and does not play round a combination, so somebody who builds one may gain more. I changed no price and no goods.

### Second deletion
Out: the header's ring with its pictures, the arrow legend with its pictures, and two capture tools nothing called. **Kept, because they are used:** `raid_noir`, `RaidHoloLook` (city view, city shader, schema check), `RaidLook`, `BRaidPlaceModel` (raid marks, two tools, tests).

### Tests
Wide run of all groups on the joined state `b6ce0d104`: green but for `test_playtest_tools` (Windows only, fails here as always). After it one small commit (the empty places in the hand); the fight, card, sticker and stage tests were run again on that one: green.

### Questions, nothing waits for them
1. The hack that once gave a POWER card still says so in its text. Off the list, or a four-wedge sticker in its place?
2. Stronger goods for the shop: shall I make a proposal, as a table with bot numbers, before anything is changed?

Key (not for the critic), the new one is: `fight_y`, `fight_turn_2_x`, `victory_x`, `page_y`, `shop_x`.

## The ten rows are in: `7db1eef1c` on `claude/helper-fight`. And five pairs for the critics (their code is NOT on the branch yet)

**Please merge `7db1eef1c`, not 3bb48578f alone.** All ten rows hang on the one switch (`shop_goods`) and the one save value (`shopGoods`, an added key; **no format 16 is needed**). A campaign begun earlier replays as it was played, its first implants too, and has the new goods from loading on.

| Row | What it does now |
|---|---|
| 1, 7 | No implant UPGRADE after a netrun, no UPGRADE in the stash. CRATE pays its fallback, and its page says so beforehand |
| 2, 3 | The last rack of a tier 3 street gives the four-wedge offer, and beside it the old rule for uniques (three to choose from, one per campaign) |
| 4, 5 | SUPPLY LINES and the black market's buy roll the four-wedge offer. OPEN SOURCE: one more, after a reroll too |
| 6 | SELL and REMOVE take won or bought stickers only. REMOVE is a price tag on the sticker in the shop's open book, $10, rising as before |
| 8 | The POWER card is out. ARMOR: 2 health less on each of the HQ boss's wedges |
| 9, 10 | REGULATOR is not offered. Map, reward page, dossier and ARCHIVE show the four-wedge deck |

**One thing I added that my table had missed:** the hack KILL ("enrage later") did nothing in the four-wedge fight either. It now starts the boss's enrage 4 turns later, with the lever that was already there. If you do not want it, it is one line in `StreetSession._stolen_edge`.
**A text that now promises too much:** the hack that gave a POWER card still says so in its own words. Take it off the list of hacks, or let it give a four-wedge sticker? It gives nothing until you say.
**Uniques:** two of them still say "your max health is 3 / 4 lower" in their OLD text. In a new campaign that cost is not taken any more. raidend's change of their text prints "+ COST": when I join on it I will see to it that this sentence does not come back.

**Bot table** (same 432 streets in every row, dearest sticker first, share of sites taken):

| | level 1 | 2 | 3 | 4 | all | health left | bought |
|---|---|---|---|---|---|---|---|
| before | 44% | 75% | 87% | 96% | 76% | 25.7 | 4.0 |
| shop only (3bb48578f) | 35% | 71% | 83% | 92% | 70% | 24.6 | 3.8 |
| all ten rows | 33% | 78% | 79% | 91% | 70% | 24.3 | 3.6 |

**The campaign does not get easier; for this bot it is 6 points harder,** nearly all of that already with the shop alone. No price needs to go up. The bot takes the first sticker and does not choose, and it plays single streets, not the HQ boss: what ARMOR and KILL are worth is not measured.
**Tests:** wide run of 40 groups. Two tests still counted the old deck; changed to the new rule and green. `test_playtest_tools` fails here as always (Windows only).

### Five pairs, 1920 x 1080, same state, same camera, no captions
`films/pair_fight_*`, `pair_fight_turn2_*`, `pair_victory_*`, `pair_reward_*`, `pair_shop_*`, each `_before.jpg` and `_after.jpg`. The shop's two show different goods, because they sell for different decks. Before = ff5542b7a for the shop, 3bb48578f for the rest.

Built as planned: larger hand and cost, white ENERGY and FREE LOSSES, no legend, no ring, no ATK / DEF words, no JAMMED words, their action numbers only under a needle (the others while the mouse is on the wedge); VICTORY over a dark wheel with nothing else in the way; the reward page.

**Different from the plan:**
- The hand is 168 px, not 180: at 180 one sticker's sign touched the next one's cost.
- THREAT went and the tags AMP / VIR stayed (the plan had it the other way round). The red needle already says "threat"; the tags say what is added.
- The stickers on the reward page are 1.7 times as large, not twice: at twice their sprays ran into one another. A common sticker's spray is grey.
- Not built: the red cost on a sticker that is too dear (it stays grey), and the guide's line for the first arrow. Both can follow after the critics.

The code of the pairs waits here, tested in 25 scripts; I put it on the branch when you say which points stay. `slice1_run.mp4` left this folder to keep it under 15 MB.

**Still open with you:** the six text changes further down (your yes), and raidend's hash to join on.

## Plan for the critics: the fight's readability, VICTORY, the page after a fight (nothing of it is built yet)

Your messages of 15:30 to 16:08 are read. **The ten rows: I build all of them now, under the one switch.** Please merge only the hash that has them all, not 3bb48578f alone: both use one save value, and a save made in between would replay differently. My save value is an added key, so it needs no format 16; I join on raidend's hash when it is there.

### A. The fight. Wheel, colours and places stay; only size, contrast, and what is shown when
What a player has to know before SEND IT: what do my stickers cost, what can I pay, which wedges are mine, which of them are about to change, and what does the corp do to me.

| Now | Planned |
|---|---|
| **Hand:** stickers 136 px in a 1080 frame, RAM cost about 20 px high, name hard to read | 180 px, same row, same middle; they may overlap at their empty corners. Cost and play sign grow with them. The key number (1 to 5) in the corner goes: it sits on the cost and reads as a second price |
| **Too dear:** the sticker goes grey | stays grey, and its cost turns red |
| **Arrow legend, top right** | away in every fight. The first time a forecast arrow of a kind is on the wheel in the guided fight, the guide's own line says what it means |
| **ENERGY 3 / 3,** 15 px, grey | the pips twice as large, the number beside them in the pips' yellow, the word ENERGY in white |
| **FREE LOSSES,** 12 px, grey | the word at 20 px in white, the shields a third larger, on the same plate |
| **Every wedge:** action number, health, a short word (ATK, DEF, STS, HEAL), signs, on a jammed one JAMMED **and** the jam sign with a 1 | the short word goes (the picture says it). JAMMED goes, the sign stays. **Action number:** always on your wedges and on corp wedges under a needle, on the other corp wedges only under the pointer, for those do less. **Health:** always, but a wedge whose health changes has it large with the new number, the others small |
| **THREAT** three times, with two tags each (AMP, VIR) | THREAT stays (it is what comes at you), the tags only under the pointer |
| **6 : 6 in the hub, 6 in the ring at the top left** | 6 : 6 stays. The ring is the number of wedges still to take: the same fact again, so it goes. **Please check this one:** it is the only thing that disappears for good |

I am least sure about the corp's action numbers. If critics miss them, they come back at half strength rather than under the pointer.

### B. VICTORY
Now the word lies over the middle of a wheel in full colour, CONTINUE lies on a wedge, the hand and SEND IT are still there. Planned: the hand, SEND IT, the energy and the needles' tags leave with the last hit; the wheel stays where it is and goes dark, only the wedges you took keep their colour; the word stands in the upper third, clear of the hub, once, large; CONTINUE at the bottom where SEND IT was. DEFEAT the same, with the corp's wedges lit.

### C. The page after a fight
Now: a form on the left (three rows), three stickers of 100 px on the right, REROLL under its own price, a bright room behind. Planned:
- **Right page:** the three stickers twice as large over the whole page. All three with a spray in the colour of their kind (now only rarer ones have one). REROLL is a price tag like in the shop (word and price in one), at the foot of the page.
- **Left page:** this fight instead of a form: the machine's name as its sticker, and under it the wheel as it stood at the end, small, as a print stuck in with tape. Below it one line: what was stolen, in green. Turns and integrity lost go.
- **Behind:** the room dark, at about a third, the same as behind VICTORY, so both are one moment.

### D. The shop
Built and pushed (next entry). The pair for the critics comes with the pairs of A to C: same state, same camera, 1920 x 1080, separate files without words on them. The shop offers and mentions no weapon, trait or max health.

## The shop sells for the fight (`3bb48578f`): done. Bot table, picture, list of texts

Picture: `films/shop_new.jpg` (the real room; below it the page after a fight, which is next).

**The rule** (`fw_seam_config.tres`: `shop_goods`, on): three four-wedge stickers, rolled from the campaign's stream with an elite's odds (30 / 45 / 25, as the old shop had the richer row), $8 / $12 / $18 by rarity as today. A bought one is in the next fight's deck. UPGRADE, CALIBRATE and REMOVE are gone and refused by the rules; so is the implants' UPGRADE **in the shop** (your row 1; the page after a netrun still has it until you decide).
**Saves:** an added key, `shopGoods`; **no new format number is needed**, 15 stays free. An old save replays as it was played and has the new shop from loading on. If it stands in a shop at that moment, that shop has its implant and MED PATCH but no stickers.
**The looks, your six points:** TAKE everywhere; UPGRADE gone; three stickers of more than twice the size fill the board; the hatch has a frame in every place; the sentence is gone, a grey price with a red stroke says it; tag and TAKE are one button. The book on the counter shows the deck that is played.

**Bot table.** 36 campaigns x 4 classes x levels 1 to 4 = 432 streets a row (426 compared, the same in all rows). Share of sites taken:

| Shop, and what the bot buys | level 1 | 2 | 3 | 4 | all | health left | stickers bought |
|---|---|---|---|---|---|---|---|
| before (old deck), dearest first | 44% | 75% | 87% | 96% | 75% | 25.6 | 3.9 |
| now, dearest first | 35% | 71% | 83% | 92% | 70% | 24.6 | 3.8 |
| now, cheapest first | 32% | 77% | 86% | 91% | 71% | 24.7 | 4.0 |
| now, one a shop | 36% | 72% | 83% | 95% | 72% | 25.1 | 1.9 |
| now, nothing | 40% | 71% | 82% | 92% | 71% | 24.3 | 0 |

How to read it: **"nothing" wins as often as the rows that buy**, so the shop's stickers neither help nor hurt this bot. The 4 points between "before" and "nothing" cannot come from the goods (neither changes the fight's deck); the new roll takes other dice, and that is about the size of chance here. Limits: the bot looks one card ahead, buys by price and never by what fits its deck, so it says nothing about a player who chooses. It does say that the shop is no shortcut to winning. Lab: `tools/fw_lab/shop_goods_rates.gd`.

**Tests:** wide run (40 groups), 1 real failure (a list still named two gone moves), mended and run again green; `test_playtest_tools` fails here as always (Windows only).

**Texts with code words (your point 6). The cause was larger than brackets:** every implant was described by its text for the OLD fight (SNAP NUDGE, but also CHAIN REACTOR "+1 energy for each segment you take", which is not what it does now). The four-wedge row of each implant has its own true line, so all implant papers show that now, without touching a generated file. What is left has code words in the four-wedge lines themselves. Old to new, **not changed yet, for your yes**; source `tools/proto_web/joined2/fw.js` and its export data, then export and import again:

| Where | Old | New |
|---|---|---|
| DEEP WELL | Skip a card reward: the next fight starts with +2 energy (fight input: enBonus). | Skip a card reward: the next fight starts with +2 energy. |
| DOSSIER CHIP | The first corp wedge under a needle each fight gets 1 MARK (checked at the fight's start and each time the wheel turns; several: the first clockwise from the top needle). | The first corp wedge under a needle each fight gets 1 MARK. |
| LIVE WIRE | The first wedge you take each turn acts at once (as the power card BREACH does for every wedge). | The first wedge you take each turn acts at once. |
| LONG ARM (talent) | The signature's reach is +1 (see sig_reach). | Your signature reaches 1 further. |
| EXTRA MAG (talent) | The signature's number is +1 (see sig_number). | Your signature's number is 1 higher. |
| REGULATOR | The free-card limit does not exist in four-wedge. | none: not offered any more (row 9) |

Whether the lines of the two talents are drawn anywhere I have not checked. The texts of the targets (`CFG.execHp` and so on) and of the wedge states are not shown on any page I found. The old cards' texts ("Partners: ...") and the old implants' go with the old fight; I leave them.

**Waiting for you:** the ten rows of the deck table below, and the six texts above. **Next, without waiting:** the still of the fight before / after for the critics' points, then VICTORY and the page after a fight, then the second deletion commit.

## The deck fault: every place that touches the old deck (read in the code at ff5542b7a, live settings of a new campaign)

**Your larger worry is not so: the stickers after a fight reach the four-wedge deck.** `card:` puts them into `op.fw_cards` whenever the page comes from a four-wedge fight, and `FwStreetAdapter.loadout` reads them. REROLL and PACK RAT's second page roll the same table.

| Where | What it gives or changes | In the four-wedge fight |
|---|---|---|
| Page after a fight, elite, rack: stickers, REROLL, PACK RAT | `op.fw_cards` | **works** |
| Implants (elite, stash, events, shop, HQ page) | `c.imps` | **works**; two exceptions: REGULATOR has no effect there and is still offered; an implant UPGRADE (next row) |
| Implant UPGRADE (shop, page after a netrun) | `c.imp_up` | **no.** No fight reads it, the old one did not either |
| Shop: stickers | `op.deck` | **no** |
| Shop: UPGRADE, CALIBRATE, REMOVE | `op.deck` | **no.** The engine knows no upgraded sticker |
| Shop: MED PATCH | run health | **works** |
| Page after the last rack of a tier 3 street, once per campaign ("boss prep") | a POWER sticker into `op.deck`, **in place of** the four-wedge offer | **no**, and it costs the player the real offer |
| Uniques | read from `op.deck`, their cards do come into the fight | fight side **works**, but nobody can win one: the old separate roll is off, and the four-wedge tables hold none. Only the old tables (SUPPLY LINES' first page, the black market) still can |
| Doctrine SUPPLY LINES: a sticker before the first room | `op.deck` | **no** (except a unique) |
| Doctrine OPEN SOURCE: one more sticker to choose from | asked for, but the four-wedge offer always rolls 3 | **no** |
| The other ten doctrines | raid, HQ, crew, Heat | **not concerned** |
| Event BLACK MARKET: buy a sticker for $8 / sell one for $5 | `op.deck` | buy: **no**. Sell: gives money for a sticker that never comes up |
| Event CRATE: one of its four outcomes is an upgrade | `op.deck` | **no** (credits, Heat, implant work) |
| Stash: UPGRADE | `op.deck` | **no** (heal and implant work) |
| HQ boss hacks: "1 POWER card" and "boss integrity -2" | `op.deck`, the old boss | **no**, both |
| Heat 50 and the HQ's Heat make the corp's wheel tougher | the old fight only | **no**: Heat changes nothing in a four-wedge fight |
| Talents | the wheel | **works**, all of today's (five of them act on the street, not in the fight). SECOND HOLSTER: `fwholster:` works, the old `holster:` still stands beside it |
| Moves `shop:upgrade`, `shop:remove` at HQ | `op.deck` | **no**; no page shows them, the testers' list does |
| What shows the deck: SLAP STACK on the page after a fight, the book on the shop's counter, SLAP STACK at the runner's choice, the count in HQ's log, ARCHIVE's marks | `op.deck` | **no**: they show a deck the player never plays |

**My proposals for the rows you decide** (the shop's stickers, UPGRADE and CALIBRATE I mend now, as ordered):
1. **Implant UPGRADE: out** of the shop and of the page after a netrun. The player pays $10 and more for nothing.
2. **Boss prep: out.** The page gives its four-wedge offer like any other rack.
3. **Uniques:** the page after a tier 3 street's last rack offers one again, by the old rule (one per campaign), now that boss prep leaves the place free. The four-wedge fight has their cards already.
4. **SUPPLY LINES and the black market's "buy":** roll the four-wedge offer (as in the shop) into `op.fw_cards`.
5. **OPEN SOURCE:** the four-wedge offer rolls one more.
6. **Black market "sell" and the shop's REMOVE:** a sticker the player has won (`op.fw_cards`), never one of the starter deck. If you would rather not: out.
7. **Stash UPGRADE, CRATE's upgrade:** the stash loses the row; CRATE pays its fallback ($9), which the event has already.
8. **Hacks:** "1 POWER card" out, "boss integrity -2" onto AUTOCLAVE. **Heat in the fight:** the designer's question, I would leave it.
9. **REGULATOR:** not offered any more.
10. **What shows the deck:** all of it shows the four-wedge deck. I do the shop's counter now, the rest with the next step.

All behind one switch and one value in the save, so a running campaign keeps what it has.

## e76f28c64: batch 28 is in, and `test_fw_wheel_parts` passes in any order

- **Batch 28 (446b3f84e) merged.** It holds raidend's save fix already, so the worry below about `load_game` is gone. Only two deleted files met: `b_raid_talent_panels.gd` and `test_b_raid_flow.gd`. They stay deleted: do the same in 29.
- **The wheel test:** `test_fw_wedge_store` (mine) turned the wedges of the kit's cached picture by 30 degrees, so the next test found each wedge on top of its neighbour. `FwWheelView.build` now takes its own copy, and a test holds that. The game was never touched by this: only labs and tests build a wheel that way.
- **Tests:** 227 scripts green on the merged tree. One fails here and always will: `test_playtest_tools` needs Windows (`ctypes.windll`), and it fails the same without my commits.
- **The shop** still waits for your word. `films/shop_hatch.patch` is new: it applies on e76f28c64 now, tested again there. The picture is unchanged.
- raidend's aba9d70a2 (health switch off) is not in my branch; I change nothing in those two files.

## ddac71932: the 31 old raid screens are out (one commit, alone on a40d41531)

**Take with it, before it: raidend's save fix (64cace546 + cec999d72 on `claude/helper-1`).** Without it a save made inside an old raid opens on a stand-in page. Merging helper-1 meets my branch in four places. Two are mine and simple: `b_raid_talent_panels.gd` and `test_b_raid_flow.gd` stay deleted. The other two (`b_game.gd` in `load_game`, `b_roster_book.gd`) are not from the deletion: a40d41531 has the title's new loader, helper-1 has the old one. `BOldRaidSave.open` has to go into the new loader. I have not resolved it or tested the two together.

- 152 files, 20,334 lines out. Seven scripts in `scripts/ui/raid` stay, because the map, the class pick and HQ use them.
- `SCREEN_BRIEF` without a city (tests only, there is no renderer): a stand-in page. I read "go straight on" so that the game does not decide a raid by itself. Say so if you meant that it should.
- The black-box testers' move list says "the raid waits in the city" on an old raid.
- Tests: 225 scripts, everything with a raid in it plus my usual list. Three failed at first, all because they pressed the old screens' buttons (the two listing bots, the city campaign). They now let the rules play the raid, and all are green. Content check passes; the schema smoke test prints the same as before the commit, with its old compile errors.
- One check is weaker than before: in the pilot bot's test the cell now loses its raid, so the test asks only that the raid ended (map or end). Its HQ check runs before the raid.

**Rules of `test_b_raid_flow` held elsewhere:** undo within a round, refusals, slots (`test_raid_plan`, `test_raid_brief_api`, `test_raid_dock`), records and HQ damage (`test_rb1_raid_books`).
**Not held elsewhere, all of the old screens:** RESTART RAID back to the raid's start, the lit cells equal to the rules' placement check, the list of undocked weapons, a word for how each unit fell, the forecast chips for developers only.

**Left lying, used by nothing on screen now:** `shaders/raid_noir`, `RaidHoloLook` with its `.tres`, parts of `RaidLook` and `BRaidPlaceModel`, their pictures. A second commit if you want them out.

## The shop: first picture, `films/shop_hatch.jpg` (built, NOT on the work branch)

Above: in a real run, too little money. Below: six implants carried, one of them chosen.

1. **The hatch.** The terminal is gone. The implant for sale hangs in it as the stash's chip with its price tag; those you carry lie on the sill under YOURS. One yellow paper tells of the chosen one, with ISSUE or UPGRADE under it. Nothing scrolls.
2. **UPGRADE** is a sticker on its own sheet on the board, **MED PATCH** is the kit on the counter with a price tag.
3. **Nothing is cut off.** I tested every implant's text; the longest ones are written smaller.
4. **"THE MAINFRAME" under LEAVE** is gone.

Two things differ from your words. Carried chips have no tag each: they all cost the same, so one tag hangs beside UPGRADE. And an implant's upgrade takes one press more: choose the chip, then press.
Goods, prices and moves are the same. The shop's own tests, the lints, both campaigns played by mouse and both bots are green.
It is `films/shop_hatch.patch`, for `git am` on ddac71932. **On your word I push it.**

Seen on the way: the text of SNAP NUDGE has "(corpAllAct: doubles)" in it, which is no player's word. It comes from the content, so I left it.

## 2026-12-31, latest: `a40d41531` (take this one): batch 27 merged; the rooms behind shop and event, the name in the fight

About 100 related scripts green, content check PASS, compile check clean (no full run). The broad run had one failure of my own (a place written like a time span in `street_route.tres`); fixed, and the affected scripts run again. Picture: `films/round3.jpg`.

- **Shop:** stands in rooms' back room. Their share was counted for a page under the old bar; it now counts in the whole picture, so board, hatch and counter lie on their own.
- **Event:** C4 says an event is a paper over the street and has no door, so the camera still goes into no room. It glides along the street until the event's own window, the only one lit, stands free beside the box, above TAKE IT. The street behind is not blurred any more: cars drive, windows live. On the way out it glides back. Seen in pictures with the stash; the other event page (rows of icons) ends 90 px before the window by its numbers, but I have no picture of it.
- **Fight's plate:** the runner's name, nothing else. A test holds every name of the crew against the plate's width.

**Merge:** one conflict in `b_game.gd` `refresh()`: both lines are needed (their ground test with TitleCity, my `hud.visible`).

**For rooms:** I changed `world_route_view.gd` (`_beside`), `shop_room.gd` (`share`) and `passages.in_page.room_at`. They know.

**Raidend's three points on the old raid screens** (rules in core stay; SCREEN_BRIEF needs another view when the city is off; `test_b_raid_flow` goes too) are noted for the deletion. Waiting for your word on that, and for the designer's on max health.

## 2026-12-31, latest: `81923c2a2` (take this one): the small ones, and a rule for you to decide

Eight related scripts green, compile check clean. Picture: `films/small_ones.jpg`.

- **Card:** the runner's name (OZZY) instead of OPERATIVE, on every page but the fight. The fight's own plate still says OPERATIVE: its file is one of world's eight, and the fight screen is approved. Say if it should follow after 27. The photo does not fit: beside heart, number and shields it would be thumbnail size, and over the card it meets the first-aid kit in the shop.
- **TARGET in the overview:** the ring does not cover it. My pictures were taken while the pencil was still writing (TARGC); written out, the word stands free of the ring. The lab now waits for it. Nothing moved.
- **TAKE:** the lock hangs outside the corner, the word is whole; the stash's TAKE IT likewise.

**Rule to decide: the runner's max health does nothing in the four-wedge fight.** Integrity is ceil(health x 15 / max health), and a street starts at full health, so every run starts at 15 of 15. Without effect are therefore:
- the price of two uniques ("your max health is 3 / 4 lower"): they are free, and heals are even worth slightly more with them;
- the hack OVERVOLT ("+8 operative health on the HQ street"): it gives nothing;
- the classes' health (fixer 33, hacker 27, sapper and gunner 30), and +2 per level.

So there is no true number to write into those texts. My proposal: the scale stays 15 for a max health of 30, and each 2 points more or less are 1 integrity (fixer 17, hacker 14, OVERVOLT +4, the uniques -2). That changes the balance, so it is the designer's to say. I changed nothing, and asked the group that records the old-raid saves to leave the texts until then.

## 2026-12-31, latest: `8f652c681` (take this one): your four points, and health told in one scale

About 100 related scripts green, compile check clean, no full run. Picture: `films/netrun_round2.jpg` (left before, right now; last picture: the shop's window without implants).

1. **Incident report.** Prices are red $6; TAKE and SKIP are the size of the stash's TAKE IT; a new operative has no price. On the empty half of the left sheet the photo of the site is clipped: it is the street itself, taken when TAKEN comes to rest, as a grey print in which only our lime mark keeps its colour. A save loaded on that page has no street, so it shows another street with the mark sprayed over it.
2. **Shop.** With no implant to upgrade, the implant for sale fills the clerk's window: chip, large note, ISSUE and price. The box itself stays on the counter below, so that there are not two.
3. **Street.** One white sticker with its key names the other view: OVERVIEW [Z], from there STREET [Z]. The key has always been Z, so I left it; DECISION is gone from the screen.
4. **TARGET** has a dark rim four times as wide, word and arrow, in street and overview.

**Health.** What is shown now counts in the fight's integrity everywhere: the log's INTEGRITY LOST (it told twice too much), rack and terminal, an event's heal, the med patch. The rules heal the right share, so no rule is touched. Prices of events and of a sale are $ too. Still counted out of 30, because the texts come from the export: two uniques ("your max health is 3 / 4 lower on every street") and the campaign's "+8 operative health on the HQ street". For the crew page's health line I found no source, so I have not checked it.

**The black room was the film, not the game.** The first film ran without Vulkan. With `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json` the way city, street, fight, reward, TAKEN, city is right from end to end and the log has no error. Nothing to check on the designer's machine for that.

**Other groups' files, small additions:** runend's `end_place`, `end_world`, `run_end_stage` (`mark_box()`: where our mark is) and `house_ours` (it keeps the mark); `grease_pencil_mark` / `_word` (`rim`).

**The port's raid screens:** read. I delete the 31 scripts with their labs and look-only tests on your word, after raidend's change on load.

Open: the shop's back room and the event's room wait for rooms' 554a1556d in the hub.

## 2026-12-31, later: `b89f1ecdb` = `74e3d841b` + one colour from the Palette (take this one)

Lint test green. I have read your three messages of 09:18, 09:37 and 09:47. My `74e3d841b` touches `fw_fight_ui.gd`, `fw_fight_view.gd` and nothing else near world's eight: the labels' making moved from `FwFightView._plate_text` to `FwFightUi.plate_label`, so that the runner's card uses the same. If world's `fw_fight_ui.gd` conflicts, keep both. I keep off the eight until batch 27.

**The port's own raid screens: what can go** (counted from who refers to whom, with `b_raid_view.gd` taken away; nothing deleted)

- **31 scripts, 11 780 lines, all under `scripts/ui/raid/`.** `b_raid_`: view, board, corp_card, end, facts, moments, roster, shelf, stage, talent_panels, work_order. `look/`: raid_board_look, raid_crew_look, raid_crew_states, raid_facts_look, raid_legend, raid_look_skin, raid_noir_layer, raid_strip_look, raid_work_order_look. `noir/`: all eleven.
- **Seven have to stay:** `b_raid_look`, `b_raid_place_model`, `look/raid_glyphs`, `raid_look`, `raid_look_marks`, `raid_stop_marks`, `raid_stop_marks_layer`. The port's map behind NETWORK, the class pick and the HQ screens use them.
- **To change with it:** `b_game.gd` (three rows of VIEW_PATHS and `is BRaidView`), `b_map_view.gd:1315` (`STEP_BRIEF`), `kit/moves_b.gd`; about 23 test scripts and 21 lab scripts name these files. I have not looked at each test: those for rules should stay.
- **A door may still be open:** SCREEN_RAID and SCREEN_AFTER still lead to `BRaidView` in `b_game.gd`. A save made in the middle of an old raid would open there. That needs an answer before anything is deleted.
- Not counted: shaders in `shaders/raid_noir` and pictures that only these screens use.

## 2026-12-31, latest: the blue bar is out of the netrun; hub batch 26 merged: `74e3d841b` (take this one)

It contains the spin (`881dac4d8`). About 100 related scripts green on the merged state, compile check clean, no full run. Pictures: `films/netrun_before_after.jpg` (left before, right now; the two shops are different offers), `films/incident_report.jpg`.

- **Blue bar:** gone from street, overview, reward, stash, event, shop, climb and the run's end. Every page now has the whole picture. The fight's runner card stands lower left on all of them, credits in lime beside it, credits not banked yet small behind (+$6). In the fight only its own card shows. The two small blue lines are gone too.
- **Incident report:** no old bar over it. It has no bar at all; the city's comes with the city. The implant's note no longer covers SUSPECTED CONSPIRATORS.
- **Reward:** the book is at its own size and the open store stands lit and nearly sharp behind it.
- **Stash:** TAKE IT beside the box.
- **Overview:** TARGET twice as large, same red as in the street.
- **Shop's counter:** the sticker book lies open on it with the deck's own stickers (a press brings it up), the first-aid kit and the box of parts stand there. The implant's note moved from the pegboard into the clerk's window beside its name.
- **Found on the way:** the med patch counted health out of 30 while the card shows 15. It now says +3 and 12/15; the rule is unchanged. I have not checked whether the stash's kit or events still count the old way.

**Films from this container that go from the city into a run show the fight's room black.** Without Vulkan, Godot falls back to OpenGL, which has far fewer places for per-instance shader values. The project's own setting covers Vulkan, so I take it for a fault of the films, not the game; I could not check that on a real graphics card. Please look once at the first fight after JACK IN on the designer's machine.

Open: the shop still has the city photo behind it until rooms' back room (554a1556d) reaches the hub. The event's room behind its page is not done. Port's own raid behind a switch waits for slice 4.

## 2026-12-31, latest: the spin; hub batch 25 merged: `881dac4d8` (take this one)

`films/spin.mp4` (1280, one SEND IT with its turn). About 90 related scripts green, no full run.

- Everything on a wedge now goes with it and stays upright; chips on the rim turn along it; hub and needles stand still. Nothing jumps at the end.
- A standing wheel goes through the same drawing code as before, so its picture is unchanged. I also compared rest with "turned by nothing": no pixel is more than 1.6 % off.
- One small thing left in: where the sword's tip touches the number beside it, a speck of the tip rides with the number during the turn. It is gone at rest.

I read your five messages only now, at 09:17. Next: the old blue bar out of every netrun state with its two small lines, then the shop's counter, TAKE IT beside the box, the red TARGET in the overview. The street's light I leave to rooms from here; they should know that `df6490e08` already changed its windows and took the people out.

## 2026-12-31, latest: the street: `df6490e08` (take this one, it holds all below)

`films/street_and_overview.jpg`. 84 related scripts green, no full run.

- **People in the street, against the designer's rule (A-213).** Dark figures stood before the shops, and "somebody" stood in some lit windows. Both are gone from the World's street. City and rooms: this is in `world_street_builder.gd`, `world_window.gdshader`; `person_high` left the look resource.
- Windows: more are lit, mostly amber, now and then cyan, orange or pink. The grey-white rooms are gone. FIGHT is still the loudest thing in the picture.

My numbers now: street 6.5 -> 7, overview 7, shop 7, stash 7, won 7.5, reward 7.5, way out 7.5. None is at 8 by my count. A blind round on these pages would now say more than my own eye; the lab makes all of them with `--rooms=8 --turns=1 --short --want=new`.

## 2026-12-31, later still: the overview: `1b83a0e74`

`films/overview_after.jpg` (it replaces the overview in the before/after sheet). It looks down on the street more steeply (14 degrees instead of 4): the city goes up to the bar, roofs stand in front, the empty road and sky are gone. My number: 6 -> 7. About 80 related scripts green, no full run.

Take this hash; it holds the one below. Still under 8 by my count: street 6.5, shop 7, stash 7, overview 7. The street is next: its rows of equal windows are the World's houses, so I start with light and signs, which are ours.

## 2026-12-31, later: netrun pages, first round of mending: `1add86faf`

Before and after, side by side: `films/netrun_before_after.jpg`. Pushed on `claude/helper-fight`, on top of hub batch 24. Not a full run: 90-odd related scripts, one red (note height) fixed and its group run again green.

My own numbers (blind critics have not seen them):

| Page | was | now | what still holds it down |
|---|---|---|---|
| Shop | 5 | 7 | small labels of the clerk; the counter is wide and has only the book on it |
| Overview | 5 | 6 | the empty dark road in the lower third |
| Won | 5.5 | 7.5 | - |
| Stash | 6 | 7 | TAKE IT stands far from the box |
| Reward | 6.5 | 7.5 | the lower half of the left page |
| Street | 6 | 6.5 | windows in rows all alike; darker upper left |
| Way out after the last room | 6.5 | 7.5 | - |

What was wrong and is now right:
- The wall beside the last room's window was missing (one looked into the house), and the ring hung over it. A house is now open only where one looks through the window. This is in the World's street shaders (`ws_hole`), so rooms and city: please know it.
- No grey plates in place of cards on a new turn, in the runs I filmed: the draw pile is painted ahead.
- CONTINUE is a sticker; the black box under VICTORY is gone, and so is its line "Turn 2, wedges 6 : 6".
- Rooms' words no longer cover each other in the overview.
- Shop: layout untouched, only light, text size and background. "active when Ozzy runs the street" is now "works for Ozzy", also on rewards: it ran out of its frame.

Next, from the worst up: overview's road, street, then shop's small labels. No answer needed.

## 31 Dec, 07:59: the netrun as one picture: sheet and list (batch 24 merged, c006c9525)

Sheet: `films/netrun_sheet.jpg`, 19 pictures at 1280 from the real game (seed 2, first street; their HQ for the climb), numbers as below. Made with `stage_lab.tscn -- --want=new --rooms=8`, `--lose`, `--hq=street`. The scores are mine, not a blind critic's: use them for the order of work, not as proof.

| Nr | State | Score | The one thing that holds it down |
|---|---|---|---|
| 11 | Shop (also the safe room) | 5 | A page from another game: its own blue city photo behind it, small grey terminal text over the edge of its frame, half the counter empty. |
| 2 | Street, overview | 5 | The lower third is an empty dark square, and the word stickers cover each other. |
| 7 | Won | 5.5 | VICTORY is good; under it a plain black box with tiny grey text and a CONTINUE that is no sticker. |
| 1, 3, 12 | Street, picking, target room | 6 | The street is grey. The same street in picture 16 has warm windows and neon: **the game takes the light away while one chooses.** |
| 10 | Event (stash) | 6 | The box lies on the left over a blurred nothing, and half of the picture is empty. |
| 16 | Run lost, street | 6.5 | Fine light, but the photo hangs in the middle of a wall. |
| 8, 9 | Reward | 6.5 | Clear, but half of the book is empty paper and the room behind it is almost black. |
| 18 | Climb, overview | 6.5 | Six words written over each other at the foot. |
| 14 | Run won, way out | 6.5 | The ring stands out over the right edge of the window. A fault. |
| 15 | Run lost, photo | 7 | The room's shapes left and right are as loud as the photo. |
| 4, 5, 13, 19 | Way in, fight | 7 | The bright column with the spiral pulls the eye from the wheel to the side (rooms' new `room_story`). |
| 6 | Turn | 7 | Freshly drawn cards show as plain dark plates before they are stickers. A fault. |
| 17 | Climb | 7.5 | The strands are strong; the ground under them is empty grey. |

**There is no picture of a data event** (one with choices): no such room came on the two streets I played. The safe room is the shop's page in the port.

**One hand in all of them** is broken in three places: the light (street, shop and book each have their own night), the buttons (CONTINUE under VICTORY), and small grey terminal text (shop, the line above the book).

**Order in which I mend:** the light of the street; overview; VICTORY's box; the plates in the hand; the ring at the way out; shop; stash; reward. The shop's layout is the designer's own: there I change its light, text size and what is behind it, not where things lie.

**For rooms:** 4, 5, 13, 15, 19 (column and jagged shapes: darker than the wheel, nothing bright beside SEND IT) and 17, 18. I do not touch these.

## 31 Dec, 07:28: batch 23 merged and looked at (26a7530a8)

- **Your join of `BStage` is right.** I read it and played a room on it: street, way in, turn, won, reward, way out. `leave(keep)` lets the held picture go first; the two holds do not get in each other's way. The way from the city down into the street I have not played; that is on city's film.
- The conflict in `_lay_target` is solved as you did it.
- **Mended: at the first fight two cards of the hand came as plain dark plates** while the page faded in, and turned into stickers after. They were painted one after the other and the way in was over first. Now they are painted side by side. It showed on this slow machine; on a fast one it may never have been seen.
- **Tests:** 9 scripts (stage, World's route, reward page, lock, bridge, city page, kit, integrity, id sort): green; after the change to the cards I ran the stage and the route again: green. No full run.
- **For batch 25: 26a7530a8.** After 263f63bcb it has only this merge and the cards.

**What I have left** is small and waits for others: the port's own raid behind a switch, with slice 4. If you have something else for me, I am free.

## 31 Dec, 06:52: elite and last room looked at, two flaws of mine mended (263f63bcb)

I leave the merge of batch 22 to your batch 23, as you said. `BStage` is not touched.

- **The ways in to an elite and to the last room** are seen now, room by room over a whole street (`films/elite_way_in.jpg`). Both are right: lit room, the ring shuts, page. At an elite the light then goes down to a dark red for a moment before the page, as before.
- **Mended: a full reward book (last room) lay under SKIP** since I moved it to the middle. SKIP / CONTINUE now lies at the right edge, and a book that reaches down to it moves left. `films/full_book_and_target.jpg`.
- **Mended: at the last room TARGET stood twice**, as a sticker over the pencil's ring and as the pencil's own word. Now the ring and one sticker beside it.
- `stage_lab.tscn -- --want=elite` did not go into the wanted room; it does now.

**Not mine, for whoever has the incident report after a run:** the yellow note of an implant lies over the heading SUSPECTED CONSPIRATORS when two implants are listed (seed 2, first run).

**Seen from city's note:** they keep the paint of our wedges by place on the ring now, so after a spin a wedge has the blots of its new place. The fight screen is approved as it is: please look at a turn on film before that goes in. I have not seen it yet.

**Tests:** the 11 scripts that name the reward page, the route's overlay or `BStage`: green. No full run.

**For batch 23, if it is still open: 263f63bcb** (after 3042000e7 there are only these small changes). If not, 24.

## 31 Dec, 06:04: your four answers are done (3042000e7, on the hub e6828fa4b)

Still: `films/words_and_book.jpg` (street, reward, street after the fight). The film `street_to_fight.mp4` is from before these changes.

1. **Hover words are out**, with their class and test. The question in DECISIONS is closed. I have no sign to name that cannot be read without words; I have not tested that with a player.
2. **The reward's book** lies in the middle, whole, with the room behind it. It is 1.28 times as large, not quite a third: more would go past the edges of the screen. A book with much in it grows less, so that it stays off the CONTINUE button.
3. **The words at the windows** are a third larger and stand right of the number and the sign, clear of both.
4. **PictureHold:** city's hold is not in e6828fa4b, so there is nothing double yet. I check it when batch 22 is on the hub.

**Tests:** one wide run, 85 scripts (stage, street, lock, all that touch the reward page and the bridge, kit, integrity): all green. No full run. New: the book lies whole in the middle on every reward page of two played campaigns, and its writing stays on its pages.

**For batch 23 take 3042000e7**, not e748492cc: the hub's batch 21 is merged in it.

**Next:** slice 3 (city) comes with batch 22. I merge that and join `BStage` by hand.

## 31 Dec, 05:42: the hub is merged (6c65c9687)

- `claude/helper-fight` stands on the hub e6828fa4b, with the street-to-fight work of the entry below (e748492cc) on top. **That work is not in batch 22**, which has my 29a047df4: please take 6c65c9687 next.
- `hover.cut_level` 0.68 and `cut_desat` 0.25 are now the same as rooms' in batch 22 (I had 0.6 and 0.3). I have not made a new picture with them; with my slightly darker values the street stayed readable and the chosen room was the brightest (see the film).
- Runend made `BStage._lose` public as `lose`; mine still has the old name. When the two meet, theirs is right.
- Tests after the merge: 11 scripts (stage, lock, World's route, run bridge, raid rules, kit register, integrity), all green. No full run.
- Next: batch 22 as soon as it is on the hub. It touches `BStage` where I did (the city hides the first second itself, I hold the picture), so I will join those two by hand.

## 31 Dec, 05:38: from the street into the fight and out again, and the critics' list (e748492cc)

Film: `films/street_to_fight.mp4` (17 s: choosing, the way in, a turn, won, the reward, back to the street). Still: `films/shop_note.jpg`.

1. **Street to fight.** Choosing no longer blacks out the street. The camera goes through the window into the lit room. The door there stands open with half of the ring on each leaf; you are in the room for about a second, then the leaves run together and the ring is the lock. Only then the page fades in. The way takes 1.9 s (it was 0.95); a press skips it.
2. **The street stands before it is seen.** The picture before it stays until then, then fades (`PictureHold`). **Not seen in a picture yet:** my lab starts from black, so there is nothing to hold. City: with your slice 3 this is only for a start without the city; take it out if it is in your way.
3. **The room behind the wheel** is in Solace's green, as the front outside, and brighter than before (0.62 of its light, was 0.42). The wheel is still the brightest. Rooms: the colour is `rooms.lock.room` in `street_route.tres`.
4. **The route.** Every room to choose has its word on a kit sticker at its window (FIGHT, ELITE, EVENT, SHOP, TARGET, REST). DECISION / OVERVIEW are two small kit stickers. This tree has no GRID VIEW or CONFIRM button on the route.
5. **Words on hover in the fight:** a wedge's two numbers, x2, the count in the hub, the header, the four arrows. The screen is unchanged.
6. **Shop:** the yellow note hangs on the free part of the board, or lies on the counter when more than four stickers are for sale.

**Found on the way and mended:** seen from the street, the halves of the ring showed through the wall beside the window, going in and coming out.

**Not seen in a picture:** the longer way in for an elite and for a rack, and the hover words. The order of the steps and the words have tests.

**Tests:** 71 scripts that touch these parts ran. One was red (`lock_drain.gdshader`, mine from the lost fight, was not in the kit register) and is mended. After the last changes to the ring I ran again only the scripts for the stage, the lock, the World's route, the shop, the run's end and the kit: green. **The full run has not been repeated** since slice 1.

**Questions for you (nothing waits for them):**
- The hover words go against the designer's "no hover tooltips" of 24 November (PRT1). I built them as you ordered and put it in DECISIONS as open. It is one function to take out: `FwFightView.words_at`.
- The port's reward book lies small in the upper left, its left page close to the edge, as it did in slice 1. Shall it be moved to the middle?

**Next:** the films `fight_turn` and `fight_turn_standin` are gone to make room. I take in the slices of panels and city as they are ready.

## 31 Dec, 05:40: the lost fight, and the hub's batches 19 and 20 (29a047df4)

**A lost fight in the joined game**
- As approved (L1): the page fades off the ring, what was ours becomes theirs from the top down both sides, the hub empties, the room goes dark, the door stays shut. Then the port's loss page comes. Film: `films/lost_fight.mp4` (16 s).
- The place where the run's end takes over is ready: `BStage.end_of_run`. When slice 5 sets it, the loss page stays away and the photo comes out of the empty hub. Runend knows.
- To see it: `stage_lab.tscn -- --rooms=1 --turns=1 --lose`.

**Batches 19 and 20 (45702a2cf) are merged**
- Nothing lies on a street that is not built yet; its frames come in once it stands. This mends the first second of the film of slice 1.
- "Smooth edges" and "3D picture" stand on the Video page of the port's options.
- Left out, because they play the old campaign: the changes to `hq_scene`, `netrun_scene`, `title_scene` and `campaign_map_game`, and the tests `test_end_to_title`, `test_world_run_flow` and `test_the_climb` with `climb_lab`. Slice 5 has to bring back what the first of these tests checks.
- `RunBridge.home_from_end` now takes the change to the title as a Callable. **Title, end:** please call it so in slice 5.

**Seen and in order:** BENCH ASSIST in the running game is as its kit has it (ready, used, tally, the picked class's line). I put four classes on the bench by hand for the picture. The panels group has already made the fight a place of its own on its branch.

**Tests**
- Compiles, but for the hand-over files in `docs/handoff/ends_port` and `answer_port`, which are not part of the game yet.
- Content validation passes. The schema check's output has the same engine messages as before the merge.
- The scripts that the lost fight and the two batches touch are green. One was red first (`test_no_bare_id_sort`, a list of times in `world_cost.gd`) and is mended.
- **The full run has not been repeated.** The last one was on slice 1.

**The run at their HQ is in the World now (29a047df4)**
- Slice 1 had a gap I had not reported: this run (10 steps, AUTOCLAVE last) still came up on the port's own street screen. Now it goes down the street at their gate, rooms and last fight included. Stills: `films/hq_run_stills.jpg`.
- With 10 steps the rooms of two steps stand side by side, so the lines between them are short and TARGET lies over a frame. It can be read; I left it.
- To see it: `stage_lab.tscn -- --hq=street` (first choice), `--hq` (last fight).

**Question for you (nothing waits for it):** batch 20 brought a climb on THE GENOME CORE for this run. It has two strands and one first room; the port's run has up to four rooms in a step and several first rooms. So it cannot be used as it is. My proposal: the street stays, and the climb is kept for later. It is in the tree without a caller.

**Next:** slices 2 and 3 as they come from panels and city. The port's own raid goes behind a switch with slice 4, when J2.12's is there to take its place.

## 31 Dec, 03:50: slice 1 and the hub's batches 12 to 18 are on `claude/helper-fight` (6cd214a44)

**Slice 1: a run plays in the World without a cut.** Street, way into the room, fight, VICTORY, the port's notebook, the next choice. Film: `films/slice1_run.mp4` (32 s, two fights). Stills: `films/slice1_stills.jpg` (street, fight won, notebook, event, shop, next choice).
- A run that is taken up again starts in its room, door shut.
- Esc opens the port's menu everywhere in a run. With a card in the hand it only lets go of the card. There is no undo in the fight, so Z does nothing.
- Oxanium is in for FREE LOSSES and ENERGY, with its licence.

**Tests**
- Full run of slice 1 with batches 12 to 14: 3804 passed, 5 failed. Three are mended and green again.
- The merged tree with batches 15 to 18 and Oxanium: compiles, both content checks pass, and the 24 scripts it touches are green. **The full run has not been repeated on it**; that would be yours.
- Still red, as in the port alone: `test_city_pg2` (Windows digests, noted in CURRENT.md) and `test_playtest_tools` (needs Windows).
- The compile check names three files in `docs/handoff/ends_port/`. They are the end group's hand-over and not part of the game yet.

**Memory, for your full run**

| Script | Needs | How I ran it |
|---|---|---|
| `test_key_lots_sweep` | more than 16 GB whole (killed) | 4 processes of 50 seeds, two at a time |
| `test_netrun_art_export_sweep` | more than 16 GB whole (killed) | the full-city test alone, the other two tests in processes of 25 seeds each, two at a time |
| `test_city_lint_sweep` | 6.4 GB | whole |

- For the split I made throwaway copies of the script with a smaller seed range and removed them after.
- Everything else I measured stays under 4 GB. The first 13 of 78 groups ran before I measured, so there may be one more among them.
- What worked on 15 GB: groups of about 90 s of tests, a process each, three at a time. About 50 minutes.

**Not in the tree, because it plays the old campaign**
- `hq_scene.gd`, and with it batch 15's rule that an event our HQ owes waits for the city. City: please keep that in mind in slice 3.
- `test_run_end_to_city`, `campaign_map_game`, `runend_game`, and the title's test that a new campaign clears the last light.

**Seen, not changed**
- The very first second of a run shows the street still building up. With the city as the map (slice 3) the way down should hide it.
- In the shop the yellow note lies over the list of implants. The port lays it out like that.
- The notebook after a fight lies high and to the left. That is the port's ruling RW12.
- The fight in their HQ still stands on the port's dark ground, until slice 3.
- `ALL.md`: ten ways play in the game again. Rest room, workshop and cache do not exist in the port.

**Next for me:** the hand-over at a lost fight with runend (`lay_fight`), and the fight as a place of its own for the panels.

## 31 Dec: the join is on `claude/helper-fight` (c9ce90689)

**What is on the branch:** a real merge of `port-campaign-b` (f5b1b990b) with our hub at a27142ef. The port's rules, fight, notebook, rewards and HQ run the game.

**Tests of the merge:** 80 groups, 3759 tests. Ten were red in the first run; eight of them are mended and green when run again. Still red, and red in the port alone on this machine too:
- `test_city_pg2`: other digests than the pinned ones, the same in both trees. Probably pinned on Windows. I did not touch the pinned values.
- `test_playtest_tools`: needs a Windows library.

Two sweeps over 200 cities need more than 16 GB in one go. I ran them in parts, every city, green.

**Found on the way**
- In the port a save that fails is silent, and QUIT then leaves without a word. Now it says NOT SAVED, and QUIT asks again, as our pause menu did.
- The port has ruled that no control takes keyboard focus. Our end of a run relied on it; Enter works there again.
- Six stickers of ours do not wear the port's peel effect: tabs, offers, the sticker in the hand, /root's wheel, the loot sheet, the street's overlay. They are on a list in `test_stfx2_every_sticker.gd` that may only shrink. I did not restyle them.

**The hub's batches 12 to 14** (10a6d4503) are merged as well, but not on the branch yet. They come up with slice 1.
- Batch 12's city as the campaign map spoke to the old rules. Its map view and its memory of a run stay out; the city's `CityCampaign` for the port is in. The city group builds the map on it in slice 3.

**Slice 1** (street, rooms and fight in the World) is built; its full test run is going now. Pictures come with it.

**The running fight beside `wheel/idle.png` and the header and boss kits: no part is missing.**
- SEND IT, OPERATIVE, energy pips, wheel, header, legend, boss page: all there, in the same places. SEND IT differs from the plate by 8.8 of 255 on average.
- One visible difference: FREE LOSSES and ENERGY stand in a thinner letter. The kit uses the font Oxanium, which is not in the project; the port decided so and logged it.
- The files you counted as missing: 1x copies of 2x pictures, proof pictures and drawings the game draws from other sources. `rarity_ring` was replaced by the halo by the designer (RAR4).
- `wheel/idle.png` has an older header than `fight_header/`. The game has the newer one.
- BENCH ASSIST I have not seen in the running game yet, only its kit.
- The fight in the corporation's HQ still stands on the port's dark ground, under the bar. It has no street in the World before slice 3.

Oxanium: answered, it is in (see above).

## 31 Dec, 00:50: the join, plan and trial merge. `claude/helper-fight` at 3f2e72808

- Your rulings are in `docs/handoff/raid_reintegration/JOIN_PLAN.md`.
- **The merge is not on the branch yet:** its tests run now (80 groups, slowest first). It goes up as soon as they are green.
- So far: every script compiles, schema and content checks pass, the joined game starts, the guided fight is played and won, and every street of two campaigns stands on the World's street.
- One failure, and the port has it alone too: a fight that left the screen went on baking card faces. Mended in the merge; the test runs again.
- `CURRENT.md` says ordinary fights begin "4 ours, 8 theirs". Both versions begin 6 to 6; only AUTOCLAVE begins 4 to 8. Please correct it.
- Next: slice 1, the World behind the game with street, rooms and fight in it.
- For the panels group: the renames of the three notebook classes are done in the merge. I have told them.

No question open.
