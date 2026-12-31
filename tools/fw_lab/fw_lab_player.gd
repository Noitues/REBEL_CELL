class_name FwLabPlayer
extends RefCounted
## The two standard players of the four-wedge fight for measuring: both look one move ahead. CAREFUL holds a wedge and its health dear; SPENDER spends
## health: while more than `RESERVE` wedges can still be lost it hurts the corp first and lets its own wedges take the hits, and wins a little more often.
##   var player := FwLabPlayer.new()
##   while not fight.is_over(): session.move(player.choice(fight, FwLabPlayer.SPENDER))

const CAREFUL := "careful"
const SPENDER := "spender"
const PLAYERS: Array[String] = [CAREFUL, SPENDER]
## The spender stops spending when no more wedges than this may be lost.
const RESERVE := 3
const WEDGE := 100
const HEALTH := 40
const SHIELD := 20
const OVER := 100000
const DIGEST_INTEGRITY := 15

## Off: no choice is remembered.
var remembers := true
var _known: Dictionary = {}


## Another operative or another fight's cards: what is remembered no longer counts.
func forget() -> void:
	_known.clear()


## What the wedges lost in a move cost beyond the 1 each that the rules took.
static func pay(s: FwState, had: int, cost: int, content: FwContent) -> void:
	var lost := had - s.integrity
	if cost == 1 or lost <= 0:
		return
	s.integrity -= lost * (cost - 1)
	if s.integrity <= 0:
		s.down = true
		FwFight.settle(s, content)


## The move `who` makes in the fight `a`: the one whose turn looks best when it is sent at once. `cost`: the health a lost wedge costs.
## A choice is remembered with the most health any move of it would cost: whoever has more than that chooses the same.
func choice(a: FwStreetAdapter, who: String, cost: int = 1) -> String:
	var spends := who == SPENDER and a.state.integrity > RESERVE * cost
	var told := FwFight.digest(a.state)
	told[DIGEST_INTEGRITY] = 0
	var key := var_to_str([told, a.enemy_id, cost, spends])
	if remembers and _known.has(key) and a.state.integrity > int(_known[key][1]):
		return _known[key][0]
	var had := a.state.integrity
	var most := 0
	var best := -OVER * 2
	var pick := FwStreetAdapter.MOVE_SEND
	var tries: Array = [{}]
	tries.append_array(FwPlay.moves(a.state, a.content))
	for mv: Dictionary in tries:
		var t: FwState = a.state.copy()
		if not mv.is_empty() and not FwPlay.play(t, a.content, int(mv["h"]), int(mv["i"])):
			continue
		if t.outcome == "":
			FwResolver.end_turn(t, a.content)
		pay(t, had, cost, a.content)
		most = maxi(most, had - t.integrity)
		var v := _worth(t, spends)
		if v > best:
			best = v
			pick = FwStreetAdapter.MOVE_SEND if mv.is_empty() else FwStreetAdapter.play_move(int(mv["h"]), int(mv["i"]))
	if had > most:
		_known[key] = [pick, most]
	return pick


static func _worth(s: FwState, spends: bool) -> int:
	if s.outcome == "win":
		return OVER - s.turn
	if s.outcome == "lose":
		return -OVER
	var v := WEDGE * (s.owned(FwFight.OWNER_PLAYER) - s.owned(FwFight.OWNER_CORP)) + (0 if spends else HEALTH * s.integrity + SHIELD * s.integrity_shields)
	for w in s.wedges:
		if w.o == FwFight.OWNER_CORP:
			v -= w.hp * (2 if spends else 1)
		elif not spends:
			v += w.hp
	return v
