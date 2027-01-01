# WIPEOUT: storyboard
Drawn: `wipeout.jpg`. t = 0 is the player's press.

## 1. Idea
The bike's moment: the fastest thing they have, stopped by its own speed. The player feels glee. Understood: **foam under a bike does not hold it, it throws it.**

## 2. From and to
- **Before:** map; a bike stands within reach of our ready FOAM.
- **After:** map; the bike's symbol is gone, foam lies on the corner, others in it are held. The eye rests on the foam.
- **Carries across:** the foam corner.

## 3. Today
`raid_first.json` frame 33: foam bursts and the bike turns into digits where it stands. The effect hides the victim, and it looks like foam kills. Nothing says bike, speed or fall.

## 4. Shots (first time 4.7 s)
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.55 | Down to the bike, seen from the side, sticker flat on the road just ahead of it | Map to 116 m; bike right third, empty road left | Its two red wheel rings | Rings and lamp brightest | none | Blueprint fades | Rest |
| 2 | 0.55-0.8 | It bolts: front lifts, back tyre smokes, 8 m forward onto the sticker | Still | Bike, right to left | Lamp streak on wet road | Tyre smoke | Sticker glints | All |
| 3 | 0.8-0.95 | **Contact.** Foam bursts low and wide and grips the FRONT wheel only | Stop 0.09, knock 9 px | Front wheel | Foam held to mid grey, the bike lighter | Foam ring, crown no higher than the wheel | Sticker peels | Others |
| 4 | 0.95-1.5 | The bike goes over its front wheel: one full somersault. The two red rings draw two arcs in the air | Still, room above kept free | Along the red arcs | Dark sky of road behind it, rings bright | Ring trails, 0.3 s long | none | Foam, already still |
| 5 | 1.5-1.85 | It lands beyond the foam on its side, slides 12 m, and comes apart from the front into 0s and 1s as it slides | Knock 7 px | Slide, right to left | Sparks | Sparks, digits left behind like a skid mark | none | Foam |
| 6 | 1.85-3.55 | WIPEOUT slaps at the end of the slide (2.15); the loop goes from the foam round to the last digits (2.4-2.8) | Still | Name, back along the slide to the foam | City -32 % | Digits fade | Name, loop | All |
| 7 | 3.55-4.7 | Out | To map 0.55 | Foam corner, held symbols, STEP | Calm | none | Others' beads (set when the foam reached them, about 0.95) | Rest |

**Not SPILL because:** it goes UP and over, in foam, and ends in digits. SPILL stays low, goes sideways, meets a roadblock, and gets up again.

## 5. Repeats and skips
13 in 48 test raids of a plain player: 1 to 4 a campaign. Later ones 3.5 s: shot 2 is 0.15, name 1.0. A press ends it. Reduce motion: foam, bike gone, name at the corner. Several bikes at once: the nearest somersaults, the others go over 0.1 s later each, no second name.

## 6. Build list
- **MUST 1 (acting).** Bike somersault: turn about the front axle for 90 degrees, then free flight, 0.55 s, landing on its side 1.5 lengths on. Function of `hit`, by "FOAM" for BIKE.
- **MUST 2 (effects).** Low foam for a bike: crown under 0.8 of a wheel for the first 0.6 s, so the subject stays clear.
- **MUST 3 (timing, marks).** Doomed units keep acting until their cue; digits leave from front to back over the slide (`break_up` with a direction).
- **MUST 4 (effects).** Red ring trails: two ribbons, unlit, hard-edged, 0.3 s.
- NICE: skid sparks. Reused: foam, digits, sparks, loop, name, knock.

## 7. Open rule questions
- The bike stands still when we spring the trap. May it bolt 8 m inside its own corner first? Default: yes, it is acting, not a step.
- The rings are red light, and red is the enemy's: allowed. Default: no other colour in the trail.

## 8. Checks
1. Stopped at 1.2 s: the bike is upside down, clear of foam, and its front wheel was in it.
2. "Did the foam hold it?" No, it threw it.
3. Beside SPILL, ten people sort the two stills without a mistake.
4. The bike is never hidden by foam between 0.8 and 1.5 s.

## 9. Test entry
`fixtures/raid_wipeout.json`, frame 7, then 8 (two bikes, trucks held behind). One bike alone: repo `raid_first.json`, frame 32 then 33.
