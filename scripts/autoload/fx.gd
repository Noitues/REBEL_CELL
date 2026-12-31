extends CanvasLayer
## Fx autoload: the screen-space effects layer shared by every scene (STYLE_GUIDE 5-6,
## GDD 9.4-9.6). Scanlines + flicker + chromatic aberration overlay, the Heat distortion
## pulse, screen flashes through the FlashLimiter, short freeze frames and the jack-in /
## jack-out transition. Reduce-effects switches every animated effect off; the flash
## limiter never lets more than 3 flashes through per second.

const SCANLINE_SHADER := preload("res://shaders/scanline.gdshader")
const DISTORTION_SHADER := preload("res://shaders/distortion.gdshader")
const JACK_SHADER := preload("res://shaders/jack_cover.gdshader")
## ANIM-5 (4.1): the node group a scene puts its deck CRT in (the point jack in pushes
## into and jack out pulls out of); the screen's centre when none shows.
const JACK_FOCUS_GROUP := &"jack_focus"
## ANIM-R1 M8: a scene that builds its arriving screen over several frames (a city map to
## bake and frame) says when it is ready with this method (-> bool); the jack cover stays
## opaque until then (at most `jack_arrival_wait`).
const ARRIVAL_READY_METHOD := &"arrival_ready"
const SCANLINE_MOTION := &"jack_scanlines"
## ANIM-R1 M3: the jack's arrival (the reveal half) has an entry of its own.
const ARRIVE_MOTION := &"jack_arrive"
## ANIM-R1 M8: the most the jack cover waits, opaque, for the arriving screen to be built
## and framed (its duration, seconds).
const ARRIVAL_WAIT_MOTION := &"jack_arrival_wait"

var scanlines: ColorRect
var distortion: ColorRect
var flash_rect: ColorRect
var transition_rect: ColorRect
## ANIM-5: the jack cover (dissolve to the wireframe city, rolling scanlines).
var jack_cover: ColorRect
## Heat pulses played (one per threshold crossing; tests read this).
var heat_pulses: int = 0
var _jacking: bool = false
var _cover_opaque: bool = false
## Plan 1 M9: the jack cover starts to lift (the arriving screen shows from here): a page that
## entered under the opaque cover plays its entrance now, where it can be seen.
signal cover_lifting
var limiter := FlashLimiter.new(3)
var fps_label: Label
var saved_label: Label
## Timestamps of flashes actually shown (tests read this).
var flashes_shown: Array[float] = []
var _pulse_tween: Tween
var _frozen: bool = false
## ANIM-R2 R3: the jack's input blocker, kept last under the root (first in the input order).
var input_gate: JackInputGate
## ART-7 3B: the netrun jack along a link (`jack_in_link`).
var jack_link: JackSequence
## The edge between two screens that plays or played last (`cross`; docs/storyboards/SHARED.md).
var edge: EdgeLayer
## ANIM-R2 R5: "CONNECTING TO <place>" and its progress mark on the cover while the arriving
## screen builds (the wait was ~3 s of an empty tunnel with no words).
var connect_label: Label
var connect_bar: ColorRect
var connect_fill: ColorRect
## The place the running jack connects to (translated; "" = none named).
var _destination: String = ""
const CONNECT_MOTION := &"jack_connect"
const DISSOLVE_MOTION := &"jack_dissolve"
## ANIM-R3 B5: a second line under CONNECTING TO <place> ("RAID INCOMING" over the corporation when
## the run opens on a raid interlude; "" for none), translated by the caller.
var _note: String = ""
## ANIM-R4 H11a: the note is a stamp of its own under the bar: large amber lettering in a
## ruled box, tilted like a rubber stamp, held at least `raid_incoming_hold` (a raid naming
## its corporation must be read, not glimpsed). Lettering at text scale 1.0, tilt (degrees),
## ruling width and padding (px).
var note_label: Label
const NOTE_MOTION := &"raid_incoming_hold"
const NOTE_FONT := 34
const NOTE_TILT := -4.0
const NOTE_RULE := 4
const NOTE_PAD := 14
## The CONNECTING line's lettering at text scale 1.0 and the bar's height and gap (px).
## M14 12Q-WORDS (lint L65): on the type scale (title step; it was 20, off the scale).
const CONNECT_FONT := UiTheme.TITLE
const CONNECT_BAR_H := 4.0
const CONNECT_GAP := 12.0
## ANIM-R6 B13: the destination's own line under CONNECTING TO: large, bright, with the
## Site's tier icon (it was the end of a small dim teal line): its lettering at text scale
## 1.0 (px), the icon's side as a share of the lettering, the gap between them (px), and
## the least room it keeps off the screen's sides (px).
var connect_dest: Label
var connect_site: JackSiteIcon
const CONNECT_DEST_FONT := 44
const CONNECT_ICON_SHARE := 1.5
const CONNECT_ICON_GAP := 14.0
const CONNECT_DEST_MARGIN := 24.0
## The Site's tier the running jack connects to (0: none shown).
var _destination_tier: int = 0


func _ready() -> void:
	layer = 100
	# ART-0 E2: the shader global first, before any material on rc_common is built or drawn.
	_apply_shader_global()
	scanlines = _full_rect(Color.WHITE)
	scanlines.material = ShaderMaterial.new()
	scanlines.material.shader = SCANLINE_SHADER
	# The CRT look lives on the city and terminal glass (their own shaders); screen-wide
	# only a faint vignette and a whisper of flicker remain, so paper stays clean.
	scanlines.material.set_shader_parameter("scanline_strength", 0.0)
	scanlines.material.set_shader_parameter("aberration", 0.0)
	scanlines.material.set_shader_parameter("flicker_strength", 0.01)
	scanlines.material.set_shader_parameter("vignette", 0.18)
	distortion = _full_rect(Color.WHITE)
	distortion.material = ShaderMaterial.new()
	distortion.material.shader = DISTORTION_SHADER
	distortion.material.set_shader_parameter("intensity", 0.0)
	distortion.visible = false
	flash_rect = _full_rect(Color(1, 1, 1, 0))
	edge = EdgeLayer.new()
	add_child(edge)
	jack_cover = _full_rect(Color.WHITE)
	jack_cover.material = ShaderMaterial.new()
	jack_cover.material.shader = JACK_SHADER
	jack_cover.visible = false
	transition_rect = _full_rect(Color(0, 0, 0, 0))
	# ART-7 3B: the netrun jack along a link (under the CONNECTING words).
	jack_link = JackSequence.new()
	add_child(jack_link)
	connect_label = Label.new()
	connect_label.name = "JackConnecting"
	connect_label.add_theme_font_override("font", Palette.mono())
	connect_label.add_theme_color_override("font_color", Palette.NET_CYAN)
	connect_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	connect_label.add_theme_constant_override("outline_size", 6)
	connect_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	connect_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	connect_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	connect_label.visible = false
	add_child(connect_label)
	connect_dest = Label.new()
	connect_dest.name = "JackDestination"
	connect_dest.add_theme_font_override("font", Palette.display())
	connect_dest.add_theme_color_override("font_color", Palette.PAPER)
	connect_dest.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	connect_dest.add_theme_constant_override("outline_size", 8)
	connect_dest.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	connect_dest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	connect_dest.visible = false
	add_child(connect_dest)
	connect_site = JackSiteIcon.new()
	connect_site.name = "JackSiteIcon"
	connect_site.visible = false
	add_child(connect_site)
	note_label = Label.new()
	note_label.name = "JackRaidNote"
	note_label.add_theme_font_override("font", Palette.display())
	note_label.add_theme_color_override("font_color", Palette.CRT_AMBER)
	note_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	note_label.add_theme_constant_override("outline_size", 6)
	var ruled := StyleBoxFlat.new()
	ruled.bg_color = Color(Palette.NIGHT_SKY, 0.9)
	ruled.border_color = Palette.CRT_AMBER
	ruled.set_border_width_all(NOTE_RULE)
	ruled.set_content_margin_all(NOTE_PAD)
	note_label.add_theme_stylebox_override("normal", ruled)
	note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	note_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note_label.visible = false
	add_child(note_label)
	connect_bar = ColorRect.new()
	connect_bar.color = Color(Palette.NET_CYAN, 0.25)
	connect_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	connect_bar.visible = false
	add_child(connect_bar)
	connect_fill = ColorRect.new()
	connect_fill.color = Palette.NET_CYAN
	connect_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	connect_bar.add_child(connect_fill)
	add_child(edge.carries)
	fps_label = Label.new()
	fps_label.add_theme_font_override("font", Palette.mono())
	fps_label.add_theme_font_size_override("font_size", 12)
	fps_label.add_theme_color_override("font_color", Palette.CELL_ACID)
	fps_label.position = Vector2(1180, 4)
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_label.visible = false
	add_child(fps_label)
	saved_label = Label.new()
	saved_label.add_theme_font_override("font", HudSkin.mono())
	saved_label.add_theme_font_size_override("font_size", SAVED_FONT)
	# NA-25b r6 (art-pass A-054): SAVED is a system toast in the Cell's CRT medium (navy glass, cyan edge, Share Tech Mono, typed on),
	# never a bare pink word on the world.
	var glass := StyleBoxFlat.new()
	glass.bg_color = PaletteSkins.chrome(HudSkin.TERMINAL_BG)
	glass.border_color = PaletteSkins.chrome(HudSkin.TERMINAL_EDGE)
	glass.set_border_width_all(2)
	glass.content_margin_left = 14.0
	glass.content_margin_right = 14.0
	glass.content_margin_top = 6.0
	glass.content_margin_bottom = 6.0
	saved_label.add_theme_stylebox_override("normal", glass)
	saved_label.add_theme_color_override("font_color", HudSkin.TERMINAL_TEXT)
	# H24 S4: translated when shown (show_saved), shown as given.
	saved_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	saved_label.text = tr("SAVED")
	saved_label.position = Vector2(1200, 690)
	saved_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	saved_label.modulate.a = 0.0
	add_child(saved_label)
	if has_node("/root/SignalBus"):
		get_node("/root/SignalBus").save_completed.connect(func(_path: String) -> void: show_saved())
		get_node("/root/SignalBus").save_failed.connect(func(_path: String, _error: int) -> void: show_saved(true))
	Settings.changed.connect(apply_settings)
	apply_settings()
	input_gate = JackInputGate.new()
	get_tree().root.add_child.call_deferred(input_gate)
	_warm_materials()


