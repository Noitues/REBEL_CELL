class_name MousePlayer
extends Node
## Plays the game with nothing but a mouse: looks what can be pressed (`MouseEyes`), chooses by a seeded stream, moves the pointer there and presses, as
## the engine would. Notes where it is stuck, what fails, and what cannot be pressed though it is shown.

signal over

## Never pressed: it ends the program, the campaign or the settings the run stands on.
const NEVER: Array[String] = ["quit", "delete", "restart", "log folder", "options", "settings", "reset"]
const SELDOM: Array[String] = ["menu", "title", "slots", "practice", "abandon", "pause", "esc", "skip", "archive", "crew", "hq", "undo", "back", "market", "deflect"]
const ONWARD: Array[String] = ["send it", "end turn", "continue", "start", "next", "confirm", "leave", "launch", "begin", "take", "pick", "fight", "enter", "done", "breach", "keep", "stay", "go", "jack in", "defend", "to the posts", "step"]
const STUCK_AFTER := 40
## Seconds of the game: how long it waits for something to press, how long for the picture to rest, how often it looks.
const PATIENCE := 30.0
const REAL_PATIENCE := 90.0  # of the clock on the wall: a street is built beside the game, which runs faster than time here
const RESTS := 4.0
const LOOKS := 0.2
const HASTY := 0.06
const WHOLE := 0.7  # of the screen: what covers that much is a page, not a sign in the way
const KEPT := 10
## Presses before it goes home to the title once, and comes back with BREACH.
const LEAVES := 70
## Presses in a store before it thinks of leaving: LEAVE hangs there all the time.
const LINGERS := 30
## The save as it was before the press that ended the campaign (or before the last one), to come to the end again: `--save`.
const BEFORE_THE_END := "before_the_end.save"
## Seconds until the board of a raid that was left has to be there again.
const BOARD_COMES := 30.0
## A fight that is helped is won for the player after this many turns (chance does not win many).
const HELP_AFTER := 3
## Presses after it is through a seam: what lies behind it takes them too.
const AFTER_IT := 5

var game: BGame
var rng := RandomNumberGenerator.new()
var ear := ErrorEar.new()
var findings: Array[Dictionary] = []
var steps_most := 400
var helped := 0.85
## Looks into few pages and leaves them at once: the short version.
var brisk := false
var out := ""
var looked := 0  # microseconds spent looking
## Pressed before anything else: the way into the save that was laid ready.
var first: Control
var step := 0
var clock := 0.0
## Screens seen and how often something was pressed on each.
var been: Dictionary = {}
var moves := 0
var ends: Array[String] = []
## So many campaigns, one after the other: after the first a new one is begun at the title.
var campaigns := 1
## Signs that were pressed and nothing was different afterwards: key -> [pressed, without an answer].
var answers: Dictionary = {}
var _over := false  # this campaign is
var _asked := ""
var _stood := 0
var _shown: Dictionary = {}  # signs whose picture was looked at
var _eyes := MouseEyes.new()
var _last: Array[String] = []
var _since := 0  # presses since the campaign went on
var _tried: Dictionary = {}
var _told: Dictionary = {}
var _odd: Dictionary = {}  # what looked wrong at the last look
var _swept: Dictionary = {}
var _place := ""
var _in_page := 0  # presses in the open notebook: it gets enough of reading
## How often it came back to the campaign from the title.
var back := 0
## The seam it goes through (`MouseSeam.ALL`): straight ahead, and it stops a few presses after it came out where it has to.
var seam: Dictionary = {}
var arrived := false
var _was_over := false  # it has seen what lies before the seam
var _stops := -1
## It goes home once from every kind of page.
var everywhere := false
## In a window: the picture before every press is kept.
var pictures := false
var pages: Dictionary = {}  # kind of page -> how often it was left from there
var _signs: Array = []  # what could be pressed on the page itself, at the last look
var _was_there: Array = []  # ... when it was left
var _home := 0
var _came := 0  # the press that brought it to this screen
var _left := ""  # the campaign as it was left for the title
var _fought := false  # it was left in the middle of a raid
var _raid_before := ""  # the raid before the last press
var _inner := RegEx.create_from_string("(?!REBEL_CELL)\\b[A-Z0-9]+_[A-Z0-9_]+|<null>|%[sd]")  # a name of ours that no player should read
var _raid_was := ""
var _phase_was := &""
var _frames_were := 0
var _raid := 0
var _pressed := ""
var _turns := 0
var _helps := false
var _at := Vector2(640, 400)


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS  # an open page stops the game, not the hand
	OS.add_logger(ear)
	game.applied.connect(_on_applied)


