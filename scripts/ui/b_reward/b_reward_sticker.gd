class_name BRewardSticker
extends Button
## SC5b: a program as the fight hand's die-cut sticker (kind silhouette, pictogram, name, type plate, cost coin) on a
## notebook page: the same DefaceDraw / DefaceLook / CardIcons drawing as the hand, larger. A press selects (the page
## decides); the picked one lifts and carries the page's single halo. The rules text lives beside it on the page.

## The card's content key, its upgrade level and its data (read only).
var k: String = ""
var up: int = 0
var d: BCardData = null
## Selected on the page (lifted, one halo).
var selected: bool = false
var _hot: bool = false
var _paint: Control = null
## r3: the acid halo drawn on the die-cut outline (AcidHalo.frame_on hands it here) and its breath (0..1).
var _halo: bool = false
var _pulse: float = 0.0
## The sticker body inside its box (share). Its tilt, border, shadow and lift: NotebookLook's Sticker group (r3).
const BODY_SHARE := 0.8
## A box narrower than this drops the type plate.
const COMPACT_W := 110.0
## EV1: the tag's smallest text px (the rarity colour is the page halo, RarityHalo; common, starter and junk have the tag only).
## FWB15b: a four-wedge card id has no BCardData; the sticker then shows the kit card face (the same baked face as the fight hand) inside
## the sticker's own tilt, shadow, selection loop and cost pen. The face's share of the sticker body (its paper border is part of the face).
const FW_FACE_SHARE := 1.25
## FWB15b: the four-wedge card behind `k` (null for a Takeover card) and its baked kit face (null until baked).
var fw_data: FwCardData = null
var _face_of := ""
var fw_face: Texture2D = null


## RAR4: the halo tier of a kit card face (its rarity code; common and the dead card have none).
const FW_TIERS: Dictionary = {"U": "uncommon", "R": "rare", "Q": "unique"}
## RAR4: the page layer that paints the rarity halo behind the sticker (null without a tier).
var halo_layer: RarityHaloLayer = null


func fw_halo_tier() -> String:
	return String(FW_TIERS.get(fw_data.rarity, "")) if fw_data != null else ""


## RAR4: the halo's tier: a kit face's rarity code, else the card's rarity word; "" for a tier without a halo.
func halo_tier() -> String:
	var t: String = fw_halo_tier() if fw_data != null else rarity_word()
	return t if RarityHalo.has_halo(t) else ""


## RAR4: the sticker box the halo is sized by: the sticker's rect; a kit face: until its silhouette is known, the face's drawn square.
func halo_box() -> Vector2:
	if fw_data != null:
		var side: float = minf(size.x, size.y) * BODY_SHARE * FW_FACE_SHARE
		return Vector2(side, side)
	return size


## RAR4: slot cap A on the reward row: the distance to the neighbouring slot's midline on each side (page px; < 0 = free side).
func set_rarity_cap(left: float, right: float) -> void:
	if halo_layer != null:
		halo_layer.set_cap(left, right)


