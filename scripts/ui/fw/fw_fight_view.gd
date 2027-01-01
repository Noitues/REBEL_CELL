class_name FwFightView
extends Control
## FWB7 (B3b): the four-wedge fight screen, laid out on the 1920x1080 frame of the kit stills (enemy panel top left, forecast legend
## operative bottom left, HAND + energy + cards bottom centre, SEND IT bottom right) and scaled to the window. Signal Up:
## it emits what the player did (a card picked, a wedge clicked, a number key at the mouse, SEND IT, a new fight); Call Down: the
## screen hands it the wheel model (show_wheel) and the numbers (show_hud). It never reads or changes the fight.

signal card_picked(index: int)
## `pos` = wheel position (0 = top needle, clockwise); -2 = the hub.
signal wedge_clicked(pos: int)
signal number_key(index: int, pos: int)
signal send_it_pressed
signal new_fight_pressed
## FWB37: a bench assist button was pressed (the class); the wedge pick then comes as `wedge_clicked`.
signal assist_picked(cls: String)
## FWB8: the SEND IT playback has landed (played out or skipped).
signal playback_finished

const FRAME := Vector2(1920, 1080)
const HAND_AT := Vector2(FwHandLayout.PLATE_X, 868)
## Faces for a long hand are made from so many cards on: before the first hand that needs them.
const CLOSE_AHEAD := FwHandLayout.CLOSE_FROM - 1
const SEND_RECT := Rect2(1457, 892, 366, 136)   ## FWB47: centred on the plate's sticker (1640, 960), as wide as its tilted quad
const END_LETTERS := BVerb.ACT_PX * 1.5  ## of the sticker under the stamp: the page's act, in px of the frame (1920 wide)
const END_RECT := Rect2(1420, 885, 440, 150)   ## the button after a fight: where SEND IT was
## A fight that is over: the word lies under the ring, so large; the room behind is dark. The button comes END_WAIT s
## later, for it lies where SEND IT was. A lost ring goes out wedge by wedge, OUT_STEP s each.
const END_WORD_AT := Vector2(960.0, 960.0)
const END_WORD_SCALE := 0.51
const END_DUSK := 0.66
const END_WAIT := 0.5
const OUT_STEP := 0.12
const REASON_Y := 853.0   ## the middle of the strip that says why not: over the hand
## Why not stays clear of ENERGY and SEND IT.
const REASON_X := Vector2(700.0, 1450.0)
## FWB37 (engine v26): the bench assist panel (left column under the enemy); FWB46: the boss panel is the stolen document FwBossDoc (right column under the legend).
const ASSIST_HINT_MIN_PX: float = 10.0   ## NF44P: the hint shrinks (down to this, kit px) rather than run past its room on the sheet
const PANEL_BORDER := 4

