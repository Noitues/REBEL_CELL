# G1: A LEVEL IS GIVEN, 0.1 s + 0.3 + 0.7 s
Sheet: `G1_level.jpg`. The page itself belongs to "panels" (CREW). Here: the moment, the way there, the way back.

## 1. Idea
They held out, and it made them better. The level waits on their photo until the player has time, and choosing is done looking them in the face.

## 2. From and to
- **From:** E2, news 2: two chevrons on the winner's photo at the site.
- **To:** the same city, untouched; the chevrons are now the new level's number, which fades out of notice after 1.5 s (it is on hover and in CREW).
- **Carries across:** the photo: map, page, map.

## 3. Today
Godot: a changed word in the crew list. Browser: a page of its own, before the player has seen what was won. From code and flow map, not filmed.

## 4. Shots
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | in E2, 0.10 | Chevrons slap onto the photo's corner | still, all through | photo | the sign is lime on black, white rim | none | chevrons | all |
| 2 | waits | Once every 6 s of a resting pointer the chevrons hop 3 px. Never while anything else moves | still | free | none | none | none | all |
| 3 | hover | Photo lifts, sign grows, one word: CHOOSE | still | photo | photo +10 % | none | word | city |
| 4 | 0.00-0.25 | Click (or C): the photo flies from the map to its place on the CREW page, 0.52 to full size; city steps back as in PA | still | with the photo, to the left | city to 18 % | none | none | tabs |
| 5 | 0.15-0.30 | Its open talent slot is a dashed frame with the chevrons; the choices lie where the deck lies | page | face, then choices | choices brightest | none | dashed slot | deck gone |
| 6 | as long as wanted | Hover lifts one; its words are large | page | choice | none | none | none | all |
| 7 | 0.00-0.20 | Click: it flies into the slot and sticks; the others drop | page | choice to slot | slot flashes once | none | talent sticker | face |
| 8 | 0.20-0.35 | LEVEL 1 becomes LEVEL 2 under the face, one hard tick | page | up to the name | none | none | number | all |
| 9 | 0.35-0.70 | Page lifts; the photo flies home to its site and sticks | page, then city | photo, back to the map | city back in two steps | none | number on the corner | all |

**Several wait:** after 8 the next photo slides in, no trip to the map.

## 5. Repeats and skips
About 18 times a campaign. A press in 4, 7, 8 or 9 ends the flight and counts. **Never forced:** JACK IN works with a level open; nobody is asked. Before a raid it may help, so the sign stays on the photo in F7 and at the posts. Esc or right click on the page: home without choosing, chevrons stay. Reduce motion: page, choice, number, no flights.
**Opened with C from anywhere else** (street, fight): the slot is shown, dashed, and cannot be filled: "only looking".

## 6. Build list
**UI AND MARKS**
- MUST 1. The sign "a choice waits": one class, used at photos, at our HQ and on the CREW and HQ tabs as a small dot.
- MUST 2. In the city, a click on a photo with the sign opens CREW at that person; without it the second click does (B2).

**ACTING**
- MUST 3. Photo from map to page and back (`person`), the panel layer above it.

**DATA**
- MUST 4. Choices come from the rules with the level, are saved, and are the same after closing and reopening.
- MUST 5. "panels": an open slot and a row of choices on the page, only when the city says it may be filled.

**The upgrade that waits at our HQ** works the same way with the HQ page: click on the house, the choices, it sticks to the row of upgrades. A `/root` sticker too. Unlike a level it cannot wait for ever: who goes on to the raid or sends somebody without choosing gets this choice first, once, then what they asked for.

## 7. Open rule questions
1. How many talents are offered, and can one be refused? *Default: what the browser's rules return; no refusing, but it may wait for ever.*
2. A level that waits when its owner is lost in a raid? *Default: lost with them.*
3. May a level be chosen during "raid at hand"? *Default: yes, until the raid is started.*

## 8. Checks for a stranger
1. City at rest: "is there something for you to do besides the next run?" They point at the photo.
2. Stopped at 0.12 s of 4: where does the photo come from, and where does it go?
3. After 9: who got better, and where are they now?

## 9. Test entry
Now: `answer_stills.tscn -- --shots=g1_waits,g1_hover,g1_done`. Stage 2: `--edge=G1`, `--edge=G1_two`.
