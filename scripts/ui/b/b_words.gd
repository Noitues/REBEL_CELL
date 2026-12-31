class_name BWords
extends RefCounted
## Player words of the Campaign B screens (S8a): refusal codes of the sessions, node kinds (NAME_MAP; ELITE ROUTER
## per B-098), screen names. Every word goes through tr() so `tools/export_text.gd` lists it in strings.csv; the
## generated content (content/b) is never edited for a word.


## The sentence for a refused move `r` ({ok: false, why, ...details}) from any of the sessions.
static func why(r: Dictionary) -> String:
	var code: String = String(r.get("why", r.get("code", "")))
	match code:
		"not_enough_credits":
			var need: int = int(r.get("need", r.get("price", 0)))
			return _t(TranslationServer.translate("Needs %d credits (you have %d).")) % [need, int(r.get("have", 0))]
		"energy":
			return _t(TranslationServer.translate("Needs %d RAM.")) % [int(r.get("need", 0))]
		"energy_x":
			return _t(TranslationServer.translate("Needs at least 1 RAM."))
		"health":
			return _t(TranslationServer.translate("Needs more than %d health.")) % [int(r.get("need", 0))]
		"hp_cap":
			return _t(TranslationServer.translate("Only a segment at %d integrity or less.")) % [int(r.get("cap", 0))]
		"rule", "junk":
			var t: String = clean_text(String(r.get("text", "")))
			return t if t != "" else _t(TranslationServer.translate("The payload's own rule refuses it."))
		"level_refused":
			match String(r.get("rule", "")):
				"highest": return "Level %d is the highest." % int(r.get("max", 0))
				"none_to_give": return "No level to give: a won run brings one."
				"nothing_to_offer": return "Nothing is left to learn."
		"workshop_refused":
			match String(r.get("rule", "")):
				"old_raid": return "Nothing in a raid needs it any more."
				"heat_zero": return _t(TranslationServer.translate("Heat is already 0."))
				"net_ready": return _t(TranslationServer.translate("The safety net is ready."))
				"hq_full": return _t(TranslationServer.translate("HQ is at full integrity."))
				"slot_max": return _t(TranslationServer.translate("This operative has every weapon slot the workshop sells."))
				"inv_max": return _t(TranslationServer.translate("The inventory is at its largest."))
				"no_device": return _t(TranslationServer.translate("The workshop does not build that device."))
				"star2_already": return _t(TranslationServer.translate("That device is already upgraded."))
				"depot_max": return _t(TranslationServer.translate("The depot is at its largest."))
				"vault_built": return _t(TranslationServer.translate("The Vault is already built."))
				"order_waiting": return _t(TranslationServer.translate("An order is already waiting for the next raid."))
				"not_orderable": return _t(TranslationServer.translate("That weapon cannot be ordered (rare weapons need their relic)."))
				"order_star":
					return _t(TranslationServer.translate("Orders go up to %d stars.")) % [int(r.get("most", 0))]
			return code_word(code)
		"play_lock":
			return _t(TranslationServer.translate("A locked payload in your hand blocks it."))
		"slot_refused":
			match String(r.get("rule", "")):
				"no_slot": return _t(TranslationServer.translate("No defense slot there."))
				"no_kind": return _t(TranslationServer.translate("A slot cannot take that kind."))
				"already": return _t(TranslationServer.translate("The slot is that kind already."))
		"evac_refused":
			match String(r.get("rule", "")):
				"recall": return _t(TranslationServer.translate("The PURGE recalls everyone: nobody evacuates."))
				"at_hq": return _t(TranslationServer.translate("Already at HQ."))
				"away": return _t(TranslationServer.translate("Away on a netrun."))
				"not_target", "not_on_road": return _t(TranslationServer.translate("Only the operative at the raided site can evacuate."))
				"brief_only": return _t(TranslationServer.translate("Evacuate only at the briefing."))
				"later_stop": return _t(TranslationServer.translate("The raid is already running: nobody evacuates at a later stop."))
			return _t(TranslationServer.translate("Nobody evacuates in this raid."))
		"deploy_refused":
			if String(r.get("rule", "")) == "bring":
				return _t(TranslationServer.translate("Bring at most %d credits.")) % [int(r.get("most", 0))]
			return _t(TranslationServer.translate("Deploy with a number of credits."))
		"armory_refused":
			match String(r.get("rule", "")):
				"off": return _t(TranslationServer.translate("The city armory is closed."))
				"closed": return _t(TranslationServer.translate("The armory opens in the CITY view, between raids."))
				"no_station": return _t(TranslationServer.translate("No armory there: station an operative there first."))
				"sold": return _t(TranslationServer.translate("Sold: the offer comes back after the next raid."))
				"no_op": return _t(TranslationServer.translate("Pick an operative stationed there."))
				"locker_full":
					return _t(TranslationServer.translate("%s's locker is full (%d spare weapons).")) % [String(r.get("op", "")), int(r.get("max", 0))]
				"stock_full":
					return _t(TranslationServer.translate("The %s stock is full (%d devices).")) % [String(r.get("station", "")), int(r.get("max", 0))]
				"no_merge":
					return _t(TranslationServer.translate("That purchase would not merge: %s")) % [why(r.get("merge", {}))]
			return _t(TranslationServer.translate("Not an armory item."))
		"merge_refused":
			# v46 mergeAnytime (designer 2026-11-16): weapon merges on the city map
			match String(r.get("rule", "")):
				"off": return _t(TranslationServer.translate("Merging in the city is off."))
				"closed": return _t(TranslationServer.translate("Merges are open in the CITY view, between raids."))
				"top_star": return _t(TranslationServer.translate("Already at the top star."))
				"no_match":
					return _t(TranslationServer.translate("Not enough copies: %d of %d at this star (a starter counts and stays).")) % [int(r.get("have", 0)), int(r.get("need", 0))]
			return _t(TranslationServer.translate("That merge is not possible."))
		"resupply_no_reroll":
			return _t(TranslationServer.translate("No reroll in the Resupply: only the round 1 Field Supply rerolls."))
		"out_of_reach":
			# v45 remoteReach 1 (designer 2026-11-16, option c): no remote runs from HQ
			if String(r.get("rule", "")) == "remote_reach":
				return _t(TranslationServer.translate("%s is at HQ and runs only the sites next to HQ: station an operative at a claimed site next to %s first.")) % [String(r.get("op", "")), String(r.get("site", ""))]
			return code_word(code)
		"talent_refused":
			# SC1: the Talents screen's TAKE on the map (talent picks are an aftermath move)
			if String(r.get("rule", "")) == "after_only":
				return _t(TranslationServer.translate("Talent picks are taken at a raid's aftermath."))
			return code_word(code)
		"round_refused":
			match String(r.get("rule", "")):
				"pending": return _t(TranslationServer.translate("Pick the talent on offer first."))
				"result": return _t(TranslationServer.translate("The raid is over."))
			return _t(TranslationServer.translate("The round cannot start."))
	# Raid planning and docking refusals carry the rules' own sentence (RaidPlan / RaidDock / RaidPlacement).
	var mapped: String = dock_word(code)
	if mapped != "":
		return mapped
	var txt: String = String(r.get("text", ""))
	if txt != "" and RAID_TEXT_CODES.has(code):
		return clean_text(txt)
	return code_word(code)


