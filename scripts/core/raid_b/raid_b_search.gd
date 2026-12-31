class_name RaidBSearch
extends RefCounted
## Which streets the next raid of a campaign is fought on (`streets` of `tools/proto_web/joined2/joined.js`): there is
## always an answer. When a site lies too deep in our ground they come for another of ours, then for our HQ, then with
## other streets closed, then through the DMZ as if it was theirs; at last they start at their own HQ.

var draws: RaidBDraw
var lasts: RaidBDrawLast
var rules: RaidBGroundData


func _init(ground: RaidBGround) -> void:
	draws = RaidBDraw.new(ground)
	lasts = RaidBDrawLast.new(draws)
	rules = ground.rules


## The raid on the ground we hold; null only when no way at all is left. `aim`: the site it is meant for. `last`: it is the last kind. `seed_number`: of this raid. `lasting`: our works, oldest first.
func find(w: RaidBWorld, held: PackedInt32Array, open: PackedInt32Array, seed_number: int, aim: int, last: bool, lasting: Array[Dictionary] = []) -> RaidBFound:
	var none := PackedInt32Array()
	var drops: Array[int] = [0]
	if not lasting.is_empty():
		drops.append(lasting.size())
	for dmz: PackedInt32Array in ([open, none] if not open.is_empty() else [none]):
		for n in drops:
			var q := _look(w, held, dmz, seed_number, aim, last, lasting.slice(0, lasting.size() - n), false)
			if q != null:
				q.dropped = n
				return q
	for n in drops:
		var q := _look(w, held, none, seed_number, aim, last, lasting.slice(0, lasting.size() - n), true)
		if q != null:
			q.dropped = n
			return q
	return null


func _look(w: RaidBWorld, held: PackedInt32Array, open: PackedInt32Array, seed_number: int, aim: int, last: bool, lasting: Array[Dictionary], corp_too: bool) -> RaidBFound:
	var hold := draws.ground.hold(w, held, open)
	var works := RaidBWorks.new(draws.city.ends.size(), lasting)
	# per district: how far the corp sites lie
	var from: Dictionary[int, PackedInt32Array] = {}
	var out := RaidBFound.new()
	out.open = open
	for k in (rules.draws.y if corp_too else rules.draws.x):
		var s := seed_number + k * rules.next_seed
		if last and not held.is_empty() and not corp_too:
			for q in lasts.pairs(w, held, s):
				if _able(w, held, open, q.districts[0], works, hold, corp_too, from, rules.look.x):
					out.streets = lasts.draw(w, held, open, s, q, lasting)
					if out.streets != null:
						out.target = w.home
						return out
		var first := w.home if last else aim
		var l := PackedInt32Array([first])
		var others := PackedInt32Array()
		for d in held:
			if d != first:
				others.append(d)
		l.append_array(RaidBDice.new(s).deal_numbers(others, others.size()))
		if first != w.home:
			l.append(w.home)
		for d in l:
			if _able(w, held, open, d, works, hold, corp_too, from, rules.look.y):
				out.streets = draws.draw(w, held, open, s, d, lasting, corp_too)
				if out.streets != null:
					out.target = d
					return out
	return null


## Whether a corp site lies near enough to district `d` that drawing could find anything at all.
func _able(w: RaidBWorld, held: PackedInt32Array, open: PackedInt32Array, d: int, works: RaidBWorks, hold: RaidBHold, corp_too: bool, from: Dictionary[int, PackedInt32Array], off: int) -> bool:
	if not from.has(d):
		var l := PackedInt32Array()
		for q in draws.starts_of(w, held, open, d, works, corp_too):
			if not hold.mine(w.at(q.y).site):
				l.append(q.x)
		from[d] = l
	for v in from[d]:
		if v >= rules.way.x - off and v <= rules.way.y + off:
			return true
	return false
