extends GutTest
## PERF4 (tier fast): the fourth optimization pass's rules. The corporation colors are prepared once per city (a caller that
## clears them gets them again); the game's screens are found by path, not preloaded; a street hiding buildings drops their
## neon quads the same on a worker as in place; the pictograms' warm-up fills the cache the drawing reads; a fight's hook rows
## keep their order.

const CITY_CONFIG := preload("res://content/config/city_config.tres")


func _hqs(cfg: CityConfig) -> Dictionary:
	var out := {}
	var i := 0
	for c: StringName in cfg.corp_order:
		out[c] = Rect2i(10 + 40 * i, 10, 4, 4)
		i += 1
	return out


func _prisms(n: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in n:
		out.append({"key": 100 + k, "cell": Rect2i(k % 30 * 5, k / 30 * 5, 2, 2)})
	return out


func test_corp_colors_prepare_once_per_city() -> void:
	var cfg: CityConfig = CITY_CONFIG
	var hqs := _hqs(cfg)
	var prisms := _prisms(300)
	var n1 := CityCorpColor.prepare(cfg, hqs, prisms, 7)
	var first := CityCorpColor.kinds.duplicate()
	assert_eq(CityCorpColor.prepare(cfg, hqs, prisms, 7), n1, "the same city: the kept count")
	assert_eq(CityCorpColor.kinds, first, "and the kept colors")
	CityCorpColor.kinds.clear()
	assert_eq(CityCorpColor.prepare(cfg, hqs, prisms, 7), n1, "cleared by a caller: prepared again")
	assert_eq(CityCorpColor.kinds, first, "to the same colors")
	CityCorpColor.prepare(cfg, hqs, prisms, 8)
	var other := CityCorpColor.kinds.duplicate()
	CityCorpColor._prepared = []
	CityCorpColor.prepare(cfg, hqs, prisms, 8)
	assert_eq(CityCorpColor.kinds, other, "another seed: its own colors, as prepared fresh")


func test_screens_are_found_by_path() -> void:
	for screen: String in BGame.VIEW_PATHS:
		var sc: Script = BGame.view_of(screen)
		assert_not_null(sc, "screen %s loads" % screen)
		assert_eq(sc.resource_path, BGame.VIEW_PATHS[screen])
		assert_true(BGame._is_view(sc, screen))
	assert_eq(BGame.view_of("no_such_screen"), BGame.PENDING_VIEW, "a screen with none: the pending page")
	assert_false(BGame._is_view(BGame.TITLE_VIEW, BCampaignState.SCREEN_MAP))
	assert_false(BGame._is_view(null, BCampaignState.SCREEN_MAP))
	assert_true(BGame._res(BGame.END_PATH) is PackedScene, "%s loads" % BGame.END_PATH)
	assert_true(BGame._res(BGame.HQ_PATH) is GDScript and (BGame._res(BGame.HQ_PATH) as GDScript).can_instantiate(), "%s loads" % BGame.HQ_PATH)


func test_hidden_buildings_drop_their_neon_the_same_off_thread() -> void:
	var quads: Array[Dictionary] = []
	for i in 6:
		quads.append({"own": i % 3, "mode": 0})
	quads.append({"mode": 0})  # the street's own: kept
	var idx := PackedInt32Array([40, 41, 42])
	var out := CityView3D._drop_hidden(quads, idx, "own", PackedInt32Array(), {41: true}, {})
	assert_eq(out.size(), 5, "building 41's two quads go")
	for q: Dictionary in out:
		assert_ne(int(q.get("own", -1)), 1)
	assert_eq(CityView3D._drop_hidden(quads, idx, "own", PackedInt32Array(), {}, {}).size(), quads.size(), "none hidden: all")
	var by_owner := CityView3D._drop_hidden(quads, idx, "", PackedInt32Array([0, 1, 2, 0, 1, 2, -1]), {}, {42: true})
	assert_eq(by_owner.size(), 5, "owners list: building 42's two quads go")


func test_pictogram_warm_up_fills_the_cache() -> void:
	var look := load(CardIconLook.PATH) as CardIconLook
	CardIcons.prefetch(look)
	var steps := 0
	while CardIcons.warm_step(CardIcons.WARM_PER_FRAME) and steps < 1000:
		steps += 1
	CardIcons.finish_prefetch()
	var any := false
	for proto: String in ["BREACH", "SWEEP", "VIRUS", "ACIDCHARGE"]:
		var t := CardIcons.texture(look, proto)
		if t != null:
			any = true
			assert_same(CardIcons.texture(look, proto), t, "one texture per icon")
	assert_true(any, "the shipped look draws some of these cards")


func test_hook_rows_keep_their_order() -> void:
	assert_eq(TakeoverHooks._sorted(["b"]), ["b"])
	assert_eq(TakeoverHooks._sorted([]), [])
	assert_eq(TakeoverHooks._sorted(["c", "a", "b"]), ["a", "b", "c"])


## PERF4: a block merges while the city still arrives only once none of its chunks is pending.
func test_block_waits_for_its_own_chunks_only() -> void:
	var v := CityView3D.new()
	v.merge_chunks = 2
	var waiting := {Vector2i(3, 1): true}
	assert_true(v._block_waiting(Vector3i(0, 1, 0), waiting), "chunk (3, 1) sits in level-0 block (column 1, row 0)")
	assert_false(v._block_waiting(Vector3i(0, 0, 0), waiting), "block (0, 0) holds chunks x 0-1, y 0-1")
	assert_true(v._block_waiting(Vector3i(1, 0, 0), waiting), "the level-1 block covers chunks 0-3 a side")
	v.free()
