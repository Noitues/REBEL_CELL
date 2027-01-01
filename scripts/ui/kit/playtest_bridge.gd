class_name PlaytestBridge
extends Node
## A1 (designer 2026-10-30): action mode for the Claude playtesters and critics. Test tooling, off in a normal run.
##
## Cheap testers misjudge pixels (scaled screenshots, tiny chips), which drowned real findings (PB-V2-003). In action mode
## the tester reads the board from screenshots and ACTS by name: `scan()` lists what a player could press on the current
## screen (label as printed, kind, enabled, rect) and `invoke(id)` runs the control's own activation path the way a click
## would (a button's `pressed`, a custom control's click handler), without aiming a mouse. A separate deterministic check
## (tools/playtest/check_all_clicks.py) still real-clicks every control.
##
## Enabled ONLY by the environment variable REBEL_PLAYTEST_ACTIONS (a folder, or 1 for user://playtest_bridge); `Settings` calls
## `install` at start-up and nothing else here runs without it. The harness talks to the game through three files in that
## folder, no network: `command.json` (the harness writes {seq, op, id}; op = scan | do | reset), `result.json` (the answer
## to that seq: {seq, ok, reacted, blocked_reason, id, actions}) and `actions.json` (rewritten when the screen's list changes).
##
## GA1 (designer 2026-11-01: "Remove the click and keyboard altogether from the playtesters. They should just invoke function
## calls to progress and take action."): the testers play through GAME MOVES, not controls. Op `moves` answers the screen's
## legal moves (GameMoves: read from the model and intent layer, never the Control tree) and op `act` (id, args) performs one
## through the screen's own intent, waits for the screen to settle and answers {ok, screen, changed, reason, moves}; `act_now`
## answers on the next frame (the motion tester's frame burst starts with the motion). `scan` / `do` stay for our own
## interactivity tools (check_all_clicks.py), never for testers.
##
## Custom clickables register by joining the group `GROUP` and providing `playtest_actions() -> Array[Dictionary]`, each
## {label, kind, enabled, rect (global), invoke (Callable), sig (Callable -> String, optional), blocked_reason (optional)},
## or by `mark` (a Control whose click handler is its `gui_input`).

## The group of nodes that list their own actions.
const GROUP := &"playtest_actions"
## Meta on a marked Control: its label.
const META_LABEL := &"playtest_label"
## Group of marked Controls (a click handler on `gui_input`).
const MARKED := &"playtest_marked"
const ENV := "REBEL_PLAYTEST_ACTIONS"
const DEFAULT_DIR := "user://playtest_bridge"
## Frames the bridge waits after an invoke before it judges whether the screen reacted.
const SETTLE_FRAMES := 8
## Real seconds it also waits outside headless (page transitions, live motion).
const SETTLE_SECONDS := 0.35
## Frames between two polls of the command file / two scans for the change check.
const POLL_FRAMES := 3
const SCAN_FRAMES := 15
## Seconds between two rewrites of actions.json when only rects moved.
const RECT_REWRITE_SECONDS := 0.5
## Longest label kept (characters).
const LABEL_MAX := 90
## GA1: the longest `act` waits for its screen to settle (a transition, a screen with nothing to decide yet): real seconds in a
## window, frames headless. The tester asks again (or waits) past that.
const ACT_SETTLE_MAX_S := 12.0
const ACT_SETTLE_MAX_FRAMES := 240

var dir: String = ""
var _last_seq: int = 0
var _frame: int = 0
var _last_sig: String = ""
var _last_write_ms: int = 0
var _busy: bool = false
var _pending_reset: bool = false
## Set by a driver scene (tools/playtest/click_coverage.gd) to rebuild its screen on op reset.
var reset_hook: Callable = Callable()


## True when the environment asks for action mode.
static func enabled() -> bool:
	return OS.get_environment(ENV) != ""


