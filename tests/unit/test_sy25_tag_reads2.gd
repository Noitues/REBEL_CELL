extends GutTest
## SY25 (prototype FX1, lever tagReads2; TAG_READS.md rows SAME2): three name reads follow the tag. Each read is checked at both values:
## 0 = the SY24 name read, 1 = the tag. (1) raid chain groups read family GUARD for BLOCK and MEND; (2) the SKEET talent and the ANTIAIR
## mod hit every enemy that flies; (3) ROOT ACCESS and SNARE read the JAM family of a card's fight tag.

const ALL_ROLES: Array[String] = ["BLOCK", "MEND", "SLOW", "SHRED", "BOMBARD", "SNIPE", "REDIRECT", "ECON", "SUPPORT", "KIT", "DAMAGE", "TRAP", "RATE"]
const OLD_DISABLERS: Array[String] = ["SCRAMBLE", "DISARM", "SPOOF", "LOCKDOWN", "STALL", "SIGNALLOSS", "FLATLINE"]

var K: RaidContent = null
var C: TakeoverContent = null


func before_all() -> void:
	K = RaidContent.shared()
	C = TakeoverContent.shared()
	TagReads.reset()


func _roleset(mask: int) -> Dictionary:
	var have: Dictionary = {}
	for i in ALL_ROLES.size():
		if mask & (1 << i) != 0:
			have[ALL_ROLES[i]] = true
	return have


func _groups() -> Dictionary:
	var groups: Dictionary = {}
	for cid in K.raid_rules().chain_order:
		for grp in (K.chains[cid] as BChainData).need:
			groups[JSON.stringify(grp)] = grp
	return groups


## (1) A group naming BLOCK or MEND is family-exact only at reads2 1; DAMAGE stays a name; the 8 old exact groups stay exact.
func test_chain_groups_read_guard_as_one_family() -> void:
	for g in [["BLOCK"], ["MEND"], ["SLOW", "BLOCK", "REDIRECT"], ["BOMBARD", "SNIPE", "BLOCK"]]:
		assert_false(TagReads.group_exact(g, 0), "%s is a name group at 0" % str(g))
		assert_true(TagReads.group_exact(g, 1), "%s is read by family at 1" % str(g))
	assert_false(TagReads.group_exact(["SNIPE", "BOMBARD", "SLOW", "BLOCK", "DAMAGE", "TRAP", "RATE"], 1), "SHRED + ANY keeps DAMAGE (no family): stays on names")
	assert_false(TagReads.group_exact(["DAMAGE", "SNIPE"], 1))
	var exact0: int = 0
	var exact1: int = 0
	for grp in _groups().values():
		exact0 += 1 if TagReads.group_exact(grp, 0) else 0
		exact1 += 1 if TagReads.group_exact(grp, 1) else 0
	assert_eq(exact0, 8, "8 exact groups at tagReads2 0 (SY19)")
	assert_gt(exact1, exact0, "tagReads2 1 moves the BLOCK / MEND groups to the family")


## (1) At 1 a mender meets a group that names BLOCK (and the reverse); nothing that was met is lost; at tagHooks 0 the names decide.
func test_a_mender_meets_a_block_group_only_at_reads2_1() -> void:
	var blk: Array = ["SLOW", "BLOCK", "REDIRECT"]
	var mend: Dictionary = {"MEND": true}
	assert_false(TagReads.group_met(mend, blk, 1, 0), "tagHooks 1, tagReads2 0: names")
	assert_false(TagReads.group_met(mend, blk, 0, 1), "tagHooks 0: names whatever tagReads2 says (the page's grpHas)")
	assert_true(TagReads.group_met(mend, blk, 1, 1), "tagHooks 1, tagReads2 1: MEND is a GUARD role")
	assert_true(TagReads.group_met({"BLOCK": true}, ["MEND"], 1, 1))
	var gained: int = 0
	for grp in _groups().values():
		for mask in (1 << ALL_ROLES.size()):
			var have: Dictionary = _roleset(mask)
			var before: bool = TagReads.group_met(have, grp, 1, 0)
			var after: bool = TagReads.group_met(have, grp, 1, 1)
			if before:
				assert_true(after, "no role set loses a group %s mask %d" % [str(grp), mask])
			elif after:
				gained += 1
			assert_eq(TagReads.group_met(have, grp, 0, 1), TagReads.group_met(have, grp, 0, 0), "tagHooks 0 reads names at both")
	assert_gt(gained, 0)


