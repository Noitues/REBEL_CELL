# H6: THE CASE FILE, won 3.45 s, lost 2.4 s
Sheet: `H6_case_file.jpg` (frames of the film). **As built, 2026-12-30:** over the one `World`; the lit Core stands free between the sheets.

## 1. Idea
**Lost:** they close the file on us. It comes down on our dark city, flat and heavy, in order.
**Won:** there is nobody left to file anything. The Core empties its papers over our lights, and one sheet that lands before us is the report about us: torn, unsigned. Their red AT LARGE is the only word on it; ours, OURS, lies on the city.
Same facts in both. Who holds the paper is the difference.

## 2. From and to
- **From, won:** H3's end picture, THEIR FILE pressed. **From, lost:** the last frame of the lock (H4), or of WE STOP (H5).
- **To:** the file, MAIN MENU and NEW CAMPAIGN can be pressed. H7 takes over there.
- **Carries across:** the city from the far pose. It stays in sight round the paper, so the end is never only a page.

## 3. Today
Filmed, both. One folder on a brown desk with cover, stamp and notes, 0.9 s to open. Good for lost. Won is the same tidy folder with a small CORP DOWN poster and AT LARGE for CASE CLOSED: at 320 px the two can hardly be told apart. The top bar of a finished campaign still stands over it.

## 4. Shots
**WON**
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.60 | Verb, word and row go down; white specks burst from both strands of the Core | still, H3's end | Core | city as it is | paper, small | none | city |
| 2 | 0.60-1.60 | They drift over the whole city and past us, larger and larger | still | with the nearest | white over neon | about 300 sheets, flat facets, two tones | none | Core |
| 3 | 1.60-2.10 | One turns twice and lands before our eyes, 7 degrees off. No folder; a corner is torn off, and with it the signature | knock 3 px | the sheet | paper the lightest | the rest thins out | none | city 85 % |
| 4 | 2.25-2.60 | OURS slaps on: **our** sticker on **our** city, on no paper | knock 4 px | word | word | none | yellow sticker | all |
| 5 | 2.95-3.45 | Crew and story land beside it, then the two buttons | still | sheets, buttons | none | last sheets fall on, thinly | buttons | sheet |

**LOST**
| # | Time | What happens | Camera | Eye | Light | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 6 | 0.00-0.40 | The lock's glass goes out. Our ground is black, the Core burns | far pose | Core | darkest but for red | none | none | all |
| 7 | 0.40-0.90 | The closed folder comes down **from above** and lands | one knock 6 px | folder | paper lightest | flat dust line | none | city |
| 8 | 0.90-1.60 | Cover opens (today's move) | still | cover to report | none | none | none | city |
| 9 | 1.70-2.40 | CASE CLOSED, red, theirs; notes; buttons | knock 3 px | stamp | none | none | stamp, notes | all |

**WE STOP (H5):** the same, but the folder comes from below, as H5 has it: we put it there ourselves.
Directions: from above = they put it on us; drifting = nobody's; from below = we lay it down.

## 5. Repeats and skips
Once per campaign. A press ends it with the file open and does nothing else; buttons take presses 0.3 s after they stand. Reduce motion, headless: open file. Reading and scrolling as today.
**Panels:** none here but PAUSE: the campaign is over, the file holds its facts.

## 6. Build list
**EFFECTS**
- MUST 1. Falling sheets: one mesh of facets, many instances, two tones, no blur.

**UI AND MARKS**
- MUST 2. `AuditDossier` as loose sheets when won: same facts (`DossierFacts`), no folder, torn corner, our sticker instead of their stamp; the auditor's notes stay out. Poster and top bar go.
- MUST 3. The far city behind the file instead of the desk, in both.

**CAMERA AND TIMING**
- MUST 4. The folder comes from above or below **over** the living city; one knock. It hides no load.

**DATA**
- MUST 5. Prints come from the new city, no longer from `EndShot`.

NICE: the same sheets lie in the street of the title after a win.

## 7. Open rule questions
1. *Decided with "doors":* won, the sheets slide off downwards and our sticker with them; **no light changes in H7**, the helix has been ours since H3. Then the camera flies from the far pose to the title's in about 1.2 s. For it: `HqCaseFile` is one Control with nothing but sheets, sticker and buttons; the city is another node under it, and at rest it stands exactly on `HqPose.far()`. Lost: H7 as approved.
2. AT LARGE in the field STATUS when won? *Default: stays, it is their word for us.*
3. The Cell's CASE CLOSED: do we want our word to be theirs? *Default was: yes, that is the joke. Since 31 Dec no: two blind critics read it as a contradiction to AT LARGE; our word is OURS.*

4. **Stand-in numbers in the films** (the lab's facts, not the rules'): Heat reached, HOME SERVER 0 / 50, runs, raids, the crew's ranks. The real ones come with `DossierFacts` when the edge is joined.

## 8. Checks for a stranger
1. Two pictures at 320 px in grey: which campaign was won?
2. Won at 1.4 s: where does the paper come from?
3. Won, at rest: who says OURS, and of what? Lost: who says CASE CLOSED?
4. Are the numbers the same as today's?

## 9. Test entry
`--edge=H6_won`, `--edge=H6_lost`, `--edge=H6_stop`.
