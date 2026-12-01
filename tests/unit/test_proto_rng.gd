extends GutTest
## ProtoRng / ProtoNum / ProtoStreams parity with the prototype (S2, PORT_SPEC 5.1 / 5.3).
## rng.json: the page's own 20 samples per stream; parity.json: tables made by
## tools/proto_web/export/rng_parity_table.js (shuffle, pick, rounding, mod, imul, seed derivations).

const RNG_JSON := "res://tools/proto_web/export/data/rng.json"
const PARITY_JSON := "res://tests/fixtures/proto_rng/parity.json"
const RngServiceScript := preload("res://scripts/autoload/rng_service.gd")

var _rng_doc: Dictionary
var _par: Dictionary


func before_all() -> void:
	_rng_doc = _load(RNG_JSON)
	_par = _load(PARITY_JSON)


func _load(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	assert_not_null(f, path)
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	assert_true(parsed is Dictionary, path)
	return parsed


func _dbl(bits: Array) -> float:
	var b := PackedByteArray()
	b.resize(8)
	b.encode_u32(0, int(bits[1]))
	b.encode_u32(4, int(bits[0]))
	return b.decode_double(0)


func _i(v: Variant) -> int:
	return int(v)


# ---- rng.json: 20 samples per stream, state_after, seed derivations -----------------------------

func _stream_row(name_prefix: String) -> Dictionary:
	for s in _rng_doc["streams"]:
		if String(s["name"]).begins_with(name_prefix):
			return s
	return {}


func test_every_stream_matches_its_20_samples_bit_for_bit() -> void:
	var streams: Array = _rng_doc["streams"]
	assert_eq(streams.size(), 13, "11 + the cell crack and cell offer streams (V53 export, e5899b1da)")
	for s in streams:
		var smp: Dictionary = s["samples_seed_1"]
		var r := ProtoRng.from_state(_i(smp["initial_state"]))
		assert_eq(r.state, _i(s["init"]), "%s init" % s["name"])
		var values: Array = smp["values"]
		assert_eq(values.size(), 20)
		for k in values.size():
			var u: int = r.next_u32()
			assert_eq(u, roundi(float(values[k]) * 4294967296.0), "%s sample %d" % [s["name"], k])
		assert_eq(r.state, _i(smp["state_after"]), "%s state_after" % s["name"])


func test_next_float_is_u32_over_2_pow_32() -> void:
	var a := ProtoRng.from_state(60616)
	var b := ProtoRng.from_state(60616)
	for k in 50:
		assert_eq(a.next_float(), float(b.next_u32()) / 4294967296.0)


func test_seed_derivations_give_the_documented_initial_states_for_seed_1() -> void:
	var raid_seed: int = ProtoRng.raid_seed_of(1, 1, 1)
	var fseed: int = ProtoRng.fight_seed_of(1, 1, 0, 11, 0)
	assert_eq(fseed, 1167858)
	var expect := {
		"campaign": ProtoRng.campaign_seed(1),
		"operatives": ProtoRng.operatives_seed(1),
		"street": ProtoRng.street_seed(1, 1),
		"fight": ProtoRng.fight_seed(fseed),
		"fight spin": ProtoRng.fight_spin_seed(fseed, 1),
		"fight escalation": ProtoRng.fight_escalation_order_seed(fseed),
		"unique": ProtoRng.unique_roll_seed(1, 0),
		"raid source": ProtoRng.raid_source_seed(1, 0, 0),
		"raid round": ProtoRng.raid_round_state_seed(raid_seed),
		"raid layout": ProtoRng.raid_layout_seed(1, 0),
		"raid doctrine": ProtoRng.raid_doctrine_pick_seed(raid_seed),
	}
	for prefix in expect:
		assert_eq(expect[prefix], _i(_stream_row(prefix)["init"]), prefix)


func test_seed_tables_incl_double_product_trap() -> void:
	var sd: Dictionary = _par["seeds"]
	for r in sd["campaign"]:
		assert_eq(ProtoRng.campaign_seed(_i(r["seed"])), _i(r["state"]), "campaign %s" % r["seed"])
	for r in sd["operatives"]:
		assert_eq(ProtoRng.operatives_seed(_i(r["seed"])), _i(r["state"]), "operatives %s" % r["seed"])
	for r in sd["street"]:
		assert_eq(ProtoRng.street_seed(_i(r["seed"]), _i(r["st"])), _i(r["state"]))
	var lost_bits := 0
	for r in sd["fight"]:
		var fs: int = _i(r["fight_seed"])
		assert_eq(ProtoRng.fight_seed(fs), _i(r["state"]), "fight %d" % fs)
		# 64-bit integer math would differ once the product passes 2^53
		if ProtoNum.to_int32(fs * 2654435761) != _i(r["state"]):
			lost_bits += 1
	assert_gt(lost_bits, 0, "the table must contain seeds where the double rounding matters")
	for r in sd["fight_spin"]:
		assert_eq(ProtoRng.fight_spin_seed(_i(r["seed"]), _i(r["t"])), _i(r["state"]))
	for r in sd["fight_escalation_order"]:
		assert_eq(ProtoRng.fight_escalation_order_seed(_i(r["seed"])), _i(r["state"]))
	for r in sd["unique_roll"]:
		assert_eq(ProtoRng.unique_roll_seed(_i(r["seed"]), _i(r["idx"])), _i(r["state"]))
	for r in sd["raid_source"]:
		assert_eq(ProtoRng.raid_source_seed(_i(r["seed"]), _i(r["thr"]), _i(r["raids"])), _i(r["state"]))
	for r in sd["raid_round_state"]:
		assert_eq(ProtoRng.raid_round_state_seed(_i(r["raid_seed"])), _i(r["state"]))
	for r in sd["raid_layout"]:
		assert_eq(ProtoRng.raid_layout_seed(_i(r["spec_seed"]), _i(r["att"])), _i(r["state"]))
	for r in sd["raid_doctrine_pick"]:
		assert_eq(ProtoRng.raid_doctrine_pick_seed(_i(r["raid_seed"])), _i(r["state"]))
	for r in sd["fight_seed_of"]:
		assert_eq(ProtoRng.fight_seed_of(_i(r["c_seed"]), _i(r["st"]), _i(r["d_seed"]), _i(r["node_id"]), _i(r["street_no"])), _i(r["state"]))
	for r in sd["raid_seed_of"]:
		assert_eq(ProtoRng.raid_seed_of(_i(r["c_seed"]), _i(r["rctx_seed"]), _i(r["rctx_st"])), _i(r["state"]))


func test_raw_draws_shuffle_and_pick_match_js_tables() -> void:
	for r in _par["raw"]:
		var g := ProtoRng.from_state(_i(r["state"]))
		for k in 8:
			assert_eq(g.next_u32(), _i(r["u32"][k]), "raw %s #%d" % [r["state"], k])
		assert_eq(g.state, _i(r["state_after"]))
	for r in _par["shuffle"]:
		var a: Array = range(_i(r["n"]))
		var g := ProtoRng.from_state(_i(r["state"]))
		var res: Array = g.shuffle(a)
		var want: Array = []
		for v in r["result"]:
			want.append(_i(v))
		assert_eq(res, want, "shuffle state %s n %s" % [r["state"], r["n"]])
		assert_eq(g.state, _i(r["state_after"]))
	for r in _par["pick"]:
		var arr: Array = []
		for k in _i(r["n"]):
			arr.append(k * 10)
		var g := ProtoRng.from_state(_i(r["state"]))
		for k in 6:
			assert_eq(g.pick(arr), _i(r["result"][k]), "pick state %s n %s #%d" % [r["state"], r["n"], k])
		assert_eq(g.state, _i(r["state_after"]))


# ---- copy / forecast, save, replay --------------------------------------------------------------

func test_copy_draws_leave_the_original_untouched() -> void:
	var real := ProtoRng.from_state(777)
	real.next_u32()
	var before: int = real.state
	var c: ProtoRng = real.copy()
	for k in 200:
		c.next_float()
	c.shuffle(range(10))
	assert_eq(real.state, before)
	assert_ne(c.state, before)
	var a := real.copy()
	assert_eq(a.next_u32(), real.next_u32(), "a copy continues exactly as the original would")


func test_forecast_copy_of_a_service_stream_never_advances_it() -> void:
	var service: Node = autofree(RngServiceScript.new())
	service.seed_proto(20260924)
	var live: ProtoRng = service.proto_stream(ProtoStreams.CAMPAIGN)
	var before: int = live.state
	var f: ProtoRng = service.proto_forecast_copy(ProtoStreams.CAMPAIGN)
	for k in 100:
		f.next_u32()
	assert_eq(live.state, before)
	assert_eq(service.proto_stream(ProtoStreams.OPERATIVES).state, ProtoRng.operatives_seed(20260924))


func test_service_streams_replay_and_round_trip_through_save() -> void:
	var a: Node = autofree(RngServiceScript.new())
	var b: Node = autofree(RngServiceScript.new())
	a.seed_proto(4242)
	b.seed_proto(4242)
	for k in 30:
		assert_eq(a.proto_stream(ProtoStreams.CAMPAIGN).next_u32(), b.proto_stream(ProtoStreams.CAMPAIGN).next_u32())
	a.proto_stream(ProtoStreams.OPERATIVES).next_u32()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(a.proto_to_dict()))
	var c: Node = autofree(RngServiceScript.new())
	c.proto_from_dict(saved)
	for n in ProtoStreams.PERSISTENT_NAMES:
		assert_eq(c.proto_stream(n).state, a.proto_stream(n).state, String(n))
		assert_eq(c.proto_stream(n).next_u32(), a.proto_stream(n).next_u32())


