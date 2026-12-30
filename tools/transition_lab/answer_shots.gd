class_name AnswerShots
extends RefCounted
## Lab: the states under the boards of group "answer". Three stories, Heat and gains as the browser rules give them:
## A = ROOK takes PISTON GARAGE, tier 1, Heat 14 + 7. B = FLINT takes COIL STATION, tier 3, Heat 68 + 10: a raid, a power of
## the boss, an upgrade, a recruit. C = ROOK is lost at PISTON GARAGE. T = tier 2 opens. H = tier 3 and their HQ open.

const ROOK := 6
const FLINT := 7
const BESIDE := Vector2(34, -44)
const DRIFT := CityViewShots.DRIFT
const HEX := CityViewShots.HEX
const R := CityViewShots.ROOK
const F := CityViewShots.FLINT
const ONYX := {"sign": "ONYX", "cls": "HACKER"}
const ALONE := [{"sign": "ROOK", "cls": "SAPPER", "held": true}]
const LOCK := Vector2(16, -56)  # the waiting sign at the photo's upper left corner

const A0 := {"ours": [1, 2, 3, 4, 5, 8], "free": {7: 2, 11: 1}, "crew": [DRIFT, HEX, {"sign": "ROOK", "cls": "SAPPER", "held": true}, F], "locked_as": "gone", "at_site": true,
	"over": 6, "held_at": Vector2(26, -44), "held_size": 0.8, "heat": 14, "add": 7, "fit": [1, 2, 3, 4, 5, 8, 6, 7, 11, 12]}
const A_HOME := {"ours": [1, 2, 3, 4, 5, 8, 6], "crew": [DRIFT, HEX, {"sign": "ROOK", "cls": "SAPPER", "site": 6}, F]}
const A_FIT := [1, 2, 3, 4, 5, 8, 6, 7, 9, 11, 12]
const B0 := {"ours": [1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 13, 10], "free": {17: 2, 16: 3, 12: 0}, "open": true, "crew": [DRIFT, HEX, {"sign": "ROOK", "cls": "SAPPER", "site": 9}, {"sign": "FLINT", "cls": "FIXER", "site": 10}],
	"locked_as": "gone", "at_site": true, "heat": 68, "add": 10, "powers_lost": 1, "waits": [[10, LOCK]], "awake": [2, 3, 4, 5, 6, 7, 8, 9, 11, 13, 14, 15, 17, 10, 16, 12],
	"fit": [1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 13, 10, 16, 17, 12]}
const T0 := {"ours": [1, 2, 3], "free": {8: 1}, "crew": [{"sign": "DRIFT", "cls": "GUNNER", "site": 2}, {"sign": "HEX", "cls": "HACKER", "site": 3}, R], "locked_as": "gone", "at_site": true,
	"heat": 14, "awake": [2, 3, 8], "waits": [[3, LOCK]], "fit": [1, 2, 3, 8, 12]}
const H0 := {"ours": [1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 13], "free": {17: 2}, "crew": [{"sign": "DRIFT", "cls": "GUNNER", "site": 7}, {"sign": "HEX", "cls": "HACKER", "site": 9}, R, F], "locked_as": "gone", "at_site": true,
	"heat": 60, "powers_lost": 0, "waits": [[9, LOCK]], "awake": [2, 3, 4, 5, 6, 7, 8, 9, 11, 13, 14, 15, 17], "fit": [1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 13, 10, 16, 17, 12]}

