class_name NetrunInteriorProps
extends RefCounted
## N3D spike 7 (A-217): the interior sets the combat-backdrop kit had no example for (the vault, the cache, the
## terminal ops room, the loot store, the utility room by the sewer), made in the kit's own module language
## (NetrunCutawayCtx: u across, v depth from the front, z up, metres; the kit's palette names) so they sit with the
## ported props (NetrunCutawayProps). Distinct silhouettes at overview: a round vault door, deposit walls, cages,
## pallets, operator desks, pumps and manifolds. No figure anywhere (A-213).

## Footprint (cells across, deep) and height (m), as NetrunCutawayProps.CAT.
const CAT: Dictionary = {
	"vault_door": [2, 1, 2.6], "deposit_wall": [3, 1, 2.4], "strongbox": [1, 1, 1.2], "cash_cart": [1, 1, 1.1],
	"cage_locker": [2, 1, 2.3], "pallet_stack": [1, 1, 1.4], "drum_rack": [2, 1, 1.6],
	"op_desk": [3, 1, 1.5], "server_tower": [1, 1, 2.0], "wall_screens": [3, 1, 2.3],
	"bin_shelf": [3, 1, 2.2], "parts_bin": [1, 1, 0.9],
	"pump": [2, 1, 1.3], "manifold": [3, 1, 2.2], "breaker_panel": [2, 1, 2.0], "pressure_tank": [1, 1, 2.2],
	"foliage_pot": [2, 1, 0.9],
	# A-220 (full coverage): the props of every generated kind's own sets
	"router_core": [2, 1, 2.6], "fibre_wall": [3, 1, 2.2], "switch_stack": [2, 1, 2.3],
	"parcel_sorter": [3, 1, 2.4], "roll_cage": [1, 1, 1.6], "pigeonhole_wall": [3, 1, 2.2], "conveyor": [3, 1, 0.9],
	"locker_bank": [3, 1, 2.2],
	"gantry_hoist": [3, 1, 2.5], "workbench": [3, 1, 1.0], "tool_wall": [3, 1, 2.1], "drill_press": [1, 1, 1.5],
	"lathe": [3, 1, 1.3],
	"bulkhead_door": [2, 1, 2.5], "rail_cart": [2, 1, 1.0], "cable_drum": [1, 1, 1.2], "signal_cabinet": [2, 1, 2.2],
	"pipe_bundle": [3, 1, 0.8],
	"clean_hood": [3, 1, 2.3],
	"mainframe_bank": [4, 1, 2.6], "tape_library": [3, 1, 2.3], "cryo_core": [2, 2, 2.6],
	"cold_aisle": [3, 1, 2.6],
	# A-220 fix: the server room's and the bio lab's heroes, reshaped to fit a game room (the ported core_tower 3.3 m
	# and helix_tank 3.2 m never spawned under the 3.0 m storey)
	"core_tower_low": [2, 2, 2.6], "helix_tank_low": [2, 2, 2.6],
}


## Builds prop `name` into `c` (false when it is not one of these).
static func build(c: NetrunCutawayCtx, name: String) -> bool:
	match name:
		"vault_door":
			p_vault_door(c)
		"deposit_wall":
			p_deposit_wall(c)
		"strongbox":
			p_strongbox(c)
		"cash_cart":
			p_cash_cart(c)
		"cage_locker":
			p_cage_locker(c)
		"pallet_stack":
			p_pallet_stack(c)
		"drum_rack":
			p_drum_rack(c)
		"op_desk":
			p_op_desk(c)
		"server_tower":
			p_server_tower(c)
		"wall_screens":
			p_wall_screens(c)
		"bin_shelf":
			p_bin_shelf(c)
		"parts_bin":
			p_parts_bin(c)
		"pump":
			p_pump(c)
		"manifold":
			p_manifold(c)
		"breaker_panel":
			p_breaker_panel(c)
		"pressure_tank":
			p_pressure_tank(c)
		"foliage_pot":
			p_foliage_pot(c)
		"router_core":
			p_router_core(c)
		"fibre_wall":
			p_fibre_wall(c)
		"switch_stack":
			p_switch_stack(c)
		"parcel_sorter":
			p_parcel_sorter(c)
		"roll_cage":
			p_roll_cage(c)
		"pigeonhole_wall":
			p_pigeonhole_wall(c)
		"conveyor":
			p_conveyor(c)
		"locker_bank":
			p_locker_bank(c)
		"gantry_hoist":
			p_gantry_hoist(c)
		"workbench":
			p_workbench(c)
		"tool_wall":
			p_tool_wall(c)
		"drill_press":
			p_drill_press(c)
		"lathe":
			p_lathe(c)
		"bulkhead_door":
			p_bulkhead_door(c)
		"rail_cart":
			p_rail_cart(c)
		"cable_drum":
			p_cable_drum(c)
		"signal_cabinet":
			p_signal_cabinet(c)
		"pipe_bundle":
			p_pipe_bundle(c)
		"clean_hood":
			p_clean_hood(c)
		"mainframe_bank":
			p_mainframe_bank(c)
		"tape_library":
			p_tape_library(c)
		"cryo_core":
			p_cryo_core(c)
		"cold_aisle":
			p_cold_aisle(c)
		"core_tower_low":
			p_core_tower_low(c)
		"helix_tank_low":
			p_helix_tank_low(c)
		_:
			return false
	return true


