class_name PageScan
extends RefCounted
## What a page says and with what it is said: every text and every button that shows at a still, with its size and contrast in the picture
## (px of 1920x1080). For the table of the game's one hand (docs/storyboards/ONE_HAND.md): `whole_game.py --scan`.

## Fainter than this it does not show.
const FAINT := 0.25
## A text's ground is what most of its rectangle shows: so many samples across and down.
const ACROSS := 48
const DOWN := 12
## So far (share) from the darkest and the brightest of them: a lamp behind the letters is not their ground.
const EDGE := 0.3


## One row for each text or button under `root`: {kind, text, px, color, contrast, at: [x, y, w, h], look, off, path, script}; the scripts that
## write with `draw_string` come after them, kind "drawn": those texts have to be looked at.
static func rows(root: Node, picture: Image) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var drawn := {}
	_walk(root, 1.0, picture, out, drawn)
	for path: String in drawn:
		out.append({"kind": "drawn", "script": path, "path": drawn[path]})
	return out


static func _walk(n: Node, alpha: float, picture: Image, out: Array[Dictionary], drawn: Dictionary) -> void:
	if n is CanvasLayer and not (n as CanvasLayer).visible:
		return
	if n is CanvasItem:
		var c := n as CanvasItem
		if not c.visible:
			return
		alpha *= c.modulate.a
		if alpha < FAINT:
			return
		if n is Control:
			var q := _row(n as Control, alpha * c.self_modulate.a, picture)
			if not q.is_empty():
				out.append(q)
		var script := n.get_script() as GDScript
		if script != null and not drawn.has(script.resource_path) and script.source_code.contains("draw_string"):
			drawn[script.resource_path] = String(n.get_path())
	for child in n.get_children(true):
		_walk(child, alpha, picture, out, drawn)


static func _row(c: Control, alpha: float, picture: Image) -> Dictionary:
	var text := ""
	var px := 0
	var color := Color.TRANSPARENT
	if c is RichTextLabel:
		text = (c as RichTextLabel).get_parsed_text()
		px = c.get_theme_font_size(&"normal_font_size")
		color = c.get_theme_color(&"default_color")
	elif c is Label:
		var l := c as Label
		text = l.text
		px = l.label_settings.font_size if l.label_settings != null else c.get_theme_font_size(&"font_size")
		color = l.label_settings.font_color if l.label_settings != null else c.get_theme_color(&"font_color")
	elif c is Button:
		text = (c as Button).text
		px = c.get_theme_font_size(&"font_size")
		color = c.get_theme_color(&"font_disabled_color" if (c as Button).disabled else &"font_color")
		if c.get(&"base_size") != null:  # a sticker's own lettering
			px = roundi(c.get(&"base_size"))
		elif c.get(&"step") != null:
			px = UiTheme.font_px(c.get(&"step"))
	elif not c is BaseButton:
		return {}
	var button := c is BaseButton
	if text.strip_edges() == "" and not button:
		return {}
	var to_picture := c.get_viewport().get_final_transform() * c.get_global_transform_with_canvas()
	var seen := (to_picture * Rect2(Vector2.ZERO, c.size)).intersection(Rect2(Vector2.ZERO, picture.get_size()))
	if seen.size.x < 2.0 or seen.size.y < 2.0:
		return {}
	var out := {"kind": "button" if button else "text", "text": text.strip_edges().replace("\n", " / ").left(90), "px": snappedf(px * to_picture.get_scale().y, 0.1),
		"at": [roundi(seen.position.x), roundi(seen.position.y), roundi(seen.size.x), roundi(seen.size.y)], "path": String(c.get_path()), "script": _script_of(c)}
	if color.a > 0.0:
		var ground := _ground(picture, seen, color)
		var ink := ground.lerp(color, clampf(color.a * alpha, 0.0, 1.0))
		out["color"] = color.to_html(false)
		out["contrast"] = snappedf(contrast(ink, ground), 0.1)
	if button:
		out["off"] = (c as BaseButton).disabled
		out["look"] = _look(c)
	return out


## The script that makes it what it is, else its class.
static func _script_of(c: Control) -> String:
	var s := c.get_script() as Script
	return c.get_class() if s == null else String(s.get_global_name()) if s.get_global_name() != &"" else s.resource_path.get_file()


static func _look(c: Control) -> String:
	var said := PackedStringArray([_script_of(c)])
	for name: StringName in [&"fill", &"paint", &"step", &"px", &"font_size", &"look", &"tone"]:
		var v: Variant = c.get(name)
		if v != null and not v is Object:
			said.append("%s=%s" % [name, (v as Color).to_html(false) if v is Color else str(v)])
	var box := c.get_theme_stylebox(&"normal") if c is Button else null
	if box is StyleBoxFlat:
		said.append("box=%s edge=%s/%d" % [(box as StyleBoxFlat).bg_color.to_html(), (box as StyleBoxFlat).border_color.to_html(false), (box as StyleBoxFlat).border_width_left])
	elif box != null:
		said.append(box.get_class())
	return " ".join(said)


## What letters of `color` stand on in `r`: of what is there, by lightness, the end that is not the letters themselves.
static func _ground(picture: Image, r: Rect2, color: Color) -> Color:
	var all: Array[Color] = []
	for y in DOWN:
		for x in ACROSS:
			var p := r.position + r.size * Vector2((x + 0.5) / ACROSS, (y + 0.5) / DOWN)
			all.append(picture.get_pixel(clampi(int(p.x), 0, picture.get_width() - 1), clampi(int(p.y), 0, picture.get_height() - 1)))
	all.sort_custom(func(a: Color, b: Color) -> bool: return _light(a) < _light(b))
	var dark := all[int(all.size() * EDGE)]
	var bright := all[int(all.size() * (1.0 - EDGE))]
	return dark if contrast(color, dark) > contrast(color, bright) else bright


static func _light(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


## How far two colours are apart in lightness, 1 to 21 (WCAG).
static func contrast(a: Color, b: Color) -> float:
	var x := _light(a)
	var y := _light(b)
	return (maxf(x, y) + 0.05) / (minf(x, y) + 0.05)
