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
@export var safe: Vector4 = Vector4(350, 140, 345, 50)
## The same while an event has the screen and the panels are out of the way, how much of the order stays in sight then (px), and how long
## the panels take to go or come (seconds).
@export var event_safe: Vector4 = Vector4(130, 215, 190, 80)
## Nobody who is caught stands nearer than this to the big sticker while the camera is there.
@export var go_clear: float = 95.0
@export var order_peek: float = -24.0
@export var yield_seconds: float = 0.25
## On its way back to the map the camera is so near (0 the map, 1 the event) when they come in again: before that somebody would lie under them.
@export_range(0.0, 1.0) var yield_until: float = 0.3

@export_group("City")
## Building heights are cut to this share, so no street of the raid hides behind a tower.
@export_range(0.1, 1.0) var height_share: float = 1.0
@export var height_max: float = 170.0
@export var street_half: float = 7.0
@export var avenue_half: float = 11.0
@export var deck_half: float = 15.0
@export var deck_height: float = 19.0
## Houses keep this far from its edge (metres).
@export var deck_clear: float = 9.0
## How deep the highway's walls hang below it, how high they stand above it, and how far apart its piers are (metres).
## The order and the candle while nobody points at them: this share of their light, so the board is what one looks at.
@export_range(0.3, 1.0) var rest_light: float = 0.88
@export var deck_deep: float = 4.5
@export var deck_wall: float = 2.6
@export var deck_step: float = 40.0
## The lots the city's plan leaves bare round the raid: how big a house there is, how low and high, and how many stay open.
@export var fill_step: Vector2 = Vector2(36, 28)
@export var fill_high: Vector2 = Vector2(16, 34)
@export_range(0.0, 1.0) var fill_open: float = 0.14
## And what stands in the yards that are left: a place for it (metres), and how many stay empty.
@export var thin_least: float = 8.0
@export var yard_step: Vector2 = Vector2(15, 24)
@export_range(0.0, 1.0) var yard_open: float = 0.08
## Bins there, and how wide the wall of the river is (metres).
@export var bins: PackedColorArray = PackedColorArray([Color("#2c4a3a"), Color("#33414f"), Color("#5a3a2a")])
@export var quay: float = 5.0
## Roofs lie this deep behind their parapet, which is this wide (metres).
@export var parapet: Vector2 = Vector2(1.5, 2.4)
## The shops' awnings: how far out, how high they hang at the wall and at their edge (metres).
@export var awning: Vector3 = Vector3(4.2, 9.2, 6.6)
## Of the walls on a street this share has a sign that stands out from it.
@export_range(0.0, 1.0) var blade_signs: float = 0.8
@export var sky: Color = Color("#05070f")
@export var water: Color = Color("#122736")
@export var asphalt: Color = Color("#141c28")
## Ground, buildings and roof lines of: corp ground, the DMZ, your ground.
@export var ground: PackedColorArray = PackedColorArray([Color("#0d1224"), Color("#241f14"), Color("#0f2219")])
@export var building: PackedColorArray = PackedColorArray([Color("#1a1d38"), Color("#33291b"), Color("#1d3230")])
@export var roof_line: PackedColorArray = PackedColorArray([Color("#34386c"), Color("#6b5a34"), Color("#4f7a4a")])
@export var window_light: PackedColorArray = PackedColorArray([Color("#7a6be0"), Color("#d9a24a"), Color("#c8ee6a")])
## A roof's ink line and the lit parapet inside it (metres); its plant (width, height); where that detail and the cast
## shadows stop, past the raid's streets; the shadow per metre of height, over the ground.
@export var ink_m: float = 1.6
@export var rim_m: float = 1.8
@export var roof_box: Vector2 = Vector2(9, 6)
## Water tanks on roofs: radius, height of the tank, of its legs.
@export var roof_tank: Vector3 = Vector3(5.5, 11, 6)
## The air of the close look: haze towards the far side, rain (alpha = how much).
@export var haze: Color = Color(0.1, 0.17, 0.24, 0.34)
## How dark the picture gets towards its edges in the close look.
@export_range(0.0, 1.0) var edge_shade: float = 0.38
@export var rain: Color = Color(0.62, 0.74, 0.85, 0.34)
## A storey set back on top of some buildings: how many, how far back, how low and high (metres), and how high the building stands at least.
## The great blocks of the corporations climb in steps: a block at least this wide (metres), how many, how far each stands back (share of its width) and how high it is.
@export var step_least: float = 150.0
@export var step_count: int = 4
@export var step_back: float = 0.1
@export var step_high: float = 17.0
@export_range(0.0, 1.0) var tier_share: float = 0.4
@export var tier_back: float = 7.0
@export var tier_high: Vector2 = Vector2(7, 16)
@export var tier_least: float = 24.0
## So far (metres) round the raid the city is built with all its houses: beyond the panels on both sides.
@export var detail_far: float = 860.0
@export var shadow: Vector2 = Vector2(0.75, -0.4)
## How much of its light the city keeps far from the raid's streets, and over how many metres it falls to that.
@export_range(0.0, 1.0) var far_light: float = 0.7
@export var far_fall: float = 800.0

