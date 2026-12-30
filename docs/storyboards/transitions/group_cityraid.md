# Group "cityraid": what the four boards share
Boards: `F1_raid_at_hand`, `F2_city_to_posts`, `F6_raid_over`, `F7_straight_to_raid`. The joint: `../city_mesh.md`. F1, F6, F7 on the real screens: `tools/transition_lab/cityraid_joined.tscn -- --edge=F1|F7|F6|F6b|loop|auto`; F2 still in the prototype `cityraid_lab.tscn -- --edge=F2|today`; sheets: `cityraid_sheets.py <stills>`.

## 1. One sentence
**Netrun goes in, the raid looks on:** the camera tips over the same streets, and the raided house never leaves the eye.

| Edge | Length first / later | Carries across | Budget in `FLOW.md` |
|---|---|---|---|
| F7 run to raid at hand | 4.1 / 2.2 s | the site won, the red dashes | 3 |
| F1 raid at hand | 3.0 / 1.6 | the red line | 3 |
| F2 to the posts | 1.5 / 1.5 | site, line, order, houses | 2.5 |
| F6 back to the city | 2.9, 1.1 if nothing changed | the mark on the house | 4 |

F7 is over its budget by 1.1 s in the first raid only: it contains F1 whole and goes near the won place first. A press skips.

## 2. Shared
- **The red line has one life:** dashed at the pick (B1), solid in F1, in the streets in F2, used up by their steps in the raid.
- **What the raid needs arrives in its raid place:** the order lands top left already in the city.
- **The light front** from the site: out in F2, back in F6; with it each block changes from the city view's masses to the raid's houses, and the plan's streets go on.
- **The site's pixel leads the camera,** both ways.
- **REST takes in their start** while a raid is at hand.
- **Good news waits** until the raid is over (F7's table).

## 3. What the prototype showed
- The tilt is understood without words in a contact sheet, and no gap opens on the far side.
- At REST the raided site stood on the bottom edge of the screen: hence the wider fit.
- An ease-in start felt dead on the press; "answer" repairs it.
- Photos flying during the tilt were a second thing to look at: they drop into their coins instead.
- The embers after ALL BURNED can hardly be seen at REST; only the loop tells it from FOUND. They must be stronger in the build.
- With LIGHT FROM BELOW both views are one night city; the front is still seen, because tubes go out and cyan streets go on.
- Masses and houses change inside the front without a hole (stills 0.05 s apart). The great blocks jump most: a pyramid becomes flat roofs.

Judged by me from films at 10 fps on a software renderer. No fresh reader yet, no real graphics card.

## 4. Order of building
**Built:** 1; F1, F7 (`RaidAtHandCity`), F6 (`RaidOver`), the shared ground (`CityRaidWorld`, a bridge until the raid stands in `World`). **Waits:** F2 on `raid_open`; F6's start on `leave_board`; the campaign on all of them.

1. After "joined": the changes in `../city_mesh.md`, 5; holder, threads, tests.
2. Camera path with a held point (with "doors"), F2, then F6's way back.
3. The line's life (B1, F1, F2).
4. F1 on the city view; F6's beats; F7 with "answer".
5. Raid board takes over order, line and crosshair; `raid_open` shortened.

1 can be prepared now in new files (holder, threads) without touching the raid board.

## 5. Conflicts
| With | About | Proposal |
|---|---|---|
| raid group 1 (`raid_open`) | Its beats 1, 2, 4 happen in F1 and F2 | It starts at beat 3; opened without the city (lab, resume) it plays as boarded |
| city (`city_view.md`, `poses.md`) | Order right; Heat line never leaves | Order top left; the Heat line lifts out for the raid only, because the evidence bar stands there |
| city's look | Two builds and two shaders for one city | Both stay; handed over block by block (`../city_mesh.md`, 3) |
| answer (E2, G1, G3) | News before a raid | F7's table; a quarter's light on and off is one function |
| raidend (`leave_board`) | Handover | Its record plus who is freed or taken, HQ before and after |
| doors | `CameraPath` | `HeldPose` in their `CameraPath`; and yes to one holder, with `far_ready` (`../city_mesh.md`, 4) |
| panels | Stickers at x 926 to 1078, y 0 to 52 | Kept free |

## 6. Open questions, with what we do meanwhile
| # | Question | Default |
|---|---|---|
| 1 | May the player buy and level between F1 and the posts? | Yes, only no new run |
| 2 | The verb | TO THE POSTS |
| 3 | Order top left instead of right in the city | Yes |
| 4 | Does a level's moment wait until the raid is over? | Yes; it counts at once, a dot says so |
| 5 | Is a found site as open to a new try as a burned one? | Yes, for 12 Heat; they differ by cold dark or embers and loop |
| 6 | Two raid marks crossed by one run | One raid |
| 7 | A corporation's great block is a pyramid as a mass, flat roofs in the raid. Which one is true? | The pyramid, in both |