func test_on_demand_streams_use_the_documented_seeds() -> void:
	var ps := ProtoStreams.seeded(1)
	assert_eq(ps.make_stream(ProtoStreams.FIGHT, [1167858]).state, ProtoRng.fight_seed(1167858))
	assert_eq(ps.make_stream(ProtoStreams.UNIQUE_ROLL, [0]).state, ProtoRng.unique_roll_seed(1, 0))
	assert_eq(ps.make_stream(ProtoStreams.RAID_SOURCE, [0, 0]).state, ProtoRng.raid_source_seed(1, 0, 0))
	assert_eq(ps.make_stream(ProtoStreams.RAID_LAYOUT, [0, 0]).state, ProtoRng.raid_layout_seed(0, 0), "a zero spec seed counts as 1")
	assert_eq(ProtoRng.raid_layout_seed(0, 5), ProtoRng.raid_layout_seed(1, 5))
	assert_eq(ps.make_stream(ProtoStreams.RAID_DOCTRINE_PICK, [99]).state, 99 ^ 0x3C6EF372, "the doctrine state is the XOR, not multiplied")
	assert_null(ps.make_stream(&"nope", []))
	assert_eq(ProtoStreams.ALL_NAMES.size(), 11)


# ---- ProtoNum -----------------------------------------------------------------------------------

