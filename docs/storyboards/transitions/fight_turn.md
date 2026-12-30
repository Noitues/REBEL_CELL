# A turn: order and time
Drawn: `fight_turn.jpg` (PLACEHOLDER look, a real recorded turn). Film: `films/fight_turn_standin.mp4` on `claude/helper-fight-films`. A proposal, to hold beside the built screen's own playing.

## 1. Idea
I have promised myself something with my cards; SEND IT keeps the promise in front of my eyes, wedge by wedge. At the end I know which wedge did it and what they did back.

## 2. From and to
- **From:** rest, hand full, the plan written on the wedges. **To:** the same picture one turn on: new hand, new plan, needles on other wedges.
- **Carries across:** the wedges. Each keeps its place on the wheel and only turns with it.

## 3. Today
The built screen (last row of the sheet) dims all but the acting group and stamps TAKEN. No film of it here yet, so its times are not measured. The recorded rules: 10 to 18 actions a turn; **all of ours, then all of theirs; in each side HEAL, DEFEND, STATUS, ATTACK; the same kind clockwise from the top needle**; then virus, then the enemy's own rule, then the wheel turns.

## 4. Shots
The player's own time (no length, every answer in 0.08 s):
| # | What happens | The eye |
|---|---|---|
| 1 | Rest: old health struck, new beside it, TAKE or LOSE on what falls | their THREATS, then our hand |
| 2 | Card taken: the others dim. Over a wedge it can go on: outline, its reach, all numbers new. Over one it cannot: nothing, and the card stays grey | the wedge |
| 3 | Laid on, 0.16: shrinks into the wedge, a tag stays at the rim | the changed numbers |
| 3b | A card that acts at once (SPIKE): its hit plays now, 0.16, a fall included | the wedge hit |

SEND IT (seconds from the press; sheet: 3.44 in all):
| Beat | Length | What happens | Quiet |
|---|---|---|---|
| Press | 0.20 | stamp; hand drops; plan goes; ring dims by a third | all |
| Changes nothing (jammed, no status) | 0.05 | a blink, no line | |
| Help, status | 0.12 | the wedge lights and steps out 4 px; line runs in 0.08; the number jumps | the rest dim |
| Hit | 0.16 | the same, red, whole line with a head | |
| The same wedge again | 0.10 | only the numbers jump again | |
| A wedge falls | +0.30 | 0 is seen; the new colour runs from the hub to the rim; TAKEN or LOST; the score steps in the hub | next one waits |
| It costs us health | +0.25 | the heart is struck in the same beat | |
| From ours to theirs | +0.16 | a breath | |
| Virus, enemy's rule | as help or hit | all of one kind together | |
| Look | 0.22 | everything lit again | |
| Wheel | 0.36 | wedges pass under the needles, writing upright | needles |
| Needles bite | 0.26 | all three at once, one knock: THREAT red, ours x2. The hand deals into it | |

**Cap:** the actions never take more than 2.4 s; a fuller turn shrinks all beats by one share. Counted on all 19 recorded turns: actions 1.5 to 2.4 s, press to next press 1.9 to 3.4 s.
**Still seen who did what:** a line and a jumped number fade over 0.4 s, across the next two or three beats. A tail, not a heap.
**Camera:** still. No knock except at a fall (3 px) and at the needles (4 px).

## 5. Repeats and skips
4 to 15 times a fight. This is over the 1.5 s of the format: it is the game's result, not a passage. A press during it shows the end at once (health, sides, wheel turned, hand there) and does nothing else. FAST: all beats halved. From "needles bite" on a press plays. **A panel opened in the middle:** it stands on the frame of the press and goes on from it. Reduce motion: no steps, no runs, numbers change in order.

## 6. Build list
- MUST timing: the beat table as motion config, one clock, order from the events.
- MUST effects: line that runs, then fades; colour from the hub to the rim.
- MUST marks: struck number and new one, exact.
- MUST input: skip to the end; a press never lost from "needles bite" on.
- NICE: dim by kind (all HEAL lit a step more than the rest).
- Reused: the built screen's dim, burst, TAKEN.

## 7. Open rule questions
1. Several cards on one wedge: the numbers after each card. Default: a new preview after every card (the recordings hold only "before" and "after all").
2. A wedge taken and taken back in one turn: default both falls play in full, health is struck at the second.

## 8. Checks
1. Shown once: which wedge took the two? (the sprayed attacker left of the top)
2. Any frame of the playing: exactly one wedge is lit with its line at full strength.
3. The numbers after it are the numbers of the plan.
4. No turn of the five recordings is longer than 3.5 s.
5. Which wedges are doubled next turn? Answered without pointing.

## 9. Test entry
`tools/fight_lab/fight_stand.tscn -- --film` (`RECORD`, `RECORD_TURN` choose the turn).
