# Group "answer": what the city shows after a run
| Board | Length | In one line |
|---|---|---|
| `E1_back_to_city` | 1.45 s | one flight from the street up to the city; the house stays that house |
| `E2_what_changed` | 0.3 to 3.2 s | the city pays out: WON, GOT, PAID, NEXT |
| `G1_level` | 0.1 s, then on the player's wish | a level waits on the photo; choosing is face to face |
| `G2_root_sticker` | 1.2 s and the player's choice, five times | our house on the map is the wheel; we press something of ours onto it |
| `G3_new_tier` | 2.8 s and 5.6 s, once each | the dark turns into city; the tower has a door |

Stills: `answer_lab.tscn -- --stills=`; sheets: `make_answer_sheets.py <dir>`; today: `answer_today.tscn`. The city view is used, not changed.

## 1. Shared
- **One order, always:** gains, then price, then what is next. After ten runs the player reads it without looking.
- **One thing moves at a time**, 0.08 s of quiet between two news.
- **One sign for "you may choose here":** two lime chevrons, on a photo (talent) or on our HQ (upgrade).
- **The news are true before they are told.** Every press works from the first frame.
- **A raid shuts the door on "next":** lamps, tiers and their HQ wait for F6.

## 2. Where the news come from
`CityNews` compares two states of the rules: the one the city **last showed** and the one that is true now. Nobody else works out a change.

| Read from both states | News |
|---|---|
| owner of each site | ground won (F6: lost, burned) |
| where each person is, alive or not; levels to be chosen | person, padlock, chevrons |
| the boss's powers; upgrades to be chosen | tower, HQ |
| people in the crew | recruit |
| Heat; raid due | Heat, crossed, raid |
| sites that can be taken; open tiers; their HQ open | lamps, G3 |

"Last shown" is set at the end of the news **or when they are skipped**, and is saved. A game closed in the middle of E1 therefore tells its news once on loading, after A4; any other load tells nothing. F6 uses the same list with its own order.

## 3. Order of building
1. `CityNews` with tests (pure): the runs of E2's table, a raid that holds news back, nothing twice.
2. `answer_lab.tscn`: E2 A on the lab city: front, photo, Heat, lamp. **Film it first; the rest stands on it.**
3. E2 B, C and the hand-over to F7.
4. E1: the upper half is built; the street half when "world" has the street in the city.
5. G1 with "panels". 6. G3 last: it needs the tower as a building.

## 4. What I need, and conflicts
| With | What | Proposal |
|---|---|---|
| **runend** | Their end state shows Heat **already grown**; then the city has nothing left to pay and a crossed line has no cause on the screen | In D3 / D4 the line comes in with this run's part **hatched**, as B1 left it; E2 fills it. One change in their beat 5 / 6 and their hand-over table |
| **city** | Power of a district as a front from a point; the tower as a building with a bar per power and a gate; hand and coins can be hidden for E1; a lamp's strength per site | They own the shader; I send the numbers, or write it beside theirs if you prefer |
| **city** | Two values are too close or too small for G3: shut against theirs can hardly be told apart in the stills, and the tower's bars are 2 px | shut nearly black (about 10) against theirs 25; the tower at least 120 px tall at REST |
| **cityraid** | F7 begins on B7: REST, no lamps, city -25 %, line and sign red, photos with their signs | they never redraw the line; the red dashes of B1 may start at once |
| **cityraid** | F6 uses `CityNews`, the front backwards, and plays G3 at its end | agreed names before either builds |
| **panels** | CREW and HQ can be opened at a given person or slot; open slot, row of choices | E2's sign as a dot on their tab |
| **world** | The street at the site as a place in the city; its pose at the end page | one more pose before my path; my half begins 1300 m across, over the site |

## 5. Rules, as ruled on 2026-12-30
| Question | Ruling |
|---|---|
| Heat at the run's end | stays hatched, fills in the city |
| Raid at hand | lamps, tiers and their HQ wait for F6 |
| Boss | five powers; the FIRST win of a tier 3 site takes a certain one, for good, also if the site is lost later. Tier 2 takes none |
| Upgrade, `/root` sticker | chosen; chevrons on our HQ; the raid or the next run opens the choice first and waits for it; a sticker comes before an upgrade |
| Level | one per win, waits as long as wanted |
| New sites | beside ground just taken, inside open tiers |
| Recruit | in the crew at once |
| Heat from 100 | every netrun draws a raid: the bar stays full, the number counts on |
| Retaken site | plays as a usual win; no new step of tier or boss |

## 6. State
**In the lab, in motion:** E1 and E2 as one piece, five runs (`answer_lab.tscn`), on the real `CityView`. E1 begins in the street of the run. The order and times come from `CityNews`, `CityNewsRun` and `CityNewsLookData` (tested); the picture is the city view's own, on `World`: front, first block, raid at hand.
**Not in the game:** it needs the browser rules' campaign and the new city view as a screen.
**Built:** E1, E2, G2, G1. **Next:** G3.
**Waits:** G3 for Solace's helix as their HQ (group end); E1's street half for group world.
**Stand-ins:** talents, sites 11 and up, which site opens after which. "Quick after ten runs" was judged from frames, not by a player.