## Adds the bridge under `host` when REBEL_PLAYTEST_ACTIONS is set; null otherwise (a normal run never gets one).
static func install(host: Node) -> PlaytestBridge:
	if not enabled() or host == null:
		return null
	var b := PlaytestBridge.new()
	b.name = "PlaytestBridge"
	var v := OS.get_environment(ENV)
	b.dir = DEFAULT_DIR if v == "1" else v
	host.add_child.call_deferred(b)
	return b


## Makes a Control whose click is handled in its `gui_input` listable. `label` is the text on screen.
static func mark(c: Control, label: String) -> void:
	c.set_meta(META_LABEL, label)
	if not c.is_in_group(MARKED):
		c.add_to_group(MARKED)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if dir != "":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir) if dir.begins_with("user://") else dir)


func _process(_d: float) -> void:
	if dir == "" or _busy:
		return
	_frame += 1
	if _frame % POLL_FRAMES == 0:
		var cmd := _read_json("command.json")
		if not cmd.is_empty() and int(cmd.get("seq", 0)) > _last_seq:
			_last_seq = int(cmd["seq"])
			_busy = true
			_run_command(cmd)
			return
	if _frame % SCAN_FRAMES == 0:
		_write_if_changed()


# --- scanning ---------------------------------------------------------------------------------------------------------

## The actions on the current screen, in tree order: {id, label, kind, enabled, covered, reason, rect}.
## Callables stay in `_live` (by id) for `invoke`.
var _live: Dictionary = {}
var _screen_sig: String = ""