@export_group("Blueprint")
@export var plan_half: float = 13.0
## Seconds in which the sign of the site goes to its place beside its corner, where it needs one.
@export var site_moves: float = 0.35
## The dark bed under a street in play is so many times as wide.
@export var plan_bed: float = 1.7
@export var plan_line: Color = Color("#5ce1ff")
@export var plan_fill: Color = Color("#0c2836")
@export var border: Color = Color("#d4ff00")
@export var border_dmz: Color = Color("#ffb000")
@export var border_half: float = 5.0

@export_group("Events")
## How far the rest of the city steps back for an event, and for how long.
@export_range(0.0, 1.0) var hush: float = 0.32
@export var hush_seconds: float = 1.7
## Foam: metres between the points of a street it lies on, and how wide it spreads to either side of its middle.
@export var foam_step: float = 9.0
@export var foam_wide: float = 15.0
## The foam itself, set hard and dirty (its sticker keeps the brighter `foam`).
@export var foam_body: Color = Color("#d2f7ec")
@export var spread_speed: float = 420.0
## When the foam is there: (seconds since it burst, metres from there), rising; between them it runs evenly, past the last as fast as before it.
@export var foam_front: PackedVector2Array = PackedVector2Array([Vector2(-0.09, 0.0), Vector2(0.0, 26.0), Vector2(0.4, 110.0), Vector2(1.0, 304.0)])
## How wide the hollow round a unit is (share of the room it asks for), and the height of the foam in it (share of that room).
@export_range(0.1, 1.5) var foam_hollow: float = 0.26
@export_range(0.0, 1.0) var foam_knee: float = 0.8
## The first burst of it: how high its crown jumps (metres), from how far round (metres), and the seconds until it has closed round the legs.
@export var foam_crown: float = 26.0
@export var foam_crown_wide: float = 34.0
@export var foam_shut: Vector2 = Vector2(0.22, 0.6)
## It is pulled once by what is caught in it: how far (share of the way to the unit), how far round (metres), how long (seconds).
@export var foam_tug: Vector3 = Vector3(0.3, 34.0, 0.45)
## When a fire is there: the same as `foam_front`; how fast it starts out from the car (metres a second), and how far it is there at once.
@export var fire_front: PackedVector2Array = PackedVector2Array([Vector2(0.4, 0.0), Vector2(1.2, 121.0), Vector2(1.35, 180.0), Vector2(3.5, 278.0), Vector2(4.4, 335.0)])
@export var fire_start_speed: float = 60.0
@export var fire_ball: float = 16.0
## Metres of foam before the running fire that glow already.
@export var fire_glow: float = 20.0
## Up close: a flame's height there (share of its height on the map), how many times that the few tall ones are, and how many are (share of all).
@export var flame_close: Vector3 = Vector3(0.7, 1.35, 0.06)
## How high they stand by the seconds since the fire came: full until x, `flare_low` of it at y, `flare_rest` of it from z on.
@export var flare_seconds: Vector3 = Vector3(1.8, 2.7, 4.2)
@export_range(0.0, 1.0) var flare_low: float = 0.6
@export_range(0.0, 1.0) var flare_rest: float = 0.42
## Fire that comes to foam goes up at once: how far round where that burst (metres), how much higher than later the flames stand for that blink (1 =
## twice), how strong its light is (times a fire's), and how far its push of air runs (metres).
@export var boom_wide: float = 130.0
@export var boom_high: float = 1.15
@export var boom_light: float = 1.25
@export var boom_ring: float = 95.0
## The car burns at its bonnet for so long (seconds) before all of it does; its flames then: so many times their own height, and for how long.
@export var car_catch: float = 0.3
@export var car_flare: Vector2 = Vector2(1.7, 0.95)
## The street is burnt black round a unit in the fire, this far (share of the room it asks for).
@export var char_wide: float = 1.35
## Flames: metres between them, their height (least, most).
@export var flame_step: float = 4.0
## Fire gathers in hearths this far apart (metres), each as wide as this, some of them half as big again and some half.
@export var hearth_step: float = 34.0
@export var hearth_wide: float = 13.0
@export var hearth_flames: int = 9
@export var flame_high: Vector2 = Vector2(28, 74)
## The paint of the car that burns.
@export var burnt: Color = Color("#c98d68")
## The smoke over it: a puff every so many metres of street, how high it climbs, how big a puff gets (metres), its colour.
@export var smoke_step: float = 9.0
@export var smoke_high: float = 210.0
@export var smoke_big: float = 21.0
@export var smoke_color: Color = Color("#2c2527")
## A unit that has burnt (RaidBoardFigures): what is left of its paint, the stains on it, and what those are before.
@export var soot: Color = Color("#f2e4d4")
@export var soot_stain: Color = Color("#332b28")
@export var soot_first: Color = Color("#996b45")
## Up close a column of it stands over the street at every so many-th hearth, this high (share of the car's), from how many clouds.
@export var street_smoke: Vector3 = Vector3(2, 1.0, 18)
## Where it begins, over the street: in the tips of the flames (metres); how far (metres) smoke on the map keeps from a unit and from a route.
@export var smoke_tip: float = 12.0
@export var smoke_clear: Vector2 = Vector2(75, 38)
## What stays on the street where foam has molten.
@export var foam_skin: Color = Color("#5d7672")
## The dust of concrete: its colour, how far it rolls (metres), how long it hangs (seconds), how many clouds.
## The light of a heavy landing, and the ink round a small stone (world units).
@export var impact: Color = Color("#ffe9c0")
## The light of a shot and of its tracer.
@export var shot_color: Color = Color("#ffc46b")
@export var chip_line: float = 0.06
@export var dust_color: Color = Color("#a3968a")
@export var dust_wide: float = 88.0
@export var dust_seconds: float = 1.9
@export var dust_clouds: int = 26
## How wide the street cracks under a container (metres).
@export var crack_wide: float = 240.0
## Plates of the street that stay lifted round a container, and how deep it sinks in (shares of its height).
@export var plates: int = 11
## A container that has landed stands on its corner by this much (radians): the street gave way under it.
@export var box_paint: Color = Color(0.95, 0.84, 0.74)
@export var box_tilt: float = 0.11
@export var box_sunk: float = 0.14
## How tall a TROOPER stands (metres: bigger than life, so it reads; the others in proportion), and between two units.
@export var body_high: float = 84.0
@export var body_gap: float = 122.0
## How much room a kind takes beside another, in shares of that.
@export var girth: Dictionary[StringName, float] = {&"TROOPER": 1.3, &"SCOUT": 1.15, &"BIKE": 1.0, &"TRUCK": 1.9, &"COMMANDER": 1.5}
## A unit that is out: seconds it stands white, seconds it takes to come apart, seconds a digit of it flies; how many
## digits a model and a symbol on the map make, and how tall one is (shares of the model's height, the symbol's radius).
@export var break_flash: float = 0.1
@export var break_seconds: float = 0.7
@export var bit_seconds: float = 1.0
@export var model_bits: int = 68
@export var symbol_bits: int = 16
@export var model_bit_high: float = 0.24
@export var symbol_bit_high: float = 1.6
## How far a symbol's digits fly (its radii): out from behind the units that still stand there.
@export var symbol_bit_far: float = 5.5
## What a BLACKOUT leaves of a model's paint; its light stays.
@export_range(0.0, 1.0) var dark_body: float = 0.35
## The light a unit's machine throws on the street, in its corporation's vehicle colour (ART_BIBLE 2.4), and how wide.
## How far a torch reaches in a blackout (metres).
@export var torch_far: float = 165.0
## What the shops shine in, on the side of a unit that is turned to them.
@export var tubes: Array[Color] = [Color("#ff2f8e"), Color("#2dffa0"), Color("#ff2f8e")]
@export var pool_color: Color = Color(0.42, 1.0, 0.16)
@export var pool_wide: float = 92.0
@export_range(0.0, 1.0) var pool_strength: float = 0.05
## The same of a unit our orders have turned round: only the edge of its symbol is lit.
@export_range(0.0, 1.0) var pool_turned: float = 0.3
## The object a trap leaves at its corner (metres high, and how far beside the way it stands).
@export var prop_high: float = 120.0
@export var prop_side: float = -95.0
## The most a sign is of its size on the map once the camera is down in the street.
@export var low_sign: float = 0.34
## How much bigger units are in the widest shots, where they are smallest.
@export var wide_figures: float = 1.35
## A JAM's traffic: a car's length, metres from one to the next, how far it queues down each street.
@export var car_long: float = 54.0
@export var car_step: float = 54.0
## What the years left of a traffic light's yellow.
@export var old_paint: Color = Color("#c8a878")
@export var jam_queue: float = 210.0
## How fast a BLACKOUT runs, in shares of spread_speed.
@export var dark_speed: float = 2.2
## The lights blink while it runs: once every so many metres of its way.
@export var dark_blink: float = 260.0
## FALSE ORDERS' arrows on the street: metres between them, their size.
@export var arrow_step: float = 22.0
@export var arrow_big: float = 16.0
## A roadblock as a barricade (metres high), the seconds between two hits of a ram, how many pieces it bursts into.
@export var wall_high: float = 34.0
@export var stone: Color = Color("#7d8296")
@export var pavement: Color = Color("#8f897e")
## A STEEL GATE of ours: how high (metres), its metal.
## The way in from the city map: from where its camera looks (yaw, pitch), how much wider it starts, seconds.
@export var arrive_from: Vector2 = Vector2(135, 40)
@export var arrive_wide: float = 1.5
@export var arrive_seconds: float = 1.3
## Our works are scrap: greyer and darker than what drives past them.
@export var works_paint: Color = Color(1.05, 1.0, 0.94)
@export var gate_high: float = 60.0
## A street walled up for good.
@export var dead_high: float = 52.0
@export var steel: Color = Color("#a9b4cc")
@export var ram_seconds: float = 0.7
## How far (metres) a blow shoves a roadblock.
@export var ram_shove: float = 5.0
## The blow that breaks a roadblock: seconds from the run-up to the crash, how far back it starts (body heights), how long the camera stays.
@export var ram_charge: float = 0.95
@export var ram_back: float = 1.7
@export var ram_stay: float = 2.6
@export var ram_look: Vector2 = Vector2(110, 69)
@export var chunks: int = 40
## How much the lights of the city and of the machines bloom.
@export_range(0.0, 2.0) var bloom: float = 1.1
## A container that is dropped on a street: its size (metres: along, up, across), its paint, how high it starts, how long it falls, and
## how much later each further wreck comes down; what is left of the height of a unit under it.
@export var box_size: Vector3 = Vector3(120, 52, 52)
@export var box_color: Color = Color("#1f7f96")
## The rust on the container.
@export var rust: Color = Color("#a8552b")
## How askew it lies (radians, about the way across the street).
@export var box_askew: float = 0.42
@export var drop_high: float = 230.0
@export var drop_seconds: float = 0.95
@export var drop_next: float = 0.14
@export_range(0.05, 1.0) var crushed: float = 0.4
## The end: how long they run to the site when the rest still burns, and how long the site stands alone before the report.
@export var rush_seconds: float = 2.2
@export var report_seconds: float = 1.7
## Seconds until what burns at the end of a raid flares up: the camera is on its way.
@export var pyre_wait: float = 0.5
## The camera goes in for the first trap of a turn and for combos: how long it takes, how long it stays, how much city
## (metres) it keeps round the event.
@export var zoom_seconds: float = 0.55
@export var close_seconds: float = 2.6
@export var close_grow: Vector2 = Vector2(20, 15)
@export var close_least: Vector2 = Vector2(116, 72)
## The same under a container: nearer, its landing fills the picture.
@export var drop_least: Vector2 = Vector2(88, 55)
## It shows the place and whom it meets, the units first, up to `event_most` metres apart, and more of the raid as long as that stays within `close_most`.
@export var close_most: Vector2 = Vector2(222, 150)
## Round a jam what hides it is cut away this far (metres).
@export var open_wide: float = 62.0
@export var event_most: Vector2 = Vector2(105, 80)
## So far apart when a crowd turns round.
@export var turn_most: Vector2 = Vector2(150, 110)
## On the map a street is in play or it is not. All light has the one somebody walks in the next step; so much every other on their way, a turning off it, one
## with a piece of ours. They change over so many seconds; the others keep heed_least of their line.
@export_range(0.0, 1.0) var use_way: float = 0.45
## The red line leads: the streets under it have at most so much, and all of them so much of theirs.
@export_range(0.0, 1.0) var use_red: float = 0.16
@export_range(0.0, 1.0) var use_all: float = 0.8
@export_range(0.0, 1.0) var use_turning: float = 0.0
@export_range(0.0, 1.0) var use_ours: float = 0.3
@export var use_seconds: float = 0.35
@export_range(0.0, 1.0) var heed_least: float = 0.15
## From above the picture keeps this air (px at 1080: left, top, right, bottom) round what the raid is about beside the panels, for the signs over and
## the names under a corner; it is at least `frame_least` metres wide there; it goes nearer only when that shows `frame_slack` less of the city; and
## it takes its time (seconds): at rest before the player's pointer has reached the next thing.
@export var frame_air: Vector4 = Vector4(70, 120, 70, 70)
@export var frame_least: float = 1300.0
@export_range(0.0, 1.0) var frame_slack: float = 0.12
@export var frame_seconds: float = 0.9
## A step of the player's looks is only taken when it is narrower than this share of the picture from above.
@export_range(0.0, 1.0) var look_worth: float = 0.8
## How wide (metres) what the player looks at is, a step of the wheel each.
@export var look_steps: PackedFloat32Array = PackedFloat32Array([1100.0, 560.0, 200.0])
## Down in the street: the camera sinks and turns when what it shows is narrower than y metres, and is all the way down at x.
@export var low_wide: Vector2 = Vector2(620, 1900)
## Between these widths (metres) what things are made of gives way to the map's colours, as far as `stuff_least`.
@export var stuff_wide: Vector2 = Vector2(520, 1000)
@export_range(0.0, 1.0) var stuff_least: float = 0.35
@export var low_pitch: float = 44.0
@export var low_turn: float = 28.0
## What units and things there are of their size on the map, so they fit the streets.
@export_range(0.1, 1.0) var low_bulk: float = 0.31
## That size when the look is x metres wide; full size again at y, where they would be too small to read.
@export var bulk_wide: Vector2 = Vector2(560, 1300)
## The raid's streets as places: half their width and half their roadway (metres). Buildings keep clear of them.
@export var road_half: float = 27.0
@export var road_lane: float = 18.0
## Buildings by them are no higher than this down there, and before a street only as high as leaves it in sight, but at least this.
@export var low_roof: Vector2 = Vector2(15, 70)
@export var lamp_step: float = 64.0
## How far the light of a street lamp reaches what stands on the road (metres).
@export var lamp_reach: float = 62.0
@export var lamp: Color = Color("#ffcc80")
@export var lamp_high: float = 35.0
## The wet ground gives back the shops that stand so many metres behind a raid street's pavement at most, the signs so many, and none that hangs higher than
## `mirror_high`.
@export var mirror_shop: float = 60.0
@export var mirror_sign: float = 24.0
@export var mirror_high: float = 30.0
## At the site when a raid ends there: how wide the view is (metres), and where across it the site stands (0 to 1), beside the report.
@export var door_wide: float = 160.0
@export var door_at: float = 0.74
## How many metres of the city the picture is wide when symbols begin to grow into models, and when they are; and how much closer than the whole raid that must be.
@export var near_wide: Vector2 = Vector2(640, 430)
@export var near_zoom: Vector2 = Vector2(1.35, 2.1)
## Seconds a sticker takes to slap down, and to peel off when it is sprung.
@export var slap_seconds: float = 0.22
## A piece worth a look pulses: by this share of its size, so many times a second.
@export var hint_grows: float = 0.22
@export var hint_beats: float = 1.1
## A few marker words at a place: how large (px at 1080), how long they stand (seconds, and more for each letter), and how long they take to go.
@export var words_px: float = 38.0
@export var words_seconds: float = 1.6
@export var words_letter_seconds: float = 0.045
@export var words_fade_seconds: float = 0.35
@export var peel_seconds: float = 0.32
## A hit: how long its light stands before the effect runs (seconds), how long it all takes, how wide the light falls (metres), how far
## it knocks the camera (px at 1080).
@export var hit_hold: float = 0.09
@export var hit_seconds: float = 0.38
@export var hit_wide: float = 120.0
@export_range(0.0, 1.0) var hit_light: float = 0.35
@export var hit_kick: float = 9.0

