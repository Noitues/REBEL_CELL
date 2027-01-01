class_name RaidBAfterData
extends Resource
## The numbers and words of what stands round a slow-burn raid in the campaign: the best plays that stay in the streets
## (RAID_RULES.md 10) and the pieces bought for one raid. The same as LEVERS and WORK in
## `tools/proto_web/joined2/raid_rules.js` and BUY in `growth.js`; tune `content/config/raid_b_after.tres`.

const CONFIG_PATH := "res://content/config/raid_b_after.tres"

@export_group("The best plays stay")
## So many plays to choose from at most, and how many may stay after an ordinary raid.
@export var plays: int = 3
@export var keeps: int = 1
## A play counts when the crowd lost so many steps, or when anybody went out; everybody out counts as so many steps.
@export var play_least: int = 3
@export var play_out: int = 10
## What each piece leaves; a JAM that turned them back leaves what FALSE ORDERS leave.
@export var leaves: Dictionary[String, String] = {}
@export var leaves_door: String = "ONEWAY"
## What our pieces without an owner are called in the name of a play; the traps have their titles in RaidBData.
@export var piece_titles: Dictionary[String, String] = {}

@export_group("Lasting works")
@export var titles: Dictionary[String, String] = {}
## Those that stand on a corner; the others take a street.
@export var on_corner: PackedStringArray = PackedStringArray()
@export var wreck_title: String = "a container on a truck"
## Streets in a row of a ONE WAY, corners of a GRIDLOCK.
@export var one_run: int = 4
@export var gridlock: int = 4
## A street runs straight on when the two directions agree so far (1: exactly).
@export_range(0.0, 1.0) var straight: float = 0.6
## A street runs beside another one when they are so nearly parallel, shifted by less than so many metres along them and lie more than so many apart.
@export_range(0.0, 1.0) var parallel: float = 0.8
@export var shifted: float = 60.0
@export var beside: float = 25.0

@export_group("Our HQ")
## Health it has at most.
@export var whole: int = 100

@export_group("Upgrades won")
## The switch: off, nothing pays an upgrade and none is offered. The game still plays without them. On, what only served the old raid goes
## too (`BCampaignSession.old_raid_out`): no page shows traits or raid weapons, and the talents in `talents_out` are not offered.
@export var upgrades_won: bool = false
## Talents that do nothing any more: not in a fight, not on a netrun, not in a raid.
@export var talents_out: PackedStringArray = PackedStringArray()
## Every upgrade, in the order they are dealt from; only for a crew with somebody of this class, or who brings one of these traps. Names and words are in the raid's book.
@export var upgrades: PackedStringArray = PackedStringArray()
@export var upgrade_class: Dictionary[String, String] = {}
@export var upgrade_needs: Dictionary[String, PackedStringArray] = {}
## The upgrades a campaign may open with, before anybody has seen a raid: what each says there, without the name of a combo, a commander or a piece still
## unknown. Its whole rule is in the raid's book.
@export var first_words: Dictionary[String, String] = {}
## Upgrades to choose from; different ones carried at most; picks before the first raid; picks for a site won, by its tier (1 first).
@export var offered: int = 3
@export var carried: int = 4
@export var first_picks: int = 1
@export var site_picks: PackedInt32Array = PackedInt32Array()

@export_group("Pieces bought for one raid")
## The price of the first, how much every one bought in this campaign adds, how many for one raid.
@export var roadblock: Vector3i = Vector3i(8, 4, 3)
@export var trap: Vector3i = Vector3i(20, 10, 2)


## What is wrong with these numbers, by name.
func validate() -> Array[String]:
	var out: Array[String] = []
	for key: String in ["plays", "keeps", "play_least", "one_run", "gridlock", "whole", "offered", "carried"]:
		if int(get(key)) <= 0:
			out.append("%s: must be more than 0" % key)
	for key: String in ["roadblock", "trap"]:
		var v: Vector3i = get(key)
		if v.x <= 0 or v.y < 0 or v.z < 0:
			out.append("%s: a price, a rise and a most" % key)
	for piece in leaves:
		if not titles.has(leaves[piece]):
			out.append("leaves: %s leaves nothing that has a title" % piece)
	for kind in on_corner:
		if not titles.has(kind):
			out.append("on_corner: %s has no title" % kind)
	if first_picks < 0 or site_picks.is_empty():
		out.append("site_picks: a number for each tier, and first_picks not below 0")
	for id: String in upgrade_class.keys() + upgrade_needs.keys() + first_words.keys():
		if not upgrades.has(id):
			out.append("upgrades: %s is asked for something but is none" % id)
	return out


## Whether a work of this kind stands on a corner.
func is_on_corner(kind: String) -> bool:
	return on_corner.has(kind)