func _exit_tree() -> void:
	OS.remove_logger(ear)
	_eyes.done()


func _process(delta: float) -> void:
	clock += delta
	if DisplayServer.get_name() == "headless":
		RenderingServer.frame_post_draw.emit()  # nobody draws, and the game waits for a drawn frame at some places


func _on_applied(move: String, answer: Dictionary) -> void:
	if not bool(answer.get("ok", false)):
		return
	moves += 1
	_went_on()
	if move.begins_with("send") or move == "fw:send":
		_turns += 1
	print("    -> %s" % move)
	_last.append("    -> %s" % move)


## The board of the raid on show.
func _board() -> RaidBoardView:
	for n: RaidBoardView in game.find_children("*", "RaidBoardView", true, false):
		if n.is_visible_in_tree() and n.model != null:
			return n
	return null


## The raid on the board as the rules have it: what was done, and the picture it stands at. "" = there is none.
func _raid_now() -> String:
	var page := game.view as BCityPage
	if _board() == null or page == null or page.raid == null or page.raid.trip == null:
		return ""
	var live := page.raid.trip.live
	return "%s | %s" % [JSON.stringify(live.moves), JSON.stringify(live.model.frames[-1])]


## The picture that was left had not come up to the last move yet (PAUSE stops the board at once): the moves are the same, and it is there now.
func _was_behind() -> bool:
	return _raid_now().get_slice(" | ", 0) == _raid_was.get_slice(" | ", 0) and (game.view as BCityPage).raid.trip.live.model.frames.size() > _frames_were


func _campaign() -> String:
	return BCampaignSave.to_text(BCampaignSave.save(game.gs))


## The first place where two saves part.
func _differs(a: String, b: String) -> String:
	var i := 0
	while i < mini(a.length(), b.length()) and a[i] == b[i]:
		i += 1
	return "at %d of %d / %d: ...%s | ...%s" % [i, a.length(), b.length(), a.substr(maxi(0, i - 60), 140), b.substr(maxi(0, i - 60), 140)]


func _went_on() -> void:
	_since = 0
	_tried.clear()


## Where the player is, in one word.
func place() -> String:
	var at := "title"
	if game.view is BTitleView:
		at = "title/%s" % (game.view as BTitleView).page_name
	elif game.gs != null:
		at = String(game.gs.c.screen)
	var layer := WorldPanels.layer()
	return at + ("+%s" % layer.current if layer != null and layer.current != &"" else "") + ("+overlay" if game.overlay != null else "")


