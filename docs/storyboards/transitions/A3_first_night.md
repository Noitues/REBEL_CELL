# A3: NEW CAMPAIGN TO THE FIRST CITY, 8 s once, 2.5 s after that
Sheet: `A3_first_night.jpg`.

## 1. Idea
All of it is theirs; then one light goes on, and it is ours. The player's first act feeds that light and lights the ground they start from: they know who we are, what is theirs, where it ends and where to begin.

## 2. From and to
- **From:** the start page (A2), START pressed. The city stands behind the glass at the title's pose.
- **To:** REST, start of B1: three lamps, three people, Heat 0; the eye on START HERE.
- **Carries across:** tower and pink light.

## 3. Today
Filmed (`firstnight_today.tscn -- --edge=A3`, 6 fps): one frame of grey-violet fog with loose coins, a page in a wipe, the city missing or half built for 0.5 to 0.7 s, then everything at once. A red TARGET ring is the only pointer. Nothing says who or what.

## 4. Shots
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.5 | Glass falls away | title pose, still | tower, tallest shape | city nearly black | none | page out | light |
| 2 | 0.5-2.0 | Five bars light on the tower, then red lamps run out from it over every roof | still | out from the tower, to the word | red points on black | front of light | red pencil THEIRS, 1.2 | our house |
| 3 | 2.0-2.9 | 0.3 s darker, then one house flickers on, twice | still | the only warm light | pink spill on its street | none | yellow US, 2.6 | tower |
| 4 | 2.9-4.3 | Up to REST | one move, `travel` | the light | unchanged | none | words wiped first | all else |
| 5 | 4.3-4.9 | Chevrons on our house, three upgrades rise out of it. **The player's time** | still | chevrons, then stickers | city -35 % | none | stickers | tower |
| 6 | pick +0.0-1.05 | It flies to the house and slaps on; power runs out through our quarter | still | the house, then outwards | our ground comes up | front, as E2 | two stickers drop | their dark |
| 7 | +1.20-1.70 | Three lamps fall, coins and names | still | the arc | three cones | none | START HERE, one line over all three | tower |
| 8 | +1.85-2.50 | Red loop round the tower | still | there and back | none | none | END THERE | ground |
| 9 | +2.50-3.10 | Three photos dealt, Heat line in at 0 | still | the hand | lamps strongest | none | HUD | city |

One line over all three sites: one arrow would be advice. The words go with the first pick (B1).

**Words (all proposals, for the designer):**

| Set | Theirs | Us | Begin | End |
|---|---|---|---|---|
| **1, plainest, used** | THEIRS | US | START HERE | END THERE |
| 2 | SOLACE OWNS THIS | NOT THIS | FIRST | LAST |
| 3 | THEY BRICK PEOPLE | WE LIVE HERE | TAKE ONE | THEN THAT |

6, 7 and 10 words. Upgrade texts not counted.

## 5. Repeats and skips
**First campaign:** as above. **Later:** 2.5 s without words: 0.3 glass and light, 0.9 up, 0.3 stickers; after the pick 6 to 9 together in 1.0.
A press in 1 to 4 jumps to 5; in 6 to 9 to the end, where the same press does not also pick a site. 5 cannot be skipped. Reduce motion: 5 at once, then the end picture.
**Panels:** PAUSE, HQ and CREW are not shown before 9. Esc still opens PAUSE: the shot stands still, and goes on after it. In 5 PAUSE lies over the stickers, they wait. Quit in the middle: the campaign is saved at START, loading it opens 5, or REST if the pick is made.

## 6. Build list
**CAMERA AND TIMING**
- MUST 1. Path title pose to REST with tower and house in frame all along (`CameraPath`).

**LIGHT AND WORLD**
- MUST 2. The tower as a building about 760 m high with five bars (shared with G3 and "end").
- MUST 3. Two fronts: red lamps from the tower, power from our house (E2's front, other seed).

**ACTING, UI**
- MUST 4. Upgrades rise from and land on our house, the same row as E2's B4.
- MUST 5. Four pencil words, one arc, one loop; exist in `CityViewMarks`.

**DATA:** first campaign or not (profile).

## 7. Open rule questions
1. At the start only our HQ is ours; the brief says "those sites round it are ours". *Default: they are lamps: ours to take.*
2. Three upgrades, dealt by the seed, no skip. *Default: yes.*
3. **A new player cannot judge a raid upgrade before their first raid.** *Default: as the rules say. My advice: in the very first campaign the chevrons wait until the first raid is at hand; a plain press on our house then lights the ground.*
4. The title pose must have the tower in frame, our house near px (960, 560). *Default: asked of "doors".*

## 8. Checks for a stranger
1. Stop at 2.8 s: "what is yours?" They point at the light.
2. Stop at 1.9 s: "who owns the rest?" All of it, not only the tower.
3. At the end: "where may you begin?" Three places. "Where does it end?" The tower.
4. Tower and light are in every frame from 2.0 s on.

## 9. Test entry
`--edge=A3_first`, `--edge=A3_later` (stage 2). Now: `firstnight_stills.tscn -- --out=<dir> --shots=a3_dim,a3_theirs,a3_us,a3_down2,a3_choose,a3_ground,a3_lamps,a3_done`.
