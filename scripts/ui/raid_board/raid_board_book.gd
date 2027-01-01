class_name RaidBoardBook
extends RefCounted
## The words and pieces of the raid that no frame repeats: the twelve named combos, the upgrades, the units, the classes, the sites,
## the lasting works, the cards that can be burned. Today the browser build's own (`tools/raid_board_lab/export_fixtures.js book`), later content. No rules in here.

const PATH := "res://content/config/raid_board_book.json"

## The combos in the order of their page.
var combos: Array = []
var upgrades: Array = []
## So many upgrades are carried at most, and so many ranks each has.
var most := 0
var ranks := 0
var _by: Dictionary = {}  # group -> {id: entry}


## The book in JSON file `path` (an empty one when it is missing).
static func read(path: String) -> RaidBoardBook:
	var b := RaidBoardBook.new()
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not d is Dictionary:
		return b
	b.combos = d["combos"]
	b.upgrades = d["upgrades"]
	b.most = int(d["most"])
	b.ranks = int(d["ranks"])
	for group: String in ["combos", "upgrades", "units", "classes", "sites", "works", "cards"]:
		b._by[group] = {}
		for q: Dictionary in d[group]:
			b._by[group][q["id"]] = q
	return b


## Entry `id` of `group` (combos, upgrades, units, classes, sites, works, cards); empty when there is none.
func of(group: String, id: String) -> Dictionary:
	return (_by.get(group, {}) as Dictionary).get(id, {})


## Every entry of `group`.
func all(group: String) -> Array:
	return (_by.get(group, {}) as Dictionary).values()


## The rank of upgrade `id` in `carried` (entries {id, rank}), 0 without it.
static func rank_in(carried: Array, id: String) -> int:
	for q: Dictionary in carried:
		if q["id"] == id:
			return int(q["rank"])
	return 0


## What upgrade `id` does at `rank`.
func upgrade_words(id: String, rank: int) -> String:
	var q := of("upgrades", id)
	return "" if q.is_empty() else (q["says"] as Array)[clampi(rank, 1, ranks) - 1]


## What a card for the rank `rank` says: the rule at first, later only what the rank adds.
func card_words(id: String, rank: int) -> String:
	var q := of("upgrades", id)
	return "" if q.is_empty() else (q["cards"] as Array)[clampi(rank, 1, ranks) - 1]


## How combo `id` is made and what it does, with the upgrades `carried`.
func combo_words(id: String, carried: Array) -> String:
	var q := of("combos", id)
	return "" if q.is_empty() else "%s %s" % [q["how"], (q["says"] as Array)[clampi(rank_in(carried, q["upgrade"]), 0, ranks)]]
