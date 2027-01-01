# The city view as the campaign's map in the real game

Switch: `on` in `content/config/city_view_look.tres` (on). Off: the old HQ page, unchanged. On: runs are played on the World too
(`RunWorld.is_on`). Labs and tests:
`CityCampaignMap.forced`; without a real picture (headless) the old page opens, so the older tests still test that page.

## Parts
| Part | Does |
|---|---|
| `CityCampaign.of(...)` | the only place that knows both the rules and the city: today's campaign to a `CityViewModel`, which site a place stands for, who is who. Pure. **New campaign rules need a new one of these and nothing else in the view.** |
| `CityCampaignMap` | the city on the HQ scene: says `bought`, `recalled`, `person_opened`, `in_street`, NETWORK, DEFEND in the campaign's own ids |
| `CityRunMemory` | the city before the open run, so that E2 can tell what changed; for the session, also for a run taken up from its save |
| `HqScene.show_city` | owns the rules and all other pages, as before |
| `RunBridge.to_city`, `home_from_city`, `across` | title up to the city, city home to the title, a change of scene under the standing camera |

## Sites and places
Today's campaign has about 30 sites, the city 13 places. A place stands for the site that can be run there now: a lost one first, then by id. When it is
won, the next one of the same place comes up, so **a place can be ours and still be offered**. Tested to the end of a campaign for both corporations: every
site that can be run is always reached. The corporation's server is their HQ. A place with an Exploit says EXPLOIT. The boss's five powers all stay lit: today's rules know none.

## Every old button, and where it is with the city on
| Old | Now |
|---|---|
| Site on the map, runner, JACK IN | the place, the photo, JACK IN |
| JACK IN at their server | the same three steps; then the old jack, their compound is no street |
| JACK IN while a run is open | BACK TO THE RUN |
| Runner's card, VIEW LOADOUT | a chosen photo pressed again: the loadout |
| RECALL | the photo at its place: CALL BACK |
| Patch the home server, recruit a Breaker | MARKET in the hand |
| Recruit another class, boosts, unlocks, ring segments | NETWORK, MARKET |
| CLAIM, node type, REPAIR, UPGRADE, PATROL IT INSTEAD | NETWORK, the site's card |
| Station somebody, DEFENSE and the armory | NETWORK |
| Raid setup, START DEFENSE, the tide raid | DEFEND; its report leads back to the city |
| Heat terminal, SCRUB | NETWORK, the Heat gauge |
| DAEMONS, minimap, map key, work order, ON AIR | NETWORK |
| Heat, Schematics, home's health | the Heat line, MARKET, the blocks under our HQ |
| Exploits held | NETWORK, the top bar |
| Settings, codex, abandon, quit | PAUSE |
| HQ and crew overview | the notebook's HQ and CREW |
| Venue event, new campaign, the campaign's end | open by themselves, as before |

NETWORK is the whole old page with TO THE CITY on it. What is done there stays there until that is pressed.

## Edges
- CONTINUE: the menu goes, one flight up to the city; the places come up one after the other. QUIT TO MAIN MENU: the same way back.
- JACK IN starts and saves the run first, so the street has its rooms, then the camera goes down to where the run's page has it.
- TO THE CITY: photo, Heat line and the lit house go along into the next scene. Save & quit in the street: the camera comes up, BACK TO THE RUN waits.

## Not done
- The old raid pages still draw their own city. Joining `RaidBoardView` needs the coming raid rules.
- A raid at hand is drawn by the city view itself, not by `RaidAtHandCity`; the way always leads to our HQ, whatever the raid wants.
- Who has too low a Rank for a place is told on JACK IN, not before.
- The boss run and its way home have the old covers.

A place that shares its site with others has up to three streets: the map asks for the run's own stretch (`RunWorld.place_of`), else the street is torn down
under the arriving camera.

Films: `campaign_map.mp4`, `campaign_home.mp4`, `campaign_left.mp4`, `campaign_pages.mp4`. Lab: `tools/transition_lab/campaign_map_game.tscn`. These films are of the old campaign; its page is gone. The page of the joined game is `BCityPage` (docs/DECISIONS.md, 31 Dec), its lab `tools/transition_lab/b_city_lab.tscn`.
