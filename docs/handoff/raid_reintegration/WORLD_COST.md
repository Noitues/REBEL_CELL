# What the World costs to draw (group "world", 2026-12-31)

What can be counted without a graphics card is counted here; the first measurement on a real one comes first. `tools/transition_lab/world_cost.tscn` counts it again on any
computer: on a real card it prints that card's milliseconds in the last column (options in the head of `world_cost.gd`; run it through
`tools/run_windowed.py`).

## On a real card (`card_minute`, batch 29, 2026-12-31)

A middling card, a processor with six cores, no limit on pictures a second, window 1280 x 720, smooth edges 4x, a minute each:

| | a second | usual ms | slow ms | longest ms | jerks (over 33 ms) | card, 3D ms | draws | video MB |
|---|---|---|---|---|---|---|---|---|
| city | 438.6 | 1.8 | 6.9 | 5147.6 | 30 | 1.2 | 410 | 294 |
| street | 421.0 | 1.9 | 4.4 | 112.0 | 129 | 1.0 | 915 | 414 |
| fight | 471.2 | 2.0 | 3.5 | 34.2 | 1 | 0.5 | 1032 | 799 |
| raid | 61.3 | 18.0 | 23.8 | 109.3 | 10 | 4.9 | 948 | 908 |

- **The card has room everywhere**: no picture quality has to go. The raid is slow on the processor.
- **The city's jerks were our own warming up.** `FirstUses` drew each pair of shader and mesh once, and what is drawn before its program is there makes the
  picture wait for the card's driver. Seen here with empty caches: 25 such pictures in the city, the longest 3.8 s. And the engine built the wrong programs ahead:
  it asks the project's row for smooth edges (off), not the view (4x), so every program was built once for nothing and once more while the picture waited.
  Now the row says what the player chose (`PictureQuality.put`) and the pairs hang there hidden. Programs of the 3D picture that had to be waited for, from the
  start to the raid board, empty caches: **83 before, 0 now**. (22 of the 2D pages are left; the engine makes none of those ahead.)
- **The street's jerks are not explained yet.** Here nothing comes twice a second in it: our scripts take 1 ms in every picture, no program is built, no memory
  comes or goes, no thread works beside it. `card_minute.txt` says since then for every jerk when it came and where its time went.

## Measure it on your own card

Close the game and other heavy programs, open a terminal in the project's folder and give this one line:

    python tools/run_windowed.py --allow-main-checkout --log world_cost.log -- --resolution 1920x1080 res://tools/transition_lab/world_cost.tscn -- --card

(If it cannot find `godot`: add `--godot "C:/path/to/Godot.exe"` before `--log`.) No editor is needed, no window comes to the front, nothing makes a sound. It
first plays the flights by itself (a run of the real game, then once round through title, city and a raid), then
walks all ten stands and measures the three dearest again with less smooth edges and a coarser 3D picture. That takes some minutes. Then **`world_cost_card.txt`** lies in the project's folder: that is the file to send. It names the graphics card, the processor and the system,
and nothing else about you or the computer.

What to look at: the column "middle" for `run`, `choice` and `raid_map`. 16.6 is 60 pictures a second, 33 is 30.
For the flights: "longest" against "usual" in each line. A picture that took many times the usual one is a stutter; the lines under it say what came in it.

(On a computer without a graphics card it takes about ten minutes, and 2x there is the same as OFF.)

## The flights: no picture may take much longer than the others

Counted by `FrameWatch` without a card: **main** = milliseconds of the game's own work in one picture (320 x 180, a slow processor; a desktop is some times
faster), and how many shaders were drawn for the first time in it. `stage_lab.tscn -- --frames` (folder `tools/fight_lab`) plays a run of the real game,
`whole_loop.tscn -- --auto --frames` the labs' round. Longest picture of each, before -> now:

| flight of the real game | before | now | what it was |
|---|---|---|---|
| title -> street, the press | about 2,400 (2,000 of it waiting) | 60 | the far city was built only now; the World opened; the dock's notebook was painted (gone since batch 24) |
| title -> street, the street appears | 42 first uses in one picture | 3 | every shader of the street drawn for the first time |
| into a room, on the way | 306 | 275 (second time 155) | the lock and its ring as a picture, the page made beside it |
| into a room, the fight's page comes | 2,608 | 280 (second time 155) | our wedges painted, pixel by pixel; the rest is the page itself |
| the wheel after SEND IT | 2,162 | 140 | the same six wedges at their new places |
| the move that wins | 2,082 | 34 | the same, and the faces of the reward |
| the reward's page | 282 | 1.5 | three card faces |
| out of a room | 101 | 98 | the route's pencil lines are laid anew |

| flight of the labs' round | before | now |
|---|---|---|
| title -> city | 990 | 62 |
| city -> street | 1,716 | 49 |
| street -> room | 5,627 | 108 |
| street -> city | 103 | 92 |
| city -> raid | 447, then 1,736 in the first pictures | 102 |
| end -> title | 234 | 110 |

