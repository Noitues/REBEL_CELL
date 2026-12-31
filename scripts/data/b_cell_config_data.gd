class_name BCellConfigData
extends Resource
## PCW1 (designer 2026-11-28): the cell-wide layer's numbers. Doctrine: the /root slots milestones open, the pick size, the milestone
## list; /root damage: the wedges a raid's HQ damage cracks; BENCH talents: a talent with a bench entry gives its effect while its
## operative is benched. Shipped values live in `content/config/b_cell_config.tres`. Read-only at runtime. Only a city-mode campaign
## (the game) plays the doctrine and bench rules; the prototype goldens never do.

const CONFIG_PATH := "res://content/config/b_cell_config.tres"
## Where the doctrine stickers live (game-owned content, not import_b's).
const DOCTRINE_DIR := "res://content/cell_doctrine"
## Milestone kinds ("kind:n"): a site of tier n claimed; n raids on a claimed site held; n hacks extracted (the corp HQ hit);
## n netruns completed.
const MS_TIER := "tier"
const MS_HELD := "held"
const MS_HACK := "hack"
const MS_NETRUNS := "netruns"
const MS_KINDS: Array[String] = [MS_TIER, MS_HELD, MS_HACK, MS_NETRUNS]
## Bench talent effects: each ACTIVE operative gains n XP after a netrun; n credits after a netrun; n /root wedges repaired after a
## netrun (lowest index first).
const BENCH_XP_ACTIVE := "xp_active"
const BENCH_CREDITS := "credits"
const BENCH_REPAIR := "repair"
const BENCH_EFFECTS: Array[String] = [BENCH_XP_ACTIVE, BENCH_CREDITS, BENCH_REPAIR]

static var _shipped: BCellConfigData = null

## The doctrine layer is on (city mode only).
@export var doctrine_on: bool = true
## Doctrine slots on /root, all open from the start (PHB2); the milestones below each offer a pick.
@export var slots_max: int = 6
## Doctrine stickers offered at a milestone (pick one).
@export var pick_n: int = 3
## The milestones in order ("kind:n", kinds MS_KINDS); each opens a slot and offers a pick.
@export var milestones: PackedStringArray = PackedStringArray(["tier:1", "held:1", "hack:1", "netruns:5", "tier:2", "netruns:10"])
## Levels a won netrun puts into the pool, and the highest level somebody can be given (J2.12 LEVELS_WON, MAX_LEVEL).
@export var levels_won: int = 1
@export var level_max: int = 5
## BENCH talents: talent proto id -> {effect: BENCH_EFFECTS, n: int}.
@export var bench_talents: Dictionary = {}


## The shipped config (loaded once).
static func shipped() -> BCellConfigData:
	if _shipped == null:
		_shipped = load(CONFIG_PATH) as BCellConfigData
	return _shipped


## Problems with this config, empty when it is valid.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if slots_max < 1:
		errors.append("BCellConfigData: slots_max must be 1 or more")
	if pick_n < 1:
		errors.append("BCellConfigData: pick_n must be 1 or more")
	if levels_won < 0 or level_max < 1:
		errors.append("BCellConfigData: levels_won must be 0 or more and level_max 1 or more")
	if milestones.size() > slots_max:
		errors.append("BCellConfigData: more milestones than slots_max")
	for m in milestones:
		var q: PackedStringArray = m.split(":")
		if q.size() != 2 or not MS_KINDS.has(q[0]) or not q[1].is_valid_int() or int(q[1]) < 1:
			errors.append("BCellConfigData: milestone '%s' must be kind:n (kinds %s, n >= 1)" % [m, ", ".join(MS_KINDS)])
	for t in bench_talents:
		var e: Variant = bench_talents[t]
		if not e is Dictionary or not BENCH_EFFECTS.has(String((e as Dictionary).get("effect", ""))) or int((e as Dictionary).get("n", 0)) < 1:
			errors.append("BCellConfigData: bench talent '%s' needs {effect: %s, n >= 1}" % [t, "|".join(BENCH_EFFECTS)])
	return errors