## ANIM-R3 B1: the jack cover's and the Heat distortion's shaders are drawn once, invisibly
## (the cover at progress 0 draws nothing; the distortion at intensity 0 changes nothing),
## for WARM_FRAMES frames at start, so the first jack does not compile them in its first
## frame (a 70-92 ms hitch as the cover started).
func _warm_materials() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_set_cover(0.0, 0.0)
	jack_cover.visible = true
	distortion.visible = true
	edge.visible = true
	_warm_left = WARM_FRAMES
	get_tree().process_frame.connect(_warm_step)


const WARM_FRAMES := 2
var _warm_left: int = 0


func _warm_step() -> void:
	_warm_left -= 1
	if _warm_left > 0:
		return
	get_tree().process_frame.disconnect(_warm_step)
	if not _jacking:
		jack_cover.visible = false
	if not edge.running():
		edge.visible = false
	if _pulse_tween == null or not _pulse_tween.is_valid():
		distortion.visible = false


## Lets the Motion kit's table go before the engine checks for leaked resources at exit.
## ANIM-R2 R10: the city bakes too (running builds stopped and joined, their painters and
## viewports freed, every baked texture let go while the renderer still runs).
## ANIM-R5 P17: and every resource a script's static variable caches (fonts, the terminal
## material, the chevron), so none is freed with its script after the servers are gone.
func _exit_tree() -> void:
	CityBakeCache.shutdown()
	Motion.use_config(null)
	Palette.release_fonts()
	UiTheme.release()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		CityBakeCache.shutdown()


func _process(_delta: float) -> void:
	if (_jacking or edge.running()) and input_gate != null:
		input_gate.stay_last()
	if fps_label.visible:
		fps_label.text = "%d fps" % Engine.get_frames_per_second()
	# H24 S7: while the stamp shows, it follows the layout (a page built after the save,
	# a pad prompt row appearing) and never sits on a control.
	if _saved_live and saved_label.modulate.a > 0.0:
		place_saved(saved_screen)
	elif _saved_live and (_saved_tween == null or not _saved_tween.is_valid()):
		_saved_live = false


## Autosave indicator (gap analysis 2.5): a marker "SAVED" that fades out, placed where it
## covers no control (H23 S1: in the bottom-right corner it sat on the raid's Back to HQ and
## the route legend). H24 S7: placed a frame later, once the page the save came from has
## laid out (a save runs before its new page is built, so the stamp was placed on the old
## page's geometry: over the Daemons button after a new campaign), and placed again every
## frame while it shows. Holds and fades per the `saved_stamp` motion entry
## (Animation pass). `failed`: it says NOT SAVED, in HARM; a save that works while that stands (the profile's, right after the
## campaign's) does not wipe it away.
func show_saved(failed: bool = false) -> void:
	if not failed and saved_failed and (_saved_waits or saved_showing() or (saved_held and saved_queued)):
		return
	saved_failed = failed
	if saved_held:
		saved_queued = true  # NA-25b r5: the jack-in transition owns the screen; the stamp waits for the hub to burn open
		return
	saved_label.text = SAVED_PROMPT + ("NOT SAVED" if failed else tr("SAVED"))
	saved_label.visible_characters = -1
	saved_label.modulate.a = 0.0
	_saved_look()
	if _saved_tween != null and _saved_tween.is_valid():
		_saved_tween.kill()
	_saved_live = false
	_saved_waits = true
	await get_tree().process_frame
	_saved_waits = false
	if saved_held:  # a jack transition began while this waited a frame: it queues like a save that came in during it
		saved_queued = true
		return
	saved_shown += 1
	# ANIM-R1: two saves in one frame each got here; the first one's fade must not outlive
	# the second's (it kept fading the new stamp).
	if _saved_tween != null and _saved_tween.is_valid():
		_saved_tween.kill()
	place_saved(saved_screen)
	saved_label.modulate.a = 1.0
	# Animation pass ANIM-6: the stamp stamps down (`saved_stamp_in`) before it holds and fades.
	saved_label.pivot_offset = saved_label.size * 0.5
	saved_label.scale = Vector2.ONE * (Motion.amplitude(&"saved_stamp_in") if Motion.live(&"saved_stamp_in") else 1.0)
	Motion.run(&"saved_stamp_in", saved_label, ^"scale", Vector2.ONE)
	_saved_live = true
	if Motion.live(&"crt_type_on"):  # typed on like every system line
		saved_label.visible_characters = 0
		var type_s := Motion.seconds(&"crt_type_on") * float(saved_label.text.length())
		create_tween().tween_property(saved_label, "visible_characters", saved_label.text.length(), type_s)
	var e := Motion.entry(&"saved_stamp")
	_saved_tween = create_tween()
	if Motion.live(&"saved_stamp") and not HighContrast.on():
		_saved_tween.tween_property(saved_label, "modulate:a", 0.0, Motion.seconds(&"saved_stamp")).set_delay(Motion.delay_of(&"saved_stamp")).set_ease(e.ease).set_trans(e.trans)
	else:
		# ANIM-R1 M3: no fade when the entry is off (or no motion plays): the stamp shows
		# still for its hold and fade time, then goes at once. M14 12Q-ACCESS (L80): high
		# contrast too: a fading stamp passed through 1.1:1 (readable or not shown).
		_saved_tween.tween_interval(Motion.delay_of(&"saved_stamp") + Motion.seconds(&"saved_stamp"))
		_saved_tween.tween_callback(func() -> void: saved_label.modulate.a = 0.0)


## M14 12Q-ACCESS (L80): the stamp's lettering for the current settings: the Cell's pink on its
## dark keyline, or under high contrast the high-contrast text white on an opaque BG keyline at
## least HighContrast.outline_px thick (the pink, lifted to 7:1 on black, read 4.3:1 on the city).
func _saved_look() -> void:
	var hc := HighContrast.on()
	saved_label.add_theme_color_override("font_color", HighContrast.TEXT if hc else (Palette.HARM if saved_failed else HudSkin.TERMINAL_TEXT))


## The stamp is up and follows the layout (H24 S7), and its fade.
var _saved_live: bool = false
var _saved_tween: Tween = null
## The screen rect the stamp keeps to (empty: the viewport; tests set the 1280x720 page).
var saved_screen: Rect2 = Rect2()
## The process frame the stamp was last placed on (tests).
var saved_placed_frame: int = -1