var frame: Control = null
## FWB42: the fight header (name, turn tab, signature tape).
var header: FwFightHeader = null
var wheel: FwWheelView = null
var overlay: FwFightOverlay = null
## FWB8: plays SEND IT over the wheel (its fx drawn above it, the camera on both).
var player: FwSenditPlayer = null
## The last show_hud's outcome: the end panel waits for the playback to land.
var _outcome: String = ""
## A card or a helper waits for its wedge.
var _in_hand := false
var _dusk: ColorRect = null
var _over := false  ## what a fight leaves is shown
var _end: Tween = null
var _who: Label = null  ## the runner's name on the plate
var _send_ok: bool = true  ## PTFIX1 B2: false on a forced card step of the guided fight (SEND IT is not a legal press then)
var hand_box: HBoxContainer = null
var send_button: FwSendSticker = null
## The end panel's button (NEW FIGHT on the lab screen; FWB9: NEXT when a street run drives the fight).
var end_button: VerbSticker = null
var end_panel: PanelContainer = null
## FWB19: the VICTORY / DEFEAT stencil stamp over the wheel.
var end_stamp: FwEndStamp = null
var reason_label: FwReasonTape = null
## FWB37: the assist panel and its buttons ({class: Button}), the boss panel and its ability rows.
var assist_panel: Control = null
var assist_box: Control = null
var assist_hint: FwNf44Text = null
var assist_buttons: Dictionary = {}
var boss_panel: FwBossDoc = null
var boss_abil_box: Control = null
var _labels: Dictionary = {}
var _calendar: Array = []  ## what the header shows once the turn has been played
var _hand: Array[Dictionary] = []
var _places := FwHandLayout.new()
var _close_faces: Dictionary = {}  ## card id -> its close face, null while it is made
var _faces: Dictionary = {}   ## card id -> Texture2D (kit art) or null (placeholder)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_dusk = ColorRect.new()
	_dusk.name = "Dusk"
	_dusk.color = Color(Palette.INK, END_DUSK)
	_dusk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dusk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dusk.visible = false
	add_child(_dusk)
	frame = Control.new()
	frame.name = "Frame"
	frame.size = FRAME
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.gui_input.connect(_on_frame_input)
	add_child(frame)
	wheel = FwWheelView.new()
	wheel.name = "Wheel"
	wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(wheel)
	player = FwSenditPlayer.new()
	player.name = "SendItPlayer"
	player.size = FRAME
	frame.add_child(player)
	player.finished.connect(_on_playback_finished)
	overlay = FwFightOverlay.new()
	overlay.name = "Overlay"
	overlay.size = FRAME
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(overlay)
	_build_panels()
	resized.connect(_fit)
	get_viewport().size_changed.connect(_fit)
	_fit.call_deferred()


## Scales the 1920x1080 frame into the view (its own size, or the visible viewport while the layout has not sized it yet).
func _fit() -> void:
	var box: Vector2 = size if size.x > 0.0 and size.y > 0.0 else get_viewport_rect().size
	var k: float = minf(box.x / FRAME.x, box.y / FRAME.y)
	if k <= 0.0:
		return
	frame.scale = Vector2(k, k)
	frame.position = (box - FRAME * k) * 0.5


