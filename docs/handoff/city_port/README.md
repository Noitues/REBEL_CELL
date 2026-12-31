# The city as the port's map (slice 3 of JOIN_PLAN.md)

Written against `port-campaign-b` f5b1b990b and tested in that tree (9 of 9, 31 Dec). Not in the game: this branch has not got the port's classes, so the
folder is hidden from Godot. In the joined tree the files go to:

| Here | There |
|---|---|
| `city_campaign.gd` | `scripts/ui/city_view/` (takes the place of the old one, same class name) |
| `port_places.json` | `content/city/` |
| `test_city_campaign.gd` | `tests/unit/` (takes the place of the old one) |

## Every site has a place

The drawn city was made for this: five districts lie beside our HQ, in a ring, and five at the edge. So each chain goes outward.

| Chain | Tier 1 | Tier 2 | Tier 3 |
|---|---|---|---|
| A | Raven Mast | Iron Yard | Iron Yard, second stretch |
| B | Fog Harbor | Anchor Harbor | Coil Station |
| C | Pepper Market | Dynamo Station | Dynamo Station, second stretch |
| D | Crane Yard | Piston Garage | Silk Market |
| E | North Mast | Chrome Garage | Bolt Station |

Only three districts lie in the middle, so A and C share their outer one. Tier 2 opens tier 3, so a new player never sees two sites wait at one place.

**For fight and rooms:** `RunOnStreet` must take the street from `CityCampaign.place_of(id)` (place, stretch), not from `RunWorld.place_of`: else the
camera dives to one district and the run stands in another. The five edge districts and three middle ones must each hold a street; not tried here.

## What CityView needs from the game

- **To open:** `CityCampaign.of(gs, TitleCity.places(...), way)` whenever `gs.c.screen` is `map` or `brief`, and again after every move.
- **Moves it asks for:** `run_move(place, person)` gives `site:ID@OP`; `ws:repair` for the repair sticker. A refusal comes back worded by `BWords.why`.
- **On `brief`:** the raid's dashes and ring stand in the city; DEFEND opens the raid's page.
- **After a won run:** the order is claim, `nreward`, then `map` with `c.adv` (stay, or move into the site just won: `advance:no` / `advance:yes`).

## What it shows, and how it is worked out

- Heat of a run: `clear_heat` and the way there. Fights in the run can add more; that is not foretold.
- The five bars on their tower: AUTOCLAVE's abilities, each off while its tier 3 site is ours (found by the group "answer").
- A raid that is due while "stay or move in" is open already stands in the city.
- The raid a run brings, and where it goes: the rules' own `RaidSiteBuilder.target`, on the campaign as it will be after that win.
- Everybody can be sent, from where they are posted (`crew[i].from`); the orchestrator confirmed it, J2.12 locks them (open in DECISIONS.md).
- The sign for one place is worked out for the first person who can go; `heat_of` and `raid_to` give it for any other.

## Seen

`tools/transition_lab/port_rounds_lab.tscn` plays the first three runs of seed 2 on our city, from facts recorded in the port's tree while its bot played by the
rules (`port_rounds.txt`). The raid that A3 was said to bring came, to the place shown. The bot normally deletes raids (`dev:calm`); here they were kept. In a whole campaign
of the bot (won, nine sites) every run lay where the city showed it.

## Not there yet

- No sign in the city: `advance` (the city will ask it at the place just won), `station`, lie low (`shop:heat`), safety net, bench / field / sell, workshop, doctrine picks (counted at our HQ only).
- The view does not draw `from`, and does not dim the people who cannot reach a picked place (`why_not` tells).
- The names and signs of the boss's five powers are still J2.12's, so a tier 3 place does not yet say which one it takes (`free[..].power`).
- Site names of the port ("Neon Avenue at ...") are not shown: the drawn city's own names stand there.