## NA-25b r5 (art-pass A-037): holds the SAVED stamp for the whole jack transition (`on` true), hiding one already up; releasing it
## (`on` false) shows the stamp once if a save came in meanwhile.
func hold_saved(on: bool) -> void:
	var was := saved_held
	saved_held = on
	if on:
		if _saved_tween != null and _saved_tween.is_valid():
			_saved_tween.kill()
		saved_label.modulate.a = 0.0
		_saved_live = false
	elif was and saved_queued:
		saved_queued = false
		show_saved(saved_failed)


## True while a jack transition holds the stamp, and whether a save is waiting behind it.
var saved_held: bool = false
var saved_queued: bool = false
## Whether the stamp (up, or waiting) says NOT SAVED, and whether it waits for the page to lay out.
var saved_failed: bool = false
var _saved_waits: bool = false
## How many times the stamp has been put up (tests).
var saved_shown: int = 0


## Whether the SAVED stamp is on screen now (tests).
func saved_showing() -> bool:
	return saved_label.modulate.a > 0.0


## The SAVED stamp's lettering at text scale 1.0 and its margin from the screen edge (px).
## M14 12Q-WORDS (lint L65): on the type scale (title step; it was 20, off the scale).
const SAVED_FONT := UiTheme.TITLE
## NA-25b r6: the CRT toast's prompt (the system lines carry ">" prompts).
const SAVED_PROMPT := "> "
const SAVED_MARGIN := 8.0
## Step between the spots tried along the screen's edges (px).
const SAVED_STEP := 24.0
## ANIM-R1 M15: the largest screen side the spot search walks (px).
const SAVED_SCREEN_MAX := 16384.0


## Puts the SAVED stamp at the first spot of `screen` (the viewport when empty) that
## covers no control on screen: along the bottom edge right to left, then the top edge,
## then the left and right edges; the least covered spot when none is clear. Returns its
## rect.
func place_saved(screen: Rect2 = Rect2()) -> Rect2:
	if not screen.has_area():
		screen = get_viewport().get_visible_rect()
	var fs := UiTheme.font_px(SAVED_FONT)
	saved_label.add_theme_font_size_override("font_size", fs)
	saved_label.size = Vector2.ZERO
	var own := saved_label.get_combined_minimum_size()
	var spot := saved_spot(own, screen, avoid_rects(get_tree().root))
	saved_label.position = spot
	saved_label.size = own
	saved_placed_frame = Engine.get_process_frames()
	return Rect2(spot, own)


## The first spot for a `stamp`-sized rect in `screen` that meets none of `avoid` (see
## place_saved); pure, for tests.
static func saved_spot(stamp: Vector2, screen: Rect2, avoid: Array[Rect2]) -> Vector2:
	var inner := screen.grow(-SAVED_MARGIN)
	var right := inner.end.x - stamp.x
	var bottom := inner.end.y - stamp.y
	# ANIM-R1 M15: a measure that is not finite (or a screen far too big) never loops.
	if not (is_finite(right) and is_finite(bottom) and is_finite(inner.position.x) and is_finite(inner.position.y)) 			or inner.size.x > SAVED_SCREEN_MAX or inner.size.y > SAVED_SCREEN_MAX:
		return Vector2(right, bottom) if is_finite(right) and is_finite(bottom) else Vector2.ZERO
	var spots: Array[Vector2] = []
	var x := right
	while x >= inner.position.x:
		spots.append(Vector2(x, bottom))
		x -= SAVED_STEP
	x = right
	while x >= inner.position.x:
		spots.append(Vector2(x, inner.position.y))
		x -= SAVED_STEP
	var y := bottom
	while y >= inner.position.y:
		spots.append(Vector2(inner.position.x, y))
		spots.append(Vector2(right, y))
		y -= SAVED_STEP
	var best := Vector2(right, bottom)
	var best_hits := INF
	for at in spots:
		var r := Rect2(at, stamp)
		var hits := 0.0
		for a in avoid:
			if r.intersects(a):
				hits += r.intersection(a).get_area() + 1.0
		if hits < best_hits:
			best_hits = hits
			best = at
			if hits == 0.0:
				break
	# ANIM-R3 B13: when every spot along the edges covers something, a grid over the whole
	# screen (SAVED_INNER_STEP apart) is tried too: at 1.0 the least covered edge spot was
	# over UNDO.
	if best_hits > 0.0:
		var gy := bottom
		while gy >= inner.position.y and best_hits > 0.0:
			var gx := right
			while gx >= inner.position.x:
				var r := Rect2(Vector2(gx, gy), stamp)
				var hits := 0.0
				for a in avoid:
					if r.intersects(a):
						hits += r.intersection(a).get_area() + 1.0
				if hits < best_hits:
					best_hits = hits
					best = Vector2(gx, gy)
					if hits == 0.0:
						break
				gx -= SAVED_INNER_STEP
			gy -= SAVED_INNER_STEP
	return best


## B5: the room the stamp keeps from a sticker's control rect (px at text scale 1.0).
const SAVED_STICKER_CLEAR := 16.0
## B5c (art director): every sticker on a page stays this far inside the screen's edges (px at text scale 1.0): a
## sticker that touches an edge reads as cut off. Pages keep their content inside `sticker_safe_rect`.
const STICKER_SAFE_MARGIN := 24.0


## B5c: the sticker safe margin now (px; it grows with the text).
static func sticker_margin() -> float:
	return STICKER_SAFE_MARGIN * Settings.text_scale


## B5c: the part of `screen` a sticker may stand in (the screen less the safe margin on every side).
static func sticker_safe_rect(screen: Rect2) -> Rect2:
	return screen.grow(-sticker_margin())


## B5c: whether `c` is a sticker (a verb or title on vinyl), not a sticker's own inner art.
static func is_sticker(c: Node) -> bool:
	if c is VerbSticker or c is HoloSticker or c is VinylButton or c is SendItSticker or c is RaidSticker or c is HudNameSticker:
		return true
	if c is VinylSticker:
		var p := c.get_parent()
		return not (p is VerbSticker or p is HoloSticker or p is VinylButton or p is SendItSticker or p is RaidSticker or p is HudNameSticker)
	return false


## B5c: the top bar's own title sticker is the bar's chrome (it sits in the bar's band, which is the screen's top
## edge by design), not a sticker on the page: the safe margin is the pages'.
static func _in_top_bar(c: Node) -> bool:
	var p := c.get_parent()
	while p != null:
		if p is HudBar:
			return true
		p = p.get_parent()
	return false


## B5c: a sticker's rect on screen (its vinyl body for a bare VinylSticker; else its control rect), clipped to the
## scroll views above it (the part shown; empty when scrolled away).
static func sticker_rect(c: Control) -> Rect2:
	if c is VinylSticker:
		var v := c as VinylSticker
		var xf := v.get_global_transform()
		var r := Rect2(xf * v.body_rect.position, v.body_rect.size * xf.get_scale()) if v.body_rect.has_area() else v.get_global_rect()
		return _clip_to_scrolls(c, r)
	return _shown_rect(c)


## B5c: the stickers under `root` shown on screen that leave the safe rect of `screen` ([name, rect] pairs).
static func stickers_outside_safe(root: Node, screen: Rect2) -> Array:
	var out: Array = []
	var safe := sticker_safe_rect(screen).grow(0.5)
	for n in root.find_children("*", "Control", true, false):
		var c := n as Control
		if not is_sticker(c) or not c.is_visible_in_tree() or _in_top_bar(c):
			continue
		var r := sticker_rect(c)
		if r.has_area() and not safe.encloses(r):
			out.append([String(c.name), r])
	return out
## ANIM-R3 B13: the step of the whole-screen grid tried after the edges (px).
const SAVED_INNER_STEP := 40.0
## M14 12Q-MENUS: meta on a control the SAVED stamp never covers though it is no button (a pad prompt pair).
const META_SAVED_AVOID := &"saved_avoid"


## Screen rects of the controls on screen under `root` the stamp must not cover: usable
## buttons, fields and sliders, map legends and the raid's Speed / Skip strip (as far as a
## scroll view shows them).
func avoid_rects(root: Node) -> Array[Rect2]:
	var out: Array[Rect2] = []
	_collect_avoid(root, out)
	for p in get_tree().get_nodes_in_group(PanelLayer.GROUP):
		if (p as PanelLayer).tabs.is_visible_in_tree():
			out.append(PanelLayer.LOOK.tabs_at)
	return out


