extends RefCounted
## The browser rules' facts for the panels, so that their pages can be seen before the rules are here: one crew in the middle of a
## campaign. The pieces of the raid come from the raid's book (tools/raid_board_lab/fixtures/book.json). The talents are stand-ins.

const BOOK := "res://tools/raid_board_lab/fixtures/book.json"
const CREW := [["CINDER", "GUNNER", 3, &"breaker", 11, 15, [6, 19, 4]], ["FLINT", "SAPPER", 2, &"wrecker", 15, 15, [4, 13, 2]], ["DRIFT", "HACKER", 2, &"ghost", 13, 15, [5, 15, 1]],
	["LATCH", "FIXER", 1, &"rigger", 15, 15, [2, 6, 0]]]
const POSTS := {"FLINT": ["FREIGHT", "COPPER YARD"], "DRIFT": ["POWER", "FURNACE STATION"], "CINDER": ["HARBOR", "TAR HARBOR"], "LATCH": ["RADIO", "HILLTOP MAST"]}
const HOLDS := [["FREIGHT", ["COPPER YARD", "AXLE YARD"]], ["HARBOR", ["TAR HARBOR"]], ["MARKET", ["SPARROW MARKET"]], ["POWER", ["FURNACE STATION", "TURBINE STATION"]],
	["GARAGE", ["MAPLE GARAGE", "RUBBER GARAGE"]], ["RADIO", ["HILLTOP MAST"]]]
const TRAPS := [["WALL", "ROADBLOCK", 2, ["FLINT", "GARAGE", "MARKET"]], ["JAM", "JAM", 3, ["CINDER"]], ["FOAM", "FOAM", 3, ["FLINT"]], ["ORDERS", "FALSE ORDERS", 2, ["DRIFT"]],
	["FIRE", "CAR FIRE", 1, ["FLINT"]], ["DARK", "BLACKOUT", 0, ["DRIFT"]]]
const TRAP_SAYS := {"WALL": "Shuts a street.", "JAM": "Holds everyone on its corner for 3 steps and lets nobody in.", "FOAM": "Holds everyone on its corner and the corners beside it for 4 steps.",
	"ORDERS": "Everyone on its corner walks back 4 blocks.", "FIRE": "Shuts its corner while it burns.", "DARK": "They lose their way for a while."}
const CARRIED := [["NIGHT", 1, "BLACKOUT is wider and lasts 10 steps."], ["LIFT", 3, "Combos with a container are more than twice as strong."], ["MINUTE", 1, "Any number of held pieces go up while they walk."],
	["TALK", 2, "Combos with FALSE ORDERS are more than twice as strong."]]
const LANDED: Array[String] = ["CRUSH", "WIPEOUT", "PANIC"]
## The cards of the four-wedge fight: name, words, cost, chevrons of the time mark. Read off the plates and the browser's screenshot; words
## that say so are stand-ins until the rules are here.
const CARDS := {&"AMP": ["AMP", "The wedge does 1 more: ATTACK, DEFEND, HEAL or STATUS.", 1, 1], &"RANGE": ["RANGE", "The wedge reaches 2 wedges on each side.", 1, 1],
	&"SPIKE": ["SPIKE", "Stand-in: the words of SPIKE.", 1, 2], &"OVERCLOCK": ["OVERCLOCK", "Stand-in: the words of OVERCLOCK.", 2, 1],
	&"FOLLOW": ["FOLLOW-UP", "If the target already has it, the action repeats once. A second one on the same wedge adds nothing.", 1, 1]}
