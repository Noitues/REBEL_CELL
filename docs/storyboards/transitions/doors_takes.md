# Doors without a cut
Ruling 4 of 2026-12-30: one camera, one city, nothing hides a change. This page **replaces the shots, the covers and the loads** of A1, A2, A4, A5, P2, P3 and H7. What those boards say about ideas, skips, saves, words and checks stands unless it is changed here.
Films (branch `claude/helper-doors-films`): `take_A2.mp4`, `take_A4.mp4`. Lab: `tools/transition_lab/takes_lab.tscn -- --take=a2|a4`. Filmed: A2 and A4, both ways. Everything else on this page is a plan.

## 1. The title is a place
| Name | Eye (metres: east, south, up) | Looks at | On the screen |
|---|---|---|---|
| **TITLE** | 1050, -109, **190**: between the roofs of our own quarter, looking slightly down | THE GENOME CORE at -3141, -950, height 420 | the Core at 66 % across, whole, clear of the sign; our HQ right under it at (943, 605); lens 50 |
| OVER | -100, -420, 270 | the same | 66 %, 42 % |
| **CORE** | -1000, -500, 330 | the same | 73 %, 49 %: whole tower, left half free for the page |
| REST | the city view's own (`poses.md`) | | the Core stays in the picture |

**One line through all doors: the Core never leaves the picture.** The title shows from the first second whom the game is about, and every way in keeps it in sight. Our own light stands in front of it, at our feet.
Raid houses stand within 350 m of our HQ, masses everywhere else. In the lab a block shows one or the other for good; nothing changes in flight.

## 2. The takes
**A2 New campaign: TOWARDS THEM (2.4 s, back 1.4 s).** OVERTHROW is pressed, slams down in its place and dissolves into bits (designer, 2026-12-30; so in the game, the lab still flies it to the top left); the page brings its own title; the other stickers slide off, the sign goes dark; the camera starts in the same frame. TITLE to OVER (`fall`, 1.1 s), OVER to CORE (`land`, 1.3 s): up out of our roofs, over the city, to the tower. In the last 0.9 s the page types open beside it, TARGET first: the name stands next to the thing. Esc: the same way back. Changed on purpose: the old board kept the camera still. Now the choice of a target is made in front of the target. Another corp in the list: the camera turns to its tower (later).

**A4 Continue: UP, AND THERE IT ALL IS (2.4 s, back 1.6 s).** On the way up theirs goes dark from the edge inward; what stays lit is ours. Last frame = the city view's first (`TitleCity`). TITLE to REST in one `travel`: over the roofs, the slant opens, the lens goes flat. Panels land in reading order in the last 0.4 s. Changed: it is a rise, no longer a fall through haze.

**P2 To the title:** A4 backwards, after the save is written. From a run: up out of the street first, by the way "world" and B3 give, then on to TITLE without a stop. SAVED is written at our house and stays with it down to our roof; BREACH slaps on first. Filmed in the lab (`--take=p2`, 1.6 s); in the game with A4.

**A5 Continue a run: DOWN TO WHERE THEY STAND.** TITLE, over the roofs to the run's site, down into its street, the photo carried over the world. Filmed in the lab on World's street (`--take=a5`): TITLE to 700 m over the site (`fall`, 1.2 s), down to the street's first stand (`land`, 1.4 s), 2.6 s in all. The photo comes off BREACH's chip, stands in the middle all the way and lands in its place. The street is built while the title is read. In the game with the run's screens on World.

**P3 Resume in a room, fight or raid:** the end of A5 goes on through the room's window or door ("rooms"), or from REST by the raid's tilt ("cityraid"). What was done before is never played again.

**H7 The file closes.** Lost: the folder shuts over the **living** city, CASE CLOSED hits its cover (it stays on the report until the cover falls over it), and they pull it off to the right; the camera is already leaving. It flies from the end's far pose (`HqPose.far()`, read, never copied) to TITLE in 1.2 s, with the same mix of stands as the end's own moves, so the Core never leaves the picture. There our last light goes out, houses and all, and the sign is the only thing of ours that burns. Won: our sheets slide down, the city stays as we made it. The sign comes on when the camera has landed; OVERTHROW last. `FileLeaves` (`scripts/ui/title/file_leaves.gd`), a function of one clock; numbers in `title_city_look.tres`, "After a campaign". **Not in the game yet:** the end sequences H3 and H6 are not either; the title must then open lit or dark by how the last campaign ended, and grey BREACH out for an ended one.

**A1 Launch.** The program starts on a picture of TITLE with every light out, made from the same city. The real city takes its place behind it, still dark, at the same pose, so nothing is seen to change. Then the lights come on from our feet to the Core, the sign strikes, the stickers slap on. If the city is late the dark picture stays and the menu works.

## 3. What is loaded, and when
Measured on the filming machine, once per session, in the background: whole city 1.3 s, houses round our HQ 0.3 s more, first picture 0.6 s. Not measured: a player's machine, the frame rate, and the memory.

| Needed for | Built while |
|---|---|
| TITLE, CORE, REST | the dark picture of A1 stands |
| the page of choices, the panels of the city | the title is read |
| the site of a run that is open | the title is read: the save is known |
| the street | the flight over the roofs; late = the camera takes the longer way round, it never waits in front of nothing |

## 4. What goes, what stays
- **Goes as a changer of scenes:** haze, still picture, paper and collapse of `EdgeLayer`; the word on a still cover.
- **Stays:** `CameraPath`, `CameraRun`, what flies over the world (`EdgeCarry`), the press rule, a panel's key ends the move and opens the panel, reduce motion = the end pose.
- **Air:** thin, only near the ground, by distance, gone from above. It makes what is far bluer. It never hides.
- **In the game today** scenes still change. Until "world" stands these takes live in the lab; today's covers stay so that nothing is broken.

## 5. Found while filming
1. A narrow lens stands very far off: the sky was in front of the city for some frames. The sky has to grow with the eye's distance ("world" should know this).
2. The city's map ends: beyond it the sea is painted on the sky's lower half. Now a plain sea plane lies under the map and the sky starts in the air's own colour: no line in TITLE, OVER and CORE.
3. Near houses were bare violet boxes: the raid board's houses need `stuff` = 1 when the camera is low (brick, signs, tanks, neon edges), 0 from above. Mended in the lab; "world" needs the same.
4. The plates are far richer: wet streets, signs, light trails, beams. This is a proof of the move, not of the look.
5. The page in A2 was a stand-in in the lab. In the game since the evening of 2026-12-30: `CampaignPage`.
6. The first TITLE had our own HQ below the picture's edge. Now house and Core are both in it, as A3 needs.

**In the game since 2026-12-30** (`scripts/ui/title/run_bridge.gd`), where runs are played on the World: A5 and P2 from the run's street. If the street is not built when the camera is high over it, the camera waits there. The photo goes to the CREW tab. From the old HQ page P2 is still a cut. P3: the same flight, then in at the window of the room the run was left in (`NetrunScene._resume_in_room`).

## 6. Questions, both answered on 2026-12-30: the defaults, yes
1. P4, quitting: the night still closes over the picture before the window shuts. It hides no load, but it is a curtain. **Default: change it: the city's lights go out from the Core to our feet, 0.45 s, ours last.** Built on the title the same evening.
2. Does the title always look at the Core, or at the corp of the campaign last played? **Default: the last one played; Solace before the first.**