func _collect_avoid(node: Node, out: Array[Rect2]) -> void:
	for child in node.get_children():
		if child == self or child == saved_label:
			continue
		if child is CanvasItem and not (child as CanvasItem).visible:
			continue
		if child is Control:
			var c := child as Control
			var usable := (c is BaseButton and c.mouse_filter != Control.MOUSE_FILTER_IGNORE) or c is LineEdit or (c is Range and not (c is ScrollBar))
			if c is HudBar:
				# PT-003 fix 6: the whole bar (its Heat gauge and every header line), not just its title and tags:
				# the stamp sat on the Heat gauge.
				var bar := _shown_rect(c)
				if bar.has_area():
					out.append(bar)
				# ANIM-R3 B13: the screen's title (at 1.6 SAVED landed on "CITY GRID").
				var tb: Control = (c as HudBar).title_box
				if tb != null and tb.is_visible_in_tree():
					out.append(tb.get_global_rect())
			if c is Label and c.name == &"TerminalTitle":
				# ANIM-R3 B13: and the windows' titles.
				out.append(_shown_rect(c.get_parent() as Control))
			if c is HudStats:
				# ANIM-R1 M12: the top bar's tags carry numbers (at 1.6 the stamp sat on CREW).
				var xf := c.get_global_transform()
				for r: Rect2 in (c as HudStats).tag_rects():
					out.append(Rect2(xf * r.position, r.size * xf.get_scale()))
				# ANIM-R2 R13: and its captions (at 1.6 SAVED sat on CAMPAIGN).
				var caps: Variant = c.get("_caption_rects")
				if caps is Array:
					for r: Rect2 in caps:
						out.append(Rect2(xf * r.position, r.size * xf.get_scale()))
			# ART-3 6w: and the raid's Speed / Skip strip (its keys are drawn, greyed in setup, not
			# buttons: SAVED landed on SKIP).
			# S-COMBAT-HUD (parity CMB-08): and the fight's RAM panel and name sticker (SAVED sat inside
			# the RAM plate).
			# M14 12Q-MENUS (QA matrix P3: SAVED sat on the title's ON AIR ticker and on a page's "back" prompt): and
			# the ticker and every pad prompt pair (PadPrompts.make_pair marks them META_SAVED_AVOID).
			if usable or c is MapLegend or c is RouteLegend or c is PadPrompts or c is RaidSpeedStrip or c is RamBar or c is HudNameSticker \
					or c is OnAirTicker or c.has_meta(META_SAVED_AVOID):
				var r := _shown_rect(c)
				if c is MapLegend and c.top_level:
					# G2R-7: a top-level key (the raid setup's, in the top bar) is not under its page's scroll and draws
					# as its folded chip: that chip's rect, not the scroll-clipped one.
					r = Rect2(c.global_position, (c as MapLegend).fit_size())
				if r.has_area():
					# B5 (art director, D8): a sticker's die-cut border, shadow and tilt reach past its control rect
					# (SAVED sat against CONTINUE): the stamp keeps a sticker's clearance from it.
					if c is HoloSticker or c is VerbSticker or c is MapLegend:  # G2R-7: the MAP KEY chip too (its border and glow reach past the control)
						r = r.grow(SAVED_STICKER_CLEAR * Settings.text_scale)
					out.append(r)
				if usable:
					continue
		_collect_avoid(child, out)


## `c`'s rect clipped to the scroll views above it (the part on screen).
static func _shown_rect(c: Control) -> Rect2:
	return _clip_to_scrolls(c, c.get_global_rect())


## `r` (global) clipped to the scroll views above `c`.
static func _clip_to_scrolls(c: Control, r: Rect2) -> Rect2:
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			r = r.intersection((p as Control).get_global_rect())
		p = p.get_parent()
	return r


func _full_rect(color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(r)
	return r


## Reduce-effects disables scanlines, flicker, chromatic aberration and the distortion
## pulse everywhere; the flash limiter follows its own setting.
func apply_settings() -> void:
	scanlines.visible = not Settings.reduce_effects
	if Settings.reduce_effects:
		distortion.visible = false
		distortion.material.set_shader_parameter("intensity", 0.0)
		if _pulse_tween != null and _pulse_tween.is_valid():
			_pulse_tween.kill()
	limiter.enabled = Settings.flash_limiter
	fps_label.visible = Settings.show_fps
	_apply_shader_global()


## ART-0 E2 (ported from art-pass 290ae4c, W6 item 1): the shader library's one
## reduce-effects control, the global shader uniform every shader reads through
## `shaders/lib/rc_common.gdshaderinc` (registered in project.godot [shader_globals]): 1.0
## under reduce effects, 0.0 otherwise. Set first thing in _ready (before any material is
## drawn, -s tool scripts included: they get the autoloads too) and on every Settings change.
const REDUCE_GLOBAL := &"reduce_effects"
## The value last sent to REDUCE_GLOBAL (tests read it: the headless renderer keeps none).
var shader_reduce: float = -1.0


func _apply_shader_global() -> void:
	shader_reduce = 1.0 if Settings.reduce_effects else 0.0
	RenderingServer.global_shader_parameter_set(REDUCE_GLOBAL, shader_reduce)


func effects_enabled() -> bool:
	return not Settings.reduce_effects


## A full-screen flash: T4 only (ART_BIBLE v2 5.3; ART-0 E, ported from art-pass W6). No
## full-screen colour flash below T4: a call with a lower `tier` (the default, so a caller
## must say VfxTier.T4) is refused and counted in `refused_flashes`, with a warning in debug
## builds; a moment below T4 flashes its own region instead (CombatFxLayer.wheel_burst,
## request_flash). A negative strength or seconds takes the `screen_flash` motion entry's
## amplitude/duration; strength and seconds are held to T4's limits (a white flash at most
## 40%). The one limiter (<= 3 flashes a second) governs it. ANIM-R6 D8: never under reduce
## effects, and not when it takes `screen_flash`'s numbers and that entry is switched off.
## Returns whether it was shown.
func flash(color: Color = Color.WHITE, strength: float = -1.0, seconds: float = -1.0, tier: int = VfxTier.T3) -> bool:
	if not VfxTier.allows_full_screen(tier):
		refused_flashes += 1
		if OS.is_debug_build():
			push_warning("Fx.flash: a full-screen flash needs tier T4 (ART_BIBLE 5.3); refused at %s." % VfxTier.NAMES[clampi(tier, 0, VfxTier.COUNT - 1)])
		return false
	if not effects_enabled():
		return false
	if (strength < 0.0 or seconds < 0.0) and not Motion.switched_on(&"screen_flash"):
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if not limiter.request(now):
		return false
	if strength < 0.0:
		strength = Motion.amplitude(&"screen_flash")
	if seconds < 0.0:
		seconds = Motion.seconds(&"screen_flash")
	strength = VfxTier.clamp_alpha(tier, strength)
	seconds = VfxTier.clamp_seconds(tier, seconds)
	flashes_shown.append(now)
	flash_rect.color = Color(color, strength)
	var tw := create_tween()
	tw.tween_property(flash_rect, "color:a", 0.0, seconds)
	return true


## Full-screen flashes refused for their tier (tests read this).
var refused_flashes: int = 0


## A local flash (a wheel's burst, a disc on a breaking wheel) asks here before it draws
## (ART_BIBLE v2 5.3; ported from art-pass W6): nothing under reduce effects, and the one
## limiter (<= 3 flashes a second) governs local and full-screen flashes alike. Records it
## in `flashes_shown` when it may show. Returns whether it may.
func request_flash() -> bool:
	if not effects_enabled():
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if not limiter.request(now):
		return false
	flashes_shown.append(now)
	return true


## The shake (px) motion entry `id` may use: its amplitude held to its tier's limit (none
## below T2, 2 px at T2, 4 px at T3, none at T4); 0 under reduce effects.
func shake_px(id: StringName) -> float:
	if not effects_enabled():
		return 0.0
	return Motion.shake_px(id)


## Heat threshold distortion pulse (GDD 9.4): pulses, never stays on. Rises for
## `heat_pulse_rise`'s share of the time to the `heat_pulse` entry's amplitude, then falls; a
## negative `seconds` takes the entry's duration. ANIM-5 (4.12): one per threshold
## crossing (HeatPoster calls it through `heat_pulse_at`). Counted in `heat_pulses` even
## under reduce effects (nothing shows then). ANIM-R3 B9: the corporate wireframe creep
## (`net_creep`) is gone; ANIM-R2 R8 had stopped every caller from asking for it.
func heat_pulse(seconds: float = -1.0) -> void:
	heat_pulses += 1
	if not effects_enabled():
		return
	# ANIM-R1 M3: an entry switched off (or headless) is its end state at once: no pulse.
	if not Motion.live(&"heat_pulse"):
		return
	if seconds < 0.0:
		seconds = Motion.seconds(&"heat_pulse")
	var peak := Motion.amplitude(&"heat_pulse")
	var rise := Motion.amplitude(PULSE_RISE_MOTION)
	distortion.visible = true
	distortion.material.set_shader_parameter("intensity", 0.0)
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_pulse_tween = create_tween()
	_pulse_tween.tween_method(func(v: float) -> void: distortion.material.set_shader_parameter("intensity", v), 0.0, peak, seconds * rise)
	_pulse_tween.tween_method(func(v: float) -> void: distortion.material.set_shader_parameter("intensity", v), peak, 0.0, seconds * (1.0 - rise))
	_pulse_tween.tween_callback(func() -> void:
		distortion.visible = false
		distortion.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT))


