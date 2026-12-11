class_name FwFightView
extends Control
## FWB7 (B3b): the four-wedge fight screen, laid out on the 1920x1080 frame of the kit stills (enemy panel top left, forecast legend
## top right, operative bottom left, HAND + energy + cards bottom centre, SEND IT bottom right) and scaled to the window. Signal Up:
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
const HAND_AT := Vector2(704, 878)
const HAND_GAP := 12
const ENEMY_RECT := Rect2(48, 44, 380, 132)
const OPERATIVE_RECT := Rect2(48, 868, 308, 124)
const SEND_RECT := Rect2(1468, 892, 350, 136)
const LEGEND_AT := Vector2(1560, 72)
const LEGEND_ROW := 32.0
const END_RECT := Rect2(710, 664, 500, 150)   ## FWB19: the sub line + button under the stamp (the stamp itself covers the wheel)
const REASON_Y := 832.0
## FWB37 (engine v26): the bench assist panel (left column under the enemy) and the boss panel (right column under the legend).
const ASSIST_RECT := Rect2(48, 196, 380, 330)
const BOSS_RECT := Rect2(1500, 268, 372, 540)
const ASSIST_BTN_H := 52
const ASSIST_BTN_FONT := 28
const ABILITY_FONT := 15
const PANEL_BORDER := 4

var frame: Control = null
## Hover words of the wedges the corp changed, by wheel position (FwWheelModel.corp_change_words).
var _tips: Dictionary = {}
var wheel: FwWheelView = null
var overlay: FwFightOverlay = null
## FWB8: plays SEND IT over the wheel (its fx drawn above it, the camera on both).
var player: FwSenditPlayer = null
## The last show_hud's outcome: the end panel waits for the playback to land.
var _outcome: String = ""
var hand_box: HBoxContainer = null
var send_button: Button = null
## The end panel's button (NEW FIGHT on the lab screen; FWB9: CONTINUE when a street run drives the fight).
var end_button: Button = null
var end_panel: PanelContainer = null
## FWB19: the VICTORY / DEFEAT stencil stamp over the wheel.
var end_stamp: FwEndStamp = null
var reason_label: Label = null
## FWB37: the assist panel and its buttons ({class: Button}), the boss panel and its ability rows.
var assist_panel: PanelContainer = null
var assist_box: VBoxContainer = null
var assist_buttons: Dictionary = {}
var boss_panel: PanelContainer = null
var boss_abil_box: VBoxContainer = null
var _labels: Dictionary = {}
var _hand: Array[Dictionary] = []
var _faces: Dictionary = {}   ## card id -> Texture2D (kit art) or null (placeholder)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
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