func _panel(rect: Rect2, border: Color, bg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(PANEL_BORDER)
	sb.set_content_margin_all(18)
	p.add_theme_stylebox_override("panel", sb)
	p.position = rect.position
	p.size = rect.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(p)
	return p


func _label(key: String, parent: Node, fs: int, colour: Color, family: String = "IBM Plex Mono", weight: int = 600, at: Vector2 = Vector2.ZERO) -> Label:
	var l := Label.new()
	l.name = key
	l.add_theme_font_override("font", FwKit.font_for(family, weight))
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", colour)
	l.position = at
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	_labels[key] = l
	return l


## The plate says who fights, as the crew calls them (empty: OPERATIVE).
func show_name(who: String) -> void:
	_who.text = who.to_upper() if who != "" else "OPERATIVE"


## FWB47: a label for one of the plate's texts (a kit row: family, weight, size, spacing, at = baseline point, anchor, fill, optional stroke).
## Drawn at 2x and scaled back so a fractional letter spacing and the baseline land where the svg has them.
func _plate_text(key: String, parent: Node, row: Dictionary) -> Label:
	var l := FwFightUi.plate_label(row)
	l.name = key
	parent.add_child(l)
	_labels[key] = l
	return l


func _build_panels() -> void:
	var wv: Dictionary = FwWheelSvg.glyphs()["WV"]
	var paper := Color(String(wv["paper"]))
	var dim := Color(String(wv["dim"]))
	var you := Color(String(wv["you"]))
	var corp := Color(String(wv["corp"]))
	var plate := Color(String(wv["plate"]))
	header = FwFightHeader.new()
	header.name = "Header"
	frame.add_child(header)
	header.setup(FRAME.x)
	header.show_state("", 1, 1, "")
	var ui: Dictionary = FwFightUi.data()
	var op: Dictionary = ui.get("operative", {})
	var en: Dictionary = ui.get("energy", {})
	var plate_node := FwOperativePlate.new()   ## FWB47: the plate's torn-paper OPERATIVE panel; its texts are labels at the plate's baselines
	plate_node.name = "OperativePlate"
	plate_node.size = FRAME
	frame.add_child(plate_node)
	_who = _plate_text("OperativeTitle", frame, op.get("title", {}))
	show_name("")
	_plate_text("Integrity", frame, op.get("value", {}))
	_plate_text("FreeLosses", frame, op.get("free", {})).text = "FREE LOSSES"
	_plate_text("HandTitle", frame, en.get("hand", {})).text = "HAND"
	_plate_text("Energy", frame, en.get("label", {}))
	overlay.heart_at = FwFightUi.vec(op.get("heart", {}).get("at", [102, 952]))
	overlay.shields_at = FwFightUi.vec(op.get("shield", {}).get("at", [236, 960]))
	overlay.shield_step = float(op.get("shield", {}).get("step", 52.0))
	_build_boss_panels()
	hand_box = HBoxContainer.new()
	hand_box.name = "Hand"
	hand_box.position = HAND_AT
	hand_box.add_theme_constant_override("separation", FwHandLayout.PLATE_STEP - int(FwHandLayout.CARD_PX))
	hand_box.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.add_child(hand_box)
	reason_label = FwReasonTape.new()
	reason_label.name = "Reason"
	frame.add_child(reason_label)
	send_button = FwSendSticker.new()
	send_button.name = "SendIt"
	send_button.text = "SEND IT"
	send_button.position = SEND_RECT.position
	send_button.size = SEND_RECT.size
	send_button.pressed.connect(func() -> void: send_it_pressed.emit())
	frame.add_child(send_button)
	end_panel = _panel(END_RECT, you, plate)
	end_panel.visible = false
	end_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	end_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())  # the stamp says how it went: one sticker under it, no box
	var endv := VBoxContainer.new()
	endv.alignment = BoxContainer.ALIGNMENT_CENTER
	end_panel.add_child(endv)
	var again := VerbSticker.new("NEW FIGHT", VerbSticker.Fill.PINK, END_LETTERS, BNotebookLook.VERB_TILT)
	again.name = "NewFight"
	again.ambient_sweep = false  # the shine cut its letters
	again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	again.focus_mode = Control.FOCUS_NONE
	again.pressed.connect(func() -> void: new_fight_pressed.emit())
	endv.add_child(again)
	end_button = again
	end_stamp = FwEndStamp.new()
	end_stamp.name = "EndStamp"
	end_stamp.size = FRAME
	frame.add_child(end_stamp)
	end_stamp.lay(END_WORD_AT, END_WORD_SCALE)
	frame.move_child(overlay, end_panel.get_index() - 1)
	frame.move_child(end_stamp, end_panel.get_index())   # the drawn pieces (heart, shields, pips, outlines) over the panels, under the end panel


## FWB37: the two panels of engine v26, hidden until a fight brings a bench / is a boss fight.
func _build_boss_panels() -> void:
	_build_assist_sheet()
	boss_panel = FwBossDoc.new()
	boss_panel.name = "BossPanel"
	frame.add_child(boss_panel)
	boss_panel.setup(FRAME.x)
	boss_abil_box = boss_panel.abil_box()


