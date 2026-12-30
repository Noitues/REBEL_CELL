class_name PanelFacts
extends RefCounted
## What the panels say, read once from the state when one opens. Plain values, no nodes, nothing is changed. The pages know nothing else,
## so another set of rules only has to fill this.
##
## A sign is {"of": the set it is drawn from (PanelKit.sign), "id": its id there}. A thing is {"sign", "name", "says"}.

# --- HQ ---
## The wheel /root: the health of the HQ in percent, and its wedges in the order they crack. A wedge is {"sticker": a thing or empty,
## "cracks_at": percent}.
var health := 100
var wedges: Array[Dictionary] = []
## What the boss can do (things with "gone": lost for good), in its own order.
var powers: Array[Dictionary] = []
## Who they are, for their paper: {"name", "letterhead", "color"}.
var corp: Dictionary = {}
## The places that are ours: things with "count", "names" (each place's own), "down" (broken) and "who" (ids of the people there).
var places: Array[Dictionary] = []
var heat := 0
var heat_most := 100
var heat_marks: Array[int] = []

# --- for the raid ---
## What can be laid: things with "left" and "from" (things: who or what brings it).
var traps: Array[Dictionary] = []
## Combos landed so far, of so many; upgrades carried (things with "rank"). Both need the raid's book.
var combos: Array[String] = []
var carried: Array[Dictionary] = []
var book: RaidBoardBook = null

# --- crew ---
## Everyone, the one who is out first. A person is {"id", "name", "face" (class id of the photo), "sign", "job", "level", "hp", "hp_most",
## "out", "record" ([[number, word]]), "deck" ([id]), "hand" ([id]), "to_come" ([id]), "wheel" ({slices, firmware}), "talents", "implants"
## (things), "post" (a thing or empty), "brings" (things), "says"}. In the four-wedge fight a card is a BuffCard's dictionary in place of an
## id, "wheel" is empty, and "helps" is what the person can do once in somebody else's fight (a thing with "used", or none).
var people: Array[Dictionary] = []
## Those who did not come back, the same way.
var lost: Array[Dictionary] = []
## The last run in one line, empty before the first.
var last_run := ""

# --- a choice that waits ---
## What may be chosen now, empty when nothing may: {"of": &"talent", &"upgrade" or &"root", "at": the person's id or the wedge, "offers":
## things}, for an upgrade also "skip": true when none may be taken. Only the city gives this: from anywhere else the open slot is shown and
## stays open. A person with an open slot has "open". A sticker for /root is put on any wedge that has none, cracked or not.
var choice: Dictionary = {}
## An upgrade waits to be chosen.
var upgrade_open := false
## A sticker for /root waits: every wedge without one calls.
var root_open := false
## The stickers on /root may be moved now: in the city, between raids.
var may_move := false


## Today's game, read from the scene that carries the panels and from RunManager.
static func of_game(scene: Node) -> PanelFacts:
	var f := PanelFacts.new()
	var run := RunManager.netrun
	var c := RunManager.campaign
	if run != null and not run.run.is_over():
		c = run.campaign if run.campaign != null else c
	if c == null:
		return f
	var lookup := RunManager.lookup()
	f._read_hq(c, lookup)
	var out_id: StringName = run.run.operative.id if run != null and not run.run.is_over() and run.run.operative != null else &""
	for op in c.roster:
		if op == null:
			continue
		var now := run.run.operative if op.id == out_id else op
		var q := _person(now, c, lookup)
		if not op.alive:
			f.lost.append(q)
		elif op.id == out_id:
			q["out"] = "OUT NOW"
			_add_run(q, run.run)
			_read_fight(q, _fight_of(scene))
			f.people.push_front(q)
		else:
			f.people.append(q)
	if not c.last_run.is_empty():
		var who := c.get_operative(StringName(String(c.last_run["operative"])))
		f.last_run = "Last run: %s, %d Cycles, Heat +%d" % [who.name if who != null else "", int(c.last_run["cycles"]), int(c.last_run["heat"])]
	return f


func _read_hq(c: CampaignState, lookup: ContentLookup) -> void:
	var cfg := RunManager.config()
	heat = c.heat
	heat_most = cfg.heat_max
	heat_marks = HeatRules.band_levels(c, cfg)
	# Today an Exploit is what weakens them at the breach.
	var them := lookup.get_content(c.corporation_id) as CorporationData
	if them != null:
		corp = {"name": TextDb.t(them, "display_name"), "letterhead": CorpPaperPanel.letterhead_of(them), "color": Palette.corp_color(c.corporation_id)}
		for e in them.exploits:
			var tag := SiteMarker.exploit_tag(them, int(e.exploit_type))
			powers.append({"sign": {}, "name": String(tag.get("name", "")), "says": String(tag.get("effect", "")), "gone": c.exploits.has(int(e.exploit_type))})
	if c.grid == null:
		return
	health = roundi(100.0 * c.grid.home_integrity / maxi(1, c.grid.home_max_integrity))
	var stuck: Array[Dictionary] = []
	for id: String in c.grid.home_built_in:
		stuck.append(_asset(StringName(id), lookup))
	for id in c.grid.assets_on(c.grid.home_site_id):
		stuck.append(_asset(id, lookup))
	set_wedges(stuck)
	var kinds: Dictionary = {}  # node type -> place, in the order of the site ids
	for site in c.grid.claimed_ids():
		if c.grid.is_home(site):
			continue
		var kind := c.grid.node_type_of(site)
		var node := lookup.get_content(kind) as NetworkNodeData
		if node == null:
			continue
		if not kinds.has(kind):
			kinds[kind] = {"sign": {"of": "node", "id": kind}, "name": TextDb.t(node, "display_name"), "says": TextDb.t(node, "description"), "count": 0, "names": [], "down": false, "who": []}
			places.append(kinds[kind])
		var q: Dictionary = kinds[kind]
		q["count"] += 1
		q["down"] = q["down"] or not c.grid.is_active_node(site)
		if c.grid.stationed_on(site) != &"":
			q["who"].append(c.grid.stationed_on(site))
	var counts: Dictionary = {}
	for id in c.armory:
		counts[id] = int(counts.get(id, 0)) + 1
	var ids := counts.keys()
	ids.sort_custom(_by_name)
	for id: StringName in ids:
		var t := _asset(id, lookup)
		t["left"] = counts[id]
		t["from"] = []
		traps.append(t)


