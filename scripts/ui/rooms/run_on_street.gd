class_name RunOnStreet
extends RefCounted
## A run as the World's street needs it, in plain values: the seam between the campaign's rules and every picture of a run
## (`RunWorld`, `RunBridge`, `WorldRouteView`). They know nothing else of the rules; another set of rules only has to fill this.

const VERSION := 1
## The room of the guided first fight (`StreetSession.guided`): the rules know none for it. In the picture it is one more house, the first of its street, and
## the ways to the run's first rooms begin there.
const DOOR := "door"

var site := ""
var tier := 1
## Where in the city its site lies (`CityCampaign.place_of`): (the city's place, which stretch of its street, from 0).
var place := Vector2i(CityViewModel.NOWHERE, 0)
var corp := ""
## The run at their HQ: its street is the one that runs at THE GENOME CORE.
var at_their_hq := false
## {nodes: [{id, layer, index, type, elite, foe: the enemy that waits there, "" for nobody}], edges: [{a, b}]}; ids are strings.
var graph: Dictionary = {}
var current := ""
var visited: Array = []
## Who waits in the fights and elites, as their fight is titled: room -> name. The target and the boss are not in it: their word is said already.
var enemies: Dictionary[String, String] = {}
## The rooms that may be gone into now.
var options: Array = []
## A room waits: the run stands in `current` and not before a choice.
var in_room := false
## Who runs: {"class_id", "name"}.
var who: Dictionary = {}
## No elite has been fought in this campaign: the street says what one is.
var elite_new := false
## The first street of a campaign, and no room of it has been gone into: a room that is chosen still asks for its second press.
var room_new := false
## At their HQ: what the boss is called, and the five powers as `HqFacts.powers` has them, from the foot of the Core up: {name, out}. Else empty.
var boss := ""
var powers: Array[Dictionary] = []


## The run that is open in session `s`; null when none is.
static func of(s: BCampaignSession) -> RunOnStreet:
	if s == null or s.c == null or s.c.street == null:
		return null
	var st: StreetState = s.c.street
	var r := RunOnStreet.new()
	r.site = st.site_id
	r.corp = s.c.corp.to_lower()
	r.elite_new = not s.c.fights.any(func(f: Dictionary) -> bool: return String(f.get("type", "")) == StreetNodeState.T_ELITE)
	r.room_new = s.ss != null and s.ss.street_ord == 0 and st.path.is_empty()
	r.at_their_hq = st.boss
	r.place = CityCampaign.place_of(st.site_id)
	for q: Dictionary in s.c.sites:
		if String(q["id"]) == st.site_id:
			r.tier = int(q["tier"])
	r.graph = graph_of(st)
	if s.ss != null:
		r._read_enemies(st, s.ss)
	r.current = str(st.pos) if st.pos >= 0 else ""
	for id in st.path:
		r.visited.append(str(id))
	r.in_room = s.c.screen in BCampaignSession.STREET_SCREENS and s.c.screen != BCampaignState.SCREEN_NETRUN
	if not r.in_room:
		for n in st.next_nodes():
			r.options.append(str(n.id))
	for o in s.c.crew:
		if o.id == st.op:
			r.who = {"class_id": BHqLook.CLASS_BUST.get(o.cls, &""), "name": o.cs}
	if st.boss:
		r._read_boss(s)
	elif s.ss != null and (s.ss.guided or s.guided_done and s.ss.street_ord == 0):
		r._put_door()
	return r


## The run has been to the `DOOR` or is in there; its own rooms all stand one step further on.
func _put_door() -> void:
	for n: Dictionary in graph["nodes"]:
		if int(n["layer"]) == 1:
			graph["edges"].append({"a": DOOR, "b": n["id"]})
		n["layer"] = int(n["layer"]) + 1
	graph["nodes"].push_front({"id": DOOR, "layer": 1, "index": 0, "type": RoomMaterial.FIGHT_KIND, "elite": false, "foe": FwContent.shared().guide.enemy})
	graph["layers"] = int(graph["layers"]) + 1
	visited.push_front(DOOR)
	if current == "":
		current = DOOR


func _read_enemies(st: StreetState, ss: StreetSession) -> void:
	var foes := {}
	for n in st.nodes():
		foes[str(n.id)] = ss.foe_of(n)
		if n.type == StreetNodeState.T_FIGHT or n.type == StreetNodeState.T_ELITE:
			var data: FwEnemyData = FwContent.shared().enemies.get(foes[str(n.id)])
			if data != null:
				enemies[str(n.id)] = data.display_name
	for n: Dictionary in graph["nodes"]:
		n["foe"] = foes.get(n["id"], "")


## Each power is out while the site it hangs on is ours.
func _read_boss(s: BCampaignSession) -> void:
	boss = CityCampaign.BOSS.to_upper()
	var data: Dictionary = (load(CityCampaign.BOSSES) as FwBossData).bosses[CityCampaign.BOSS]
	for key in data["abilities"]:
		var hangs_on: Variant = (data["sites"] as Dictionary).find_key(key)
		powers.append({"name": String(data["names"][key]).to_upper(), "out": String(s.c.site(hangs_on).get("state", "")) == "claimed"})


## What the climb is told of the boss.
func facts() -> HqFacts:
	var out := HqFacts.new()
	out.corp_name = corp
	out.boss = boss
	out.powers = powers
	out.who = who
	return out


## The rooms of `st` and the ways between them.
static func graph_of(st: StreetState) -> Dictionary:
	var nodes: Array = []
	var edges: Array = []
	for n in st.nodes():
		nodes.append({"id": str(n.id), "layer": n.layer, "index": n.idx, "type": RoomMaterial.FIGHT_KIND if n.type == StreetNodeState.T_BOSS else BStreetRooms.kit_kind(n.type), "elite": n.type == StreetNodeState.T_ELITE or n.type == StreetNodeState.T_BOSS})
		for to in n.links:
			edges.append({"a": str(n.id), "b": str(to)})
	return {"version": VERSION, "run": st.site_id, "layers": st.layers.size(), "nodes": nodes, "edges": edges}