const HAND := [&"FOLLOW", &"AMP", &"AMP", &"AMP", &"RANGE"]
const LEFT := [&"OVERCLOCK", &"RANGE", &"RANGE", &"SPIKE", &"SPIKE"]
const TALENTS := [["TALENT A", "Stand-in: a talent of the four-wedge fight."], ["TALENT B", "Stand-in: another one."]]
const IMPLANTS := [["IMPLANT A", "Stand-in: an implant of the four-wedge fight."]]
## What somebody who is not out does once in a fight. The other classes' help is not known here yet.
const HELPS := {"HACKER": ["JAM 3", "Three times a wedge of theirs skips what it would do."], "SAPPER": ["CHARGE 9", "Goes off at the end of the turn."]}
## /root begins empty; five milestones earn one sticker each, chosen from three.
const ROOT := {"OPEN": ["OPEN SOURCE", "1 more card to choose from at every reward on the street."], "SUPPLY": ["SUPPLY LINES", "Whoever goes on a netrun first picks 1 of 3 cards for their deck."],
	"BUDGET": ["BLACK BUDGET", "Everything at the HQ costs 2 credits less, at least 1."], "HARDLINE": ["HARDLINE", "HQ repairs cost half."],
	"EARLY": ["EARLY WARNING", "A raid shows all its groups from the start."], "LEAK": ["LEAK", "The map shows which enemies wait in each netrun."],
	"DISCIPLINE": ["CELL DISCIPLINE", "The first level you give somebody counts as two."], "BENCH": ["DEEP BENCH", "Recruits arrive with a level to spend."],
	"SAFEHOUSE": ["SAFEHOUSE", "Your crew may be 5."], "SCORCHED": ["SCORCHED EARTH", "A lost site always turns into DMZ, even with evidence left."],
	"ENTRENCH": ["ENTRENCH", "Keep 1 more best play after each raid."], "GHOST": ["GHOST PROTOCOL", "The first netrun after a raid adds no Heat, up to Heat 100."]}
const STUCK := ["OPEN", "EARLY", "SAFEHOUSE"]
## The five abilities of the boss "autoclave"; the first two are lost.
const POWERS := [["SECOND BARRIER", "The 9 o'clock barrier is up from the start."], ["LONG SEALS", "Seals last one turn longer."], ["REGROWTH", "A cleansed corp wedge regains half its health."],
	["FAST MENDING", "Sealed corp wedges mend twice as fast."], ["DEFUSING BARRIER", "A wedge that crosses a barrier loses its TIME BOMB, DELAY and charge."]]
const OFFERS := {&"root": ["LEAK", "GHOST", "BENCH"], &"upgrade": ["GLUE", "WIRES", "STICKY"]}

## What waits to be chosen: "" nothing, else talent, upgrade or root. The slot is open in every mode, the choice only in the city.
static var waits := &""

## The facts for `mode`.
static func read(mode: StringName) -> PanelFacts:
	var f := PanelFacts.new()
	f.book = RaidBoardBook.read(BOOK)
	f.health = 76
	var stuck: Array[Dictionary] = []
	for id: String in STUCK:
		stuck.append(_root(id))
	f.set_wedges(stuck)
	for i in POWERS.size():
		f.powers.append({"sign": {}, "name": POWERS[i][0], "says": POWERS[i][1], "gone": i < 2})
	f.heat = 34
	f.heat_marks = [25, 50, 75, 100]
	for q: Array in HOLDS:
		var there: Array = []
		for who: String in POSTS:
			if POSTS[who][0] == q[0] and (mode == &"raid" or who in ["FLINT", "DRIFT"]):
				there.append(StringName(who.to_lower()))
		var place := f.book.of("sites", q[0])
		f.places.append({"sign": {"of": "site", "id": q[0]}, "name": place["name"], "says": place["says"], "count": q[1].size(), "names": q[1], "down": false, "who": there})
	for q: Array in TRAPS:
		f.traps.append({"sign": {"of": "trap", "id": q[0]}, "name": q[1], "says": TRAP_SAYS[q[0]], "left": q[2], "from": q[3].map(_from.bind(f.book))})
	f.combos = LANDED
	for q: Array in CARRIED:
		f.carried.append({"sign": {"of": "upgrade", "id": q[0]}, "name": f.book.of("upgrades", q[0])["name"], "rank": q[1], "short": q[2], "says": f.book.upgrade_words(q[0], q[1])})
	for q: Array in CREW:
		f.people.append(_person(q, mode, f.book))
	var gone := _person(["SPARK", "SAPPER", 2, &"wrecker", 0, 15, [3, 9, 1]], mode, f.book)
	f.lost.append(gone)
	f.last_run = "Last run: CINDER, 340 Cycles, Heat +6"
	_put_choice(f, mode)
	return f


