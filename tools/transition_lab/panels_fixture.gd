extends RefCounted
## The browser rules' facts for the panels, so that their pages can be seen before the rules are here: one crew in the middle of a
## campaign. The pieces of the raid come from the raid's book (tools/raid_board_lab/fixtures/book.json). The stickers of /root and what
## the boss has lost are stand-ins: the repository does not say yet what they are.

const BOOK := "res://tools/raid_board_lab/fixtures/book.json"
const CREW := [["CINDER", "GUNNER", 3, &"breaker", 60, 60, [6, 19, 4]], ["FLINT", "SAPPER", 2, &"wrecker", 58, 64, [4, 13, 2]], ["DRIFT", "HACKER", 2, &"ghost", 41, 52, [5, 15, 1]],
	["LATCH", "FIXER", 1, &"rigger", 55, 55, [2, 6, 0]]]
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
const HAND := [&"jolt", &"jolt", &"fine_tune", &"brute_spin", &"jolt"]
const LEFT := [&"brute_spin", &"fine_tune", &"jolt", &"mirror_flip", &"overdrive"]
const TALENTS := [["HARD REBOUND", "The first miss of a fight costs no RAM."], ["STEADY", "One more free nudge each turn."]]
const IMPLANTS := [&"static_coat", &"overvolt"]
const STAND_INS := [["STICKER ONE", "GRID", "Stand-in: what this sticker does is still to come from the rules."], ["STICKER TWO", "GRID", "Stand-in: what this sticker does is still to come from the rules."],
	["STICKER THREE", "GRID", "Stand-in: what this sticker does is still to come from the rules."]]


## The facts for `mode`.
static func read(mode: StringName) -> PanelFacts:
	var f := PanelFacts.new()
	f.book = RaidBoardBook.read(BOOK)
	f.health = 76
	var stuck: Array[Dictionary] = []
	for q: Array in STAND_INS:
		stuck.append({"sign": {"of": "root", "id": "TALK" if stuck.size() == 0 else "WIRES" if stuck.size() == 1 else "GLUE", "tone": [Palette.NOTE_YELLOW, Palette.NET_CYAN, Palette.CELL_ACID][stuck.size()]}, "name": q[0], "says": q[2]})
	f.set_wedges(stuck)
	f.losses = [{"sign": {}, "name": "STAND-IN", "says": ""}]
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
	var gone := _person(["SPARK", "SAPPER", 2, &"wrecker", 0, 60, [3, 9, 1]], mode, f.book)
	f.lost.append(gone)
	f.last_run = "Last run: CINDER, 340 Cycles, Heat +6"
	return f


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
	var implants: Array = []
	for id: StringName in IMPLANTS:
		var d := RunManager.lookup().get_content(id)
		implants.append({"sign": {}, "name": TextDb.t(d, "display_name"), "says": TextDb.t(d, "description")})
	return {"id": StringName(q[0].to_lower()), "name": q[0], "face": q[3], "sign": {"of": "class", "id": q[1]}, "job": q[1], "level": "LEVEL %d" % q[2], "hp": q[4], "hp_most": q[5],
		"out": "OUT NOW" if out else "", "deck": HAND + LEFT, "hand": HAND if out and mode == &"fight" else [], "to_come": LEFT, "wheel": {},
		"talents": TALENTS.map(func(t: Array) -> Dictionary: return {"sign": {}, "name": t[0], "says": t[1]}), "implants": implants, "post": post, "brings": brings, "says": job["says"],
		"record": [[q[6][0], "runs"], [q[6][1], "fights"], [q[6][2], "elites"]]}