## The view sentence of a docking refusal (v42 slots: street cells within reach of where the operative is pinned); the rules'
## own text names the v40 sockets and a lever, so the player never reads it. "" for any other code.
## v47 raid routes: the stop banner (page routeBannerHtml) from BCampaignRaid.route_banner: "STOP 2 of 3: B2 (FELL) >
## C1 > HQ", what was carried over, and this round's forecast (the stop falls and the raid moves on, or at the HQ stop
## "k units reach our HQ this round: HQ -k"). "" when the raid has no route.
static func route_banner(b: Dictionary) -> String:
	if b.is_empty():
		return ""
	var head: String = _t(TranslationServer.translate("HQ STOP")) if bool(b["hq_stop"]) else _t(TranslationServer.translate("STOP %d of %d")) % [int(b["stop"]), int(b["of"])]
	var line: String = "%s: %s" % [head, RaidRoute.words(b["stops"], b["fell"], _t(TranslationServer.translate("FELL")))]
	if b.has("carry"):
		var cy: Dictionary = b["carry"]
		line += "\n" + _t(TranslationServer.translate("Carried over from %s: %d units and %d still to come, %d rounds.")) % [String(cy["from"]), int(cy["units"]), int(cy["waves"]), int(cy["rounds"])]
	if b.has("reach_hq"):
		var k: int = int(b["reach_hq"])
		line += "\n" + (_t(TranslationServer.translate("%d units reach our HQ this round: HQ -%d.")) % [k, int(b["hq_minus"])] if k > 0 else _t(TranslationServer.translate("No unit reaches our HQ this round.")))
	if b.has("falls"):
		var fl: Dictionary = b["falls"]
		var nxt: String = String(fl["next"])
		var where: String = _t(TranslationServer.translate("our HQ")) if nxt == RaidRoute.HQ or nxt == "" else nxt
		line += "\n" + _t(TranslationServer.translate("This round the site falls: the raid moves on to %s with about %d units and %d still to come.")) % [where, int(fl["units"]), int(fl["waves"])]
	if b.has("shield"):
		var sh: Dictionary = b["shield"]
		var n: int = int(sh["units"])
		var to: String = _t(TranslationServer.translate("our HQ")) if String(sh["next"]) == RaidRoute.HQ else String(sh["next"])
		line += "