static var ALL := {
	# E1, the way back: the light and the photo are all that is left, then the city opens round them
	"e1_held": _with(A0, {"crew": ALONE, "wide": 900.0, "about": 6, "dark": 1.0, "spots": [6], "spot_reach": 90.0, "bare": true, "held_at": Vector2(26, -60)}),
	"e1_over": _with(A0, {"crew": ALONE, "wide": 1300.0, "about": 6, "spots": [6], "spot_reach": 90.0, "bare": true, "held_at": Vector2(26, -60)}),
	"e1_rise": _with(A0, {"crew": ALONE, "wide": 4200.0, "about": 6, "spots": [6], "spot_reach": 260.0, "bare": true}),
	"e1_rest": _with(A0, {"spots": [6], "spot_reach": 260.0}),
	"e1_down": _with(A0, {"dead": "ROOK", "free": {6: 1, 7: 2, 11: 1}, "crew": [DRIFT, HEX, {"sign": "ROOK", "cls": "SAPPER", "held": true}, F], "over": 6, "held_at": Vector2(-3000, 0)}),
	# E2 A, the usual win
	"a1_after": _with(A0, {"ours": [1, 2, 3, 4, 5, 8, 6]}),
	"a2_person": _with(_with(A0, A_HOME), {"waits": [[6, LOCK]]}),
	"a3_heat": _with(_with(A0, A_HOME), {"waits": [[6, LOCK]], "heat": 14, "add": 7}),
	"a3_full": _with(_with(A0, A_HOME), {"waits": [[6, LOCK]], "heat": 21, "add": 0}),
	"a4_lamp": _with(_with(A0, A_HOME), {"waits": [[6, LOCK]], "heat": 21, "add": 0, "free": {7: 2, 11: 1, 9: 2}, "fit": A_FIT}),
	# E2 B, everything at once
	"b_from": _with(B0, {"ours": [1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 13], "powers_lost": 0, "waits": [], "crew": [DRIFT, HEX, {"sign": "ROOK", "cls": "SAPPER", "site": 9}, {"sign": "FLINT", "cls": "FIXER", "held": true}],
		"free": {17: 2, 16: 3, 12: 0}, "spots": [10], "spot_reach": 260.0, "over": 10, "held_at": Vector2(26, -44), "held_size": 0.8}),
	"b0_ground": _with(B0, {"powers_lost": 0}),
	"b1_power": _with(B0, {"power_goes": true}),
	"b2_upgrade": _with(B0, {"waits": [[10, LOCK], [1, Vector2(24, -22)]]}),
	"b3_recruit": _with(B0, {"waits": [[10, LOCK], [1, Vector2(24, -22)]], "crew": _more(B0, [ONYX])}),
	"b4_crossed": _with(B0, {"waits": [[10, LOCK], [1, Vector2(24, -22)]], "crew": _more(B0, [ONYX]), "heat": 78, "add": 0, "crossed": 75}),
	"b5_raid": _with(B0, {"waits": [[10, LOCK], [1, Vector2(24, -22)]], "crew": _more(B0, [ONYX]), "heat": 78, "add": 0, "crossed": 75, "free": {}, "dark": 0.25}),
	"b_quiet": _with(B0, {"ours": [1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 13], "powers_lost": 0, "waits": [], "heat": 53, "crew": [DRIFT, HEX, {"sign": "ROOK", "cls": "SAPPER", "site": 9}, {"sign": "FLINT", "cls": "FIXER", "held": true}],
		"free": {17: 2, 16: 3, 12: 0}, "spots": [10], "spot_reach": 260.0, "over": 10, "held_at": Vector2(26, -44), "held_size": 0.8}),
	"b_all": _with(B0, {"waits": [[10, LOCK], [1, Vector2(24, -22)]], "crew": _more(B0, [ONYX]), "heat": 63, "add": 0, "free": {17: 2, 16: 3, 12: 0, 24: 3},
		"awake": [2, 3, 4, 5, 6, 7, 8, 9, 11, 13, 14, 15, 17, 10, 16, 12, 24], "fit": B0["fit"] + [24]}),
	# E2 C, a lost run
	"c1_empty": _with(A0, {"dead": "ROOK", "free": {6: 1, 7: 2, 11: 1}, "crew": [DRIFT, HEX, {"sign": "ROOK", "cls": "SAPPER", "held": true}, F], "over": 6, "held_at": Vector2(-3000, 0), "heat": 21, "add": 0}),
	# G1, the level
	"g1_waits": _with(_with(A0, A_HOME), {"heat": 21, "add": 0, "waits": [[6, LOCK]], "free": {7: 2, 11: 1, 9: 2}, "fit": A_FIT}),
	"g1_hover": _with(_with(A0, A_HOME), {"heat": 21, "add": 0, "waits": [[6, LOCK, 1.35]], "free": {7: 2, 11: 1, 9: 2}, "fit": A_FIT}),
	"g1_done": _with(_with(A0, A_HOME), {"heat": 21, "add": 0, "level_at": [6, LOCK, 2], "free": {7: 2, 11: 1, 9: 2}, "fit": A_FIT}),
	# G2, a sticker for /root waits at our HQ, then it is on
	"g2_waits": _with(_with(A0, A_HOME), {"heat": 21, "add": 0, "waits": [[1, Vector2(24, -22)]], "free": {7: 2, 11: 1, 9: 2}, "fit": A_FIT}),
	"g2_done": _with(_with(A0, A_HOME), {"heat": 21, "add": 0, "free": {7: 2, 11: 1, 9: 2}, "fit": A_FIT}),
	# G3, tier 2 opens
	"t0_before": T0,
	"t1_wide": _with(T0, {"fit": [1, 2, 3, 8, 4, 5, 6, 11, 12]}),
	"t2_awake": _with(T0, {"fit": [1, 2, 3, 8, 4, 5, 6, 11, 12], "awake": [2, 3, 8, 4, 5, 6, 11, 14, 15]}),
	"t3_first": _with(T0, {"fit": [1, 2, 3, 8, 4, 5, 6, 11, 12], "awake": [2, 3, 8, 4, 5, 6, 11, 14, 15], "free": {8: 1, 4: 2}}),
	"t4_all": _with(T0, {"fit": [1, 2, 3, 8, 4, 5, 6, 11, 12], "awake": [2, 3, 8, 4, 5, 6, 11, 14, 15], "free": {8: 1, 4: 2, 5: 2, 6: 2}, "sticker": ["TIER 2 OPEN", 4, Vector2(210, -80)]}),
	# G3, tier 3 and their HQ
	"h0_before": H0,
	"h1_lamps": _with(H0, {"free": {17: 2, 10: 3, 16: 3}, "awake": [2, 3, 4, 5, 6, 7, 8, 9, 11, 13, 14, 15, 17, 10, 16]}),
	"h2_lean": _with(H0, {"free": {17: 2, 10: 3, 16: 3}, "awake": [2, 3, 4, 5, 6, 7, 8, 9, 11, 13, 14, 15, 17, 10, 16], "wide": 4200.0, "about": 12, "pull": 0.6, "dark": 0.25}),
	"h3_open": _with(H0, {"free": {17: 2, 10: 3, 16: 3, 12: 0}, "open": true, "awake": [2, 3, 4, 5, 6, 7, 8, 9, 11, 13, 14, 15, 17, 10, 16, 12], "wide": 4200.0, "about": 12, "pull": 0.6, "dark": 0.25}),
	"h4_rest": _with(H0, {"free": {17: 2, 10: 3, 16: 3, 12: 0}, "open": true, "awake": [2, 3, 4, 5, 6, 7, 8, 9, 11, 13, 14, 15, 17, 10, 16, 12]}),
}


static func _with(p: Dictionary, more: Dictionary) -> Dictionary:
	return p.merged(more, true)


static func _more(p: Dictionary, people: Array) -> Array:
	return (p["crew"] as Array) + people
