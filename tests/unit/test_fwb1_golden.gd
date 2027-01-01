extends GutTest
## FWB1 + FWB2 golden harness for the four-wedge core. Every fight of tools/proto_web/export_fourwedge/golden/ is replayed FROM ITS OWN
## STATE: set up from enemy, seed, family, mode and deck (start digest compared), then every step is applied to the core's own state,
## not the golden's: a card play (digest compared), or SEND IT + the wheel turning (events, board before the wheel turns and digest
## compared). Then the end state. The first difference is named (file, step, field).

const GOLDEN := "res://tools/proto_web/export_fourwedge/golden/"
const EXPECTED_STEPS: int = 2017
const EXPECTED_FIGHTS: int = 97
## Lever fights (the last seven) run with levers off their defaults: the fight's "cfg" key, export names (camelCase) -> FwConfigData fields.
const EXPECTED_LEVER_FIGHTS: int = 14
const DIGEST_NAMES: Array[String] = ["turn", "rot", "energy", "enrage", "rng", "hand", "draw", "discard", "powers", "spoils", "draw_bonus",
	"show_next", "recycle", "anchor", "belt", "integrity", "shields", "down", "life", "perks", "cred", "disc", "turn_counters", "fight_counters", "guided_steps", "assists", "boss", "board"]
const CFG_NAMES: Dictionary = {"sideEffect": "side_effect", "bootJam": "boot_jam", "bootJamNeedle": "boot_jam_needle", "haywireNeedle": "haywire_needle", "shortCircuit": "short_circuit"}

var _content: FwContent = null


func before_all() -> void:
	_content = FwContent.shared()


func test_every_golden_step_and_end_state_replays_from_its_own_state() -> void:
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN + "index.json"))
	var bad: Array[String] = []
	var starts: int = 0
	var steps: int = 0
	var passed: int = 0
	var ends: int = 0
	var levers: int = 0
	for row in index["fights"]:
		var fight: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN + String(row["file"])))
		if not (fight["cfg"] as Dictionary).is_empty():
			levers += 1
		var r: Dictionary = _replay(String(row["file"]), fight)
		starts += int(r["start"])
		steps += int(r["steps"])
		passed += int(r["passed"])
		ends += int(r["end"])
		bad.append_array(r["bad"])
	var fights: int = (index["fights"] as Array).size()
	print("FWB2 golden: start digests %d/%d, steps %d/%d, end states %d/%d" % [starts, fights, passed, steps, ends, fights])
	assert_eq(bad, [], "first differences")
	assert_eq(levers, EXPECTED_LEVER_FIGHTS)
	assert_eq(starts, EXPECTED_FIGHTS)
	assert_eq(steps, EXPECTED_STEPS)
	assert_eq(passed, EXPECTED_STEPS)
	assert_eq(ends, EXPECTED_FIGHTS)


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


## A golden fight's v20 inputs (perks, holster, en_bonus) and v22 elite inputs (corp_hp_bonus, enrage_shift) as new_fight's `opt`.
static func inputs_of(f: Dictionary) -> Dictionary:
	return {"perks": f.get("perks", []), "holster": String(f.get("holster", "")), "en_bonus": int(f.get("en_bonus", 0)),
		"corp_hp_bonus": int(f.get("corp_hp_bonus", 0)), "enrage_shift": int(f.get("enrage_shift", 0)),
		"held": f.get("held", []), "bench": f.get("bench", [])}


func _starter() -> PackedStringArray:
	return PackedStringArray(["AMP", "AMP", "AMP", "RANGE", "RANGE", "RANGE", "OVERCLOCK", "SPIKE", "SPIKE", "VIRUS"])