" + (_t(TranslationServer.translate("If this site falls: up to %d unit goes on to %s.")) if n == 1 else _t(TranslationServer.translate("If this site falls: up to %d units go on to %s."))) % [n, to]
	return line


## v50 supOverride: the hint on a slot a supporter's weapon holds while a defender's weapon is held (page "replace
## support"): docking there sends the supporter's weapon back to its operative.
static func replace_support() -> String:
	return _t(TranslationServer.translate("replace support"))


static func dock_word(code: String) -> String:
	match code:
		"not_a_socket", "too_far":
			return _t(TranslationServer.translate("Not a slot: slots are the street cells within reach of where the operative is pinned (lit on the map)."))
		"not_a_street":
			return _t(TranslationServer.translate("Not a slot: only street cells take a piece here."))
		"safehouse":
			return _t(TranslationServer.translate("Not a slot: the safehouse takes no piece."))
		"corp_entry":
			return _t(TranslationServer.translate("Not a slot: the corp's entry takes no piece."))
		"socket_taken":
			return _t(TranslationServer.translate("That slot is full."))
		"slot_piece":
			return _t(TranslationServer.translate("That slot already holds a piece: one weapon or one device per slot."))
	return ""


## A rules sentence cleaned for the player: a lever name never shows ("(lever slotShare)" goes), v40 "socket" is "slot".
static func clean_text(txt: String) -> String:
	var re := RegEx.new()
	re.compile("\\s*\\(\\s*levers?\\s+[A-Za-z0-9_]+\\s*\\)")
	var out: String = re.sub(txt, "", true)
	out = out.replace("Sockets", "Slots").replace("Socket", "Slot").replace("sockets", "slots").replace("socket", "slot")
	out = out.replace("street intersections", "street cells")
	return out


## Raid refusal codes (RaidPlan / RaidDock / the raid's undo) whose record carries the rules' sentence.
const RAID_TEXT_CODES: Array[String] = ["not_planning", "no_such_thing", "inventory_full", "rule_refused", "dock_off",
	"no_weapon", "equip_first", "no_beacon", "no_free_slot", "no_such_cell", "not_a_street", "safehouse", "corp_entry",
	"too_far", "not_a_socket", "ground_lost", "already_here", "socket_taken", "not_docked", "nothing_to_undo", "slot_piece"]


## The short word of a refusal for a badge or a red button caption (S8c raid screen): the rules' short code when
## they give one, else a few words; the full sentence stays in `why`.
static func short(r: Dictionary) -> String:
	var code: String = String(r.get("why", ""))
	if code == "not_enough_credits":
		return _t(TranslationServer.translate("need %d")) % [int(r.get("need", r.get("price", 0)))]
	if String(r.get("short", "")) != "":
		return String(r.get("short", ""))
	match code:
		"inventory_full": return _t(TranslationServer.translate("full"))
		"not_planning": return _t(TranslationServer.translate("not now"))
		"no_such_thing": return _t(TranslationServer.translate("none"))
		"resupply_no_reroll": return _t(TranslationServer.translate("no reroll"))
		"armory_refused":
			match String(r.get("rule", "")):
				"sold": return _t(TranslationServer.translate("sold"))
				"locker_full": return _t(TranslationServer.translate("locker full"))
				"stock_full": return _t(TranslationServer.translate("stock full"))
		"merge_refused":
			# page lkShort
			match String(r.get("rule", "")):
				"top_star": return _t(TranslationServer.translate("max star"))
				"no_match": return _t(TranslationServer.translate("no match"))
			return _t(TranslationServer.translate("closed"))
	return why(r)


