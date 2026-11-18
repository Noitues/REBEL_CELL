class_name HudStats
## ART-2 2D (ART_BIBLE v2 §4.13 "terminal resource strip"): the tags are terminal plates now
## (dark CRT glass, a cyan edge, the name in mono caps over the icon and the value in Anton),
## no tilt, no tape; the layout, fitting, bumps and refusals below are unchanged.
extends Control
## Ransom-note stat tags for the top bar: each stat on its own taped paper tag (paper,
## pink, yellow), a marker name and the value in Anton, tilted a little. Decoration of
## numbers the scene provides; hovering a tag shows what the number means (the item's
## tooltip, H20). Clicks pass through.
## H21: every tag carries its resource's StatIcon (the same icon wherever that resource
## shows: badges, prices, event outcomes), and the tags follow the text size: while the
## full tags (name over icon and value) fit the row at the current text scale (or a little
## under it, FULL_MIN_FIT) they are drawn full; otherwise they go compact (icon and value,
## the name in the tooltip's title) and shrink only as far as the row needs. The height
## follows.
## H22 #14: outside a fight the words stay (the first-time player found icon-only tags
## worse): when the fixed-width full tags don't fit, the tags are fitted to their own words
## (name over icon and value, each tag as wide as its longest line) and shrink as a row;
## if even that would go under FULL_MIN_FIT of the text size (a narrow window), they wrap
## to two rows. Only a fight (max_height set) still goes compact.

## A full tag at text scale 1.0, and the gap between tags (px).
const TAG_SIZE := Vector2(100, 44)
const TAG_GAP := 8.0
## Full tags (with their names) may shrink to this share of the text scale to fit before
## the row goes compact.
const FULL_MIN_FIT := 0.85
## The least a tag is drawn at when the bar leaves it almost no room (the compact look's floor).
const COMPACT_SCALE_FLOOR := 0.5
## ART-0 C (text scale 2.0): the tags' floor never asks for more than this scale (about
## what the old 1.6 ceiling asked, 1.36, less the raid setup's wider top-bar buttons at
## 2.0): at 2.0 a row that fits at it stays one row (two rows of 1.7x tags took 212 px of
## the screen and pushed the page down).
const FIT_FLOOR_MAX := 1.3
## A compact tag's height at scale 1.0 (px).
const COMPACT_H := 34.0
## Room past a fitted tag's name (the tilt and the marker's overhang, px at 1.0).
const NAME_SLACK := 4.0
## Space above the tags (the tape) and below them (px at scale 1.0).
const TOP_ROOM := 7.0
const BOTTOM_ROOM := 3.0
## The icon's radius, the inner padding and lettering at scale 1.0.
const ICON_R := 9.0
const PAD := 6.0
## ART-10 4C (audit P2: the names read at 6-7 px): the caption floor.
const NAME_SIZE := UiTheme.CAPTION
const VALUE_SIZE := 22
const SUFFIX_SIZE := UiTheme.CAPTION
## What a tag shows for a number that doesn't exist yet (no best ICE): never "none".
const NO_VALUE := "—"
## ART-2 2D: each tag's edge in turn (the plates read as one strip; the colour is never the
## only cue: the name and icon say what each is).
const EDGES: Array[Color] = [HudSkin.TERMINAL_EDGE, HudSkin.TERMINAL_EDGE, HudSkin.TERMINAL_EDGE, HudSkin.TERMINAL_EDGE]

## OP1: the tags with these icon kinds are dimmed (the CREW chip while the operative pick is open: the crew joins at
## START), by DIM_ALPHA of the tag's own glass laid over it.
var dimmed_icons: Array[StringName] = []
const DIM_ALPHA := 0.65

## [[name, value, suffix, tooltip, icon kind], ...] (tooltip and icon optional: the icon
## defaults to StatIcon.kind_for(name)).
var items: Array = []:
	set(v):
		_note_changes(items, v)
		items = v
		_relayout()
## Compact tags (icon and value) and the scale they are drawn at (read-only).
var compact: bool = false
var tag_scale: float = 1.0
## Rows of tags (2 when fitted tags wrap outside a fight).
var rows: int = 1
## When above 0, the tags never make the row taller than this (px): a fight keeps its
## height under the top bar (the netrun sets it while the combat scene is up).
var max_height: float = 0.0:
	set(v):
		max_height = v
		_relayout()