## ANIM-R2 R8: a Heat crossing's distortion, local: only round `rect` (viewport px, grown
## by HEAT_PULSE_MARGIN; the whole screen when empty) and over `heat_pulse`'s duration (at
## most 0.3 s). No corporate creep: the full-screen wireframe lingered and read as a
## display fault. Counted in `heat_pulses` like `heat_pulse`.
func heat_pulse_at(rect: Rect2, seconds: float = -1.0) -> void:
	if rect.has_area():
		distortion.set_anchors_preset(Control.PRESET_TOP_LEFT)
		var r := rect.grow(HEAT_PULSE_MARGIN)
		distortion.position = r.position
		distortion.size = r.size
	else:
		distortion.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	heat_pulse(seconds)


## ANIM-R2 R8: how far past the poster its distortion reaches (px).
const HEAT_PULSE_MARGIN := 24.0


## Freezes time for `frames` frames (Perfect hit feel); a negative count takes the
## `hit_freeze` motion entry's amplitude. No-op under reduce-effects.
func freeze_frames(frames: int = -1) -> void:
	if frames < 0:
		frames = roundi(Motion.amplitude(&"hit_freeze"))
	# ART-0 E (ported from art-pass W6): the hit-stop is held to the entry's tier.
	frames = VfxTier.clamp_hit_stop(VfxTier.of(&"hit_freeze"), frames)
	if not effects_enabled() or _frozen or frames <= 0:
		return
	_frozen = true
	Engine.time_scale = 0.001
	for i in frames:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	_frozen = false


## Jack in (STYLE_GUIDE 5, ANIM-5 4.1): the camera pushes into the deck CRT (the scene
## scales up about its `jack_focus` node) while the screen dissolves, cell by cell from the
## CRT outward, into the wireframe city with scanlines rolling; `on_switch` runs when the
## cover is opaque (the scene change), then the net arrives as the cover clears. Jack out
## reverses it: the net pulls back into the dissolve and the HQ comes out of the CRT.
## Timing from the `jack_in` / `jack_out` entries (a negative `seconds` takes the entry's
## duration; amplitude = the push zoom). No frame shows both scenes: the old one is only
## ever under a partial cover before the switch, the new one only after it. Reduce
## effects: one short fade (`jack_fade_reduced`); headless (tests): the switch at once.
## ANIM-R2 R5: `destination` (translated) is named on the cover while the arriving screen
## builds ("CONNECTING TO <place>").
## ANIM-R6 B13: `tier` (1-4) shows the Site's tier icon beside its name (0: none).
func jack_in(on_switch: Callable, seconds: float = -1.0, destination: String = "", note: String = "", tier: int = 0) -> void:
	if not _jacking:
		_destination = destination
		_note = note
		_destination_tier = tier
	await _transition(on_switch, seconds, &"jack_in")


## ART-7 3B (ART_BIBLE v2 4.6, LOCKED ~4.4 s, skippable): the jack into a netrun along the
## chosen link (`link`: {from, to: the ends' words; points: the link in screen px; slices:
## the operative's wheel colours}): the terminal types it, bits rain along the link, the
## terminal collapses to a dot, which hands straight to the dive
## (JackSequence). One press skips to the run (the gate passes it to the sequence). Headless,
## reduce effects, reduce motion, an entry switched off or no link: `jack_in` as before.
func jack_in_link(on_switch: Callable, link: Dictionary, destination: String = "", note: String = "", tier: int = 0) -> void:
	if _jacking:
		return
	var headless := DisplayServer.get_name() == "headless" and not Motion.force_live
	var street := bool(link.get("street", false))
	if link.is_empty() or headless or not effects_enabled() or not Motion.camera_moves_allowed() or not Motion.live(&"jack_in") \
			or not Motion.live(&"entry_collapse" if street else &"jack_crt_collapse"):
		await jack_in(on_switch, -1.0, destination, note, tier)
		return
	edge.end()
	_destination = destination
	_note = note
	_destination_tier = tier
	_set_jacking(true)
	if input_gate != null:
		input_gate.on_press = jack_link.skip
	await jack_link.play(link, self, (_street_switch if street else _link_switch).bind(on_switch))
	if input_gate != null:
		input_gate.on_press = Callable()
	_set_jacking(false)


## NA-25b: the street entry's HQ side backwards, the jack-out after the dive reversed to the HQ page: the switch under the night sky,
## then the CRT comes back on over the link (`JackSequence.play_out`). `link` is the jack-in's (kept by RunManager). Headless, reduce
## effects, reduce motion, an entry switched off or no link: `jack_out` as before.
func jack_out_link(on_switch: Callable, link: Dictionary, destination: String = "") -> void:
	if _jacking:
		return
	var headless := DisplayServer.get_name() == "headless" and not Motion.force_live
	if link.is_empty() or headless or not effects_enabled() or not Motion.camera_moves_allowed() or not Motion.live(&"jack_out") 			or not Motion.live(&"entry_collapse"):
		await jack_out(on_switch, -1.0, destination)
		return
	edge.end()
	_destination = destination
	_destination_tier = 0
	_set_jacking(true)
	if input_gate != null:
		input_gate.on_press = jack_link.skip
	await jack_link.play_out(link, self, _street_switch.bind(on_switch))
	if input_gate != null:
		input_gate.on_press = Callable()
	_set_jacking(false)


## ART-7 3B: the link jack's switch under the covering hub: the new scene, the CONNECTING
## line while it builds (its reading time), then the lens may open.
func _link_switch(on_switch: Callable) -> void:
	_cover_opaque = true
	on_switch.call()
	_show_connect()
	for f in 2:
		await get_tree().process_frame
	await _wait_arrival()
	if not jack_link.skipping:
		await _hold_connect()
	_hide_connect()
	_cover_opaque = false
	cover_lifting.emit()


## NA-25: the street entry's switch under the night sky: the new scene, then the arrival wait (the dive covers the rest of the
## load); no CONNECTING line, no black.
func _street_switch(on_switch: Callable) -> void:
	_cover_opaque = true
	on_switch.call()
	for f in 2:
		await get_tree().process_frame
	await _wait_arrival()
	_cover_opaque = false
	cover_lifting.emit()


func jack_out(on_switch: Callable, seconds: float = -1.0, destination: String = "") -> void:
	if not _jacking:
		_destination = destination
		_destination_tier = 0
	await _transition(on_switch, seconds, &"jack_out")


## MO2 M3: a short dark cover over a scene change that has no jack of its own (the route's fight entry): the screen dips to dark over
## `id`'s duration, `on_switch` runs under it, and the arriving scene shows as the cover lifts (the same time). No hard cut. One press
## skips the dip to its end state in the same frame (the press reaches no screen). Headless, reduce effects or the entry off: the
## switch at once. A jack running already: nothing is asked twice.
func cover_switch(on_switch: Callable, id: StringName) -> void:
	if _jacking:
		return
	if DisplayServer.get_name() == "headless" and not Motion.force_live:
		on_switch.call()
		return
	if not effects_enabled() or not Motion.live(id):
		on_switch.call()
		return
	_set_jacking(true)
	var e := Motion.entry(id)
	var secs := Motion.seconds(id)
	var tw := create_tween()
	tw.tween_property(transition_rect, "color:a", 1.0, secs).set_ease(e.ease).set_trans(e.trans)
	if input_gate != null:
		input_gate.on_press = func() -> void:
			if tw.is_valid():
				tw.custom_step(secs + 1.0)
	await tw.finished
	_cover_opaque = true
	if input_gate != null:
		input_gate.on_press = Callable()
	on_switch.call()
	for f in 2:
		await get_tree().process_frame
	# MO2 M5: an arriving screen that is not built yet is never shown as a near-empty dark screen: the cover holds, saying
	# CONNECTING with its moving bar (the jack's line), until the screen is ready (at most `jack_arrival_wait`).
	var scene := get_tree().current_scene
	if scene != null and scene.has_method(ARRIVAL_READY_METHOD) and not bool(scene.call(ARRIVAL_READY_METHOD)):
		_destination = ""
		_destination_tier = 0
		_note = ""
		_show_connect()
	await _wait_arrival()
	_hide_connect()
	_cover_opaque = false
	cover_lifting.emit()
	var tw2 := create_tween()
	tw2.tween_property(transition_rect, "color:a", 0.0, secs).set_ease(e.ease).set_trans(e.trans)
	if input_gate != null:
		input_gate.on_press = func() -> void:
			if tw2.is_valid():
				tw2.custom_step(secs + 1.0)
	await tw2.finished
	if input_gate != null:
		input_gate.on_press = Callable()
	_set_jacking(false)


