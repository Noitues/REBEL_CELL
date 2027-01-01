extends Node
## The fight late in the game, as pictures: `-- --out=<dir>`: hands of 5 to 10, more energy than there are dots, what is said of a sticker that cannot go, and
## a barrier beside a needle with three tags.

const SCENE := "res://scenes/fw/fw_fight.tscn"
const WAIT := 50
const HAND: Array[String] = ["RANGE", "SPIKE", "BLACKOUT", "BREACH", "OVERCLOCK", "CASCADE", "AMP", "VIRUS", "DELAY", "FIRESTORM"]
const SIZES: Array[int] = [5, 6, 7, 8, 9, 10]

var _screen: FwFightScreen = null


func _ready() -> void:
	var dir := String(FwFightScreen.parse_args(OS.get_cmdline_user_args()).get("out", "user://"))
	DirAccess.make_dir_recursive_absolute(dir)
	_screen = (load(SCENE) as PackedScene).instantiate()
	_screen.bound = true
	add_child(_screen)
	await get_tree().process_frame
	var ctl := FwFightController.start("autoclave", 3, "virus", "block", PackedStringArray(), null, {"held": ["B3"], "bench": ["FIXER", "GUNNER", "HACKER"]})
	var s := ctl.state
	s.bz["ph"] = 2
	_screen.start(ctl)
	for n in SIZES:
		s.hand.assign(HAND.slice(0, n))
		s.energy = n
		ctl.changed.emit()
		await _still(dir, "hand_%02d" % n)
	s.hand.assign(HAND.slice(0, 8))
	_screen.view.hand_cards()[4].set_hovered(true)
	await _still(dir, "hand_08_pointed_at")
	ctl.pick(3)
	await _still(dir, "picked_for_the_wheel")
	s.powers["BREACH"] = 1
	ctl.pick(-1)
	ctl.pick(3)
	await _still(dir, "picked_in_play")
	ctl.pick(1)
	for i in s.wedges.size():
		if ctl.refusal(1, i) != "":
			_screen._on_wedge_clicked(s.pos(i, ctl.content.cfg))
			break
	await _still(dir, "refused")
	ctl.pick(-1)
	_screen._on_assist_picked("FIXER")
	await _still(dir, "assist")
	_screen._on_assist_picked("FIXER")
	for w in s.wedges:
		if s.pos(s.wedges.find(w), ctl.content.cfg) in [8, 9, 4]:
			w.o = "C"
			w.b = PackedStringArray(["AMP", "RANGE"])
	s.bz["ph"] = 3
	ctl.changed.emit()
	await _still(dir, "barrier")
	get_tree().quit()


func _still(dir: String, what: String) -> void:
	for i in WAIT:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(dir.path_join(what + ".png"))