func play() -> void:
	while step < steps_most:
		var seen := await _rest()
		_hear()
		if OS.has_environment("MOUSE_SEES"):
			print("     sees ", seen.map(func(f: Dictionary) -> String: return "%s (%.2f)" % [f["key"], _worth(f)]))
		if seen.is_empty():
			_find("STUCK", "nothing can be pressed for %d s" % PATIENCE, place())
			break
		var at := place()
		if at != _place:
			if at.begins_with("end") and not _over and game.gs != null:
				ends.append(String(game.gs.c.result))
				_over = true
			elif _over and not at.begins_with("end") and not at.begins_with("title"):
				_over = false
				_home = step
			if at.get_slice("+", 0) != _place.get_slice("+", 0):
				_went_on()
				_came = step
				_turns = 0
				_helps = rng.randf() < helped
			_place = at
			if not arrived and _is_through(at):
				arrived = true
				_stops = step + AFTER_IT
			if _left != "" and not at.begins_with("title"):
				if _fought:  # it is made again before the board comes
					var from := Time.get_ticks_msec()
					while _board() == null and Time.get_ticks_msec() - from < BOARD_COMES * 1000.0:
						await _wait(LOOKS)
					print("RAID %s after %.1f real s, left in %s with %d moves" % ["CAME BACK" if _board() != null else "STAYED AWAY", (Time.get_ticks_msec() - from) / 1000.0, _phase_was, _raid_was.get_slice(" | ", 0).count("\"do\"")])
				back += 1
				var now := _campaign()
				if now != _left:
					_find("NOT THE SAME", "the campaign that comes back is not the one that was left: %s" % _differs(_left, now), at)
				if _fought and _board() == null:
					_find("BEGUN AGAIN", "the raid that was left in the middle waits before its first step", at, "raid")
				elif _fought and _raid_now() != _raid_was and not _was_behind():
					_find("ANOTHER RAID", "the raid that goes on is not the one that was left: %s" % _differs(_raid_was, _raid_now()), at)
				_left = ""
				var signs := seen.filter(func(f: Dictionary) -> bool: return f["button"] and not f["on"] is PanelTabs).map(func(f: Dictionary) -> String: return f["key"])
				var gone := _was_there.filter(func(k: String) -> bool: return not signs.has(k))
				var come := signs.filter(func(k: String) -> bool: return not _was_there.has(k))
				if not gone.is_empty() or not come.is_empty():
					print("CAME BACK to %s: gone %s, new %s" % [_page(), gone, come])
		if _eyes.raid != _raid:
			_raid = _eyes.raid
			_went_on()
		if _front() == null and not at.begins_with("title"):
			_signs = seen.filter(func(f: Dictionary) -> bool: return f["button"] and not f["on"] is PanelTabs).map(func(f: Dictionary) -> String: return f["key"])
			pages.get_or_add(_page(), 0)
		_answer(seen)
		await _check(seen)
		var fight := game.gs.ss.fw if at == "fight" and game.gs != null and game.gs.ss != null else null
		if fight != null and not fight.is_over() and (_helps and _turns >= HELP_AFTER or seam.has("fights") and (_turns >= 1 or seam == MouseSeam.WHOLE and step > _came + 1)):
			_turns = 0
			_last.append("    (the fight is ended for it: %s)" % seam.get("fights", "won"))
			game.apply_intent(BJumpDriver.DEV_LOSE if seam.get("fights", "won") == "lost" else BJumpDriver.DEV_WIN)
			continue
		if not seam.is_empty() and seam["from"] != "title" and ends.is_empty() and at in ["title/slots", "title/new"]:
			_last.append("    (the game does not take the campaign that was set up)")
			break
		if _stops >= 0 and step >= _stops:
			break
		if not await _press_one(seen):
			_since += 1
		if _since >= STUCK_AFTER or _in_page >= STUCK_AFTER * 2:
			_find("STUCK", "%d presses and nothing goes on" % maxi(_since, _in_page), at)
			break
		if ends.size() >= campaigns and _place.begins_with("title"):
			break  # a whole campaign, and home again
	_hear()
	if not seam.is_empty() and not arrived:
		_find("NOT THERE", "it did not come out where it has to: %s" % seam, place())
	over.emit()


## Is it through the seam, now that it stands `at`?
func _is_through(at: String) -> bool:
	if seam.is_empty():
		return false
	if seam.has("ends"):
		return at.begins_with("title") and ends == ([seam["ends"]] as Array[String])
	_was_over = _was_over or at.begins_with(seam["over"])
	return _was_over and at == seam["to"]


# --- looking ------------------------------------------------------------------------------------

func _look() -> Array[Dictionary]:
	var t0 := Time.get_ticks_usec()
	_eyes.look(get_tree().root, get_viewport().get_visible_rect(), Vector2(rng.randf(), rng.randf()))
	looked += Time.get_ticks_usec() - t0
	var front := _front()
	return _eyes.found.filter(func(f: Dictionary) -> bool: return bool(f["enabled"]) and (front == null or front.is_ancestor_of(f["on"]) or f["on"] is PanelTabs))


