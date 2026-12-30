# The city view as built (stage 2)
Sheet: `city_built.jpg` (stills of the running view). Films: branch `claude/helper-city-films`, `films/city_*.mp4`.
Try it: `tools/transition_lab/city_lab.tscn`; with `-- --edge=b1|b1_cross|b2|b2_keys|b2_person|g5|win|raid` it plays by itself.

## Parts (`scripts/ui/city_view/`)
| File | Job |
|---|---|
| `city_view.gd` | Input, what is chosen, when what sets out. Signals `jack_in(site, person, photo, coin)`, `bought`, `pulled_out`, `person_opened` |
| `city_view_model.gd` | The facts it is given: places, who holds what, Heat of each run, the raid it would bring with its way, goods. It works out no rule |
| `city_view_choice.gd` | A place, a person, people or goods; no clock |
| `city_moves.gd` | Every number on its way, sent on from where it stands. So no press waits and nothing jumps |
| `city_view_ground.gd`, `city_view_mesher.gd`, `shaders/city_view/` | The browser city in light |
| `city_view_signs.gd`, `city_hand.gd`, `city_hand_photo.gd`, `city_good.gd`, `city_heat_line.gd` | What is drawn over it |

All times, sizes and places: `content/config/city_view_look.tres`. The rules' stand-in: `tools/city_view_lab/city_lab_campaign.gd`.

## Joining the real campaign
1. Fill a `CityViewModel` from the rules' preview, call `open`, and `show_model(model, by)` after every deed (`by`: "repair", "recruit" or nothing).
2. Listen to the four signals. `photo` and `coin` of `jack_in` are where the dive (B3) starts.
3. Whoever opens a panel calls `hold(true)`, and `hold(false)` after it: a move stops where it is and goes on; only a photo held by hand goes home. The panel's own photo of the screen hides what shaders still move.
4. `CityMeshes.of_session().open(city, look)` at game start; the view borrows the city from it.

## The light (judged beside `plates/city_night.jpg`: `city_plate.jpg`)
Main roads and the ring are rivers of warm light, all others creeks. Thousands of small warm windows on both sides; tubes and signs only in the heart of a quarter, on our ground. Mean brightness of 255 at REST, signs and lamps left out: ours 66, theirs in open tiers 36, tiers not open yet 26, nobody's 25; red lamps on some high roofs, Solace green on the great blocks. The water has a net of light that moves; what is far off lies in haze; a green beam stands on their HQ.
Not as good as the plate: no curved roads or bridges of light (the browser city has straight streets), their HQ (`GenomeCore`, shared by all views, 200 m wide) is thin from here; so from far off its lengths part by 6 px of dark, one that burns is green all over and one that is out is bare grey stone, the green of their district is only on its great blocks.

## Districts
`make_districts.py` reads `tools/raid_board_lab/fixtures/world_1.json` (written by the browser rules): 14 districts by the rules' number, our HQ = 0. `districts.png`: red = number + 1, 0 = nobody's; green = houses are near, only there a street has light. "No place" is `CityViewModel.NOWHERE`. Their HQ is no district there: number 30, placed by eye. The boss and its powers come with the model; which power hangs at which height of the tower is the lab's order (`POWERS`), not a rule.
A tier 3 place shows its power's sign (`CityPowerSign`, 0 to 4 from the helix's foot up) beside its tier, and struck out among what it gives.

## For the groups that show news in this city
On `CityViewGround` (`view.stage`):
- `set_front(id, from, share, wakes)`: `share` of a district's built ground is lit, the nearest to `from` first: streets white-hot, then houses a cluster at a time (group answer's front). Less share runs it back (F6). `wakes`: the same without heat turns shut ground into theirs (G3).
- `keep(id)`: stays lit when all else goes dark. `set_seed(id, metres)`: lit round its site whatever the front does.
- `set_tower(bars, gate)`: the five lengths of `GenomeCore` from the foot up, each on or off; the gate 0 to 1.
- `reach(id, from, share)`: how far from `from` that front stands, in metres.
`model.raid = {to, way, told}`: a raid is at hand (F7). No place can be taken, all goes 25 % darker but the wanted district, its ring and way are drawn, the Heat line says RAID at the line that was crossed; the market stays open. REST takes in where they start. `told: true`: another group draws ring, way and name.
`view.marks.hq_away = true` leaves out our HQ's coin (G2).
While `view.news` is true the view leaves fronts and tower alone; otherwise it plays them itself after `show_model` (0.6 s, from the site, once the camera stands; ground that opens wakes from our side).

The older lab (`tools/city_view_lab/city_view_lab.tscn` with `CityViewStage`, `CityViewMarks`, `CityViewHud`, `CityPhoto`) is kept only for the labs built on it; it goes when they have moved.

## Changed from the boards, after seeing it move
- The signs have words (every first reader guessed), and look for a free spot so that they hide no place.
- The empty ground round the city is water, with our lights in it.
- PULL OUT is on the photo of who is locked, in two clicks, with its Heat on the line.
- A photo in the air shows the name of the place under it above the coin.

## Fresh readers (subagents)
Named by all: whose ground is whose, who goes where, who is free, money, what REPAIR changes, PULL OUT with its price and its raid (8 to 10 of 10), and since round 3 why somebody is locked (9).
Still open: their ground reads as asleep, not as hostile (not asked again since the light is new); why ground is shut; what the boss loses, TIER, UPGRADE.

## What a frame costs
At 1280 x 720, by `--edge=measure` (lines that start with MEASURED):

| Moment | Scripts (`_process`) | City: draw calls, triangles | Whole frame: draw calls |
|---|---|---|---|
| REST | 0.03 ms | 13, 208 000 | 241 |
| Camera on its way | 0.5 ms, worst 0.8 | 4, 147 000 | 213 |
| Picked | 0.03 ms | 4, 147 000 | 228 |
| Raid at hand | 0.03 ms | 13, 208 000 | 233 |

The time in `_draw` is not in it. **The graphics card is not measured:** this machine draws in software (370 to 490 ms a frame), which says nothing about a player's. On a real card, from the repository's folder:
`python tools/run_windowed.py --allow-main-checkout --log city_measure.log -- res://tools/transition_lab/city_lab.tscn -- --edge=measure`

## Not done
The real campaign; sounds; the order paper; a return from a run (E1) and the raid (F2, F6), which are other groups'. The panels' stickers are not drawn here; their room is free. No human reader yet.
