extends "res://tools/art_pipeline/fx_lab/fx_lab.gd"
## FX3-C lab (ART-FX3): every game event of the batch C families (glass_shatter, impact_punch, holo_glitch,
## wheel_ratchet), the final option, on the real fight (the FX1 lab's seeded campaign, its first fight's BFightView).
## Fight events play on its wheel (a wedge, the hub, the pawl); screen / HQ / raid events (corp plate, raid wipes, HQ
## open, loading out, HQ damage) play on a stand-in panel or the whole view over it. Each event is played straight on
## the frozen board through its family (nothing lands; today's SEND IT playback does not run), filmed on a fixed clock
## into <out>/<family>/<event>/f_NNNN.jpg. fx2c_capture.py runs it and builds the GIFs and the manifest.
## Windowed only, `--fixed-fps 30`:
##   python tools/run_windowed.py --log <log> --timeout 600 -- --resolution 1280x720 --fixed-fps 30 \
##       res://tools/art_pipeline/fx_lab/families/fx2c_lab.tscn -- --out=<dir> [--family=glass_shatter] [--seed=7]
## Dev tooling: no player text.

## The films: family -> [event, ctx shape, source side, target side] (sides: "corp", "ours", "" none). Shapes: wedge
## (the target wedge), sticker (a BLOCK tag on it), hub (the RAM / health hub), panel (a stand-in HQ / plate panel),
## tag (an intent tag beside the wedge), screen (the whole view), wheel (the pawl).
const FILMS := {
	"glass_shatter": [["shatter_plank", "wedge", "", "ours"], ["shatter_seal", "wedge", "", "corp"],
		["shatter_wall", "wedge", "", "corp"], ["block_break", "sticker", "corp", "ours"]],
	"impact_punch": [["attack", "wedge", "corp", "ours"], ["hit", "wedge", "", "ours"], ["health_change", "hub", "", ""],
		["hq_damage", "panel", "", ""]],
	"holo_glitch": [["take_corp", "wedge", "", "ours"], ["corp_special_flash", "wedge", "", "ours"],
		["corp_special_other", "wedge", "", "ours"], ["intent_reveal", "tag", "", "corp"], ["shield_wall", "wedge", "", "corp"],
		["corp_plate", "panel", "", ""], ["screen_enter_raid", "screen", "", ""], ["screen_leave_raid", "screen", "", ""],
		["hq_open", "panel", "", ""], ["loading_done", "screen", "", ""]],
	"wheel_ratchet": [["spin", "wheel", "", ""], ["spin2", "wheel", "", ""], ["nudge", "wheel", "", ""],
		["double_activation", "wedge", "", "ours"]],
}
## The wheel's turn per event (slots) and the pulses of a double activation.
const TURN := {"spin": 3, "spin2": 1, "nudge": 1, "double_activation": 0}
const PULSES := 2
## The stand-in panel (HQ panel, corp plate) and an intent tag (px, view-local).
const PANEL := Rect2(60, 120, 260, 120)
const TAG := Vector2(46, 20)
## Frames between films.
const GAP := 12

var family: String = ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--family="):
			family = a.substr(9)
	mode = "fx3c"
	super._ready()


func _family_script(f: String) -> Script:
	return load("res://scripts/ui/kit/fx/families/%s.gd" % f) as Script