## The fixed sentence of a refusal code (no details).
static func code_word(code: String) -> String:
	match code:
		"unknown_move": return _t(TranslationServer.translate("That is not a move here."))
		"wrong_screen": return _t(TranslationServer.translate("Not on this screen."))
		"no_such_site": return _t(TranslationServer.translate("No such site."))
		"site_locked": return _t(TranslationServer.translate("Locked: take the site before it in the chain first."))
		"site_claimed": return _t(TranslationServer.translate("Already yours."))
		"no_such_operative": return _t(TranslationServer.translate("Pick an operative first."))
		"out_of_reach": return _t(TranslationServer.translate("Out of reach from where this operative is stationed."))
		"advance_pending": return "First choose: MOVE IN or BACK."
		"no_advance": return _t(TranslationServer.translate("Nothing to advance into."))
		"crew_full": return _t(TranslationServer.translate("The crew is full."))
		"not_offered": return _t(TranslationServer.translate("Not on offer."))
		"station_refused": return _t(TranslationServer.translate("Cannot station there."))
		"pick_two": return _t(TranslationServer.translate("Pick two operatives."))
		"workshop_refused": return _t(TranslationServer.translate("The workshop refuses that."))
		"not_next_node": return _t(TranslationServer.translate("Only a room linked to where you stand."))
		"fight_not_over": return _t(TranslationServer.translate("The fight is not over."))
		"play_refused": return _t(TranslationServer.translate("That payload cannot run now."))
		"already_taken": return _t(TranslationServer.translate("Already taken."))
		"no_such_card": return _t(TranslationServer.translate("No such payload."))
		"upgraded_already": return _t(TranslationServer.translate("Already upgraded."))
		"deck_minimum": return _t(TranslationServer.translate("The deck is at its minimum."))
		"implant_carried": return _t(TranslationServer.translate("Already carried."))
		"implant_not_carried": return _t(TranslationServer.translate("Not carried."))
		"implant_upgraded_already": return _t(TranslationServer.translate("Implant already upgraded."))
		"unique_card": return _t(TranslationServer.translate("A unique payload cannot do that."))
		"no_transform_target": return _t(TranslationServer.translate("Nothing to transform it into."))
		"health_full": return _t(TranslationServer.translate("Health is full."))
		"power_pick_no_reroll": return _t(TranslationServer.translate("A power pick cannot be rerolled."))
		"stash_offers_something": return _t(TranslationServer.translate("The stash still offers something."))
		"no_implant": return _t(TranslationServer.translate("No implant here."))
		"fight_over": return _t(TranslationServer.translate("The fight is over."))
		"no_target": return _t(TranslationServer.translate("No segment it can target."))
		"not_corp": return _t(TranslationServer.translate("Only a corp segment."))
		"not_ours": return ""  # CO2-b6 (A-210): no hint; the slashed loop already says no to a segment that is not yours
		"sealed": return _t(TranslationServer.translate("Sealed: nothing touches it."))
		"not_adjacent": return _t(TranslationServer.translate("Only next to a segment you own."))
		"no_virus": return _t(TranslationServer.translate("Only a corp segment with a virus."))
		"untargeted": return _t(TranslationServer.translate("This payload takes no target."))
		"raid_not_ported": return _t(TranslationServer.translate("Raids open in the next build."))
		"talent_refused": return _t(TranslationServer.translate("That talent cannot be picked now."))
		"relic_refused": return _t(TranslationServer.translate("No relic to take now."))
		"no_restart_point": return _t(TranslationServer.translate("Restart works only inside a fight or a raid."))
		"no_raid": return _t(TranslationServer.translate("No raid is on."))
		"raid_not_over": return _t(TranslationServer.translate("The raid is not over."))
		"nothing_to_undo": return _t(TranslationServer.translate("Nothing to undo since the round started."))
	return _t(TranslationServer.translate("Refused."))


## The on-screen word of a street node kind (NAME_MAP; content/b node_labels stays the generated copy).
static func node_word(kind: String) -> String:
	match kind:
		"fight": return _t(TranslationServer.translate("ROUTER"))
		"elite": return _t(TranslationServer.translate("ELITE ROUTER"))
		"rack": return _t(TranslationServer.translate("SERVER RACK"))
		"shop": return _t(TranslationServer.translate("MAINFRAME"))
		"event": return _t(TranslationServer.translate("TERMINAL"))
		"boss": return _t(TranslationServer.translate("BLOCK SERVER"))
	return kind.to_upper()


## The word of a site state on the campaign map.
static func site_state_word(st: String) -> String:
	match st:
		"open": return _t(TranslationServer.translate("OPEN"))
		"locked": return _t(TranslationServer.translate("LOCKED"))
		"claimed": return _t(TranslationServer.translate("CLAIMED"))
		"taken": return _t(TranslationServer.translate("RETAKEN"))
	return st.to_upper()


## A translated word as a String (TranslationServer gives a StringName).
static func _t(s: StringName) -> String:
	return String(s)


## A word or format through the translation catalogue (screens' own literals use tr(); this is for words built in
## static helpers, which export_text lists through the TranslationServer.translate calls above).
static func t(s: String) -> String:
	return String(TranslationServer.translate(s))