## ANIM-R2 R5: the CONNECTING line (translated once here) over the opaque cover, its bar
## empty; it fades in over `jack_connect` (at once when motion doesn't play). The bar shows
## only when the line may animate (reduce effects: the words alone).
func _show_connect() -> void:
	var vp := get_viewport().get_visible_rect().size
	var fs := UiTheme.font_px(CONNECT_FONT)
	connect_label.add_theme_font_size_override("font_size", fs)
	connect_label.text = tr("CONNECTING TO") if _destination != "" else tr("CONNECTING")
	_show_note(vp)
	connect_label.size = Vector2(vp.x, 0.0)
	connect_label.size = Vector2(vp.x, connect_label.get_combined_minimum_size().y)
	# ANIM-R6 B13: the destination on a line of its own under it, large and bright, with the
	# Site's tier icon; the line keeps its bottom at the screen's middle (the bar under it).
	var row_h := _show_destination(vp)
	connect_label.position = Vector2(0.0, vp.y * 0.5 - row_h - connect_label.size.y)
	var w := minf(Motion.amplitude(CONNECT_MOTION), vp.x * 0.8)
	connect_bar.size = Vector2(w, CONNECT_BAR_H)
	connect_bar.position = Vector2((vp.x - w) * 0.5, vp.y * 0.5 + CONNECT_GAP)
	connect_fill.size = Vector2(0.0, CONNECT_BAR_H)
	connect_label.visible = true
	connect_bar.visible = effects_enabled()
	# Whole at once (words, not an effect); it fades with the cover's reveal (`_set_cover`)
	# and stays up at least `jack_connect`'s duration so it can be read.
	connect_label.modulate.a = 1.0
	connect_bar.modulate.a = 1.0
	connect_dest.modulate.a = 1.0
	connect_site.modulate.a = 1.0
	_connect_since = Time.get_ticks_msec()