## The vault's round door, standing open a crack in its frame: a thick disc with a lit seam, the wheel, the bolts.
static func p_vault_door(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.6, 0.0, 2.0, 0.4, 2.6, "metal_dd")
	c.box(0.05, 0.55, 0.1, 1.9, 0.05, 2.4, "metal_d")
	c.cyl(1.0, 0.45, 0.25, 0.95, 0.12, "metal", 16, false, true, 1.0, -1.0)
	c.box(0.12, 0.42, 0.25, 1.76, 0.04, 0.04, "amber", true)
	for i in 8:
		var a: float = TAU * float(i) / 8.0
		c.box(1.0 + 0.78 * cos(a) - 0.06, 0.3, 1.2 + 0.78 * sin(a) - 0.06, 0.12, 0.12, 0.12, "metal_d")
	c.box(0.55, 0.28, 1.15, 0.9, 0.08, 0.1, "metal_d")
	c.box(0.95, 0.28, 0.75, 0.1, 0.08, 0.9, "metal_d")
	c.led(0.8, 0.26, 2.1, 0.4, 0.03, 0.06, "pink")


## A wall of safe-deposit boxes: a grid of small doors, a few open (amber light inside), a lit index strip.
static func p_deposit_wall(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.3, 0.0, 3.0, 0.7, 2.4, "metal_d")
	for i in 7:
		for j in 6:
			var open: bool = (i * 5 + j * 3) % 7 == 0
			c.box(0.08 + i * 0.41, 0.26 if not open else 0.4, 0.15 + j * 0.37, 0.36, 0.05, 0.31, "metal" if not open else "amber", open)
	c.led(0.1, 0.25, 2.28, 2.8, 0.03, 0.06, "cyan")


## A strongbox on a plinth, its keypad lit.
static func p_strongbox(c: NetrunCutawayCtx) -> void:
	c.box(0.1, 0.15, 0.0, 0.8, 0.7, 0.25, "metal_dd")
	c.box(0.15, 0.2, 0.25, 0.7, 0.6, 0.85, "metal")
	c.box(0.6, 0.17, 0.6, 0.15, 0.03, 0.2, "lime", true)
	c.box(0.25, 0.17, 0.75, 0.25, 0.03, 0.06, "metal_d")


## A cash cart with bundles (no money words: coloured blocks).
static func p_cash_cart(c: NetrunCutawayCtx) -> void:
	c.box(0.1, 0.1, 0.12, 0.8, 0.8, 0.6, "metal_d")
	c.box(0.1, 0.1, 0.72, 0.8, 0.8, 0.05, "metal")
	for k in 6:
		c.box(0.15 + float(k % 3) * 0.24, 0.2 + float(k / 3) * 0.3, 0.77, 0.2, 0.25, 0.12 + 0.05 * float(k % 2), "lime_d")
	for k in 4:
		c.cyl(0.18 + 0.64 * float(k % 2), 0.18 + 0.64 * float(k / 2), 0.0, 0.07, 0.12, "metal_dd", 6, false, true, 1.0, -1.0)


## A mesh cage locker (the cache): a frame, bars, crates inside, a lit padlock.
static func p_cage_locker(c: NetrunCutawayCtx) -> void:
	c.box(0.05, 0.2, 0.0, 1.9, 0.8, 0.06, "metal_d")
	c.box(0.2, 0.4, 0.06, 0.7, 0.55, 0.6, "wood")
	c.box(1.0, 0.45, 0.06, 0.8, 0.5, 0.9, "wood_l")
	c.box(0.3, 0.45, 0.66, 0.5, 0.45, 0.4, "paper")
	for i in 11:
		c.box(0.05 + i * 0.185, 0.15, 0.0, 0.03, 0.03, 2.25, "metal")
	for j in 3:
		c.box(0.05, 0.15, 0.6 + j * 0.75, 1.9, 0.03, 0.04, "metal")
	c.box(0.05, 0.15, 2.25, 1.9, 0.85, 0.05, "metal_d")
	c.box(0.95, 0.11, 1.1, 0.1, 0.04, 0.12, "amber", true)


## A pallet stacked with wrapped boxes.
static func p_pallet_stack(c: NetrunCutawayCtx) -> void:
	c.box(0.05, 0.05, 0.0, 0.9, 0.9, 0.14, "wood")
	c.box(0.1, 0.1, 0.14, 0.8, 0.8, 0.5, "wood_l")
	c.box(0.12, 0.12, 0.64, 0.76, 0.76, 0.45, "paper")
	c.box(0.2, 0.2, 1.09, 0.5, 0.5, 0.3, "wood_l")
	c.led(0.3, 0.08, 0.3, 0.4, 0.02, 0.05, "cyan")


