class_name FwSignatureDraft
extends RefCounted
## FWB14 (G2, designer 2026-12-08): every operative is drafted with a signature (its wheel2 core), drawn at random from its class's
## signatures. The draw is a pure function of the campaign seed, the operative's callsign and class: a named stream made on demand
## (RngStreams.make_stream, never saved, never advancing a campaign stream, so a campaign without it replays the same street and
## rewards), one draw over the class's signature ids sorted by id (the tie-break). The same call gives the same signature at draft, on
## an old save's load and in the four-wedge adapter, so the three can never disagree.

const STREAM_PREFIX := "signature_"


## The signature ids of class `cls`, sorted by id.
static func pool(cls: String) -> Array:
	return TalentWheel2.pool_for({"cls": cls}, TalentWheel2.KIND_SIGNATURE)


## The signature drafted for callsign `cs` of class `cls` in campaign `camp_seed` ("" when the class has none).
static func pick(camp_seed: int, cs: String, cls: String) -> String:
	var p: Array = pool(cls)
	if p.is_empty():
		return ""
	var rng: RandomNumberGenerator = RngStreams.make_stream(camp_seed, StringName("%s%s_%s" % [STREAM_PREFIX, cls, cs]))
	return String(p[int(rng.randi() % p.size())])


## Gives operative `op` its drafted signature as the core of its wheel2 wheel (a new empty wheel when it has none). False (nothing
## changes) when it already holds a core, its wheel is not a wheel2 wheel, or its class has no signature.
static func give(op: BOperativeState, camp_seed: int) -> bool:
	if not op.wheel.is_empty() and (not TalentWheel2.is_w2(op.wheel) or String(op.wheel["core"]) != ""):
		return false
	var sig: String = pick(camp_seed, op.cs, op.cls)
	if sig == "":
		return false
	if op.wheel.is_empty():
		op.wheel = TalentWheel2.empty()
	op.wheel["core"] = sig
	return true