@export_group("Marks")
@export var jam: Color = Color("#ffd24d")
@export var foam: Color = Color("#8ff0ff")
@export var orders: Color = Color("#ba92ff")
@export var fire: Color = Color("#ff8c3c")
@export var dark: Color = Color("#7d94ff")
@export var enemy: Color = Color("#ff4433")
@export var unit_px: float = 15.0
## On the map the first of them is so many times as large, and whoever is a turn's walk or more behind it so many times, with so much less light.
@export var front_size: float = 1.5
@export var tail_size: float = 0.95
@export_range(0.0, 1.0) var tail_dark: float = 0.1
@export var count_size: float = 1.3  ## The number of a stack, in the size of a label.
## Of the city view's light the city under the map has so much.
@export_range(0.0, 1.0) var map_light: float = 0.5
## Its main roads and highways have so much of that once more: only the blueprint and their way lead.
@export_range(0.0, 1.0) var map_roads: float = 0.22
## In the World: the city round the raid's own quarters. Our own are the brightest of all.
@export_range(0.0, 1.0) var map_round: float = 0.47
## So much of the roofs' own colours is seen under the map along the streets in play and round the site (x), and away from them (y).
@export var map_hues: Vector2 = Vector2(1.0, 0.8)
## Under the map the light follows the game: away from the streets in play and the site the city is so much darker, in those streets and round it so much brighter, and so warm. It is so much
## lighter round our places and so much redder round the site in their last turn; how far each reaches (metres), and how much of the red comes and goes.
@export_range(0.0, 1.0) var floor_away: float = 0.38
@export var floor_warm: Color = Color("#ff9a45")
@export var floor_warmth: float = 3.6
@export var floor_play: float = 1.9
@export var floor_site_reach: float = 330.0
## Our other places have so much of the light the site has.
@export_range(0.0, 1.0) var floor_others: float = 0.6
@export var floor_ours: float = 2.2
@export var floor_alarm: float = 4.5
## In their last turn the city has so much less light, and keeps its colours.
@export_range(0.0, 1.0) var floor_last: float = 0.25
@export var floor_play_reach: float = 120.0
@export var floor_ours_reach: float = 210.0
@export var floor_alarm_reach: float = 460.0
@export_range(0.0, 1.0) var floor_beat: float = 0.45
@export var trap_px: float = 19.0
@export var slot_px: float = 9.0
@export var site_px: float = 24.0
## The site they come for is so many times as large.
@export var site_big: float = 1.8
@export var beacon_px: float = 74.0
@export var barrier_px: float = 40.0
## Seconds a unit takes to walk one step, and a combo's name stays: the first time in a campaign, later, again in the same raid.
@export var step_seconds: float = 0.45
## The double arrow at STEP, which can be held down (px, degrees, from the sticker's middle in shares of its size); how small STEP is while it runs, and how long it takes to go in (seconds).
@export var run_on_px: float = 14.0
@export var run_on_tilt: float = 6.0
@export var run_on_at: Vector2 = Vector2(0.4, -0.33)
@export var run_on_pressed: float = 0.92
@export var run_on_seconds: float = 0.08
@export var name_seconds: PackedFloat32Array = PackedFloat32Array([1.7, 1.2, 0.9])
## When several combos land at once this one is named: the first of these that is there. MUTINY says more than BLIND PANIC, CRUSH than the
## roadblock under it.
@export var name_order: Array[StringName] = [&"MUTINY", &"BLIND PANIC", &"CRUSH", &"ROADBLOCK FOR GOOD", &"BACKFIRE", &"FLASHOVER", &"SPILL", &"WIPEOUT", &"STAMPEDE", &"BOOMERANG", &"BUSY HANDS", &"MARKET DAY"]
## The reach of one corner's effect on the ground.
@export var effect_radius: float = 62.0
## A fire lights the walls this many times as far as it burns.
## How far the fire at a raid's end lights the street (metres).
@export var pyre_light: float = 190.0
@export var fire_light: float = 1.55
@export var fire_strength: float = 0.8
## The crew's classes on the board -> their beacon art (tools/art_pipeline/raid/bake_crew_beacons.py).
@export var beacon_of: Dictionary[StringName, StringName] = {&"GUNNER": &"gunner", &"SAPPER": &"sapper", &"HACKER": &"hacker", &"FIXER": &"fixer"}
## Whose accent each class wears (Palette.class_accent) until the old classes go.
@export var beacon_hue: Dictionary[StringName, StringName] = {&"GUNNER": &"breaker", &"SAPPER": &"wrecker", &"HACKER": &"ghost", &"FIXER": &"rigger"}
## The colour an upgrade's sticker wears: of the piece it changes (a trap, BOX a container, WALL roadblocks), pink when it is any piece.
@export var upgrade_of: Dictionary[StringName, StringName] = {&"STICKY": &"FOAM", &"BONFIRE": &"FIRE", &"LOOSE": &"WALL", &"DOOR": &"JAM", &"PASS": &"ORDERS", &"NIGHT": &"DARK", &"MINUTE": &"WALL", &"LIFT": &"BOX", &"TALK": &"ORDERS", &"GLUE": &"FOAM", &"GAS": &"FIRE", &"LIGHTS": &"DARK", &"ROADS": &"WALL"}
## How far the city steps back behind the pick and the page of combos.
@export_range(0.0, 1.0) var panel_shade: float = 0.68
## The corporation whose papers and hue the raid wears until the campaign says which one raids.
@export var corporation: StringName = &"solace"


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