## The page that lies over everything else, if one does: what is under it is not meant to be pressed.
func _front() -> Node:
	var layer := WorldPanels.layer()
	if layer != null and layer.standing():
		return layer
	return game.overlay if is_instance_valid(game.overlay) else null


func _wait(seconds: float) -> void:
	var until := clock + seconds
	while clock < until:
		await get_tree().process_frame


## What can be pressed when the picture has come to rest, or at once now and then.
func _rest() -> Array[Dictionary]:
	var from := clock
	var before := ""
	var hasty := rng.randf() < HASTY
	var real := Time.get_ticks_msec()
	while clock - from < PATIENCE or Time.get_ticks_msec() - real < REAL_PATIENCE * 1000.0:
		await _wait(LOOKS)
		var seen := _look().filter(func(f: Dictionary) -> bool: return _worth(f) > 0.0)
		var now := ",".join(seen.map(func(f: Dictionary) -> String: return "%s%s" % [f["key"], "" if f["board"] else str((f["at"] as Vector2).snappedf(4.0))]))
		if seen.all(func(f: Dictionary) -> bool: return f["on"] is PanelTabs) and Time.get_ticks_msec() - real < REAL_PATIENCE * 500.0:
			before = now  # the tabs are always there: the place itself is not ready
			continue
		if not seen.is_empty() and (hasty or now == before or clock - from > RESTS):
			return seen
		before = now
	return []


## How much it likes to press `f`.
func _worth(f: Dictionary) -> float:
	var likes := _likes(f)
	if not seam.is_empty() and likes < 100.0:
		if f["on"] is PanelTabs or f["on"] is RaidBoardPageTab or f["board"] and _board() != null:
			likes *= 0.2
		return pow(likes * (4.0 if f["on"].name == &"Go" else 1.0), 3.0)
	if brisk and likes < 100.0:
		var says := String(f["words"]).to_lower()
		if _front() != null or game.overlay != null:  # out of the page again, sooner or later
			return likes * (12.0 if says.contains("back") or says.contains("resume") or says.contains("main menu") else 1.0)
		if f["on"] is PanelTabs and says.contains("pause") and step - _home > LEAVES and not _over and _board() == null:
			return 40.0  # it is time to go home
		if f["on"] is PanelTabs or f["on"] is RaidBoardPageTab:
			return likes * 0.2
		if f["on"].name == &"Go":  # STEP and START of a raid
			return likes * 4.0
	return likes


## The page on show without what lies over it, by its kind.
func _page() -> String:
	var c := game.gs.c if game.gs != null else null
	var sort := String(c.offer.kind) if c != null and c.offer != null else ""
	var script := game.view.get_script() as Script if is_instance_valid(game.view) else null
	return "%s %s %s%s" % [c.screen if c != null else "", sort, script.get_global_name() if script != null else &"", " raid %s" % _board().phase if _board() != null else (" gain" if _gains() else "")]


## The sheet of raid upgrades lies over the city.
func _gains() -> bool:
	return game.find_children("*", "RaidGainSheet", true, false).any(func(n: Node) -> bool: return (n as Control).is_visible_in_tree())


## Is it time to go home to the title?
func _goes_home() -> bool:
	if _over or game.gs == null:
		return false
	if everywhere:
		if _board() != null and _board().phase == RaidBoardPart.PLAN and _raid_now().begins_with("[] ") and step - _came < LINGERS:
			return false  # something has to lie there first
		return int(pages.get(_page(), 1)) == 0
	return step - _home > LEAVES and not ((brisk or _told.has("raid")) and _board() != null)


