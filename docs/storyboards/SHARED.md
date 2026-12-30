# The two shared pieces: interface, draft 2
Owner: group "doors". Names and calls below are what the other groups write their boards against. **Nothing here is built yet**; it is built first in stage 2, after the orchestrator's yes. Wishes go through the orchestrator.

| Piece | Files (planned) | Job |
|---|---|---|
| Camera path | `scripts/ui/transition/city_pose.gd`, `camera_path.gd`, `camera_run.gd` | moves a city camera from pose to pose |
| Edge layer | `scripts/ui/transition/edge_plan.gd`, `edge_carry.gd`, `edge_layer.gd` | covers a scene change and carries things across it |
| Numbers | `content/config/ui_motion.tres` (times, eases), `content/config/edge_look.tres` (haze, grain) | nothing inline |

## 1. Camera path

### Pose
`CityPose` (RefCounted, a value): what `CityIsoCamera` already holds, nothing new.

| Field | Meaning | City view stand-in | Raid |
|---|---|---|---|
| `target: Vector3` | ground point looked at, world units (raid board: 1 m = 0.1) | the place | the raid's middle |
| `yaw: float` | degrees | 135 | 90 |
| `pitch: float` | degrees; 90 = straight down | 40 | 58 today |
| `wide: float` | picture width in world units: this is **height** | the group "city" sets it | fitted |
| `lens: float` | horizontal field of view, 0 = orthographic | 0 | 0 |

```gdscript
CityPose.of(cam: CityIsoCamera) -> CityPose          # what it shows now
pose.put(cam: CityIsoCamera) -> void                 # writes the five fields, nothing else
pose.leaned(share_wide, d_yaw, d_pitch) -> CityPose  # the same place, a little closer or lower
```
The title's stand-in: our HQ, yaw 135, pitch 9, 2600 m wide, **lens 50** (a skyline needs a horizon).
Poses with names live in `transitions/poses.md`. Never copy its numbers into a script: they go into look data.

### Path
```gdscript
CameraPath.new(from: CityPose).to(pose: CityPose, seconds: float, ease := &"travel").rest(seconds)
path.at(t: float) -> CityPose       # pure: same t, same pose. No node, no clock. This is what tests read
path.seconds() -> float
```
**How it moves between two poses.** `wide` changes by ratio, not by metres (halving feels like halving at any height). `target` moves in step with the change of `wide`, so the place slides to the middle on a straight line on the screen (as `RaidBoardStage.push` does today). `yaw` takes the short way round. `pitch` is linear in the ease. From an orthographic to a perspective lens the picture width at the target is kept and the lens never falls below 3 degrees.

**Eases (five, by name; no others).**
| Name | Shape | For |
|---|---|---|
| `travel` | slow, fast, slow | a move the game makes by itself |
| `answer` | fast at once, long settle | anything that answers a press. The first frame already moves |
| `fall` | slow, then fast; ends at speed | into a cover: the cut lies in the speed |
| `land` | enters at speed, settles | out of a cover, after `fall` |
| `drift` | even | under 2 % of the width, during a hold |

`fall` then `land` is one move with a scene change in its middle. Give both the same ratio of `wide` per second at the join.

### Running it
```gdscript
var run := CameraRun.start(self, path, _show_pose)   # _show_pose(pose: CityPose) -> void, yours
run.end()            # last pose now; `ended` is emitted once
run.running() -> bool
signal ended(skipped: bool)
```
- The view that owns the camera supplies the `Callable`; the run never touches a node it was not given. So it works for `CityView3D`, for the raid stage, and for a plain share: `RaidBoardStage.arrive(share)` can be driven as it is.
- **Any press ends it.** What a press is, and whether it also acts, is the game's one rule, `MotionSkip.verdict`: a press that works the screen (a usable button, a focus move) ends the move **and** acts; any other press is used up by ending it. The wheel is scrolling, not a press.
- **Reduce motion, reduce effects, headless, entry switched off:** `_show_pose` is called once with the last pose, `ended` is emitted at the end of the same frame, nothing waits.
- One run per camera. A new run starts from the pose on the screen, so a change of mind never jumps.
- A click **on the world** during a run is tested against the pose the player saw; then the run ends.

## 2. Edge layer
A child of `Fx` (layer 100), so it outlives the scene change; under the jack's own cover, over every scene.