## Lists the pressable controls of the screen: visible BaseButtons, marked Controls and the nodes of GROUP.
func scan() -> Array[Dictionary]:
	_live.clear()
	var order: Array[Control] = []
	var keys: Dictionary = {}  # Control -> sort key
	var cands: Array[Dictionary] = []
	var sig_parts := PackedStringArray()
	var idx := 0
	var stack: Array = [[get_tree().root, 0]]
	# Depth-first, children after parents (later = drawn on top); CanvasLayers lift their subtree by layer.
	var seen_scene := ""
	if get_tree().current_scene != null:
		seen_scene = String(get_tree().current_scene.scene_file_path)
	sig_parts.append(seen_scene)
	while not stack.is_empty():
		var top: Array = stack.pop_back()
		var n: Node = top[0]
		var layer: int = top[1]
		if n is CanvasItem and not (n as CanvasItem).visible:
			continue
		if n is CanvasLayer:
			if not (n as CanvasLayer).visible:
				continue
			layer = (n as CanvasLayer).layer
		if n is Window and n != get_tree().root and not (n as Window).visible:
			continue
		idx += 1
		if n is Control:
			var c := n as Control
			keys[c] = [layer, idx]
			if c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
				order.append(c)
			if c is BaseButton:
				sig_parts.append("%s|%s|%s|%s" % [c.name, (c as BaseButton).disabled, (c as BaseButton).button_pressed, _text_of(c)])
				cands.append({"c": c})
			elif c is Label:
				sig_parts.append((c as Label).text)
			elif c is RichTextLabel:
				sig_parts.append((c as RichTextLabel).text)
			elif c is LineEdit:
				sig_parts.append((c as LineEdit).text)
			elif c is SpinBox or c is Slider:
				sig_parts.append(str((c as Range).value))
			elif c is ScrollContainer:
				# D1: a scroll is a visible reaction (the MORE BELOW tag pages the view without changing any text).
				sig_parts.append("scroll|%s|%d" % [c.name, (c as ScrollContainer).scroll_vertical])
			if c is BaseButton and c.get("picked") != null:
				sig_parts.append("picked=%s" % str(c.get("picked")))  # a crew card's own picked state
			if c.is_in_group(MARKED):
				cands.append({"c": c, "marked": true})
		if n.is_in_group(GROUP) and n.has_method("playtest_actions"):
			cands.append({"provider": n})
		var kids := n.get_children()
		for i in range(kids.size() - 1, -1, -1):
			stack.append([kids[i], layer])
	# Build rows.
	var rows: Array[Dictionary] = []
	var vp := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	for cd: Dictionary in cands:
		if cd.has("provider"):
			var prov: Node = cd["provider"]
			for a: Dictionary in prov.call("playtest_actions"):
				var r: Rect2 = a.get("rect", Rect2())
				rows.append({"label": String(a.get("label", "")), "kind": String(a.get("kind", "custom")),
						"enabled": bool(a.get("enabled", true)), "reason": String(a.get("blocked_reason", "")),
						"rect": r, "owner": prov, "invoke": a.get("invoke", Callable()), "sig": a.get("sig", Callable())})
			continue
		var c2: Control = cd["c"]
		var r2 := c2.get_global_rect()
		if r2.size.x < 1.0 or r2.size.y < 1.0 or not r2.intersects(vp):
			continue
		if cd.has("marked"):
			rows.append({"label": String(c2.get_meta(META_LABEL, c2.name)), "kind": "custom", "enabled": true, "reason": "",
					"rect": r2, "owner": c2, "invoke": _marked_invoke(c2), "sig": Callable()})
			continue
		var b := c2 as BaseButton
		var kind := "toggle" if b.toggle_mode else "button"
		var label := _text_of(b)
		var reason := ""
		if b.disabled:
			reason = UiTip.noted(b).strip_edges()
		# A button nothing listens to (a title or slogan sticker built as a Button) is not a control: listed `inert`, not offered.
		var inert := b.get_signal_connection_list("pressed").is_empty() and b.get_signal_connection_list("toggled").is_empty() \
				and b.get_signal_connection_list("gui_input").is_empty() and not b.has_method("_pressed") and b.button_group == null and not b.disabled
		rows.append({"label": label, "kind": "inert" if inert else kind, "enabled": not b.disabled, "reason": reason, "rect": r2,
				"owner": b, "invoke": _button_invoke(b), "sig": Callable()})
	# Ids: slug of the label plus the occurrence number of that slug, so they hold still while the list does.
	var counts: Dictionary = {}
	var out: Array[Dictionary] = []
	for row: Dictionary in rows:
		var slug := _slug(String(row["label"]))
		var k: int = int(counts.get(slug, 0))
		counts[slug] = k + 1
		var id := "%s_%d" % [slug, k]
		var rect: Rect2 = row["rect"]
		var owner_n: Node = row["owner"]
		var covered := ""
		if rect.size.x > 0.0 and is_instance_valid(owner_n):
			covered = _covered_by(owner_n, rect.get_center(), order, keys)
		var enabled: bool = bool(row["enabled"])
		var reason2: String = String(row["reason"])
		if enabled and covered != "":
			enabled = false
			reason2 = "covered by " + covered
		_live[id] = {"invoke": row["invoke"], "sig": row["sig"], "owner": owner_n, "enabled": enabled, "reason": reason2}
		out.append({"id": id, "label": row["label"], "kind": row["kind"], "enabled": enabled,
				"reason": reason2, "rect": rect})
	for row2: Dictionary in rows:
		var sg: Callable = row2["sig"]
		if sg.is_valid():
			sig_parts.append(str(sg.call()))  # the custom controls' own state (a SET chip picked, a room selected)
	_screen_sig = "\n".join(sig_parts).sha1_text()
	return out


## The topmost mouse-taking control at `p` that is neither `owner_n`, nor in its ancestry or subtree ("" = none).
func _covered_by(owner_n: Node, p: Vector2, order: Array[Control], keys: Dictionary) -> String:
	var best: Control = null
	var best_key: Array = [-99999, -1]
	for c in order:
		if c == owner_n or not c.get_global_rect().has_point(p):
			continue
		if c.is_ancestor_of(owner_n) or owner_n.is_ancestor_of(c):
			continue
		var k: Array = keys[c]
		if k[0] > best_key[0] or (k[0] == best_key[0] and k[1] > best_key[1]):
			best = c
			best_key = k
	if best == null:
		return ""
	var ok: Array = keys.get(owner_n, [-99998, -1])
	if best_key[0] < ok[0] or (best_key[0] == ok[0] and best_key[1] < ok[1]):
		return ""  # drawn under the owner
	return String(best.name)


