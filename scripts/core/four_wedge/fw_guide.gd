class_name FwGuide
extends RefCounted
## The guided first fight's forced steps (ENGINE_ORDER K, engine v25). Pure reads of a fight's state and the content's FwGuideData: which step
## is next, may this move be made now. The rules that use it are in FwFight.new_fight (fixed deck), FwPlay.can_play and FwResolver.end_turn.


## The forced step now (a row of FwGuideData.steps), {} when the fight is not guided or every step is done.
static func step(s: FwState, c: FwContent) -> Dictionary:
	if not s.guide or c.guide == null or s.gi >= c.guide.steps.size():
		return {}
	return c.guide.steps[s.gi]


## Is a step still forced?
static func forced(s: FwState, c: FwContent) -> bool:
	return not step(s, c).is_empty()


## Does the forced step allow playing `card` on `slot`? True when no step is forced.
static func allows_play(s: FwState, c: FwContent, card: String, slot: int) -> bool:
	var st: Dictionary = step(s, c)
	if st.is_empty():
		return true
	return String(st["do"]) == FwGuideData.STEP_PLAY and String(st["k"]) == card and int(st["i"]) == slot


## Does the forced step allow SEND IT? True when no step is forced.
static func allows_send(s: FwState, c: FwContent) -> bool:
	var st: Dictionary = step(s, c)
	return st.is_empty() or String(st["do"]) == FwGuideData.STEP_SEND


## The deck of the guided fight: the guide's fixed deck plus the family's signature card.
static func deck_of(c: FwContent, family: String) -> PackedStringArray:
	var d: PackedStringArray = c.guide.deck.duplicate()
	var fam: FwFamilyData = c.families.get(family) as FwFamilyData
	if fam != null and fam.signature != "":
		d.append(fam.signature)
	return d