## NF44P (art NF44): the bench assist as a taped graph-paper sheet (kit bench_assist): a tilted sheet and its shadow, two tapes, the title on a masking-tape strip
## in marker, the hint, and one operative sticker per class below (built by _show_assists). Kit px under a node scaled by FwNf44.K.
func _build_assist_sheet() -> void:
	var d: Dictionary = FwNf44.data("bench_assist")
	var pn: Dictionary = d["panel"]
	var r: Rect2 = FwNf44.rect(pn["rect"])
	assist_panel = Control.new()
	assist_panel.name = "AssistPanel"
	assist_panel.visible = false
	assist_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	assist_panel.position = r.position * FwNf44.K + r.size * (FwNf44.K - 1.0) * 0.5   # the scale is about the centre
	assist_panel.scale = Vector2(FwNf44.K, FwNf44.K)
	assist_panel.size = r.size
	assist_panel.pivot_offset = r.size * 0.5
	assist_panel.rotation_degrees = -float(pn["sheet"]["tilt_deg_ccw"])
	frame.add_child(assist_panel)
	var sh: Dictionary = pn["sheet"]["shadow"]
	var pad: float = float(sh["pad"])
	var off: Array = sh["offset"]
	assist_panel.add_child(FwNf44.image("bench_assist", "sheet_shadow", Vector2(-pad + float(off[0]), -pad + float(off[1]))))
	assist_panel.add_child(FwNf44.image("bench_assist", "sheet", Vector2.ZERO))
	for t: Dictionary in pn["tapes"]:
		var tp: TextureRect = FwNf44.image("bench_assist", String(t["file"]), Vector2.ZERO)
		var c: Array = t["centre"]
		tp.pivot_offset = tp.size * 0.5
		tp.position = Vector2(float(c[0]), float(c[1])) - tp.size * 0.5
		tp.rotation_degrees = -float(t["deg"])
		assist_panel.add_child(tp)
	var ti: Dictionary = pn["title"]
	var tr_: Rect2 = FwNf44.rect(ti["rect"])
	var gn: Dictionary = FwNf44.data("fight_guide")["note_tape"]
	assist_panel.add_child(FwNf44.nine("fight_guide", "note_tape", gn["nine_slice_margin"], tr_.size, tr_.position))
	var tt := FwNf44Text.new()
	tt.name = "AssistTitle"
	tt.setup("BENCH ASSIST", "PermanentMarker-Regular", float(ti["px"]), float(ti["px"]) * 0.7, FwNf44.colour(ti["colour"]), 0.0, 0.0)
	tt.position = Vector2(tr_.position.x + (tr_.size.x - tt.line_w()) * 0.5, tr_.position.y + (tr_.size.y - tt.height()) * 0.5)
	assist_panel.add_child(tt)
	assist_hint = FwNf44Text.new()
	assist_hint.name = "AssistHint"
	assist_panel.add_child(assist_hint)
	assist_box = Control.new()
	assist_box.name = "AssistRows"
	assist_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	assist_panel.add_child(assist_box)


## The hint under the title: re-set on every show, shrunk until it fits its room on the sheet.
func _set_assist_hint(text: String) -> void:
	var h: Dictionary = FwNf44.data("bench_assist")["panel"]["hint"]
	var hr: Rect2 = FwNf44.rect(h["rect"])
	var pos: Vector2 = hr.position
	assist_panel.remove_child(assist_hint)
	assist_hint.free()
	assist_hint = FwNf44Text.new()
	assist_hint.name = "AssistHint"
	assist_hint.setup(text, "IBMPlexSansCondensed-Medium", float(h["px"]), ASSIST_HINT_MIN_PX, FwNf44.colour(h["colour"]), hr.size.x, hr.size.y)
	assist_hint.position = pos
	assist_panel.add_child(assist_hint)
	assist_panel.move_child(assist_hint, assist_box.get_index())


