class_name RaidBInput
extends RefCounted
## What the player does in a raid as plain data, and how the rules take it. A raid's order and the list of what was done in it give the same
## raid again (`replay`), so that is all a campaign needs to keep of one.
##   {"do": "post", "site": place in [our HQ] + held, "sign"}   {"do": "wall" | "gate", "street"}   {"do": "trap", "corner", "kind"}
##   {"do": "take_back", "street" | "corner"}   {"do": "drive" | "reroute", "from", "to"}   {"do": "aim", "corner", "to"}   {"do": "double" | "wire" | "again", "corner"}
##   {"do": "burn", "card"}   {"do": "container", "street", "off"}   {"do": "spring", "trap" | "feature"}   {"do": "stay", "yes"}
##   {"do": "start"}   {"do": "step"}
## Streets and corners have the numbers of the raid. After the raid follow {"do": "keep", "work"} and {"do": "nothing"} (`RaidBKeep`).

const AFTER: Array[String] = ["keep", "nothing"]
## What each move has to say, for one that comes from a file; "|": one of them.
const SAYS: Dictionary[String, Array] = {"start": [], "step": [], "post": ["site", "sign"], "wall": ["street"], "gate": ["street"], "trap": ["corner", "kind"],
	"take_back": ["street|corner"], "drive": ["from", "to"], "reroute": ["from", "to"], "double": ["corner"], "wire": ["corner"], "again": ["corner"], "aim": ["corner", "to"], "burn": ["card"],
	"container": ["street", "off"], "spring": ["trap|feature"], "stay": ["yes"]}
const WORDS: Array[String] = ["sign", "kind", "card"]


## Whether `move`, read from a file, can be given to `act` at all: it says all it has to, and its numbers are streets, corners or places of `raid`.
static func is_whole(raid: RaidB, move: Dictionary) -> bool:
	if not SAYS.has(move.get("do")):
		return false
	var s := raid.state
	for said: String in SAYS[move["do"]]:
		var has := Array(said.split("|")).filter(func(k: String) -> bool: return move.has(k))
		if has.is_empty():
			return false
		var what: String = has[0]
		var v: Variant = move[what]
		if what == "yes":
			if not v is bool:
				return false
		elif what in WORDS:
			if not v is String:
				return false
		elif not v is int:
			return false
		elif what != "off":
			var most := s.order.held.size() + 1 if what == "site" else s.map.ends.size() if what == "street" else s.map.city_corner.size() if what == "corner" else maxi(s.map.ends.size(), s.map.city_corner.size())
			if v < 0 or v >= most:
				return false
	return true


## Does all of `moves` up to the end of the raid in `raid`, which was just opened. Returns "" or what went wrong, and with which.
static func replay(raid: RaidB, moves: Array[Dictionary]) -> String:
	var last := moves.size() - 1
	while last >= 0 and moves[last]["do"] in AFTER:
		last -= 1
	for i in last + 1:
		var move := moves[i]
		if move["do"] in AFTER:
			break
		raid.state.again = i < last
		var q := act(raid, move)
		if q.is_empty() or q[1] != "":
			return "move %d, %s: %s" % [i, move["do"], "unknown" if q.is_empty() else q[1]]
	return ""


## Does `move` in `raid`: [what was done in the board's words, why not or ""]; empty: nothing the raid knows. `events`: gets what happened in it.
static func act(raid: RaidB, move: Dictionary, events: Array[Dictionary] = []) -> Array:
	var s := raid.state
	match move["do"]:
		"start":
			return ["start", raid.start()]
		"step":
			if s.phase != RaidBState.Phase.RUN:
				return ["step", "They do not walk now."]
			events.append_array(raid.step())
			return ["step", ""]
		"post":
			var ours := PackedInt32Array([s.order.world.home])
			ours.append_array(s.order.held)
			return ["post", raid.post(ours[int(move["site"])], move["sign"])]
		"wall":
			return ["roadblock", raid.block(int(move["street"]))]
		"trap":
			return ["trap", raid.trap(int(move["corner"]), move["kind"])]
		"take_back":
			if move.has("street"):
				return ["taken_back", raid.block(int(move["street"]))]
			return ["taken_back", raid.trap(int(move["corner"]), "")]
		"drive":
			return ["moved", raid.drive(int(move["from"]), int(move["to"]))]
		"double":
			return ["doubled", raid.twin(int(move["corner"]))]
		"wire":
			return ["wired", raid.wire(int(move["corner"]))]
		"gate":
			return ["gate", raid.gate(int(move["street"]))]
		"again":
			return ["again", raid.rearm(int(move["corner"]))]
		"reroute":
			return ["rerouted", raid.rewire(int(move["from"]), int(move["to"]))]
		"aim":
			return ["aimed", raid.aim(int(move["corner"]), int(move["to"]))]
		"burn":
			return ["burned", raid.burn(move["card"])]
		"container":
			return ["container", raid.fire(RaidBUse.yard(int(move["street"]), int(move["off"])))]
		"spring":
			if move.has("trap"):
				return ["trap_sprung", raid.fire(RaidBUse.trap(int(move["trap"])))]
			return ["feature", raid.fire(RaidBUse.span(int(move["feature"])))]
		"stay":
			return ["stay", raid.stay(move["yes"], events)]
	return []