func test_rounding_floor_and_trunc_tables() -> void:
	for r in _par["round"]:
		var x: float = _dbl(r["bits"])
		assert_eq(ProtoNum.js_round(x), _i(r["round"]), "round %s" % x)
		assert_eq(ProtoNum.js_floor(x), _i(r["floor"]), "floor %s" % x)
		assert_eq(ProtoNum.trunc32(x), _i(r["trunc"]), "trunc %s" % x)
	assert_eq(ProtoNum.js_round(-2.5), -2, "halves go toward +infinity, GDScript round() gives -3")
	assert_eq(ProtoNum.js_round(2.5), 3)
	assert_eq(ProtoNum.js_round(-0.5), 0)
	assert_eq(ProtoNum.js_floor(-0.1), -1)


func test_int32_uint32_tables() -> void:
	for r in _par["toint"]:
		var x: float = _dbl(r["bits"])
		assert_eq(ProtoNum.to_int32_f(x), _i(r["int32"]), "int32 %s" % x)
		assert_eq(ProtoNum.to_uint32(ProtoNum.to_int32_f(x)), _i(r["uint32"]), "uint32 %s" % x)
	assert_eq(ProtoNum.to_int32(0x80000000), -2147483648)
	assert_eq(ProtoNum.to_int32(-1), -1)
	assert_eq(ProtoNum.to_uint32(-1), 0xFFFFFFFF)
	assert_eq(ProtoNum.to_int32_f(NAN), 0)


func test_mod_tables() -> void:
	for r in _par["mod"]:
		assert_eq(ProtoNum.js_imod(_i(r["a"]), _i(r["b"])), _i(r["mod"]), "%s %% %s" % [r["a"], r["b"]])
	for r in _par["fmod"]:
		var got: float = ProtoNum.js_mod(_dbl(r["a_bits"]), _dbl(r["b_bits"]))
		assert_eq(got, _dbl(r["mod_bits"]))
	assert_eq(ProtoNum.js_imod(-7, 3), -1, "JS sign rule: the sign of the dividend")
	assert_eq(ProtoNum.js_imod(7, -3), 1)


func test_imul_table() -> void:
	for r in _par["imul"]:
		assert_eq(ProtoNum.imul(_i(r["a"]), _i(r["b"])), _i(r["imul"]), "imul %s %s" % [r["a"], r["b"]])


func test_sort_total_is_a_stable_total_order() -> void:
	var items: Array = [
		{"k": 2, "c": "b", "n": 1}, {"k": 1, "c": "z", "n": 9}, {"k": 2, "c": "a", "n": 5},
		{"k": 2, "c": "a", "n": 2}, {"k": 1, "c": "z", "n": 9, "dup": true}, {"k": 1, "c": "a", "n": 4},
	]
	var key := func(x: Dictionary) -> int: return x["k"]
	var cid := func(x: Dictionary) -> String: return x["c"]
	var nid := func(x: Dictionary) -> int: return x["n"]
	var got: Array = ProtoNum.sort_total(items, key, cid, nid)
	var order: Array = []
	for x in got:
		order.append("%d%s%d%s" % [x["k"], x["c"], x["n"], "d" if x.has("dup") else ""])
	assert_eq(order, ["1a4", "1z9", "1z9d", "2a2", "2a5", "2b1"], "exact ties keep input order")
	var rev: Array = items.duplicate()
	rev.reverse()
	var got2: Array = ProtoNum.sort_total(rev, key, cid, nid)
	assert_eq(got2[0]["n"], 4)
	assert_eq(items.size(), 6, "the input is not modified")
	var by_key: Array = ProtoNum.sort_total(items, key)
	assert_eq(by_key[0]["c"], "z", "with key only, ties keep input order")
