class_name PanelFacts
extends RefCounted
## What the panels say, read once from the state when one opens. Plain values, no nodes, nothing is changed. The pages know nothing else,
## so another set of rules only has to fill this.
##
## A sign is {"of": the set it is drawn from (PanelKit.sign), "id": its id there}. A thing is {"sign", "name", "says"}.

# --- HQ ---
## The wheel /root: the health of the HQ in percent, and its wedges in the order they crack. A wedge is {"sticker": a thing or empty,
## "cracks_at": percent}.
var health := 100
var wedges: Array[Dictionary] = []
## What the boss can do (things with "gone": lost for good), in its own order.
var powers: Array[Dictionary] = []
## The wheel of the campaign's own /root in place of `wedges`: {"doc", "dmg", "combos", "wedges": as HqWheel.show_state takes them, "health": in words,
## "says": wedge -> {"name", "says"}}; empty: none.
var root: Dictionary = {}
## Who they are, for their paper: {"name", "letterhead", "color"}.
var corp: Dictionary = {}
## The places that are ours: things with "count", "names" (each place's own), "down" (broken) and "who" (ids of the people there).
var places: Array[Dictionary] = []
var heat := 0
var heat_most := 100
var heat_marks: Array[int] = []

# --- for the raid ---
## What can be laid: things with "left" and "from" (things: who or what brings it).
var traps: Array[Dictionary] = []
## Combos landed so far, of so many; upgrades carried (things with "rank"). Both need the raid's book.
var combos: Array[String] = []
var carried: Array[Dictionary] = []
var book: RaidBoardBook = null

# --- crew ---
## Everyone, the one who is out first. A person is {"id", "name", "face" (class id of the photo), "sign", "job", "level", "hp", "hp_most",
## "out", "record" ([[number, word]]), "deck" ([id]), "hand" ([id]), "to_come" ([id]), "talents", "implants"
## (things), "post" (a thing or empty), "brings" (things), "says"}. In the four-wedge fight a card is a BuffCard's dictionary in place of an
## id, "wheel" is empty, and "helps" is what the person can do once in somebody else's fight (a thing with "used", or none).
var people: Array[Dictionary] = []
## Those who did not come back, the same way.
var lost: Array[Dictionary] = []
## The last run in one line, empty before the first.
var last_run := ""

# --- a choice that waits ---
## What may be chosen now, empty when nothing may: {"of": &"talent", &"upgrade" or &"root", "at": the person's id or the wedge, "offers":
## things}, for an upgrade also "skip": true when none may be taken. Only the city gives this: from anywhere else the open slot is shown and
## stays open. A person with an open slot has "open". A sticker for /root is put on any wedge that has none, cracked or not.
var choice: Dictionary = {}
## An upgrade waits to be chosen.
var upgrade_open := false
## A sticker for /root waits: every wedge without one calls.
var root_open := false
## The stickers on /root may be moved now: in the city, between raids.
var may_move := false


## `words` without the names of combos that nobody has landed yet.
func known_words(words: String) -> String:
	if book == null:
		return words
	var out := words
	for m in RegEx.create_from_string(" \\(([^)]*)\\)").search_all(words):
		var landed: Array[String] = []
		var any := false
		for q: Dictionary in book.combos:
			if RegEx.create_from_string("\\b%s\\b" % q["name"]).search(m.get_string(1)) != null:
				any = true
				if combos.has(String(q["id"])):
					landed.append(String(q["name"]))
		if any:
			out = out.replace(m.get_string(), "" if landed.is_empty() else " (%s)" % ", ".join(landed))
	for q: Dictionary in book.combos:
		if not combos.has(String(q["id"])):
			out = out.replace(" like a %s" % q["name"], "")
	return out


## The five wedges of /root with the stickers `stuck` on the first of them.
func set_wedges(stuck: Array[Dictionary]) -> void:
	wedges.clear()
	for i in RootWheel.WEDGES:
		@warning_ignore("integer_division")
		wedges.append({"sticker": stuck[i] if i < stuck.size() else {}, "cracks_at": 100 - (i + 1) * 100 / RootWheel.WEDGES})