var _rects: Array[Rect2] = []
var _tip_title: String = ""
## H24 S16: small captions over groups of tags ([[first tag index, words, tooltip], ...],
## the words translated by the caller), drawn before their group's first tag outside a
## fight ("CAMPAIGN", "THIS RUN": the top bar's set changes between the HQ and a run).
var captions: Array = []:
	set(v):
		_note_caption_change(v)
		captions = v
		_relayout()
## The captions' rects as laid out now (local; empty while they are not drawn).
var _caption_rects: Array[Rect2] = []
## Caption lettering and the gap after a caption at scale 1.0 (px).
const CAPTION_SIZE := 10
const CAPTION_GAP := 6.0
## Suffix offset right of its value (px at scale 1.0).
const SUFFIX_OFFSET_X: float = 2.0
## Suffix offset up from the value baseline (px at scale 1.0).
const SUFFIX_OFFSET_Y: float = 1.0
## Share of the caption descent used when centring a caption's baseline.
const CAPTION_DESCENT_SHARE: float = 0.25
## Alpha of the divider line after a caption.
const CAPTION_LINE_ALPHA: float = 0.35
## Width of the divider line after a caption (px).
const CAPTION_LINE_W: float = 1.0
## Width of the refusal outline on a tag (px).
const REFUSAL_EDGE_W: float = 2.0
## Width of the refusal text's dark outline (px).
const REFUSAL_OUTLINE_W: int = 4


## Animation pass ANIM-6 (ANIMATION_HANDOFF 4.24): a tag whose value changed bumps
## (`sticky_bump`: its scale to the entry's amplitude and back) and its number rolls from
## the old value (`number_roll`; Cycles and Schematics count up with `count_up` when they
## rise). Tags are matched by name between two sets, so only a changed value moves. When
## the captions change (CAMPAIGN / THIS RUN) the old ones fade out as the new fade in
## (`caption_crossfade`). Drawn only: the rects and the value shown at rest never change.
## Tag name -> {bump: 0..1, roll: 0..1, from: int, to: int, rolls: bool, tween}.
var _moving: Dictionary = {}
## True while another view draws the same numbers beside the bar (the tide raid's HUD strip): a changed value still bumps but its number lands at once,
## so the bar and the strip never show two values at one beat.
var snap_numbers: bool = false
## Caption cross-fade: 0 -> 1 (1 = the new captions only) and the old captions' look.
var _caption_fade: float = 1.0
var _old_captions: Array = []
var _caption_tween: Tween = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	custom_minimum_size = Vector2(0, TOP_ROOM + TAG_SIZE.y + BOTTOM_ROOM)
	MotionSkip.register_passive(self)  # ANIM-R6 D7: bumps end with any press that ends a motion


## MotionSkip (ANIM-R6 D7): a tag bumps, rolls, pulses for a landing or its caption fades.
func motion_running() -> bool:
	return not _moving.is_empty() or not _landing.is_empty() or (_caption_tween != null and _caption_tween.is_valid())


## MotionSkip (ANIM-R6 D7): every bump, roll, landing pulse and cross-fade at its end.
func complete_motion() -> void:
	settle()


func _ready() -> void:
	Settings.changed.connect(_relayout)
	_relayout()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_relayout()


## The global centre of the tag carrying icon `kind` (a flight's target: a bought card goes
## to CARDS), or Vector2.INF when no tag has it.
func icon_point(kind: StringName) -> Vector2:
	for i in mini(items.size(), _rects.size()):
		if icon_of(i) == kind:
			return get_global_transform() * _rects[i].get_center()
	return Vector2.INF


## The tag names bumping now (tests).
func bumping() -> PackedStringArray:
	var out := PackedStringArray()
	for k in _moving:
		out.append(String(k))
	return out


## ANIM-R2 E9: a refused purchase flashes the money tag red with "PRICE > MONEY" under it
## (`price_refusal`: its seconds, amplitude = pulses), as RAM does for a card; static until
## the next change under reduce effects and headless.
const REFUSED_COLOR := Color("#FF4D4D")
const REFUSED_MIN_ALPHA := 0.45
const REFUSED_FILL := 0.35
const REFUSED_TEXT_SHARE := 0.7
var _refused_tag: String = ""
var _refused_text: String = ""
var refusal_alpha: float = 1.0
var _refusal_tween: Tween = null


