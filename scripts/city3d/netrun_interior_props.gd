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
