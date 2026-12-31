# SPOILS: WHAT STAYS
Panels: `spoils_keep.jpg`.

## 1. Idea
The best thing you did tonight becomes part of the city. The player recognises their own play, chooses which one to keep, and sees it stand there for every raid to come.

## 2. From and to
**From:** door shot under the report or the sticker sheet. **To:** leave_board, by itself. **Carries across:** the site's mark (red cross or yellow loop), from the house to its place on the map.

## 3. Today
Map; two or three lime stickers pulse at their places; pointing shows the work; a press builds it; then NEXT. KEEP NOTHING lower right.
- Nothing says **why** these: a pile of stones appears as an offer from nowhere.
- Two offers for one corner stand side by side and look like one thing.
- Another NEXT that decides nothing.

## 4. Shots
| # | Time (s) | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.75 | Back to the map | 160 (HQ 240) to 4400 m, ease in-out | The mark, shrinking on its place | City back to map light | none | Blueprint back, dim | Units are gone |
| 2 | 0.75-1.05 | The plays come back as the stickers they were: the trap, roadblock or container that did it, 0.15 s apart | Still | Last one to land | Stickers brightest | none | Slap | Map |
| 3 | 1.05-1.35 | Each turns over once and shows the work it leaves | Still | Same places | same | none | Flip 0.25 s; KEEP NOTHING slaps on | Map |
| 4 | pointing | Every street or corner it takes is ringed in yellow pencil, the work drawn there | Still | Along the rings | same | none | Name and sentence in the tip | Others 60 % |
| 5 | +0.0-0.4 | Pressed: sticker goes flat, dust, the thing stands there. The others peel off | Still, no push | The work | Dust, then the thing | One ring of dust per place | Pencil wiped | All |
| 6 | +0.4 | On by itself. If a second may be kept: the others stay, choose again | Still | Next, or none | same | none | KEEP NOTHING peels last | All |

What leaves what (rules): container, CAR FIRE to DEAD END; FALSE ORDERS to ONE WAY; JAM, FOAM to RUBBLE; BLACKOUT to GRIDLOCK; roadblock, gate, bridge to STEEL GATE.

## 5. Repeats and skips
After every raid but the last, when a play was good enough: about three times a campaign. 1.35 s until one can choose (beats 2 and 3 become one 0.3 s flip after the first campaign: 1.05 s), 0.4 s after. A press before 1.35 deals everything at once; it never chooses. KEEP NOTHING: all peel together, 0.3 s. Reduce motion: map, work stickers there; pressed, the work is there.

## 6. Build list
**MUST**
1. Data: `keep` gets `piece` (which trap or thing made the play). The rules have it; the export drops it.
2. UI: sticker of the piece, flip to the work.
3. Flow: on by itself after the last choice; no NEXT.
4. Marks: yellow pencil while pointing; two plays at one place stand 1.5 sticker widths apart.

**NICE:** pointing at a sticker shows its piece again.

**Reused:** `RaidBoardWorks.add`, `_kept`, slap and peel, dust.

## 7. Open rule questions
- In the browser the player may put the work on another lit street; here only the suggested place exists. Default: suggested place only; revisit after a playtest.
- The place may not be where the play happened (that ground can be lost). Default: the sticker lands where the work can stand; no line back to the old place.
- After a HARD raid burned clean two may be kept. Default: ask twice, same stickers.
- No play was good enough: nothing is offered. Default: straight to leave_board, no word about it.

## 8. Checks for a stranger
1. "Why these two?" "They are the traps I used."
2. "What happens if I take the left one?" They point at the streets.
3. "For how long?" For good.
4. Presses to keep one: one.

## 9. Test entry
`raid_stay.json`, open at 4, then 6, 7, 8 (GRIDLOCK, RUBBLE, one corner). `raid_spoils.json` 9 to 10 (three plays, ONE WAY). `piece` has to be put in by hand until exported. Two to keep: needs an export.
