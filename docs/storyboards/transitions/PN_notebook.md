# PN: HQ and CREW as the cell's notebook
Sheets: `PN_notebook.jpg` (five spreads), `PN_notebook_moves.jpg` (opens, turns, shuts). Drawn by `tools/transition_lab/make_notebook_board.py`; every piece of art in them is a stand-in. The look: `briefs/notebook.md`. What does not change: the stand-still, tabs, keys, contents, times and rules of PA, PB, PC and `group_panels.md`. PAUSE stays as it is.

## 1. Idea
Somebody throws the cell's composition notebook onto the stopped picture, and it falls open at the page you asked for. It is one object: HQ and CREW are pages of it, so you never leave it between the two.

## 2. The book
- It lies at x 76 to 1204, y 60 to 704, gutter at 640, in every mode. The three tabs hang above it and stay outside it. Around it the world at 0.7 dark.
- A panel's leaves (OURS, FOR THE RAID; US, LOST) are index stickers that stick out of its top edge, left.
- Titles: ballpoint on highlighter. Red pencil only for a warning. Corp things in it stay clean print, taped in by us: the corp's upgrades under the wheel.
- Sizes at 1280x720: hand 16 px and more, words on post-its 14 px and more, for what must be read; whole sentences stay on pointing.

## 3. The spreads
| Spread | Left | Right | First look |
|---|---|---|---|
| HQ, OURS | inside of the cover: the /root wheel on the marble, HQ health in its hub; below it the corp's upgrades | what we hold and what each place gives; Heat and the raid lines along the top | the wheel |
| HQ, FOR THE RAID | the same wheel | traps with their number and from whom, combos landed | the wheel, then the traps |
| HQ, a sticker waits | the wheel, free places glow | three stickers on post-its | the three |
| CREW, US | the person: photo, class, level, health; the talents wheel (LOOK B) | cards in hand, cards to come, implants, the others and their help | the photo, then the hand |
| CREW, a level is given | the person; the places of this level glow in the talents wheel | three offers | the three |
| CREW, in a raid | two people | two people, each under the name of their post | the four faces |
| CREW, LOST | names and photos | the chosen one's numbers | the photo |

**The talents wheel has exactly the places the rules have:** the middle is level 2 (the class's own card), the three large ones are levels 3, 4 and 5, and the two small ones outside each belong to the same level. So an offer fills a third of the wheel at once.

This also answers the note on CREW "dense and evenly loud": the person has a page alone, the hand is the largest thing on the other, the rest is small.

## 4. Shots
| # | time | what happens | light | sound |
|---|---|---|---|---|
| PA 1 | 0.00-0.08 | the shut book comes up from below right, 24 % larger and turned 16 degrees; it slides under the tabs | first dark step | none |
| PA 2 | 0.08-0.10 | it lands on the right half; 3 px knock, no bounce | second dark step, on the hit | one slap |
| PA 3 | 0.10-0.17 | the cover falls open to the left about the gutter; the right page is readable from the first frame of it | the turning page is darker the steeper it stands | paper |
| PA 4 | 0.17-0.22 | index stickers and the eye sign; still | none | none |
| PB 1 | 0.00-0.08 | H to C: the right page lifts and goes over to the left; under it the new right page | none | paper |
| PB 2 | 0.08-0.16 | it comes down as the new left page. C to H: the same, backwards | none | none |
| PC 1 | 0.00-0.06 | the left half falls shut | none | paper, short |
| PC 2 | 0.06-0.16 | the shut book is lifted off, down right | two steps up | none |
| PC 3 | 0.16 | the game goes on from the same frame | full | its own |

- Leaves of one panel: only the right page turns, 0.10 s. Another person in CREW: no page turns; the two photos change places as today (0.14 s).
- To and from PAUSE: the book is lifted off or thrown on, the picture stays dark.
- A press during a move ends it at once, as built. Reduce motion: the open book is there in the next frame.
- A turning page is one picture of the page squeezed towards the gutter: no 3D, and no live controls on it.

## 5. Build list
- MUST (look): `NotebookLook`, one file: marble, page, tape, post-it colours, title material, turning times. The designer's kit replaces its pieces.
- MUST (UI): `NotebookView` (book, leaves, turn) under `PanelLayer`; `HqPage` and `CrewPage` lay themselves on two pages.
- MUST (UI): `TalentWheel` as a stand-in with the places above, replaced by `talent_wheel_view`.
- MUST (data): the family of a talent (attack, defend, heal, status) for its colour. The facts file does not have it.
- NICE (effects): the corner of the page curls when a leaf name is pointed at.

## 6. Left out until the push
Time marks on cards, help strokes I and II, words for AMP, RANGE and GLITCH.

## 7. Open questions
1. HQ in a fight or raid shows the same spread: is the wheel on the inside of the cover right, or does the book lie shut with the wheel on the front and one loose page beside it?
2. The family colour of each talent: from the art session's table (visible in `plates/notebook_talent_wheel.jpg`), or by rule?

## 8. Checks
1. In the first tenth of a second, is it clearly one thrown book?
2. H, C, H as fast as possible: is the right spread there, whole?
3. Is every word that must be read readable at 1280x720 without pointing?
4. Is the first look the wheel in HQ and the person in CREW?
5. Does the frame after closing equal the frame before opening?

## 9. As built (30 December)
- The talents wheel follows the plate (LOOK B): the two small ones of a level are the thin arcs outside its large one, one of them turned by a third, so the arcs overlap. The places are the rules' places as in section 3.
- From US to LOST the whole leaf goes over to the left; in HQ the cover stays and only the right page goes.
- What their boss lost is a black bar. A level's offer shows its large talent with all its words and its two small ones; those are read under the pointer.
- Question 1: the inside of the cover, as drawn. Question 2: the plate's table; the others are proposed in `NotebookLook.family_proposed`.
- No sounds yet: the game has no paper sound.
