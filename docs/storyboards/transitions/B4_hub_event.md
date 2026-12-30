# B4: SOMEBODY AT OUR DOOR, 0.8 s in, 0.7 s out
Sheet: `B4_hub_event.jpg`.

## 1. Idea
Something has come to our house, and we look at it from our own city without leaving it. At the end the player has seen what their choice did, where it counts: on the Heat line, the house, a face.

## 2. From and to
- **From:** city view at REST, all news told (E2, or F6 after a raid). An event is due.
- **To:** REST, one thing changed, hand and lamps free.
- **Carries across:** the whole city; no cut. Our house never leaves the picture, a wire ties the page to it.

## 3. Today
Filmed (`firstnight_today.tscn -- --edge=B4`, 6 fps), event "Unmarked crate at the loading door":
- One grey frame, then a page on black. No city, though the crate stands at our door.
- The page's head says SOLACE BIOSYSTEMS; its camera shows their emblem, then nothing.
- A yellow pencil writes PLAY IT SAFE?? with an arrow to choice 3: that is advice, against the ruling.
- Back: the wireframe dive with CONNECTING TO HQ, though nobody had left; the city comes in pieces.

## 4. Shots
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | last news, 0.15 | The sign of a terminal event lands on our house. **It waits** | REST | the sign | house one step brighter | none | sign, the route's own | all |
| 2 | 0.00-0.45 | Press on sign or house: a lean, width 8800 to 3000 m, house ends at px (215, 400) | `travel` | the house | lamps and names out | none | sign opens | Heat line |
| 3 | 0.30-0.60 | A terminal page comes out of the door on a wire, to the right side | settling | out along the wire | page is the lightest area | none | page | city |
| 4 | 0.60-0.80 | Camera picture on, text, then the choices | still | picture, title, choices | city -25 % | one row after another | prices as today | all |
| 5 | the player's time | Reads, chooses | still | the choices | same | none | none | all |
| 6 | press +0.00-0.35 | CHOSEN stamp, other rows go, one line says what came of it | still | the stamp | same | none | stamp | city |
| 7 | +0.35-0.70 | Page back into the door; each gain or price flies to its own place while the camera goes to REST | `travel` | the flying sign | city up again | none | Heat hatched, bar on the house, name of a person | rest |
| 8 | +0.70-0.90 | What was hatched is filled; the sign is gone | REST | where it landed | lamps back | none | none | all |

If the line in 6 is longer than eight words, the page waits for a press.

**Where things fly:** Heat to its line, damage or repair to the bars under our house, money to its number, HP to the person's photo.
**Same family as C4:** picture, title, choices, prices, stamp. C4 is paper because it is theirs; this is terminal because it is our own camera. Head THE CELL (proposal) in place of the corporation; the picture is OUR door (a close still, tinted); no pencil.

## 5. Repeats and skips
Several times a campaign: after a won raid, and every so many runs. Always this length. A press in 2 to 4 shows the page at once; in 7 and 8 REST at once. Reduce motion: page and result by cross-fade, camera stays at REST.
**It does not block:** crew, market and sites can be used first. Sending somebody opens the event before the run starts, so that it cannot be missed.
**Panels:** the page starts at y 150, so PAUSE, HQ and CREW stay free and work. Opened in 5, they lie over the page, which stands unchanged when they close. In 2 to 4 and 7: the move ends at once, then the panel opens. HQ opened on a waiting event shows the same sign.
**Closed game:** the event is saved as due; loading shows shot 1.

## 6. Build list
**DATA**
- MUST 1. An event is "due" until opened; today `open_due_venue_event()` leaves the scene at once.
- MUST 2. The same event page usable inside the city scene, no scene change.

**CAMERA AND TIMING**
- MUST 3. Lean to our house and back (B1's lean, other place).

**UI AND MARKS**
- MUST 4. Page of 760 px with text no smaller than today's; the sheet's is today's page made smaller, so too small.
- MUST 5. Results fly to their places, as in E2.

## 7. Open rule questions
1. The browser rules have no hub events; today's two stay, at our HQ (orchestrator).
2. May it wait? *Default: yes, until somebody is sent. If it must come first: shot 2 starts by itself after the news.*
3. "Trace the sender" leads into a fight. No cut: from the lean the camera goes on into our house by its window, as in A6, and the fight stands in that room. *Default: that; today's change of scene until "world" is there.*
4. HP and "a stationed operative" are words of today's rules. *Default: shown as the rules return them.*

## 8. Checks for a stranger
1. During the page: "where is this?" At our house.
2. "Which answer does the game want?" They cannot say.
3. Afterwards: "what did it cost?" They point at the Heat line.
4. The city is in every frame.

## 9. Test entry
`--edge=B4_in`, `--edge=B4_paid` (stage 2). Now: the stills of the sheet came from a tool that is gone (its city was the old lab's; git history, `2473db5a`).