func _likes(f: Dictionary) -> float:
	var says := String(f["words"]).to_lower()
	if says.contains("main menu"):
		return (1.0e5 if everywhere else 6.0) if _goes_home() else 0.0
	if NEVER.any(func(w: String) -> bool: return says.contains(w)):
		return 0.0
	var w := 1.0
	if f["on"] == first or (_left != "" and String(f["key"]).contains("/Breach]")):
		return 1.0e6
	if everywhere and f["on"] is PanelTabs and says.contains("pause") and _front() == null and _goes_home():
		return 1.0e5
	if f["on"] is PanelTabs:
		w = 0.3 if _front() == null else 0.6 * _in_page
	elif f["board"]:
		w = 8.0 if f["key"] == _pressed else 4.0  # a room is chosen with one press and entered with the next
	elif f["on"] is FwHandCard:
		var s := game.view as FwFightScreen
		w = 3.0 if s != null and s.controller != null and s.controller.picked < 0 and s.controller.playable((f["on"] as FwHandCard).index) else 0.05
	elif f["on"] is FwSendSticker:
		var s := game.view as FwFightScreen
		var could := false
		if s != null and s.controller != null and s.controller.state != null:
			could = range(s.controller.state.hand.size()).any(func(h: int) -> bool: return s.controller.playable(h))
		w = 0.3 if could else 8.0
	elif String(f["key"]).begins_with("Shield"):
		w = 6.0  # it covers the board until it is pressed
	elif says == "back" and not f["button"]:
		w = 0.12 * (1.0 + _since)
	elif not f["button"]:
		w = 0.2 if _front() == null else 0.6
	elif not brisk and String(f["key"]).contains("Move_leave") and _place.begins_with("safe") and step - _came < LINGERS:
		w = 0.1
	elif ONWARD.any(func(o: String) -> bool: return says.contains(o)):
		w = 4.0 if _since < STUCK_AFTER / 2 else 8.0
	elif SELDOM.any(func(o: String) -> bool: return says.contains(o)):
		w = 0.12 * (1.0 + _since)
	return w / (1.0 + 2.0 * float(_tried.get(f["key"], 0)))


# --- pressing -----------------------------------------------------------------------------------

func _point(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	m.relative = at - _at
	_at = at
	get_viewport().push_input(m, true)


func _button(down: bool) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = down
	b.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	b.position = _at
	b.global_position = _at
	get_viewport().push_input(b, true)


## The pointer is over `c` when it is at `at`: null, or what is there instead.
func _in_the_way(c: Control, at: Vector2) -> Control:
	_point(at)
	var top := get_viewport().gui_get_hovered_control()
	return null if top == c or (top != null and c.is_ancestor_of(top)) else top if top != null else c


func _box(c: Control) -> Rect2i:
	return Rect2i(c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size))


## `top` belongs to a page that lies over all of the picture, and over `c` with it.
func _on_a_page(top: Control, c: Control) -> bool:
	var most := get_viewport().get_visible_rect().get_area() * WHOLE
	var n: Node = top
	while n != null and not n.is_ancestor_of(c):
		var page := n as Control
		if page != null and (String(page.name).ends_with("Picker") or page.name == &"SlapStack"):
			return true  # a sheet that is meant to lie over what opened it
		if page != null and (page == top or page.mouse_filter == Control.MOUSE_FILTER_STOP) and (page.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, page.size)).get_area() >= most:
			return true
		n = n.get_parent()
	return false


func _press_one(seen: Array[Dictionary]) -> bool:
	var left := seen.duplicate()
	while not left.is_empty():
		var f := _choose(left)
		left.erase(f)
		if not is_instance_valid(f["on"]):
			continue
		for at: Vector2 in f["points"]:
			if get_viewport().get_visible_rect().has_point(at) and (f.has("first") or _in_the_way(f["on"], at) == null):
				_point(at)
				await get_tree().process_frame
				await get_tree().process_frame
				_do(f, at)
				await get_tree().process_frame
				return true
		if OS.has_environment("MOUSE_SEES"):
			var top := _in_the_way(f["on"], f["at"])
			print("     cannot press %s: %s" % [f["key"], str(top.get_path()) if top != null else "outside"])
	return false