func _text_of(c: Control) -> String:
	var t := ""
	# F5 (B8): a button whose words change with the screen (the route's CONFIRM names the room) lists under a fixed label, so its id holds still.
	if c is BaseButton and c.has_meta(META_LABEL):
		return _clean(String(c.get_meta(META_LABEL)))
	if c is BaseButton:
		t = (c as Button).text if c is Button else ""
	if t.strip_edges() == "":
		t = _first_label(c)
	if t.strip_edges() == "" and UiTip.noted(c).strip_edges() != "":
		t = UiTip.noted(c)
	if t.strip_edges() == "":
		t = String(c.name)
	# F5: a bound control reads "LABEL [K]" (the key survives the length cut)
	var hint := KeyBind.hint_of(c)
	if hint == "":
		return _clean(t)
	if t.ends_with(hint):
		t = t.left(t.length() - hint.length()).strip_edges()
	return _clean(t.left(LABEL_MAX - hint.length() - 1)) + " " + hint


func _first_label(c: Node) -> String:
	for k in c.get_children():
		if k.name == KeyBind.HINT_NAME:
			continue
		if k is Label and (k as Label).text.strip_edges() != "":
			return (k as Label).text
		if k is RichTextLabel and (k as RichTextLabel).get_parsed_text().strip_edges() != "":
			return (k as RichTextLabel).get_parsed_text()
		var d := _first_label(k)
		if d != "":
			return d
	return ""


func _clean(t: String) -> String:
	var s := t.replace("\n", " ").replace("\t", " ")
	while s.contains("  "):
		s = s.replace("  ", " ")
	s = s.strip_edges()
	return s.substr(0, LABEL_MAX)


func _slug(label: String) -> String:
	var out := ""
	for i in label.to_lower().length():
		var ch := label.to_lower()[i]
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
		elif out != "" and not out.ends_with("_"):
			out += "_"
		if out.length() >= 24:
			break
	out = out.rstrip("_")
	return out if out != "" else "control"


# --- activation (the click's own path) --------------------------------------------------------------------------------

## A button's click: a toggle flips first, then `toggled` and `pressed` fire, as BaseButton does on a release.
func _button_invoke(b: BaseButton) -> Callable:
	return func() -> void:
		if b.toggle_mode:
			b.set_pressed_no_signal(not b.button_pressed)
			b.toggled.emit(b.button_pressed)
		b.pressed.emit()


## A marked Control: a left press and release at its centre through its `gui_input` signal and `_gui_input` handler.
func _marked_invoke(c: Control) -> Callable:
	return func() -> void:
		var at := c.size * 0.5
		for down in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = down
			ev.position = at
			ev.global_position = c.get_global_rect().get_center()
			ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
			c.gui_input.emit(ev)
			if c.has_method("_gui_input"):
				c.call("_gui_input", ev)


