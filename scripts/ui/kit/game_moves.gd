class_name GameMoves
extends RefCounted
## GA1 (designer 2026-11-01): the game-move API the Claude playtesters play through. "Remove the click and keyboard altogether
## from the playtesters. They should just invoke function calls to progress and take action. Separate the gameplay from the
## interactibility." Test tooling, read only by PlaytestBridge (ops `moves`, `act`, `act_now`) and the GA1 tests.
##
## `read(root)` lists every legal game move on the screen showing now, read from the screen's model and intent layer (what the
## rules allow), never from the Control tree: no hit test, no focus, no covering, no hover state. A move is
## {id, name, args, preview, run}: `id` is stable (built from model ids, never from a label), `name` is in the screen's own words,
## `args` (optional) lists each argument's legal values, `preview` (optional) is the number the screen shows for it, and `run`
## (Callable(args: Dictionary) -> String, "" = done) calls the same intent function the screen's input handler calls (Signal Up,
## Call Down: the view emits or calls what a press would, so state, previews, motion and the page change exactly as for a player).
## A screen with nothing to decide says so: {"screen", "waiting": why}. Order is deterministic (model order, ids through IdSort).
## Interactivity (clicks, keys, hit areas, focus) is checked by our own tools (check_all_clicks.py, check_keys.py, flow tests).

## Script paths of the screens (their scenes have no class_name).
const TITLE_SCRIPT := "res://scripts/ui/title_scene.gd"
const HQ_SCRIPT := "res://scripts/ui/hq_scene.gd"
const NETRUN_SCRIPT := "res://scripts/ui/netrun_scene.gd"
const WAVES_SCRIPT := "res://scripts/ui/waves_scene.gd"


## A move (see the class notes). `args`: [{name, values: [{value, name}]}]; `preview`: the screen's number for it ("" = none).
static func mv(id: String, name: String, run: Callable, args: Array = [], preview: String = "") -> Dictionary:
	return {"id": id, "name": name, "run": run, "args": args, "preview": preview}


## One argument's spec: `values` = [[value, name], ...] in the screen's order; `default` (optional) is what the screen shows picked.
static func arg(name: String, values: Array, default: Variant = null) -> Dictionary:
	var vs: Array = []
	for v in values:
		vs.append({"value": v[0], "name": String(v[1])})
	var out := {"name": name, "values": vs}
	if default != null:
		out["default"] = default
	return out


## The screen showing under `root` and its moves: {screen, moves: [move]} or {screen, waiting}.
static func read(root: Node) -> Dictionary:
	if root == null or not root.is_inside_tree():
		return {"screen": "none", "waiting": "no game"}
	var tree := root.get_tree()
	var dlg := _open_dialog(root)
	if dlg != null:
		return {"screen": "dialog", "moves": MovesDialog.list(dlg)}
	if Fx.transitioning():
		return {"screen": "transition", "waiting": "screen transition"}
	var pause := _open_pause(tree)
	if pause != null:
		return {"screen": "pause", "moves": MovesPause.list(pause)}
	var tide := visible_of(root, func(n: Node) -> bool: return n is TideRaidScreen)
	if tide != null:
		return _with_screen("raid_tide", MovesTide.list(tide as TideRaidScreen, _host_of(tide)))
	var waves := _scene(root, WAVES_SCRIPT)
	if waves != null:
		return _with_screen("fight", MovesFight.list(waves))
	var netrun := _scene(root, NETRUN_SCRIPT)
	if netrun != null:
		return MovesNetrun.read(netrun)
	var hq := _scene(root, HQ_SCRIPT)
	if hq != null:
		return MovesHq.read(hq)
	var title := _scene(root, TITLE_SCRIPT)
	if title != null:
		return MovesTitle.read(title)
	return {"screen": "none", "waiting": "loading"}


static func _with_screen(screen: String, r: Dictionary) -> Dictionary:
	r["screen"] = screen
	return r


## The move `id` of `listing` ({} when the listing has none).
static func find(listing: Dictionary, id: String) -> Dictionary:
	for m: Dictionary in listing.get("moves", []):
		if String(m["id"]) == id:
			return m
	return {}


## Why `args` are not legal for move `m` ("" = legal); a missing argument takes its default, else its first value.
static func fill_args(m: Dictionary, args: Dictionary) -> Dictionary:
	var out := {}
	for spec: Dictionary in m.get("args", []):
		var nm := String(spec["name"])
		var vals: Array = spec["values"]
		if args.has(nm):
			var want: Variant = args[nm]
			var hit: Variant = null
			for v: Dictionary in vals:
				if str(v["value"]) == str(want):
					hit = v["value"]
			if hit == null:
				return {"error": "%s %s is not one of the listed values" % [nm, str(want)]}
			out[nm] = hit
		elif spec.has("default"):
			out[nm] = spec["default"]
		elif not vals.is_empty():
			out[nm] = (vals[0] as Dictionary)["value"]
	return {"args": out}