## `words` without the names of combos that nobody has landed yet.
func known_words(words: String) -> String:
	if book == null:
		return words
	var out := words
	for m in RegEx.create_from_string(" \\(([^)]*)\\)").search_all(words):
		var landed: Array[String] = []
		var any := false
		for q: Dictionary in book.combos:
			if RegEx.create_from_string("\\b%s\\b" % q["name"]).search(m.get_string(1)) != null:
				any = true
				if combos.has(String(q["id"])):
					landed.append(String(q["name"]))
		if any:
			out = out.replace(m.get_string(), "" if landed.is_empty() else " (%s)" % ", ".join(landed))
	for q: Dictionary in book.combos:
		if not combos.has(String(q["id"])):
			out = out.replace(" like a %s" % q["name"], "")
	return out


## The five wedges of /root with the stickers `stuck` on the first of them.
func set_wedges(stuck: Array[Dictionary]) -> void:
	wedges.clear()
	for i in RootWheel.WEDGES:
		@warning_ignore("integer_division")
		wedges.append({"sticker": stuck[i] if i < stuck.size() else {}, "cracks_at": 100 - (i + 1) * 100 / RootWheel.WEDGES})


static func _asset(id: StringName, lookup: ContentLookup) -> Dictionary:
	var a := lookup.get_content(id) as DefenseAssetData
	return {"sign": {"of": "asset", "id": id}, "name": TextDb.t(a, "display_name") if a != null else String(id), "says": TextDb.t(a, "description") if a != null else ""}


static func _person(op: OperativeState, c: CampaignState, lookup: ContentLookup) -> Dictionary:
	var job := lookup.get_content(op.class_id) as ClassData
	var q := {"id": op.id, "name": op.name, "face": op.class_id, "sign": {"of": "job", "id": op.class_id}, "job": TextDb.t(job, "display_name") if job != null else "",
		"level": "RANK %d" % op.rank, "hp": op.hp, "hp_most": op.max_hp, "out": "", "deck": op.deck.duplicate(), "hand": [], "to_come": [],
		"wheel": {"slices": op.slot_slice_ids.duplicate(), "firmware": op.slot_firmware_ids.duplicate()}, "talents": [], "implants": [], "post": {}, "brings": [], "says": "",
		"record": [[op.runs_completed, "runs"], [op.fights_won, "fights"], [op.elites_beaten, "elites"]]}
	# What their class does at a place in a raid.
	if job != null:
		var does := PackedStringArray()
		for te in job.station_bonus:
			if te != null:
				does.append(Codex.describe_triggered(te).trim_prefix("on raid start: "))
		q["says"] = ". ".join(does)
	for id in op.daemon_ids:
		var d := lookup.get_content(id) as DaemonData
		if d != null:
			q["implants"].append({"sign": {"of": "daemon", "id": id}, "name": TextDb.t(d, "display_name"), "says": TextDb.t(d, "description")})
	var site := CampaignRules.stationed_site(c, op.id)
	if site != &"":
		var kind := c.grid.node_type_of(site)
		var corp := lookup.get_content(c.corporation_id) as CorporationData
		var at := corp.city_grid.get_site(site) if corp != null and corp.city_grid != null else null
		q["post"] = {"sign": {"of": "node", "id": kind}, "name": TextDb.t(at, "display_name") if at != null else String(site), "says": ""}
	return q


## StringNames sort by where they lie in memory, not by their letters.
static func _by_name(a: StringName, b: StringName) -> bool:
	return String(a) < String(b)


static func _add_run(q: Dictionary, run: RunState) -> void:
	q["record"][1][0] += run.combats_won
	q["record"][2][0] += run.elites_defeated


## A fight's own hands. What is still to come is told by name, never in its order.
static func _read_fight(q: Dictionary, s: CombatState) -> void:
	if s == null or s.player == null:
		return
	q["hp"] = s.player.hp
	q["hp_most"] = s.player.max_hp
	q["hand"] = s.hand.duplicate()
	var left := s.draw_pile.duplicate()
	left.sort_custom(_by_name)
	q["to_come"] = left


static func _fight_of(scene: Node) -> CombatState:
	var fight: Node = scene.get("combat_scene") if "combat_scene" in scene else scene
	if fight == null or not "engine" in fight or fight.get("engine") == null:
		return null
	return fight.get("engine").state()