## ANIM-R6 B13: lays the destination's line out (its name large, the tier icon before it)
## centred with its bottom at the screen's middle; returns its height (0 when none). A long
## name steps its lettering down to fit the screen less its margins.
func _show_destination(vp: Vector2) -> float:
	connect_dest.visible = _destination != ""
	connect_site.visible = false
	if _destination == "":
		return 0.0
	connect_dest.text = _destination.to_upper()
	var fs := roundi(CONNECT_DEST_FONT * Settings.text_scale)
	var low := roundi(CONNECT_FONT * Settings.text_scale)
	var room := vp.x - CONNECT_DEST_MARGIN * 2.0
	var side := 0.0
	var width := 0.0
	while true:
		connect_dest.add_theme_font_size_override("font_size", fs)
		# JACK-01: measured from the face itself: the Label's minimum size lagged one text
		# size behind (the first jack after a text size change sat off-centre).
		var face := Palette.display()
		connect_dest.size = Vector2(face.get_string_size(connect_dest.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, face.get_height(fs))
		side = fs * CONNECT_ICON_SHARE if _destination_tier > 0 else 0.0
		width = connect_dest.size.x + (side + CONNECT_ICON_GAP if side > 0.0 else 0.0)
		if width <= room or fs <= low:
			break
		fs -= 1
	var h := maxf(connect_dest.size.y, side)
	var x := (vp.x - width) * 0.5
	var top := vp.y * 0.5 - h
	if side > 0.0:
		connect_site.show_tier(_destination_tier, side, Palette.NET_CYAN)
		connect_site.position = Vector2(x, top + (h - side) * 0.5)
		x += side + CONNECT_ICON_GAP
	connect_dest.position = Vector2(x, top + (h - connect_dest.size.y) * 0.5)
	return h


## The words the jack's cover says now ("CONNECTING TO SCRUB RECORDS"; tests).
func connect_words() -> String:
	return ("%s %s" % [connect_label.text, connect_dest.text]).strip_edges() if connect_dest.visible else connect_label.text


## ANIM-R4 H11a: the note's stamp (RAID INCOMING and the corporation) under the bar,
## centred, tilted; hidden when there is no note.
## ANIM-R5 P15: fitted to the screen: the tilted box never spans more than the screen less
## NOTE_MARGIN a side; the lettering steps down to NOTE_FONT_MIN (x the text size), then a
## line too long wraps between words (a long translation at 1.6 ran off both edges).
func _show_note(vp: Vector2) -> void:
	note_label.visible = _note != ""
	if _note == "":
		return
	note_label.text = _note.to_upper()
	var room := vp.x - NOTE_MARGIN * 2.0
	var top := roundi(NOTE_FONT * Settings.text_scale)
	var low := mini(top, roundi(NOTE_FONT_MIN * Settings.text_scale))
	note_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	var fs := top
	while true:
		note_label.add_theme_font_size_override("font_size", fs)
		note_label.custom_minimum_size = Vector2.ZERO
		note_label.size = Vector2.ZERO
		note_label.size = note_label.get_combined_minimum_size()
		if note_span(note_label.size) <= room or fs <= low:
			break
		fs -= 1
	if note_span(note_label.size) > room:
		# Still too wide at the smallest lettering: the words wrap inside the room.
		var a := deg_to_rad(absf(NOTE_TILT))
		note_label.autowrap_mode = TextServer.AUTOWRAP_WORD  # ART-0 F (§4.3.3): never mid-word
		var w := floorf((room - note_label.size.y * sin(a)) / cos(a))
		note_label.custom_minimum_size = Vector2(w, 0.0)
		note_label.size = Vector2(w, 0.0)
		note_label.size = Vector2(w, note_label.get_combined_minimum_size().y)
	note_label.pivot_offset = note_label.size * 0.5
	note_label.rotation_degrees = NOTE_TILT
	note_label.position = Vector2((vp.x - note_label.size.x) * 0.5, vp.y * 0.5 + CONNECT_GAP * 2.0 + CONNECT_BAR_H)
	note_label.modulate.a = 1.0


## ANIM-R5 P15: the smallest the stamp's lettering gets before it wraps (px at text scale
## 1.0), and the screen edge it keeps clear of (px).
const NOTE_FONT_MIN := 22
const NOTE_MARGIN := 16.0


## The width a note box of size `s` spans tilted by NOTE_TILT (px).
static func note_span(s: Vector2) -> float:
	var a := deg_to_rad(absf(NOTE_TILT))
	return s.x * cos(a) + s.y * sin(a)


## When the CONNECTING line came up (msec).
var _connect_since: int = 0
## ANIM-R6: how long (s, wall time) the CONNECTING line last stayed up, measured by the line
## itself from when it showed to when it went (tests read it: a test measuring from when it
## first saw the line lost whatever a slow frame took before that).
var last_connect_shown: float = 0.0


## ANIM-R2 R5: waits until the CONNECTING line has shown `jack_connect`'s duration (game
## time is not needed: it is a reading time). ANIM-R3 B2: a reading time, not an effect, so
## it holds under reduce effects too (the fade's line showed ~2 frames); only the entry
## switched off skips it. Never reached headless (the jack switches at once there).
func _hold_connect() -> void:
	if not connect_label.visible:
		return
	var hold := connect_hold()
	if hold <= 0.0:
		return
	while Time.get_ticks_msec() - _connect_since < hold * 1000.0:
		await get_tree().process_frame


## The seconds the CONNECTING cover holds for reading: `jack_connect`'s, and while a note
## shows (RAID INCOMING) at least its own (ANIM-R4 H11a: a raid's stamp holds at least a
## second). ANIM-R6 C14: each reading time by its own switch (switching `jack_connect` off
## skipped the RAID INCOMING hold too).
func connect_hold() -> float:
	var e := Motion.entry(CONNECT_MOTION)
	var hold := Motion.seconds(CONNECT_MOTION) if e != null and e.enabled else 0.0
	if note_label.visible:
		hold = maxf(hold, note_hold())
	return hold


## The bar's fill: `share` (0..1) of the arrival wait spent.
func _connect_progress(share: float) -> void:
	connect_fill.size = Vector2(connect_bar.size.x * clampf(share, 0.0, 1.0), CONNECT_BAR_H)


## ANIM-R4 H11a: the RAID INCOMING stamp's reading time (s): `raid_incoming_hold`, a
## reading time like CONNECTING's (it holds under reduce effects too; 0 only switched off).
## ANIM-R6 C14: read through the kit (Motion.seconds, as every other time), not raw.
## M14 ART-6 acceptance (R7 C4): longer at a slower speed, never shorter than its raw time at
## the raid's 2x / 4x (a reading time; Motion.speed is global while a raid plays fast).
func note_hold() -> float:
	var e := Motion.entry(NOTE_MOTION)
	return maxf(e.duration, Motion.seconds(NOTE_MOTION)) if e != null and e.enabled else 0.0


func _hide_connect() -> void:
	if connect_label.visible:
		last_connect_shown = (Time.get_ticks_msec() - _connect_since) / 1000.0
	note_label.visible = false
	connect_label.visible = false
	connect_bar.visible = false
	connect_dest.visible = false
	connect_site.visible = false
	_destination = ""
	_destination_tier = 0
	_note = ""


## True while the CONNECTING line shows (tests).
func connecting() -> bool:
	return connect_label.visible


## ANIM-R6 C4: the share of a Heat pulse spent rising (the rest falls): the table's
## `heat_pulse_rise` (it was the inline HEAT_PULSE_RISE 0.3).
const PULSE_RISE_MOTION := &"heat_pulse_rise"


## One edge between two screens (docs/storyboards/SHARED.md): the cover and the carried things of `plan`, `on_switch` exactly once under
## the full cover, then the arriving screen out of it. Await it, or do not. During a jack or another edge's cover it does nothing, as
## a second jack; an edge that is only opening ends first. Reduce motion or effects: the reduced jack's short fade, nothing flies.
## Headless: `on_switch` at once in this frame.
func cross(plan: EdgePlan, on_switch: Callable) -> void:
	if _jacking:
		return
	edge.end()
	if DisplayServer.get_name() == "headless" and not Motion.force_live:
		await edge.at_once(plan, on_switch)
	elif plan.cover == EdgePlan.Cover.COLLAPSE:
		await _cross_jack(plan, on_switch)
	elif effects_enabled() and Motion.camera_moves_allowed():
		_set_jacking(true)
		if input_gate != null:
			input_gate.keep = edge.keep
			input_gate.first = edge.take
		edge.begin(plan, on_switch)
		await edge.finished
		if input_gate != null:
			input_gate.first = Callable()
	elif plan.cover == EdgePlan.Cover.NONE:
		await edge.at_once(plan, on_switch)
	else:
		await _cross_reduced(plan, on_switch)


## Lights out (docs/storyboards/transitions/P4_quit.md): everything is saved; the night closes over the picture with SAVED on it, then
## `on_dark` once, which closes the window. A press closes at once; so do reduce motion or effects and headless. Never over
## `EdgeLook.quit_most`.
func lights_out(on_dark: Callable) -> void:
	if _jacking or not effects_enabled() or not Motion.camera_moves_allowed() or (DisplayServer.get_name() == "headless" and not Motion.force_live):
		on_dark.call()
		return
	hold_saved(true)  # the word stands in the middle, not in the corner
	for asked in PageTransition.open_modals(self):
		asked.visible = false  # the question is answered: gone with the press
	for panels: PanelLayer in get_tree().get_nodes_in_group(PanelLayer.GROUP):
		if panels.page() != null:
			panels.page().visible = false  # the dark picture under it stays
	for house: Node in get_tree().get_nodes_in_group(LIGHTS):
		if house.put_out(on_dark):
			return
	var plan := EdgePlan.new(&"quit")
	plan.says = tr("SAVED")
	plan.says_on_the_way = true
	_leaving = true
	cross(plan, on_dark)
	_leaving = false
	get_tree().create_timer(EdgeLayer.LOOK.quit_most, true, false, true).timeout.connect(func() -> void:
		if edge.plan == plan:
			edge.end())


## Screens over a living city, which put its lights out themselves: `put_out(done) -> bool`.
const LIGHTS := &"lights_of_the_city"

## True while `lights_out` begins: the open panel stays, so the game stands still until the window closes.
var _leaving := false


## The edge layer: the cover is full (the scene may change) or lifts (the arriving screen has its presses).
func edge_covered(on: bool) -> void:
	_cover_opaque = on
	if on:
		return
	if input_gate != null:
		input_gate.keep = Callable()
	_set_jacking(false)
	cover_lifting.emit()


func _cross_reduced(plan: EdgePlan, on_switch: Callable) -> void:
	_destination = ""
	_note = ""
	_destination_tier = 0
	_set_jacking(true)
	if input_gate != null:
		input_gate.keep = edge.keep
	var open := edge.ask.bind(plan, EdgeLayer.OPEN)
	cover_lifting.connect(open, CONNECT_ONE_SHOT)
	await _fade_switch(on_switch)
	if input_gate != null:
		input_gate.keep = Callable()
	_set_jacking(false)
	if cover_lifting.is_connected(open):  # the fade is switched off: nothing lifted
		cover_lifting.disconnect(open)
		await get_tree().process_frame
		open.call()
	edge.ask(plan, EdgeLayer.DONE)
	edge.give_back()


## An edge over the jack's own collapse: the jack as it is, and what the plan carries over it.
func _cross_jack(plan: EdgePlan, on_switch: Callable) -> void:
	var flies := effects_enabled() and Motion.camera_moves_allowed()
	var lifts := edge.land if flies else edge.ask.bind(plan, EdgeLayer.OPEN)
	if flies:
		edge.ride(plan)
	cover_lifting.connect(lifts, CONNECT_ONE_SHOT)
	if input_gate != null:
		input_gate.keep = edge.keep  # the jack skips itself (`on_press`); a panel's press is kept for the new screen
	if plan.outward:
		await jack_out_link(on_switch, plan.link, plan.destination)
	else:
		await jack_in_link(on_switch, plan.link, plan.destination, plan.note, plan.tier)
	if input_gate != null:
		input_gate.keep = Callable()
	if cover_lifting.is_connected(lifts):  # the jack is switched off: nothing lifted
		cover_lifting.disconnect(lifts)
		lifts.call()
	if not flies:
		edge.ask(plan, EdgeLayer.DONE)
	elif edge.running():
		await edge.finished
	edge.give_back()


## True while a jack transition runs (views hold their own effects till it ends). True too while an edge covers the screen
## (`cross`), not while it opens.
func transitioning() -> bool:
	return _jacking


## True while the jack cover hides the whole screen (the scene switches then).
func cover_opaque() -> bool:
	return _cover_opaque


func _transition(on_switch: Callable, seconds: float, id: StringName) -> void:
	# ANIM-R1 M1: one jack at a time; a second one asked for during it does nothing (its
	# scene change is never made).
	if _jacking:
		return
	edge.end()
	if DisplayServer.get_name() == "headless" and not Motion.force_live:
		on_switch.call()
		return
	if effects_enabled() and not Motion.live(id):
		# ANIM-R1 M3: the entry is off: the switch at once (the end state), no cover.
		on_switch.call()
		return
	_set_jacking(true)
	# ART-0 C (art pass W9F, ART_BIBLE §12: reduce motion is cross-fades only, no camera
	# move): the jack's zoom through the screen becomes the cross-fade reduce effects gets.
	if not effects_enabled() or not Motion.camera_moves_allowed():
		await _fade_switch(on_switch)
		_set_jacking(false)
		return
	var inward := id == &"jack_in"
	# The push takes the entry's duration, the reveal `jack_arrive`'s (ANIM-R1 M3).
	var push := Motion.seconds(id) if seconds < 0.0 else seconds
	# ANIM-R6 D3: `jack_arrive` switched off: the new screen shows at once (no reveal).
	var reveal := Motion.seconds_live(ARRIVE_MOTION)
	var e := Motion.entry(id)
	var ae := Motion.entry(ARRIVE_MOTION)
	var zoom := maxf(1.0, Motion.amplitude(id))
	var arrive := 1.0 + (zoom - 1.0) * Motion.amplitude(ARRIVE_MOTION)
	var vp := get_viewport().get_visible_rect().size
	var m := jack_cover.material as ShaderMaterial
	m.set_shader_parameter("screen", vp)
	m.set_shader_parameter("tile", Vector2(NeonCity.TILE_A, NeonCity.TILE_B))
	m.set_shader_parameter("scan", Motion.amplitude(SCANLINE_MOTION))
	m.set_shader_parameter("lattice", Palette.NET_CYAN)
	# ANIM-R3 B5: a calm wave from the CRT (`jack_dissolve`), not scattered hard cells.
	# ANIM-R6 D3: switched off, no wave (the cover comes in whole). The entry's duration is
	# the wave's feather (a width in the shader, not a time).
	var dissolve := Motion.entry(DISSOLVE_MOTION)
	var waves := Motion.live(DISSOLVE_MOTION)
	m.set_shader_parameter("spread", clampf(dissolve.amplitude, 0.0, 1.0) if waves else 0.0)
	m.set_shader_parameter("feather", maxf(dissolve.duration if waves else 0.0, 0.001))
	var old := get_tree().current_scene as Control
	var focus := _jack_focus(old, vp)
	m.set_shader_parameter("focus", focus)
	jack_cover.visible = true
	_set_cover(0.0, 0.0)
	var t0 := Time.get_ticks_msec()
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(v: float) -> void: _set_cover(v, _roll(t0)), 0.0, 1.0, push).set_ease(e.ease).set_trans(e.trans)
	var old_scale := Vector2.ONE
	if old != null:
		old_scale = old.scale
		old.pivot_offset = focus - old.global_position
		tw.tween_property(old, "scale", Vector2.ONE * (zoom if inward else 1.0 / arrive), push).set_ease(e.ease).set_trans(e.trans)
	await tw.finished
	_set_cover(1.0, _roll(t0))
	_cover_opaque = true
	on_switch.call()
	_show_connect()
	if is_instance_valid(old):
		old.scale = old_scale
	# ANIM-R1 M8: the new scene takes over at the end of this frame and builds its page in
	# the next; the cover stays opaque (its scanlines rolling) until the arriving screen is
	# built and framed (the route on its city, the raid setup's framed map), at most
	# `jack_arrival_wait` seconds, so the cover never lifts onto an empty screen.
	for f in 2:
		await get_tree().process_frame
	await _wait_arrival(func() -> void: _set_cover(1.0, _roll(t0)))
	await _hold_connect()
	var fresh := get_tree().current_scene as Control
	focus = _jack_focus(fresh, vp)
	m.set_shader_parameter("focus", focus)
	var tw2 := create_tween().set_parallel(true)
	if fresh != null:
		fresh.pivot_offset = focus - fresh.global_position
		fresh.scale = Vector2.ONE * (arrive if inward else zoom)
		tw2.tween_property(fresh, "scale", Vector2.ONE, reveal).set_ease(ae.ease).set_trans(ae.trans)
	_cover_opaque = false
	cover_lifting.emit()
	tw2.tween_method(func(v: float) -> void: _set_cover(v, _roll(t0)), 1.0, 0.0, reveal).set_ease(ae.ease).set_trans(ae.trans)
	await tw2.finished
	if is_instance_valid(fresh):
		fresh.scale = Vector2.ONE
	jack_cover.visible = false
	_hide_connect()
	_set_jacking(false)


