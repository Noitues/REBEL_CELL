# GROUP: ENDINGS AND SPOILS

**One idea.** Every raid ends at the same house in the same shot. Its **windows** say what happened: amber = still ours, cold white = they are inside, orange = we burned it. Red cross = found. Yellow loop = burned or held. 0s and 1s = a unit (in play), a person or the HQ is out; never a site.

## Shared pieces
1. **Door shot:** last step, push 0.75 s, breath; 160 m, HQ 240 m; house at 0.66 of the width.
2. **House:** `RaidBoardHideout` in all endings, an HQ version, one window uniform (colour, share).
3. **Sheets** from bar to paper.
4. **Report** with rows as cues; word by ending.
5. **Cue list, `hush`, fire** from FLASHOVER.
6. **Hand-over record** to the city view.

## Rhythm of a raid
Last step, 1.5 s to the breath, (question), ending 2-3 s, report 1.8, choices, 0.9 out. Unasked, a found raid takes 4.6 s from the last step to NEXT, a burned one 6.2. Presses that decide nothing: one (NEXT on the report), today three.

| Seen | How often |
|---|---|
| report, leave_board | every raid (about 4 a campaign) |
| spoils_keep | up to 3 |
| end_found, end_burned, spoils_gain | 1-2 each |
| at_the_door | 1-3 |
| end_hq | 1-2 |
| end_taken, end_held | 0-1 |

## Conflicts
- **Digits:** the site's burst (built) should go, or a lost person is not seen. This narrows "digits = something ending": **needs a yes**.
- **Red cross on a surviving HQ** (built) must go.
- **Bonfire at the HQ** (built) reads as burning it: end_held replaces it.
- **end_burned:** units arrive after the fire, while the rule frame has them there at once. Only the showing waits.
- CELL HOLDS (art bible) or ALL BURNED (newer): both, by ending.
- raid1 owns the order paper; end_taken B needs all places listed on it.

## Rule questions, with defaults
1. Site lost though nobody got through? Default: yes, as in the rules.
2. DOWN in this raid? Default: no such state, not shown.
3. Place a kept work elsewhere? Default: no.
4. Paper when the campaign is lost? Default: no.
5. Missing in the frames: HQ health, `drop`, `piece`, places' fate, people lost. Default: export them.

## Faults met
- `RaidBoardView.open` **straight on a `stay` or `done` frame raises script errors** (`marks.model` is null in `lot_by`; `go` is null in `_report`). Shortcuts and resuming a save need this fixed.
- No recording: a fallen place, a clean last raid, HQ at 0, two picks.