static func _root(id: String) -> Dictionary:
	return {"sign": {"of": "root", "id": id}, "name": ROOT[id][0], "says": ROOT[id][1]}


static func _put_choice(f: PanelFacts, mode: StringName) -> void:
	var at: Variant = null
	var all: Array = []
	match waits:
		&"talent":
			at = &"flint"
			f.people[1]["open"] = true
			for t: Array in [["SHORT FUSE", "The first card of a fight costs no RAM."], ["THICK SKIN", "10 more health."], ["LOUD ENTRY", "The first hit of a fight counts twice."]]:
				all.append({"sign": f.people[1]["sign"], "name": t[0], "says": "Stand-in: " + t[1]})
		&"upgrade":
			f.carried.pop_back()
			f.upgrade_open = true
			for id: String in OFFERS[waits]:
				all.append({"sign": {"of": "upgrade", "id": id}, "name": f.book.of("upgrades", id)["name"], "says": f.book.card_words(id, 1)})
		&"root":
			f.root_open = true
			for id: String in OFFERS[waits]:
				all.append(_root(id))
	f.may_move = mode == &"city"
	if mode == &"city" and waits != &"":
		f.choice = {"of": waits, "at": at, "offers": all, "skip": waits == &"upgrade"}


static func _from(who: String, book: RaidBoardBook) -> Dictionary:
	for q: Array in CREW:
		if q[0] == who:
			return {"sign": {"of": "class", "id": q[1]}, "name": who, "says": q[1]}
	return {"sign": {"of": "site", "id": who}, "name": book.of("sites", who)["name"], "says": ""}


static func _person(q: Array, mode: StringName, book: RaidBoardBook) -> Dictionary:
	var job := book.of("classes", q[1])
	var out: bool = q[0] == "CINDER" and mode != &"raid"
	var post: Dictionary = {}
	if POSTS.has(q[0]) and not out and (mode == &"raid" or q[0] != "LATCH"):
		post = {"sign": {"of": "site", "id": POSTS[q[0]][0]}, "name": POSTS[q[0]][1], "says": "until the next raid is over", "hit": mode == &"raid" and q[0] == "FLINT"}
	var brings: Array = []
	for id: String in job["brings"]:
		for t: Array in TRAPS:
			if t[0] == id:
				brings.append({"sign": {"of": "trap", "id": id}, "name": t[1], "says": TRAP_SAYS[id]})
	return {"id": StringName(q[0].to_lower()), "name": q[0], "face": q[3], "sign": {"of": "class", "id": q[1]}, "job": q[1], "level": "LEVEL %d" % q[2], "hp": q[4], "hp_most": q[5],
		"out": "OUT NOW" if out else "", "deck": _cards(HAND + LEFT), "hand": _cards(HAND) if out and mode == &"fight" else [], "to_come": _cards(LEFT), "wheel": {},
		"talents": _things(TALENTS), "implants": _things(IMPLANTS), "helps": _help(q), "post": post, "brings": brings, "says": job["says"],
		"record": [[q[6][0], "runs"], [q[6][1], "fights"], [q[6][2], "elites"]]}


static func _cards(ids: Array) -> Array:
	return ids.map(func(id: StringName) -> Dictionary: return {"id": id, "name": CARDS[id][0], "says": CARDS[id][1], "cost": CARDS[id][2], "marks": CARDS[id][3]})


static func _things(all: Array) -> Array:
	return all.map(func(t: Array) -> Dictionary: return {"sign": {}, "name": t[0], "says": t[1]})


static func _help(q: Array) -> Dictionary:
	return {"sign": {}, "name": HELPS[q[1]][0], "says": HELPS[q[1]][1], "used": false} if HELPS.has(q[1]) else {}