func _do(f: Dictionary, at: Vector2) -> void:
	step += 1
	if out != "" and not _over and not _place.begins_with("title") and FileAccess.file_exists(game.slots.path_of(1)):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(game.slots.path_of(1)), out.path_join(BEFORE_THE_END))
	if pictures and out != "" and DisplayServer.get_name() != "headless":
		get_viewport().get_texture().get_image().save_png(out.path_join("press_%03d.png" % step))
	_in_page = _in_page + 1 if _front() != null else 0
	if _in_page == 0:
		_since += 1  # reading is no standstill
	_raid_before = _raid_now()
	_tried[f["key"]] = int(_tried.get(f["key"], 0)) + 1
	_pressed = f["key"]
	_asked = f["key"]
	if String(f["words"]).to_lower().contains("main menu"):
		_home = step
		_was_there = _signs
		pages[_page()] = int(pages.get(_page(), 0)) + 1
		_fought = _board() != null and not game.gs.raid_left.is_empty()  # before the posts are the player's nothing is kept, and nothing lost
		_raid_was = _raid_now()
		_phase_was = _board().phase if _board() != null else &""
		_frames_were = _board().model.frames.size() if _board() != null else 0
		_left = _campaign()
	been[_place] = int(been.get(_place, 0)) + 1
	var line := "%4d %7.1fs %-14s %s at %d, %d" % [step, clock, _place, f["key"], at.x, at.y]
	if OS.has_environment("MOUSE_TIMES"):
		print("     real %.1f s, of it looking %.1f s, frames %d" % [Time.get_ticks_msec() / 1000.0, looked / 1e6, Engine.get_process_frames()])
	print(line)
	_last.append(line)
	while _last.size() > KEPT * 2:
		_last.pop_front()
	first = null
	_button(true)
	_button(false)


func _kin(f: Dictionary) -> Variant:
	return f["on"] if f["board"] else f["words"]


func _choose(from: Array) -> Dictionary:
	var board := _board()
	if board != null and board.marks.hands.person != "" and _raid_now() == _raid_before and String(_pressed).begins_with("site"):  # that post did not take them: the photo takes them back
		for f: Dictionary in from:
			if String(f["key"]).begins_with("Crew_" + board.marks.hands.person):
				return f
	var alike: Dictionary = {}  # the places of one board, and signs that say the same, count as one
	for f: Dictionary in from:
		alike[_kin(f)] = int(alike.get(_kin(f), 0)) + 1
	var sum := 0.0
	var worth: Array[float] = []
	for f: Dictionary in from:
		var w := _worth(f) / float(alike[_kin(f)])
		worth.append(w)
		sum += w
	var at := rng.randf() * sum
	for i in from.size():
		at -= worth[i]
		if at <= 0.0:
			return from[i]
	return from[-1]


# --- what is wrong ------------------------------------------------------------------------------

func _hear() -> void:
	for e: Dictionary in ear.take():
		if String(e["where"]).contains("rendering/dummy"):
			continue  # a headless game has no pictures to read back
		_find("ERROR", "%s\n%s\n%s" % [e["what"], e["where"], e["way"]], place(), "%s|%s" % [e["what"], e["where"]])


## Signs that are not where they can be pressed, words that are cut: told when it is so at two looks in a row.
func _check(seen: Array[Dictionary]) -> void:
	var now: Dictionary = {}
	var front := _front()
	for f in _eyes.found:
		if (front == null or front.is_ancestor_of(f["on"])) and f["button"] and not f["scrolls"] and float(f["shown"]) > 0.02 and float(f["shown"]) < 0.6:  # all of it: put away
			now["OUTSIDE|%s" % f["key"]] = "%d %% of it is in the picture: %s" % [roundi(float(f["shown"]) * 100.0), f["area"]]
	for c in _eyes.words:
		if is_instance_valid(c) and MouseEyes.is_cut(c):
			now["CUT OFF|%s" % _eyes._key(c)] = "\"%s\" in %d px" % [c.get("text"), c.size.x]
		if is_instance_valid(c) and _inner.search(String(c.get("text"))) != null:
			now["INNER NAME|%s" % _eyes._key(c)] = "\"%s\"" % c.get("text")
	var state := "%s:%s" % [_place, ",".join(seen.map(func(f: Dictionary) -> String: return f["key"] if not f["board"] else ""))]
	if not _swept.has(state):
		_swept[state] = true
		for f in seen:
			if not f["button"] or not is_instance_valid(f["on"]) or float(f["shown"]) < 0.6:  # on its way in or out
				continue
			var under: Array[Control] = []
			for at: Vector2 in f["points"]:
				var top := _in_the_way(f["on"], at)
				if top != null and top != f["on"] and not _on_a_page(top, f["on"]):
					under.append(top)
			if under.size() >= 3:
				now["COVERED|%s" % f["key"]] = "%d of 5 points lie under %s (%s under %s)" % [under.size(), _eyes._key(under[0]), _box(f["on"]), _box(under[0])]
				_swept.erase(state)
	for k: String in now:
		if _odd.has(k):
			_find(k.get_slice("|", 0), "%s: %s" % [k.get_slice("|", 1), now[k]], _place, k)
	_odd = now
	if DisplayServer.get_name() != "headless":
		await _look_at_pictures(seen)
	await get_tree().process_frame


