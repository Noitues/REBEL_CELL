# FLASHOVER: director's storyboard
Drawn: `panels.png`. "Today" = `r27/films/turn.avi`. Metres = picture width.

## 1. The idea
A scout runs into our trap, is glued to the road, and sees the thing down the street that will burn it. The foam is the hold **and the fuse**: fire runs along it to the scout, then on to everyone behind.

**What is wrong today, as a sequence**
- **No victim before the blow.** The camera leaves (3.6 s) only when the scout has arrived; at 4.0-4.2 the sticker stands in front of it.
- **The longest hold shows nothing new.** Foam is full at 4.6 and barely changes until 7.0.
- **Cause, run and result overlap.** Ignition 7.58, pips orange 7.58, name 7.83, fire at the scout 7.92.
- **The peak is the shortest thing.** Fire stands high about 8.1-8.5, then falls to scraps and sits until 10.2.
- **Half the payoff is off screen.** The combo holds FOUR (scout and three troopers one corner back, frame 13 of `raid_turn.json`). We see one.
- **The end has no full stop.** Map from 10.7; nothing says "your move".

## 2. Shots (12.2 s; today 13.3)
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-2.3 | STEP; four steps, 0.5 s each | Map, 4400 m, still | Red triangle, moving at the two stickers | Raid and traps brightest | none | STEP drops to 35 % (still skips) | The rest |
| 2 | 2.3-3.1 | Fifth step: scout runs in from lower right | 4400 to 230 m in 0.75 s, ease in-out; starts WITH the step, lands before the scout | Triangle becomes the model on one path | Lamp pool on the crossing | none | Blueprint fades out by 3.0; sticker lies flat on the road | Shops, traffic |
| 3 | 3.1-3.4 | Foot on the sticker. One breath | 230 m, dead still | Scout, sticker under it | Scout lightest thing on dark road | Sticker glints once | Ring gone | All but rain |
| 4 | 3.4-3.9 | Foam bursts up, then out, closes on the legs | Knock 9 px, no zoom | Scout; foam flies outward from it | 2 frames of white, then cyan; foam darkens outward | Crown, ring, flung lumps | Sticker peels; blue pips at 3.75 | Name, loops |
| 5 | 3.9-5.0 | It pulls twice, second weaker; turn tick at 4.5 | Drift 230 to 205 m, linear | Legs, then pips | City -45 %; foam by the scout mid grey | Foam stretches once, sets | Pips 3 to 2 | Foam, still after 4.4 |
| 6 | 5.0-5.7 | Head turns up the street | 205 to 340 m, 0.55 s, starts 0.15 s after the head; then hold 0.15 | Head, up the foam, fire sticker | Sticker brightest, foam a pale road to it | none | Fire sticker, flat on the road | Scout stops pulling |
| 7 | 5.7-6.1 | Car goes up | 340 m, still; knock 5 px | Upper right | Only the car is bright; city -50 % | White 2 frames, flame twice the car's length, smoke starts | Sticker peels | Foam, scout, name |
| 8 | 6.1-6.9 | Fire runs 121 m down the foam, slow then fast | 340 to 250 m, follows the front, 0.8 s, ease in | The front, back to the scout | Front white-yellow; orange grows on the scout | Fuse front, sparks, foam ahead glows 20 m | Pips still blue | Side streets unburnt |
| 9 | 6.9-7.2 | Contact: scout thrown; foam round it lights at once | 250 to 230 m snap, stop 0.08 s, knock 9 px | Scout, white silhouette | Brightest instant, 2 frames | Burst, wall of flame BEHIND, low flame before | Pips orange at contact, not before | No name yet |
| 10 | 7.2-8.3 | It lands and stands in the fire | 230 to 222 m creep | Name (7.2), down to the loop (7.45-7.8), to the scout | Dark gap round the scout, flames high round it | Flames at full height | FLASHOVER; one loop | Car, smoke |
| 11 | 8.3-9.9 | Fire reaches three troopers at 9.0; they are held | 222 to 480 m in 0.9 s, ease in-out; still from 9.2 | With the fire down the avenue | Fire a lit road; flames 100 to 60 % | Second front | Second loop at 9.1, no second name; all peel and wipe 9.6 | Shops |
| 12 | 9.9-12.2 | Out; two ticks (10.9, 11.5); fire dies, holds end, wreck stays | 480 to 4400 m, 0.7 s | Fire shape, the four units, then STEP | Fire, then symbols | Fire burns down, thin smoke | Blueprint back; STEP slaps on at 12.0 | The rest |

Rhythm: walk, breath, BANG, hold, look, bang, RUN, BANG, hold, reveal, rest. Direction: raid right to left; fire comes against it.

## 3. What to build
**CAMERA AND TIMING**
- **MUST 1. One cue list.** Times now live in `raid_turn_mock.gd` waits (0.62, 1.4, 1.1, 0.45) plus look data; they would not reach the game. Put the cues in look data, run by the view, keyed to fact (sprung, contact, group reached).
- **MUST 2. Camera keys inside the close look.** Start the push when the NEXT frame springs a trap (as `_more_to_see` looks ahead); then the keys above. At 480 m models still show (`near_wide` 640-430), but `close_most` 222 must be passed. The car may leave the top; the troopers may not leave the bottom or stand under STEP.
- NICE: repeats in one raid use 0.7 of holds 5, 10 and 11.

**EFFECTS**
- **MUST 3. The front as a curve, not 420 m/s.** From the car: 0 to 121 m in 0.8 s (start 60, end about 250 m/s); 121 to 180 m in 0.15 s; 180 to 304 m (troopers) by 9.0. Flare lasts by seconds since the fire arrived, not by metres (`raid_flame` uses 300-520 m): full height 1.8 s, 60 % by 9.6.
- NICE: foam climbs to the scout's knees; today it stands in a wide dark crater. Hollow 0.6 of today's.
- NICE: fewer, larger flames behind the scout; none above knee height before it.

**LIGHT AND WORLD**
- **MUST 4. A value plan per beat.** `hush` 0.32 to 0.45 (foam) and 0.5 (car to contact), held through the event (today 1.7 s), back over 0.6 s in beat 11. Windows keep their hue. Scout always the strongest light-dark edge within 40 m; ground at its feet dark, never orange. Fire light on scout and walls follows the front.

**UNIT ACTING**
- NICE, first of all: scout run-in, stop, two pulls (0.35 s, 0.25 s), head turn 0.3 s, flinch from 6.6, thrown and landed in 0.38 s, then one slow shift. No constant tremble.

**MARKS**
- **MUST 5. Marks follow facts.** In the close look a trap's sticker lies flat, scout over it. Pips change when foam or fire touches THAT unit. Name at contact + 0.3 s, up 2.4 s (`word_seconds` 1.4). Loop after the name, one per group, second when its fire arrives.

## 4. Checks for a stranger
1. Stopped at 3.3 s: can they point at who is about to be caught, and by what?
2. Stopped at 6.5 s: can they say where the fire goes next, and is the scout still unburnt?
3. After one viewing: "the foam caught it, the fire ran along the foam".
4. "How many are held?" Four.
5. In small grey stills at 3.3, 4.8, 7.6 and 9.4 s the caught units are found within a second; at 12.2 s they reach for STEP unprompted.

**To verify first:** troopers clear of houses and the highway at 480 m; group spread at that zoom. If blocked, centre the reveal further down the avenue; do not drop it.
