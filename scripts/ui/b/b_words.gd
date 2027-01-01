class_name BWords
extends RefCounted
## Player words of the Campaign B screens (S8a): refusal codes of the sessions, node kinds (NAME_MAP; ELITE ROUTER
## per B-098), screen names. The
## generated content (content/b) is never edited for a word.


## The sentence for a refused move `r` ({ok: false, why, ...details}) from any of the sessions.
static func why(r: Dictionary) -> String:
	var code: String = String(r.get("why", r.get("code", "")))
	match code:
		"not_enough_credits":
			var need: int = int(r.get("need", r.get("price", 0)))
			return _t("Needs %s (you have %d).") % [Counted.of(need, "credit"), int(r.get("have", 0))]
		"energy":
			return _t("Needs %d RAM.") % [int(r.get("need", 0))]
		"energy_x":
			return _t("Needs at least 1 RAM.")
		"health":
			return _t("Needs more than %d Integrity.") % [int(r.get("need", 0))]
		"hp_cap":
			return _t("Only a segment at %d integrity or less.") % [int(r.get("cap", 0))]
		"rule", "junk":
			var t: String = clean_text(String(r.get("text", "")))
			return t if t != "" else _t("The sticker's own rule refuses it.")
		"level_refused":
			match String(r.get("rule", "")):
				"highest": return "Level %d is the highest." % int(r.get("max", 0))
				"none_to_give": return "No level to give: a won run brings one."
				"nothing_to_offer": return "Nothing is left to learn."
		"workshop_refused":
			match String(r.get("rule", "")):
				"old_raid": return "Nothing in a raid needs it any more."
				"heat_zero": return _t("Heat is already 0.")
				"net_ready": return _t("The safety net is ready.")
				"hq_full": return _t("HQ is at full integrity.")
				"slot_max": return _t("This operative has every weapon slot the workshop sells.")
				"inv_max": return _t("The inventory is at its largest.")
				"no_device": return _t("The workshop does not build that device.")
				"star2_already": return _t("That device is already upgraded.")
				"depot_max": return _t("The depot is at its largest.")
				"vault_built": return _t("The Vault is already built.")
				"order_waiting": return _t("An order is already waiting for the next raid.")
				"not_orderable": return _t("That weapon cannot be ordered (rare weapons need their relic).")
				"order_star":
					return _t("Orders go up to %s.") % [Counted.of(int(r.get("most", 0)), "star")]
			return code_word(code)
		"play_lock":
			return _t("A locked sticker in your hand blocks it.")
		"slot_refused":
			match String(r.get("rule", "")):
				"no_slot": return _t("No defense slot there.")
				"no_kind": return _t("A slot cannot take that kind.")
				"already": return _t("The slot is that kind already.")
		"evac_refused":
			match String(r.get("rule", "")):
				"recall": return _t("The PURGE recalls everyone: nobody evacuates.")
				"at_hq": return _t("Already at HQ.")
				"away": return _t("Away on a netrun.")
				"not_target", "not_on_road": return _t("Only the operative at the raided site can evacuate.")
				"brief_only": return _t("Evacuate only at the briefing.")
				"later_stop": return _t("The raid is already running: nobody evacuates at a later stop.")
			return _t("Nobody evacuates in this raid.")
		"deploy_refused":
			if String(r.get("rule", "")) == "bring":
				return _t("Bring at most %s.") % [Counted.of(int(r.get("most", 0)), "credit")]
			return _t("Deploy with a number of credits.")
		"armory_refused":
			match String(r.get("rule", "")):
				"off": return _t("The city armory is closed.")
				"closed": return _t("The armory opens in the CITY view, between raids.")
				"no_station": return _t("No armory there: station an operative there first.")
				"sold": return _t("Sold: the offer comes back after the next raid.")
				"no_op": return _t("Pick an operative stationed there.")
				"locker_full":
					return _t("%s's locker is full (%s).") % [String(r.get("op", "")), Counted.of(int(r.get("max", 0)), "spare weapon")]
				"stock_full":
					return _t("The %s stock is full (%s).") % [String(r.get("station", "")), Counted.of(int(r.get("max", 0)), "device")]
				"no_merge":
					return _t("That purchase would not merge: %s") % [why(r.get("merge", {}))]
			return _t("Not an armory item.")
		"merge_refused":
			# v46 mergeAnytime (designer 2026-11-16): weapon merges on the city map
			match String(r.get("rule", "")):
				"off": return _t("Merging in the city is off.")
				"closed": return _t("Merges are open in the CITY view, between raids.")
				"top_star": return _t("Already at the top star.")
				"no_match":
					return _t("Not enough copies: %d of %d at this star (a starter counts and stays).") % [int(r.get("have", 0)), int(r.get("need", 0))]
			return _t("That merge is not possible.")
		"resupply_no_reroll":
			return _t("No reroll in the Resupply: only the round 1 Field Supply rerolls.")
		"out_of_reach":
			# v45 remoteReach 1 (designer 2026-11-16, option c): no remote runs from HQ
			if String(r.get("rule", "")) == "remote_reach":
				return _t("%s is at HQ and runs only the sites next to HQ: station an operative at a claimed site next to %s first.") % [String(r.get("op", "")), String(r.get("site", ""))]
			return code_word(code)
		"talent_refused":
			# SC1: the Talents screen's TAKE on the map (talent picks are an aftermath move)
			if String(r.get("rule", "")) == "after_only":
				return _t("Talent picks are taken at a raid's aftermath.")
			return code_word(code)
		"round_refused":
			match String(r.get("rule", "")):
				"pending": return _t("Pick the talent on offer first.")
				"result": return _t("The raid is over.")
			return _t("The round cannot start.")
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
	var head: String = _t("HQ STOP") if bool(b["hq_stop"]) else _t("STOP %d of %d") % [int(b["stop"]), int(b["of"])]
	var line: String = "%s: %s" % [head, RaidRoute.words(b["stops"], b["fell"], _t("FELL"))]
	if b.has("carry"):
		var cy: Dictionary = b["carry"]
		line += "\n" + _t("Carried over from %s: %s and %d still to come, %s.") % [String(cy["from"]), Counted.of(int(cy["units"]), "unit"), int(cy["waves"]), Counted.of(int(cy["rounds"]), "round")]
	if b.has("reach_hq"):
		var k: int = int(b["reach_hq"])
		line += "\n" + (_t("%s our HQ this round: HQ -%d.") % [Counted.of(k, "unit reaches", "units reach"), int(b["hq_minus"])] if k > 0 else _t("No unit reaches our HQ this round."))
	if b.has("falls"):
		var fl: Dictionary = b["falls"]
		var nxt: String = String(fl["next"])
		var where: String = _t("our HQ") if nxt == RaidRoute.HQ or nxt == "" else nxt
		line += "\n" + _t("This round the site falls: the raid moves on to %s with about %s and %d still to come.") % [where, Counted.of(int(fl["units"]), "unit"), int(fl["waves"])]
	if b.has("shield"):
		var sh: Dictionary = b["shield"]
		var n: int = int(sh["units"])
		var to: String = _t("our HQ") if String(sh["next"]) == RaidRoute.HQ else String(sh["next"])
		line += "
