class_name BOpData
extends Resource
## One Campaign B operation: an op id plus its typed params (slice S1b). Content rows keep their ops as plain
## Dictionaries ({"op": id, ...params}) inside `ops` slots (base / up1 / up2, ...), so the generated .tres stay
## text and hash-comparable; this class is the typed view and the validator. Read-only at runtime.
## Validation mirrors tools/proto_web/export/ops_merge.js: an unknown op / param / selector / condition / count /
## enum value or a mistyped value is an error. The vocabulary is BOpVocabularyData (content/b/op_vocabulary/).
##
## `ctx` (optional) adds the membership checks that need other content: {"levers": {id: true}, "cards": {id: true},
## "statuses": {id: true}}. A missing key skips that check (a row's own validate() has no content to look in).

const VOCABULARY_PATH := "res://content/b/op_vocabulary/b_op_vocabulary.tres"
## Segment types (the TYPE params).
const SEGMENT_TYPES: Array[String] = ["CACHE", "CORE", "FIREWALL", "ICE", "NODE", "RELAY", "SPAWNER", "TURRET"]
## Declared types of the selector params (vocabulary sel_params carries only the prose).
const SEL_PARAM_TYPES: Dictionary = {
	"n_sel": "amt", "unmarked": "bool", "types": "list:type", "st": "st", "wall": "bool", "hp_max": "amt",
	"reach": "amt", "snap": "any", "order": "enum:index,round_robin", "skip_sealed": "bool", "hp_over": "amt",
}
## Amount keys that may sit beside a lever / cfg reference.
const LEVER_AMT_KEYS: Array[String] = ["lv", "cfg", "add", "mul"]

static var _shipped_vocabulary: BOpVocabularyData = null

@export var op: String = ""
@export var params: Dictionary = {}


## The typed view of one op dictionary ({"op": id, ...params}).
static func from_dict(d: Dictionary) -> BOpData:
	var o := BOpData.new()
	o.op = String(d.get("op", ""))
	for k in d.keys():
		if String(k) != "op":
			o.params[String(k)] = d[k]
	return o


## The op dictionary again ({"op": id, ...params}).
func to_dict() -> Dictionary:
	var d: Dictionary = {"op": op}
	for k in params.keys():
		d[k] = params[k]
	return d


## Problems of this op against `vocab` (empty = fine).
func validate(vocab: BOpVocabularyData, ctx: Dictionary = {}) -> PackedStringArray:
	return validate_ops([to_dict()], vocab, ctx, "op '%s'" % op)


## The shipped vocabulary resource (loaded once), or null when it is not imported yet.
static func shipped_vocabulary() -> BOpVocabularyData:
	if _shipped_vocabulary == null and ResourceLoader.exists(VOCABULARY_PATH):
		_shipped_vocabulary = ResourceLoader.load(VOCABULARY_PATH) as BOpVocabularyData
	return _shipped_vocabulary


## Problems of a list of op dictionaries. `where` prefixes every message.
static func validate_ops(list: Variant, vocab: BOpVocabularyData, ctx: Dictionary, where: String) -> PackedStringArray:
	var e: Array = []
	_ops(list, vocab, ctx, where, e)
	return PackedStringArray(e)


## Problems of an `ops` field: a Dictionary slot -> Array of ops, every slot named in `slots`.
static func validate_slots(ops: Variant, slots: Array, vocab: BOpVocabularyData, ctx: Dictionary, where: String) -> PackedStringArray:
	var e: Array = []
	if not ops is Dictionary:
		e.append("%s: ops is not a slot table" % where)
		return PackedStringArray(e)
	for slot in (ops as Dictionary).keys():
		if not slots.has(String(slot)):
			e.append("%s: unknown ops slot '%s'" % [where, slot])
		else:
			_ops(ops[slot], vocab, ctx, "%s.%s" % [where, slot], e)
	return PackedStringArray(e)


## Problems of one condition (or a list of conditions).
static func validate_cond(c: Variant, vocab: BOpVocabularyData, ctx: Dictionary, where: String) -> PackedStringArray:
	var e: Array = []
	_cond(c, vocab, ctx, where, e)
	return PackedStringArray(e)


## Problems of one amount.
static func validate_amount(v: Variant, vocab: BOpVocabularyData, ctx: Dictionary, where: String) -> PackedStringArray:
	var e: Array = []
	_amt(v, vocab, ctx, where, e)
	return PackedStringArray(e)