```gdscript
Fx.cross(plan: EdgePlan, on_switch: Callable) -> void      # await it, or do not
RunManager.change_scene(path, plan := null)                # null = as today
Fx.edge.end()                                              # as if a press came
```
### Plan
| `EdgePlan` | Values | Meaning |
|---|---|---|
| `id` | `&"A4"` | its entries in `ui_motion.tres`: `edge_A4_out`, `edge_A4_in` |
| `cover` | `HAZE`, `STILL`, `PAPER`, `COLLAPSE`, `NONE` | see below |
| `from_side` | screen point or side | where the cover comes from |
| `carry` | `Array[EdgeCarry]` | what crosses; usually one, never more than two |
| `keep_press` | `false` | `true` = after the switch a press only ends the edge, see below |

| Cover | Look | For |
|---|---|---|
| `HAZE` | the city's own night haze, dark violet, three hard steps, rises from the streets; the brightest windows go last | city to city |
| `STILL` | a picture of the leaving screen without its panels, under the first step of haze; the same city stands behind the arriving page | a page laid over the city (A2) |
| `PAPER` | the arriving sheet itself comes up and covers the screen | to a sheet of theirs |
| `COLLAPSE` | the jack's collapse. Not mine: `Fx.jack_in_link` / `jack_out_link` keep it. A plan with it only adds the carries | into a run and back |
| `NONE` | no scene change (rooms inside `netrun_scene`): only the carries fly | room to room |

### Carry
```gdscript
EdgeCarry.picture(key: StringName, node: Control)      # takes a picture of it as it is now, hides nothing
EdgeCarry.place(key: StringName, at: Rect2)            # the lit block of a place, as a light in the haze
EdgeCarry.live(key: StringName, build: Callable)       # build() -> Control, for a thing that must stay sharp
```
Keys in use: `person` (the photo), `place` (the block), `heat` (the Heat line). `heat` never moves: its two rects are the same, and the layer says so in a warning if not.

### What the arriving scene offers (all optional)
```gdscript
func arrival_ready() -> bool                     # exists today: drawn and framed
func edge_landing(key: StringName) -> Rect2      # where the carried thing lies here; empty = it fades with the cover
func edge_open(id: StringName) -> void           # the cover starts to lift: start your camera path now
func edge_done(id: StringName) -> void           # the carry has landed: show your own copy
```
The scene keeps its own copy hidden between `edge_open` and `edge_done`. A scene without these methods simply appears out of the cover.

### The four parts, and the still moment
1. **Out:** cover closes, camera falls, the carry lifts off.
2. **Switch:** `on_switch` runs exactly once, under a full cover, on every path (press, reduce motion, headless, an error in the look).
3. **Held:** the new scene builds. The main thread stands still while it does, so **nothing on the cover may move**: whatever moves would be seen to freeze. The cover is a finished still picture. After 1.2 s of it a line in terminal type says what loads.
4. **In:** once `arrival_ready()`, or after the longest wait of today (`jack_arrival_wait`), the cover lifts, camera lands, carry lands.

Load time is not in anyone's budget: budgets count 1 and 4. To shorten 3: `RunManager.warm(path)` reads a scene from disk in the background while the player still looks at the page before it.

### Presses
| When | A press does |
|---|---|
| Out | goes to the switch at once; it reaches no control of the page that is leaving |
| Held | is remembered as "end it": the arriving screen is simply there |
| In (default) | the house rule, `MotionSkip.verdict`: on a usable button it ends the edge **and** acts, anywhere else it only ends it. The new screen's buttons are live from the first frame of "in" |
| In, `keep_press = true` | only ends the edge. For edges of 2 s and more, so that a skip never confirms something |

During "out" and "held" `Fx.transitioning()` is true; during "in" it is false again (else `MotionSkip` would ignore the press). While it is true no second scene change starts, as today.

### Reduce motion, reduce effects, headless
Reduce motion or effects: the short fade that exists (`jack_fade_reduced`), no carry flies, end poses. Headless: `on_switch` at once in the same frame, `edge_done` after it; so the tests of today keep passing without waiting.

### Saves
The layer never saves, loads or changes state. What must be saved is saved **before** `Fx.cross` is called; the arriving scene reads finished state. Closing the window at any moment of an edge loses nothing.

## 3. What I need from others
0. **city, raid:** a yes to one holder that keeps the city's finished meshes for the session (`transitions/group_doors.md`, 3).
1. **raid:** `RaidBoardStage` keeps `_aim` and `_sink` to itself. For F1, F2, F6: one public call that takes a camera and draws it (about four lines, by whoever owns that file). Until then `arrive(share)` is enough.
2. **raid / city:** `RaidBoardStage.show_raid` only builds the houses the straight-down view sees. From the slant the far side is empty. One mesh for both views must cover both.
3. **city:** the poses, and which block is "our HQ" on the screen (for `place`).
4. **rooms, runend:** which keys you carry, and from which control to which.
