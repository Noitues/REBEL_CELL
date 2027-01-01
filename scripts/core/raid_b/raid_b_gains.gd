class_name RaidBGains
extends RefCounted
## Raid upgrades in the campaign (`RaidBUpgrades`): what pays one, what lies there to choose from, and the choice as an input of the campaign. Only where
## `BCampaignSession.old_raid_out` is on. An offer waits as long as the player likes; the next one is dealt when it is settled.

## The move: this, a colon, the upgrade, and with all places taken "@" and the one it replaces. `NOTHING` in the upgrade's place: none of them.
const MOVE := "raid_up"
const NOTHING := "none"
const WHY_OFF := "This campaign has no raid upgrades."
## Where it can be chosen.
const SCREENS: Array[String] = [BCampaignState.SCREEN_MAP, BCampaignState.SCREEN_BRIEF]


## The crew stands: the picks a campaign opens with.
static func begun(gs: BCampaignSession) -> void:
	if gs.old_raid_out:
		_rules().won_at_start(_wins(gs))
		_deal(gs)


## A netrun won, or won back, a site of this tier.
static func won_site(gs: BCampaignSession, tier: int) -> void:
	if gs.old_raid_out:
		_rules().won_site(_wins(gs), tier)
		_deal(gs)


## A raid is over; `next_kind`: which comes next as things stand now.
static func won_raid(gs: BCampaignSession, result: RaidBResult, next_kind: int) -> void:
	if gs.old_raid_out:
		_rules().won_raid(_wins(gs), result, next_kind)
		_deal(gs)


## What there is to choose from now: [{id, rank: the one it would have, full: it asks which one it replaces, words: what it says instead of its rule, before
## the first raid; else ""}]; empty: nothing.
static func offer(gs: BCampaignSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if gs.c.raid_wins != null:
		var first := gs.plain_start and gs.c.raid_wins.dealt == 1
		for id in gs.c.raid_wins.offer:
			out.append({"id": id, "words": String(_rules().data.first_words.get(id, "")) if first else "", "rank": gs.c.raid_b.upgrades.count(id) + 1, "full": _rules().must_drop(gs.c.raid_b, id)})
	return out


## What we carry: [{id, rank}], in the order the first rank of each came.
static func carried(gs: BCampaignSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if gs.c.raid_b != null:
		for id: String in RaidBUpgrades.kinds(gs.c.raid_b):
			out.append({"id": id, "rank": gs.c.raid_b.upgrades.count(id)})
	return out


## The move that takes `id` for `drop`.
static func move_of(id: String, drop: String = "") -> String:
	return "%s:%s%s" % [MOVE, NOTHING if id.is_empty() else id, "" if drop.is_empty() else "@" + drop]


## Does the move with what stands behind its colon. Returns why not, or "".
static func move(gs: BCampaignSession, what: String) -> String:
	if not gs.old_raid_out:
		return WHY_OFF
	if gs.c.raid_wins == null or not SCREENS.has(gs.c.screen):
		return RaidBUpgrades.NOT_NOW
	var id := what.get_slice("@", 0)
	var drop := what.get_slice("@", 1) if what.contains("@") else ""
	if id == NOTHING:
		id = ""
	var no := _rules().why(gs.c.raid_b, gs.c.raid_wins, id, drop)
	if no.is_empty():
		_rules().take(gs.c.raid_b, gs.c.raid_wins, id, drop)
		_deal(gs)
	return no


## What is due and has something to choose from is laid out; a pick with nothing to offer is gone.
static func _deal(gs: BCampaignSession) -> void:
	var of := gs.c.raid_b
	var now := RaidBCampaign.in_the_city().stand(gs.c, of)  # the dice and the crew as they are today
	while gs.c.raid_wins.owed > 0 and not _rules().deal(now, gs.c.raid_wins, gs.plain_start and gs.c.raid_wins.dealt == 0):
		gs.c.raid_wins.owed -= 1


static func _wins(gs: BCampaignSession) -> RaidBWins:
	if gs.c.raid_b == null:
		gs.c.raid_b = RaidBStand.new()
	if gs.c.raid_wins == null:
		gs.c.raid_wins = RaidBWins.new()
	return gs.c.raid_wins


static func _rules() -> RaidBUpgrades:
	return RaidBUpgrades.new(load(RaidBAfterData.CONFIG_PATH) as RaidBAfterData, load(RaidBData.CONFIG_PATH) as RaidBData)