## ANIM-R1 M8: waits (calling `tick` each frame) until the scene now current says its
## arriving screen is ready (`ARRIVAL_READY_METHOD`), or `jack_arrival_wait` has passed.
func _wait_arrival(tick: Callable = Callable()) -> void:
	# Game time (frame deltas), so a capture at a fixed frame rate waits as the game does.
	var wait := Motion.seconds(ARRIVAL_WAIT_MOTION)
	var left := wait
	while left > 0.0:
		left -= get_process_delta_time()
		_connect_progress(1.0 - left / maxf(wait, 0.001))
		var scene := get_tree().current_scene
		if scene == null or not scene.has_method(ARRIVAL_READY_METHOD) or bool(scene.call(ARRIVAL_READY_METHOD)):
			return
		if tick.is_valid():
			tick.call()
		await get_tree().process_frame


## Jacking on / off (ANIM-R1 M1): the cover takes the mouse and `_input` swallows every
## other press while a jack runs, so the page under it (or arriving) takes no input.
func _set_jacking(on: bool) -> void:
	if on and not _leaving:
		get_tree().call_group(PanelLayer.GROUP, &"close_now")
	_jacking = on
	# ANIM-R2 R3: the gate sees every press before the scene's own `_input` handlers.
	if input_gate != null:
		input_gate.blocking = on
		input_gate.stay_last()
	var stop := Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	jack_cover.mouse_filter = stop
	transition_rect.mouse_filter = stop


## ANIM-R1 M1: while a jack runs, no press reaches the screens (a second JACK IN, Save &
## Quit or Go to HQ during it would start a second run or ask for a second scene).
func _input(event: InputEvent) -> void:
	if _jacking and not (event is InputEventMouseMotion):
		get_viewport().set_input_as_handled()


## Reduce effects: one short fade through black (`jack_fade_reduced`: `amplitude` of its
## duration spent going dark, the rest coming back), the switch at its darkest, once the
## arriving screen is ready (ANIM-R1 M8). Off: the switch at once.
func _fade_switch(on_switch: Callable) -> void:
	var e := Motion.entry(&"jack_fade_reduced")
	if e == null or not Motion.switched_on(&"jack_fade_reduced"):
		on_switch.call()
		return
	# ANIM-R6 D2: at Motion.speed (it read the raw duration) and with the entry's shape.
	var times := reduced_fade_times()
	var tw := create_tween()
	tw.tween_property(transition_rect, "color:a", 1.0, times.x).set_ease(e.ease).set_trans(e.trans)
	await tw.finished
	_cover_opaque = true
	on_switch.call()
	_show_connect()
	for f in 2:
		await get_tree().process_frame
	await _wait_arrival()
	await _hold_connect()
	_hide_connect()
	_cover_opaque = false
	cover_lifting.emit()
	var tw2 := create_tween()
	tw2.tween_property(transition_rect, "color:a", 0.0, times.y).set_ease(e.ease).set_trans(e.trans)
	await tw2.finished


## ANIM-R6 D2: the reduced jack's seconds at the current speed: x going dark
## (`jack_fade_reduced`'s amplitude share of it), y coming back.
func reduced_fade_times() -> Vector2:
	var total := Motion.seconds(&"jack_fade_reduced")
	var dark := total * clampf(Motion.amplitude(&"jack_fade_reduced"), 0.0, 1.0)
	return Vector2(dark, total - dark)


func _set_cover(progress: float, roll: float) -> void:
	if connect_label.visible and not _cover_opaque:
		# ANIM-R2 R5: the CONNECTING line goes with the cover as it lifts.
		connect_label.modulate.a = progress
		connect_bar.modulate.a = progress
		connect_dest.modulate.a = progress
		connect_site.modulate.a = progress
		note_label.modulate.a = progress
	var m := jack_cover.material as ShaderMaterial
	m.set_shader_parameter("progress", progress)
	m.set_shader_parameter("roll", roll)


## The scanlines' phase: one roll every `jack_scanlines` seconds since `t0` (msec).
func _roll(t0: int) -> float:
	# ANIM-R6 D3: switched off, the scanlines hold still.
	if not Motion.live(SCANLINE_MOTION):
		return 0.0
	var period := maxf(Motion.seconds(SCANLINE_MOTION), 0.001)
	return fmod((Time.get_ticks_msec() - t0) / 1000.0 / period, 1.0)


## The deck CRT in `scene` (the first visible node of JACK_FOCUS_GROUP in it; viewport
## px), else the middle of the screen.
func _jack_focus(scene: Node, vp: Vector2) -> Vector2:
	if scene != null and is_inside_tree():
		for n in get_tree().get_nodes_in_group(JACK_FOCUS_GROUP):
			if n is Control and scene.is_ancestor_of(n) and (n as Control).is_visible_in_tree():
				return (n as Control).get_global_rect().get_center()
	return vp * 0.5
