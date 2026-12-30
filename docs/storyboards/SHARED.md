# The two shared pieces: interface
> **Ruling 4 (no cut anywhere):** the camera path stays as it is. The edge layer only carries what flies over the world; do not plan new covers. See `transitions/doors_takes.md`.

Owner: group "doors". Names and calls below are what the other groups write their boards against. **Built** (lab and film: `tools/transition_lab/shared_lab.tscn`; tests: `tests/unit/test_shared_transitions.gd`). Wishes go through the orchestrator.

| Piece | Files | Job |
|---|---|---|
| Camera path | `scripts/ui/transition/city_pose.gd`, `camera_path.gd`, `camera_run.gd` | moves a city camera from pose to pose |
| Edge layer | `scripts/ui/transition/edge_plan.gd`, `edge_carry.gd`, `edge_carry_view.gd`, `edge_layer.gd` | covers a scene change and carries things across it |
| Numbers | `content/config/ui_motion.tres` (times, eases), `content/config/edge_look.tres` (haze, grain) | nothing inline |

**To copy from:** `tools/transition_lab/shared_title.gd` (leaves with an edge) and `shared_screen.gd` (receives one). Films: branch `claude/helper-doors-films`.

## 1. Camera path

### Pose
`CityPose` (RefCounted, a value): what `CityIsoCamera` already holds, nothing new.

| Field | Meaning | City view | Raid |
|---|---|---|---|
| `target: Vector3` | ground point looked at, world units (raid board: 1 m = 0.1) | the place | from `poses.md`, later |
| `yaw: float` | degrees | 135 | from `poses.md`, later |
| `pitch: float` | degrees; 90 = straight down | 40 | from `poses.md`, later: do not build on today's number |
| `wide: float` | picture width in world units: this is **height** | the group "city" sets it | from `poses.md`, later |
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

**Other cameras.** A path takes any value with `mix(other, share)`, one kind per path: `CityPose` over the city, `NetrunPose` in the street. `path.at()` and `run.pose()` then give that kind (say the type: `var p: NetrunPose = path.at(t)`), and `_show_pose` gets it. The eases are ours, what lies between two poses is the pose's own `mix`. `land_seconds` is for city poses only.

**Eases (five, by name; no others).**
| Name | Shape | For |
|---|---|---|
| `travel` | slow, fast, slow | a move the game makes by itself |
| `answer` | fast at once, long settle | anything that answers a press. The first frame already moves |
| `fall` | slow, then fast; ends at speed | into a cover: the cut lies in the speed |
| `land` | enters at speed, settles | out of a cover, after `fall` |
| `drift` | even | under 2 % of the width, during a hold |

`fall` then `land` is one move with a scene change in its middle. `CameraPath.land_seconds(a, b, fall_seconds, c, d)` gives the landing that enters at the speed the fall ended with.

### Running it
```gdscript
var run := CameraRun.start(self, path, _show_pose)   # _show_pose(pose: CityPose) -> void, yours
run.end()            # last pose now; `ended` is emitted once
run.hold(); run.go_on()   # stands still, goes on from there; held, no press ends it
run.running() -> bool     # also while held
signal ended(skipped: bool)
```
- **Seconds come from the motion config:** `Motion.seconds(&"your_entry")`. A length of 0 shows the last pose at once.
- The view that owns the camera supplies the `Callable`; the run never touches a node it was not given. So it works for `CityView3D`, for the raid stage, and for a plain share: `RaidBoardStage.arrive(share)` can be driven as it is.
- **Any press ends it.** What a press is, and whether it also acts, is the game's one rule, `MotionSkip.verdict`: a press that works the screen (a usable button, a focus move) ends the move **and** acts; any other press is used up by ending it. The wheel is scrolling, not a press.
- **Reduce motion, reduce effects, headless, entry switched off:** `_show_pose` is called once with the last pose, `ended` is emitted at the end of the same frame, nothing waits.
- One run per camera of a view (`lane`, if it has more than one). A new run ends the old one where it is; start its path from `CityPose.of(camera)`, so a change of mind never jumps.
- A click **on the world** during a run ends it. To let it act too, set `run.on_world = func(event)`: it is asked first, with the camera still at the pose the player saw.
- A run started in `edge_open` belongs to the edge: a press that ends the edge ends the run.
- **A panel's key or sticker never ends a run**: while a node of `MotionSkip.PAUSE_GROUP` is open the run stands still by itself, then it goes on. Anything else that must stop the camera calls `hold()` and `go_on()`.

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
| `id` | `&"A4"` | its entries in `ui_motion.tres`: `edge_A4_out`, `edge_A4_in`; without them the general `edge_out` (0.5 s), `edge_in` (0.9 s) |
| `cover` | `HAZE`, `STILL`, `PAPER`, `COLLAPSE`, `NONE` | see below |
| `from_side` | `Vector2.DOWN` (default), `UP`, `LEFT`, `RIGHT` | where the cover comes from and goes back to |
| `says` | text, translated | the line in terminal type while the new screen builds; `says_at_once` for a load known to be long |
| `without` | `Array[CanvasItem]` | `STILL`: the panels that are not in the picture; they are hidden and stay so |
| `sheet` | `func() -> Control` | `PAPER`: the sheet |
| `link`, `outward`, `destination`, `note`, `tier` | as `Fx.jack_in_link` | `COLLAPSE` |
| `host` | an object | `NONE`: the room that answers the calls below, if it is not the current scene |
| `carry` | `Array[EdgeCarry]` | what crosses; usually one, never more than two |
| `keep_press` | `false` | `true` = after the switch a press only ends the edge, see below |

