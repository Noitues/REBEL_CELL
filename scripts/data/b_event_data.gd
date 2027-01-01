class_name BEventData
extends BContentData
## SY32 (prototype C8, events.json `rows`): one event of an event node as DATA. Options carry typed effects from a CLOSED verb set
## (EventRules.VERBS); validate() refuses any other verb. `options` = [{id, label, cost {verb, n | lever}, loss [{verb, n}],
## gain [{verb, n | lever}] | outcomes [{w, gain}] + fallback, needs [tokens], choose}]. `tiers` holds 1, 2, 3 and "HQ".
## EV_STASH re-expresses the dead drop (its offer and moves are the port's TERMINAL code); the `new_1201` rows are the new ones.

@export var label: String = ""
@export var tiers: Array = []
@export var weight: int = 0
## FIXED (every option has one visible effect) or RANDOM (the effect is rolled when the option is taken).
@export var pick: String = "FIXED"
## DECISION (effects shown) or UNKNOWN (only the price is shown).
@export var event_kind: String = "DECISION"
## {seen: [event ids], held: [implant or card ids], class: [class ids]}; an absent key = no condition.
@export var requires: Dictionary = {}
@export var once: bool = false
@export var new_1201: bool = false
@export var options: Array = []


func kind_name() -> String:
	return "event"


## The option `oid` ({} when the event has none).
func option(oid: String) -> Dictionary:
	for o in options:
		if String((o as Dictionary).get("id", "")) == oid:
			return o
	return {}


func validate() -> PackedStringArray:
	var errors := super.validate()
	if label == "" or options.is_empty():
		errors.append("Event %s: no label or no options." % id)
	if weight <= 0:
		errors.append("Event %s: weight must be positive." % id)
	if not ["FIXED", "RANDOM"].has(pick) or not ["DECISION", "UNKNOWN"].has(event_kind):
		errors.append("Event %s: bad pick / kind." % id)
	if tiers.is_empty():
		errors.append("Event %s: no tiers." % id)
	for t in tiers:
		if not (t is int and int(t) >= 1 and int(t) <= 3) and not (t is String and t == "HQ"):
			errors.append("Event %s: bad tier %s." % [id, str(t)])
	var seen: Dictionary = {}
	for o in options:
		if not o is Dictionary:
			errors.append("Event %s: an option is not an object." % id)
			continue
		var d: Dictionary = o
		var w: String = "%s.%s" % [id, d.get("id", "?")]
		if seen.has(d.get("id")):
			errors.append("Event %s: duplicate option %s." % [id, d.get("id")])
		seen[d.get("id")] = true
		errors.append_array(EventRules.check_effects("cost", [d.get("cost", {})], w))
		errors.append_array(EventRules.check_effects("loss", d.get("loss", []), w))
		errors.append_array(EventRules.check_effects("gain", d.get("gain", []), w))
		for q in d.get("outcomes", []):
			errors.append_array(EventRules.check_effects("gain", (q as Dictionary).get("gain", []), w))
		errors.append_array(EventRules.check_effects("gain", d.get("fallback", []), w))
		for t in d.get("needs", []):
			if not EventRules.NEEDS.has(String(t)):
				errors.append("Event %s: unknown need %s." % [w, t])
		if not d.has("gain") and not d.has("outcomes"):
			errors.append("Event %s: option without effect." % w)
	return errors