## Did the last press change anything: the place, the campaign, what can be pressed and where, any word?
func _answer(seen: Array[Dictionary]) -> void:
	var stands := hash([_place, moves, _eyes.raid, seen.map(func(f: Dictionary) -> Array: return [f["key"], Vector2i(f["at"]) if not f["button"] else _box(f["on"])] if is_instance_valid(f["on"]) else []),
			_eyes.words.map(func(c: Control) -> Variant: return c.get("text") if is_instance_valid(c) else null)])
	if _asked != "":
		var told: Array = answers.get_or_add(_asked, [0, 0])
		told[0] += 1
		told[1] += 1 if stands == _stood else 0
	_asked = ""
	_stood = stands


## Every sign once: is it in the picture at all? And what looks like a sign and is none?
func _look_at_pictures(seen: Array[Dictionary]) -> void:
	for f in seen:
		var c: Control = f["on"] if is_instance_valid(f["on"]) else null
		if c == null or not f["button"] or f["board"] or _shown.has(f["key"]) or not c.is_visible_in_tree():
			continue
		_shown[f["key"]] = true
		var much := await MousePicture.share(c)
		if much >= 0.0 and much < MousePicture.LEAST:
			_find("NOT SEEN", "%s: %d %% of its place is drawn by it, %s" % [f["key"], roundi(much * 100.0), _box(c) if is_instance_valid(c) else Rect2i()], _place, "NOT SEEN|%s" % f["key"])
	for c: VerbSticker in get_tree().root.find_children("*", "VerbSticker", true, false):
		var key := _eyes._key(c)
		if c.disabled or _shown.has("dead " + key) or not c.is_visible_in_tree() or _eyes.found.any(func(f: Dictionary) -> bool: return is_instance_valid(f["on"]) and (f["on"] == c or (f["on"] as Node).is_ancestor_of(c))):
			continue
		if not _shown.has("maybe " + key):
			_shown["maybe " + key] = step
			continue  # it may be on its way out: the next look tells
		if int(_shown["maybe " + key]) == step:
			continue
		_shown["dead " + key] = true
		_point(_box(c).get_center())
		var top := get_viewport().gui_get_hovered_control()
		if top != null and _eyes.found.any(func(f: Dictionary) -> bool: return f["button"] and is_instance_valid(f["on"]) and f["on"] == top):
			continue  # the place to press lies over it, by itself
		_find("NO SIGN", "%s looks like one and takes no press, %s" % [key, _box(c)], _place, "NO SIGN|%s" % key)


func _find(kind: String, what: String, at: String, once: String = "") -> void:
	if once != "" and _told.has(once):
		_told[once]["times"] += 1
		return
	var f := {"kind": kind, "what": what, "place": at, "step": step, "clock": snappedf(clock, 0.1), "times": 1, "last": _last.slice(-KEPT * 2), "picture": ""}
	if out != "" and DisplayServer.get_name() != "headless":
		f["picture"] = "%s_%03d.png" % [kind.to_lower().replace(" ", "_"), findings.size()]
		get_viewport().get_texture().get_image().save_png(out.path_join(f["picture"]))
	if once != "":
		_told[once] = f
	findings.append(f)
	print("FOUND %s at step %d in %s: %s" % [kind, step, at, what])