| Cover | Look | For |
|---|---|---|
| `HAZE` | the city's own night: nearly black blue banks in three hard steps with sprayed, inked edges and grain rise from the streets, roofs and lit windows stand between them, the streets' neon (orange, cyan, red, green) glows at their feet; our light is the only pink; the brightest windows go last | city to city |
| `STILL` | a picture of the leaving screen without its panels, under the first step of haze; the same city stands behind the arriving page | a page laid over the city (A2) |
| `PAPER` | the arriving sheet itself comes up and covers the screen | to a sheet of theirs |
| `COLLAPSE` | the jack's collapse. Not mine: `Fx.jack_in_link` / `jack_out_link` keep it. A plan with it only adds the carries | into a run and back |
| `NONE` | no scene change (rooms inside `netrun_scene`): only the carries fly | room to room |

### Carry
```gdscript
EdgeCarry.picture(key, node)                # takes a picture of it as it is now, turned or not; hides nothing: hide your own after
EdgeCarry.place(key, at: Rect2, follow)     # the lit block of a place, a light in the haze; follow() -> Rect2: where it is while your camera falls
EdgeCarry.live(key, at: Rect2, build)       # build() -> Control, for a thing that must stay sharp
carry.lands_turned(degrees)                 # it lies turned on the arriving screen
```
Keys in use: `person` (the photo), `place` (the block), `heat` (the Heat line). `heat` never moves: its two rects are the same, and the layer says so in a warning if not.

### What the arriving scene offers (all optional)
```gdscript
func arrival_ready() -> bool                     # exists today: drawn and framed
func edge_landing(key: StringName) -> Rect2      # where the carried thing lies here, asked every frame (your camera still moves); empty = it fades with the cover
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

**A panel's key or sticker (PAUSE, HQ, CREW), one rule:** between two modes the edge ends at once, then the panel opens on the new screen. Pressed during "out" or "held" it is remembered until that screen stands. Inside a mode it is not a press at all: what plays is held, never skipped. Both rules hang on one question, `MotionSkip.opens_panel(event)`: the actions in `MotionSkip.PANEL_ACTIONS` (`open_settings`, `open_hq`, `open_crew`) and every control in the group `MotionSkip.PANEL_STICKERS`. The three stickers (`PanelTabs`) are in that group, and `PanelLayer` holds what plays while a panel is open (`CameraRun` already stands still while a node of `MotionSkip.PAUSE_GROUP` is open).

During "out" and "held" `Fx.transitioning()` is true; during "in" it is false again (else `MotionSkip` would ignore the press). While it is true no second scene change starts, as today.

**Out of the game:** `Fx.lights_out(on_dark)` is an edge of its own (P4); `plan.says_on_the_way` puts `plan.says` in the middle from the press on.

### Reduce motion, reduce effects, headless
Reduce motion or effects: the short fade that exists (`jack_fade_reduced`), no carry flies, end poses. Headless: `on_switch` at once in the same frame, `edge_done` after it; so the tests of today keep passing without waiting.

### Saves
The layer never saves, loads or changes state. What must be saved is saved **before** `Fx.cross` is called; the arriving scene reads finished state. Closing the window at any moment of an edge loses nothing.

## 3. What I need from others
0. **city, raid:** a yes to one holder that keeps the city's finished meshes for the session (`transitions/group_doors.md`, 3).
1. **raid:** `RaidBoardStage` keeps `_aim` and `_sink` to itself. For F1, F2, F6: one public call that takes a camera and draws it (about four lines, by whoever owns that file). Until then `arrive(share)` is enough. *The orchestrator arranges this one and the next.*
2. **raid / city:** `RaidBoardStage.show_raid` only builds the houses the straight-down view sees. From the slant the far side is empty. One mesh for both views must cover both.
3. **city:** the poses, and which block is "our HQ" on the screen (for `place`).
4. **rooms, runend:** which keys you carry, and from which control to which.
