# HQ is a table of notebooks

**Chosen by the designer on 1 December, to be built right after the join** (order: slice 2, the neon HQ mounted, then this). Source: `art-pass` `docs/DECISIONS.md`, 1 Dec, and briefs DV10 to DV14; layout = option 10 of `docs/handoff/art_dv5/ref/designer_layout_ideas.webp`.

![the table](port_panels/hq_table_still.jpg)

The still is drawn by the engine from the port's own kit: its covers, marble, fight paint and sticker words. Nothing in it works yet; the stripe over REPAIR is the kit's shine, caught halfway. Script: `port_panels/hq_table_still.gd.txt`; it runs on `port-campaign-b`, not here.

## Ruled
- Four closed books in a fan, full screen: `/root` upright in front, ROSTER left, ARCHIVE straight behind, WAR CHEST right. No neon panels.
- One small title box on every book, no lines in it. WAR CHEST climbs. ROSTER and ARCHIVE keep the game's covers; the ROSTER's skulls stay, no new ones.
- `/root`: title, wheel and REPAIR sticker, nothing else. The hub reads DOCTRINE. REPAIR lies clear of the wheel.
- The desk is tagged all over with stickers, grease pen and graffiti, darkened (saturation 0.75, value 0.8, vignette 0.2) under a 24 % near-white wash. No props. No people, no red.
- A picked book slides to the centre and opens there.
- The numbers are label-maker strips. A change slaps a new strip on, a little askew; the old one goes to binary bits.

## Which book does what
| Book | Holds | From the port |
|---|---|---|
| `/root` | the wheel; doctrine pick; REPAIR (one wedge) | `RootDoctrineLayer`, `doc:pick:N@W`, the `ws:` repair |
| ROSTER | the crew, bench, sell, posts; the safety net | `BRosterBook`; `station:` and `shop:net` move in from the neon screen |
| ARCHIVE | OUR CELL, FILES, INCIDENT REPORTS, the boss's paper | `BDossierScreen`, as in the HQ tab |
| WAR CHEST | workshop devices, inventory, depot, vault, repair of the HQ, deflect heat | the `ws:` and `shop:` moves of `BHqScreen` |

No new rule and no new move: every press is one the neon screen sends today, and what is refused is grey with its reason (`BHqWhy`).

**Has no book yet:** weapon order, weapon slots and the weapons screen. They were not on the designer's table. My pick: a spread of WAR CHEST, on post-its, because weapon stickers are out.

## How it plays
1. From the city map the camera comes down on our HQ; the desk lies under it. The way in and out belongs to the city group.
2. The mouse on a book lifts it a little. A click slides it to the centre while it turns upright, then it opens (`NotebookStage`). The others stay on the desk, darker.
3. Esc closes it: it goes back to its place. Esc on the table goes back to the map. PAUSE, HQ and CREW stay at the top; the same books open there, read only where the game refuses moves.
4. A doctrine: the offered pieces lie torn on the page beside the wheel, one goes on an empty wedge. The answer group gets where `/root` stands, and picked / closed.

## To build
| Step | Done when |
|---|---|
| 1 `HqTable`: desk, four books, strips; one look file (places, tilts, sizes, desk values) | the still, live, over the map; each book opens and closes by mouse and by key |
| 2 `/root` painted: the wheel from `c.doc`, `c.root_dmg`, combos; REPAIR | a doctrine picked and a wedge mended, same state as through the neon screen |
| 3 WAR CHEST spreads | every buy of the neon screen is there, and refusals read the same |
| 4 ROSTER takes posts and the safety net; strips slap and dissolve | one flow test from the map through all four books and back |
| 5 `BHqScreen` goes | nothing opens it any more |

The desk is baked once into a picture when HQ opens: drawn live it is several hundred pieces.

## Open
1. The port's `/root` has 20 wedges for health with 6 places for doctrines; the painted wheel has 8. My pick: the painted wheel shows the doctrine places, and health is the strip HQ 20/20 plus cracks in the paint.
2. Weapons: a spread of WAR CHEST, or their own book?
3. A stencil of our own for doctrines without one in the kit (12 doctrines, 7 stencils). The drop for LEAK is drawn in the still as ruled (DV8).
