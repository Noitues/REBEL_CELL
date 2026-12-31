# A6: TITLE TO PRACTICE AND BACK, one take, 1.9 s in, 1.5 s home
Sheet: `A6_tutorial.jpg`. **The ring on it is a PLACEHOLDER** (12 wedges in plain colours, six and six; most real fights start with 4 of ours and 8 of theirs); its look comes from group "fight".

## 1. Idea
Practice is at home. A real run goes into THEIR ground; this flight goes to our own pink light, in by our own window. The player knows that nothing here counts, and at the end that the next one does.

## 2. From and to
- **From:** title, SIMULATE focused: the real city seen low.
- **To (in):** a room in our house, the ring in it, first card can be taken. **To (home):** title, focus on OVERTHROW.
- **Carries across:** the city and our house, never out of sight; the SIMULATE sticker as a tag, top left, where a real run has its Heat.

## 3. Today
Filmed (`firstnight_today.tscn -- --edge=A6`, 6 fps):
- In: title on an empty brown ground, one plain grey frame, a fight; its place appears later. A box of text (1/12) covers the middle.
- Back: grey frame, brown frame, title; focus on SIMULATE again.

## 4. Shots
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.15 | Sticker comes off its row, flies top left; menu slides out | starts slowly | the sticker, then the pink light | city as it was | none | tag lands 0.35 | city |
| 2 | 0.15-0.90 | We fly over the roofs to our house | `fall`, one curve | pink light, held near the middle | streets brighter as they come near | none | none | tag |
| 3 | 0.90-1.35 | One window of the house is lit pink | slower, turns to face it | the window | pink on the wall | none | none | tag |
| 4 | 1.35-1.70 | In through the window; the room stood behind the glass all the while | `land` | through the frame | cold outside, warm inside | the frame passes the edges | none | all |
| 5 | 1.70-1.90 | The ring unfolds, cards are dealt. In the far window: same city, same helix | still | the ring | room darker, ring brightest | none | first pencil | window |
| 6 | the player's time | The fight, one fact at a time (below) | still | where the pencil points | as in every fight | none | one line at a time | room |
| 7 | 0.00-1.10 | Won or lost: the ring is put away; back out by the window and up | the way in, backwards | window, then the house growing small | as 4 to 2 | none | none | tag |
| 8 | 1.10-1.50 | The tag lands on its row, menu in, focus slides to OVERTHROW | settles | sticker, one row down | OVERTHROW brightest | none | focus | city |

**If the room is not ready** in 3, the camera is slower on the way to the window; it never waits before a wall.

## What a first fight has to teach
From the rules of the four-wedge fight; one fact a time, at the thing itself, eight words at most, gone as soon as it is done. Words: proposals.

| Turn | Fact | Words |
|---|---|---|
| 1 | the ring is the fight: all 12 ours = won | TAKE ALL TWELVE |
| 1 | ATTACK reaches the next enemy on both sides | HITS BOTH NEIGHBORS |
| 1 | a card is laid on a wedge; the result is shown before | PUT IT ON ONE OF OURS |
| 1 | SEND IT: all wedges act, then the ring turns | SEND IT |
| 2 | a wedge at 0 changes sides | NOW IT IS OURS |
| 2 | a needle: acts twice | TWICE |
| 3 | theirs under a needle: THREAT | THIS ONE HITS TWICE |
| 3 | DEFEND and HEAL help neighbours of ours | BLOCK FOR BOTH |
| 3 | a wedge lost costs 2 health | THAT COST US |
| 4 | their one rule, in its own sentence | (the enemy's own) |

**Not in the first fight:** STATUS and its names, crew help (JAM, charge), enrage, implants, talents, a card that waits.
It needs a fixed fight in which these things happen in this order: a fixture, not a new rule.

## 5. Repeats and skips
Once or twice per player. A press ends the move: room or title at once. Skip tutorial: 7 from wherever it is. Reduce motion: the end pose at once.
**Panels:** PAUSE and CREW at their place; no HQ tab. Pressed in 1 to 4: the camera stands still, goes on after it. In 7 and 8 PAUSE does nothing.

## 6. Build list
- **CAMERA** MUST 1: path title, house, window, room, and back, in the world of group "world".
- **WORLD** MUST 2: a room in our house behind a real window, with the city outside.
- **UI** MUST 3: SIMULATE as a tag; focus on OVERTHROW after it.
- **DATA** MUST 4: practice flag (no save, no Heat, no loss). MUST 5: the fixed first fight.

## 7. Open rule questions
1. **Practice in our own house instead of a street of theirs?** *Default: yes. If it is to be a run of several rooms: floors of our house.*
2. One fight, or a short run? A run needs a rules change. *Default: one fight.*
3. Losing: *default: same way home, no word of blame.*
4. A campaign is running: focus on BREACH then. *Default: yes.*

## 8. Checks for a stranger
1. "Where are you?" In our house. "Does it count?" No; they point at the tag.
2. "Where was the cut?" There is none.
3. After the fight: "how do you win?" All twelve.
4. Back on the title: "what next?" OVERTHROW.

## 9. Test entry
`--edge=A6_in`, `--edge=A6_home` (stage 2). Now: the stills of the sheet came from a tool that is gone (its city was the old lab's; git history, `2473db5a`).

## 10. As built (stage 2). Where it differs, this counts
Film: branch `claude/helper-firstnight-films`, `films/A6.mp4`. Lab: `practice_lab.tscn -- --edge=A6|A6_in|A6_home`. Code: `practice_flight.gd`, `our_house.gd` in `scripts/ui/city_view/`, numbers `content/config/practice_look.tres`.
- **It runs on the World** (WORLD.md); the house stands on an empty lot of the real street plan.
- **The way:** from TITLE straight between the houses down the free line to our window, the look turning to it first; only before the house it swings round (about 20 degrees) to look in square. No house stands in that way and none hides the window: a test holds that.
- **The room** has the size and the camera of a fight as group "fight" boards it (ring 1.75 m, eye 8.4 m before the wall), so the real ring fits without a change. In the far window, left of the ring: their HQ.
- **The ring** folds out from its hub wedge by wedge and is folded away before we leave. In a real fight it is the lock on their door; here it hangs on our own wall, so nothing opens when it is won.
- **The tag** SIMULATE hangs at px (400, 32), beside the enemy's name, not in the corner: the name has that place.
- **The fight in the film is the stand-in** (a recorded turn, six and six, and a painted "all twelve"). MUST 4 and MUST 5 wait for the real fight; the lessons' words are in the code (`LESSONS`), `lesson(key, at)` writes one.
- Joined behind a switch (`on` in `practice_look.tres`, off): SIMULATE flies home, then opens the tutorial; the title after it flies back. Focus on OVERTHROW (BREACH when a campaign runs) is the start page's to set on `home`.

## 11. In the game (slice 5). Where it differs, this counts
Film: `films/practice.mp4`. Lab: `b_first_lab.tscn -- practice|leave`.
- It is a line in MORE ("Practice", P), not a verb: SIMULATE is off the title (A-217). The tag says PRACTICE.
- The fight is the rules' guided fight with its own words. MUST 4 (nothing counts) holds because there is no campaign session at all.
- There is no focus on the title any more (A-219), so none is set on OVERTHROW; the two verbs are slapped on again instead.
