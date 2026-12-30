class_name FirstnightShots
extends RefCounted
## Lab: the states under the boards of group "firstnight". The start is the browser rules': our HQ and three districts round it, each of
## another kind, three people, Heat 0; the runs on offer lie beside our ground.

## The title's pose, a stand-in (docs/storyboards/SHARED.md): metres across at our HQ, and the px our HQ is on.
const TITLE_WIDE := 2600.0
const TITLE_ON := Vector2(960, 600)
## Degrees it is turned from the city view, so that both our house and their helix are in it.
const TITLE_TURN := 5.0
const CREW: Array[Dictionary] = [{"sign": "DRIFT", "cls": "GUNNER", "site": 0}, {"sign": "HEX", "cls": "HACKER", "site": 0}, {"sign": "ROOK", "cls": "SAPPER", "site": 0}]
const LATER: Array[Dictionary] = [{"sign": "DRIFT", "cls": "GUNNER", "site": 4}, {"sign": "HEX", "cls": "HACKER", "site": 5}, {"sign": "ROOK", "cls": "SAPPER", "site": 0}, {"sign": "FLINT", "cls": "FIXER", "site": 0}]
const OURS: Array[int] = [1, 2, 4, 8]
const FREE: Array[int] = [3, 5, 11]
const CARDS := ["LOOSE", "WIRES", "NIGHT"]

const LOW := {"low": 0.0, "on": [], "bare": true}
const HIGH := {"on": [1, 2, 4, 8]}
const LAMPS := {"on": [1, 2, 4, 8], "free": FREE, "from_home": FREE, "pencil": [["START HERE", 1, Vector2(-90, 94), true, 34]]}
const END := ["END THERE", 12, Vector2(132, -84), false, 34]
const CITY := {"on": [1, 2, 3, 4, 5, 8], "ours": [1, 2, 3, 4, 5, 8], "free": [6, 7, 11], "crew": LATER, "heat": 14, "hud": true}

static var ALL := {
	"a3_dim": _with(LOW, {"dark": 0.6, "tower": 0.0, "bars": 0}),
	"a3_us": _with(LOW, {"dark": 0.55, "tower": 0.0, "bars": 0, "light": 1.7, "reach": 170.0, "pencil": [["US", 1, Vector2(-120, -120), true, 64]]}),
	"a3_three": _with(LOW, {"on": [1, 2, 4, 8], "dark": 0.5, "tower": 0.0, "bars": 0, "light": 1.2, "reach": 170.0, "pencil": [["US", 1, Vector2(-120, -120), true, 64]]}),
	"a3_red": _with(LOW, {"on": [1, 2, 4, 8], "light": 1.0, "reach": 150.0}),
	"a3_theirs": _with(LOW, {"on": [1, 2, 4, 8], "light": 1.0, "reach": 150.0, "pencil": [["US", 1, Vector2(-120, -120), true, 64], ["THEIRS", 12, Vector2(330, -110), false, 72]]}),
	"a3_down": _with(LOW, {"on": [1, 2, 4, 8], "low": 0.5, "light": 0.8, "reach": 90.0}),
	"a3_rest": _with(HIGH, {"bare": true, "light": 0.7, "reach": 60.0}),
	"a3_choose": _with(HIGH, {"dark": 0.35, "chevrons": true, "cards": CARDS, "cards_at": 84.0}),
	"a3_stuck": _with(HIGH, {"stuck": "WIRES", "stuck_at": Vector2(18, -52)}),
	"a3_lamps": LAMPS,
	"a3_end": _with(LAMPS, {"target": true, "pencil": [LAMPS["pencil"][0], END]}),
	"a3_done": _with(LAMPS, {"target": true, "pencil": [LAMPS["pencil"][0], END], "crew": CREW, "hud": true}),
	"title": LOW,
	"title_ours": _with(LOW, {"on": [1, 2, 4, 8], "light": 1.0, "reach": 150.0}),
	"a6_near": _with(LOW, {"on": [1, 2, 4, 8], "light": 1.2, "reach": 230.0, "pose": [Vector2.ZERO, 1100.0, Vector2(760, 440), 13.0, 50.0, 3.0]}),
	"a6_house": _with(LOW, {"on": [1, 2, 4, 8], "light": 0.7, "reach": 200.0, "pose": [Vector2.ZERO, 380.0, Vector2(660, 400), 20.0, 50.0, 0.0]}),
	"a6_wall": _with(LOW, {"on": [1, 2, 4, 8], "pose": [Vector2.ZERO, 110.0, Vector2(640, 380), 22.0, 50.0, 0.0]}),
	"a6_out": _with(LOW, {"on": [1, 2, 4, 8], "pose": [Vector2(-1434, -438), 1400.0, Vector2(640, 440), 8.0, 50.0, 28.0]}),
	"b4_rest": CITY,
	"b4_waits": _with(CITY, {"came": true}),
	"b4_lean": _with(CITY, {"wide": 3000.0, "to": Vector2(215, 400)}),
	"b4_close": _with(CITY, {"wide": 620.0, "to": Vector2(640, 380), "bare": true, "hud": false, "crew": []}),
	"b4_paid": _with(CITY, {"add": 4}),
	"b4_after": _with(CITY, {"heat": 18}),
}


static func _with(p: Dictionary, more: Dictionary) -> Dictionary:
	return p.merged(more, true)