## The colour of upgrade `id`'s sticker.
func piece_color(kind: String) -> Color:
	match kind:
		"DOUBLE":
			return upgrade_color(&"DOUBLE")
		"WIRE":
			return upgrade_color(&"WIRES")
		"YARD":
			return box_color.lightened(0.25)
		"REROUTE":
			return Palette.HEAT_FLAGGED
	return trap_color(kind)


func upgrade_color(id: StringName) -> Color:
	match upgrade_of.get(id, &""):
		&"":
			return Palette.STICKER_FILL_PINK[0]
		&"WALL":
			return border
		&"BOX":
			return box_color.lightened(0.25)
		var trap:
			return trap_color(String(trap))


## What is wrong with these numbers, by name (empty when all is well).
func validate() -> Array[String]:
	var out: Array[String] = []
	for key in ["ground", "building", "roof_line", "window_light"]:
		if (get(key) as PackedColorArray).size() != ZONES:
			out.append("%s: one colour each for corp ground, the DMZ and yours" % key)
	for key in ["metre", "distance", "far_fall", "plan_half", "unit_px", "trap_px", "site_px", "step_seconds", "effect_radius"]:
		if float(get(key)) <= 0.0:
			out.append("%s: must be more than 0" % key)
	var named := {}
	for q in shot_files:
		out.append_array(RaidBoardCues.faults(q.lists))
		for key: StringName in q.lists.keys() + q.numbers.keys():
			if named.has(key):
				out.append("%s: it stands in two shot files" % key)
			named[key] = true
	return out