What keeps it so:

- **While the title stands** (`BGame._warm_screens`, `RunWorld.prepare`, `open_ahead`): the far city is built in the pool, `FirstUses` compiles the shaders and
  hangs each up once, hidden, with each layout of mesh it meets, so that the driver builds its program in the background; then the World is opened and drawn once, unseen. Whoever presses before it is
  done waits as before.
- **A new shader or a new layout of mesh in the World**: `FrameWatch` prints "new in the picture" with its name and number. Put both into `FirstUses.DRAWN`.
- **The wheel's paint** is made in the pool by `FwWedgeStore`: the first ring while the camera flies in, the rings of a turn while it plays. The pixels are the old
  ones; they are kept for all fights, and a wheel turns them with its wedges. A page that will show a ring soon calls `FwWedgeStore.ahead([model])`.
- **Card faces** share five milliseconds of a picture (`FwCardView.LAYERS_US`; a face draws nothing until its layers are there), and those of a reward are made while the lock opens.

## The table

llvmpipe (the processor plays the graphics card), picture 1280 x 720, smooth edges 4x as in the game. Before -> after what was lowered below.

| stand | draws of the World | draws of the page (2D) | thousand triangles | layers over one another | of them see-through | time, city view before = 1.00 |
|---|---|---|---|---|---|---|
| city view | 17 -> 15 | 3 | 555 -> 247 | 2.5 -> 2.4 | 0.03 | 1.00 -> 0.98 |
| title | 17 -> 57 | 3 | 563 -> 551 | 6.0 | 0.37 | 1.06 -> 1.04 |
| Genome Core | 16 -> 27 | 3 | 510 -> 363 | 2.5 | 0.23 | 0.67 -> 0.62 |
| half height | 218 -> 237 | 3 | 507 -> 435 | 7.0 | 0.55 | 1.46 -> 1.47 |
| low over the street | 226 -> 246 | 3 | 499 -> 430 | 13.2 | 0.42 | 1.53 -> 1.52 |
| street | 218 -> 238 | 3 | 500 -> 426 | 13.4 | 0.41 | 1.52 -> 1.42 |
| street, a choice open | 231 -> 246 | 497 | 492 -> 382 | 12.7 | 0.21 | 1.54 -> 1.47 |
| **room (a fight)** | 225 -> 15 | 113 | **472 -> 0.2** | **9.6 -> one** | 0 | **1.37 -> 0.31** |
| raid map | 18 -> 101 | 733 | 756 -> 748 | 5.1 | 0.78 | 1.80 |
| raid, closest look | 10 -> 22 | 571 | 1,090 -> 390 | 7.3 | 1.53 | 0.94 -> 0.78 |

- **Lights: 0. Shadows: 0**, at every stand. All light is painted in the shaders; the raid's shadows are flat shapes.
- **Memory**: textures 102 to 119 MB (155 MB for a moment while a street is built), buffers 105 MB, with a raid 175 MB. In all 210 to 295 MB at 1280 x 720.
  The part of it that is the picture itself grows with the window: at 1920 x 1080 2.25 times as much.
- **Times are to be read to about 5 %.** Differences smaller than that (title, half height, low) are none.

How to read it, and what it cannot say:

- "Layers" is how often a spot of the picture is covered by geometry on average, whether or not it is worked out there: a card skips what lies behind
  something already drawn. It is the worst case, and it stops counting at 25. In the room the count gave 0.36, less than the walls that fill the picture;
  it probably leaves out walls seen from their inner side. Read it as one.
- llvmpipe is far worse than a card at working out pixels, and does not mind many draws. Its times say something about pixels and nothing about draws.
- Where the time goes on llvmpipe, found by hiding one part at a time. City view: masses 1/2, smooth edges 1/4. Street: near houses 1/2, smooth edges 1/4,
  fronts 1/5.

## What was lowered, without a visible change

`world_cost --still` stops all moving light, so that two pictures can be laid over one another. At eight stands no pixel differs. On the two raid pages
about 230 pixels do, and as many between two runs of the same code. Sheet: `films/world_cost.jpg` on the films branch, before on the left of each pair.

1. **In a room the city is not drawn.** While the eye stands inside the closed hall its walls are all there is to see. All that is city lies on its own
   render layer (`World.CITY`), and the camera leaves that layer out (`WorldRoom.holds`). What nobody marked is still drawn, so a thing added later cannot
   go missing. Compared for all seven kinds of room, in the pose of a visit and of a fight: no pixel differs.
2. **Near houses that lie flat in the ground are not drawn**: the street's over the city view, those round our HQ when the camera is far from them.
3. **Near houses stand in tiles of 320 m** instead of one mesh, so those outside the picture are left out. That costs up to 40 draws and saves up to
   150,000 triangles. Tiles of 160 m gave 108 pieces and little more.
