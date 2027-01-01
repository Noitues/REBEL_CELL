# STAMPEDE: storyboard
Drawn: `stampede.jpg`. t = 0 is the player's press. "Today" = `r27/films/orders.avi` 4.6-7.6 s.


## 0. As built (31 Dec, second round)
- As they break loose the cars lurch a good half length at them. The one right before the bumpers is pushed off its feet and falls on its back in the light; the next one stumbles over it and scrambles on all fours.
- The others are faster and further apart, so that the road between is seen, and the name waits 0.4 s until they are out of the way.
- The loop holds the first cars, the one that lies there and the one over it.
- Code: `raid_board_voice.gd` (`_next`, `_trips`, `_stumbles`), `raid_board_glare.gd` (`lurch`). Numbers: `voice.tres` FALL_*, TRIP_*, LURCH_*.

## 0. As built since 2026-12-31 (replaces the shots of section 4)
One picture before the name, with what they run from and all of them in it, touching, and every one of them looking at it. No digits: nobody is destroyed.

| Time from "called" (first; later) | What is seen |
|---|---|
| 0 to 1.05; 0 to 0.65 | The camera goes down and round, across the shut street: left the last cars of the jam, noses to us and them; right before the bumpers the crowd in one knot, two abreast, the commander behind the first two. They shove. |
| the order | Every headlight flares up (`RaidBoardGlare`: stars, hard beams, light on the street and on the bodies). All of them face it, throw an arm up and give way: **the picture before the name**, held 0.85 s. |
| then | They break away and run back down the road, towards us. The last one falls on its back, its feet to the lamps, its arm before its eyes. |
| 0.4 later | STAMPEDE over the one that lies there, loop round the lamps and it. It lies until the name was read, then gets up and runs after the others. |

- Shut by a fire or a raised bridge: the same acting and the same light on them, without the cars (no scene of that kind was filmed).
- The cars with their noses to the crowd stand in the place of cars of the jam; those are hidden meanwhile and come back.
- On the map, and with reduce motion, nothing changed.
- Numbers: `content/config/raid_shots/voice.tres`, HUDDLE_, GLARE_, BEAM_, STAR_, DAZZLE_, PRESS_, FALL_, LOOP_TO.

## 1. Idea
The crowd's moment. They stand packed against a way that is shut, and one false order turns all of them. The player feels a dam break the wrong way. Understood: **shut the way first; then they run twice as far and drag along whoever they meet.**

## 2. From and to
- **Before:** map; units wait before a street or corner that is shut (jam, fire, raised bridge); FALSE ORDERS ready on their corner.
- **After:** map; the crowd's symbols are violet and face back. The eye rests on them. The run itself happens on the next STEPs.
- **Carries across:** the pack of symbols.

## 3. Today
Filmed (`work/f4.avi`): spin, violet signs and arrows work. But all turn at once, nothing shows what stopped them, three loops cross each other, and the taking-along later has no sign.

## 4. Shots (first time 4.9 s)
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.6 | Down to the pack, noses against the tail of the jam (or flames, or the raised bridge) | Map to 150 m; block at the left edge, crowd centre, road back open to the right | The brake lights they stand against, then the crowd | Block lit warm, crowd bone, the road back dark and empty | none | Blueprint fades | Cars |
| 2 | 0.6-0.8 | The front one shoves at the last car. Nothing moves | Still | The shove | Same | none | Sticker flat, glints | Rest |
| 3 | 0.8-1.25 | The order runs from the block backwards: one arrow after another lights on the road; as it passes under each of them its sign turns violet and it whips round | Still | The arrow front, left to right through the crowd | Signs flip one by one, 0.06 s apart | Six arrows at most | Sticker peels | Block |
| 4 | 1.25-1.8 | They surge, shoulder to shoulder, 15 m: one mass, one direction, dust at the feet | Still; ground shiver 3 px | The mass, left to right | Dust lit from behind by the brake lights | Cut dust, low | none | Block |
| 5 | 1.8-3.6 | STAMPEDE slaps (1.8); loop round the mass, open towards where they run (2.05-2.45); they jostle on the spot | Creep under 2 % | Name, crowd | City -32 % | Dust settles by 2.6 | Name, loop, arrows fade at 2.4 | Rest |
| 6 | 3.6-4.9 | Out. The empty place at the block is left behind | To map 0.55 | Violet symbols, STEP | Calm | none | STEP full | Rest |
| 7 | Next STEPs, 0.45 s each | They run back along their way. Whoever they meet turns violet AT the touch, and runs with them | Map | The symbol that is touched | none | One dust puff at the touch, one unit high | Count badge grows | Rest |

**The four FALSE ORDERS combos, told apart:** STAMPEDE a packed mass off a visible block, all one way; BLIND PANIC beams whirling in the black; MUTINY one star standing among backs; BOOMERANG they run INTO something and it catches them.

## 5. Repeats and skips
Rare for a plain player (2 in 48 test raids); a HACKER crew up to once a raid. Later ones 3.6 s (shot 2 dropped, name 1.0). Shot 7 is 0.2 s inside the ordinary step and never stops it. A press ends it; reduce motion: signs violet and turned, name at the corner.

## 6. Build list
- **MUST 1 (camera, data).** Event area = the crowd AND the nearest thing that shuts their next corner, up to 150 m: `closed_corners`, `closed_streets`, jam queue, fire.
- **MUST 2 (acting).** Units on one corner stand packed in the close look, two or three abreast, 0.8 of a unit apart, facing the block.
- **MUST 3 (effects, marks).** Flip as a front: arrows, sign colour and spin keyed to distance from the block (speed about 60 m/s), not all at once.
- **MUST 4 (marks).** Touch on the map: colour flips at contact during the walk, not at the end of the step; dust puff.
- Reused: orders spin, violet tint, road arrows, dust, loop, name.

## 7. Open rule questions
- The data does not say who took whom along (`along` is an event the exporter drops). Default: export it; until then a unit whose `back` rises while a runner stands on its corner counts as touched.
- PASS IT ON takes others along too. Default: shot 7 for both, the name only for STAMPEDE.

## 8. Checks
1. Stopped at 0.6 s: "they are stuck in front of that".
2. Which way do they go, all of them? Away from it.
3. At 1.5 s at least four units fill a third of the picture's width.
4. Three steps later: "it picked up more of them".

## 9. Test entry
`fixtures/raid_stampede.json`, frame 7, then 8 (four troopers and a commander); frames 9-11 show the run.