## The same check for a row's own validate(): uses the shipped vocabulary; no vocabulary yet = nothing to check.
static func check_row(label: String, ops: Variant, slots: Array) -> PackedStringArray:
	var vocab: BOpVocabularyData = shipped_vocabulary()
	if vocab == null:
		return PackedStringArray()
	return validate_slots(ops, slots, vocab, {}, label)


static func _ops(list: Variant, vocab: BOpVocabularyData, ctx: Dictionary, w: String, e: Array) -> void:
	if not list is Array:
		e.append("%s: ops list expected" % w)
		return
	for i in (list as Array).size():
		_op(list[i], vocab, ctx, "%s[%d]" % [w, i], e)


static func _op(o: Variant, vocab: BOpVocabularyData, ctx: Dictionary, w: String, e: Array) -> void:
	if not o is Dictionary or not vocab.ops.has(String((o as Dictionary).get("op", ""))):
		e.append("%s: unknown op %s" % [w, str((o as Dictionary).get("op")) if o is Dictionary else str(o).left(40)])
		return
	var od: Dictionary = o
	var op_id: String = String(od["op"])
	var decl: Dictionary = vocab.ops[op_id]["params"]
	var has_sel: bool = decl.values().has("sel")
	for k in od.keys():
		var key: String = String(k)
		if key == "op":
			continue
		if op_id == "named" and key == "args":
			_named_args(od, vocab, ctx, w, e)
			continue
		var type: String = ""
		if decl.has(key):
			type = String(decl[key])
		elif vocab.op_mods.has(key):
			type = "cond" if key == "if" else ("bool" if key == "if_tier" else "str")
		elif has_sel and vocab.sel_params.has(key):
			type = String(SEL_PARAM_TYPES.get(key, ""))
		if type == "":
			e.append("%s: op %s unknown param %s" % [w, op_id, key])
			continue
		_value(od[k], type, vocab, ctx, "%s.%s" % [w, key], e)


static func _named_args(od: Dictionary, vocab: BOpVocabularyData, ctx: Dictionary, w: String, e: Array) -> void:
	var nid: String = String(od.get("id", ""))
	if not vocab.named_ops.has(nid):
		e.append("%s: unknown named op %s" % [w, nid])
		return
	var decl: Dictionary = vocab.named_ops[nid]["params"]
	var args: Variant = od["args"]
	if not args is Dictionary:
		e.append("%s: named args is not an object" % w)
		return
	for ak in (args as Dictionary).keys():
		if not decl.has(ak):
			e.append("%s: named %s unknown arg %s" % [w, nid, ak])
		else:
			_value(args[ak], String(decl[ak]), vocab, ctx, "%s.args.%s" % [w, ak], e)


static func _value(v: Variant, type: String, vocab: BOpVocabularyData, ctx: Dictionary, w: String, e: Array) -> void:
	if type == "any":
		return
	if type == "ops":
		_ops(v, vocab, ctx, w, e)
		return
	if type == "cond":
		_cond(v, vocab, ctx, w, e)
		return
	if type == "amt":
		_amt(v, vocab, ctx, w, e)
		return
	if type.begins_with("list:"):
		if not v is Array:
			e.append("%s: list expected" % w)
			return
		for i in (v as Array).size():
			_value(v[i], type.substr(5), vocab, ctx, "%s[%d]" % [w, i], e)
		return
	var ok: bool = true
	match type:
		"int":
			ok = v is int or v is float
		"bool":
			ok = v is bool
		"str":
			ok = v is String
		"dict":
			ok = v is Dictionary
		"sel":
			ok = v is String and vocab.selectors.has(v)
		"st":
			ok = v is String and (vocab.internal_statuses.has(v) or _member(ctx, "statuses", v))
		"kind":
			ok = v is String and BCardData.KINDS.has(v)
		"type":
			ok = v is String and SEGMENT_TYPES.has(v)
		"card":
			ok = v is String and _member(ctx, "cards", v)
		_:
			if type.begins_with("enum:"):
				ok = _enum_ok(type.substr(5), v, vocab, ctx)
			else:
				e.append("%s: vocabulary type unknown %s" % [w, type])
				return
	if not ok:
		e.append("%s: bad %s value %s" % [w, type, str(v).left(60)])


static func _member(ctx: Dictionary, key: String, v: Variant) -> bool:
	if not ctx.has(key):
		return true
	return v is String and (ctx[key] as Dictionary).has(v)