## A rack of drums on their sides.
static func p_drum_rack(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.1, 0.0, 2.0, 0.8, 0.08, "metal_d")
	c.box(0.0, 0.1, 0.8, 2.0, 0.8, 0.06, "metal_d")
	for x in [0.05, 1.9]:
		c.box(x, 0.1, 0.0, 0.05, 0.8, 1.6, "metal")
	for k in 4:
		var col: String = ["teal", "amber", "teal_d", "pink_d"][k]
		c.cyl(0.5 + float(k % 2), 0.5, 0.08 + float(k / 2) * 0.78, 0.33, 0.68, col, 10, false, true, 1.0, -1.0)
		c.led(0.35 + float(k % 2), 0.15, 0.4 + float(k / 2) * 0.78, 0.3, 0.02, 0.05, "lime")


## The terminal ops desk: a long desk, three screens on arms, a keyboard strip, a backless stool tucked under it
## (spike 8b, A-213: a chair back above the desk top read as a seated figure).
static func p_op_desk(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.35, 0.0, 3.0, 0.65, 0.76, "metal_d")
	c.box(-0.05, 0.3, 0.76, 3.1, 0.75, 0.07, "metal")
	for i in 3:
		c.box(0.2 + i * 0.95, 0.75, 0.83, 0.85, 0.07, 0.55, "metal_dd")
		c.screen(0.25 + i * 0.95, 0.75, 0.9, 0.75, 0.42, ["cyan", "lime", "pink"][i])
	c.led(0.3, 0.4, 0.83, 2.4, 0.15, 0.02, "cyan")
	c.box(1.3, 0.05, 0.0, 0.4, 0.4, 0.42, "pink_d")
	c.box(1.25, 0.0, 0.42, 0.5, 0.5, 0.06, "pink")


## A tower case with a lit front.
static func p_server_tower(c: NetrunCutawayCtx) -> void:
	c.box(0.15, 0.1, 0.0, 0.7, 0.8, 1.9, "metal_d")
	for j in 6:
		c.led(0.25, 0.08, 0.25 + j * 0.27, 0.5, 0.02, 0.06, ["lime", "cyan", "white"][j % 3])
	c.box(0.15, 0.1, 1.9, 0.7, 0.8, 0.08, "metal")


## A wall of screens on a frame.
static func p_wall_screens(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.8, 0.9, 3.0, 0.15, 1.4, "metal_dd")
	for i in 3:
		for j in 2:
			c.screen(0.08 + i * 0.98, 0.8, 0.98 + j * 0.66, 0.9, 0.58, ["cyan", "lime", "amber", "pink"][(i + j * 2) % 4])
	c.box(1.4, 0.85, 0.0, 0.2, 0.1, 0.9, "metal")


## A tall shelf of parts bins (the loot store).
static func p_bin_shelf(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.3, 0.0, 3.0, 0.7, 2.15, "metal_d")
	for j in 5:
		c.box(0.03, 0.28, 0.08 + j * 0.42, 2.94, 0.06, 0.05, "metal")
		for i in 6:
			var col: String = ["amber", "cyan_d", "pink_d", "lime_d", "teal", "paper"][(i + j * 2) % 6]
			c.box(0.1 + i * 0.48, 0.22, 0.13 + j * 0.42, 0.42, 0.25, 0.26, col)
	c.led(0.1, 0.26, 2.05, 2.8, 0.03, 0.05, "lime")


## A low parts bin on the floor.
static func p_parts_bin(c: NetrunCutawayCtx) -> void:
	c.box(0.1, 0.15, 0.0, 0.8, 0.7, 0.55, "teal_d")
	c.box(0.15, 0.2, 0.55, 0.7, 0.6, 0.18, "metal")
	c.box(0.2, 0.25, 0.73, 0.3, 0.3, 0.12, "amber")


## A pump on its skid: the motor drum, the volute, a flange, a status lamp.
static func p_pump(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.1, 0.0, 2.0, 0.8, 0.15, "metal_d")
	c.cyl(0.6, 0.5, 0.15, 0.38, 0.8, "teal", 12, false, true, 1.0, -1.0)
	c.cyl(1.4, 0.5, 0.15, 0.3, 0.6, "metal", 10, false, true, 1.0, -1.0)
	c.cyl(1.4, 0.5, 0.75, 0.12, 0.55, "metal_d", 8, false, true, 1.0, -1.0)
	c.box(0.2, 0.08, 0.95, 0.12, 0.03, 0.12, "lime", true)