func _build_panels() -> void:
	var wv: Dictionary = FwWheelSvg.glyphs()["WV"]
	var paper := Color(String(wv["paper"]))
	var dim := Color(String(wv["dim"]))
	var you := Color(String(wv["you"]))
	var corp := Color(String(wv["corp"]))
	var plate := Color(String(wv["plate"]))
	var enemy: PanelContainer = _panel(ENEMY_RECT, corp, plate)
	var ev := VBoxContainer.new()
	enemy.add_child(ev)
	_label("EnemyName", ev, 30, paper, "Bungee")
	_label("EnemySub", ev, 15, dim)
	_label("EnemySig", ev, 15, dim)
	var op: PanelContainer = _panel(OPERATIVE_RECT, paper, plate)
	var ov := VBoxContainer.new()
	op.add_child(ov)
	_label("OperativeTitle", ov, 26, you, "Anton").text = TextDb.mark("OPERATIVE")
	_label("Integrity", frame, 52, paper, "Anton", 400, Vector2(140, 922))
	_label("FreeLosses", frame, 13, dim, "IBM Plex Mono", 700, Vector2(232, 926)).text = TextDb.mark("FREE LOSSES")
	_label("HandTitle", frame, 26, you, "Anton", 400, Vector2(578, 884)).text = TextDb.mark("HAND")
	_label("Energy", frame, 15, dim, "IBM Plex Mono", 700, Vector2(556, 990))
	overlay.heart_at = Vector2(102, 956)
	overlay.shields_at = Vector2(236, 950)
	overlay.pips_at = Vector2(574, 962)
	_label("LegendTitle", frame, 13, dim, "IBM Plex Mono", 600, LEGEND_AT).text = TextDb.mark("SEND IT FORECAST")
	var rows: Array = [[TextDb.mark("you gain"), you, false], [TextDb.mark("corp gains"), corp, false],
			[TextDb.mark("hits (arrow lands on each wedge)"), paper, true], [TextDb.mark("helps: block / heal it gets"), you, false]]
	overlay.swatches.clear()
	for i in rows.size():
		var y: float = LEGEND_AT.y + 38.0 + i * LEGEND_ROW
		_label("Legend%d" % i, frame, 16, paper, "IBM Plex Sans", 500, Vector2(LEGEND_AT.x + 86, y - 12)).text = String(rows[i][0])
		overlay.swatches.append({"from": Vector2(LEGEND_AT.x, y), "to": Vector2(LEGEND_AT.x + 72, y), "colour": rows[i][1], "arrow": rows[i][2]})
	_build_boss_panels(paper, dim, you, corp, plate)
	hand_box = HBoxContainer.new()
	hand_box.name = "Hand"
	hand_box.position = HAND_AT
	hand_box.add_theme_constant_override("separation", HAND_GAP)
	hand_box.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.add_child(hand_box)
	reason_label = _label("Reason", frame, 20, Color(String(wv["bad"])), "IBM Plex Mono", 700, Vector2(0, REASON_Y))
	reason_label.size = Vector2(FRAME.x, 30)
	reason_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	send_button = Button.new()
	send_button.name = "SendIt"
	send_button.text = TextDb.mark("SEND IT")
	send_button.position = SEND_RECT.position
	send_button.size = SEND_RECT.size
	send_button.focus_mode = Control.FOCUS_NONE
	send_button.add_theme_font_override("font", FwKit.font_for("Big Shoulders Stencil Display", 900))
	send_button.add_theme_font_size_override("font_size", 72)
	for st: String in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = you if st != "disabled" else dim
		if st == "hover":
			sb.bg_color = you.lightened(0.15)
		sb.border_color = paper
		sb.set_border_width_all(8)
		send_button.add_theme_stylebox_override(st, sb)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		send_button.add_theme_color_override(c, Color(String(wv["ink"])))
	send_button.pressed.connect(func() -> void: send_it_pressed.emit())
	frame.add_child(send_button)
	end_panel = _panel(END_RECT, you, plate)
	end_panel.visible = false
	end_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var endv := VBoxContainer.new()
	endv.alignment = BoxContainer.ALIGNMENT_CENTER
	end_panel.add_child(endv)
	_label("EndSub", endv, 18, dim).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var again := Button.new()
	again.name = "NewFight"
	again.text = TextDb.mark("NEW FIGHT")
	again.focus_mode = Control.FOCUS_NONE
	again.pressed.connect(func() -> void: new_fight_pressed.emit())
	endv.add_child(again)
	end_button = again
	end_stamp = FwEndStamp.new()
	end_stamp.name = "EndStamp"
	end_stamp.size = FRAME
	frame.add_child(end_stamp)
	frame.move_child(overlay, end_panel.get_index())
	frame.move_child(end_stamp, end_panel.get_index())   # the drawn pieces (heart, shields, pips, outlines) over the panels, under the end panel


## FWB37: the two panels of engine v26, hidden until a fight brings a bench / is a boss fight.
func _build_boss_panels(paper: Color, dim: Color, you: Color, corp: Color, plate: Color) -> void:
	assist_panel = _panel(ASSIST_RECT, you, plate)
	assist_panel.name = "AssistPanel"
	assist_panel.visible = false
	assist_box = VBoxContainer.new()
	assist_box.add_theme_constant_override("separation", 8)
	assist_panel.add_child(assist_box)
	_label("AssistTitle", assist_box, 26, you, "Anton").text = TextDb.mark("BENCH ASSIST")
	_label("AssistHint", assist_box, 14, dim)
	boss_panel = _panel(BOSS_RECT, corp, plate)
	boss_panel.name = "BossPanel"
	boss_panel.visible = false
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 6)
	boss_panel.add_child(bv)
	_label("BossTitle", bv, 30, paper, "Bungee")
	for k in 3:
		_label("BossLine%d" % k, bv, 15, paper)
	_label("BossPlanTitle", bv, 13, dim, "IBM Plex Mono", 700).text = TextDb.mark("WHERE THE SEALS FALL (CLOCK, AS THE WHEEL STANDS)")
	_label("BossPlan", bv, 15, paper)
	_label("BossAbilTitle", bv, 13, dim, "IBM Plex Mono", 700).text = TextDb.mark("ABILITIES (A HELD SITE SWITCHES ONE OFF)")
	boss_abil_box = VBoxContainer.new()
	boss_abil_box.add_theme_constant_override("separation", 4)
	bv.add_child(boss_abil_box)
	for l: Label in [_labels["AssistHint"], _labels["BossPlanTitle"], _labels["BossPlan"]]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(BOSS_RECT.size.x - 44.0 if l != _labels["AssistHint"] else ASSIST_RECT.size.x - 44.0, 0.0)