## Runs action `id` the way a click would and says what happened: {ok, reacted, blocked_reason, id}.
## `ok` = the control was invoked; `reacted` = the screen's text/state changed or the control's own feedback fired.
## `settle` false (op do_now, the motion tester) answers on the next frame: the caller's frame burst then starts with the motion.
func invoke(id: String, settle: bool = true) -> Dictionary:
	var rows := scan()
	if not _live.has(id):
		return {"ok": false, "reacted": false, "blocked_reason": "no such action on this screen", "id": id}
	var a: Dictionary = _live[id]
	if not bool(a["enabled"]):
		var why := String(a["reason"])
		return {"ok": false, "reacted": false, "blocked_reason": why if why != "" else "disabled", "id": id}
	var inv: Callable = a["invoke"]
	if not inv.is_valid():
		return {"ok": false, "reacted": false, "blocked_reason": "control gone", "id": id}
	var sig0 := _screen_sig
	var rows0 := _rows_sig(rows)
	inv.call()
	if not settle:
		await get_tree().process_frame
		return {"ok": true, "reacted": true, "blocked_reason": "", "id": id}
	var t0 := Time.get_ticks_msec()
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		while Time.get_ticks_msec() - t0 < int(SETTLE_SECONDS * 1000.0):
			await get_tree().process_frame
	var rows1 := scan()
	var owner_v: Variant = a["owner"]  # untyped: the control may have been freed by its own click
	var gone := not is_instance_valid(owner_v) or (owner_v is CanvasItem and not (owner_v as CanvasItem).is_visible_in_tree())
	var sig1 := _screen_sig
	var reacted := gone or sig1 != sig0 or _rows_sig(rows1) != rows0
	return {"ok": true, "reacted": reacted, "blocked_reason": "", "id": id}


# --- GA1: game moves ---------------------------------------------------------------------------------------------------

## The legal game moves on the screen now, as plain data: {screen, moves: [{id, name, args?, preview?}]} or {screen, waiting}.
func moves() -> Dictionary:
	return GameMoves.to_data(GameMoves.read(get_tree().root))


## Performs game move `id` (with `args`, each one of its listed values; a missing one takes its default) through the screen's own
## intent, as a player's press would (a running motion completes first, as a press completes it), and says what happened:
## {ok, screen, changed, reason, id}. `ok` false: the move is not legal now (`reason` says why; the list never offers it).
## `changed`: the screen's moves or the game's state differ after it (a move that changes nothing is a gameplay bug).
## `settle` false (op act_now) answers on the next frame.
func act(id: String, args: Dictionary = {}, settle: bool = true) -> Dictionary:
	var root := get_tree().root
	var listing := GameMoves.read(root)
	var m := GameMoves.find(listing, id)
	if m.is_empty():
		var why := "no such move on this screen now"
		if listing.has("waiting"):
			why += " (the screen is waiting: %s)" % listing["waiting"]
		return {"ok": false, "screen": String(listing.get("screen", "")), "changed": false, "reason": why, "id": id}
	var filled := GameMoves.fill_args(m, args)
	if filled.has("error"):
		return {"ok": false, "screen": String(listing.get("screen", "")), "changed": false, "reason": String(filled["error"]), "id": id}
	var before := GameMoves.signature(listing) + GameMoves.state_signature()
	MotionSkip.complete_all(root)
	_scene_asked = false
	if not SignalBus.scene_change_requested.is_connected(_on_scene_asked):
		SignalBus.scene_change_requested.connect(_on_scene_asked)
	var run: Callable = m["run"]
	var err := String(run.call(filled["args"]))
	if err != "":
		return {"ok": false, "screen": String(listing.get("screen", "")), "changed": false, "reason": err, "id": id}
	if not settle:
		await get_tree().process_frame
		return {"ok": true, "screen": String(listing.get("screen", "")), "changed": true, "reason": "", "id": id}
	await settle_screen()
	var after := GameMoves.read(root)
	# A move that asked for another scene changed the screen (with scene changes off, tests and tools mount it themselves).
	var changed := _scene_asked or GameMoves.signature(after) + GameMoves.state_signature() != before
	return {"ok": true, "screen": String(after.get("screen", "")), "changed": changed, "reason": "", "id": id}


## GA1: set when a scene change was asked for since the last `act` began.
var _scene_asked: bool = false


func _on_scene_asked(_path: String) -> void:
	_scene_asked = true