## A pipe manifold on the wall: three risers, a header, valve wheels.
static func p_manifold(c: NetrunCutawayCtx) -> void:
	for i in 3:
		var col: String = ["teal", "amber", "metal"][i]
		c.cyl(0.4 + i * 1.1, 0.75, 0.0, 0.12, 2.2, col, 8, false, true, 1.0, -1.0)
		c.cyl(0.4 + i * 1.1, 0.55, 1.1, 0.2, 0.05, "pink_d", 8, false, true, 1.0, -1.0)
	c.box(0.1, 0.62, 1.9, 2.8, 0.25, 0.25, "metal_d")
	c.led(0.2, 0.6, 1.55, 0.3, 0.02, 0.06, "amber")


## A breaker panel: cabinet doors, a lit mimic diagram (lines, never words), a warning strip.
static func p_breaker_panel(c: NetrunCutawayCtx) -> void:
	c.box(0.05, 0.55, 0.0, 1.9, 0.45, 1.95, "metal")
	c.box(0.1, 0.52, 0.2, 0.85, 0.03, 1.6, "metal_d")
	c.box(1.05, 0.52, 0.2, 0.85, 0.03, 1.6, "metal_d")
	for j in 4:
		c.led(0.2, 0.5, 0.5 + j * 0.3, 0.6, 0.02, 0.04, ["lime", "cyan", "amber", "lime"][j])
	c.box(1.15, 0.5, 1.2, 0.6, 0.02, 0.45, "cyan_d", true)
	c.box(0.05, 0.5, 1.95, 1.9, 0.05, 0.08, "amber")


## A pressure tank on legs with its gauge.
static func p_pressure_tank(c: NetrunCutawayCtx) -> void:
	for k in 3:
		c.box(0.2 + float(k) * 0.28, 0.45, 0.0, 0.06, 0.06, 0.4, "metal_d")
	c.cyl(0.5, 0.5, 0.4, 0.4, 1.6, "teal_d", 12, false, true, 1.0, -1.0)
	c.cyl(0.5, 0.5, 2.0, 0.25, 0.15, "metal", 10, false, true, 1.0, -1.0)
	c.cyl(0.5, 0.08, 1.2, 0.1, 0.04, "white", 8, true, true, 0.8, -1.0)


## The lobby's greenery (spike 8b, A-213): a long low planter bed with one trimmed hedge, wider than it is tall,
## so no read as a seated or hunched figure (spike 8's single pot of stacked blobs did, behind a desk).
static func p_foliage_pot(c: NetrunCutawayCtx) -> void:
	c.box(0.1, 0.25, 0.0, 1.8, 0.6, 0.4, "slab")
	c.box(0.06, 0.21, 0.4, 1.88, 0.68, 0.05, "slab_d")
	c.box(0.14, 0.29, 0.44, 1.72, 0.52, 0.02, "soil")
	# one trimmed hedge: a low mass, then wide flat-topped caps that overlap into one top line (separate round mounds
	# read as a row of heads); the tops stay between 0.8 and 0.9 m
	c.box(0.16, 0.3, 0.46, 1.68, 0.5, 0.26, "lime_dd")
	var caps: Array = [[0.42, 0.55, 0.3, 0.16, "lime_dd"], [0.86, 0.5, 0.32, 0.2, "teal"], [1.22, 0.56, 0.3, 0.14, "lime_dd"],
		[1.56, 0.52, 0.28, 0.18, "teal"]]
	for m: Array in caps:
		c.cyl(float(m[0]), float(m[1]), 0.68, float(m[2]), float(m[3]), String(m[4]), 7, false, true, 1.0, float(m[2]) * 0.75)


# ---- A-220 (full coverage): the sets of every generated kind (router, courier hall, workshop, tunnel room, lab,
# mainframe, server rack), in the same module language. Big, distinct silhouettes at overview; no figure, no cone, no
# tree (A-213); anything in front of a worktop stays under a stool's height.

## The router's core: a tall switch chassis, line cards with port LEDs, fibre loops dropping to a floor duct.
static func p_router_core(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.4, 0.0, 2.0, 0.6, 0.12, "metal_dd")
	c.box(0.1, 0.45, 0.12, 1.8, 0.5, 2.35, "metal_d")
	for j in 7:
		c.box(0.18, 0.42, 0.3 + j * 0.3, 1.64, 0.04, 0.2, "metal")
		c.led(0.24, 0.4, 0.36 + j * 0.3, 0.9 if j % 2 == 0 else 0.6, 0.02, 0.04, ["cyan", "lime", "pink"][j % 3])
	for k in 4:
		c.box(0.3 + k * 0.42, 0.38, 0.12, 0.05, 0.05, 0.2 + 0.25 * float(k % 2), "amber")
	c.box(0.05, 0.4, 2.47, 1.9, 0.6, 0.1, "metal")


## A fibre patch wall: a frame of patch panels with cords in bands.
static func p_fibre_wall(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.75, 0.0, 3.0, 0.25, 2.2, "metal_dd")
	for j in 5:
		c.box(0.1, 0.7, 0.3 + j * 0.38, 2.8, 0.05, 0.16, "metal_d")
		c.led(0.15, 0.68, 0.36 + j * 0.38, 2.7, 0.02, 0.03, ["cyan", "amber", "lime", "cyan", "pink"][j])
	for i in 6:
		c.box(0.25 + i * 0.47, 0.62, 0.2, 0.06, 0.06, 1.7, ["teal", "amber", "pink_d"][i % 3])


