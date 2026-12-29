class_name RaidBoardLookData
extends Resource
## The look numbers and colours of the slow-burn raid board (`scripts/ui/raid_board/`), art-owned: tune
## `content/config/raid_board_look.tres`, never the views. Lengths are metres of city unless they say px (at 1080p).

const CONFIG_PATH := "res://content/config/raid_board_look.tres"
## Whose ground: corp, DMZ, yours (RaidBoardModel.Zone).
const ZONES := 3

@export_group("Camera")
## B2 (art ruling A-164): a steep, near top-down camera over the real city, north up. The unified city's own
## camera (yaw 135, pitch 40) is the other candidate; the lab shows both.
@export var yaw_deg: float = 90.0
@export_range(20.0, 90.0) var pitch_deg: float = 58.0
## World units of one metre.
@export var metre: float = 0.1
@export var distance: float = 2600.0
## Screen room kept clear of the raid's streets: left, top, right, bottom (px).
@export var safe: Vector4 = Vector4(350, 140, 320, 50)

@export_group("City")
## Building heights are cut to this share, so no street of the raid hides behind a tower.
@export_range(0.1, 1.0) var height_share: float = 1.0
@export var height_max: float = 170.0
@export var street_half: float = 7.0
@export var avenue_half: float = 11.0
@export var deck_half: float = 15.0
@export var deck_height: float = 14.0
@export var sky: Color = Color("#05070f")
@export var water: Color = Color("#0c2a55")
@export var asphalt: Color = Color("#080b16")
## Ground, buildings and roof lines of: corp ground, the DMZ, your ground.
@export var ground: PackedColorArray = [Color("#0d1224"), Color("#241f14"), Color("#0f2219")]
@export var building: PackedColorArray = [Color("#1a1d38"), Color("#33291b"), Color("#1d3230")]
@export var roof_line: PackedColorArray = [Color("#34386c"), Color("#6b5a34"), Color("#4f7a4a")]
@export var window_light: PackedColorArray = [Color("#7a6be0"), Color("#d9a24a"), Color("#c8ee6a")]
## A roof's ink line and the lit parapet inside it (metres); its plant (width, height); where that detail and the cast
## shadows stop, past the raid's streets; the shadow per metre of height, over the ground.
@export var ink_m: float = 2.2
@export var rim_m: float = 1.8
@export var roof_box: Vector2 = Vector2(9, 6)
@export var detail_far: float = 350.0
@export var shadow: Vector2 = Vector2(0.75, -0.4)
## How much of its light the city keeps far from the raid's streets, and over how many metres it falls to that.
@export_range(0.0, 1.0) var far_light: float = 0.32
@export var far_fall: float = 800.0

@export_group("Blueprint")
@export var plan_half: float = 13.0
@export var plan_line: Color = Color("#5ce1ff")
@export var plan_fill: Color = Color("#07101f")
@export var border: Color = Color("#d4ff00")
@export var border_dmz: Color = Color("#ffb000")
@export var border_half: float = 5.0

@export_group("Events")
## How far the rest of the city steps back for an event, and for how long.
@export_range(0.0, 1.0) var hush: float = 0.72
@export var hush_seconds: float = 1.7
## Foam: metres between its bubbles along a street, how wide it spreads, bubble radius (least, most), metres a second.
@export var foam_step: float = 7.0
@export var foam_wide: float = 23.0
@export var foam_bubble: Vector2 = Vector2(9, 23)
@export var spread_speed: float = 420.0
## Flames: metres between them, their height (least, most).
@export var flame_step: float = 13.0
@export var flame_high: Vector2 = Vector2(34, 70)
## How tall a caught trooper stands (metres: a toy on the map, so it reads), and between two of them.
@export var body_high: float = 100.0
@export var body_gap: float = 58.0
@export var body_color: Color = Color("#4a5078")
@export var body_rim: Color = Color("#9d7bff")
@export var body_lamp: Color = Color("#ffb000")
@export var zoom_seconds: float = 0.55
## Seconds a sticker takes to slap down, and to peel off when it is sprung.
@export var slap_seconds: float = 0.22
@export var peel_seconds: float = 0.45

@export_group("Marks")
@export var jam: Color = Color("#ffd24d")
@export var foam: Color = Color("#8ff0ff")
@export var orders: Color = Color("#ba92ff")
@export var fire: Color = Color("#ff8c3c")
@export var dark: Color = Color("#7d94ff")
@export var enemy: Color = Color("#ff4433")
@export var unit_px: float = 15.0
@export var trap_px: float = 19.0
@export var slot_px: float = 9.0
@export var site_px: float = 24.0
@export var beacon_px: float = 74.0
@export var barrier_px: float = 40.0
## Seconds a unit takes to walk one step, and a combo word stays.
@export var step_seconds: float = 0.45
@export var word_seconds: float = 1.4
## The reach of one corner's effect on the ground.
@export var effect_radius: float = 62.0
## A fire lights the walls this many times as far as it burns.
@export var fire_light: float = 2.2
@export var fire_strength: float = 0.55
## The crew's classes on the board -> the class whose beacon art stands for it until its own is drawn.
@export var beacon_of: Dictionary[StringName, StringName] = {&"GUNNER": &"breaker", &"SAPPER": &"wrecker", &"HACKER": &"ghost", &"FIXER": &"rigger"}
## The corporation whose papers and hue the raid wears until the campaign says which one raids.
@export var corporation: StringName = &"halcyon"


## The colour of trap `kind` (JAM, FOAM, ORDERS, FIRE, DARK).
func trap_color(kind: String) -> Color:
	match kind:
		"JAM":
			return jam
		"FOAM":
			return foam
		"ORDERS":
			return orders
		"FIRE":
			return fire
	return dark


## What is wrong with these numbers, by name (empty when all is well).
func validate() -> Array[String]:
	var out: Array[String] = []
	for key in ["ground", "building", "roof_line", "window_light"]:
		if (get(key) as PackedColorArray).size() != ZONES:
			out.append("%s: one colour each for corp ground, the DMZ and yours" % key)
	for key in ["metre", "distance", "far_fall", "plan_half", "unit_px", "trap_px", "site_px", "step_seconds", "effect_radius"]:
		if float(get(key)) <= 0.0:
			out.append("%s: must be more than 0" % key)
	return out