## FWB37 / NF44P: the assist stickers ([FwBossModel.assist_rows]); `picked` = the class waiting for its wedge ("" = none). One orange operative sticker per class
## (badge with the class picto, the name, uses left as tally marks); a used one is grey with no tally. The rules' refusal words stay on hover.
func _show_assists(rows: Array, picked: String) -> void:
	assist_panel.visible = not rows.is_empty()
	for b in assist_buttons.values():
		(b as Button).queue_free()
	assist_buttons.clear()
	var d: Dictionary = FwNf44.data("bench_assist")
	var rw: Dictionary = d["panel"]["rows"]
	var pl: Dictionary = d["plate"]
	var pad: float = float(pl["pad"])
	var body: Vector2 = Vector2(float(d["panel"]["rows"]["plate_body"][0]), float(d["panel"]["rows"]["plate_body"][1]))
	var nm: Dictionary = pl["name"]
	var ty: Dictionary = pl["tally"]
	var bc: Array = pl["badge_centre_in_body"]
	for i in rows.size():
		var r: Dictionary = rows[i]
		var cls: String = String(r["cls"])
		var left: int = int(r["left"])
		var used: bool = left <= 0
		var b := Button.new()
		b.name = "Assist_" + cls
		b.text = FwBossModel.assist_name(cls)
		b.flat = true
		b.clip_text = true
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(float(rw["x"]), float(rw["first_y"]) + float(rw["pitch"]) * i)
		b.size = body
		b.disabled = used or not bool(r["any"])
		b.tooltip_text = String(r["line"]) if String(r["why"]) == "" else "%s\n%s" % [String(r["line"]), FwBossModel.refusal_words(String(r["why"]))]
		var empty := StyleBoxEmpty.new()
		for st: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			b.add_theme_stylebox_override(st, empty)
		var clear := Color(FwKit.WHITE, 0.0)
		for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_hover_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, clear)
		var plate_name: String = "plate_used" if used else "plate_ready"
		var at: Vector2 = Vector2(-pad, -pad)
		var shadow: TextureRect = FwNf44.shadow_of("bench_assist", plate_name, at, 0.0)
		b.add_child(shadow)
		var bn: Control = FwNf44.body_node(Vector2.ZERO)
		b.add_child(bn)
		bn.add_child(FwNf44.image("bench_assist", plate_name, at))
		var pk: Dictionary = d["pictos"][cls.to_lower()]
		var pic: TextureRect = FwNf44.image("bench_assist", String(pk["used"] if used else pk["png"]), Vector2.ZERO)
		pic.position = Vector2(float(bc[0]), float(bc[1])) - pic.size * 0.5
		bn.add_child(pic)
		var nt := FwNf44Text.new()
		nt.name = "Name"
		nt.setup(b.text, "Anton-Regular", float(nm["px"]), float(nm["px"]) * 0.7, FwNf44.colour(nm["colour_used"] if used else nm["colour_ready"]), 0.0, 0.0, float(nm["tracking_px"]))
		nt.position = Vector2(float(nm["x_in_body"]), body.y * 0.5 - nt.height() * 0.5)
		bn.add_child(nt)
		if not used:
			var tl: TextureRect = FwNf44.image("bench_assist", "tally_%d" % clampi(left, 1, 5), Vector2.ZERO)
			tl.position = Vector2(float(ty["right_edge_in_body"]) - tl.size.x, (body.y - tl.size.y) * 0.5)
			bn.add_child(tl)
		if not used and not bool(r["any"]):
			bn.modulate = Color(FwKit.WHITE, 0.55)
		# STFX4: an assist sticker peels on hover, lifts while picked (the kit fx; no lift of its own); a used one stays flat
		var afx: StickerFx = FwNf44.wear_sticker(b, Rect2(shadow.position, shadow.size))
		afx.set_disabled(b.disabled)
		if cls == picked:
			afx.set_lifted(true)
		b.pressed.connect(func() -> void:
			if not is_playing():
				assist_picked.emit(cls))
		assist_box.add_child(b)
		assist_buttons[cls] = b
	_assist_picked = picked
	_set_assist_hint("Press one, then the wedge it goes on." if picked == "" else FwBossModel.line_of(picked))


var _assist_picked: String = ""


## FWB46: the boss panel ({} hides it): the stolen document (phase boxes, barrier and seal clocks, seal length, mend, the five abilities).
func _show_boss(p: Dictionary, boss_name: String) -> void:
	boss_panel.show_panel(p, boss_name)