## A short stack of switches on a cabinet, a cable ladder rising to the ceiling tray.
static func p_switch_stack(c: NetrunCutawayCtx) -> void:
	c.box(0.1, 0.3, 0.0, 1.2, 0.7, 1.0, "metal_d")
	for j in 4:
		c.box(0.15, 0.32, 1.0 + j * 0.22, 1.1, 0.6, 0.18, "metal" if j % 2 == 0 else "metal_d")
		c.led(0.2, 0.3, 1.06 + j * 0.22, 0.7, 0.02, 0.04, "lime" if j % 2 == 0 else "cyan")
	c.box(1.45, 0.7, 0.0, 0.4, 0.08, 2.3, "metal")
	for j in 6:
		c.box(1.45, 0.66, 0.2 + j * 0.36, 0.4, 0.06, 0.04, "metal_d")


## The courier hall's sorter: a frame of chutes over a long bin row, a lit status bar.
static func p_parcel_sorter(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.2, 0.0, 3.0, 0.8, 0.7, "metal_d")
	for x: float in [0.0, 1.45, 2.9]:
		c.box(x, 0.3, 0.0, 0.1, 0.1, 2.4, "metal")
	c.box(0.0, 0.3, 2.3, 3.0, 0.6, 0.1, "metal")
	for i in 5:
		c.box(0.12 + i * 0.57, 0.35, 1.0 + 0.12 * float(i % 2), 0.5, 0.5, 0.08, "teal_d")
		c.box(0.15 + i * 0.57, 0.25, 0.72, 0.45, 0.6, 0.25, ["paper", "wood_l", "paper", "wood", "paper"][i])
	c.led(0.2, 0.28, 2.15, 2.6, 0.02, 0.05, "amber")


## A wheeled roll cage half full of parcels.
static func p_roll_cage(c: NetrunCutawayCtx) -> void:
	c.box(0.1, 0.1, 0.1, 0.8, 0.8, 0.06, "metal_d")
	for k in 4:
		c.box(0.1 + 0.75 * float(k % 2), 0.1 + 0.75 * float(k / 2), 0.1, 0.05, 0.05, 1.45, "metal")
	for j in 4:
		c.box(0.1, 0.1, 0.4 + j * 0.3, 0.8, 0.03, 0.03, "metal")
	c.box(0.18, 0.2, 0.16, 0.6, 0.6, 0.35, "wood_l")
	c.box(0.22, 0.25, 0.51, 0.45, 0.5, 0.3, "paper")
	for k in 4:
		c.cyl(0.15 + 0.7 * float(k % 2), 0.15 + 0.7 * float(k / 2), 0.0, 0.05, 0.1, "metal_dd", 6)


## A wall of pigeonholes, some holding parcels, a lit label rail (colour, never words).
static func p_pigeonhole_wall(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.7, 0.0, 3.0, 0.3, 2.2, "wood")
	for i in 6:
		for j in 5:
			var full: bool = (i * 3 + j * 5) % 4 != 0
			c.box(0.06 + i * 0.49, 0.66, 0.1 + j * 0.42, 0.44, 0.04, 0.36, "wood_l" if full else "metal_dd")
	c.led(0.1, 0.64, 2.1, 2.8, 0.02, 0.04, "cyan")


## A low belt conveyor on legs with a few parcels riding it.
static func p_conveyor(c: NetrunCutawayCtx) -> void:
	for x: float in [0.1, 1.45, 2.8]:
		c.box(x, 0.3, 0.0, 0.08, 0.4, 0.6, "metal_d")
	c.box(0.0, 0.25, 0.6, 3.0, 0.5, 0.12, "metal")
	c.box(0.0, 0.27, 0.72, 3.0, 0.46, 0.02, "dark")
	for i in 3:
		c.box(0.3 + i * 0.95, 0.32, 0.74, 0.4, 0.35, 0.16 + 0.05 * float(i % 2), "paper" if i != 1 else "wood_l")
	c.led(2.7, 0.23, 0.66, 0.2, 0.02, 0.04, "lime")


## A bank of parcel lockers: small doors in a grid, a keypad column with a lit screen.
static func p_locker_bank(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.6, 0.0, 3.0, 0.4, 2.2, "metal_d")
	for i in 5:
		for j in 4:
			if i == 2:
				continue
			c.box(0.08 + i * 0.58, 0.56, 0.1 + j * 0.52, 0.52, 0.04, 0.46, "teal_d" if (i + j) % 3 != 0 else "metal")
	c.box(1.25, 0.56, 0.9, 0.5, 0.04, 0.6, "metal_dd")
	c.screen(1.3, 0.56, 1.1, 0.4, 0.3, "amber")