4. **The near houses' shader drops fewer single pixels**: what is known at the corners of a face is decided there. The hole for a room's window is still
   cut pixel by pixel. This showed no gain on llvmpipe beyond the noise.

5. **The raid's houses and its parked cars stand in the same tiles** (`CityNear.tiles`, `RaidBoardJam`). In the closest look 7 of 84 tiles of houses are drawn
   (474,000 -> 36,000 triangles) and 7 lots of cars (356,000 -> 96,000). On the map all of it is in the picture, so there it saves nothing and costs 83 draws.
   Sheet: `films/world_cost_raid.jpg`. (Godot's own counter counts the cars of one lot once; the table's two numbers for this stand are put together by hand.)

## What the player can choose (Options, Display)

- **SMOOTH EDGES**: 4x (as before), 2x, OFF. **3D PICTURE**: 100 % (as before), 85 %, 70 % of the window's pixels each way. Both at once, saved with the other
  settings (`PictureQuality` puts them on a view). Only the 3D picture gets softer: the pages over it keep every pixel (`films/world_quality.jpg`: 100, 85, 70 %,
  then OFF).
- On llvmpipe at 1920 x 1080 the street took 1,155 ms at 4x, 718 at 70 %, 368 without smooth edges. How much a real card gains only the card can say.

## What I would worry about on a middling laptop card

In this order. None of it is measured on a card; it is what the counts point to.

1. **Pixels in the street, not triangles.** Up to 13 layers and long shaders on nearly all of them, and at 1920 x 1080 2.25 times the pixels counted here.
   If a laptop struggles anywhere, it is in the street and at the choice. The two rows above are for that.
2. **The 500 to 730 draws of the pages** at the choice and on the raid map: two to forty times those of the World. They cost the processor, not the card.
   The raid map's belong to the raid board, the choice's to the street page. Worth joining before anything in the World is.
3. **The cars of a JAM** still carry their whole model (1,600 triangles each) on the map, where one is ten pixels long. A plainer car would need a model of
   its own: its ink lines are drawn from numbers in the mesh, so it cannot simply be thinned out.
4. **Memory**: about 300 MB at the most at 1280 x 720. No worry on a card with 2 GB; the least sure on a laptop whose graphics share the computer's memory.

I would not worry about lights and shadows (none), see-through layers (1.5 at the most), the World's own 10 to 250 draws, or half a million triangles.

## The city lit by district (2026-12-31)

`world_lab --measure`, llvmpipe, 1280 x 720, ms a picture, one run each; two runs of the same state differ by up to about 10 %. Draws, triangles and memory are the same.

| stand | before | now |
|---|---|---|
| city | 399 | 358 |
| the Core from the city | 334 | 315 |
| down, 2.5 s | 276 | 253 |
| down, 4.0 s | 569 | 568 |
| down, 5.2 s | 667 | 623 |
| the street | 598 | 563 |

So it is not dearer. The first version was (city 465): it went through 32 places for every point. The quiet round a place is now in the quarters' map.
That map (208 x 208) takes 58 ms in the pool once, and 0.3 ms on the main thread when the places change. THE CLIMB's own stands were not measured.

With rooms' living windows and the near side left standing (d08ad75e3): city 352, down 4.0 s 617, down 5.2 s 660, the street 582 ms; 40 to 50 more draws and about
120,000 more triangles from 4.0 s down to the street. `bow_steep` came after this measurement.

## The raid board (2026-12-31)

Milliseconds a picture without a graphics card (1280 x 720, 4x); single runs move by 10 to 20 %, so read them against the city of the same run.

| | city | map (planning) | closest look | table |
|---|---|---|---|---|
| before (with walls c8264b10a) | 385 | 931 | 302 | houses 572, smooth edges 134, city's ground 53, shadows 45 |
| 1. fittings in meshes of their own | 402 | 624 | 337 | houses 262, smooth edges 269, city's ground 104, city's masses 90, mirrors 53 |
| 2. nothing thrown away pixel by pixel, no mirrors on the map | 394 | 499 | 293 | not taken again |

1. `CityNear.fittings`: rails, stairs, tanks and machines were 546,000 of the houses' 777,000 triangles of the whole quarter. From above the shader threw every
   pixel of them away. `CityNear.fit` hides them exactly as long as it does; the same for the street and our own HQ.
2. `WorldShaders.RAID_LEFT_OUT`: what is left out of a raid's house is known at its corners. With a `discard` the depth pass works out every wall once more.
3. The mirrors are hidden below the `stuff` from which their shader shows them.

`card_minute` at 10 s each: raid 962 -> 527, street 471 -> 478, city 387 -> 400, fight 250 -> 245.
Rain, units and ink were not dear enough to be told from the noise. What is left on the map: smooth edges, the houses' pixels, the city's ground under it.
