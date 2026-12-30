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
