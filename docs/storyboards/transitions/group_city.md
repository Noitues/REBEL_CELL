# Group "city": what is shared
Boards: `city_view.md` (the screen), `B1_pick_site.md`, `B2_send_somebody.md`, `G5_market.md`, `poses.md`. Stills: `tools/city_view_lab` (`-- --out=<dir> --shots=a,b`); sheets: `make_sheets.py <dir>`. Lab only; no game code was touched.

## Shared
- **One picture, one hand, one line, one verb.** Every edge here moves one of the four and leaves the others still.
- **Input is always open.** A sequence shows what was already accepted.
- **Preview and result come from one place:** the rules' preview of Heat and raid. No view counts by itself.
- Night values: ours 92, theirs 25, a lamp's pool 163.

## Order of building
1. The city as ground: browser city, districts, REST and PICKED (B1 MUST 1, 2).
2. Coins, names, Heat line (B1 MUST 3, 4).
3. Photos, three ways to send, JACK IN (B2).
4. Red dashes for a crossing run (B1 MUST 5).
5. Market in the hand (G5).

After 3 the screen can be played and tried by people.

## Conflicts with other groups
| With | What | Proposal |
|---|---|---|
| Raid (F2) | `RaidBoardStage.arrive()` starts round the raid's own middle, so the city would jump | Start it from the city's REST |
| Doors (B3, returns) | The dive must start at the site's px, with the photo there | As in `poses.md` |
| Raid board | Same mesher, own shaders. The lab includes the board's shader files and changes none | Tell this group if an include is renamed |
| Panels | Pause, HQ, crew hang at px x 926 to 1078, y 0 to 52 | Kept free in every still (drawn as stand-ins); Heat line ends at x 900; Escape is no longer "undo" here |
| Crew panel | No crew page here | Needed: open at one person (second click on a photo), and show who is locked, where, until when |
| Stickers (G2) | Needs a way in | Third tab of the hand, unless a panel takes it |
| E2, F6 | They change the ground this screen lights | They call the same per-district power |

## Open questions, with what we do meanwhile
| # | Question | Default |
|---|---|---|
| 1 | Is the next raid's start and target known before the run? | Yes; what is drawn is what comes |
| 2 | Heat per run, and exactly what a win gives | Taken from the rules' preview; +8 and the three signs are placeholders |
| 3 | Can a lost site be taken back at once? | Yes, at its old tier |
| 4 | Person first or place first? | Both |
| 5 | What does the market sell, for how much, and is money spent here or in the panels? | Here; see G5, 7 |
| 6 | HQ health as ten bars, though it is a percentage? | Yes; the number on hover |
| 7 | Is a new district map needed when the browser city's sites 13 to 24 are final? | Yes; one run of `make_districts.py` |

## Not done
No film of today's edges: "today" comes from code and older captures. No human reader yet. No motion was tried; all times are intent. The order paper is not drawn.