static func _rect_poly(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## The context of film `film` ([event, shape, src side, tgt side]) of family `f` on the fight view, at `budget`.
func _ctx(f: String, film: Array, ours: int, corp: int, budget: float) -> Dictionary:
	var v: Control = game.view
	var k: Dictionary = (v.get_script() as Script).get_script_constant_map()
	var side := {"ours": ours, "corp": corp, "": -1}
	var src: int = side[film[2]]
	var tgt: int = side[film[3]]
	var ev: String = film[0]
	var look: DefaceLook = DefaceLook.shared()
	if ev == "attack":
		# FX5 (#1): the attacker a few wedges off, so the swing round the wheel shows (within a third of the wheel)
		var fs: TakeoverSession = v.get("fs")
		var n: int = fs.s.segs.size()
		var bd: int = 0
		for i in n:
			var dd: int = mini(absi(i - tgt), n - absi(i - tgt))
			if not fs.s.segs[i].is_ours() and dd <= n / 3 and dd > bd:
				bd = dd
				src = i
	var kind: String = "attack" if src >= 0 else ("shatter" if f == "glass_shatter" else "hit")
	var ctx: Dictionary = {"seed": hash(["fx3c", ev]), "budget": budget, "shake": v}
	if tgt >= 0:
		ctx = FxFightCtx.of_beat(v, {"kind": kind, "src": src, "tgt": tgt, "k": -1}, budget)
		ctx["seed"] = hash(["fx3c", ev])
	var center: Vector2 = k["CENTER"]
	match film[1]:
		"sticker":
			var at: Vector2 = ctx["at"]
			var sz: Vector2 = Vector2(64, 30)
			ctx["poly"] = _rect_poly(Rect2(at - sz * 0.5, sz))
			ctx["holo"] = false
		"hub":
			ctx["at"] = center
			ctx["from"] = center
		"panel":
			ctx["poly"] = _rect_poly(PANEL)
			ctx["at"] = PANEL.get_center()
			ctx["from"] = PANEL.position + Vector2(0.0, PANEL.size.y * 0.5)
		"tag":
			var at2: Vector2 = Vector2(ctx["at"]) + Vector2(0, -40)
			ctx["poly"] = _rect_poly(Rect2(at2 - TAG * 0.5, TAG))
			ctx["from"] = at2 - Vector2(TAG.x, 0)
		"screen":
			ctx["poly"] = _rect_poly(Rect2(Vector2.ZERO, v.size))
			ctx["from"] = Vector2(0, v.size.y * 0.5)
		"wheel":
			ctx["center"] = center
			ctx["r_out"] = k["R_OUT"]
			ctx["slot_deg"] = k["SLOT_DEG"]
	match f:
		"holo_glitch":
			ctx["poly_color"] = look.enamel_corp
			if not ctx.has("from") or film[1] == "wedge":
				ctx["from"] = center  # the corp reaches in from the hub
			if ev == "take_corp":
				# FX5-2 (#19): a corp take comes in from the rim toward the hub
				ctx["from"] = v.call("seg_point", tgt, float(k["R_OUT"]) + 40.0)
				ctx["was_color"] = look.vinyl_ours
				ctx["under_color"] = look.enamel_corp  # the lab board does not land: paint the new owner under it
			if ev in ["screen_enter_raid", "loading_done"]:
				ctx["reveal"] = true
				ctx["was_color"] = Palette.NIGHT_SKY if ev == "screen_enter_raid" else Palette.TERMINAL_BG
		"wheel_ratchet":
			ctx["amt"] = TURN[ev]
			ctx["pulses"] = PULSES
			if ev == "double_activation":
				ctx["label"] = "x2"  # FX5 (#98): our wedge fires twice, x2 on the second (lab label)
				ctx["poly_color"] = look.vinyl_ours
			if TURN[ev] != 0:
				ctx["turn"] = Callable(v, "set_spin_off")
	return ctx


func _play(f: String, ev: String, ctx: Dictionary) -> void:
	_family_script(f).call("play", StringName(ev), ctx, game.view, false)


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
	for f in FILMS:
		if family != "" and f != family:
			continue
		mode = f
		var cfg: FxFamilyData = _family_script(f).call("config")
		for film in FILMS[f]:
			var e: FxEventData = cfg.event_for(StringName(film[0]))
			var budget: float = Motion.seconds(e.budget_motion)
			var ctx: Dictionary = _ctx(f, film, ours, corp, budget)
			var p: Dictionary = _family_script(f).call("plan", StringName(film[0]), ctx)
			var n_s: float = float(p.get("end", budget))
			print("FX_LAB plan %s %s tier=%s total=%.3f end=%.3f" % [f, film[0], e.tier, p.get("total", 0.0), n_s])
			await _film(film[0], n_s, _play.bind(f, film[0], ctx))
			game.view.call("set_spin_off", 0.0)
			await _frames(GAP)
	print("FX_LAB done")
	await _frames(5)
	get_tree().quit()
