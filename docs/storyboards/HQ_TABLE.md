# HQ is a table of notebooks

**Chosen by the designer on 1 December, to be built right after the join** (order: slice 2, the neon HQ mounted, then this). Source: `art-pass` `docs/DECISIONS.md`, 1 Dec, and briefs DV10 to DV14; layout = option 10 of `docs/handoff/art_dv5/ref/designer_layout_ideas.webp`.

![the table](port_panels/hq_table_still.jpg)

The still is drawn by the engine from the port's own kit: its covers, marble, fight paint and sticker words. Nothing in it works yet; the stripe over REPAIR is the kit's shine, caught halfway. Script: `port_panels/hq_table_still.gd.txt`; it runs on `port-campaign-b`, not here.

## Ruled
- Four closed books in a fan, full screen: `/root` upright in front, ROSTER left, ARCHIVE straight behind, WAR CHEST right. No neon panels.
- One small title box on every book, no lines in it. WAR CHEST climbs. ROSTER and ARCHIVE keep the game's covers; the ROSTER's skulls stay, no new ones.
- `/root`: title, wheel and REPAIR sticker, nothing else. The hub reads DOCTRINE. REPAIR lies clear of the wheel.
- The desk is old wood (designer, 31 December: "table should be wood"), with a few of our stickers and words near its edges. Our own signs are carved into it with a knife: straight cuts only, older ones worn, one or two fresh, some half under a book; a tally has a stroke for each raid we held off. They are part of the wood: no hover, no peel. No props. No people, no red.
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

Weapons (order, slots, the weapons screen) are a spread of WAR CHEST, on post-its, no weapon stickers (orchestrator, 31 Dec).

## How it plays
1. From the city map the camera comes down on our HQ; the desk lies under it. The way in and out belongs to the city group.
2. The mouse on a book lifts it a little; the keys 1 to 4 open the books from left to right. A click slides it to the centre while it turns upright, then it opens (`NotebookStage`). The others stay on the desk, darker.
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

## Look file (there)
`content/config/hq_table_look.tres` (`HqTableLook`): places, turns and sizes of the books, title box, wheel, REPAIR, desk, strips. The still is drawn from it. Carvings: `carved_shapes` (two points for each straight cut), `carved` (place, size, turn, how fresh), `cut_*` (the knife), `tally_*`. The table's light: `top_level` (closed, open). `lift`, `lift_grow` and `open_at` are first guesses until step 1 moves.

## Stencils (approved 31 Dec, not wired yet)
![all twelve](port_panels/doctrine_stencils.jpg)

Six are the kit's, LEAK is the drop alone (DV8), five are new: beacon, parachute crate, closed case, long bench, house with a keyhole. Source: `port_panels/doctrine_stencils.gd.txt`.

## As built
Steps 1 to 4 stand and the game opens the table (`BGame.open_hq`, over the whole screen): `scripts/ui/hq_table/`, `HqTable`; tests `test_hq_table.gd`, `test_b_screens_flow.gd`. Step 5 is half done: nothing opens `BHqScreen` any more, but its file, scene and tests stay until the answer group has moved to the table. Films: `tools/hq_table/hq_table_game.tscn -- --book=0..3` (in the game), `hq_table_lab.tscn -- --book=0..3 [--leaf=0..2] [--stay]`.
- Books with leaves (`HqLeavesPage`, `HqLeaf`) turn with the stickers on the right page or the keys 1, 2, 3. ROSTER: CREW, POSTS (with the safety net), and HOLSTER while somebody's wheel holds SECOND HOLSTER. WAR CHEST: WORKSHOP, ORDER, ARMORY.
- The strips lie over an open book, so credits can be read while buying. A new number is slapped on, the old strip goes to bits.
- The map's MARKET door still opens the port's weapons screen, which sells the same as ARMORY.
- The twelve wedges are pictures, painted once with the fight's own paper and spray: `tools/hq_table/bake_wedges.gd`.
- The painted wheel has 8 places, the rules' `/root` 20 wedges. Each place stands for one wedge, those with a doctrine and then the lowest free ones, in the rules' order. Where two places do not touch in the rules, and so make no combo, the chalk line between them is thick. A campaign holds six doctrines at most (`BCellDoctrine`: one pick for each of the six milestones, `slots_max` 6), so none is ever unseen; `test_hq_table` checks it. The mouse on a thick line says "These two do not work together here".
- For the answer group `HqTable` has the same calls as `BHqScreen`: `root_rect`, `wedge_middle`, `wedge_outline`, `root_picture`, `root_visible`, `picked`, `closed`.

## Ruled on 31 Dec
The wheel shows the doctrine places; health is the strip HQ 20/20 plus cracks in the paint. The port's numbers stay as they are.

Six paint colours, each for two doctrines; the stencil tells them apart. Two of one colour never lie side by side, on offer or on the wheel, where it can be avoided. This is looks only: the player's choice of wedge is never refused or moved for it.
