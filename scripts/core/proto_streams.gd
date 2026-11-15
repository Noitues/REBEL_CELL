class_name ProtoStreams
extends RefCounted
## The Campaign B named ProtoRng streams (rng.json; TECH_SPEC 4). Two live for the whole campaign
## and are saved here: `campaign` and `operatives`. The rest are made on demand from their
## parameters (a fight, a raid, a street visit) and are saved by the state object that owns them.
## A forecast takes `forecast_copy()` and never touches the real streams.

const CAMPAIGN: StringName = &"campaign"
const OPERATIVES: StringName = &"operatives"
const STREET: StringName = &"street"
const FIGHT: StringName = &"fight"
const FIGHT_SPIN: StringName = &"fight_spin"
const FIGHT_ESCALATION_ORDER: StringName = &"fight_escalation_order"
const UNIQUE_ROLL: StringName = &"unique_roll"
const RAID_SOURCE: StringName = &"raid_source"
const RAID_ROUND_STATE: StringName = &"raid_round_state"
const RAID_LAYOUT: StringName = &"raid_layout"
const RAID_DOCTRINE_PICK: StringName = &"raid_doctrine_pick"

## The two campaign-lifetime streams (saved).
const PERSISTENT_NAMES: Array[StringName] = [CAMPAIGN, OPERATIVES]
## All eleven names, in rng.json order.
const ALL_NAMES: Array[StringName] = [CAMPAIGN, OPERATIVES, STREET, FIGHT, FIGHT_SPIN,
	FIGHT_ESCALATION_ORDER, UNIQUE_ROLL, RAID_SOURCE, RAID_ROUND_STATE, RAID_LAYOUT, RAID_DOCTRINE_PICK]

var campaign_seed: int = 0
var _streams: Dictionary = {}


static func seeded(p_campaign_seed: int) -> ProtoStreams:
	var s := ProtoStreams.new()
	s.reseed(p_campaign_seed)
	return s


## (Re)creates the two persistent streams from the campaign seed as rng.json states.
func reseed(p_campaign_seed: int) -> void:
	campaign_seed = ProtoNum.to_int32(p_campaign_seed)
	_streams.clear()
	_streams[CAMPAIGN] = ProtoRng.from_state(ProtoRng.campaign_seed(campaign_seed))
	_streams[OPERATIVES] = ProtoRng.from_state(ProtoRng.operatives_seed(campaign_seed))


func is_seeded() -> bool:
	return not _streams.is_empty()


## The live persistent stream `stream_name` (CAMPAIGN or OPERATIVES); draws advance it. Null otherwise.
func get_stream(stream_name: StringName) -> ProtoRng:
	return _streams.get(stream_name, null)


## An independent copy of one persistent stream for a forecast; the real one is not advanced.
func forecast_copy(stream_name: StringName) -> ProtoRng:
	var r: ProtoRng = get_stream(stream_name)
	return r.copy() if r != null else null


## A fresh on-demand stream. `params` per stream: STREET [seed, st]; FIGHT [fight_seed];
## FIGHT_SPIN [fight_seed, t]; FIGHT_ESCALATION_ORDER [fight_seed]; UNIQUE_ROLL [idx] (campaign seed
## from this object); RAID_SOURCE [thr, raids_so_far]; RAID_ROUND_STATE [raid_seed];
## RAID_LAYOUT [spec_seed, att]; RAID_DOCTRINE_PICK [raid_seed]. Null for an unknown name.
func make_stream(stream_name: StringName, params: Array) -> ProtoRng:
	var st: int
	match stream_name:
		STREET:
			st = ProtoRng.street_seed(params[0], params[1])
		FIGHT:
			st = ProtoRng.fight_seed(params[0])
		FIGHT_SPIN:
			st = ProtoRng.fight_spin_seed(params[0], params[1])
		FIGHT_ESCALATION_ORDER:
			st = ProtoRng.fight_escalation_order_seed(params[0])
		UNIQUE_ROLL:
			st = ProtoRng.unique_roll_seed(campaign_seed, params[0])
		RAID_SOURCE:
			st = ProtoRng.raid_source_seed(campaign_seed, params[0], params[1])
		RAID_ROUND_STATE:
			st = ProtoRng.raid_round_state_seed(params[0])
		RAID_LAYOUT:
			st = ProtoRng.raid_layout_seed(params[0], params[1])
		RAID_DOCTRINE_PICK:
			st = ProtoRng.raid_doctrine_pick_seed(params[0])
		_:
			return null
	return ProtoRng.from_state(st)


## Save form: plain ints (int32 fits JSON).
func to_dict() -> Dictionary:
	var out: Dictionary = {"campaign_seed": campaign_seed}
	for n in PERSISTENT_NAMES:
		if _streams.has(n):
			out[String(n)] = (_streams[n] as ProtoRng).state
	return out


static func from_dict(data: Dictionary) -> ProtoStreams:
	var s := ProtoStreams.new()
	s.campaign_seed = ProtoNum.to_int32(int(data.get("campaign_seed", 0)))
	for n in PERSISTENT_NAMES:
		if data.has(String(n)):
			s._streams[n] = ProtoRng.from_state(int(data[String(n)]))
	return s
