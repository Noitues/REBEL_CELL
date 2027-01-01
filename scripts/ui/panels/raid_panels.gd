class_name RaidPanels
extends Node
## The panels always within reach over the raid board (docs/storyboards/transitions/PA_open.md): while one is open the board is held
## (RaidBoardView.hold) and goes on from the same moment; HQ and CREW say what the shown frame says. Whoever mounts the board mounts this
## beside it, after it.

const CARDS := RaidBoardView.CARDS

var board: RaidBoardView
var panels: PanelLayer:
	get:
		return WorldPanels.layer()
## (mode) -> PanelFacts: what the campaign knows (people, HQ, places); the raid's own facts are laid over it.
var campaign := Callable()

var _was_held := false


## Lets the panels know of `p_board` in `scene`. `p_campaign`: see `campaign`; empty: today's game.
static func mount(scene: Node, p_board: RaidBoardView, p_campaign: Callable = Callable()) -> RaidPanels:
	var r := RaidPanels.new()
	r.name = "RaidPanels"
	r.board = p_board
	r.campaign = p_campaign
	scene.add_child(r)
	WorldPanels.here(r, &"raid", r._hold).own_esc = true
	WorldPanels.facts(r, r.facts)
	return r


## Esc nobody else wanted. It closes the page of combos first: the board itself hears nothing while that page holds it.
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel") or board == null or panels.standing() or WorldPanels.place().node != self:
		return
	get_viewport().set_input_as_handled()
	if board.page.visible:
		board.close_page()
	else:
		panels.open(&"pause")


## The page of combos holds the board too: under it the board stays held when a panel closes. On the way to the posts and back another place has
## the screen, so this is not asked: there the board is switched off by whoever flies.
func _hold(on: bool) -> void:
	if not is_instance_valid(board):
		return
	if on:
		_was_held = board.held
	board.hold(on or _was_held)


## What the campaign knows, with what the board shows now laid over it.
func facts(mode: StringName) -> PanelFacts:
	var f: PanelFacts = campaign.call(mode) if campaign.is_valid() else PanelFacts.new()
	var m := board.model
	var now := board.marks.frame()
	if m == null or now.is_empty():
		return f
	f.book = m.book
	var end: Dictionary = (now.get("result", {}) as Dictionary).get("hq", {})
	if not end.is_empty() and not f.root.is_empty():  # the raid is over: what it did to our HQ is told already
		f.root["health"] = "%d%%" % int(end["after"])
	f.combos = landed(m, now)
	f.carried.clear()
	for q: Dictionary in now.get("carried", m.data.get("carried", [])):
		var says := m.book.upgrade_words(q["id"], int(q["rank"]))
		f.carried.append({"sign": {"of": "upgrade", "id": q["id"]}, "name": m.book.of("upgrades", q["id"]).get("name", q["id"]), "rank": int(q["rank"]), "says": says, "short": PanelKit.first_line(says)})
	_lay_traps(f, m, now)
	_lay_posts(f, m, now)
	return f


## The combos on the page at the shown frame: those of raids before and those landed so far.
static func landed(m: RaidBoardModel, now: Dictionary) -> Array[String]:
	var out: Array[String] = []
	out.assign(m.data.get("known", []))
	for f: Dictionary in m.frames:
		for c: Dictionary in f["combos"]:
			if String(c["word"]) != "" and not out.has(String(c["kind"])):
				out.append(String(c["kind"]))
		if is_same(f, now):
			break
	return out


func _lay_traps(f: PanelFacts, m: RaidBoardModel, now: Dictionary) -> void:
	var from: Dictionary = {}  # kind -> what the campaign says brings it
	for t in f.traps:
		from[String(t["sign"]["id"])] = t["from"]
	f.traps.clear()
	var stock: Dictionary = now["stock"]
	var words: Dictionary = m.data.get("trap_words", {})
	for c: Array in CARDS:
		var kind := String(c[0])
		var left := int(stock.get("roadblocks", 0)) if kind == "WALL" else int((stock.get("traps", {}) as Dictionary).get(kind, 0))
		f.traps.append({"sign": {"of": "trap", "id": kind}, "name": c[1], "left": left, "from": from[kind] if from.has(kind) else _bringers(m, kind),
			"says": String(words.get(kind, RaidBoardView.WALL_SAYS if kind == "WALL" else ""))})


## Who of the crew brings `kind`, as the raid's book has it.
static func _bringers(m: RaidBoardModel, kind: String) -> Array:
	var out: Array = []
	for q: Dictionary in m.data["crew"]:
		var job := m.book.of("classes", q["cls"])
		if (job.get("brings", []) as Array).has(kind) or (kind == "WALL" and int(job.get("roadblocks", 0)) > 0):
			out.append({"sign": {"of": "class", "id": q["cls"]}, "name": q["sign"], "says": q["cls"]})
	return out


## Everyone stands where the board has them.
func _lay_posts(f: PanelFacts, m: RaidBoardModel, now: Dictionary) -> void:
	var at: Dictionary = {}  # name -> index of the site
	for q: Array in now["posts"]:
		at[String(q[0])] = int(q[1])
	var hit: Array = (m.data["targets"] as Array).map(func(t: Dictionary) -> String: return t["name"])
	for q in f.people:
		if not q.get("hurt", false):
			q["out"] = ""
		var i: int = at.get(String(q["name"]), -1)
		q["post"] = {}
		if i >= 0:
			var site: Dictionary = m.data["sites"][i]
			q["post"] = {"sign": {"of": "site", "id": site["kind"]}, "name": site["name"], "says": "", "hit": hit.has(site["name"])}
			for p in f.places:
				p["who"].erase(q["id"])
				if (p["names"] as Array).has(site["name"]):
					p["who"].append(q["id"])
