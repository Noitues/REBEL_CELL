class_name RaidBCards
extends RefCounted
## Burning one of the cards in hand for its effect; once a raid.

const NONE := RaidBMap.NONE


## Burns card `k`. Returns "", or why not.
static func burn(s: RaidBState, k: String) -> String:
	if s.phase != RaidBState.Phase.RUN:
		return "Only while they are on the streets."
	if s.card_played:
		return "One card a raid."
	if not s.cards.has(k):
		return "Not in your hand."
	if k == "REWIRE" and not s.traps.any(func(t: RaidBTrap) -> bool: return not t.cool):
		return "You have no ready trap to move."
	var r := s.rules
	var play := RaidBPlaying.new(s, r.card_titles[k], RaidBPlay.CARD, NONE, NONE)
	match k:
		"SPIKE":
			for u in s.on_map():
				u.stick(u.hold + r.card_hold, u.held_by)
		"GHOST":
			RaidBTurning.turn(s, s.on_map(), r.card_back)
		"KILL":
			var u := first(s)
			if u != null:
				u.out = true
		"OVERCLOCK":
			s.fast = r.card_fast
			play.is_worth(r.card_fast)
			play.says("The next %s burn double." % RaidBNames.steps(r.card_fast))
		"REWIRE":
			s.rewire = r.card_moves
			play.says("Move up to %s: click one, then its new corner." % Counted.of(r.card_moves, "ready trap"))
	s.card_played = true
	var gone := s.cards_burned.duplicate()
	gone.append(k)
	s.cards_burned = gone
	play.done(s)
	return ""


## Who gets to the site first if nothing more is done; a truck of ours does not count. null: nobody is left.
static func first(s: RaidBState) -> RaidBUnit:
	var reach := RaidBAhead.arrivals(s)
	var best: RaidBUnit = null
	for u in s.walking():
		if not u.ram and (best == null or reach[u.id] >= 0 and (reach[best.id] < 0 or reach[u.id] < reach[best.id])):
			best = u
	return best