static func _enum_ok(spec: String, v: Variant, vocab: BOpVocabularyData, ctx: Dictionary) -> bool:
	if not v is String and not v is bool and not v is int and not v is float:
		return false
	match spec:
		"hooks":
			return v is String and vocab.hooks.has(v)
		"rules":
			return v is String and vocab.rules.has(v)
		"flags":
			return v is String and vocab.flags.has(v)
		"raid_fields":
			return v is String and vocab.raid_fields.has(v)
		"named_ops":
			return v is String and vocab.named_ops.has(v)
		"powers":
			return _member(ctx, "cards", v)
	return spec.split(",").has(str(v))


static func _amt(v: Variant, vocab: BOpVocabularyData, ctx: Dictionary, w: String, e: Array) -> void:
	if v is int or v is float:
		return
	if not v is Dictionary:
		e.append("%s: bad amt %s" % [w, str(v).left(60)])
		return
	var d: Dictionary = v
	if d.has("lv") or d.has("cfg"):
		if d.has("lv"):
			if not _member(ctx, "levers", d["lv"]):
				e.append("%s: unknown lever %s" % [w, d["lv"]])
		elif not vocab.cfg_values.has(d["cfg"]):
			e.append("%s: unknown cfg value %s" % [w, d["cfg"]])
		for k in d.keys():
			if not LEVER_AMT_KEYS.has(String(k)):
				e.append("%s: unknown amt key %s" % [w, k])
			elif k == "add" or k == "mul":
				_amt(d[k], vocab, ctx, "%s.%s" % [w, k], e)
	elif d.has("count"):
		if not vocab.counts.has(String(d["count"])):
			e.append("%s: unknown count %s" % [w, d["count"]])
		for k in d.keys():
			var key: String = String(k)
			if not vocab.count_params.has(key):
				e.append("%s: unknown count key %s" % [w, key])
			elif key == "sel" or key == "st":
				_value(d[k], key, vocab, ctx, "%s.%s" % [w, key], e)
			elif key == "floor0":
				if not d[k] is bool:
					e.append("%s: floor0 is not a bool" % w)
			elif key != "count":
				_amt(d[k], vocab, ctx, "%s.%s" % [w, key], e)
	elif d.has("sum"):
		if not d["sum"] is Array:
			e.append("%s: sum is not a list" % w)
		else:
			for i in (d["sum"] as Array).size():
				_amt(d["sum"][i], vocab, ctx, "%s.sum[%d]" % [w, i], e)
		for k in d.keys():
			if k == "cap":
				_amt(d[k], vocab, ctx, "%s.cap" % w, e)
			elif k != "sum":
				e.append("%s: unknown amt key %s" % [w, k])
	elif d.has("if"):
		_cond(d["if"], vocab, ctx, "%s.if" % w, e)
		for k in ["then", "else"]:
			if not d.has(k):
				e.append("%s: if amt has no %s" % [w, k])
			else:
				_amt(d[k], vocab, ctx, "%s.%s" % [w, k], e)
		for k in d.keys():
			if not ["if", "then", "else"].has(String(k)):
				e.append("%s: unknown amt key %s" % [w, k])
	else:
		e.append("%s: amt form unknown %s" % [w, str(v).left(60)])


static func _cond(c: Variant, vocab: BOpVocabularyData, ctx: Dictionary, w: String, e: Array) -> void:
	if c is Array:
		for i in (c as Array).size():
			_cond(c[i], vocab, ctx, "%s[%d]" % [w, i], e)
		return
	if not c is Dictionary or not vocab.conditions.has(String((c as Dictionary).get("c", ""))):
		e.append("%s: unknown condition %s" % [w, str((c as Dictionary).get("c")) if c is Dictionary else str(c).left(40)])
		return
	var d: Dictionary = c
	for k in d.keys():
		var key: String = String(k)
		if not vocab.cond_params.has(key):
			e.append("%s: unknown condition param %s" % [w, key])
			continue
		var x: Variant = d[k]
		var sub: String = "%s.%s" % [w, key]
		match key:
			"sel":
				_value(x, "sel", vocab, ctx, sub, e)
			"st":
				_value(x, "list:st" if x is Array else "st", vocab, ctx, sub, e)
			"types":
				_value(x, "list:type", vocab, ctx, sub, e)
			"n":
				_amt(x, vocab, ctx, sub, e)
			"if":
				_cond(x, vocab, ctx, sub, e)
			"kind", "or_kind":
				_value(x, "kind", vocab, ctx, sub, e)
