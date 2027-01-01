# SPILL: storyboard
Drawn: `spill.jpg`. t = 0 is the player's click that throws the roadblock up.

## 1. Idea
The late roadblock's moment. The bike comes at full speed at a street that was open a second ago. The player feels their own reflexes. Understood: **a roadblock thrown up just ahead of a bike lays it down, and those behind it stop too.**

## 2. From and to
- **Before:** map; a bike will ride down a street within the next 4 blocks; a roadblock in hand.
- **After:** map; roadblock on that street, the bike held with 3 beads where it was, those right behind it with 1. The eye rests on the bike.
- **Carries across:** the roadblock, from the player's hand to the road.

## 3. Today
Filmed (`work/f2.avi`): all on the map. Beads on a symbol, name and loop; the camera only goes in for a sprung trap or a container.

## 4. Shots (first time 4.6 s)
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.22 | The roadblock slaps down on the street, as any roadblock does | Map, still | The hand, the roadblock | Roadblock | Dust puff | Sticker slap | All |
| 2 | 0.22-0.77 | Down to it, seen from behind: an empty street and one small lamp far off, coming | Map to 110 m, low | Stripes, then the lamp | Lamp on wet road | none | Blueprint fades | Street |
| 3 | 0.77-1.2 | The camera runs up the street to meet the bike and stops in front of it | Along the street's course, 0.43 s, to 116 m; not over 600 m | The lamp growing into a bike | Lamp the brightest | none | none | All |
| 4 | 1.2-1.4 | **It sees it.** Front dips, back wheel steps out, the lamp swings off the road | Still | Lamp swinging away | Brake light on: red bar | Tyre smoke | none | Rest |
| 5 | 1.4-1.85 | It goes down on its side and slides sideways towards us, 12 m, and stops. Wheels keep spinning | Still, knock 5 px as it hits the road | Bike, along its black skid | Sparks under the frame | Sparks, one black curved skid on the road that stays | Beads at the stop, 1.85 | All |
| 6 | 1.85-2.15 | Those right behind it brake: one nose after another, short | Still; they come in at the back edge | Bike, up the row | none | none | Their beads, one by one | Bike |
| 7 | 2.15-3.45 | SPILL slaps (2.15); loop round the bike and its skid (2.4-2.75) | Still | Name, bike | City -32 % | Smoke gone | Name, loop | All |
| 8 | 3.45-4.6 | Out. The roadblock and the bike in one picture on the map | To map 0.55 | Bike, roadblock, STEP | Calm | none | STEP full | Rest |

If the bike is within 130 m of the roadblock, shots 2 and 3 are one: both in the frame from the start (4.1 s).

**Not WIPEOUT because:** it stays low and goes sideways; no foam; a roadblock is the cause; it does not break up, and when the hold ends it gets up.

## 5. Repeats and skips
Never in 48 plain raids (they do not hold a roadblock back); a GUNNER or someone who has learnt it, once or twice a raid. Later ones 3.0 s: shot 2 dropped (the camera goes straight to the bike), name 0.9. A press ends it. Reduce motion: roadblock, bike lying with beads, name.

## 6. Build list
- **MUST 1 (data, camera).** `roadblock` frames with SPILL push in: first key the street, second key the bike, travelling along `model.path`.
- **MUST 2 (acting).** Bike: brake (0.2), lay down and slide (0.45), lie with spinning wheels for as long as it is held, get up in 0.3 when it is not.
- **MUST 3 (effects).** Skid mark: dark ribbon on the road, stays until the hold ends.
- **MUST 4 (timing).** Beads at the stop, then those behind by distance.
- NICE: brake light. Reused: roadblock slap, sparks, tyre smoke (WIPEOUT, BACKFIRE), loop, name.

## 7. Open rule questions
- The bike is held where it stands, up to 4 blocks from the roadblock. It never touches it. Default: shown so; the camera's run tells the distance.
- SLAMMED SHUT (unnamed, three or more about to pass) falls in the same event and holds others. Default: their beads come with shot 6, no mark.

## 8. Checks
1. "Why did it fall?" Because of the roadblock.
2. "Is the bike destroyed?" No, stuck.
3. Did the camera turn the viewer round? They can point to where the roadblock is at 3 s.
4. A still at 1.7 s beside WIPEOUT at 1.2 s: no mix-up.

## 9. Test entry
`fixtures/raid_spill.json`, frame 7, then 8.