## Flashes tag `tag` (its name, e.g. "CYCLES") with `text` ("150 > 120") under it.
func flash_refusal(tag: String, text: String) -> void:
	_refused_tag = tag
	_refused_text = text
	refusal_alpha = 1.0
	queue_redraw()
	if _refusal_tween != null and _refusal_tween.is_valid():
		_refusal_tween.kill()
	if not Motion.live(&"price_refusal") or not is_inside_tree():
		return
	var pulses := maxf(1.0, Motion.amplitude(&"price_refusal"))
	_refusal_tween = create_tween()
	_refusal_tween.tween_method(func(p: float) -> void:
		refusal_alpha = absf(cos(p * PI * pulses))
		queue_redraw(), 0.0, 1.0, Motion.seconds(&"price_refusal"))
	_refusal_tween.tween_callback(func() -> void:
		_refused_tag = ""
		_refused_text = ""
		refusal_alpha = 1.0
		queue_redraw())


## ANIM-R4 C7: the refusal's words as drawn under a tag `width` px wide at `fs`: one line,
## or split at its dots when the line is wider than the tag (it ran past the panel edge).
static func refusal_lines(text: String, width: float, fs: int) -> PackedStringArray:
	if Palette.display().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= width or not text.contains(" · "):
		return PackedStringArray([text])
	return text.split(" · ")


## The refusal shown on a tag now ("" when none; tests).
func refusal_text() -> String:
	return _refused_text


## ANIM-R2 E9: another set of tags this one mirrors (the Mainframe's wallet mirrors the top
## bar): a tag of the same name shows the mirror's number while it rolls, so the two never
## disagree mid-roll (the top bar read 119 while the wallet read 120).
## It redraws on the mirror's own roll steps (`rolled`), so both draw the same number in
## the same frame (a redraw asked from _process drew the step before).
var mirror: HudStats = null:
	set(v):
		if mirror != null and is_instance_valid(mirror) and mirror.rolled.is_connected(queue_redraw):
			mirror.rolled.disconnect(queue_redraw)
		mirror = v
		if mirror != null:
			mirror.rolled.connect(queue_redraw)

## A tag's number stepped in its roll (or the roll ended): mirrors redraw with it.
signal rolled


## The value tag `i` shows now (mid-roll: the rolling number).
func shown_value(i: int) -> String:
	var it: Array = items[i]
	if mirror != null and is_instance_valid(mirror) and mirror._moving.has(String(it[0])):
		for k in mirror.items.size():
			if String(mirror.items[k][0]) == String(it[0]) and String(mirror.items[k][1]) == String(it[1]):
				return mirror.shown_value(k)
	var m: Dictionary = _moving.get(String(it[0]), {})
	if m.is_empty() or not bool(m["rolls"]):
		return String(it[1])
	return str(roundi(lerpf(float(m["from"]), float(m["to"]), float(m["roll"]))))


## Ends every bump, roll and cross-fade now.
func settle() -> void:
	for k in _moving.keys():
		var tw: Tween = _moving[k]["tween"]
		if tw != null and tw.is_valid():
			tw.kill()
	_moving.clear()
	for k in _landing.keys():
		var lt: Tween = _landing[k]["tween"]
		if lt != null and lt.is_valid():
			lt.kill()
	_landing.clear()
	if _caption_tween != null and _caption_tween.is_valid():
		_caption_tween.kill()
	_caption_fade = 1.0
	_old_captions = []
	queue_redraw()


func _note_changes(old: Array, new: Array) -> void:
	if not (_refusal_tween != null and _refusal_tween.is_valid()) and old != new:
		_refused_tag = ""  # a static refusal (motion off) shows until the next change
		_refused_text = ""
	if old.is_empty() or not Motion.live(&"sticky_bump") or not is_inside_tree():
		return
	var before := {}
	for it in old:
		before[String(it[0])] = String(it[1])
	for it in new:
		var key := String(it[0])
		var value := String(it[1])
		if not before.has(key) or before[key] == value:
			continue
		var kind := StatIcon.kind_for(key) if it.size() <= 4 or String(it[4]) == "" else StringName(String(it[4]))
		_bump(key, String(before[key]), value, kind)


