# The city view as built (stage 2)
Sheet: `city_built.jpg` (stills of the running view). Films: branch `claude/helper-city-films`, `films/city_*.mp4`.
Try it: `tools/transition_lab/city_lab.tscn`; with `-- --edge=b1|b1_cross|b2|b2_keys|b2_person|g5` it plays by itself.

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
3. Whoever opens a panel calls `end_motion()` first: all stands at its end, a held photo goes home, nothing chosen is lost.
4. `CityViewGround` keeps the finished meshes itself until the one holder (group cityraid) exists; then `_kept` goes.

## Changed from the boards, after seeing it move
- **The signs have words.** Every first reader guessed at them.
- **They look for a free spot** (under the coin, left of it, over the name), or they hid the place next door.
- **The sea is there.** The empty ground round the city is water, with our lights in it.
- **PULL OUT** is on the photo of who is locked, in two clicks, with its Heat on the line.
- **A photo in the air** shows the name of the place under it above the coin: the photo hid it.
- Red slash only over a place where nobody can be sent, not over all other ground.

## Fresh readers (three subagents, one still each)
Named by all who were asked: whose ground is whose (8), who goes where (8), who is free (8), money and RECRUIT's price (10), what REPAIR changes (8), PULL OUT with its price and the raid it causes (8).
Weak: the raid read as "only if I act" at 6, so the line now says BRINGS A RAID; "+1 BLOCK" was unclear and is ROADBLOCK now. Neither change was read again. Still open: why somebody has a padlock (5; words on hover), what TIER means.

## Not done
The real campaign; sounds; the order paper; a return from a run (E1) and the raid (F2, F6), which are other groups'. The panels' stickers are not drawn here; their room is free. No human reader yet.
