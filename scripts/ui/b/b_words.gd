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
			var t: String = String(r.get("text", ""))
			return t if t != "" else _t(TranslationServer.translate("The program's own rule refuses it."))
		"workshop_refused":
			match String(r.get("rule", "")):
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
			return _t(TranslationServer.translate("A locked program in your hand blocks it."))
	return code_word(code)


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
		"advance_pending": return _t(TranslationServer.translate("Choose stay or advance first."))
		"no_advance": return _t(TranslationServer.translate("Nothing to advance into."))
		"crew_full": return _t(TranslationServer.translate("The crew is full."))
		"not_offered": return _t(TranslationServer.translate("Not on offer."))
		"station_refused": return _t(TranslationServer.translate("Cannot station there."))
		"pick_two": return _t(TranslationServer.translate("Pick two classes."))
		"workshop_refused": return _t(TranslationServer.translate("The workshop refuses that."))
		"not_next_node": return _t(TranslationServer.translate("Only a room linked to where you stand."))
		"fight_not_over": return _t(TranslationServer.translate("The fight is not over."))
		"play_refused": return _t(TranslationServer.translate("That program cannot run now."))
		"already_taken": return _t(TranslationServer.translate("Already taken."))
		"no_such_card": return _t(TranslationServer.translate("No such program."))
		"upgraded_already": return _t(TranslationServer.translate("Already upgraded."))
		"deck_minimum": return _t(TranslationServer.translate("The deck is at its minimum."))
		"implant_carried": return _t(TranslationServer.translate("Already carried."))
		"implant_not_carried": return _t(TranslationServer.translate("Not carried."))
		"implant_upgraded_already": return _t(TranslationServer.translate("Implant already upgraded."))
		"unique_card": return _t(TranslationServer.translate("A unique program cannot do that."))
		"no_transform_target": return _t(TranslationServer.translate("Nothing to transform it into."))
		"health_full": return _t(TranslationServer.translate("Health is full."))
		"power_pick_no_reroll": return _t(TranslationServer.translate("A power pick cannot be rerolled."))
		"no_implant": return _t(TranslationServer.translate("No implant here."))
		"fight_over": return _t(TranslationServer.translate("The fight is over."))
		"no_target": return _t(TranslationServer.translate("No segment it can target."))
		"not_corp": return _t(TranslationServer.translate("Only a corp segment."))
		"not_ours": return _t(TranslationServer.translate("Only one of your segments."))
		"sealed": return _t(TranslationServer.translate("Sealed: nothing touches it."))
		"not_adjacent": return _t(TranslationServer.translate("Only next to a segment you own."))
		"no_virus": return _t(TranslationServer.translate("Only a corp segment with a virus."))
		"untargeted": return _t(TranslationServer.translate("This program takes no target."))
		"raid_not_ported": return _t(TranslationServer.translate("Raids open in the next build."))
		"talent_refused": return _t(TranslationServer.translate("That talent cannot be picked now."))
		"relic_refused": return _t(TranslationServer.translate("No relic to take now."))
		"no_restart_point": return _t(TranslationServer.translate("Restart works only inside a fight or a raid."))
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
