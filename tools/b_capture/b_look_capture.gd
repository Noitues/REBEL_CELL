extends Node
## Art captures of the Campaign B HQ integrity art and the D1 end memo (art/hq-end-look): each damage stage of the HQ
## place (the art at 3x and at its own 160 x 72, on a 20-point HQ), the HQ workshop with a damaged HQ, the end memo won
## (the golden seed 2 campaign replayed) and lost (the same campaign, the HQ overrun), and a lost memo mid-arrival.
## Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_look_capture.tscn -- --out=<dir>`.

const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const SETTLE := 150
const HQ_MAX := 20
const BIG := 3.0
## Frames to run after the last shot so the freed scenes are gone before the quit.
const QUIT_FRAMES := 5

var out_dir: String = "user://b_look_capture"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String, settle: int = SETTLE) -> void:
	await _frames(settle)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("b_look_capture: ", name)


func _clear() -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()


func _stage_hp(stage: int) -> int:
	var L := BHqDamageLook.shared()
	for hp in range(HQ_MAX, -1, -1):
		if L.stage_of(hp, HQ_MAX) == stage:
			return hp
	return 0


func _run() -> void:
	var L := BHqDamageLook.shared()
	var view: Vector2 = get_viewport().get_visible_rect().size
	for st in L.stage_count() + 1:
		_clear()
		var bg := ColorRect.new()
		bg.color = Palette.NIGHT_SKY
		bg.size = view
		add_child(bg)
		var hp: int = _stage_hp(st)
		var big := BHqIntegrityArt.new()
		big.size = Vector2(160, 72) * BIG
		big.position = Vector2(40, 40)
		add_child(big)
		big.set_integrity(hp, HQ_MAX)
		var small := BHqIntegrityArt.new()
		small.size = Vector2(160, 72)
		small.position = Vector2(40, 80 + 72 * BIG)
		add_child(small)
		small.set_integrity(hp, HQ_MAX)
		var cap := Label.new()
		cap.text = "stage %d  (HQ integrity %d / %d)" % [st, hp, HQ_MAX]
		cap.position = Vector2(240, 100 + 72 * BIG)
		add_child(cap)
		await _shot("hq_stage_%d" % st)
	_clear()
	var g := BCampaignSession.new_campaign(5)
	g.c.hq_hp = _stage_hp(3)
	var hq := (load("res://scenes/b/b_hq.tscn") as PackedScene).instantiate() as BHqScreen
	add_child(hq)
	hq.setup(g)
	await _shot("hq_workshop_stage3")
	_clear()
	var rp: Dictionary = Golden.replay("01_seed2_won.json")
	var gs: BCampaignSession = rp["session"]
	var end := (load("res://scenes/b/b_end.tscn") as PackedScene).instantiate() as BEndScreen
	add_child(end)
	end.setup(gs)
	await _shot("end_won")
	gs.c.result = "lost"
	gs.c.end_kind = "hq"
	gs.c.hq_hp = 0
	end.setup(gs)
	await _shot("end_lost_mid_arrival", 6)
	await _shot("end_lost")
	print("b_look_capture: done")
	# Free what the pack holds before the quit (the segfault on exit): the scenes and the session first, then a few frames.
	_clear()
	end = null
	hq = null
	gs = null
	g = null
	rp.clear()
	await _frames(QUIT_FRAMES)
	get_tree().quit(0)
