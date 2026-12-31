# Reports of the walls helper, newest first

The person who owns this project has agreed to reports being written here. The key to the critics' letters is left out on purpose: the critics are blind.

## 2. After the blind critics: work `d6ccc5cd`, films `9b267530`

**Tests:** raid regression 295 of 295. After it only the sign of BLIND PANIC was moved; the affected tests pass, 49 of 49. Not run: full suite, schema smoke test, content validation.

- **BLACKOUT:** the dark starts at a large, sparking power box and runs down the street over the units; each light flares once before it dies. When the box is more than 200 m from the nearest unit it gets, the camera stays on the map. Two close-up tests used a blackout 788 m away: they now use a close one, and the new rule has a test. The flash test no longer includes that far blackout.
- **JAM:** the critics' picture came from a recording with a blackout running as well. The new still is a plain JAM with the neon on. The view is 180 m wide instead of 260, not half: at half, the second held unit was cut off. A JAM inside a blackout still has no neon, as the district is dark.
- **MARKET DAY:** the new scene (report 1) has the striped stall and strings of bulbs.
- **Dark pictures:** blue instead of grey-brown, cold white torches, brighter unit symbols, neon lit closer to the edge of the dark district.
- **BLIND PANIC:** the sign is twice as large and stands clear on the crossing, but not in its middle: there the truck backed in front of it.
- **Second critics' sheet:** `films/critics2_sheet_1.jpg` (close), `films/critics2_sheet_2.jpg` (map), single pictures `films/critics2_*.jpg`. Every combo shows its name; all but ROADBLOCK FOR GOOD also show the loop. The two missing map pictures are there.
- **Films:** `films/round2_*.mp4`, old beside new.

**Shared files touched:** `hold.tres` and `raid_board_hold.gd` (hold's) for the JAM; also `raid_board_event.gd`, `raid_board_props.gd`, `raid_board_stage.gd` and the city shaders.

**Questions**
1. Does the limit of three flashes a second apply while the camera moves? See the figures in report 1. The new BLACKOUT, JAM and BLIND PANIC films have not been measured for flashes.

## 1. GATEPLAN and MARKET DAY: work `532171b6`, films `2caf1e91`

**Tests:** raid regression 293 of 293.

- **GATEPLAN:** recorded from the rules; the gate opens and the red line redraws through it (`films/gateplan.mp4`).
- **MARKET DAY:** the trap closes, then strings of bulbs run from the stall down every street, one block further, and the cars behind them catch the three units there; then the name and one loop round everyone caught and the stall. 4.8 s the first time, 3.9 s later (storyboard 5.4 and 3.8, so the later one is 0.1 s over). A press and reduced motion end the same.
- **The MARKET's roadblock** is a striped stall in the street; on the map it keeps the roadblock symbol.
- **On the map** the lights stay until nobody is held. In this recording only the street going north shows them: unit symbols cover the row.
- **FOAM:** handled in the code, but not seen or tested; the recording has only a JAM.
- **Flashes, share of the picture over three a second:** first time 6.9 % (4.9 % without any bulbs, so mostly the camera pulling out over neon); later 0.24 %, the same without bulbs. A slower pull-out was worse, 8.4 %.
- **Films:** `films/marketday_first.mp4`, `_later`, `_old`, `films/marketday_map.jpg`.