" + _t("If this site falls: up to %s on to %s.") % [Counted.of(n, "unit goes", "units go"), to]
	return line


## v50 supOverride: the hint on a slot a supporter's weapon holds while a defender's weapon is held (page "replace
## support"): docking there sends the supporter's weapon back to its operative.
static func replace_support() -> String:
	return _t("replace support")


static func dock_word(code: String) -> String:
	match code:
		"not_a_socket", "too_far":
			return _t("Not a slot: slots are the street cells within reach of where the operative is pinned (lit on the map).")
		"not_a_street":
			return _t("Not a slot: only street cells take a piece here.")
		"safehouse":
			return _t("Not a slot: the safehouse takes no piece.")
		"corp_entry":
			return _t("Not a slot: the corp's entry takes no piece.")
		"socket_taken":
			return _t("That slot is full.")
		"slot_piece":
			return _t("That slot already holds a piece: one weapon or one device per slot.")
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
		return _t("need %d") % [int(r.get("need", r.get("price", 0)))]
	if String(r.get("short", "")) != "":
		return String(r.get("short", ""))
	match code:
		"inventory_full": return _t("full")
		"not_planning": return _t("not now")
		"no_such_thing": return _t("none")
		"resupply_no_reroll": return _t("no reroll")
		"armory_refused":
			match String(r.get("rule", "")):
				"sold": return _t("sold")
				"locker_full": return _t("locker full")
				"stock_full": return _t("stock full")
		"merge_refused":
			# page lkShort
			match String(r.get("rule", "")):
				"top_star": return _t("max star")
				"no_match": return _t("no match")
			return _t("closed")
	return why(r)


