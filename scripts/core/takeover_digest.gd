class_name TakeoverDigest
extends RefCounted
## The golden fight digest of a Takeover state (tools/proto_web/export/golden_port/README.md, "Fight digest";
## page replay_golden.js `fightDigest`), and a field-by-field comparison that names the first difference.


## The digest of `s` (screen "fight").
static func of(s: TakeoverState, C: TakeoverContent) -> Dictionary:
	var segs: Array = []
	for g in s.segs:
		segs.append(g.digest())
	var hand: Array = []
	for c in s.deck.hand:
		hand.append(c.tag())
	var marks: Dictionary = {}
	for k in s.marks.keys():
		marks[str(k)] = s.marks[k]
	var plan: String = TakeoverRules.plan_step_name(s, s.turn, C)
	var out: Dictionary = {
		"screen": "fight", "turn": s.turn, "rot": s.rot, "energy": s.en, "phase": s.ph, "outcome": s.outcome,
		"health": [s.rhp, s.rhp_max], "segments": segs, "pointers": TakeoverRules.ptrs(s),
		"intent": Array(s.intent), "intent2": Array(s.intent2), "hand": hand,
		"draw_pile": TakeoverDeckState.ids_of(s.deck.draw), "discard_pile": TakeoverDeckState.ids_of(s.deck.discard),
		"exhaust_pile": TakeoverDeckState.ids_of(s.deck.exh), "runner_status": s.rs.duplicate(), "corp_status": s.cs.duplicate(),
		"marks": marks, "charges": s.charges.duplicate(true), "walls": s.walls.duplicate(true), "player_walls": s.pw.duplicate(true),
		"sealed": s.sealed.duplicate(), "disarm": s.disarm.duplicate(), "perm_disarm": s.perm_dis.duplicate(),
		"plan_step": plan if plan != "" else null, "chain": s.chain, "esc_steps": s.esc_steps, "powers": s.powers.duplicate(),
	}
	if TakeoverBoss1.on(s):
		out["boss1"] = TakeoverBoss1.digest(s, C)  # SY26: only an AUTOCLAVE fight carries the key
	return out


## "" when `got` equals `want` (numbers compare by value, dictionaries by key set), else the path of the
## first difference and both values. Keys of `want` are walked in sorted order.
static func first_diff(got: Variant, want: Variant, path: String = "") -> String:
	if (got is int or got is float) and (want is int or want is float):
		return "" if float(got) == float(want) else "%s: %s != %s" % [path, str(got), str(want)]
	if got == null or want == null:
		return "" if got == null and want == null else "%s: %s != %s" % [path, str(got), str(want)]
	if want is Dictionary:
		if not got is Dictionary:
			return "%s: not a dictionary (%s)" % [path, str(got)]
		var keys: Array = (want as Dictionary).keys()
		IdSort.sort_ids(keys)
		for k in keys:
			if not (got as Dictionary).has(k):
				return "%s.%s: missing" % [path, k]
			var r: String = first_diff(got[k], want[k], "%s.%s" % [path, k])
			if r != "":
				return r
		for k in (got as Dictionary).keys():
			if not (want as Dictionary).has(k):
				return "%s.%s: extra (%s)" % [path, k, str(got[k])]
		return ""
	if want is Array:
		if not (got is Array):
			return "%s: not an array (%s)" % [path, str(got)]
		var a: Array = got
		var b: Array = want
		for i in mini(a.size(), b.size()):
			var r: String = first_diff(a[i], b[i], "%s[%d]" % [path, i])
			if r != "":
				return r
		return "" if a.size() == b.size() else "%s: size %d != %d (%s vs %s)" % [path, a.size(), b.size(), str(a), str(b)]
	return "" if str(got) == str(want) else "%s: %s != %s" % [path, str(got), str(want)]