## Builds the sticker of card `key` at upgrade `p_up` in a box of `p_size`. `of`: the four-wedge content of its campaign (null: the export's).
func setup(key: String, p_up: int, data: BCardData, p_size: Vector2, of: FwContent = null) -> BRewardSticker:
	var fw := of if of != null else FwContent.shared()
	k = key
	ArchiveLookup.tag(self, ArchiveLookup.STICKERS, key)  # PHB1: right-click looks the sticker up
	up = p_up
	d = data
	if d == null and fw.cards.has(key):
		fw_data = fw.cards[key] as FwCardData
		_face_of = key
	elif d != null and d.unique and UniqueCard.card_of(key) != "":  # the fight's own card, with its own cost
		_face_of = UniqueCard.card_of(key)
		fw_data = fw.cards[_face_of] as FwCardData
	size = p_size
	custom_minimum_size = p_size
	flat = true
	focus_mode = Control.FOCUS_NONE
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if halo_tier() != "":   # RAR4: the halo is page paint, under the sticker's own paint
		halo_layer = RarityHaloLayer.new().setup(halo_tier(), k, halo_box())
		add_child(halo_layer)
	_paint = Control.new()
	_paint.name = "Paint"
	_paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.size = p_size
	_paint.draw.connect(_draw_sticker)
	add_child(_paint)
	fx = StickerFx.attach(self)
	fx.set_painter(_paint_at, Rect2((p_size - p_size * BODY_SHARE) * 0.5, p_size * BODY_SHARE), BODY_MARGIN)
	fx.visibility_changed.connect(_paint.queue_redraw)
	if halo_layer != null:
		halo_layer.follow(fx)
	# PTS1 RW13: the cost is a circled grease-pen number over the sticker's corner, never printed on its face
	var dl: DefaceLook = DefaceLook.shared()
	var corner: Vector2 = -p_size * BODY_SHARE * 0.5 + Vector2.ONE * dl.cost_dot_px * 0.4
	if fw_data == null:   # FWB15b: the kit face prints its own cost
		BCostPen.attach(self, _cost_text(), p_size * 0.5 + corner.rotated(deg_to_rad(tilt_deg())), dl.cost_dot_px + 2.0)
	mouse_entered.connect(func() -> void: _set_hot(true))
	mouse_exited.connect(func() -> void: _set_hot(false))
	return self


## STFX3: the sticker's overlay (hover peels a corner, a pick lifts it, a play slams and dissolves it).
var fx: StickerFx = null
## The snapshot's margin round the body (the tilt, the die-cut rim and the shadow).
const BODY_MARGIN := 28.0
## The paper rim a sticker with a spray has round its own: its face this far out, so much lighter that its edge is white.
const RIM_PX := 4.0
const RIM_STEPS := 16
const OVER_WHITE := 40.0


func _ready() -> void:
	if fw_data != null:
		_bake_fw_face()


## FWB15b: bakes the kit face of a four-wedge card (cached by id, shared with the fight hand) and redraws.
func _bake_fw_face() -> void:
	var tex: Texture2D = await FwCardView.baked_texture(self, _face_of, fw_data)
	if tex == null or not is_inside_tree():
		return
	fw_face = tex
	if halo_layer != null:   # RAR4: a loot face's halo is sized by its silhouette's bbox
		halo_layer.set_box(_face_bbox(tex))
	if fx != null:
		fx.invalidate()
	if _paint != null:
		_paint.queue_redraw()


## RAR4: the drawn bbox of a baked face's silhouette (px of this sticker): the texture's opaque rect scaled to the face's drawn side.
func _face_bbox(tex: Texture2D) -> Vector2:
	var drawn: Vector2 = halo_box()
	var img: Image = tex.get_image() if tex != null else null
	if img == null or img.is_empty():
		return drawn
	var r: Rect2i = img.get_used_rect()
	if r.size.x <= 0 or r.size.y <= 0:
		return drawn
	return Vector2(float(r.size.x) / float(img.get_width()) * drawn.x, float(r.size.y) / float(img.get_height()) * drawn.y)


## Re-reads `selected` (the page set it) and redraws.
func set_selected(on: bool) -> void:
	selected = on
	if fx != null:
		fx.set_lifted(on)
	if _paint != null:
		_paint.queue_redraw()


## AcidHalo (r3): this sticker carries the page's one selection mark. CO2 batch 1: the mark is the grease pencil
## loop round the sticker body (SelectionLoop, seeded by the card key), not an acid glow on the outline.
func set_halo(on: bool) -> void:
	if on == _halo:
		return
	_halo = on
	var body: Vector2 = size * BODY_SHARE
	SelectionLoop.show(self, Rect2((size - body) * 0.5, body), absi(k.hash()), on)
	if _paint != null:
		_paint.queue_redraw()


## AcidHalo (r3): the halo's breath (0 at rest, 1 at its peak).
func halo_pulse(p: float) -> void:
	_pulse = p
	if _paint != null:
		_paint.queue_redraw()


## The resting tilt (degrees): the look's, turned by a jitter fixed by the card key (deterministic, no RNG).
func tilt_deg() -> float:
	var nb: NotebookLook = NotebookLook.shared()
	var h: int = absi(k.hash()) % 2001
	return nb.sticker_tilt + nb.sticker_tilt_jitter * (float(h) / 1000.0 - 1.0)


