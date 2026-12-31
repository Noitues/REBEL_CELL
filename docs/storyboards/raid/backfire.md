# BACKFIRE: storyboard
Drawn: `backfire.jpg`. t = 0 is the player's press.


## 0. As built (31 Dec, second round)
- A flash under its tail shows where it comes from; the tail goes up further than before and the plough strikes sparks from the road.
- The truck blackens in the jet and stays black (`charred`). In the air it is lit orange from below, fire burns behind and before it, and it leaves smoke. The pale ribbons behind it are gone: they had looked like an error.
- It bounces, scrapes on for half its height with sparks, presses the fire flat with a ring of dust, and burns behind and at both ends.
- No lamp post stands before its flight (`RaidBoardStage.bared`).

## 0. As built since 2026-12-31 (replaces the shots of section 4)
One picture before the name: whose shot, at whom, in one line, seen from the side and large: our roadblock, the truck with its nose in it, the car right behind its tail.

| Seconds from the moment the car goes up | What is seen |
|---|---|
| before | The camera is down and has gone round, so that the three stand in one line across the picture. The truck shoves. |
| 0 | The car goes up. |
| 0.22 to 1.02 | It shoots a hard jet of fire (white, yellow, orange) under the truck, that breaks at the plough. The truck still shoves; its tail is lifted higher and higher: **the picture before the name.** |
| 1.02 | Blast. Over its tail, off the roadblock, wheels up. |
| 1.66 to 1.94 | It comes down on the burning car, on its roof, and rolls on to its side. |
| 1.94 | BACKFIRE over it, loop round truck and car. |
| 3.54 | It falls to 0s and 1s, under its name. The roadblock stands. |

- The second truck waits farther back at the edge of the picture and is no longer behind the first one.
- Where the car burns a street away, the jet comes from right behind the truck (no scene of that kind was filmed).
- Reduce motion and the map: as before.
- Numbers: `content/config/raid_shots/blast.tres`, FLIP_, JET_, SEEN_.

## 1. Idea
The truck's moment: it is winning, it is halfway through our roadblock, and then it is blown off it backwards. The player feels turned tables. Understood: **while it rams, burn it; the roadblock stands.**

## 2. From and to
- **Before:** map; a truck is smashing a roadblock (that takes it 2 steps); CAR FIRE lies ready at a corner of that street.
- **After:** map; truck gone, roadblock standing, the corner on fire. The eye rests on the roadblock.
- **Carries across:** the yellow and black roadblock.

## 3. Today
Filmed (`work/f2.avi`): fire all round, the name at once, the truck stays with its sign gone, the loop round the truck. The roadblock it saved is half out of frame.

## 4. Shots (first time 5.2 s)
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.55 | Down to the truck: nose in the roadblock, wheels spinning, barrier bending. Parked car with the fire sticker behind it | Map to 125 m; barrier left, truck middle, car right, one line | Barrier, from the sparks at the plough | Sparks and plough brightest | Tyre smoke low, sparks | Fire sticker flat on the road | Street |
| 2 | 0.55-0.8 | One more shove: the barrier gives half a metre | Still | Truck's nose | Same | Sparks | Sticker glints | Car |
| 3 | 0.8-1.1 | The car goes up. The truck's lamps light the barrier; its back is lit orange | Knock 5 px | Car, right | Only the car is bright; city -50 % | 2 white frames, one tall flame | Sticker peels | Truck still shoving |
| 4 | 1.1-1.35 | Fire runs the gap, low, and goes UNDER the truck | Still | The front, right to left | Light from below the truck | Fuse front, 20 m | none | Barrier |
| 5 | 1.35-1.45 | **Blast** from under the truck, white silhouette | Stop 0.09, knock 14 px | Truck | Brightest instant | Ball of fire, 2 frames | none | All |
| 6 | 1.45-2.0 | The truck is thrown BACK, off the barrier, its nose up over its tail | Still | Follows the arc left to right, against the way it was ramming | Dark truck on fire | Smoke column starts; flames where it stood | none | Barrier, scorched, upright |
| 7 | 2.0-2.35 | It lands on its roof and bursts into 0s and 1s | Knock 9 px down | Landing, digits | Fire 60 % | Digits, dust | none | Fire low |
| 8 | 2.35-4.05 | BACKFIRE slaps over the scorched gap (2.35); the loop goes round **the roadblock that stands** (2.6-3.0) | Creep under 2 % | Name, down to the roadblock | City -32 % | Fire at rest, thin smoke | Name, loop | Truck's place empty |
| 9 | 4.05-5.2 | Out. Upgrade: units within 1 block get their beads as the light reaches them | To map 0.55 | Roadblock, fire, STEP | Calm | Fire on the corner | Beads; STEP full | Rest |

**Not FLASHOVER because:** one tall blast, not a burning street; no foam; the subject flies; fire is nearly gone when the name lands. **Not the roadblock breaking because:** same first picture on purpose, opposite end.

## 5. Repeats and skips
A plain player never got one in 48 test raids; a planner perhaps one a campaign. Later ones 3.9 s (cut shot 2, name 1.0). A press ends it. Reduce motion: map, fire, roadblock standing, truck gone, name.

## 6. Build list
- **MUST 1 (acting).** Truck pose "blown back": lift 1.2 heights, back 1.3 lengths, half a turn over its tail, 0.55 s, arc as a function of `hit` like the other blows.
- **MUST 2 (camera, data).** Event area from three things: the street in `smash`, the truck, the fire's corner. Today only corner and unit count.
- **MUST 3 (effects).** Fire front over a short gap without foam (the FLASHOVER curve, 20 m, thin), then one blast flame that lives 0.4 s.
- **MUST 4 (timing).** Digits at landing, not at the frame change (`_doom` "hit" = 2.0).
- NICE: scorch on the barrier. Reused: ram pose, sparks, car, smoke, digits, knock.

## 7. Open rule questions
- The rules also give BURNING BARRICADE here (unnamed: no truck can smash it while it burns). Default: the roadblock burns low, no name.
- Two trucks at once are possible (the test entry has two out). Default: the nearest flies, the second breaks on the spot in the same frame as the landing.

## 8. Checks
1. Stopped at 0.7 s: "the truck is breaking through".
2. Which way does the truck fly? Away from the roadblock.
3. At the end: is the roadblock still there? Yes.
4. Beside a still of FLASHOVER at the name, nobody mixes them up.

## 9. Test entry
`fixtures/raid_backfire.json`, frame 7, then 8.