## Waits until the screen has settled after a move: SETTLE_FRAMES (and SETTLE_SECONDS in a window), then until no transition runs
## and the screen is no longer waiting, at most ACT_SETTLE_MAX_S (ACT_SETTLE_MAX_FRAMES headless).
func settle_screen() -> void:
	var root := get_tree().root
	var headless := DisplayServer.get_name() == "headless"
	var t0 := Time.get_ticks_msec()
	var frames := 0
	while true:
		await get_tree().process_frame
		frames += 1
		if frames < SETTLE_FRAMES or (not headless and Time.get_ticks_msec() - t0 < int(SETTLE_SECONDS * 1000.0)):
			continue
		var busy := Fx.transitioning() or RunManager.scene_change_pending() or GameMoves.read(root).has("waiting")
		if not busy:
			return
		if (headless and frames >= ACT_SETTLE_MAX_FRAMES) or (not headless and Time.get_ticks_msec() - t0 > int(ACT_SETTLE_MAX_S * 1000.0)):
			return


func _rows_sig(rows: Array[Dictionary]) -> String:
	var parts := PackedStringArray()
	for r in rows:
		parts.append("%s|%s" % [r["id"], r["enabled"]])
	return "\n".join(parts)


# --- the files --------------------------------------------------------------------------------------------------------

func _path(file: String) -> String:
	return dir.path_join(file)


func _read_json(file: String) -> Dictionary:
	var p := _path(file)
	if not FileAccess.file_exists(p):
		return {}
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return {}
	var v: Variant = JSON.parse_string(f.get_as_text())
	return v if v is Dictionary else {}


func _write_json(file: String, data: Dictionary) -> void:
	var tmp := _path(file + ".tmp")
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data))
	f.close()
	DirAccess.rename_absolute(tmp, _path(file))


## The list as plain data (rects as [x, y, w, h]); the same shape tests read.
static func to_data(rows: Array[Dictionary]) -> Array:
	var out: Array = []
	for r in rows:
		var rc: Rect2 = r["rect"]
		out.append({"id": r["id"], "label": r["label"], "kind": r["kind"], "enabled": r["enabled"], "reason": r["reason"],
				"rect": [int(rc.position.x), int(rc.position.y), int(rc.size.x), int(rc.size.y)]})
	return out


func _write_actions(rows: Array[Dictionary]) -> void:
	var scene := ""
	if get_tree().current_scene != null:
		scene = String(get_tree().current_scene.scene_file_path)
	_write_json("actions.json", {"seq_done": _last_seq, "scene": scene, "sig": _screen_sig, "actions": to_data(rows)})
	_last_write_ms = Time.get_ticks_msec()


func _write_if_changed() -> void:
	var rows := scan()
	var s := _rows_sig(rows)
	var due := Time.get_ticks_msec() - _last_write_ms > int(RECT_REWRITE_SECONDS * 1000.0)
	if s != _last_sig or (due and _last_write_ms == 0):
		_last_sig = s
		_write_actions(rows)
	elif due:
		_write_actions(rows)


func _run_command(cmd: Dictionary) -> void:
	var op := String(cmd.get("op", "scan"))
	var res: Dictionary = {"seq": int(cmd["seq"]), "ok": true, "reacted": false, "blocked_reason": "", "id": String(cmd.get("id", ""))}
	if op == "moves" or op == "act" or op == "act_now":
		# GA1: the testers' path: game moves only (no control scan).
		if op != "moves":
			var a: Variant = cmd.get("args", {})
			res = await act(String(cmd.get("id", "")), a if a is Dictionary else {}, op == "act")
		res["seq"] = int(cmd["seq"])
		res["listing"] = moves()
		_write_json("result.json", res)
		_busy = false
		return
	if op == "do" or op == "do_now":
		res = await invoke(String(cmd.get("id", "")), op == "do")
		res["seq"] = int(cmd["seq"])
	elif op == "reset" and reset_hook.is_valid():
		await reset_hook.call()
		for i in SETTLE_FRAMES:
			await get_tree().process_frame
	var rows := scan()
	_last_sig = _rows_sig(rows)
	_write_actions(rows)
	res["actions"] = to_data(rows)
	res["sig"] = _screen_sig
	_write_json("result.json", res)
	_busy = false