## The fixed sentence of a refusal code (no details).
static func code_word(code: String) -> String:
	match code:
		"unknown_move": return _t("That is not a move here.")
		"wrong_screen": return _t("Not on this screen.")
		"no_such_site": return _t("No such site.")
		"site_locked": return _t("Locked: take the site before it in the chain first.")
		"site_claimed": return _t("Already yours.")
		"no_such_operative": return _t("Pick an operative first.")
		"out_of_reach": return _t("Out of reach from where this operative is stationed.")
		"advance_pending": return "First choose: MOVE IN or BACK."
		"no_advance": return _t("Nothing to advance into.")
		"crew_full": return _t("The crew is full.")
		"not_offered": return _t("Not on offer.")
		"station_refused": return _t("Cannot station there.")
		"pick_two": return _t("Pick two operatives.")
		"workshop_refused": return _t("The workshop refuses that.")
		"not_next_node": return _t("Only a room linked to where you stand.")
		"fight_not_over": return _t("The fight is not over.")
		"play_refused": return _t("That sticker cannot run now.")
		"already_taken": return _t("Already taken.")
		"no_such_card": return _t("No such sticker.")
		"upgraded_already": return _t("Already upgraded.")
		"deck_minimum": return _t("The deck is at its minimum.")
		"implant_carried": return _t("Already carried.")
		"implant_not_carried": return _t("Not carried.")
		"implant_upgraded_already": return _t("Implant already upgraded.")
		"unique_card": return _t("A unique sticker cannot do that.")
		"no_transform_target": return _t("Nothing to transform it into.")
		"health_full": return _t("Integrity is full.")
		"power_pick_no_reroll": return _t("A power pick cannot be rerolled.")
		"stash_offers_something": return _t("The stash still offers something.")
		"no_implant": return _t("No implant here.")
		"fight_over": return _t("The fight is over.")
		"no_target": return _t("No segment it can target.")
		"not_corp": return _t("Only a corp segment.")
		"not_ours": return ""  # CO2-b6 (A-210): no hint; the slashed loop already says no to a segment that is not yours
		"sealed": return _t("Sealed: nothing touches it.")
		"not_adjacent": return _t("Only next to a segment you own.")
		"no_virus": return _t("Only a corp segment with a virus.")
		"untargeted": return _t("This sticker takes no target.")
		"raid_not_ported": return _t("Raids open in the next build.")
		"talent_refused": return _t("That talent cannot be picked now.")
		"relic_refused": return _t("No relic to take now.")
		"no_restart_point": return _t("Restart works only inside a fight or a raid.")
		"no_raid": return _t("No raid is on.")
		"raid_not_over": return _t("The raid is not over.")
		"nothing_to_undo": return _t("Nothing to undo since the round started.")
	return _t("Refused.")


## The on-screen word of a street node kind (NAME_MAP; content/b node_labels stays the generated copy).
static func node_word(kind: String) -> String:
	match kind:
		"fight": return _t("ROUTER")
		"elite": return _t("ELITE ROUTER")
		"rack": return _t("SERVER RACK")
		"shop": return _t("MAINFRAME")
		"event": return _t("TERMINAL")
		"boss": return _t("BLOCK SERVER")
	return kind.to_upper()


## The word of a site state on the campaign map.
static func site_state_word(st: String) -> String:
	match st:
		"open": return _t("OPEN")
		"locked": return _t("LOCKED")
		"claimed": return _t("CLAIMED")
		"taken": return _t("RETAKEN")
	return st.to_upper()


## A word as a String.
static func _t(s: StringName) -> String:
	return String(s)


## A word or format, as it is.
static func t(s: String) -> String:
	return String(String(s))
