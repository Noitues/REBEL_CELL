# What the city answers after a run, on the port's campaign

In the joined tree since 31 Dec: the rule `scripts/core/b_levels.gd`, the adapter `scripts/ui/city_view/city_answer.gd`, both with tests. The city as
the map (`BCityPage`) calls the adapter. Levels are given on CREW's page (`LevelWay`), doctrines on `/root` (`RootWay`), both reached from the city and back to it.

## Levels (ruled by the orchestrator, 31 Dec; open for the designer)

- **A won netrun gives one level, the player says whom** (J2.12: LEVELS_WON 1, MAX_LEVEL 5, both in `b_levels_config.tres`). A lost run gives none, and the raid gives none.
- They lie in one pool until given. The chevrons stand at everybody who could take one, as in the approved film with two people.
- The offer is the port's own. In the port everybody starts with their signature, so each level is one of three sheets: a MAJOR and two MINORs.
- **The wheel is full at level 4.** The sheet of level 5 replaces stickers that are there (`sheetFull`, the port's own rule for a full wheel).
- It is picked on the map or at the briefing, never while a raid runs. Looking at an offer costs nothing and always shows the same.
- The move is the port's `talent:OP@I@PLACE`, so its page works as it is. That page shows `o.offers`: when nothing waits there it must be given `gs.levels.offer(op)`.
- The bench talent that gives XP does nothing any more once the port's raid is gone. For the designer: a new use for it, or out.

## What stands where

| | Ours, approved | In the port | What the adapter does |
|---|---|---|---|
| E1, E2 won | the block turns ours, the photo is locked there | `claim_site`, then the reward page, then the map with "stay or move in" open (`c.adv`). Nobody is locked | the photo lands at the place, `asked` says the question is open |
| E1 lost | the photo goes to the hand, struck out | gone from `c.crew`, only the name is kept. The safety net can save them once | keeps them in the picture for this one answer; saved by the net: nobody dies, nothing is taken |
| E2 raid | the raid is told last, and what opens is told after it | the raid is queued and starts only after "stay or move in" | tells it at once; it goes where the dashes went, whatever is answered (tested) |
| E2 power | a length of the Core goes out | the same: AUTOCLAVE has five abilities, each off while its tier 3 site is ours | city's `powers`, from the boss's own data; compared with what its fight reads (tested) |
| G2 `/root` | sticker or upgrade | a pick of three stickers after a milestone (`doc_offer`, more in `doc_q`), and MENDER repairs (`mend_q`) | all of them are "something waits at our HQ" |
| G3 tier | TIER 2 after two of tier 1 | each chain opens its own next site; tier 2 with the first win | told when the highest open tier rises, so once for each tier |
| G3 their HQ | after three of tier 2 | after three hacks, so three of tier 3 | their HQ opens with the third hack; three of the five lengths are out by then |

## Who owns the pages

- **The talent wheel is the port's page** (`TalentPickPanel`, in panels' CREW), as the orchestrator sees it too. Agreed with panels (31 Dec): they give CREW opened at one person with the pick open, where the photo
  stands on it, and signals for picked and closed. Our answer opens it from the photo and closes it back to the photo.
  Our `LevelChoice` keeps the photo's way there and back; its own page, slap and notes go. The port lets the player put the stickers on the wheel, so it is no single press.
- **`/root` is the port's page on its HQ screen** (`doc:pick:N@W`: a sticker, then its wedge). Our `RootChoice` keeps the way from the sign to it and back.
  Panels mount that screen too, after slice 2 (ruled), with the same hooks: where `/root` stands, picked, closed.
- **City** owns `CityCampaign`; `CityAnswer.city` only adds the open tier and whom a level can go to. Powers, repairs and a raid that is due are city's since 8ac0adca7.
- **City** asks "stay or move in" at the place just won, and builds that in slice 3 (agreed). The answer ends before it.
- **Fight** calls three things from `BStage`, below.

## How it is used

1. `CityAnswer.leaving(gs, places, way, site, op)` **before** `site:ID@OP` is applied: from the map, which sends that move (fight). In a resumed run: without site and op.
2. When `ready()` is true (map or briefing, the reward settled): `CityRound.run_over(answer.turn(places, way), end)`.
3. `AnswerView.waiting_pressed(place)` and `level_pressed(person)`: `CityAnswer.asks(gs, place)` says which page, for whom, and why the rules refuse it now.
4. **`/root`:** `BGame.open_hq` does it when the city is the map: `RootWay.over(hq, view)` after the table is in the tree and **before** the other `hq.closed.connect`. It hides the wheel, flies, opens `/root` when a doctrine waits, plays the slap,
   closes the table when nothing waits any more, and frees itself. Lab: `tools/transition_lab/root_way_lab.tscn`.
   What a city view raises (a photo in the hand, the sign of what waits) has `z_index` up to 2, so any other page over it needs 3, as `RootWay` gives the table.

## In the view already (this branch, lab run `answer_lab --run=port`)

- No padlock on a photo that is `asked`.
- The names beside the Core come from the model (`power_names`); the port's abilities fit there. The five signs are plain marks from the foot up (ring, diamond, cross, chevrons, triangle), so
  they stay, and `free[id].power` can be shown at a tier 3 place again.
- Chevrons on every photo in the hand that a level could go to. Only the sign is pressed (`level_pressed(person)`), the photo is still taken up to be sent.
- What waits is read from the facts whenever the view gets new ones, so it is there in a loaded game too.

## Left for the joined tree (ours)

- A place that holds two sites of a chain is shown as theirs again when the second one is told, although its first stretch is ours. Agreed with city for now; half and half would be truer,
  once the ground is not lit by district.
- Films: `b_city_lab.tscn -- choices` plays a level and a doctrine in the game itself.

Not covered: a lost fight at their HQ (the port then sends a raid) is told like any other loss; a won one is the campaign's end and not ours.