## Call Down: draws the wheel model (FwWheelModel.from_fight); the generated layers and pen re-bake only what changed.
func show_wheel(model: Dictionary) -> void:
	wheel.build_model(model, "live")
	_over = false
	overlay.tags = FwWheelModel.hidden_tags(model)
	var g: Dictionary = model.get("geometry", {})
	overlay.centre = Vector2(float(g.get("cx", 960)), float(g.get("cy", 468)))
	overlay.r0 = float(g.get("R0", 146))
	overlay.r1 = float(g.get("R1", 372))


## FWB8 Call Down: plays one SEND IT (the controller's FwSenditPlayback); input is locked until it lands (one press lands it at once).
func play_send_it(pb: FwSenditPlayback) -> void:
	overlay.legal_pos.clear()
	overlay.hover_pos = -1
	overlay.queue_redraw()
	send_button.disabled = true
	end_panel.visible = false
	end_stamp.clear()
	player.start(pb, wheel)


## True while a SEND IT plays (the view emits nothing then).
func is_playing() -> bool:
	return player != null and player.is_running()


func _on_playback_finished() -> void:
	send_button.disabled = _outcome != "" or not _send_ok
	header.show_state.callv(_calendar)
	_show_end()
	playback_finished.emit()


## Call Down: the panels' numbers. Keys: enemy_name, turn, corp_wedges, enemy_sig (the signature status), integrity, shields, energy, energy_max, hand
## ([{id, name, cost, kind, readings, playable}]), picked, legal_pos, reason, outcome ("win" / "lose" / ""); FWB37: assists
## (FwBossModel.assist_rows), assist_picked (the class waiting for its wedge), boss (FwBossModel.boss_panel), marks (FwBossModel.marks).
func show_hud(d: Dictionary) -> void:
	_calendar = [String(d.get("enemy_name", "")), int(d.get("turn", 1)), int(d.get("corp_wedges", 0)), String(d.get("enemy_sig", ""))]
	if not bool(d.get("hold", false)):
		header.show_state.callv(_calendar)
	(_labels["Integrity"] as Label).text = str(int(d.get("integrity", 0)))
	(_labels["Energy"] as Label).text = "ENERGY %d / %d" % [int(d.get("energy", 0)), int(d.get("energy_max", 0))]
	overlay.energy = int(d.get("energy", 0))
	overlay.energy_max = int(d.get("energy_max", 0))
	overlay.shields = int(d.get("shields", 0))
	overlay.legal_pos.assign(d.get("legal_pos", []))
	overlay.idle_pos.assign(d.get("idle_pos", []))
	var mk: Dictionary = d.get("marks", {})
	overlay.bars.assign(mk.get("bars", []))
	overlay.outlined.assign(mk.get("outlined", []))
	overlay.sealed = mk.get("sealed", {})
	overlay.charge = mk.get("charge", {})
	_show_assists(d.get("assists", []), String(d.get("assist_picked", "")))
	_show_boss(d.get("boss", {}), String(d.get("enemy_name", "")))
	_say_why(String(d.get("reason", "")), int(d.get("picked", -1)), (d.get("hand", []) as Array).size())
	_in_hand = int(d.get("picked", -1)) >= 0 or String(d.get("assist_picked", "")) != ""
	var outcome: String = String(d.get("outcome", ""))
	_outcome = outcome
	_send_ok = bool(d.get("send_ok", true))
	send_button.disabled = outcome != "" or is_playing() or not _send_ok
	_show_end()
	overlay.queue_redraw()
	_show_hand(d.get("hand", []), int(d.get("picked", -1)))