## Build order
1. The `open` fault, the missing fields and exports.
2. Door shot and house: end_found, then report.
3. end_burned (cues on what is built).
4. at_the_door, end_taken A.
5. spoils_keep, spoils_gain, leave_board (with the city view's author).
6. HQ house: end_hq, end_held; end_taken B last.

**Not verified:** today's STAY and HQ endings (no film finished); frequencies are estimates.

# HAND-OVER TO THE CITY (raidend to cityraid, F6)
For `transitions/F6_raid_over.md` (branch `claude/helper-cityraid`). `leave_board` ends where F6 begins; nobody draws the same second twice. **Proposed: the record is not built yet**, it comes with part 2.

## The picture handed over
| What | On the last raid frame | Who has it from then on |
|---|---|---|
| Camera | The raid's own pose (yaw 90, pitch 58, `_fit`: about 4400 m), still. Never the door pose. | F6 tilts from it, F2 backwards |
| Report | Gone. It leaves downward in the first 0.2 s after NEXT, or before the first choice, and does not come back | - |
| Evidence bar, order, crew, cards | Gone by 0.35 s; the Heat line's place is free | F6 brings the Heat line at 1.0 s |
| Blueprint, units, fires and foam of the traps | Out by 0.7 s; a fire of ours at the site stays | F6: embers |
| The house | Stands, its windows as the ending left them: cold white (found), burning (all burned), amber (held). At 4400 m it is about 10 px: the mark says it, the house only agrees | Leaves with the raid's houses when the light front changes its block. Until then nobody switches it off |
| The mark | One per place: red cross or yellow loop, middle on the house's middle (not on the crossing) | F6 keeps it on that city point while it tilts |
| Owners, HQ bars, hand | Still as before the raid | F6, after landing |

## Two ways there
1. **From the map**, after the last choice (`keep`, KEEP NONE): the camera is there already. 0.9 s.
2. **From the door**, when nothing was to choose: camera 160 (HQ 240) m to the map in 0.75 s, then the same 0.9. The report goes down while the camera starts.

A press jumps to F6's end picture, not to ours. Reduce motion: both are left out. HQ at nothing: no hand-over, the campaign's end takes it.

## The record
One read-only object, made when the raid is over; the city reads nothing else of the raid.
| Field | Type | From |
|---|---|---|
| `pose` | centre (city metres), metres across, yaw, pitch | the stage's camera |
| `marks` | list of {id, name, city point (house's middle), kind: CROSS, LOOP or NONE, half: half width and half height on our last frame, px at 1280x720} | `RaidBoardLot.middle()`; result `places` |
| `places` | list of {id, name, taken, burned}: only the raid's targets | result `places`, filtered by `targets` |
| `holds` | bool | result |
| `people` | list of {who, gone}: true = taken, false = stayed behind | result `people`; the ordinary raid's `who` is made one entry when it is lost |
| `hq` | {before, cost, back, after} | result `hq` |
| `lost_upgrade` | id or empty | result |
| `works` | what was built and is kept, with its place | `built`, the plan's works |
| `embers` | city points that still burn: the site when all was burned | the house's `fire` |

**`id` is missing today:** the raid's data knows its places by name only (`targets`, `sites`, result `places`). The city view knows them by id only, so whoever starts the raid must put the id into `targets`.

`taken` is true for burned places too. Who is *freed* the raid does not know; that comes from the campaign.

## What each side must not do
- Raidend: no change of owner, no lamp, no light front.
- Cityraid: no second cross or loop drawn on; it takes ours over at the same pixel, same size.

## Open
1. HQ at 0%: **decided, no report** (`end_hq` 6b). The fall of the HQ goes over to group "end", `transitions/H6_case_file.md`: their folder comes down on the dark city. `film_end_hq0.jpg` shows it: no paper, only NEXT.
2. Smoke over an all-burned site is as high as the house twice over and hardly seen at 4400 m. F6 found its embers too weak too. *Default: the city view draws its own, larger glow from `embers`.*

# IN THE REAL VIEW (30 December)
`scripts/ui/raid_board/raid_board_endings.gd` joins house, door shot, choice, endings, report, gain and keep. Films: `raidend_lab.tscn -- --edge=end --raid=found|stay|spoils|last|held|hq0|hqfalls|two` and `--edge=fell` (`--press=<seconds>` presses once); sheets `film_end_*.jpg`, frames `key_end_*.jpg`.

**Differs from the boards:**
- Whoever is caught without having stayed goes the same way (their light breaks into digits), but nothing burns: only STAY burns.
- Under BLACKOUT the house at the door has its light, from the push on.

- **The HQ falls (6b):** all light and the sign go out, 0.4 s of dark, then all that was in it storms out as white and pink digits, from the ground up. Its walls stay, black, for that is the picture H5/H6 starts from (6b has the house itself break up). Nothing is pressed: `go_pressed` comes by itself 3.4 s after landing. A press goes there at once. NEXT is only there with reduced motion or when the frame is just shown.
- **The board is left where the ending stands** (house or map); see `transitions/F6_raid_over.md`.
- **From the black HQ to the case file:** `HqLost` (`scripts/ui/transition/hq_lost.gd`), 3.9 s, in the one `World`: up to the map, on to `HqPose.far()`; the raid's light runs home, then our ground goes out from the edges to the HQ (H5's dark), and H6 lost starts from that picture. `HqLost.play(world, board, raid, ours)`, then `ended`. Whoever owns the campaign's end calls it when `go_pressed` comes from a fallen HQ. Film: `--edge=end --raid=hqfalls --file` (sheet `film_end_hqfalls_file.jpg`); the recording is from another campaign than the city's lights, so which districts are lit is only staged.
- **They come too late (end_burned beat 5):** the first three come round the corner from 0.6 s, 0.2 s apart, by the street the rules had them come; the loop is at 1.5 s, the report at 1.9. Nobody new on the way: as before.
- **A place falls and the raid goes on (end_taken B):** with several sites the order is a RAID ORDER with a line for each. Back over the map: their cross, 0.4 s later LOST on its line. A place whose person is still being asked waits for the answer. The route to the HQ is not drawn on: it is there already.
- **leave_board:** `RaidBoardView.leave_board()`, after the last choice; then `left(record)` with a `RaidOverRecord`. From the door 0.75 s, then 0.9 s. Where the blueprint goes, its streets are streets of the city again, with their shops' light and cars (without it they were black). A press ends it. It is not for a fallen HQ. The view does not call it: whoever owns the way back to the city does.

**The record, as built:** the marks and `embers` follow the ending that was shown. `places` has the result's own `taken` and `burned`; `taken` = lost to us, `burned` = its blocks are nobody's ground now (false: the corp's). That says nothing of the evidence: `raid_found` has it too, so **ask the mark, not `burned`, whether all burned**. The lines above that say otherwise are older.

**Not there yet:**
- The stickers' shared behaviour (peel, lift, slam into bits). It plugs in at `RaidBoardChoice.open`, `RaidBoardSpoils.point` and `.keep`, and the pick's `leaves`.
