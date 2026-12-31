class_name RunOnStreet
extends RefCounted
## A run as the World's street needs it, in plain values: the seam between the campaign's rules and every picture of a run
## (`RunWorld`, `RunBridge`, `WorldRouteView`). They know nothing else of the rules; another set of rules only has to fill this.

const VERSION := 1

var site := ""
## The tier of its site, and its place among the sites of that tier (by their ids): together they say where in the city it lies.
var tier := 1
var order := 0
var corp := ""
## The run at their HQ: it has no street of a site.
var at_their_hq := false
## {nodes: [{id, layer, index, type, elite}], edges: [{a, b}]}; ids are strings.
var graph: Dictionary = {}
var current := ""
var visited: Array = []
## The rooms that may be gone into now.
var options: Array = []
## A room waits: the run stands in `current` and not before a choice.
var in_room := false
## Who runs: {"class_id", "name"}.
var who: Dictionary = {}


## The run that is open in session `s`; null when none is.
static func of(s: BCampaignSession) -> RunOnStreet:
	if s == null or s.c == null or s.c.street == null:
		return null
	var st: StreetState = s.c.street
	var r := RunOnStreet.new()
	r.site = st.site_id
	r.corp = s.c.corp.to_lower()
	r.at_their_hq = st.boss
	var same: Array = []
	for q: Dictionary in s.c.sites:
		if String(q["id"]) == st.site_id:
			r.tier = int(q["tier"])
	for q: Dictionary in s.c.sites:
		if int(q["tier"]) == r.tier:
			same.append(String(q["id"]))
	IdSort.sort_ids(same)
	r.order = maxi(0, same.find(st.site_id))
	r.graph = graph_of(st)
	r.current = str(st.pos) if st.pos >= 0 else ""
	for id in st.path:
		r.visited.append(str(id))
	r.in_room = s.c.screen in BCampaignSession.STREET_SCREENS and s.c.screen != BCampaignState.SCREEN_NETRUN
	if not r.in_room:
		for n in st.next_nodes():
			r.options.append(str(n.id))
	for o in s.c.crew:
		if o.id == st.op:
			r.who = {"class_id": StringName(o.cls.to_lower()), "name": o.cs}
	return r


## The rooms of `st` and the ways between them.
static func graph_of(st: StreetState) -> Dictionary:
	var nodes: Array = []
	var edges: Array = []
	for n in st.nodes():
		nodes.append({"id": str(n.id), "layer": n.layer, "index": n.idx, "type": RoomMaterial.FIGHT_KIND if n.type == StreetNodeState.T_BOSS else BStreetRooms.kit_kind(n.type), "elite": n.type == StreetNodeState.T_ELITE or n.type == StreetNodeState.T_BOSS})
		for to in n.links:
			edges.append({"a": str(n.id), "b": str(to)})
	return {"version": VERSION, "run": st.site_id, "layers": st.layers.size(), "nodes": nodes, "edges": edges}
