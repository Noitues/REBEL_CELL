class_name TakeoverEffects
extends RefCounted
## The operation registry of the Takeover fight: one TakeoverOpHandler per operation id, registered by id,
## plus the shared selectors, conditions and counts of the vocabulary. Rule code runs a card's (or a hook's)
## op list through `run`; nothing here branches on a content id. An op id with no handler fails loudly.

const HANDLER_DIR := "res://scripts/core/takeover_effects"

static var _registry: Dictionary = {}


## The handlers by op id (built once from the takeover_op_*.gd files of this folder).
static func registry() -> Dictionary:
	if _registry.is_empty():
		var names: Array = Array(DirAccess.get_files_at(HANDLER_DIR))
		IdSort.sort_ids(names)
		for f in names:
			var fn: String = String(f).trim_suffix(".remap")
			if not fn.begins_with("takeover_op_") or fn.get_extension() != "gd" or fn in ["takeover_op_handler.gd", "takeover_op_context.gd"]:
				continue
			var h: Object = (load(HANDLER_DIR.path_join(fn)) as GDScript).new()
			if h is TakeoverOpHandler:
				var id: String = (h as TakeoverOpHandler).op_id()
				assert(not _registry.has(id), "two handlers for op %s" % id)
				_registry[id] = h
	return _registry


## True when operation `id` has a handler.
static func has_handler(id: String) -> bool:
	return registry().has(id)


## Runs a list of operations in order. An op with `if` (op_mods) runs only when its condition holds.
static func run(_s: TakeoverState, ops: Array, x: TakeoverOpContext) -> void:
	for op in ops:
		var d: Dictionary = op
		if d.has("if") and not cond(d["if"], x):
			continue
		var id: String = String(d["op"])
		var h: TakeoverOpHandler = registry().get(id, null)
		assert(h != null, "no handler for operation %s" % id)
		if h != null:
			h.apply(d, x)


## Page `isSealed(s, i)`.
static func is_sealed(s: TakeoverState, i: int) -> bool:
	return s.sealed.has(i)


## The segment indexes a selector names, in the selector's stated order (vocabulary `selectors`).
static func select(op: Dictionary, x: TakeoverOpContext) -> Array:
	var sel: String = String(op.get("sel", "target"))
	var s: TakeoverState = x.s
	var out: Array = []
	match sel:
		"target":
			if x.target >= 0:
				out = [x.target]
		"it", "self":
			if x.it >= 0:
				out = [x.it]
		"corp_all":
			out = _corp_live(s)
		"ours_all":
			for i in s.segs.size():
				if s.segs[i].is_ours():
					out.append(i)
		"corp_weakest":
			out = ProtoNum.sort_total(_corp_live(s), func(i: int) -> int: return s.segs[i].hp, func(i: int) -> int: return i)
		"corp_strongest":
			out = ProtoNum.sort_total(_corp_live(s), func(i: int) -> int: return -s.segs[i].hp, func(i: int) -> int: return i)
		_:
			assert(false, "selector %s is not ported yet" % sel)
	if op.has("n_sel"):
		out = out.slice(0, int(op["n_sel"]))
	return out


## Evaluates a condition (vocabulary `conditions`).
static func cond(c: Variant, x: TakeoverOpContext) -> bool:
	var d: Dictionary = c if c is Dictionary else {"c": String(c)}
	var k: String = String(d.get("c", ""))
	assert(false, "condition %s is not ported yet" % k)
	return false


## Evaluates a count (vocabulary `counts`).
static func count(d: Dictionary, x: TakeoverOpContext) -> int:
	var k: String = String(d["count"])
	match k:
		"status_stacks":
			var st: String = String(d["st"])
			var sel: String = String(d.get("sel", "runner"))
			if sel == "wheel":
				return int(x.s.cs.get(st, 0))
			if sel == "runner":
				return int(x.s.rs.get(st, 0))
	assert(false, "count %s is not ported yet" % k)
	return 0


## Page `corpSegs(s)`: corp segments with integrity left, by index.
static func _corp_live(s: TakeoverState) -> Array:
	var out: Array = []
	for i in s.segs.size():
		if s.segs[i].owner == TakeoverSegmentState.OWNER_CORP and s.segs[i].hp > 0:
			out.append(i)
	return out