## What a fight leaves: the word on its strip, the ring with its colours and nothing written on it, the count, the button. A fight that is not over, or whose
## last SEND IT still plays, shows none of it.
func _show_end() -> void:
	var word: String = "" if _outcome == "" else ("VICTORY" if _outcome == "win" else "DEFEAT")
	var over := word != "" and not is_playing()
	overlay.resting = over
	_dusk.visible = over
	for n: CanvasItem in [hand_box, send_button, _labels["HandTitle"], _labels["Energy"]]:
		n.visible = not over
	reason_label.visible = not over and reason_label.text != ""
	if not over:
		end_panel.visible = false
		end_stamp.clear()
		if _end != null:
			_end.kill()
			overlay.out.clear()
		return
	if _over and end_stamp.word == word:
		return
	var rest := FwWheelModel.after_fight(wheel.painted_model())
	wheel.build_model(rest, "live")
	overlay.tags.clear()
	_over = true
	var moves := Motion.animating()
	end_stamp.play(word, moves)
	end_panel.visible = not moves
	if not moves:
		if _outcome == "lose":
			wheel.build_model(FwWheelModel.gone_out(rest), "live")
		return
	_end = create_tween()
	_end.tween_interval(END_WAIT)
	_end.tween_callback(end_panel.show)
	if _outcome == "lose":
		for slot: int in FwWheelModel.ours_from_top(rest):
			_end.tween_callback(overlay.put_out.bind(slot))
			_end.tween_interval(OUT_STEP)
		_end.tween_callback(func() -> void:
			overlay.out.clear()
			wheel.build_model(FwWheelModel.gone_out(rest), "live"))


## An energy pip or more is missing: they shake.
func shake_energy() -> void:
	overlay.shake()


func _show_hand(hand: Array, picked: int) -> void:
	var played: FwHandCard = _played_card(hand)
	_hand.assign(hand)
	for c in hand_box.get_children():
		if c == played:
			_dissolve_away(played)   # STFX2: the played card slams and dissolves over the row, which rebuilds without it
		else:
			c.queue_free()
	_places = FwHandLayout.of(hand.size())
	hand_box.position.x = _places.x
	hand_box.add_theme_constant_override("separation", _places.step - _places.px)
	for i in hand.size():
		var row: Dictionary = hand[i]
		var card := FwHandCard.new()
		card.name = "Card%d" % i
		var id: String = String(row["id"])
		card.px = _places.px
		card.hears = minf(_places.px, _places.step)
		card.is_close = _places.close and _close_faces.get(id) != null
		card.setup(i, id, String(row["name"]), int(row["cost"]), String(row.get("kind", "")), PackedStringArray(row.get("readings", [])),
				i == picked, bool(row.get("playable", true)), _face_of(id))
		card.is_awaited = card.face == null and FwCardView.has_art(id) and DisplayServer.get_name() != "headless"
		card.pressed.connect(func(h: int) -> void:
			if not is_playing():
				card_picked.emit(h))
		hand_box.add_child(card)
		card.sync_hover.call_deferred()
	for row: Dictionary in hand:
		var id: String = String(row["id"])
		if _faces.has(id):
			continue
		if not is_inside_tree():
			return  # the fight left the screen while a card baked: the rest bakes when a hand is shown again
		_faces[id] = null
		if not FwCardView.has_art(id):
			continue   # no kit art: the placeholder face stays
		var tex: Texture2D = await FwCardView.baked_texture(self, id, row.get("card") as FwCardData)
		_faces[id] = tex
		_apply_face(id, _face_of(id))   # FWB20: always the hand shown NOW; a newer hand no longer drops the bakes still waiting
	if hand.size() >= CLOSE_AHEAD:
		_make_close(hand)


## The face card `id` wears in the hand shown now: the usual one stands in until the close one is made.
func _face_of(id: String) -> Texture2D:
	var near := _close_faces.get(id) as Texture2D if _places.close else null
	return near if near != null else _faces.get(id) as Texture2D


## Makes the close faces of `hand`, one after the other.
func _make_close(hand: Array) -> void:
	for row: Dictionary in hand:
		var id: String = String(row["id"])
		if _close_faces.has(id) or not FwCardView.has_art(id):
			continue
		if not is_inside_tree():
			return
		_close_faces[id] = null
		_close_faces[id] = await FwCardView.baked_texture(self, id, row.get("card") as FwCardData, true)
		if _close_faces[id] == null:
			_close_faces.erase(id)
		elif _places.close:
			_apply_face(id, _close_faces[id])


