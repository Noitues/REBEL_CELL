class_name CityViewShots
extends RefCounted
## Lab: the states the city view is shown in. Site ids are those of districts.json. `free` = site id -> tier.
## A pose is [city point (metres), metres across the screen, the screen px that point is on].

## At rest every site that is ours or can be taken, and their HQ, stand in this part of the screen (px); it is never closer than this
## (metres across the screen).
const ROOM := Rect2(130, 100, 960, 570)
const LEAST := 7600.0
## A site picked: this much closer, the site this far on its way to that px.
const LEAN := 0.66
const PULL := 0.45
const LEAN_TO := Vector2(640, 340)
## Districts of the ring that can be fought over; everything else is still shut.
const NEAR := [2, 3, 4, 5, 6, 7, 8, 11, 13, 14, 15]
const DRIFT := {"sign": "DRIFT", "cls": "GUNNER", "site": 4, "place": "NORTH MAST"}
const HEX := {"sign": "HEX", "cls": "HACKER", "site": 5, "place": "RAVEN MAST"}
const ROOK := {"sign": "ROOK", "cls": "SAPPER"}
const FLINT := {"sign": "FLINT", "cls": "FIXER"}
const OURS := [1, 2, 3, 4, 5, 8]
const FREE := {6: 1, 7: 2, 11: 1}

const MIX := {"ours": OURS, "free": FREE, "crew": [DRIFT, HEX, ROOK, FLINT], "locked_as": "gone", "at_site": true, "heat": 14}

static var ALL := {
	# the three directions, each alone: between two raids, two crew locked
	"a": {"ours": OURS, "free": FREE, "crew": [DRIFT, HEX, ROOK], "heat": 14, "verb": "JACK IN"},
	"b": {"ours": OURS, "free": FREE, "crew": [DRIFT, HEX, ROOK], "locked_as": "gone", "at_site": true, "heat": 22, "add": 8, "verb": "JACK IN", "dark": 0.35, "beams": false,
		"picked": 6, "go": [1, Vector2(1450, -500), Vector2(2100, -900), 6], "come": [Vector2(-2300, 1500), Vector2(-1700, 700), 8]},
	"c": {"ours": OURS, "free": FREE, "crew": [DRIFT, HEX, _with(ROOK, {"held": true})], "locked_as": "slot", "at_site": true, "heat": 14, "add": 8, "over": 6, "picked": 6, "sticker": ["PISTON GARAGE", 6, Vector2(0, -62)]},
	"mix": MIX,
	# the best of them in the brief's six states
	"s1_start": {"ours": [1], "free": {2: 1, 3: 1, 8: 1}, "crew": [_with(DRIFT, {"site": 0}), _with(HEX, {"site": 0}), ROOK], "locked_as": "gone", "at_site": true, "heat": 0},
	"s2_picked": {"lean": true, "ours": OURS, "free": FREE, "crew": [DRIFT, HEX, _with(ROOK, {"held": true}), FLINT], "locked_as": "gone", "at_site": true, "heat": 14, "add": 8, "picked": 6, "over": 6,
		"held_at": Vector2(52, -70), "sticker": ["PISTON GARAGE", 6, Vector2(-30, -92)], "gives_at": Vector2(-44, 62), "verb": "JACK IN"},
	"s3_crossing": {"ours": OURS, "free": FREE, "crew": [DRIFT, HEX, _with(ROOK, {"held": true}), FLINT], "locked_as": "gone", "at_site": true, "heat": 22, "add": 8, "picked": 6, "over": 6, "held_size": 0.8,
		"held_at": Vector2(34, -44), "sticker": ["PISTON GARAGE", 6, Vector2(0, -72)], "gives_at": Vector2(-52, 58), "verb": "JACK IN", "marked": [8], "come": [Vector2(-2300, 1500), Vector2(-1700, 700), 8], "dark": 0.25},
	"s4_one_left": {"ours": OURS + [6], "free": {7: 2, 11: 1}, "crew": [DRIFT, HEX, _with(ROOK, {"site": 6, "place": "PISTON GARAGE"}), FLINT], "locked_as": "gone", "at_site": true, "heat": 22},
	"s5_after_raid": {"ours": [1, 2, 3, 5, 6, 8], "free": {7: 2, 11: 1}, "gone": [4], "crew": [_with(DRIFT, {"site": 0, "lost": true}), _with(HEX, {"site": 0}), ROOK, FLINT], "locked_as": "gone", "at_site": true, "heat": 30, "hq": 7, "fires": [1, 4]},
	"s6_corp_open": {"ours": [1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 13], "free": {10: 3, 16: 3, 17: 2, 12: 0}, "open": true, "crew": [_with(DRIFT, {"site": 7}), _with(HEX, {"site": 9}), _with(ROOK, {"site": 11}), FLINT, {"sign": "ONYX", "cls": "HACKER"}],
		"locked_as": "gone", "at_site": true, "heat": 82, "hq": 6},
	# frames of the boards
	"b1_hover": _with(MIX, {"hot": 6}),
	"b1_half": _with(MIX, {"lean": true, "by": 0.5, "picked": 6}),
	"b1_end": _with(MIX, {"lean": true, "picked": 6, "sticker": ["PISTON GARAGE", 6, Vector2(-30, -68)], "gives_at": Vector2(0, 50), "add": 8}),
	"b2_carry": _with(MIX, {"lean": true, "picked": 6, "sticker": ["PISTON GARAGE", 6, Vector2(-30, -68)], "gives_at": Vector2(0, 50), "add": 8, "crew": [DRIFT, HEX, _with(ROOK, {"held": true}), FLINT], "held_at": Vector2(520, 500)}),
	"b1_cross": _with(MIX, {"heat": 22, "add": 8, "picked": 6, "sticker": ["PISTON GARAGE", 6, Vector2(0, -72)], "gives_at": Vector2(0, 58), "marked": [8], "come": [Vector2(-2300, 1500), Vector2(-1700, 700), 8], "dark": 0.25}),
	"b2_lift": _with(MIX, {"lean": true, "picked": 6, "sticker": ["PISTON GARAGE", 6, Vector2(-30, -68)], "gives_at": Vector2(0, 50), "add": 8, "crew": [DRIFT, HEX, _with(ROOK, {"held": true}), FLINT], "held_at": Vector2(52, 552)}),
	"g5_market": _with(MIX, {"crew": [DRIFT, HEX], "hq": 7, "market": [["REPAIR", "HQ", 50, false], ["RECRUIT", "RADIO", 80, false], ["IMPLANT", "POWER", 60, false]]}),
	"g5_use": _with(MIX, {"crew": [DRIFT, HEX], "hq": 7, "loop": 1, "market": [["REPAIR", "HQ", 50, true], ["RECRUIT", "RADIO", 80, false], ["IMPLANT", "POWER", 60, false]]}),
	"g5_done": _with(MIX, {"crew": [DRIFT, HEX], "hq": 8, "money": 150, "market": [["REPAIR", "HQ", 50, false], ["RECRUIT", "RADIO", 80, false], ["IMPLANT", "POWER", 60, false]]}),
	"g5_poor": _with(MIX, {"crew": [DRIFT, HEX], "hq": 7, "money": 40, "market": [["REPAIR", "HQ", 50, false], ["RECRUIT", "RADIO", 80, false], ["IMPLANT", "POWER", 60, false]]}),
	"g5_recruit": _with(MIX, {"hq": 8, "crew": [DRIFT, HEX, ROOK, FLINT, {"sign": "ONYX", "cls": "HACKER"}]}),
}


static func _with(p: Dictionary, more: Dictionary) -> Dictionary:
	return p.merged(more, true)
