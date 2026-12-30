# SPOILS: AN UPGRADE
Panels: `spoils_gain.jpg`. The map behind the sheet is today's; in the plan the door shot stays there, dimmed.

## 1. Idea
Payday. Their paper goes, our sticker sheet comes up in its place, and the player takes one thing for the rest of the campaign. Quick hands, no ceremony: the choice is the event.

## 2. From and to
**From:** report, NEXT pressed; only if the raid paid (all burned, or nearly all in a HARD one; never after the last raid). **To:** spoils_keep, or leave_board. **Carries across:** the place on screen: paper leaves, sheet arrives there. Then the picked sticker, from the sheet to what you carry.

## 3. Today
`raid_board_pick.gd`: sheet rises 0.35 s; the pick flies down 0.35 s; the rest dims; then NEXT.
- The foot says UNPICKED STICKERS FALL OFF, and they do not.
- **NEXT after a pick asks for a press that decides nothing.**
- The old sticker that is given up is just not there any more.

## 4. Shots
| # | Time (s) | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.35 | Report lifts off up left, the sheet rises | Door shot, still | Up with the sheet | City to 20 % | none | Sheet, strip "YOU CARRY", SKIP | City |
| 2 | waits | Three stickers: picture, name, one sentence, rank dots | Still | Left to right | Sheet brightest | none | Pointing lifts one 4 px and tells it | All |
| 3 | +0.0-0.5 | Room: one press. It peels, flies, slaps on its place (0.3); the other two fall off (0.2) | Still | The flying sticker | same | Peel, slap | A rank up lands **on** the one you have and lights its next dot | Strip |
| 4 | waits | No room: it lifts, the others step back; the one you point at below is struck in red | Still | Down to the strip | Others 45 % | none | NO ROOM. PEEL ONE OFF. | Sheet |
| 5 | +0.0-0.6 | Pressed: the old one peels and drops out of the picture (0.2), then the new one lands in the gap | Still | The gap | same | Peel, slap | none | Rest |
| 6 | +0.5 | A second upgrade: three new ones rise on the same sheet. Else the sheet drops and the game goes on by itself | Still | Middle | same | none | "PICK 1 OF 3" again | Strip |

## 5. Repeats and skips
At most three raids a campaign, in fact about once or twice; two picks in a row only after a HARD raid burned clean. Moving parts 0.35 + 0.5 s, always. A press while something flies puts it there at once; it never picks. SKIP takes nothing: sheet drops, on. Reduce motion: sheet there, sticker there.

## 6. Build list
**MUST**
1. Flow: after the last pick go on by itself (0.5 s after landing); no NEXT.
2. UI: unpicked ones fall, the given-up one peels and drops.
3. UI: rank up lands on the carried sticker.
4. Camera: stay at the door, dimmed, so that there is one way back to the map, not two.

**NICE:** the paper's corner drags the sheet up with it.

**Reused:** `LootSheet`, `RaidUpgradeSticker`, its strike, `MotionSkip`.

## 7. Open rule questions
- May one say no? The frames have SKIP. Default: yes, without a question back.
- After NO ROOM, how does one change one's mind? Default: press the lifted one again (built).
- With two picks: does what fell off come back in the second offer? Default: as the rules deal it.

## 8. Checks for a stranger
1. From NEXT to a choice: under half a second.
2. With no room they peel one off without being told how.
3. They can say afterwards where the new one is.
4. Presses with room: one. Without: two.

## 9. Test entry
`raid_spoils.json`, open at 5, then 6 to 8 (a rank up, and two that need room). With room: `raid_burned.json` 7 to 8. Mock: `raid_panels_mock.tscn`. Two picks: needs an export (HARD, clean).
