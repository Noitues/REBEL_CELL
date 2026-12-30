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

## The round: `CityRound`, for who joins the real campaign
Lab: `tools/transition_lab/round_lab.tscn -- --edge=run|lost|raid`.
1. `CityMeshes.of_session().open(city, look)` at game start. Make `CityRound.new(seed_of)`, fill a `CityViewModel` from the rules and call `round.view.open`; after every deed `view.show_model(model, by)` (`by`: "repair", "recruit" or nothing). Deeds: `view.bought`, `view.pulled_out`, `view.home_pressed` (something is to be chosen).
2. `sent(site, person)`: make the run. `in_street`: the camera is the run's; what the run has where goes into `round.way.run_of`.
3. The run's end: give `run_over(CityTurn.of(site, person, lost, before, after), end)` the `RunEndStage`. Its verb leads up, the news are played, then `free`.
4. A raid at hand after `free`: `RaidAtHandCity`, `RaidToPosts`. Its board: `raid_on(board, prepared_id, after_of)`; NEXT on its last picture leaves it, then `free`.
5. `hq_fell(record)`: the raid took our HQ. Board and picture stay at the black door; the campaign answers with `close_file(facts, file)`: `HqLost` goes up over the city and `file` (H6, `with_file`) comes down there. `file` says what is pressed; H7 takes it (`FileLeaves.start`). Lab: `lost_to_title.tscn`.
6. A panel calls `view.hold(true)`, and `hold(false)` after it.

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

## Fresh readers
Named by all: whose ground is whose, who goes where, who is free, money, REPAIR, PULL OUT with its price, and why somebody is locked. Still open: their ground reads as asleep, not hostile; what the boss loses, TIER, UPGRADE.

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
The real campaign and the run itself between `in_street` and `run_over`; sounds; the order paper. The panels' stickers are not drawn here; their room is free. No human reader yet.
