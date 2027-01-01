class_name FwNf44
extends RefCounted
## NF44P (art NF44, kit art-pass dd4c670d): loader and small builders for the three fight pieces drawn from the kit's refs (the guide tape and
## arrow, the bench assist sheet, the boss marks). The kit's json files hold units in its 1280x720 frame; the game's frame is 1920x1080, so a piece is
## built in kit units under a node scaled by K, from the @2x pngs (copied to assets/fw/kit/nf44/<piece>/). Pure helpers: no state.

const REL := "nf44/"
## Game frame px per kit px (1920 / 1280).
const K: float = 1.5
## Sticker lift on hover / select (kit px): the body rises and its shadow grows and drops; there is no outline (designer standing rule, until NF43).
const LIFT_PX: float = 3.0
const LIFT_SHADOW := Vector2(1.5, 3.5)
const LIFT_SHADOW_ALPHA: float = 0.4


## A kit piece's json (fight_guide / bench_assist / boss_marks).
static func data(piece: String) -> Dictionary:
	return FwKit.json("%s%s/%s.json" % [REL, piece, piece])


## A piece's @2x png as a texture (null when missing).
static func tex(piece: String, name_: String) -> Texture2D:
	return FwKit.texture("%s%s/%s@2x.png" % [REL, piece, name_])


## A json [x, y, w, h] as a Rect2 (kit px).
static func rect(a: Array) -> Rect2:
	return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3]))


## A json [r, g, b] (0..255) as a Color.
static func colour(a: Array) -> Color:
	return Color.from_rgba8(int(a[0]), int(a[1]), int(a[2]))


## The png at its kit size (the @2x pixels halved), top left at `at` (kit px).
static func image(piece: String, name_: String, at: Vector2) -> TextureRect:
	var t: Texture2D = tex(piece, name_)
	var r := TextureRect.new()
	r.name = name_
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if t != null:
		r.size = t.get_size() * 0.5
	r.position = at
	return r


## The png stretched as a 9-slice to `size_kit` (kit px), margins [l, t, r, b] in kit px, top left at `at`.
static func nine(piece: String, name_: String, margins: Array, size_kit: Vector2, at: Vector2) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.name = name_
	n.texture = tex(piece, name_)
	n.patch_margin_left = int(margins[0]) * 2
	n.patch_margin_top = int(margins[1]) * 2
	n.patch_margin_right = int(margins[2]) * 2
	n.patch_margin_bottom = int(margins[3]) * 2
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	n.size = size_kit * 2.0
	n.scale = Vector2(0.5, 0.5)
	n.position = at
	return n


## Raises (on) or lowers a sticker: `body` rises by LIFT_PX; `shadow` drops and grows by LIFT_SHADOW. Both carry meta "rest" (Vector2); the shadow also
## "alpha" (resting) and "alpha_lift" (lifted).
static func set_lifted(body: Control, shadow: Control, on: bool) -> void:
	var b: Vector2 = body.get_meta("rest") as Vector2
	body.position = b + (Vector2(0.0, -LIFT_PX) if on else Vector2.ZERO)
	var s: Vector2 = shadow.get_meta("rest") as Vector2
	shadow.position = s + (LIFT_SHADOW if on else Vector2.ZERO)
	shadow.modulate.a = float(shadow.get_meta("alpha_lift" if on else "alpha"))


## A font file of the repo with a glyph tracking of `track` px (kit px; already multiplied by the text supersample by the caller).
static func font(name_: String, track: float = 0.0) -> Font:
	var f: Font = FwKit.font(name_)
	if track == 0.0 or f == null:
		return f
	var v := FontVariation.new()
	v.base_font = f
	v.spacing_glyph = roundi(track)
	return v


## A black copy of a png under a sticker (its shadow), at `at` (kit px): `rest_alpha` resting, LIFT_SHADOW_ALPHA lifted. Meta "rest" / "alpha" / "alpha_lift" for set_lifted.
static func shadow_of(piece: String, name_: String, at: Vector2, rest_alpha: float) -> TextureRect:
	var sh: TextureRect = image(piece, name_, at)
	sh.name = "Shadow_" + name_
	sh.modulate = Color(FwKit.BLACK, rest_alpha)
	sh.set_meta("rest", at)
	sh.set_meta("alpha", rest_alpha)
	sh.set_meta("alpha_lift", LIFT_SHADOW_ALPHA)
	return sh


## An empty holder for a sticker's body parts (so one move lifts them together), resting at `at` (kit px).
static func body_node(at: Vector2) -> Control:
	var c := Control.new()
	c.name = "Body"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = at
	c.set_meta("rest", at)
	return c


## STFX4: gives a button whose art is its own child nodes (PNG pieces, nine-patches, FwNf44Text) the kit sticker: hover peels a corner,
## `set_lifted` lifts it. `face` is the sticker's rect in the button's space (the art's png, its paper rim included). The art is drawn once into
## the fx's snapshot (`paint_tree`) and the nodes hide while the fx shows. The old body / shadow lift is not used with it.
static func wear_sticker(btn: Button, face: Rect2) -> StickerFx:
	var fx: StickerFx = StickerFx.attach(btn)
	fx.hides_host = false
	fx.set_painter(func(ci: CanvasItem, origin: Vector2) -> void: paint_tree(ci, btn, Transform2D(0.0, origin), Palette.NO_TINT), face)
	fx.visibility_changed.connect(func() -> void:
		for c in btn.get_children():
			if c is CanvasItem and not c is StickerFx:
				(c as CanvasItem).visible = not fx.visible)
	btn.mouse_entered.connect(func() -> void: fx.hover_enter(btn.get_local_mouse_position()))
	btn.mouse_exited.connect(fx.hover_exit)
	return fx


## Draws the children of `node` (not `node` itself) onto `ci` with their own transforms and modulates: TextureRect, NinePatchRect and FwNf44Text.
static func paint_tree(ci: CanvasItem, node: Node, parent_xf: Transform2D, parent_mod: Color) -> void:
	for ch in node.get_children():
		var c := ch as Control
		if c == null or c is StickerFx:
			continue
		var xf: Transform2D = parent_xf * c.get_transform()
		var mod: Color = parent_mod * c.modulate
		ci.draw_set_transform_matrix(xf)
		if c is TextureRect:
			var tr_: TextureRect = c as TextureRect
			if tr_.texture != null:
				ci.draw_texture_rect(tr_.texture, Rect2(Vector2.ZERO, tr_.size), false, mod)
		elif c is NinePatchRect:
			var np: NinePatchRect = c as NinePatchRect
			if np.texture != null:
				var sb := StyleBoxTexture.new()
				sb.texture = np.texture
				sb.texture_margin_left = float(np.patch_margin_left)
				sb.texture_margin_top = float(np.patch_margin_top)
				sb.texture_margin_right = float(np.patch_margin_right)
				sb.texture_margin_bottom = float(np.patch_margin_bottom)
				sb.modulate_color = mod
				ci.draw_style_box(sb, Rect2(Vector2.ZERO, np.size))
		elif c is FwNf44Text:
			(c as FwNf44Text).paint(ci, mod)
		paint_tree(ci, c, xf, mod)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
