extends GutTest
## FWB1 golden harness for the four-wedge core, part 1. Every fight of tools/proto_web/export_fourwedge/golden/ is set up from its
## enemy, seed, family, mode and deck and the digest compared with the export's `start`. Then, for every SEND IT step that needs no
## card effect, the wheel turning (spin, enrage, the corp's script, the new hand, energy) is replayed from the step's own board and the
## digest compared. A step whose result needs a card effect or SEND IT is PENDING (the FWB2 list: card plays, SEND IT's resolver,
## and the end steps that follow a PROBE / SPOILS / RECYCLE resolve). The first difference is named (file, step, field).

const GOLDEN := "res://tools/proto_web/export_fourwedge/golden/"
## Resolve-written fields the digest cannot give back: a power or buff that writes them makes the step pending.
const RESOLVE_POWERS: Array[String] = ["SPOILS", "RECYCLE"]
const RESOLVE_BUFFS: Array[String] = ["PROBE"]
const MIN_ADVANCE_PASSING: int = 40

var _content: FwContent = null


func before_all() -> void:
	_content = FwContent.shared()


func test_every_start_digest_and_turn_advance_matches() -> void:
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN + "index.json"))
	var bad: Array[String] = []
	var starts: int = 0
	var passed: int = 0
	var pending_play: int = 0
	var pending_resolve: int = 0
	var pending_terminal: int = 0
	for row in index["fights"]:
		var fight: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN + String(row["file"])))
		var r: Dictionary = _replay(String(row["file"]), fight)
		starts += int(r["start"])
		passed += int(r["advance"])
		pending_play += int(r["play"])
		pending_resolve += int(r["resolve"])
		pending_terminal += int(r["terminal"])
		bad.append_array(r["bad"])
	print("FWB1 golden: start digests %d, wheel-turn steps passing %d, pending: card plays %d, SEND IT needing a resolve effect %d, fight-ending SEND IT %d" % [
		starts, passed, pending_play, pending_resolve, pending_terminal])
	assert_eq(bad, [], "first differences")
	assert_eq(starts, (index["fights"] as Array).size(), "every fight's start digest compared")
	assert_gt(passed, MIN_ADVANCE_PASSING, "enough wheel-turn steps replay without card effects")


func test_a_fight_copy_continues_with_the_same_stream() -> void:
	var a: FwState = FwFight.new_fight(_content, "intake", 7, "virus", _starter(), "core")
	var b: FwState = a.copy()
	FwFight.advance(a, _content)
	FwFight.advance(b, _content)
	assert_eq(FwFight.digest(a), FwFight.digest(b))
	assert_ne(FwFight.digest(a)[0], 1, "the turn moved")


func test_same_seed_same_setup_other_seed_other_hand() -> void:
	var a: FwState = FwFight.new_fight(_content, "sepsis", 3, "virus", _starter())
	var b: FwState = FwFight.new_fight(_content, "sepsis", 3, "virus", _starter())
	var c: FwState = FwFight.new_fight(_content, "sepsis", 4, "virus", _starter())
	assert_eq(FwFight.digest(a), FwFight.digest(b))
	assert_ne(FwFight.digest(a)[4], FwFight.digest(c)[4], "another seed gives another stream")


func _starter() -> PackedStringArray:
	return PackedStringArray(["AMP", "AMP", "AMP", "RANGE", "RANGE", "RANGE", "OVERCLOCK", "SPIKE", "SPIKE", "VIRUS"])


func _replay(file: String, f: Dictionary) -> Dictionary:
	var out: Dictionary = {"start": 0, "advance": 0, "play": 0, "resolve": 0, "terminal": 0, "bad": []}
	var enemy: String = String(f["enemy"])
	var mode: String = String(f["mode"])
	var deck := PackedStringArray()
	for k in f["deck"]:
		deck.append(String(k))
	var s: FwState = FwFight.new_fight(_content, enemy, int(f["seed"]), String(f["family"]), deck, mode)
	var core_idx: int = FwFight.core_slot(_content.enemies[enemy]) if mode == FwState.MODE_CORE else -1
	if _same(FwFight.digest(s), f["start"]):
		out["start"] = 1
	else:
		out["bad"].append("%s: start digest differs (%s)" % [file, _first_diff(FwFight.digest(s), f["start"])])
	var prev: Array = f["start"]
	var n: int = 0
	for step in f["steps"]:
		n += 1
		if step.has("play"):
			out["play"] += 1
		else:
			var verdict: String = _end_step(file, n, f, step, prev, enemy, mode, core_idx, out)
			if verdict != "":
				out["bad"].append(verdict)
		prev = step["digest"]
	return out


## Replays one SEND IT step's wheel turning from the step's board; "" = fine (passed or pending), else the difference.
func _end_step(file: String, n: int, f: Dictionary, step: Dictionary, prev: Array, enemy: String, mode: String, core_idx: int, out: Dictionary) -> String:
	if String(step["board"][0]) != "":
		out["terminal"] += 1
		return ""
	if _resolve_dependent(prev):
		out["resolve"] += 1
		return ""
	var pre: Array = prev.duplicate(true)
	pre[19] = step["board"]
	# SEND IT writes the operative's integrity, its shields and "down"; the wheel turning leaves them as they are.
	for i in [15, 16, 17]:
		pre[i] = step["digest"][i]
	var s: FwState = FwFight.from_digest(_content, pre, enemy, String(f["family"]), int(f["seed"]), mode, core_idx)
	FwFight.advance(s, _content)
	if _same(FwFight.digest(s), step["digest"]):
		out["advance"] += 1
		return ""
	return "%s step %d (turn %d): %s" % [file, n, int(prev[0]), _first_diff(FwFight.digest(s), step["digest"])]


func _resolve_dependent(prev: Array) -> bool:
	for p in prev[8]:
		if RESOLVE_POWERS.has(String(p)):
			return true
	for w in prev[19][1]:
		for b in String(w[7]).split(","):
			if RESOLVE_BUFFS.has(b):
				return true
	return false


func _same(a: Variant, b: Variant) -> bool:
	return JSON.stringify(_norm(a)) == JSON.stringify(_norm(b))


## Numbers from JSON are floats: whole ones become ints so a digest built in the core compares equal.
func _norm(v: Variant) -> Variant:
	if v is float and v == floor(v):
		return int(v)
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(_norm(x))
		return a
	return v


const DIGEST_NAMES: Array[String] = ["turn", "rot", "energy", "enrage", "rng", "hand", "draw", "discard", "powers", "spoils", "draw_bonus",
	"show_next", "recycle", "anchor", "belt", "integrity", "shields", "down", "life", "board"]


func _first_diff(got: Array, want: Array) -> String:
	for i in range(mini(got.size(), want.size())):
		if not _same(got[i], want[i]):
			if i == 19:
				for j in range(got[i][1].size()):
					if not _same(got[i][1][j], want[i][1][j]):
						return "board wedge %d got %s want %s" % [j, JSON.stringify(got[i][1][j]), JSON.stringify(_norm(want[i][1][j]))]
			return "%s got %s want %s" % [DIGEST_NAMES[i], JSON.stringify(got[i]), JSON.stringify(_norm(want[i]))]
	return "length"
