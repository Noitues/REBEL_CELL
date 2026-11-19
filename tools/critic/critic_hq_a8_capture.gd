extends "res://tools/critic/critic_hq_capture.gd"
## Critic loop (art), HQ port A8 (critic alts/hq_cyber alt_A8): the HQ screen (BHqScreen) through BGame (its HUD bar on
## top) on the seeded city campaign at the map after its first netrun, set to the A8 frame's state on the shown session
## (a capture tool, never game code): HQ damaged to A8_HP, A8_CREDITS, the first A8_MAXED workshop devices starred, a
## weapon order waiting. Shots: hq_a8 (that state), hq_a8_hover (B9a2: the pointer over WEAPON ORDER, a motion event
## pushed into the viewport, never the OS cursor), hq_a8_focus (the keyboard's focus on a CITY SERVICES row),
## hq_a8_rich (credits for every buy, no order). Windowed only:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/critic/critic_hires.tscn -- \
##       --tool=res://tools/critic/critic_hq_a8_capture.tscn --out=<dir> [--seed=7]

const A8_HP := 8
const A8_CREDITS := 18
const A8_HEAT := 9
const A8_MAXED := 2
const A8_RICH := 80


func _run() -> void:
	if not await _to_map_after_netrun():
		get_tree().quit(1)
		return
	var gs: BCampaignSession = game.gs
	var c: BCampaignState = gs.c
	c.hq_hp = mini(A8_HP, c.hq_max)
	c.credits = A8_CREDITS
	c.heat = A8_HEAT
	var dev: Dictionary = c.up["dev"]
	for i in mini(A8_MAXED, gs.cr.workshop_devices.size()):
		dev[String(gs.cr.workshop_devices[i])] = true
	var keys: Array = []
	for k in gs.RK.weapons:
		if gs.orderable(String(k)):
			keys.append(String(k))
	IdSort.sort_ids(keys)
	if not keys.is_empty():
		c.up["order"] = {"k": String(keys[mini(6, keys.size() - 1)]), "st": 1}
	game.refresh()
	game.open_hq()
	await _shot("hq_a8")
	var order: Control = get_tree().root.find_child("Panel_ORDER", true, false) as Control
	if order != null:
		_point_at(order.get_global_rect().get_center())
		await _shot("hq_a8_hover")
		_point_at(Vector2(-10.0, -10.0))
	var row: Control = get_tree().root.find_child("Service_heat", true, false) as Control
	if row != null:
		row.grab_focus()
		await _shot("hq_a8_focus")
		row.release_focus()
	c.up["order"] = {}
	c.credits = A8_RICH
	game.refresh()
	game.open_hq()
	await _shot("hq_a8_rich")
	print("critic_hq_capture: done")
	get_tree().quit(0)


## A pointer motion to `at` (the viewport's coordinates), pushed into the viewport (the OS cursor never moves).
func _point_at(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	get_viewport().push_input(e, true)