## The workshop's gantry hoist: a portal frame (2.45 m, under a game room's head), a beam, a trolley and a chain block
## over a machine skid.
static func p_gantry_hoist(c: NetrunCutawayCtx) -> void:
	for x: float in [0.0, 2.85]:
		c.box(x, 0.4, 0.0, 0.15, 0.3, 2.3, "amber")
		c.box(maxf(x - 0.1, 0.0), 0.3, 0.0, 0.35, 0.5, 0.08, "metal_dd")
	c.box(0.0, 0.42, 2.3, 3.0, 0.26, 0.15, "amber")
	c.box(1.2, 0.38, 2.12, 0.4, 0.34, 0.18, "metal_d")
	c.box(1.37, 0.52, 1.35, 0.06, 0.06, 0.77, "metal")
	c.box(1.15, 0.42, 1.12, 0.5, 0.26, 0.23, "metal_dd")
	c.box(0.9, 0.2, 0.0, 1.2, 0.8, 0.5, "metal_d")
	c.led(0.15, 0.38, 1.8, 0.05, 0.02, 0.3, "pink")


## A heavy workbench: a thick top, a vice, drawer banks; nothing in front of it.
static func p_workbench(c: NetrunCutawayCtx) -> void:
	c.box(0.05, 0.3, 0.0, 0.6, 0.65, 0.85, "metal_d")
	c.box(2.35, 0.3, 0.0, 0.6, 0.65, 0.85, "metal_d")
	c.box(0.0, 0.25, 0.85, 3.0, 0.75, 0.1, "wood")
	c.box(0.3, 0.3, 0.95, 0.3, 0.3, 0.12, "metal")
	c.box(1.3, 0.5, 0.95, 0.6, 0.35, 0.05, "teal_d")
	c.led(2.5, 0.28, 0.6, 0.3, 0.02, 0.04, "amber")


## A pegboard tool wall: the board, tool shapes as bars, a shelf, a lit strip.
static func p_tool_wall(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.85, 0.6, 3.0, 0.15, 1.5, "wood_l")
	for i in 9:
		c.box(0.15 + i * 0.32, 0.8, 0.8 + 0.25 * float(i % 3), 0.06, 0.05, 0.45 + 0.1 * float(i % 2), ["metal", "pink_d", "metal_d"][i % 3])
	c.box(0.0, 0.6, 1.9, 3.0, 0.4, 0.06, "metal_d")
	c.box(0.2, 0.62, 1.96, 0.6, 0.3, 0.14, "teal_d")
	c.led(0.1, 0.78, 2.05, 2.8, 0.02, 0.04, "lime")


## A drill on its tool cabinet, rebuilt for A-213: the machine body sits straight on the cabinet and is as wide as it
## (no column, no head on a neck), the spindle a short stub under its front; 1.5 m in all.
static func p_drill_press(c: NetrunCutawayCtx) -> void:
	c.box(0.08, 0.25, 0.0, 0.84, 0.7, 0.95, "metal_d")
	for j in 3:
		c.box(0.13, 0.22, 0.12 + j * 0.27, 0.74, 0.03, 0.22, "metal")
	c.box(0.08, 0.3, 0.95, 0.84, 0.65, 0.55, "teal")
	c.box(0.08, 0.28, 1.42, 0.84, 0.67, 0.08, "metal_dd")
	c.box(0.44, 0.24, 0.95, 0.12, 0.06, 0.1, "metal")
	c.led(0.15, 0.28, 1.25, 0.2, 0.02, 0.05, "lime")


## A long lathe: the bed on two plinths, the headstock, the tailstock, a chip tray.
static func p_lathe(c: NetrunCutawayCtx) -> void:
	c.box(0.1, 0.3, 0.0, 0.5, 0.5, 0.8, "metal_d")
	c.box(2.4, 0.3, 0.0, 0.5, 0.5, 0.8, "metal_d")
	c.box(0.0, 0.3, 0.8, 3.0, 0.5, 0.15, "teal_d")
	c.box(0.1, 0.32, 0.95, 0.7, 0.45, 0.35, "teal")
	c.box(2.4, 0.38, 0.95, 0.4, 0.3, 0.25, "teal")
	c.cyl(1.2, 0.55, 1.0, 0.07, 0.2, "metal", 8)
	c.box(0.0, 0.2, 0.0, 3.0, 0.1, 0.1, "metal_dd")
	c.led(0.15, 0.3, 1.2, 0.2, 0.02, 0.04, "amber")


## The tunnel room's bulkhead: a thick square frame, a door ajar with its wheel, hazard bars.
static func p_bulkhead_door(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.6, 0.0, 2.0, 0.4, 2.5, "metal_dd")
	c.box(0.3, 0.55, 0.1, 1.4, 0.05, 2.0, "metal_d")
	c.box(0.35, 0.35, 0.15, 1.1, 0.2, 1.9, "metal")
	c.cyl(0.9, 0.3, 1.1, 0.25, 0.05, "pink_d", 10)
	for j in 4:
		c.box(0.0, 0.56, 0.3 + j * 0.5, 0.25, 0.04, 0.2, "amber")
	c.led(0.4, 0.53, 2.2, 1.2, 0.02, 0.05, "amber")