## Why not, over the card it is about (-1: over the middle of a hand of `n`).
func _say_why(why: String, card: int, n: int) -> void:
	var l := FwHandLayout.of(n)
	reason_label.text = why
	var half := reason_label.rect().size.x * 0.5
	var x: float = l.x + (float(card) if card >= 0 else (n - 1) * 0.5) * l.step + l.px * 0.5
	reason_label.at = Vector2(clampf(x, REASON_X.x + half, REASON_X.y - half), REASON_Y)


## STFX2: the one card of the shown hand that is missing from `hand` (a play takes exactly one card out and changes nothing else); null otherwise
## (a new turn's draw, a discard, a first show).
func _played_card(hand: Array) -> FwHandCard:
	var old: Array[FwHandCard] = hand_cards()
	if old.size() != hand.size() + 1 or is_playing():
		return null
	var gone: FwHandCard = null
	var j: int = 0
	for c in old:
		if j < hand.size() and String((hand[j] as Dictionary)["id"]) == c.card_id:
			j += 1
		elif gone == null:
			gone = c
		else:
			return null
	return gone if j == hand.size() else null


## STFX2: `card` leaves the hand row and plays its slam + dissolve at its last place on this view, then goes (MotionSkip lands it at once;
## headless it is gone at once).
func _dissolve_away(card: FwHandCard) -> void:
	card.reparent(self, true)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.fx.dissolved.connect(card.queue_free)
	if not card.play_dissolve():
		card.queue_free()
	elif card.fx.state.phase == StickerFxState.Phase.DONE:
		card.queue_free()


## FWB20: gives a baked face to every card of the current hand with that id. (A stale-hand `return` after the first await left the
## ids behind it in the loop marked "tried" with no face, and the new hand never baked them: the plain RANGE placeholder.)
func _apply_face(id: String, tex: Texture2D) -> void:
	if tex == null:
		return
	for c in hand_box.get_children():
		var hc := c as FwHandCard
		if hc != null and hc.card_id == id and not hc.is_queued_for_deletion():
			hc.take_face(tex, tex == _close_faces.get(id))


## The hand cards shown (tests / captures).
func hand_cards() -> Array[FwHandCard]:
	var out: Array[FwHandCard] = []
	for c in hand_box.get_children():
		if c is FwHandCard and not c.is_queued_for_deletion():
			out.append(c)
	return out


## The card ids that show the placeholder face (no kit art yet).
func placeholder_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for k in _faces.keys():
		if _faces[k] == null and not out.has(String(k)):
			out.append(String(k))
	IdSort.sort_ids(out)
	return out


## The frame point under the mouse.
func frame_mouse() -> Vector2:
	return frame.get_local_mouse_position()


func _on_frame_input(event: InputEvent) -> void:
	if is_playing():
		return
	var mm := event as InputEventMouseMotion
	if mm != null:
		var hp: int = overlay.pos_at(mm.position)
		if hp != overlay.hover_pos:
			overlay.hover_pos = hp
			overlay.queue_redraw()
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var p: int = overlay.pos_at(mb.position, true)
		if p != -1:
			wedge_clicked.emit(p)
	elif mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
		card_picked.emit(-1)


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or is_playing():
		return
	if k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and end_panel.visible:
		new_fight_pressed.emit()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER:
		send_it_pressed.emit()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_ESCAPE:
		if not _in_hand:
			return  # nothing to let go of: the key is the menu's
		card_picked.emit(-1)
		get_viewport().set_input_as_handled()
	elif k.keycode >= KEY_1 and k.keycode <= KEY_9:
		number_key.emit(int(k.keycode - KEY_1), overlay.pos_at(frame_mouse(), true))
		get_viewport().set_input_as_handled()