## r4: the bevel's light: the outline's top run (the points above the centre, in order round it), just inside it.
static func _rim(ci: CanvasItem, p: PackedVector2Array, ink: Color) -> void:
	var n: int = p.size()
	var start: int = -1
	for i in n:
		if p[i].y >= 0.0 and p[(i + 1) % n].y < 0.0:
			start = (i + 1) % n
			break
	if start < 0:
		return
	var run := PackedVector2Array()
	var i: int = start
	while p[i].y < 0.0 and run.size() < n:
		run.append(p[i] + Vector2(0, 1.2))
		i = (i + 1) % n
	if run.size() > 1:
		ci.draw_polyline(run, ink, 1.4, true)


## The rarity shown for this card: the template's five-step rarity when it has one, else the old one, lower case.
func rarity_word() -> String:
	if d == null:
		return "common"
	return (d.rarity5 if d.rarity5 != "" else d.rarity).to_lower()


func _set_hot(on: bool) -> void:
	_hot = on
	if fx != null:
		if on:
			fx.hover_enter(Vector2(size.x, 0.0))  # the right corner: its cost is on the left one
		else:
			fx.hover_exit()
	if _paint != null:
		_paint.queue_redraw()


func _name_text() -> String:
	return ContentText.t(d, "display_name") if d != null else k  # PTK2 UP1: an upgrade is the UPGRADE tag (UpgradeTag)


func _cost_text() -> String:
	if fw_data != null:
		return "X" if fw_data.cost_x else str(fw_data.cost)
	if d == null:
		return "?"
	if (d.cost_x and up == 0) or (d.cost_x_up1 and up >= 1):
		return "X"
	return str(d.cost_up1 if up >= 1 and d.cost_up1 > 0 else d.cost)


func _plate_text() -> String:
	if d == null:
		return ""
	if d.kind == "POWER":
		return "POWER"
	return (d.archetype_name if d.archetype_name != "" else d.kind).to_upper()


func _draw_sticker() -> void:
	if fx != null and fx.visible:
		return   # the StickerFx shows the sticker (peeled, lifted, dissolving)
	_paint_at(_paint, Vector2.ZERO)


