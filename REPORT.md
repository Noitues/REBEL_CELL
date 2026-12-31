# The first hour, played by somebody who knows nothing; the wall of our house

Branch `claude/helper-firstnight`, on the hub's batch 28 (446b3f84e).

- `films/start/first_hour.mp4` (5.5 min, twice as fast): title, guided fight, first run to its target, city, HQ, first raid, city again. The last 18 s are a second take: what the cards for a raid say.
- `films/start/quit_wall_old_new.mp4`: QUIT, above as it was, below as it is
- `films/start/first_hour.jpg`: six stills

**What is not a player's:** one fight of the run was played by the greedy player with the mouse, six were ended by `dev:win`, and the Heat was raised from 3 to 25 by a dev move (it would be about seven more runs).
The film says so where it happens. A few rooms were entered with 1 and Enter, as the keys offer it; the others with the mouse. Not seen: an event, an elite, a death in a run, a won raid.

## Decisions for the designer (not mended)
1. **The MAINFRAME sells for a deck the street does not use.** Its stickers and UPGRADE go to the old Takeover deck, which only the boss fight reads. CALIBRATE for $8 is never seen again in the run. Default: sell four-wedge stickers.
2. **A trap in a raid springs only when it is pressed.** A JAM for $20 lay on their way, they drove over it, nothing happened. A ring glows round it, but nothing says "press". Default: PRESS in marker beside the ring, the first time in the first raid. (Raid board: others are at work there.)
3. **NETWORK opens the old map** (E3.T3, READY . GOES): another game. Default: hide it until its last uses are on the city.

## Every moment, in order
| # | Where | What a newcomer does not know | Now |
|---|---|---|---|
| 1 | New campaign | SEED 2 on the paper means nothing | proposal: away from the first campaign |
| 2 | First operative | What to press is clear; why this one is not (VIRUS TICK, MARKED, DEMO, MASTER before any fight) | proposal: one picture each of what they do on the wheel |
| 3 | First operative | A press on the photo did nothing, only on PICK | **mended**: the whole sheet |
| 4 | First operative | Ozzy's face there is not the face on the city's photo | proposal: one portrait |
| 5 | City | The arrow of PUT SOMEONE ON A PLACE went home, not to the place | **mended** |
| 6 | Guided fight | "This is what will happen" pointed at a legend without words | **mended**: at the struck number. `>>` does not look like something to press: proposal, a NEXT sticker |
| 7 | Guided fight | "Play AMP on it": on what? Wedges it cannot go on looked open | **mended**: they are dark while a card is held |
| 8 | Guided fight | "The corp" here, THEIRS before; gold is ours and blue is theirs is never said | proposal: OURS and THEIRS in those colours |
| 9 | Fights | What a card does: only by right click, which nobody tells | proposal: the note on hover, as in the raid |
| 10 | Fights | A RANGE that reaches nothing takes its energy and changes nothing | proposal: its wedge is dark as well |
| 11 | After a win | SEND IT stayed lit under VICTORY | **mended** |
| 12 | Street | Three times FIGHT, no reason for one of them | proposal: the enemy's sign on the door |
| 13 | Street | One press only chose the room | **mended**: its sign says GO IN |
| 14 | After a fight | Nothing said "one of these"; the only button was SKIP | **mended**: TAKE ONE |
| 15 | After a fight | The log lost -4 while the heart lost 2, and stole +0 while the bar rose by 6 | credits **mended**; the health is batch 28's |
| 16 | MAINFRAME | See decision 1. ISSUE on the wares | proposal: BUY |
| 17 | MAINFRAME | "0 +24" on the bar: can I pay with it? One can | proposal: in the shop, 24 |
| 18 | After the run | Three goods with TAKE each; after the first one all are gone | **mended**: TAKE ONE |
| 19 | City | BACK TO HQ says nothing when pointed at; MOVE IN does (RUNS START HERE) | proposal: what it gives |
| 20 | City | NETWORK: decision 3 | |
| 21 | HQ, doctrine | A press on its words closed the book | **mended**: the words pick it up; a press on paper closes nothing |
| 22 | HQ, doctrine | It is picked up, and then? | **mended**: the free places of the wheel light up in its colour |
| 23 | HQ | No way out is shown (Esc, H, or a press beside the book) | proposal: a sticker as in the shop's LEAVE |
| 24 | For this raid | Six cards with names and prices, not what they do | **mended**: the raid's own note, on hover |
| 25 | Raid | The order's triangles and squares | the map tells them on hover; proposal: on the order too |
| 26 | Raid | After one trap in a step all others are grey, without a reason | proposal: say it when a grey one is pressed |
| 27 | Raid | A trap has to be pressed: decision 2 | |
| 28 | Raid | The empty white grid under the cards says nothing yet | left to those who do the combos |
| 29 | Title | A save that is refused writes its reason over the radio's line: not readable | proposal: on the slot's paper |

Read at once: the way on the street, SHOP or FIGHT, TARGET, SITE CLAIMED, credits and Heat arriving on the city, the red way and ring of the raid, the evidence that burns, the site that is lost and can be taken back.

## The paler wall
The city's near houses are told when the light goes for good (`lights_out`); our house has a material of its own and was not. `TitleCity.go_dark` tells it now (`OurHouse.set_dark`). The first night is as it was.

## Checks
- Selected against the hub, -j 2: 38 scripts, 251 tests, 0 failing, 0 pending: PASSED. `no_bare_id_sort`, `visual_lint_static`, `suite_integrity`: 18 tests, 0 failing.
- Parse check, schema smoke, content validation: exit 0. The last two print nine `SCRIPT ERROR` lines (`Identifier not found: Fx`); the hub without this work prints the same nine.
- New tests: the shop's health, HQ's words and paper, the guide's pointer, the raid cards' notes, the wall at QUIT.
- Flash limit (25 %): first_hour light 1.2 %, red 0 %; the wall 0 %.
- The film was made on batch 27 with these mends; its last 18 s and the note's final place too. After the merge with 28 the tests ran, no new film.

New words, proposals: GO IN, TAKE ONE. Decisions and questions: `docs/DECISIONS.md`, last chapter. No row of `docs/CURRENT.md` changes.
Touched for others to know: `b_reward_screen.gd`, `b_netrun_reward_view.gd`, `hq_table/`, `city_hand.gd`, `raid_pieces.gd`, `raid_of_campaign.gd` (one reader); nothing in `raid_board/`.