## A small rail cart on a length of track.
static func p_rail_cart(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.25, 0.0, 2.0, 0.08, 0.06, "metal")
	c.box(0.0, 0.75, 0.0, 2.0, 0.08, 0.06, "metal")
	for i in 5:
		c.box(0.1 + i * 0.42, 0.15, 0.0, 0.15, 0.8, 0.04, "wood")
	c.box(0.3, 0.2, 0.2, 1.4, 0.7, 0.5, "amber")
	c.box(0.35, 0.25, 0.7, 1.3, 0.6, 0.25, "metal_d")
	for k in 4:
		c.cyl(0.45 + 1.1 * float(k % 2), 0.28 + 0.55 * float(k / 2), 0.06, 0.12, 0.14, "metal_dd", 8)


## A cable drum on its stand.
static func p_cable_drum(c: NetrunCutawayCtx) -> void:
	c.box(0.1, 0.2, 0.0, 0.8, 0.6, 0.1, "metal_dd")
	c.box(0.1, 0.45, 0.1, 0.08, 0.1, 0.65, "metal_d")
	c.box(0.82, 0.45, 0.1, 0.08, 0.1, 0.65, "metal_d")
	c.box(0.2, 0.25, 0.25, 0.6, 0.5, 0.9, "wood")
	c.box(0.25, 0.22, 0.4, 0.5, 0.56, 0.6, "pink_d")


## A trackside signal cabinet: two doors, a lit mimic panel (lines, never words).
static func p_signal_cabinet(c: NetrunCutawayCtx) -> void:
	c.box(0.1, 0.5, 0.0, 1.8, 0.5, 2.1, "metal_d")
	c.box(0.15, 0.46, 0.2, 0.8, 0.04, 1.7, "metal")
	c.box(1.05, 0.46, 0.2, 0.8, 0.04, 1.7, "metal")
	c.screen(1.15, 0.46, 1.2, 0.6, 0.4, "lime")
	for j in 3:
		c.led(0.3, 0.44, 0.8 + j * 0.35, 0.4, 0.02, 0.04, ["lime", "amber", "pink"][j])
	c.box(0.1, 0.45, 2.1, 1.8, 0.55, 0.1, "amber")


## A bundle of pipes along the floor on saddles.
static func p_pipe_bundle(c: NetrunCutawayCtx) -> void:
	for x: float in [0.2, 1.45, 2.7]:
		c.box(x, 0.2, 0.0, 0.1, 0.6, 0.3, "metal_dd")
	for k in 3:
		c.box(0.0, 0.25 + k * 0.2, 0.3, 3.0, 0.16, 0.16 + 0.1 * float(k % 2), ["teal", "amber", "metal"][k])
	c.led(1.3, 0.23, 0.5, 0.2, 0.02, 0.04, "amber")


## The lab's clean hood: a glovebox cabinet, a sash, a lit interior, glove ports as short drums.
static func p_clean_hood(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.35, 0.0, 3.0, 0.65, 0.9, "metal_d")
	c.box(0.0, 0.4, 0.9, 3.0, 0.6, 1.1, "white")
	c.box(0.1, 0.35, 0.95, 2.8, 0.04, 0.95, "cyan_d")
	for i in 3:
		c.cyl(0.6 + i * 0.9, 0.33, 1.3, 0.13, 0.04, "metal_dd", 10)
	c.box(0.0, 0.4, 2.0, 3.0, 0.6, 0.3, "metal")
	c.led(0.2, 0.33, 2.1, 2.6, 0.02, 0.05, "cyan")


## The mainframe hall's bank: four tall cabinets, dark tape windows, a lit core strip each.
static func p_mainframe_bank(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.25, 0.0, 4.0, 0.75, 0.12, "metal_dd")
	for i in 4:
		c.box(0.05 + i * 1.0, 0.3, 0.12, 0.9, 0.7, 2.35, "metal_d" if i % 2 == 0 else "metal")
		c.box(0.2 + i * 1.0, 0.27, 1.3, 0.6, 0.03, 0.7, "dark")
		c.led(0.45 + i * 1.0, 0.26, 0.4, 0.1, 0.02, 0.8, ["violet", "cyan", "violet", "cyan"][i])
	c.box(0.0, 0.3, 2.47, 4.0, 0.7, 0.12, "metal_dd")


## A tape library wall: slots of cartridges in rows, a robot rail across, a lit index strip.
static func p_tape_library(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.7, 0.0, 3.0, 0.3, 2.3, "metal_dd")
	for j in 6:
		for i in 10:
			c.box(0.08 + i * 0.29, 0.66, 0.15 + j * 0.34, 0.24, 0.04, 0.26, ["metal", "teal_d", "metal_d"][(i + j) % 3])
	c.box(0.0, 0.55, 1.2, 3.0, 0.1, 0.08, "amber")
	c.box(1.1, 0.5, 1.0, 0.3, 0.15, 0.4, "metal")
	c.led(0.1, 0.64, 2.2, 2.8, 0.02, 0.04, "violet")


