class_name RaidBEnd
extends RefCounted
## How a raid ends.

const Phase := RaidBState.Phase


## They are too late: nobody can be there in time any more, even if nothing more is done. All burns, and the raid is over at once.
static func settle(s: RaidBState) -> bool:
	if s.phase != Phase.RUN or s.again or not RaidBAhead.prospect(s).safe:
		return false
	s.safe = true
	s.steps += RaidBAhead.burn_time(s)
	s.evidence = 0
	over(s, false)
	return true


## The raid is over with the evidence that is left. `stayed`: whoever held the site stayed behind.
static func over(s: RaidBState, stayed: bool) -> void:
	s.phase = Phase.DONE
	mark(s)
	var holder := s.person(s.who)
	if stayed and s.is_last() and holder != null:
		s.stayed = s.stayed + ([RaidBLeft.new(holder, s.goals.size())] as Array[RaidBLeft])
	var r := RaidBFate.of_staying(s, s.evidence) if stayed else RaidBFate.of(s, s.evidence)
	r.clean = s.evidence <= 0
	r.late = s.safe
	r.stayed = stayed
	s.result = r


## Notes the step a round ends in.
static func mark(s: RaidBState) -> void:
	var marks := s.marks.duplicate()
	marks.append(s.steps)
	s.marks = marks