func _bump(key: String, from: String, to: String, kind: StringName) -> void:
	if _moving.has(key):
		var old_tw: Tween = _moving[key]["tween"]
		if old_tw != null and old_tw.is_valid():
			old_tw.kill()
	var rolls := not snap_numbers and from.is_valid_int() and to.is_valid_int()
	var rising := rolls and to.to_int() > from.to_int()
	var roll_id := &"count_up" if rising and kind in [StatIcon.CYCLES, StatIcon.SCHEMATICS] else &"number_roll"
	var m := {"bump": 0.0, "roll": 0.0, "from": from.to_int() if rolls else 0, "to": to.to_int() if rolls else 0, "rolls": rolls}
	var e := Motion.entry(&"sticky_bump")
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(v: float) -> void:
		m["bump"] = v
		queue_redraw(), 0.0, 1.0, Motion.seconds(&"sticky_bump")).set_ease(e.ease).set_trans(e.trans)
	if rolls and Motion.live(roll_id):
		var re := Motion.entry(roll_id)
		tw.tween_method(func(v: float) -> void:
			m["roll"] = v
			rolled.emit()
			queue_redraw(), 0.0, 1.0, Motion.seconds(roll_id)).set_delay(Motion.delay_of(roll_id)).set_ease(re.ease).set_trans(re.trans)
	else:
		m["roll"] = 1.0
	tw.chain().tween_callback(func() -> void:
		if is_same(_moving.get(key, null), m):
			_moving.erase(key)
		rolled.emit()
		queue_redraw())
	m["tween"] = tw
	_moving[key] = m


## A tag's drawn scale while it bumps (1 at rest): up to the entry's amplitude and back;
## ANIM-R5 B5: times a flight's landing pulse on it.
func _bump_scale(key: String) -> float:
	var k := _pulse_scale(float(_landing.get(key, {}).get("t", 1.0)), Motion.amplitude(LAND_PULSE)) if _landing.has(key) else 1.0
	var m: Dictionary = _moving.get(key, {})
	if m.is_empty():
		return k
	return k * _pulse_scale(float(m["bump"]), Motion.amplitude(&"sticky_bump"))


## A pop's scale at progress `t` (0..1) peaking at `peak` (Motion.pop's shape).
static func _pulse_scale(t: float, peak: float) -> float:
	var up := t / Motion.POP_GROW_SHARE if t < Motion.POP_GROW_SHARE else 1.0 - (t - Motion.POP_GROW_SHARE) / (1.0 - Motion.POP_GROW_SHARE)
	return lerpf(1.0, peak, clampf(up, 0.0, 1.0))


## ANIM-R5 B5: a flight has landed on the tag carrying icon `kind` (a bought card on CARDS):
## the tag pulses (`flight_land_pulse`), bigger than a value's bump, so the eye finds where
## the item went. Nothing under reduce effects or headless. Returns whether a tag pulses.
const LAND_PULSE := &"flight_land_pulse"
## Tag name -> {t: 0..1, tween} while a landing pulse plays.
var _landing: Dictionary = {}


func land_pulse(kind: StringName) -> bool:
	if not Motion.live(LAND_PULSE) or not is_inside_tree():
		return false
	for i in items.size():
		if icon_of(i) != kind:
			continue
		var key := String(items[i][0])
		var old: Dictionary = _landing.get(key, {})
		if not old.is_empty() and old["tween"] != null and (old["tween"] as Tween).is_valid():
			(old["tween"] as Tween).kill()
		var p := {"t": 0.0, "tween": null}
		var e := Motion.entry(LAND_PULSE)
		var tw := create_tween()
		# ANIM-R6 B7: after the entry's delay, as every Motion helper plays it.
		tw.tween_interval(Motion.delay_of(LAND_PULSE))
		tw.tween_method(func(v: float) -> void:
			p["t"] = v
			queue_redraw(), 0.0, 1.0, Motion.seconds(LAND_PULSE)).set_ease(e.ease).set_trans(e.trans)
		tw.tween_callback(func() -> void:
			if is_same(_landing.get(key, null), p):
				_landing.erase(key)
			queue_redraw())
		p["tween"] = tw
		_landing[key] = p
		return true
	return false


