# The city view as built (stage 2)
Sheet: `city_built.jpg` (stills of the running view). Films: branch `claude/helper-city-films`, `films/city_*.mp4`.
B1 and B2 in motion: `city_motion.jpg`.
Try it: `tools/transition_lab/city_lab.tscn`; with `-- --edge=b1|b1_cross|b2|b2_keys|b2_person|g5|win` it plays by itself.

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

## For the groups that show news in this city
On `CityViewGround` (`view.stage`):
- `set_front(id, from, share, wakes)`: a district's power has run `share` of the way from `from` to its farthest edge; torn edge, brighter in front; less share runs it back (F6). `wakes`: the same front turns shut ground into theirs (G3).
- `set_tower(bars, gate)`: five bars of light from the foot up, each on or off; the gate 0 to 1.
- `reach(id, from)`: how far that district goes, in metres.
While `view.news` is true the view leaves fronts and tower alone; otherwise it plays them itself after `show_model` (0.6 s, from the site, once the camera stands; ground that opens wakes from our side).

The older lab (`tools/city_view_lab/city_view_lab.tscn` with `CityViewStage`, `CityViewMarks`, `CityViewHud`, `CityPhoto`) is kept only for the labs built on it; it goes when they have moved.

## Changed from the boards, after seeing it move
- **The signs have words.** Every first reader guessed at them.
- **They look for a free spot** (under the coin, left of it, over the name), or they hid the place next door.
- **The sea is there.** The empty ground round the city is water, with our lights in it.
- **PULL OUT** is on the photo of who is locked, in two clicks, with its Heat on the line.
- **A photo in the air** shows the name of the place under it above the coin: the photo hid it.
- Red slash only over a place where nobody can be sent, not over all other ground.

## Fresh readers (three subagents, one still each)
Named by all who were asked: whose ground is whose (8), who goes where (8), who is free (8), money and RECRUIT's price (10), what REPAIR changes (8), PULL OUT with its price and the raid it causes (8).
Weak: the raid read as "only if I act" at 6, so the line now says BRINGS A RAID; "+1 BLOCK" was unclear and is ROADBLOCK now. Neither change was read again, nor were the look's last changes (tower, haze, darker shut ground). Still open: why somebody has a padlock (5; words on hover), what TIER means.

## Not done
The real campaign; sounds; the order paper; a return from a run (E1) and the raid (F2, F6), which are other groups'. The panels' stickers are not drawn here; their room is free. No human reader yet.
