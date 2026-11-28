extends "res://tools/art_pipeline/fx_lab/fx_lab.gd"
## FX2-C lab (ART-FX2): the batch C families' three options on the real fight (the FX1 lab's seeded campaign, its first
## fight's BFightView): glass_shatter on a corp wedge (holo) and on ours (paper), impact_punch as a corp attack on ours,
## holo_glitch as the corp taking ours, wheel_ratchet as the END TURN spin. Each option is played straight on the frozen
## board through its family (nothing lands; today's SEND IT playback does not run), filmed on a fixed clock into
## <out>/<family>/<V>_<event>/f_NNNN.jpg. fx2c_capture.py runs it and builds the sheets.
## Windowed only, `--fixed-fps 30`:
##   python tools/run_windowed.py --log <log> --timeout 600 -- --resolution 1280x720 --fixed-fps 30 \
##       res://tools/art_pipeline/fx_lab/families/fx2c_lab.tscn -- --out=<dir> [--family=glass_shatter] [--seed=7]
## Dev tooling: no player text.

## The films: family -> [event, beat kind, source side, target side] (sides: "corp", "ours", "" none).
const FILMS := {
	"glass_shatter": [["shatter", "shatter", "", "corp"], ["shatter_ours", "shatter", "", "ours"]],
	"impact_punch": [["attack", "attack", "corp", "ours"]],
	"holo_glitch": [["take_corp", "take_corp", "", "ours"]],
	"wheel_ratchet": [["spin", "spin", "", ""]],
}
## The END TURN spin filmed (slots).
const SPIN_SLOTS := 3
## Frames between films.
const GAP := 12

var family: String = ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--family="):
			family = a.substr(9)
	mode = "fx2c"
	super._ready()


func _family_script(f: String) -> Script:
	return load("res://scripts/ui/kit/fx/families/%s.gd" % f) as Script


## The context of film `film` ([event, kind, src side, tgt side]) on the fight view, at its budget.
func _ctx(f: String, film: Array, ours: int, corp: int, budget: float) -> Dictionary:
	var v: Control = game.view
	var k: Dictionary = (v.get_script() as Script).get_script_constant_map()
	var side := {"ours": ours, "corp": corp, "": -1}
	var src: int = side[film[2]]
	var tgt: int = side[film[3]]
	var b: Dictionary = {"kind": film[1], "src": src, "tgt": tgt, "k": -1}
	var ctx: Dictionary = FxFightCtx.of_beat(v, b, budget) if tgt >= 0 else {"seed": hash(["spin", SPIN_SLOTS]),
		"budget": budget, "shake": v}
	var look: DefaceLook = DefaceLook.shared()
	match f:
		"holo_glitch":
			ctx["from"] = k["CENTER"]  # the corp reaches in from the hub
			ctx["holo"] = true
			ctx["poly_color"] = look.enamel_corp
			ctx["was_color"] = look.vinyl_ours
			ctx["under_color"] = look.enamel_corp  # the lab board does not land: paint the new owner under it
		"wheel_ratchet":
			ctx["center"] = k["CENTER"]
			ctx["r_in"] = k["R_IN"]
			ctx["r_out"] = k["R_OUT"]
			ctx["slot_deg"] = k["SLOT_DEG"]
			ctx["amt"] = SPIN_SLOTS
			ctx["turn"] = Callable(v, "set_spin_off")
	return ctx


func _play(f: String, ctx: Dictionary, variant: StringName) -> void:
	_family_script(f).call("play", ctx, game.view, false, variant)


func _run() -> void:
	game.new_campaign(campaign_seed)
	for i in LOAD_FRAMES:
		if game.gs != null:
			break
		await get_tree().process_frame
	await _frames(10)
	var gs: BCampaignSession = game.gs
	for step in 400:
		if gs.c.screen == BCampaignState.SCREEN_MAP:
			break
		var m0: String = Driver.next_move(gs)
		if m0 == "" or not bool(gs.move(m0)["ok"]):
			break
	game.refresh()
	await _frames(MAP_SETTLE)
	var pick: Dictionary = _first_launchable(gs)
	if pick.is_empty():
		print("FX_LAB no launchable site")
		get_tree().quit(1)
		return
	game.apply_intent("site:%s@%d" % [pick["site"], pick["op"]])
	await _settle()
	game.apply_intent(Driver.next_move(gs))
	await _settle()
	await _frames(30)
	if gs.c.screen != BCampaignState.SCREEN_FIGHT:
		print("FX_LAB no fight")
		get_tree().quit(1)
		return
	var fs: TakeoverSession = game.view.get("fs")
	var ours: int = -1
	var corp: int = -1
	for i in fs.s.segs.size():
		if fs.s.segs[i].is_ours() and ours < 0:
			ours = i
		elif not fs.s.segs[i].is_ours() and corp < 0:
			corp = i
	var secs: Dictionary = BFightPlay.secs_now()
	for f in FILMS:
		if family != "" and f != family:
			continue
		mode = f
		var variants: Array = _family_script(f).get_script_constant_map()["VARIANTS"]
		for film in FILMS[f]:
			for variant in variants:
				var budget: float = float(secs[film[1]])
				var ctx: Dictionary = _ctx(f, film, ours, corp, budget)
				var p: Dictionary = _family_script(f).call("plan", ctx, variant)
				var n_s: float = float(p.get("end", budget))
				print("FX_LAB plan %s %s %s total=%.3f end=%.3f" % [f, variant, film[0], p.get("total", 0.0), n_s])
				await _film("%s_%s" % [variant, film[0]], n_s, _play.bind(f, ctx, variant))
				game.view.call("set_spin_off", 0.0)
				await _frames(GAP)
	print("FX_LAB done")
	await _frames(5)
	get_tree().quit()