## The tag names pulsing for a landing now (tests).
func landing() -> PackedStringArray:
	return PackedStringArray(_landing.keys())


static func _caption_words(a: Array) -> String:
	var parts := PackedStringArray()
	for c in a:
		parts.append(String(c[1]))
	return "|".join(parts)


func _note_caption_change(new: Array) -> void:
	if captions.is_empty() or _caption_words(captions) == _caption_words(new) or not Motion.live(&"caption_crossfade") or not is_inside_tree():
		return
	var order := captions.duplicate()
	order.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	_old_captions = []
	for k in mini(order.size(), _caption_rects.size()):
		_old_captions.append([_caption_rects[k], String(order[k][1])])
	if _caption_tween != null and _caption_tween.is_valid():
		_caption_tween.kill()
	_caption_fade = 0.0
	var e := Motion.entry(&"caption_crossfade")
	_caption_tween = create_tween()
	_caption_tween.tween_method(func(v: float) -> void:
		_caption_fade = v
		queue_redraw(), 0.0, 1.0, Motion.seconds(&"caption_crossfade")).set_ease(e.ease).set_trans(e.trans)
	_caption_tween.tween_callback(func() -> void: _old_captions = [])


## A best-ICE style number for a tag: NO_VALUE when there is none yet.
static func ice_value(level: int) -> String:
	return NO_VALUE if level < 0 else str(level)


## The icon of tag `i`.
## Tag `i`'s name as drawn and measured: translated (H23 S16; the icon still follows the
## name's own key). H24 S4: `tr`, so a bar shown as given still translates its keys.
func tag_name(i: int) -> String:
	return tr(String(items[i][0])) if i >= 0 and i < items.size() else ""


## ART-10 4C: the Heat tag's band colour (Palette.heat_color, five bands); AUTO for any other
## tag (it keeps the strip's plain colours).
func heat_tone_of(i: int) -> Color:
	if icon_of(i) == StatIcon.HEAT:
		var v := String(items[i][1])
		if v.is_valid_int():
			return Palette.heat_color(int(v))
	return Palette.AUTO


func icon_of(i: int) -> StringName:
	var it: Array = items[i]
	if it.size() > 4 and String(it[4]) != "":
		return StringName(String(it[4]))
	return StatIcon.kind_for(String(it[0]))


## Width the full tags take at scale `s`.
func full_width(s: float = 1.0) -> float:
	return items.size() * (TAG_SIZE.x + TAG_GAP) * s


## The least scale full tags may shrink to at text scale `s` before the row changes look:
## FULL_MIN_FIT of it, never more than FIT_FLOOR_MAX (ART-0 C).
static func fit_floor(s: float) -> float:
	return minf(s * FULL_MIN_FIT, FIT_FLOOR_MAX)


## M14 12Q-RAID (BIG-TEXT b's rule: big text never renders smaller than at 1.0): fitted tags
## keep one row down to this tag scale (the 1.0 size) before they wrap. At 1.6 / 2.0 a page with
## a title sticker (RAID IN PROGRESS, RAID REPORT, NETRUN // RAID) left the six tags room for
## 1.0-1.1 only, under `fit_floor`'s 1.3: two rows took ~160 px of the screen and pushed the
## raid report's BACK TO THE GRID under the bottom edge.
const ROW_FLOOR := 1.0


## The least scale fitted tags keep one row at, at text scale `s`: `fit_floor`, or the 1.0 size
## when that is lower (never smaller than at 1.0; at 1.0 itself the 0.85 share still holds).
static func one_row_floor(s: float) -> float:
	return minf(fit_floor(s), ROW_FLOOR)


## Width the compact tags take at scale `s` (the least room the row needs, at 1.0).
func compact_width(s: float = 1.0) -> float:
	var total := 0.0
	for it in items:
		total += (_compact_tag_width(it) + TAG_GAP) * s
	return total


## Each tag's rect (local), as laid out now.
func tag_rects() -> Array[Rect2]:
	return _rects.duplicate()


