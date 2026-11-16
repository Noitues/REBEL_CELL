class_name BHqWhy
extends RefCounted
## Campaign B screens part 2 (slice S8b): a refused move's reason in words for the HQ workshop, the recruit offers and
## the menu. The rules return {ok: false, why: <code>, rule: <code>, ...} (PORT_SPEC 13.2); this view helper turns the
## codes into a sentence through tr (strings.csv). A code it does not know is still shown, never hidden.


## The reason of a refused result `r` in words ("" when `r` is not a refusal).
static func text(r: Dictionary) -> String:
	if r.is_empty() or bool(r.get("ok", false)):
		return ""
	if r.has("text") and String(r["text"]) != "":
		return String(r["text"])
	var why: String = String(r.get("why", ""))
	var rule: String = String(r.get("rule", ""))
	match why:
		BCampaignSession.WHY_CREDITS:
			return tr_fmt(TextDb.mark("Not enough credits: this costs %d, you have %d."), [int(r.get("need", 0)), int(r.get("have", 0))])
		BCampaignSession.WHY_WS:
			return _ws_rule(rule, r)
		BCampaignSession.WHY_SCREEN:
			return TranslationServer.translate("Not here: this move is not open on this screen.")
		BCampaignSession.WHY_CREW_FULL:
			return TranslationServer.translate("The crew is full: every class is already in the cell.")
		BCampaignSession.WHY_NOT_OFFERED:
			return TranslationServer.translate("That operative is not on offer any more.")
		BCampaignSession.WHY_NO_OP:
			return TranslationServer.translate("No such operative in the crew.")
		BCampaignSession.WHY_ADVANCE:
			return TranslationServer.translate("Choose first whether the runner advances into the site just taken.")
		BCampaignSession.WHY_UNKNOWN:
			return TranslationServer.translate("The game does not know this move.")
		BCampaignRaid.WHY_TALENT:
			return TranslationServer.translate("That talent cannot be picked now.")
		BCampaignRaid.WHY_RELIC:
			return TranslationServer.translate("No relic to take now.")
		"no_restart_point":
			return TranslationServer.translate("Restart works only inside a fight or a raid.")
	return tr_fmt(TextDb.mark("Refused (%s)."), [why if rule == "" else "%s / %s" % [why, rule]])


static func _ws_rule(rule: String, r: Dictionary) -> String:
	match rule:
		"slot_max":
			return TranslationServer.translate("This operative has every weapon slot the workshop sells.")
		"inv_max":
			return TranslationServer.translate("The inventory is at its largest.")
		"no_device":
			return TranslationServer.translate("The workshop does not build that device.")
		"star2_already":
			return TranslationServer.translate("That device is already upgraded.")
		"hq_full":
			return TranslationServer.translate("HQ integrity is full: nothing to repair.")
		"depot_max":
			return TranslationServer.translate("The depot is at its largest.")
		"vault_built":
			return TranslationServer.translate("The Vault is already built.")
		"order_waiting":
			return TranslationServer.translate("An order is already waiting for the next raid.")
		"not_orderable":
			return TranslationServer.translate("That weapon cannot be ordered (rare weapons need their relic).")
		"order_star":
			return tr_fmt(TextDb.mark("Orders go up to %d stars."), [int(r.get("most", 0))])
		"heat_zero":
			return TranslationServer.translate("Heat is already 0.")
		"net_ready":
			return TranslationServer.translate("The safety net is already ready.")
	return tr_fmt(TextDb.mark("The workshop refuses (%s)."), [rule])


## `fmt` translated, then filled with `args` (the translated format keeps its %d / %s).
static func tr_fmt(fmt: String, args: Array) -> String:
	return TranslationServer.translate(fmt) % args