## The listing as plain data (no Callables): what the bridge writes and the testers read.
static func to_data(listing: Dictionary) -> Dictionary:
	var out := {"screen": String(listing.get("screen", ""))}
	if listing.has("waiting"):
		out["waiting"] = String(listing["waiting"])
	var rows: Array = []
	for m: Dictionary in listing.get("moves", []):
		var row := {"id": m["id"], "name": m["name"]}
		if not (m.get("args", []) as Array).is_empty():
			row["args"] = m["args"]
		if String(m.get("preview", "")) != "":
			row["preview"] = m["preview"]
		rows.append(row)
	out["moves"] = rows
	return out


## A signature of what the listing shows (screen, every move's id, words and preview, the waiting reason): `act` compares the one
## before and after a move to say whether it changed anything.
static func signature(listing: Dictionary) -> String:
	var parts := PackedStringArray([String(listing.get("screen", "")), String(listing.get("waiting", ""))])
	for m: Dictionary in listing.get("moves", []):
		parts.append("%s|%s|%s" % [m["id"], m["name"], m.get("preview", "")])
	return "\n".join(parts).sha1_text()


## A signature of the game's state the moves act on (the campaign, the run, the live fight), so a move whose list looks the same
## after it (an END TURN that only moved HP shown elsewhere) still counts as a change.
static func state_signature() -> String:
	var parts := PackedStringArray()
	var c := RunManager.campaign
	if c != null:
		parts.append(str(c.to_dict()) if c.has_method("to_dict") else str(c.heat))
	var s := RunManager.netrun
	if s != null:
		parts.append(str(s.run.to_dict()) if s.run.has_method("to_dict") else str(s.run.phase))
		if s.waves != null and s.waves.state != null:
			parts.append(s.waves.state.state_hash())
	return "\n".join(parts).sha1_text()


# --- finding the screen ------------------------------------------------------------------------------------------------

## The first node under `root` whose script is `path` (depth first, tree order).
static func _scene(root: Node, path: String) -> Node:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		var sc: Script = n.get_script() as Script
		if sc != null and sc.resource_path == path and not n.is_queued_for_deletion():
			return n
		var kids := n.get_children()
		for i in range(kids.size() - 1, -1, -1):
			stack.append(kids[i])
	return null


## The last visible node under `root` that `pred` accepts (the one drawn on top in tree order).
static func visible_of(root: Node, pred: Callable) -> Node:
	var found: Node = null
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
			continue
		if n.is_queued_for_deletion():
			continue
		if pred.call(n):
			found = n
		var kids := n.get_children()
		for i in range(kids.size() - 1, -1, -1):
			stack.append(kids[i])
	return found


## An open confirm dialog (the last one opened wins), or null; one that is closing does not count.
static func _open_dialog(root: Node) -> ConfirmDialog:
	return visible_of(root, func(n: Node) -> bool:
		return n is ConfirmDialog and not bool(n.get_meta(PageTransition.META_MODAL_CLOSING, false))) as ConfirmDialog


## The open pause menu, or null.
static func _open_pause(tree: SceneTree) -> PauseMenu:
	for n in tree.get_nodes_in_group(MotionSkip.PAUSE_GROUP):
		if n is PauseMenu and (n as PauseMenu).is_visible_in_tree() and not n.is_queued_for_deletion():
			return n as PauseMenu
	return null


## The screen scene that hosts `n` (the HQ or the netrun page), or null.
static func _host_of(n: Node) -> Node:
	var p := n.get_parent()
	while p != null:
		var sc: Script = p.get_script() as Script
		if sc != null and (sc.resource_path == HQ_SCRIPT or sc.resource_path == NETRUN_SCRIPT):
			return p
		p = p.get_parent()
	return null


## A constant of `n`'s script (`fallback` when it has none).
static func const_of(n: Node, const_name: String, fallback: Variant) -> Variant:
	var sc: Script = n.get_script() as Script
	return sc.get_script_constant_map().get(const_name, fallback) if sc != null else fallback


## The pause move every screen with a pause menu offers (its own `open_settings`, as Esc and the MENU button call it).
static func pause_move(screen: Node) -> Dictionary:
	return mv("pause", "MENU (pause: resume, abandon, quit)", func(_a: Dictionary) -> String:
		screen.call("open_settings")
		return "")