## FWB37: the assist buttons ([FwBossModel.assist_rows]); `picked` = the class waiting for its wedge ("" = none).
func _show_assists(rows: Array, picked: String) -> void:
	assist_panel.visible = not rows.is_empty()
	for b in assist_buttons.values():
		(b as Button).queue_free()
	assist_buttons.clear()
	var wv: Dictionary = FwWheelSvg.glyphs()["WV"]
	var you := Color(String(wv["you"]))
	var dim := Color(String(wv["dim"]))
	var paper := Color(String(wv["paper"]))
	var ink := Color(String(wv["ink"]))
	for r: Dictionary in rows:
		var cls: String = String(r["cls"])
		var left: int = int(r["left"])
		var b := Button.new()
		b.name = "Assist_" + cls
		b.text = "%s   %s" % [FwBossModel.assist_name(cls), TextDb.mark("READY") if left > 0 else TextDb.mark("USED")]
		b.custom_minimum_size = Vector2(0, ASSIST_BTN_H)
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = left <= 0 or not bool(r["any"])
		b.tooltip_text = String(r["line"]) if String(r["why"]) == "" else "%s\n%s" % [String(r["line"]), FwBossModel.refusal_words(String(r["why"]))]
		b.add_theme_font_override("font", FwKit.font_for("Big Shoulders Stencil Display", 900))
		b.add_theme_font_size_override("font_size", ASSIST_BTN_FONT)
		for st: String in ["normal", "hover", "pressed", "disabled"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = you if (cls == picked or st == "hover") else Color(you, 0.0)
			if st == "disabled":
				sb.bg_color = Color(dim, 0.25)
			sb.border_color = paper if st != "disabled" else dim
			sb.set_border_width_all(4)
			b.add_theme_stylebox_override(st, sb)
		for c: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(c, ink if (cls == picked or c == "font_hover_color") else paper)
		b.add_theme_color_override("font_disabled_color", dim)
		b.pressed.connect(func() -> void:
			if not is_playing():
				assist_picked.emit(cls))
		assist_box.add_child(b)
		assist_buttons[cls] = b
	var hint: Label = _labels["AssistHint"]
	hint.text = TextDb.mark("Press one, then the wedge it goes on.") if picked == "" else FwBossModel.line_of(picked)


## FWB37: the boss panel ({} hides it): phase, the rules in force, where the seals fall, the five abilities.
func _show_boss(p: Dictionary) -> void:
	boss_panel.visible = not p.is_empty()
	if p.is_empty():
		return
	(_labels["BossTitle"] as Label).text = String(p["title"])
	var lines: Array = p["lines"]
	for k in 3:
		(_labels["BossLine%d" % k] as Label).text = String(lines[k]) if k < lines.size() else ""
	(_labels["BossPlan"] as Label).text = String(p["plan"])
	for c in boss_abil_box.get_children():
		c.queue_free()
	var wv: Dictionary = FwWheelSvg.glyphs()["WV"]
	for a: Dictionary in p["abilities"]:
		var l := Label.new()
		l.name = "Abil_" + String(a["id"])
		var on: bool = bool(a["on"])
		l.text = "%s   %s" % [String(a["name"]), TextDb.mark("ON") if on else (TextDb.mark("OFF  (SITE %s HELD)") % String(a["site"]))]
		l.tooltip_text = String(a["line"])
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		l.add_theme_font_override("font", FwKit.font_for("IBM Plex Mono", 600))
		l.add_theme_font_size_override("font_size", ABILITY_FONT)
		l.add_theme_color_override("font_color", Color(String(wv["paper"])) if on else Color(String(wv["dim"])))
		boss_abil_box.add_child(l)


## Call Down: draws the wheel model (FwWheelModel.from_fight); the generated layers and pen re-bake only what changed.
func show_wheel(model: Dictionary) -> void:
	wheel.build_model(model, "live")
	_tips.clear()
	for w: Dictionary in model.get("wedges", []):
		var tip: String = FwWheelModel.corp_change_words(w)
		if tip != "":
			_tips[int(w["slot"])] = tip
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
	send_button.disabled = _outcome != ""
	end_panel.visible = _outcome != ""
	_show_stamp()
	playback_finished.emit()


## Call Down: the panels' numbers. Keys: enemy_name, enemy_sub, enemy_sig, integrity, shields, energy, energy_max, hand
## ([{id, name, cost, kind, readings, playable}]), picked, legal_pos, reason, outcome ("win" / "lose" / ""), end_sub; FWB37: assists
## (FwBossModel.assist_rows), assist_picked (the class waiting for its wedge), boss (FwBossModel.boss_panel), marks (FwBossModel.marks).
func show_hud(d: Dictionary) -> void:
	(_labels["EnemyName"] as Label).text = String(d.get("enemy_name", ""))
	(_labels["EnemySub"] as Label).text = String(d.get("enemy_sub", ""))
	(_labels["EnemySig"] as Label).text = String(d.get("enemy_sig", ""))
	(_labels["Integrity"] as Label).text = str(int(d.get("integrity", 0)))
	(_labels["Energy"] as Label).text = TextDb.mark("ENERGY %d / %d") % [int(d.get("energy", 0)), int(d.get("energy_max", 0))]
	overlay.energy = int(d.get("energy", 0))
	overlay.energy_max = int(d.get("energy_max", 0))
	overlay.shields = int(d.get("shields", 0))
	overlay.legal_pos.assign(d.get("legal_pos", []))
	var mk: Dictionary = d.get("marks", {})
	overlay.bars.assign(mk.get("bars", []))
	overlay.outlined.assign(mk.get("outlined", []))
	overlay.sealed = mk.get("sealed", {})
	overlay.charge = mk.get("charge", {})
	_show_assists(d.get("assists", []), String(d.get("assist_picked", "")))
	_show_boss(d.get("boss", {}))
	reason_label.text = String(d.get("reason", ""))
	var outcome: String = String(d.get("outcome", ""))
	_outcome = outcome
	send_button.disabled = outcome != "" or is_playing()
	end_panel.visible = outcome != "" and not is_playing()
	_show_stamp()
	(_labels["EndSub"] as Label).text = String(d.get("end_sub", ""))
	overlay.queue_redraw()
	_show_hand(d.get("hand", []), int(d.get("picked", -1)))


## FWB19: the stamp plays once when the end shows (a fight that is not over, or a SEND IT still playing, shows none).
func _show_stamp() -> void:
	var word: String = "" if _outcome == "" else ("VICTORY" if _outcome == "win" else "DEFEAT")
	if word == "" or is_playing():
		end_stamp.clear()
		return
	if end_stamp.visible and end_stamp.word == word:
		return
	end_stamp.play(word, Motion.animating())


func _show_hand(hand: Array, picked: int) -> void:
	_hand.assign(hand)
	for c in hand_box.get_children():
		c.queue_free()
	for i in hand.size():
		var row: Dictionary = hand[i]
		var card := FwHandCard.new()
		card.name = "Card%d" % i
		var id: String = String(row["id"])
		card.setup(i, id, String(row["name"]), int(row["cost"]), String(row.get("kind", "")), PackedStringArray(row.get("readings", [])),
				i == picked, bool(row.get("playable", true)), _faces.get(id) as Texture2D)
		card.pressed.connect(func(h: int) -> void:
			if not is_playing():
				card_picked.emit(h))
		hand_box.add_child(card)
		card.sync_hover.call_deferred()
	for row: Dictionary in hand:
		var id: String = String(row["id"])
		if _faces.has(id):
			continue
		_faces[id] = null
		if FwKit.card(id).is_empty() or FwKit.json("vector/%s/layers.json" % id).is_empty():
			continue   # no kit art: the placeholder face stays
		var tex: Texture2D = await FwCardView.baked_texture(self, id)
		_faces[id] = tex
		_apply_face(id, tex)   # FWB20: always the hand shown NOW; a newer hand no longer drops the bakes still waiting


## FWB20: gives a baked face to every card of the current hand with that id. (A stale-hand `return` after the first await left the
## ids behind it in the loop marked "tried" with no face, and the new hand never baked them: the plain RANGE placeholder.)
func _apply_face(id: String, tex: Texture2D) -> void:
	if tex == null:
		return
	for c in hand_box.get_children():
		var hc := c as FwHandCard
		if hc != null and hc.card_id == id and not hc.is_queued_for_deletion():
			hc.face = tex
			hc.queue_redraw()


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
			frame.tooltip_text = String(_tips.get(hp, ""))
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
	if k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER:
		send_it_pressed.emit()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_ESCAPE:
		card_picked.emit(-1)
		get_viewport().set_input_as_handled()
	elif k.keycode >= KEY_1 and k.keycode <= KEY_9:
		number_key.emit(int(k.keycode - KEY_1), overlay.pos_at(frame_mouse(), true))
		get_viewport().set_input_as_handled()
