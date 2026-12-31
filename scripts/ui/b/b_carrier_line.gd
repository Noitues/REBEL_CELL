class_name BCarrierLine
extends RefCounted
## AV1 (SV1 leftovers, SY29 carriers): the words that say who carries an implant, for the shop chips and the roster book. Reads the
## campaign state only. Empty strings when carriers are not recorded (scope2 off and no carrier noted).


## True when the cell records who carries each implant.
static func on(gs: BCampaignSession) -> bool:
	return gs != null and gs.c != null and (gs.cc.scope2 != 0 or not gs.c.imp_own.is_empty())


## "active when <operative> runs the street" for an implant the cell owns; "" otherwise.
static func owned(gs: BCampaignSession, id: String) -> String:
	if not on(gs) or not gs.c.imps.has(id):
		return ""
	var o: BOperativeState = gs.c.op(gs.c.carrier_of(id))
	return "" if o == null else TranslationServer.translate("active when %s runs the street") % o.cs


## The same line for an implant on offer (the operative who would carry it: BCampaignState.pick_carrier).
static func offered(gs: BCampaignSession) -> String:
	if not on(gs):
		return ""
	var o: BOperativeState = gs.c.op(gs.c.pick_carrier())
	return "" if o == null else TranslationServer.translate("active when %s runs the street") % o.cs


## "CARRIES: A, B" for operative `op_id` (the implant names, in the cell's order); "" when it carries none or carriers are not recorded.
static func carries(gs: BCampaignSession, op_id: int, name_of: Callable) -> String:
	if not on(gs):
		return ""
	var names: PackedStringArray = []
	for k in gs.c.imps:
		if gs.c.carrier_of(String(k)) == op_id:
			names.append(String(name_of.call(String(k))))
	return "" if names.is_empty() else TranslationServer.translate("CARRIES: %s") % ", ".join(names)
