# CREW POWERS: storyboard
Drawn: `crew_powers.jpg`. Two sequences on the map: the FIXER sets a sprung trap again; the GUNNER moves a roadblock while they walk.

## 1. Idea
Somebody of ours did that. One grammar for every operative: **their beacon answers, then the piece moves.** The player feels company, in half a second.

## 2. From and to
Walk phase, map, camera still. Before: a sprung trap's grey print with a spanner badge (FIXER), or a roadblock with grab handles (GUNNER). After: the trap ready, or the roadblock elsewhere; the beacon back to rest and its one use gone from the crew row. The beacon and the piece carry across.

## 3. Today
- FIXER: the print and the badge exist (`_set_again`) and are good. At the click the sticker simply is there again; the beacon does nothing, the badge vanishes everywhere at once.
- GUNNER: the extra move is a number in the hand. Nobody knows whose it is.
- SAPPER and HACKER work in planning (one more roadblock, one more FALSE ORDERS). No sequence: their extra piece wears a stripe in the class colour on its card. That is `plan_place`.

## 4. Shots
| # | Piece | Time | What happens | Eye, and what leads it | Light and effects | Marks and UI |
|---|---|---|---|---|---|---|
| 1 | **FIXER**, offered | from the moment a trap is sprung | Its grey print stays on the road, spanner badge on it, still. No beat: it can wait | Nothing asks for the eye | none | Print at 55 %, badge |
| 2 | pressed | 0-0.12 | The FIXER's beacon flashes once, bottom to top; its row in the crew list too | Beacon (edge of the eye) | Class colour, one flash | Other badges start to peel |
| 3 | | 0.12-0.3 | The spanner turns a quarter: one tooth, stop. The print's rim closes | Badge | One spark | Badge turns 90 degrees |
| 4 | | 0.3-0.52 | A fresh sticker slaps over the print, full colour | Sticker | Trap colour | Slap 0.22 as when placed; then the ready ring |
| 5 | | 0.52-0.8 | The badge flies back to the beacon; the crew row loses its spanner | Sticker stays | none | All other badges gone; ring beats |
| 6 | **GUNNER**, a roadblock is lifted | 0-0.12 | Beacon flashes once | Beacon | Class colour | Roadblock in hand, its old place a print; streets it may go to marked as in planning |
| 7 | set down | 0-0.6 | The barrier DRIVES there along the street, low, on its wheels, dust behind; slaps down | Barrier | Dust line | Old print gone at arrival; one pip less in the crew row |

If the moved roadblock lays a bike down, SPILL starts at the slap (`spill.md`, shot 1). If the trap set again springs, its own board plays; nothing here changes it.

## 5. Repeats and skips
FIXER once a raid (last raid: once for each FIXER on duty). GUNNER one move a round, up to three a raid. 0.8 and 0.6 s, the same length every time; both can be pressed through: the next click ends them. Reduce motion: beacon lit 0.4 s, piece in its new state.

## 6. Build list
- **MUST 1 (marks).** `site_beat` for a beacon (shared with `site_powers`) plus the crew row's pip.
- **MUST 2 (marks).** The again-slap: badge turn, sticker slap over the print, badge home. All pieces exist; this is a cue list.
- **MUST 3 (marks).** Barrier drives along `model.path`, shared with "a roadblock moved while they walk" (group raid2). One implementation, theirs; the beacon flash is ours.
- **MUST 4 (data).** Who did it: `by` (crew sign) on `again` and `moved`. In the last raid several FIXERs can be on duty, each for the corners near their place.
- NICE: class stripe on SAPPER's and HACKER's extra cards.

## 7. Open rule questions
- Anybody may move ONE roadblock a round; the GUNNER adds one. Which move is the GUNNER's? Default: the last one used, so the beacon flashes for the move beyond the ordinary one.
- A doubled trap set again is doubled still (browser build). Default: its double edge comes back with the slap.
- The brief says "an operative's own move while they walk". Only FIXER and GUNNER have one in the book. Default: no others.

## 8. Checks
1. "Who made that trap ready?" They point to the FIXER's beacon.
2. Straight after: is another spanner on the map? No.
3. A trap set again looks exactly like one never sprung.
4. The STEP button never waits for either.

## 9. Test entry
FIXER: repo `raid_extras.json`, the frame before `again`, then `again` (`raid_extras_mock.tscn` plays it). GUNNER: repo `raid_hand.json`, the frame before `moved`, then `moved`.
