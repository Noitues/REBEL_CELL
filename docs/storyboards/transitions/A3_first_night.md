# A3: NEW CAMPAIGN TO THE FIRST CITY, 8 s once, 2.5 s after that
Sheet: `A3_first_night.jpg` (the city as built, `city_built.md`).

## 1. Idea
In a dark city one light goes on, then our three districts, then all the rest turns out to be theirs. The player's first act is for that one house, and it opens the first three ways out.

## 2. From and to
- **From:** the start page (A2), START pressed. The city stands behind the glass at the title's pose.
- **To:** REST, start of B1: HQ and three districts ours, three lamps, three people, Heat 0; the eye on START HERE.
- **Carries across:** the tower and our house.

## 3. Today
Filmed (`firstnight_today.tscn -- --edge=A3`, 6 fps): one frame of grey-violet fog with loose coins, a page in a wipe, the city missing or half built for 0.5 to 0.7 s, then everything at once. A red TARGET ring is the only pointer. Nothing says who or what.

## 4. Shots
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.5 | Glass falls away | title pose, still | nothing yet | nearly black, tower a black shape | none | page out | all |
| 2 | 0.5-1.3 | One house flickers on, twice | still | the only light | pink spill on its street | none | yellow US, 1.0 | rest |
| 3 | 1.3-1.9 | Our three districts switch on, nearest first | still | outwards from the house | warm windows, street by street | front, as E2 | none | tower |
| 4 | 2.1-3.2 | Five bars light on the tower, red lamps run out from it and stop at our border | still | tower, then the word | red points on dark | front | red THEIRS, 2.6 | our ground |
| 5 | 3.2-4.5 | Up to REST | one move, `travel` | our house | unchanged | none | words wiped first | all else |
| 6 | 4.5-4.9 | Chevrons on our house; the choice of three upgrades opens. **The player's time** | still | chevrons, then stickers | city -35 % | none | page of "panels" | tower |
| 7 | pick +0.0-0.5 | It flies to the house and slaps on; a ring runs out to our border | still | the house, then outwards | none | ring | page out | their dark |
| 8 | +0.5-1.2 | Where the ring crosses the border three lamps fall | still | along the pencil | three cones | none | START HERE, a line to each | tower |
| 9 | +1.35-1.95 | Red loop round the tower | still | there and back | none | none | END THERE | ground |
| 10 | +1.95-2.55 | Three photos dealt, Heat line in at 0 | still | the hand | lamps strongest | none | HUD | city |

A line to each of the three: one arrow alone would be advice. The words go with the first pick (B1).

**Words (all proposals, for the designer):**

| Set | Us | Theirs | Begin | End |
|---|---|---|---|---|
| **1, plainest, used** | US | THEIRS | START HERE | END THERE |
| 2 | THIS IS US | SOLACE OWNS THE REST | FIRST | LAST |
| 3 | WE LIVE HERE | THEY BRICK PEOPLE | TAKE ONE | THEN THAT |

6, 9 and 10 words. Upgrade texts not counted.

## 5. Repeats and skips
**First campaign:** as above. **Later:** 2.5 s without words: 0.3 glass and lights, 0.9 up, 0.3 choice; after the pick 7 to 10 together in 1.0.
A press in 1 to 5 jumps to 6; in 7 to 10 to the end, and does not also pick a site. 6 cannot be skipped. Reduce motion: 6 at once, then the end picture.
**Panels:** their stickers come with 10. Esc opens PAUSE at any time: the shot stands still and goes on after it. Closed in the middle: the campaign is saved at START; loading opens 6, or REST if the pick is made.

## 6. Build list
**CAMERA AND TIMING**
- MUST 1. Path title pose to REST with tower and house in frame.

**LIGHT AND WORLD**
- MUST 2. The tower as a building with five bars (group "end" builds it).
- MUST 3. Fronts from our house and from the tower (E2's, other seeds).

**ACTING, UI**
- MUST 4. `PanelLayer.open(&"hq", &"upgrade")` from 6; way there and back as "answer" does it.
- MUST 5. Four words, three lines, one loop with the city view's pencil.

**DATA:** first campaign or not (profile).

## 7. Open rule questions
Settled by the orchestrator: HQ and three neighbours of three kinds; one upgrade of three, by seed, first of all; three people, given.
1. **A new player cannot judge a raid upgrade before their first raid.** *Default: as the rules say. My advice: show only upgrades whose text needs no trap or order the player has not met.*
2. The title pose needs the tower in frame, our house near px (960, 600). "end" proposes its far pose for the title. *Default: one pose for both, theirs to settle with "doors".*
3. From low down the smoke over our ground is far too large. *Default: off until REST.*

## 8. Checks for a stranger
1. Stop at 1.9 s: "what is yours?" All that is lit.
2. Stop at 3.1 s: "who owns the rest?" One owner, not only the tower.
3. At the end: "where may you begin?" Three places. "Where does it end?" The tower.

## 9. Test entry
`--edge=A3_first`, `--edge=A3_later` (stage 2). Now: `firstnight_stills.tscn -- --out=<dir> --shots=a3_dim,a3_us,a3_three,a3_theirs,a3_down,a3_choose,a3_lamps,a3_done`.