## The second mainframe's core: a squat cylinder in a square cage on a plinth, a frost pipe to the cage's lid; 2.6 m
## in all (under a game room's head).
static func p_cryo_core(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.0, 0.0, 2.0, 2.0, 0.15, "metal_dd")
	c.cyl(1.0, 1.0, 0.15, 0.68, 1.75, "teal_d", 14)
	c.cyl(1.0, 1.0, 1.9, 0.78, 0.15, "metal", 14)
	for k in 4:
		c.box(0.1 + 1.7 * float(k % 2), 0.1 + 1.7 * float(k / 2), 0.15, 0.1, 0.1, 2.3, "metal")
	c.box(0.1, 0.1, 2.45, 1.8, 1.8, 0.08, "metal_d")
	c.led(0.6, 0.3, 0.7, 0.8, 0.02, 0.06, "cyan")
	c.cyl(1.0, 1.0, 2.05, 0.12, 0.4, "white", 8)


## The second server room's hero: a contained cold aisle, door panels over the rack faces, a lit roof strip.
static func p_cold_aisle(c: NetrunCutawayCtx) -> void:
	c.box(0.0, 0.3, 0.0, 3.0, 0.7, 2.4, "metal_dd")
	for i in 5:
		c.box(0.1 + i * 0.58, 0.28, 0.1, 0.5, 0.04, 2.1, "metal_d")
		for j in 5:
			c.led(0.15 + i * 0.58, 0.26, 0.3 + j * 0.38, 0.3, 0.02, 0.03, ["cyan", "lime"][(i + j) % 2])
	c.box(0.0, 0.2, 2.4, 3.0, 0.8, 0.2, "metal")
	c.led(0.1, 0.18, 2.42, 2.8, 0.02, 0.05, "cyan")


## The server room's core tower at game height (A-220 fix; the ported core_tower is 3.3 m): a plinth, a square tower
## with its lit front strip and LED rows, a cap and two ring lights, the floor's lit corner trim; 2.6 m in all.
static func p_core_tower_low(c: NetrunCutawayCtx) -> void:
	c.box(0.15, 0.15, 0.0, 1.7, 1.7, 0.3, "metal_d")
	c.box(0.4, 0.4, 0.3, 1.2, 1.2, 1.95, "metal_dd")
	c.box(0.5, 0.37, 0.5, 1.0, 0.04, 1.6, "cyan", true)
	for j in 6:
		c.led(0.55, 0.345, 0.6 + j * 0.25, 0.9, 0.03, 0.06, "white" if j % 2 == 0 else "lime")
	c.box(0.32, 0.32, 2.25, 1.36, 1.36, 0.15, "metal")
	c.cyl(1.0, 1.0, 2.42, 0.85, 0.07, "cyan", 12, true, false)
	c.cyl(1.0, 1.0, 2.54, 0.6, 0.06, "lime", 12, true, false)
	c.box(0.0, 0.0, 0.0, 0.25, 2.0, 0.12, "pink", true)
	c.box(0.0, 0.0, 0.0, 2.0, 0.25, 0.12, "pink", true)


## The bio lab's helix tank at game height (A-220 fix; the ported helix_tank is 3.2 m): a base, the glass cylinder, the
## lit collar, a lid and a hub; the double helix of lit beads inside, shorter; 2.6 m in all.
static func p_helix_tank_low(c: NetrunCutawayCtx) -> void:
	c.cyl(1.0, 1.0, 0.0, 0.95, 0.3, "metal_d", 10)
	c.cyl(1.0, 1.0, 0.3, 0.72, 1.9, "lime_dd", 12, true, false)
	c.cyl(1.0, 1.0, 0.3, 0.99, 0.06, "lime", 12, true, false)
	c.cyl(1.0, 1.0, 2.2, 0.82, 0.25, "metal", 12)
	c.cyl(1.0, 1.0, 2.45, 0.35, 0.15, "metal_d", 8)
	var n: int = 20
	for i in n:
		var t: float = float(i) / float(n - 1)
		var a: float = t * PI * 4.0
		var z: float = 0.45 + t * 1.6
		for side: Array in [[0.0, "pink"], [PI, "lime_p"]]:
			c.box(1.0 + 0.45 * cos(a + float(side[0])) - 0.07, 1.0 + 0.45 * sin(a + float(side[0])) - 0.07, z, 0.15, 0.15, 0.15,
				String(side[1]), true)
	for k in 2:
		c.cyl(0.35 + k * 1.3, 0.2, 0.0, 0.06, 0.35, "metal", 6)
	c.led(0.4, -0.03, 0.15, 1.2, 0.03, 0.07, "lime")
