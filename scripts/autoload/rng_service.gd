extends Node
## RngService autoload: the campaign's named, seeded RNG streams (TECH_SPEC §4), a thin
## wrapper over the pure RngStreams core class. Core code receives the stream it needs
## as a parameter and never calls global randi()/randf().

const STREAM_NAMES: Array[StringName] = RngStreams.STREAM_NAMES

var _streams: RngStreams = RngStreams.new()

var campaign_seed: int:
	get:
		return _streams.root_seed


static func derive_seed(p_campaign_seed: int, stream_name: StringName) -> int:
	return RngStreams.derive_seed(p_campaign_seed, stream_name)


static func make_stream(p_campaign_seed: int, stream_name: StringName) -> RandomNumberGenerator:
	return RngStreams.make_stream(p_campaign_seed, stream_name)


## (Re)creates every named stream from `p_campaign_seed`.
func seed_campaign(p_campaign_seed: int) -> void:
	_streams.reseed(p_campaign_seed)


func is_seeded() -> bool:
	return _streams.is_seeded()


## The live stream `stream_name`; draws advance it in place.
func get_stream(stream_name: StringName) -> RandomNumberGenerator:
	return _streams.get_stream(stream_name)


func get_stream_state(stream_name: StringName) -> int:
	return _streams.get_stream_state(stream_name)


func set_stream_state(stream_name: StringName, state: int) -> void:
	_streams.set_stream_state(stream_name, state)


## Save representation; 64-bit values travel as decimal strings.
func to_dict() -> Dictionary:
	var d := _streams.to_dict()
	d["campaign_seed"] = d["root_seed"]
	return d


func from_dict(data: Dictionary) -> void:
	_streams = RngStreams.from_dict(data)


# --- Campaign B (ProtoRng, rng.json; the v2 streams above stay until S10) -----------------------

var _proto: ProtoStreams = ProtoStreams.new()


## (Re)creates the Campaign B persistent streams (campaign, operatives) from the campaign seed.
func seed_proto(p_campaign_seed: int) -> void:
	_proto.reseed(p_campaign_seed)


## The live Campaign B stream `stream_name` (ProtoStreams.CAMPAIGN or OPERATIVES).
func proto_stream(stream_name: StringName) -> ProtoRng:
	return _proto.get_stream(stream_name)


## A copy for a forecast; drawing on it never advances the real stream.
func proto_forecast_copy(stream_name: StringName) -> ProtoRng:
	return _proto.forecast_copy(stream_name)


## A fresh on-demand stream (fight, raid, street ...); see ProtoStreams.make_stream for params.
func make_proto_stream(stream_name: StringName, params: Array) -> ProtoRng:
	return _proto.make_stream(stream_name, params)


func proto_to_dict() -> Dictionary:
	return _proto.to_dict()


func proto_from_dict(data: Dictionary) -> void:
	_proto = ProtoStreams.from_dict(data)
