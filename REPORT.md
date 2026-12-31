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
Tests of what I touched: 83, 0 failing; parse exit 0. The long selection has not run on this tip.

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

# Question
**1. The enemy's sign on the door (12).** The enemies have no picture of their own, and of the five plain ones four carry the same signature, VIRUS, so a sign made from it would say the same on nearly every door. Two ways: (a) FIGHT stays, the enemy's name stands small below it (INTAKE DAEMON, PURGE WARD ...), the same name the fight has as its title; (b) five signs are drawn. Default: (a), and rooms builds it, as they are in that file now. Nothing is built.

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
| 12 | Street | Three times FIGHT, no reason for one of them | **question 1** |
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

19, 25 stay as you decided; 28 is walls'. **Next: the hour again with Tallow or Ursa on batch 30**; that is what I do now.

## Checks
Before the merge with batch 30: parse, smoke, content exit 0; selected tests 838, 0 failing, 1 pending (no 3D city in tests); lints 18, 0 failing.
After it: parse exit 0, and the tests of what I touched: 85, 0 failing. The long selection on the merged state: 450, 0 failing, 1 pending; lints 18, 0 failing.
Merge: the shop and its test are batch 30's whole; title and its test have both sides.
`docs/CURRENT.md`, for you: the row of the title's new campaign (paper with SEED -> the open file, see above), and the row of the guided fight (NEXT, the drawn mouse).