## Whether there is a cue list `key`.
func has_list(key: StringName) -> bool:
	return shot_files.any(func(q: RaidShotsData) -> bool: return q.lists.has(key))


## Cue list `key` (empty: there is none).
func list(key: StringName) -> Array:
	for q in shot_files:
		if q.lists.has(key):
			return q.lists[key]
	return []


## Number `key` of a sequence.
func number(key: StringName) -> float:
	for q in shot_files:
		if q.numbers.has(key):
			return q.numbers[key]
	push_error("No number %s in content/config/raid_shots" % key)
	return 0.0


# --- the sequence of an event (camera, timing, marks) ---------------------------------------
@export_group("Shots")
## The cue lists of the sequences and their numbers, a file for each builder (RaidShotsData).
@export var shot_files: Array[RaidShotsData] = []
## A step in which nobody walks lasts this long (seconds).
@export var tick_seconds: float = 0.6
## One beat of a site's sign: how long (seconds), and by how much of its size.
@export var beat_seconds: float = 0.15
@export var beat_by: float = 0.22
## Where the column's way changed: the wrong part is wiped in so many seconds, then the right one written.
@export var route_wipe: float = 0.12
@export var route_write: float = 0.28
## In how many seconds the city steps back for a cue, and comes back.
@export var hush_in: float = 0.2
@export var hush_out: float = 0.6
## Seconds from the first unit a combo reaches to its name, from the name to the pencil's loop, from any later unit to its own loop, and how long the
## last loop is up at least.
@export var name_after: float = 0.3
## A unit has come to rest so long (seconds) after it is reached, when nobody knows better: thrown, on its feet again, still.
@export var settle_seconds: float = 0.38
@export var loop_after: float = 0.25
@export var loop_next: float = 0.1
@export var loop_stay: float = 0.6
## A loop down in the street is so thin (share of a pencil's width), stands so long (seconds) and then goes back to so much of itself in so many seconds.
@export_range(0.1, 1.0) var loop_thin: float = 0.55
@export var loop_stands: float = 0.5
@export_range(0.0, 1.0) var loop_rest: float = 0.4
@export var loop_fades: float = 0.25
## The blow stays at its height while its name stands: from so long (seconds) before the name until so long before it goes, its light and its sparks go on
## at so much of their pace once they are so old (share of their life).
@export var peak_from: float = 0.35
@export var peak_ends: float = 0.15
@export_range(0.0, 1.0) var peak_pace: float = 0.05
@export_range(0.0, 1.0) var peak_age: float = 0.3
## The flash of a blow goes so many times as fast once its name is due: it is over before the name is read.
@export_range(1.0, 5.0) var flash_goes: float = 2.0
## The camera waits this long (seconds) for the pencil to be wiped off before it leaves.
@export var wipe_seconds: float = 0.4
## The dark edge under a loop (px at 1080p, more than the wax on each side).
@export var loop_edge: float = 3.5
## A trap's sticker lying on the road, seen from down there: half its side (metres), and how it is turned (radians).
@export var flat_sticker: float = 13.0
@export var flat_turn: float = 0.14
## Its light once somebody stands on it (they are brighter), how much more it gets for a blink as somebody sets foot on it, and for how long (seconds).
@export var flat_light: float = 0.72
@export var glint: float = 0.3
@export var glint_seconds: float = 0.22
## STEP while a frame plays (share of its strength), how fast it goes there (seconds), and how long nothing plays before it is slapped on again.
@export_range(0.0, 1.0) var go_rest: float = 0.35
@export var go_fade: float = 0.15
@export var go_back: float = 0.05
