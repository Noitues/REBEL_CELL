class_name RaidBUpgrades
extends RefCounted
## How upgrades are won (RAID_RULES.md): a raid pays by how much burned, a site by its tier; each pick is one of three, a new one or
## a rank more of one we have. With all places taken a new one replaces another with all its ranks. A pure port of `offerPicks`
## and `pick` in `tools/proto_web/joined2/raid_rules.js`. The campaign asks for it through `RaidBGains`.
## The order: `won_...`, then `deal`, then `why` and `take`, and `deal` again until it offers nothing.

const NOT_NOW := "Not now."
const NOT_OFFERED := "Not on offer."
const FULL := "You carry %d. Choose the one it replaces."

var data: RaidBAfterData
var rules: RaidBData


func _init(numbers: RaidBAfterData, raid_rules: RaidBData) -> void:
	data = numbers
	rules = raid_rules


## The picks a campaign opens with.
func won_at_start(wins: RaidBWins) -> void:
	_owe(wins, data.first_picks)


## A raid is over; `next_kind`: which raid comes next as things stand now. An upgrade it cost us is taken by `RaidBAfter`.
func won_raid(wins: RaidBWins, result: RaidBResult, next_kind: int) -> void:
	wins.kind = next_kind
	_owe(wins, result.up)


## A netrun won or won back a site of this tier (1 to 3).
func won_site(wins: RaidBWins, tier: int) -> void:
	_owe(wins, data.site_picks[tier - 1])


## Lays out what there is to choose from, when a pick is due and nothing lies there yet. Returns whether there is anything.
## `plain`: only what a campaign may open with (`RaidBAfterData.first_words`).
func deal(stand: RaidBStand, wins: RaidBWins, plain: bool = false) -> bool:
	if wins.owed > 0 and wins.offer.is_empty():
		wins.offer = _drawn(stand, RaidBDice.new(stand.campaign_seed * 53 + wins.kind * 11 + wins.dealt * 3 + 7), plain)
		wins.dealt += 1
	return not wins.offer.is_empty()


## Whether taking `id` asks which one it replaces.
func must_drop(stand: RaidBStand, id: String) -> bool:
	return not stand.upgrades.has(id) and kinds(stand).size() >= data.carried


## Why `id` cannot be taken for `drop`, or "". `id` "": keep what we have.
func why(stand: RaidBStand, wins: RaidBWins, id: String, drop: String = "") -> String:
	if wins.offer.is_empty():
		return NOT_NOW
	if id.is_empty():
		return ""
	if not wins.offer.has(id):
		return NOT_OFFERED
	return FULL % data.carried if must_drop(stand, id) and not stand.upgrades.has(drop) else ""


## Takes `id`, or nothing. Ask `why` first.
func take(stand: RaidBStand, wins: RaidBWins, id: String, drop: String = "") -> void:
	if not id.is_empty():
		var have := stand.upgrades.duplicate()
		if must_drop(stand, id):
			have = PackedStringArray(Array(have).filter(func(k: String) -> bool: return k != drop))
		have.append(id)
		stand.upgrades = have
	wins.owed -= 1
	wins.offer = PackedStringArray()


func _owe(wins: RaidBWins, picks: int) -> void:
	wins.owed += picks


## One we do not have and one we have, if there are such, and the rest from both.
func _drawn(stand: RaidBStand, dice: RaidBDice, plain: bool) -> PackedStringArray:
	var fresh := Array(data.upgrades).filter(func(k: String) -> bool: return not stand.upgrades.has(k) and _useful(k, stand.crew) and (not plain or data.first_words.has(k)))
	var more := kinds(stand).filter(func(k: String) -> bool: return stand.upgrades.count(k) < rules.ranks)
	fresh = dice.deal(fresh, fresh.size())
	more = dice.deal(more, more.size())
	var out: Array = []
	if data.offered > 1:
		for list: Array in [fresh, more]:
			if not list.is_empty():
				out.append(list.pop_front())
	return PackedStringArray(dice.deal(out + dice.deal(fresh + more, data.offered - out.size()), data.offered))


## Whether a crew like this has any use for upgrade `id`.
func _useful(id: String, crew: Array[RaidBPerson]) -> bool:
	var cls: String = data.upgrade_class.get(id, "")
	if not cls.is_empty() and not crew.any(func(q: RaidBPerson) -> bool: return q.kind == cls):
		return false
	var needs: PackedStringArray = data.upgrade_needs.get(id, PackedStringArray())
	return needs.is_empty() or crew.any(func(q: RaidBPerson) -> bool:
		return rules.class_of(q.kind).brings.any(func(trap: String) -> bool: return needs.has(trap)))


## The different upgrades we carry, in the order the first rank of each came.
static func kinds(stand: RaidBStand) -> Array:
	var out: Array = []
	for k in stand.upgrades:
		if not out.has(k):
			out.append(k)
	return out
