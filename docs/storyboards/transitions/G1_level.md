# G1: A LEVEL IS GIVEN, 0.1 s + 0.35 + 1.1 + 0.35 s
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
| 3 | hover | Sign grows, one word: CHOOSE. The place's own words stay away | still | photo | none | none | word | city |
| 4 | 0.00-0.35 | Click: the photo flies from the map to its place on the CREW page and grows (0.52 of a card to 196 x 232); the map's own is gone so long | still | with the photo, to the left | city to 18 % | none | none | tabs |
| 5 | 0.20-0.40 | The next third of the talent wheel is dashed, with the chevrons; the three offers are dealt, top first | page | face, then offers | offers brightest | none | open third | deck gone |
| 6 | as long as wanted | Hover peels a corner; its words are large | page | offer | none | none | none | all |
| 7 | 0.00-0.16 | Click: the sticker comes off its note and flies over both pages into the wheel | page | with the sticker | the two others dim | none | none | face |
| 8 | 0.16-0.21 | SLAP: page knocks 4 px, the large place lights up, all notes fall (0.16) | knock | the place | place is paper white | none | large talent | rest |
| 9 | 0.32, 0.41 | Its two small ones: tack, tack, each lights its arc for 0.05 | page | round the wheel | arc white | none | small talents | rest |
| 10 | 0.58 | LEVEL 2 lights up and is LEVEL 3; the deck is back | page | up to the name | word white | none | number | all |
| 11 | 1.08-1.43 | Page goes, the photo flies home to its site; the number stands where the sign stood for 1.5 s | page, then city | photo, back to the map | city back in two steps | none | number on the corner | all |

**Several wait:** after 10 the next photo slides in from THE OTHERS and its offers are dealt, no trip to the map.

## 5. Repeats and skips
About 18 times a campaign. A press in 4 or 7 to 11 ends what moves and counts; it never takes the next offer. **Never forced:** JACK IN works with a level open; nobody is asked. Before a raid it may help, so the sign stays on the photo in F7 and at the posts. Esc or right click on the page: home without choosing, chevrons stay. Reduce motion: page, choice, number, no flights.
**Opened with C from anywhere else** (street, fight): the slot is shown, dashed, and cannot be filled: "only looking".

## 6. Build list
**UI AND MARKS**
- DONE 1. The sign "a choice waits" is `ChoiceMark` of "panels": photos, our HQ, slots, tabs.
- DONE 2 (lab, `AnswerView`). In the city, a click on a photo with the sign opens CREW at that person; without it the second click does (B2).

**ACTING**
- DONE 3 (lab). Photo from map to page and back, and the slap: `LevelChoice`, numbers in `LevelChoiceLook`. What it shares with G2 is `WaitingChoice`.

**DATA**
- Right after a choice, `PanelFacts.choice` is not empty but `{"of": &""}`: the page then does not write "only looking" into the moment.
- MUST 4. Choices come from the rules with the level, are saved, and are the same after closing and reopening.
- MUST 5. "panels": an open slot and a row of choices on the page, only when the city says it may be filled.

**The upgrade and the `/root` sticker that wait at our HQ:** see `G2_root_sticker.md`.

## 7. Open rule questions
1. How many talents are offered, and can one be refused? *Default: what the browser's rules return; no refusing, but it may wait for ever.*
2. A level that waits when its owner is lost in a raid? *Default: lost with them.*
3. May a level be chosen during "raid at hand"? *Default: yes, until the raid is started.*

## 8. Checks for a stranger
1. City at rest: "is there something for you to do besides the next run?" They point at the photo.
2. Stopped at 0.12 s of 4: where does the photo come from, and where does it go?
3. After 9: who got better, and where are they now?

## 9. Test entry
The sheet was drawn over stills of the first lab, which is gone. Now: `tools/transition_lab/level_lab.tscn -- --edge=G1`, `G1_two` (two people wait), `G1_later` (closed without choosing); `--stills=<seconds> --out=<dir>`. The page is panels' real one, with its stand-in facts; the crew's names and places are the city's.
