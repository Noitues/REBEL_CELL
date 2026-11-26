extends Node
## PNA1 capture pack: the ROSTER cover (`cover_roster`) and the ARCHIVE cover (`cover_archive`) big on a desk, the HQ's ARCHIVE door
## (`hq`), the ARCHIVE on its sticker, implant and operative pages (`archive_stickers`, `archive_implants`, `archive_ops`, a rule
## post-it laid on one), the ROSTER's crew page (`roster_crew`) and one operative's spread with the talent circuit (`roster_op`).
## Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_pna1_capture.tscn -- --out=<dir>`.

const SETTLE := 40
const QUIT_FRAMES := 5
const RICH := 60
const DESK := Color(0.16, 0.17, 0.19)
const COVER_SIZE := Vector2(360.0, 470.0)

var out_dir: String = "user://b_pna1_capture"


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
	print("b_pna1_capture: ", name)


func _clear() -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()


func _desk() -> Control:
	var c := ColorRect.new()
	c.color = DESK
	c.size = Vector2(1280, 720)
	add_child(c)
	return c


func _session() -> BCampaignSession:
	var g := BCampaignSession.new_campaign(5)
	g.move("op:" + g.cr.op_classes[0])
	g.move("op:" + g.cr.op_classes[1])
	g.move("start")
	g.c.credits = RICH
	var ids: Array = g.RK.talents.keys()
	IdSort.sort_ids(ids)
	for o in g.c.crew:
		for id in ids:
			var t: BTalentData = g.RK.talents[id]
			if t.class_id == o.cls and o.tal.size() < 1:
				o.tal.append(String(id))
		for id in ids:
			var t2: BTalentData = g.RK.talents[id]
			if t2.class_id == "" and o.tal.size() < 3:
				o.tal.append(String(id))
	var imps: Array = g.K.implants.keys()
	IdSort.sort_ids(imps)
	for k in imps.slice(0, 4):
		g.c.imps.append(String(k))
	return g


func _cover(title: String, style: int, lines: PackedStringArray) -> void:
	var desk: Control = _desk()
	var nb := ClosedNotebook.new(title, style)
	nb.fit(COVER_SIZE, 1.0)
	nb.rotation_degrees = 0.0
	nb.set_lines(lines)
	nb.position = Vector2(1280.0 - COVER_SIZE.x, 720.0 - COVER_SIZE.y) * 0.5
	desk.add_child(nb)


func _run() -> void:
	var g := _session()
	_cover(tr("ROSTER"), NotebookCoverArt.STYLE_ROSTER, PackedStringArray([tr("CELL . CREW LOG"), tr("OPERATIVES"), "%d / %d" % [g.c.crew.size(), g.K.lv("crewPlaces")]]))
	await _shot("cover_roster")
	_clear()
	_cover(tr("ARCHIVE"), NotebookCoverArt.STYLE_ARCHIVE, PackedStringArray([tr("CELL . FIELD ARCHIVE"), tr("STICKERS . IMPLANTS"), tr("OPERATIVES . TALENTS")]))
	await _shot("cover_archive")
	_clear()
	var small: Control = _desk()
	var mini := ClosedNotebook.new(tr("ROSTER"))
	mini.position = Vector2(100, 100)
	small.add_child(mini)
	await _shot("cover_small")
	_clear()
	var hq: Control = (load("res://scenes/b/b_hq.tscn") as PackedScene).instantiate()
	add_child(hq)
	hq.call("setup", g)
	await _shot("hq")
	_clear()
	var d := BDossierScreen.new()
	add_child(d)
	d.setup(g)
	d.show_kind(BDossierScreen.KIND_STICKERS)
	await _shot("archive_stickers")
	d.show_kind(BDossierScreen.KIND_IMPLANTS)
	await _shot("archive_implants")
	d.show_kind(BDossierScreen.KIND_OPERATIVES)
	d.pick(1)
	await _shot("archive_ops")
	d.show_kind(BDossierScreen.KIND_TALENTS)
	d.pick(2)
	await _shot("archive_talents")
	_clear()
	var desk: Control = _desk()
	var rb := BRosterBook.new().setup(g)
	desk.add_child(rb)
	rb.size = Vector2(1280, 720)
	await _shot("roster_crew")
	rb.open_op(g.c.crew[0].id)
	await _shot("roster_op")
	var circuit: Node = rb.find_child("Circuit", true, false)
	if circuit != null and circuit.get_child_count() > 0:
		circuit.get_child(0).emit_signal("mouse_entered")
	await _shot("roster_op_rule", 10)
	print("b_pna1_capture: done")
	_clear()
	await _frames(QUIT_FRAMES)
	get_tree().quit(0)
