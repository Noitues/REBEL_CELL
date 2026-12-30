# A6: TITLE TO THE TUTORIAL AND BACK, 1.3 s in, 1.2 s home
Sheet: `A6_tutorial.jpg`.

## 1. Idea
Practice is not going in. So the camera does not go down to our light: a street of 0 and 1 stands up in front of the city, and falls down again after the run. The player knows that nothing here counts, and at the end that the next one does.

## 2. From and to
- **From:** title, SIMULATE focused.
- **To (in):** the street at the start of a run, first rooms lit, can be pressed. **To (home):** title, focus on OVERTHROW.
- **Carries across:** the SIMULATE sticker. It is the tag of the whole run, top left, where a real run has its Heat.

## 3. Today
Filmed (`firstnight_today.tscn -- --edge=A6`, 6 fps):
- In: title on an empty brown ground, one plain grey frame, then a **single fight**; its place appears later. A box of text (1/12) covers the middle.
- Back: grey frame, brown frame, title; the focus is on SIMULATE again.
- The row promises "a practice run in a simulated net". There is no run.

## 4. Shots
**In**

| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.10 | Sticker pressed flat, comes off its row | title pose, still | the sticker | unchanged | none | as A2 | rest |
| 2 | 0.10-0.35 | It flies top left and shrinks; menu out | still | follows it | city sinks to 45 % (`STILL`) | none | tag lands 0.33 | city |
| 3 | load | Held still. After 1.2 s `> opening the file`, as A2 | still | the tag | still picture | none | none | all |
| 4 | 0.35-1.10 | The street stands up in cells of 0 and 1, from the middle outwards; each turns into picture | still | the middle | street comes up over the still | bits: something loads | none | tag |
| 5 | 1.10-1.30 | First rooms light up | street, start pose | the rooms | lamps on | none | route, as in a run | tag |

**The run** uses C1, C6, D1 to D4 as they are. Differences: no Heat line, no padlock, and the photo is never lost, for nobody dies in a simulation. The end picture's verb reads BACK (proposal) in place of TO THE CITY.

**Home**

| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 6 | 0.00-0.15 | Verb, word and photo go; the tag peels | still | the tag | street as it was | none | none | street |
| 7 | 0.15-0.85 | The street falls down as 0 and 1. The title city stood behind it | still, title pose | the tag on its way to its row | dark street to dark city | bits: something ends | none | city |
| 8 | 0.85-1.20 | SIMULATE lands on its row, menu in, focus slides to OVERTHROW | still | sticker, one row down | OVERTHROW brightest | none | focus | city |

If the title is not ready, 7 stops when the last bits have gone: the dark still with the tag in it.

## 5. Repeats and skips
Once or twice per player, so nothing here is long. A press in 4 or 5 is taken as a press on the street; in 7 or 8 the title is there at once. **Left early** (PAUSE, to title): the same way home from wherever it was. Reduce motion: cross-fade 0.2 s; tag and focus as described.
**Panels:** PAUSE and CREW as in every run, at their place; no HQ tab, nothing is ours here. Pressed in 2 to 4: remembered, opens on the first frame of 5. In 7 and 8: ignored, the title has none.

## 6. Build list
**EFFECTS**
- MUST 1. One front of 0 and 1 between two still pictures, both directions (`COLLAPSE`'s bits, other order).

**UI AND MARKS**
- MUST 2. SIMULATE as a carry that stays as a tag over all scenes of the run.
- MUST 3. Focus on OVERTHROW after the way home.

**DATA**
- MUST 4. A run with a flag "practice": fixed seed, no save, no Heat, no loss, end leads to the title.

**CAMERA:** none. Exists: `STILL` cover, A2's sticker flight, all edges inside the run.

## 7. Open rule questions
1. A short run, nothing kept (orchestrator). Today's rules know only one fight, so **a run needs a rules change**. *Until then the two edges stand round today's fight; what it teaches is not touched.*
2. The box with 12 pages of text over the fight. *Not changed; whoever owns it should know that it hides the place of every blow.*
3. Does losing in practice end it? *Default: yes, same way home, no word of blame.*
4. A campaign is already running: is the focus on BREACH then? *Default: yes.*

## 8. Checks for a stranger
1. At any moment inside: "does this count?" No, and they point at the tag.
2. "Did you go down into the city?" No.
3. Back on the title: "what next?" OVERTHROW.
4. No frame is plain grey or empty.

## 9. Test entry
`--edge=A6_in`, `--edge=A6_home` (stage 2). Now: `firstnight_today.tscn -- --edge=A6`; the sheet's pictures are montages (`make_firstnight_sheets.py`).