## (1) The raid state carries the lever (RaidDigest.chains_ready reads it from the state).
func test_the_raid_state_carries_tag_reads2() -> void:
	var s: BRaidState = BRaidState.new()
	s.tag_reads2 = 1
	assert_eq(s.tag_reads2, 1)
	assert_eq(BRaidState.new().tag_reads2, 0, "a bare raid reads names")


## (2) SKEET / ANTIAIR (SY27, FX2): FLYING or FAST at 1 (B, D, E), the letters B and D at 0.
func test_skeet_reads_flying_or_fast() -> void:
	var letters: Array = K.raid_rules().unit_tags["skeet"]
	var tags: Array = K.raid_rules().unit_tags["skeet_tags"]
	assert_eq(letters, ["B", "D"], "the name list survives the import (the Bike and the Drone)")
	assert_eq(tags, ["FLYING", "FAST"], "the tag list survives the import")
	var hit1: Array = []
	var hit0: Array = []
	for uid in K.units.keys():
		var u: BUnitData = K.units[uid]
		var l: String = String(u.proto_id)
		assert_eq(TagReads.is_skeet_target(u.air, u.fast, l, letters, tags, 0), letters.has(l), "%s at 0" % l)
		if TagReads.is_skeet_target(u.air, u.fast, l, letters, tags, 1):
			hit1.append(l)
		if TagReads.is_skeet_target(u.air, u.fast, l, letters, tags, 0):
			hit0.append(l)
	hit1.sort()
	hit0.sort()
	assert_eq(hit1, ["B", "D", "E"], "at tagReads2 1 the Bike is back (FAST), the two flyers stay")
	assert_eq(hit0, ["B", "D"], "at 0 the names, unchanged")
	assert_false(TagReads.is_skeet_target(false, true, "B", letters, ["FLYING"], 1), "FAST alone needs FAST in the list")


## (3) ROOT ACCESS / SNARE: the JAM family of the fight tag at 1 (SOFT SPOT, DEADLOCK, CORDON in), the `disabler` name tag at 0.
func test_disabler_reads_the_jam_family() -> void:
	var entered: Array[String] = []
	var left: Array[String] = []
	for k in C.cards.keys():
		var def: BCardData = C.card(String(k))
		var old: bool = TagReads.is_disabler(def.kind, def.ops_tags, "disabler", 0)
		var now: bool = TagReads.is_disabler(def.kind, def.ops_tags, "disabler", 1)
		assert_eq(old, def.ops_tags.has("disabler"), "%s at 0 is the name tag" % k)
		if now and not old:
			entered.append(String(k))
		elif old and not now:
			left.append(String(k))
	entered.sort()
	assert_eq(entered, ["CORDON", "DEADLOCK", "SOFTSPOT"], "TAG_READS K2: these enter")
	for k in left:
		assert_true(OLD_DISABLERS.has(k), "%s was a disabler by name" % k)
	assert_gt(left.size(), 0, "names with a card row whose fight tag is not JAM leave")
	assert_true(TagReads.is_disabler("ATTACK", PackedStringArray(["x"]), "x", 1), "any other tag is read by name at both values")


## (3) The condition itself, through the op context, at both values.
func test_card_has_tag_condition_at_both_values() -> void:
	for on in [0, 1]:
		var s := TakeoverState.new()
		s.cfg = TakeoverFightConfig.new()
		s.cfg.tag_reads2 = on
		var x: TakeoverOpContext = TakeoverOpContext.make(s, C)
		x.card = TakeoverCardState.make(1, "SOFTSPOT", 0)
		assert_eq(TakeoverEffects.cond({"c": "card_has_tag", "tag": "disabler"}, x), on == 1, "SOFT SPOT at %d" % on)
		x.card = TakeoverCardState.make(2, "SCRAMBLE", 0)
		assert_eq(TakeoverEffects.cond({"c": "card_has_tag", "tag": "disabler"}, x), on == 0, "SCRAMBLE at %d" % on)


## The campaign lever is shipped at 1, a legacy pin turns it off, and the fight config takes it from the levers.
func test_the_lever_reaches_the_fight() -> void:
	assert_eq(int(C.levers["tagReads2"]), 1, "shipped at 1")
	assert_eq(int(C.levers["boss1Ruled"]), 1)
	assert_eq(int(TakeoverContent.LEGACY_V56["tagReads2"]), 0, "legacy goldens pin tagReads2 0")
	assert_eq(int(TakeoverContent.LEGACY_V56["boss1Ruled"]), 0)
	var cc: BCampaignConfigData = load("res://content/config/b_campaign_config.tres")
	assert_eq(cc.tag_reads2, 1)
	assert_eq(cc.boss1_ruled, 1)