## Width of a tag fitted to its words at scale 1.0: the longer of the name and the icon
## with its value (H22 #14).
func _fitted_tag_width(it: Array) -> float:
	var name_w := HudSkin.mono().get_string_size(tr(String(it[0])).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x + NAME_SLACK
	return maxf(PAD + name_w + PAD, _compact_tag_width(it))


## Width the fitted tags `from`..`to` (exclusive) take at scale 1.0.
func _fitted_width(from: int, to: int) -> float:
	var total := 0.0
	for i in range(from, to):
		total += _fitted_tag_width(items[i]) + TAG_GAP
	return total


func _compact_tag_width(it: Array) -> float:
	var value := String(it[1])
	var w := Palette.display().get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_SIZE).x
	if it.size() > 2 and String(it[2]) != "":
		w += 2.0 + HudSkin.mono().get_string_size(String(it[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, SUFFIX_SIZE).x
	return PAD + ICON_R * 2.0 + 5.0 + w + PAD


## The captions' widths at scale `s` (each with its gap).
func _caption_width(s: float) -> float:
	var w := 0.0
	for c in captions:
		w += Palette.mono().get_string_size(String(c[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(CAPTION_SIZE * s)).x + CAPTION_GAP * s
	return w


## Whether the captions are drawn now (outside a fight, the tags on one row).
func captions_shown() -> bool:
	return not _caption_rects.is_empty()


## The caption rects as laid out now (local).
func caption_rects() -> Array[Rect2]:
	return _caption_rects.duplicate()


func _relayout() -> void:
	var text_s := Settings.text_scale
	var n := items.size()
	var room := size.x if size.x > 1.0 else full_width(text_s)
	_rects.clear()
	_caption_rects.clear()
	# The captions take their width off the tags' room (outside a fight).
	var with_captions := not captions.is_empty() and max_height <= 0.0 and n > 0
	if with_captions:
		room = maxf(1.0, room - _caption_width(text_s))
	# The largest scale each look may take (a height cap keeps a fight's top bar as it is).
	var s := text_s
	var most := text_s
	if max_height > 0.0:
		s = minf(text_s, maxf(1.0, max_height / (TOP_ROOM + TAG_SIZE.y + BOTTOM_ROOM)))
		most = minf(text_s, maxf(1.0, max_height / (TOP_ROOM + COMPACT_H + BOTTOM_ROOM)))
	var fit_full := room / maxf(1.0, full_width(1.0))
	rows = 1
	if n == 0 or fit_full >= fit_floor(s):
		compact = false
		tag_scale = minf(s, fit_full) if n > 0 else s
		var t := tag_scale
		for i in n:
			_rects.append(Rect2(i * (TAG_SIZE.x + TAG_GAP) * t, TOP_ROOM * t, TAG_SIZE.x * t, TAG_SIZE.y * t))
	elif max_height <= 0.0:
		# Words kept (H22 #14): fitted tags on one row, else on two.
		compact = false
		var fit_one := room / maxf(1.0, _fitted_width(0, n))
		if with_captions:
			# ART-0 C: one row draws its captions at the tags' scale, so they take that much
			# room, not their size at the text scale (at 2.0 the difference made two rows).
			fit_one = (room + _caption_width(text_s)) / maxf(1.0, _fitted_width(0, n) + _caption_width(1.0))
		var split := n
		# M14 12Q-RAID: past the one-row floor the names fold first (one row of icon-and-value
		# tags, never under the 1.0 size; each name stays in its tag's tooltip, as a fight's bar);
		# two rows only when even that does not fit (a bar narrower than any 1280 screen gives).
		var whole := room + (_caption_width(text_s) if with_captions else 0.0)
		if fit_one < one_row_floor(s) and n > 1 and whole / maxf(1.0, compact_width(1.0)) >= ROW_FLOOR:
			_lay_compact(whole, ROW_FLOOR, s)
		elif fit_one < one_row_floor(s) and n > 1:
			rows = 2
			split = ceili(n / 2.0)
			# HEAT-ALL: never below the compact floor: the Heat gauge shares the bar, and a bar with almost no
			# room left for the tags (a very long title) must still draw them (a zero font size is an error).
			tag_scale = clampf(room / maxf(1.0, maxf(_fitted_width(0, split), _fitted_width(split, n))), COMPACT_SCALE_FLOOR, s)
		else:
			tag_scale = minf(s, fit_one)
		var t := tag_scale
		var x := 0.0
		for i in (n if not compact else 0):
			if i == split:
				x = 0.0
			var row := 0 if i < split else 1
			var w := _fitted_tag_width(items[i]) * t
			_rects.append(Rect2(x, (TOP_ROOM + row * (TAG_SIZE.y + TOP_ROOM)) * t, w, TAG_SIZE.y * t))
			x += w + TAG_GAP * t
	else:
		_lay_compact(room, COMPACT_SCALE_FLOOR, most)
	if with_captions and rows == 1 and not compact:
		_place_captions()
	var h := (TOP_ROOM + (COMPACT_H if compact else TAG_SIZE.y) + BOTTOM_ROOM + (rows - 1) * (TAG_SIZE.y + TOP_ROOM)) * tag_scale
	if not is_equal_approx(custom_minimum_size.y, h):
		custom_minimum_size.y = h
	queue_redraw()


## Lays the tags out compact (icon and value) on one row in `room` px, at the scale that fits,
## between `least` and `most`.
func _lay_compact(room: float, least: float, most: float) -> void:
	compact = true
	tag_scale = clampf(room / maxf(1.0, compact_width(1.0)), least, maxf(least, most))
	var x := 0.0
	for it in items:
		var w := _compact_tag_width(it) * tag_scale
		_rects.append(Rect2(x, TOP_ROOM * tag_scale, w, COMPACT_H * tag_scale))
		x += w + TAG_GAP * tag_scale


## Moves the tags right to make room for each caption before its group's first tag.
func _place_captions() -> void:
	var t := tag_scale
	var order := captions.duplicate()
	order.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	var shift := 0.0
	var next_cap := 0
	for i in _rects.size():
		while next_cap < order.size() and int(order[next_cap][0]) == i:
			var words := String(order[next_cap][1])
			var w := Palette.mono().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(CAPTION_SIZE * t)).x
			var at := _rects[i].position.x + shift
			_caption_rects.append(Rect2(at, _rects[i].position.y, w, _rects[i].size.y))
			shift += w + CAPTION_GAP * t
			next_cap += 1
		_rects[i].position.x += shift


## The caption index under `at` (local), or -1.
func caption_at(at: Vector2) -> int:
	for i in _caption_rects.size():
		if _caption_rects[i].has_point(at):
			return i
	return -1


## The tag index under `at` (local), or -1.
func tag_at(at: Vector2) -> int:
	for i in _rects.size():
		var r := _rects[i]
		if at.x >= r.position.x and at.x <= r.end.x and (rows == 1 or (at.y >= r.position.y - TOP_ROOM * tag_scale and at.y <= r.end.y)):
			return i
	return -1


func _get_tooltip(at_position: Vector2) -> String:
	var ci := caption_at(at_position)
	if ci >= 0:
		var order := captions.duplicate()
		order.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
		_tip_title = String(order[ci][1])
		return UiTip.fold(String(order[ci][2]) if order[ci].size() > 2 else "")
	var i := tag_at(at_position)
	if i < 0:
		return ""
	var it: Array = items[i]
	_tip_title = tr(String(it[0]))
	var tip := String(it[3]) if it.size() > 3 else ""
	if tip == "":
		tip = "%s: %s%s" % [String(StatIcon.NAMES.get(icon_of(i), String(it[0]).capitalize())), String(it[1]), String(it[2]) if it.size() > 2 else ""]
	return UiTip.fold(tip)


func _make_custom_tooltip(for_text: String) -> Object:
	return UiTip.make(for_text, _tip_title) if for_text != "" else null


func _draw() -> void:
	var s := tag_scale
	if not _caption_rects.is_empty():
		var order := captions.duplicate()
		order.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
		var cfs := roundi(CAPTION_SIZE * s)
		var mono := Palette.mono()
		for k in mini(order.size(), _caption_rects.size()):
			var cr := _caption_rects[k]
			draw_line(Vector2(cr.end.x + CAPTION_GAP * s * 0.5, cr.position.y), Vector2(cr.end.x + CAPTION_GAP * s * 0.5, cr.end.y), Color(Palette.CELL_ACID, CAPTION_LINE_ALPHA * _caption_fade), CAPTION_LINE_W)
			HighContrast.draw_text(self, mono, Vector2(cr.position.x, cr.get_center().y + mono.get_ascent(cfs) * 0.5 - mono.get_descent(cfs) * CAPTION_DESCENT_SHARE), String(order[k][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, cfs, Color(Palette.CELL_ACID, _caption_fade))
		# The old captions fade out where they were (the cross-fade).
		for oc in _old_captions:
			var orr: Rect2 = oc[0]
			HighContrast.draw_text(self, mono, Vector2(orr.position.x, orr.get_center().y + mono.get_ascent(cfs) * 0.5 - mono.get_descent(cfs) * CAPTION_DESCENT_SHARE), String(oc[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, cfs, Color(Palette.CELL_ACID, 1.0 - _caption_fade))
	for i in mini(items.size(), _rects.size()):
		var it: Array = items[i]
		var box := _rects[i]
		draw_set_transform(box.get_center(), 0.0, Vector2.ONE * _bump_scale(String(it[0])))
		var r := Rect2(-box.size * 0.5, box.size)
		HudSkin.draw_terminal_panel(self, r, EDGES[i % EDGES.size()], HudSkin.TERMINAL_BG)
		var value := shown_value(i)
		var vs := roundi(VALUE_SIZE * s)
		var icon_c: Vector2
		var value_at: Vector2
		if compact:
			icon_c = r.position + Vector2(PAD + ICON_R, COMPACT_H * 0.5) * s
			value_at = r.position + Vector2(PAD + ICON_R * 2.0 + 5.0, COMPACT_H * 0.5 + VALUE_SIZE * 0.36) * s
		else:
			HighContrast.draw_text(self, HudSkin.mono(), r.position + Vector2(PAD, 14) * s, tag_name(i).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 10.0 * s, roundi(NAME_SIZE * s), HudSkin.TERMINAL_TEXT)
			icon_c = r.position + Vector2(PAD + ICON_R, 30) * s
			value_at = r.position + Vector2(PAD + ICON_R * 2.0 + 5.0, 38) * s
		# ART-10 4C (audit P2, §2.8): Heat's icon and value in its band's colour; the rest plain.
		var heat_tone := heat_tone_of(i)
		StatIcon.draw(self, icon_c, ICON_R * s, icon_of(i), heat_tone if heat_tone != Palette.AUTO else HudSkin.TERMINAL_TEXT)
		HighContrast.draw_text(self, Palette.display(), value_at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, vs, heat_tone if heat_tone != Palette.AUTO else HudSkin.TERMINAL_HI)
		if it.size() > 2 and String(it[2]) != "":
			var vw := Palette.display().get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, vs).x
			HighContrast.draw_text(self, HudSkin.mono(), value_at + Vector2(vw + SUFFIX_OFFSET_X * s, -SUFFIX_OFFSET_Y * s), String(it[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(SUFFIX_SIZE * s), HudSkin.TERMINAL_TEXT)
		if _refused_tag != "" and String(it[0]) == _refused_tag:
			# ANIM-R2 E9: a refusal for want of this (Cycles): the tag flashes red and
			# "PRICE > MONEY" shows under it.
			var red := Color(REFUSED_COLOR, maxf(REFUSED_MIN_ALPHA, refusal_alpha))
			draw_rect(r, Color(red, red.a * REFUSED_FILL), true)
			draw_rect(r, red, false, REFUSAL_EDGE_W)
			var rfs := roundi(VALUE_SIZE * s * REFUSED_TEXT_SHARE)
			# ANIM-R4 C7: wider than its tag, the words wrap at their dot (NEED 53 over HAVE 5):
			# on one line they ran past the Mainframe's panel edge at 1.6.
			var lines := refusal_lines(_refused_text, r.size.x, rfs)
			for li in lines.size():
				var tw := Palette.display().get_string_size(lines[li], HORIZONTAL_ALIGNMENT_LEFT, -1, rfs).x
				var at := Vector2(r.get_center().x - tw * 0.5, r.end.y + rfs * (li + 1))
				draw_string_outline(Palette.display(), at, lines[li], HORIZONTAL_ALIGNMENT_LEFT, -1, rfs, REFUSAL_OUTLINE_W, Palette.NIGHT_SKY)
				HighContrast.draw_text(self, Palette.display(), at, lines[li], HORIZONTAL_ALIGNMENT_LEFT, -1, rfs, red)
		if dimmed_icons.has(icon_of(i)):
			draw_rect(r, Color(Palette.NIGHT_SKY, DIM_ALPHA), true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
