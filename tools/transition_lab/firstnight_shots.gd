class_name FirstnightShots
extends RefCounted
## Lab: the states under the boards of group "firstnight". The start is the one of `city_view_shots.gd` (s1_start): our HQ, three sites of
## tier 1 that can be taken, three people, Heat 0.

## The title's pose, a stand-in (docs/storyboards/SHARED.md): metres across at our HQ, and the px our HQ is on.
const TITLE_WIDE := 2600.0
const TITLE_ON := Vector2(960, 560)
const CREW := [{"sign": "DRIFT", "cls": "GUNNER"}, {"sign": "HEX", "cls": "HACKER"}, {"sign": "ROOK", "cls": "SAPPER"}]
const FREE := {2: 1, 3: 1, 8: 1}
const CARDS := ["LOOSE", "WIRES", "NIGHT"]
const START := {"ours": [1], "free": FREE, "crew": CREW, "locked_as": "gone", "at_site": true, "heat": 0, "hud": true}
const DARK := {"ours": [], "free": {}, "crew": [], "heat": 0, "marks": false}
const WORDS := [["START HERE", 2, Vector2(-30, -160), true, 34], ["END THERE", 12, Vector2(150, -74), false, 34]]
const OVER := [Vector2(470, 392), Vector2(560, 338), Vector2(720, 326), Vector2(860, 352), Vector2(944, 446)]
## B4: a campaign between two raids, two people locked.
const LATER := {"ours": [1, 2, 3, 4, 5, 8], "free": {6: 1, 7: 2, 11: 1}, "crew": [CityViewShots.DRIFT, CityViewShots.HEX, CityViewShots.ROOK, CityViewShots.FLINT], "locked_as": "gone", "at_site": true,
	"heat": 14, "hud": true, "fit": [1, 2, 3, 4, 5, 8, 6, 7, 11, 12]}

static var ALL := {
	"a3_dim": _with(DARK, {"low": 0.0, "dark": 0.55, "tower": 0.4}),
	"a3_theirs": _with(DARK, {"low": 0.0, "pencil": [["THEIRS", 12, Vector2(330, -110), false, 72]]}),
	"a3_breath": _with(DARK, {"low": 0.0, "dark": 0.5, "tower": 0.5}),
	"a3_us": _with(DARK, {"low": 0.0, "dark": 0.25, "tower": 0.7, "light": 1.7, "reach": 170.0, "pencil": [["US", 1, Vector2(-120, -120), true, 64]]}),
	"a3_down": _with(DARK, {"low": 0.45, "light": 1.5, "reach": 110.0}),
	"a3_down2": _with(DARK, {"low": 0.8, "light": 1.3, "reach": 85.0}),
	"a3_rest": _with(DARK, {"light": 1.0, "reach": 70.0}),
	"a3_choose": _with(DARK, {"light": 1.0, "reach": 70.0, "dark": 0.35, "marks": true, "named": false, "cards": CARDS, "cards_at": 130.0, "waits": [[1, Vector2(24, -22)]]}),
	"a3_stuck": _with(DARK, {"light": 1.0, "reach": 90.0, "marks": true, "named": false, "stuck": "WIRES", "stuck_at": Vector2(18, -52)}),
	"a3_ground": _with(DARK, {"ours": [1], "marks": true, "named": false}),
	"a3_lamps": _with(DARK, {"ours": [1], "free": FREE, "marks": true, "named": false, "pencil": [WORDS[0]], "reach_all": OVER}),
	"a3_end": _with(START, {"hud": false, "pencil": WORDS, "reach_all": OVER, "target": true}),
	"a3_done": _with(START, {"pencil": WORDS, "reach_all": OVER, "target": true}),
	"title": _with(DARK, {"low": 0.0}),
	"title_ours": _with(DARK, {"low": 0.0, "light": 1.7, "reach": 170.0}),
	"b4_rest": LATER,
	"b4_lean": _with(LATER, {"wide": 3000.0, "to": Vector2(215, 400)}),
	"b4_close": _with(LATER, {"wide": 620.0, "to": Vector2(640, 380), "marks": false, "hud": false, "crew": []}),
	"b4_paid": _with(LATER, {"add": 4}),
	"b4_after": _with(LATER, {"heat": 18}),
}


static func _with(p: Dictionary, more: Dictionary) -> Dictionary:
	return p.merged(more, true)
