class_name BStreetInfo
extends RefCounted
## SC5a: the words and numbers of the netrun street's HUD (header orientation line, hover card, final target note), read from
## the session's own street graph and config levers (`K.lv`), never typed as literals. Pure reads: nothing here changes state.

const KIND_ORDER: Array[String] = ["fight", "elite", "rack", "boss", "shop", "event"]


static func _t(s: StringName) -> String:
	return String(s)


## The final room of the street: the last layer's first node by id (null when the street is empty).
static func final_node(s: StreetState) -> StreetNodeState:
	if s == null or s.layers.is_empty():
		return null
	var best: StreetNodeState = null
	for n in s.layers[s.layers.size() - 1]:
		var node: StreetNodeState = n
		if best == null or node.id < best.id:
			best = node
	return best


## The orientation line in place words, no layer numbers: "server rack, 2 ways on, target vault" (the current room's name when
## the run stands in one, the ways on, the street's final target).
static func orient(s: StreetState) -> String:
	var ways: int = s.next_nodes().size()
	var fin: StreetNodeState = final_node(s)
	var parts: Array[String] = []
	var here: StreetNodeState = s.node(s.pos) if s.pos >= 0 else null
	if here != null:
		parts.append(BWords.node_word(here.type))
	var ways_word: String = _t(TranslationServer.translate("%d way on")) if ways == 1 else _t(TranslationServer.translate("%d ways on"))
	parts.append(ways_word % ways)
	if fin != null:
		parts.append(_t(TranslationServer.translate("target %s")) % BWords.node_word(fin.type).to_lower())
	return ", ".join(parts)


## The strength word of a fight node: only regular versus elite shows (boss: its own).
static func strength_word(n: StreetNodeState) -> String:
	if n.type == StreetNodeState.T_BOSS:
		return _t(TranslationServer.translate("boss"))
	if n.is_elite():
		return _t(TranslationServer.translate("elite"))
	return _t(TranslationServer.translate("regular"))


## Raid assets held by the street's unbanked fights (what a rack banks along with the credits).
static func unbanked_assets(s: StreetState) -> int:
	var n: int = 0
	for f in s.unb_fights:
		var held: Dictionary = (f as Dictionary).get("held", {})
		for k in held.keys():
			n += int(held[k])
	return n


## The kinds the links of node `n` open, in KIND_ORDER (each once).
static func onward_kinds(s: StreetState, n: StreetNodeState) -> Array[String]:
	var seen: Dictionary = {}
	for l in n.links:
		var o: StreetNodeState = s.node(l)
		if o != null:
			seen[o.type] = true
	var out: Array[String] = []
	for k in KIND_ORDER:
		if seen.has(k):
			out.append(k)
	return out


## The hover card of node `n`: {title, sub, rows: Array[String], onward: Array[String] (kinds)}. The numbers come from the levers
## and the street (rack restore and Heat as the session applies them in `finish_fight` / `next_floor`).
static func card(gs: BCampaignSession, n: StreetNodeState) -> Dictionary:
	var s: StreetState = gs.c.street
	var K: TakeoverContent = gs.K
	var rows: Array[String] = []
	var mid_rack: bool = n.type == StreetNodeState.T_RACK and n.layer < s.depth
	if n.is_fight():
		rows.append(_t(TranslationServer.translate("Fight at %s strength.")) % strength_word(n))
		if n.type == StreetNodeState.T_RACK:
			rows.append(_t(TranslationServer.translate("Win: BANK %d credits and %d raid assets.")) % [s.unb_credits, unbanked_assets(s)])
		elif n.type != StreetNodeState.T_BOSS:
			rows.append(_t(TranslationServer.translate("Win: pick 1 of %d payloads.")) % StreetSession.OFFER_CARDS)
		if mid_rack:
			rows.append(_t(TranslationServer.translate("+%d run health, not over the max.")) % roundi(K.lv("rackHeal") * FwStreetAdapter.integrity_per_health(s)))
		if n.is_elite():
			rows.append(_t(TranslationServer.translate("IMPLANT  .  PICK 1 OF %d")) % StreetSession.IMP_CHOICES)
		if n.type == StreetNodeState.T_ELITE or mid_rack:
			rows.append(_t(TranslationServer.translate("Heat +%d.")) % K.lv("heatElite"))
	elif n.type == StreetNodeState.T_SHOP:
		rows.append(_t(TranslationServer.translate("Spend credits on payloads, implants and upgrades.")))
	elif n.type == StreetNodeState.T_EVENT:
		rows.append(_t(TranslationServer.translate("+%d run health, not over the max, or an implant, or an upgrade.")) % roundi(K.lv("termHeal") * FwStreetAdapter.integrity_per_health(s)))
	var place: String = n.place.to_upper()
	var fin: StreetNodeState = final_node(s)
	var out: Dictionary = {"title": BWords.node_word(n.type), "sub": place, "rows": rows, "onward": onward_kinds(s, n)}
	if fin != null and fin.id == n.id:
		out["final"] = final_note(gs)  # the card's FINAL TARGET section (one card, not a second panel)
	return out


## The final target note: {title: "FINAL TARGET  SERVER RACK", rows: Array[String], heat: int (-1 = no capture)}.
## The Heat of a capture is `clear_heat` of the street's site (the rules' own number); a street with no site shows none.
static func final_note(gs: BCampaignSession) -> Dictionary:
	var s: StreetState = gs.c.street
	var fin: StreetNodeState = final_node(s)
	if fin == null:
		return {}
	var rows: Array[String] = []
	if fin.is_fight():
		rows.append(_t(TranslationServer.translate("%s-strength fight.")) % strength_word(fin).capitalize())
	rows.append(_t(TranslationServer.translate("Ends the street.")))
	var site: Dictionary = gs.c.site(s.site_id)
	var heat: int = gs.clear_heat(site) if not site.is_empty() else -1
	return {"title": _t(TranslationServer.translate("FINAL TARGET  %s")) % BWords.node_word(fin.type), "rows": rows,
		"heat": heat}


## The room word of the GO key for room `n`: the same word the hover card names (one source, BWords), "" when there is none.
static func go_word(n: StreetNodeState) -> String:
	return BWords.node_word(n.type) if n != null else ""