func _replay(file: String, f: Dictionary) -> Dictionary:
	var out: Dictionary = {"start": 0, "steps": 0, "passed": 0, "end": 0, "bad": []}
	var deck := PackedStringArray()
	for k in f["deck"]:
		deck.append(String(k))
	var content: FwContent = _content_with(f["cfg"])
	var s: FwState = FwFight.new_fight(content, String(f["enemy"]), int(f["seed"]), String(f["family"]), deck, String(f["mode"]), -1, inputs_of(f))
	if _same(FwFight.digest(s), f["start"]):
		out["start"] = 1
	else:
		out["bad"].append("%s: start digest differs (%s)" % [file, _first_diff(FwFight.digest(s), f["start"])])
		return out
	var n: int = 0
	var stopped: bool = false
	for step in f["steps"]:
		n += 1
		out["steps"] += 1
		var verdict: String = ""
		if step.has("assist"):
			if not FwBoss.assist(s, content, String(step["assist"][0]), int(step["assist"][1])):
				verdict = "assist refused (%s)" % String(step["assist"][0])
			elif not _same(FwFight.digest(s), step["digest"]):
				verdict = "after assist %s: %s" % [String(step["assist"][0]), _first_diff(FwFight.digest(s), step["digest"])]
		elif step.has("play"):
			if not FwPlay.play(s, content, int(step["play"][0]), int(step["play"][1])):
				verdict = "play refused (%s)" % String(step["card"])
			elif not _same(FwFight.digest(s), step["digest"]):
				verdict = "after %s: %s" % [String(step["card"]), _first_diff(FwFight.digest(s), step["digest"])]
		else:
			var r: Dictionary = FwResolver.end_turn(s, content)
			if not _same(r["board"], step["board"]):
				verdict = "SEND IT board: %s" % _board_diff(r["board"], step["board"])
			elif not _same(r["events"], step["events"]):
				verdict = "SEND IT events differ: got %s want %s" % [JSON.stringify(r["events"]), JSON.stringify(step["events"])]
			elif not _same(FwFight.digest(s), step["digest"]):
				verdict = "after the wheel turns: %s" % _first_diff(FwFight.digest(s), step["digest"])
		if verdict == "":
			out["passed"] += 1
		else:
			out["bad"].append("%s step %d: %s" % [file, n, verdict])
			stopped = true
			break
	if not stopped:
		var end_diff: String = _end_diff(s, f["end"])
		if end_diff == "":
			out["end"] = 1
		else:
			out["bad"].append("%s end state: %s" % [file, end_diff])
	return out


## The golden's end object (outcome, turn, the engine's full state) against the core's own final state.
func _end_diff(s: FwState, want: Dictionary) -> String:
	var st: Dictionary = want["state"]
	if s.outcome != String(want["outcome"]) or s.turn != int(want["turn"]):
		return "outcome / turn %s %d want %s %d" % [s.outcome, s.turn, String(want["outcome"]), int(want["turn"])]
	var top: Dictionary = {"rng": s.rng.state, "rot": s.rot, "en": s.energy, "enr": s.enrage, "integ": s.integrity, "ib": s.integrity_shields,
		"cred": s.cred, "disc": s.disc}
	for k in top:
		if int(st[k]) != int(top[k]):
			return "%s %d want %d" % [k, int(top[k]), int(st[k])]
	for j in range(s.wedges.size()):
		var w: FwWedge = s.wedges[j]
		var e: Dictionary = st["w"][j]
		var got: Array = [w.o, w.t, w.hp, w.max_hp, w.blk, w.kb, FwFight.BUFF_SEPARATOR.join(w.b)]
		var exp: Array = [e["o"], e["t"], e["hp"], e["max"], e["blk"], e["kb"], FwFight.BUFF_SEPARATOR.join(e["b"])]
		for k in _content.status_ids:
			got.append(w.st[k])
			exp.append(e["st"][k])
		if not _same(got, exp):
			return "wedge %d got %s want %s" % [j, JSON.stringify(got), JSON.stringify(_norm(exp))]
	return ""


## The shipped content with the fight's levers set (a lever fight): a copy of the config, the shared one is never touched.
func _content_with(cfg: Dictionary) -> FwContent:
	if cfg.is_empty():
		return _content
	var c := FwContent.new()
	c.cfg = _content.cfg.duplicate(true)
	c.enemies = _content.enemies
	c.cards = _content.cards
	c.perks = _content.perks
	c.families = _content.families
	c.status_ids = _content.status_ids
	c.statuses = _content.statuses
	c.guide = _content.guide
	c.boss = _content.boss
	for k in cfg.keys():
		var field: String = String(CFG_NAMES.get(k, String(k)))
		assert_true(field in c.cfg, "lever %s exists" % field)
		c.cfg.set(field, int(cfg[k]))
	return c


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


func _board_diff(got: Array, want: Array) -> String:
	if not _same(got[0], want[0]):
		return "outcome %s want %s" % [JSON.stringify(got[0]), JSON.stringify(want[0])]
	for j in range(got[1].size()):
		if not _same(got[1][j], want[1][j]):
			return "wedge %d got %s want %s" % [j, JSON.stringify(got[1][j]), JSON.stringify(_norm(want[1][j]))]
	return "length"


func _first_diff(got: Array, want: Array) -> String:
	for i in range(mini(got.size(), want.size())):
		if not _same(got[i], want[i]):
			if i == 27:
				return _board_diff(got[i], want[i])
			return "%s got %s want %s" % [DIGEST_NAMES[i], JSON.stringify(got[i]), JSON.stringify(_norm(want[i]))]
	return "length"
