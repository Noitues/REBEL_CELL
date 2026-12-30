# ROADBLOCK FOR GOOD: storyboard
Drawn: `road_for_good.jpg`. t = 0 is the player's press. "Today" = `raid_drop.json` frame 6, no close film.

## 1. Idea
The street's moment, not the truck's. The one thing that breaks our roadblocks becomes one. At the end the player has understood: **this street is shut, and it stays shut.**

## 2. From and to
- **Before:** walk phase, map; a truck about to drive down a street under our container.
- **After:** map; the wreck bars that street; the red pencil route goes another way. The eye rests on the new route.
- **Carries across:** the shut street.

## 3. Today
The same drop as CRUSH, with another name: container, dust, digits, loop. A stranger cannot tell the two apart. The effect that matters (shut for good, route changed) is never shown; the red line just differs afterwards.

## 4. Shots (first time 4.6 s)
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.55 | Down behind the truck at the mouth of the street, looking the way it is going; both house fronts in frame. Its engine shakes it | Map to 130 m | Truck, then the open street ahead of it | Truck lightest; street ahead lit by its lamps | none | Blueprint fades | Traffic |
| 2 | 0.55-0.8 | Shadow falls across the bonnet and the whole road, kerb to kerb | Still | Shadow, a bar across the road | Bar luma 30 | none | none | All |
| 3 | 0.8-0.95 | **Contact.** The container lands ACROSS the road at that end, on the truck's back; the cab is pushed down, wheels splay | Knock 16 px. Stop 0.09 | Container and cab, one shape | Pale street 2 frames | Dust along the bar, not a ring | none | All else |
| 4 | 0.95-1.6 | Its symbol goes out: the red square alone breaks into 0s and 1s. The wreck stays. The container's far end drops and wedges against the house front | Still | Red square, then the wedge closing the last gap | Head lamps die | Few digits, stones at the kerb | none | Truck |
| 5 | 1.6-2.9 | ROADBLOCK FOR GOOD slaps ON the container, as a sign on a wall; the loop follows from kerb to kerb (1.85-2.25) | Still | Name, then along the wall | City -32 % | Dust gone | Name, loop | All |
| 6 | 2.9-3.45 | Out, straight up from the wall | 130 m to map | The wall shrinks into the bar | Back to calm | none | Name peels, loop wipes, blueprint back | City |
| 7 | 3.45-4.6 | The red route line is wiped back from the bar to the head of the column and written again the other way, 0.5 s. With an upgrade: the one or two nearest streets get their bars first, 0.15 s apart, each with a small drop | Map, still | Along the red pencil | Bars pale, pencil red | Dust puff at each bar | Route; STEP full at 4.3 | All |

**Not CRUSH because:** one truck, not a held crowd; the container lies across the road, not on people; the wreck stays; the last picture is a wall and a new red line.

## 5. Repeats and skips
The commonest of the twelve: 41 in 48 test raids, 3 to 6 a campaign. So it is the shortest: later ones 3.1 s (shot 2 0.15, name 0.9, no second settle). **Together with CRUSH** (they often fall in one drop): CRUSH plays; its shot 7 ends on this shot 7 with this name at map size. One extra second, no second close look. A press ends it; reduce motion: bar, new route, name on the bar.

## 6. Build list
- **MUST 1 (effects, world).** Container laid across the street, scaled or doubled to reach both fronts; `_box_way` turned 90 degrees when the frame's combo is GOOD.
- **MUST 2 (effects).** Truck wreck mesh: cab pressed to 40 %, lamps dead, symbol gone. It stays with the container.
- **MUST 3 (marks).** Route wiped from the break and rewritten (0.5 s) when `routes` changes because a street was shut. Also of use to roadblocks and gates.
- **MUST 4 (camera).** Second key: straight out over the wall.
- NICE: dust along a line. Reused: drop at the near end and shadow (CRUSH), digits, loop, name.

## 7. Open rule questions
- The truck is out. Does a wreck that stays read as "not out"? Default: symbol gone, lamps dead, so it is scenery.
- Upgrade: are the extra streets shut by containers or by scrap? The data only says shut. Default: small containers.

## 8. Checks
1. Film without sound, stopped at 2.5 s: "Can anyone get past?" No.
2. Shown beside CRUSH, a stranger sorts both correctly by one still each.
3. At 4.6 s: they point to where the column goes now.
4. The name lies on the container, never on the red line.

## 9. Test entry
`fixtures/raid_good.json`, frame 2, then 3. With CRUSH: repo `raid_wall.json`, frame 4 then 5.
