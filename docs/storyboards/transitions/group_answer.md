# Group "answer": what the city shows after a run
| Board | Length | In one line |
|---|---|---|
| `E1_back_to_city` | 1.6 s | the street shrinks to one light, and the light is a place in the city |
| `E2_what_changed` | 0.3 to 4.0 s | the city pays out: WON, GOT, PAID, NEXT |
| `G1_level` | 0.1 s, then on the player's wish | a level waits on the photo; choosing is face to face |
| `G3_new_tier` | 2.8 s and 5.6 s, once each | the dark turns into city; the tower has a door |

Stills: `tools/transition_lab/answer_stills.tscn`; sheets: `make_answer_sheets.py <dir>`; today: `answer_today.tscn`. The city view's lab is used, not changed.

## 1. Shared
- **One order, always:** gains, then price, then what is next. After ten runs the player reads it without looking.
- **One thing moves at a time**, 0.15 s of quiet between two news.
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
4. E1, when "doors" has path and layer and "rooms" keeps the street.
5. G1 with "panels". 6. G3 last: it needs the tower as a building.

## 4. What I need, and conflicts
| With | What | Proposal |
|---|---|---|
| **runend** | Their end state shows Heat **already grown**; then the city has nothing left to pay and a crossed line has no cause on the screen | In D3 / D4 the line comes in with this run's part **hatched**, as B1 left it; E2 fills it. One change in their beat 5 / 6 and their hand-over table |
| **city** | Power of a district as a front from a point; the tower as a building with a bar per power and a gate; hand and coins can be hidden for E1; a lamp's strength per site | They own the shader; I send the numbers, or write it beside theirs if you prefer |
| **city** | Two values are too close or too small for G3: shut against theirs can hardly be told apart in the stills, and the tower's bars are 2 px | shut nearly black (about 10) against theirs 25; the tower at least 120 px tall at REST |
| **city** | Our ground still reads as a green carpet | theirs; nothing here depends on the colour |
| **cityraid** | F7 begins on B7: REST, no lamps, city -25 %, line and sign red, photos with their signs | they never redraw the line; the red dashes of B1 may start at once |
| **cityraid** | F6 uses `CityNews`, the front backwards, and plays G3 at its end | agreed names before either builds |
| **panels** | CREW and HQ can be opened at a given person or slot; open slot, row of choices | E2's sign as a dot on their tab |
| **doors** | `COLLAPSE` with two carries and a held still | as in `SHARED.md` |

## 5. Open rule questions, with what we do meanwhile
`growth.js` is not in the repository; facts are from `PROGRAM.md`.

| # | Question | Default |
|---|---|---|
| 1 | May Heat stay hatched until the city (above)? | yes; if not, E2 drops beat 6 and starts 7b on the filled line |
| 2 | How many powers has a boss, and does each tier 2 / 3 win take exactly one? | five, as the lab's tower has bars; one each |
| 3 | Do new sites open next to ground just taken, or only with a tier? | whatever the rules return; no lamp, no beat |
| 4 | Is the raid upgrade chosen, as a talent is? | yes, it waits at our HQ |
| 5 | Is a recruit already in the crew, or offered? | in the crew |
| 6 | Heat above 100: a raid after every run | the bar stays full, the number counts on, 7b plays every time |
| 7 | A lost site retaken (+12) | plays as a usual win |

## 6. Not done
No motion was tried: all times are intent. No reader but me has seen the stills. The front on the sheets is painted over two stills. Talents are stand-ins. Sites 11 and up have stand-in shapes; which sites open after which is made up for the stills.
Filmed today: the return after a won and a lost run. Not filmed: today's levels, tiers, a won site on the map (my demo run wins no ground).