## STFX3: paints the sticker at rest onto `ci` (the paint layer, or the StickerFx's snapshot) with this control's (0, 0) at `origin`.
## Hover is a peel and a pick a lift (StickerFx), never a lift of its own; the rarity halo is page paint (RarityHaloLayer).
func _paint_at(ci: CanvasItem, origin: Vector2) -> void:
	var look: DefaceLook = DefaceLook.shared()
	var nb: NotebookLook = NotebookLook.shared()
	var lift: float = 0.0
	var body: Vector2 = size * BODY_SHARE
	var shape: PackedVector2Array = DefaceDraw.silhouette(look.kind_shape(d.kind if d != null else ""), body)
	var scale_k: float = clampf(size.x / 180.0, 0.4, 1.0)  # a mini sticker keeps its border in proportion
	var border: float = look.die_cut_for(look.name_px) * nb.sticker_border_k * scale_k
	var outline: Array = Geometry2D.offset_polygon(shape, border, Geometry2D.JOIN_ROUND)
	# r3: the soft shadow the vinyl lays on the paper (it grows and falls away as the sticker lifts)
	var pick_k: float = nb.sticker_pick_scale if selected else 1.0  # r4: the pick reads first
	var turn: float = deg_to_rad(tilt_deg() + (nb.sticker_pick_tilt if selected else 0.0))
	ci.draw_set_transform(origin + size * 0.5, turn, Vector2.ONE * pick_k)
	var sh_off: Vector2 = nb.sticker_shadow_offset * scale_k + Vector2(0, lift * 0.5)
	var n_sh: int = maxi(1, nb.sticker_shadow_passes)
	for i in (0 if fw_data != null else n_sh):   # FWB15b: a kit face carries its own die-cut shadow
		var grow: float = (nb.sticker_shadow_blur * scale_k + lift * 0.4) * float(i + 1) / float(n_sh)
		var sc: Color = nb.sticker_shadow
		sc.a *= (1.0 - lift / maxf(1.0, nb.sticker_lift_px) * 0.35) / float(n_sh)
		for p in Geometry2D.offset_polygon(shape, border + grow, Geometry2D.JOIN_ROUND):
			var moved := PackedVector2Array()
			for v in p:
				moved.append(v + sh_off)
			ci.draw_colored_polygon(moved, sc)
	ci.draw_set_transform(origin + size * 0.5, turn, Vector2.ONE * pick_k)
	if fw_data != null:   # FWB15b: the kit face stands in for the silhouette, icon, name and plate (it carries its own paper die-cut)
		if fw_face != null:
			var side_px: float = minf(body.x, body.y) * FW_FACE_SHARE
			var at := Rect2(Vector2.ONE * side_px * -0.5, Vector2.ONE * side_px)
			if halo_layer != null and halo_layer.visible:  # a wider paper rim: a blue sticker sank into its blue spray
				var paper := Palette.NO_TINT * OVER_WHITE
				paper.a = 1.0
				for i in RIM_STEPS:
					ci.draw_texture_rect(fw_face, Rect2(at.position + Vector2.from_angle(TAU * i / RIM_STEPS) * RIM_PX, at.size), false, paper)
			ci.draw_texture_rect(fw_face, at, false)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	# CO2 batch 1: the selection is the pencil loop (SelectionLoop, set_halo), no acid glow round the die-cut
	var kc: Color = look.kind_color(d.kind if d != null else "")
	# r4: the vinyl's thickness: the die-cut edge's side showing under it
	var side: Color = look.die_cut.darkened(nb.sticker_side_shade)
	for p in outline:
		for j in range(int(ceil(nb.sticker_thick_px * scale_k)), 0, -1):
			var dn := PackedVector2Array()
			for v in p:
				dn.append(v + Vector2(0, float(j)))
			ci.draw_colored_polygon(dn, side)
	DefaceDraw.die_cut(ci, shape, kc, look, border, false, lift)
	# r4: the bevel's light along the die-cut's top rim
	for p in outline:
		_rim(ci, p, nb.sticker_bevel)
	# RAR5: no corner word tag; the rarity is the page halo behind the sticker (RAR4)
	# PTH1 RW9 (CB10 / CB11): the same dog-ear as the fight hand: the mouse on it folds the corner, a pick opens it (peeled)
	var icons: CardIconLook = CardIconLook.shared()
	CardIcons.draw(ci, icons, k, body * icons.hand_at, body.y * icons.hand_share, icons.hand_keyline_share, Palette.NO_TINT)
	var disp: Font = Palette.display()
	var nm: String = _name_text()
	var npx: int = look.name_px
	while npx > look.plate_px and disp.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, npx).x > body.x * 0.9:
		npx -= 1
	var nw: float = disp.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, npx).x
	var base := Vector2(-nw * 0.5, npx * 0.3)
	ci.draw_string_outline(disp, base, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, npx, int(look.keyline_px * 3.0), look.keyline)
	ci.draw_string(disp, base, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, npx, look.die_cut)
	if up > 0:
		UpgradeTag.draw(ci, Transform2D(turn, size * 0.5).scaled_local(Vector2.ONE * pick_k), base, nw, npx, look)
	if size.x >= COMPACT_W:
		var plate: String = _plate_text()
		var pw: float = disp.get_string_size(plate, HORIZONTAL_ALIGNMENT_LEFT, -1, look.plate_px).x + 8.0
		var pr := Rect2(Vector2(-pw * 0.5, npx * 0.45), Vector2(pw, look.plate_px + 4.0))
		var aimed: bool = d != null and TakeoverSession.TARGETED.has(d.target)
		ci.draw_rect(pr, look.plate_aimed if aimed else look.plate_free)
		ci.draw_string(disp, pr.position + Vector2(4, look.plate_px + 1.0), plate, HORIZONTAL_ALIGNMENT_LEFT, -1, look.plate_px,
			look.keyline)
	# PTS1 RW13: no printed cost coin (BCostPen circles the number in grease pen)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
