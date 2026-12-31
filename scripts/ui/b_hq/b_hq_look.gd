class_name BHqLook
extends RefCounted
## SC1 (B-107 plates `hq_recruit` / `hq_weapons` / `hq_talents` / `advance_choice`): the placeholder look tokens of the
## HQ workshop screens and the map's STAY / GO stickers, in one place art can replace. Colors come from Palette; the
## class busts reuse the old pass's bust sets (art's plates draw the old-pass busts too) until art gives the Campaign B
## classes their own. View only.

## Class -> the old-pass bust set its portrait borrows (art question: Campaign B class busts).
const CLASS_BUST: Dictionary = {"GUNNER": &"breaker", "SAPPER": &"wrecker", "HACKER": &"ghost", "FIXER": &"rigger"}
## Class -> its badge / band color on the cards (the plates: Gunner orange, Sapper violet, Hacker blue, Fixer green).
const CLASS_COLOR: Dictionary = {"GUNNER": Palette.ROUTE_ELITE, "SAPPER": Palette.NEON_VIOLET, "HACKER": Palette.THREAT_ROUTE,
	"FIXER": Palette.ROUTE_EVENT}
## A-197 (B7): class -> the pictogram on its polaroid badge (StatIcon kinds).
const CLASS_ICON: Dictionary = {"GUNNER": StatIcon.ARMORY, "SAPPER": StatIcon.EXPLOITS, "HACKER": StatIcon.TERMINAL,
	"FIXER": StatIcon.SCHEMATICS}
## The glass the roster and the cards sit on, and the card body.
const GLASS := Color(Palette.NET_BG_INNER, 0.92)
const CARD := Palette.DESK_DARK
const CARD_EDGE := Palette.PAPER
const ACTIVE := Palette.CELL_ACID
const MANILA := Palette.NOTE_PAPER
const MANILA_INK := Palette.INK
## Die-cut edge, the selected ring and the card corner (px at text 1.0).
const EDGE_PX := 3.0
## A pictogram fill darker than this luminance is drawn without the ink outline (ink on a paper tile; A-155).
const GLYPH_DARK_FILL := 0.5
const RING_PX := 4.0
const CORNER_PX := 8
## The dim over the map behind the workshop (alpha of the blur's tint).
const BACKDROP_DIM := 0.4
## Text darker than this luminance is ink on paper: it is drawn without the theme's drop shadow.
const INK_LUMA := 0.35


## The class's band color (a class with no color gets the net cyan).
static func class_color(cls: String) -> Color:
	return CLASS_COLOR.get(cls.to_upper(), PaletteSkins.chrome(Palette.NET_CYAN))


## A portrait of an operative of class `cls` (callsign `cs` picks the bust's variant, never game RNG), filling `size`.
static func bust(cls: String, cs: String, size: Vector2) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = size
	holder.size = size
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := ColorRect.new()
	bg.color = class_color(cls).darkened(0.55)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(bg)
	var set_id: StringName = CLASS_BUST.get(cls.to_upper(), &"")
	if set_id != &"" and PortraitBust.has_class(set_id):
		var tr := TextureRect.new()
		tr.texture = PortraitBust.texture(set_id, PortraitBust.variant_for(set_id, StringName(cs)), PortraitBust.Frame.IDLE)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(tr)
	return holder


## A label in the given face, size and color (the screens' lettering).
static func text(t: String, font: Font, px: int, color: Color, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
	if color.get_luminance() < INK_LUMA:
		# critic UI r1 (HQ): dark ink sits on paper; the theme's drop shadow smears it (the dossier at 1:1)
		l.add_theme_color_override("font_shadow_color", Palette.CLEAR)
	return l


## A flat box style (the cards, the glass, the manila file).
static func box(fill: Color, edge: Color, border: float, corner: int = CORNER_PX) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = edge
	sb.set_border_width_all(int(border))
	sb.set_corner_radius_all(corner)
	return sb


## CO1: the one glass (GlassPanel: cut corners, edge, inner glow) of `edge` over `fill`, padded `pad` px. Every glass panel,
## pill and rail on the Campaign B screens is this; `box` stays for paper, cards and tiles.
static func glass(edge: Color, fill: Color = GLASS, pad: float = 6.0) -> GlassPanel:
	return GlassPanel.make(edge, fill, pad)


## The words of a BENCH talent entry ({effect, n}; "" = none).
static func bench_text(e: Dictionary) -> String:
	if e.is_empty():
		return ""
	var n: int = int(e.get("n", 0))
	match String(e.get("effect", "")):
		BCellConfigData.BENCH_XP_ACTIVE:
			return String(TranslationServer.translate("BENCH: each active operative +%d XP after a netrun")) % n
		BCellConfigData.BENCH_CREDITS:
			return String(TranslationServer.translate("BENCH: +%d credits after a netrun")) % n
		BCellConfigData.BENCH_REPAIR:
			return String(TranslationServer.translate("BENCH: mends %d /root wedge after a netrun")) % n
	return ""


## Stars as text (the raid screens' asterisk stars: one per star).
static func stars(st: int) -> String:
	return "*".repeat(maxi(1, st))


## HQ3: the star glyph (a drawn five-point star) as a path: `from` lit stars, a chevron, `to` lit stars (from 0 = only
## the `to` stars). Replaces the "* > **" text stand-in; Palette tokens only.
const STAR_POINTS := 5
const STAR_INNER := 0.45
const STAR_GAP := 3.0


static func star_path(from: int, to: int, px: float, lit: Color = Palette.CELL_ACID, dim: Color = Palette.TEXT_LO) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var arrow: float = px * 0.6 if from > 0 else 0.0
	var w: float = (from + to) * (px + STAR_GAP) + arrow
	c.custom_minimum_size = Vector2(w, px)
	c.draw.connect(func() -> void:
		var x: float = 0.0
		var one := func(at: Vector2) -> void:
			var pts := PackedVector2Array()
			for i in STAR_POINTS * 2:
				var r: float = px * 0.5 * (1.0 if i % 2 == 0 else STAR_INNER)
				pts.append(at + Vector2.from_angle(-PI * 0.5 + PI * i / STAR_POINTS) * r)
			c.draw_colored_polygon(pts, lit)
		for i in from:
			one.call(Vector2(x + px * 0.5, px * 0.5))
			x += px + STAR_GAP
		if from > 0:
			var m: float = px * 0.5
			c.draw_polyline(PackedVector2Array([Vector2(x + 1.0, m - px * 0.22), Vector2(x + arrow * 0.7, m), Vector2(x + 1.0, m + px * 0.22)]), dim, 1.5)
			x += arrow
		for i in to:
			one.call(Vector2(x + px * 0.5, px * 0.5))
			x += px + STAR_GAP)
	return c


## HQ chrome cyan, re-valued by the active skin.
static func cyan() -> Color:
	return PaletteSkins.chrome(Palette.NET_CYAN)


## HQ hover glass, re-valued by the active skin.
static func bg_hot() -> Color:
	return PaletteSkins.chrome(Palette.TERMINAL_BG_HOT)


## SC1b (A-152): the weapon / device pictogram of `key` (the raid look's glyph set: `weapon_glyphs`, `device_glyphs`),
## drawn in `size` with the ink outline and `fill`; a key with no glyph yet draws its abbreviation (what art still owes
## is `missing_glyphs`). `rk` is the raid content (weapons, devices).
static func icon(rk: RaidContent, key: String, is_device: bool, size: Vector2, fill: Color = Palette.PAPER) -> Control:
	var c := Control.new()
	c.custom_minimum_size = size
	c.size = size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look: RaidLook = RaidLook.shared()
	var gid: String = glyph_id(look, rk, key, is_device)
	var abbr: String = ""
	if gid == "" or not RaidGlyphs.has(look, gid):
		var res: Resource = rk.devices.get(key) if is_device else rk.weapons.get(key)
		abbr = String(res.get("abbr")) if res != null and String(res.get("abbr")) != "" else key.left(3)
	# SC3b (A-155): 256 px glyphs down to a 20 px tile read clean only when sampled through mipmaps; the PNG imports are
	# not tracked (.gitignore *.import), so the HQ tiles draw a mipmapped copy (`glyph_mipmapped`)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var dark: bool = fill.get_luminance() < GLYPH_DARK_FILL
	c.draw.connect(func() -> void:
		if abbr == "":
			var tex: Texture2D = glyph_mipmapped(look, gid)
			var box: float = minf(size.x, size.y) * 0.84
			var r := Rect2(size * 0.5 - Vector2(box, box) * 0.5, Vector2(box, box))
			if not dark:
				# a light fill on an ink card: the raid grammar's ink outline under it (RaidGlyphs.draw's)
				var o: float = maxf(1.0, box * look.outline_share)
				for k in RaidGlyphs.OUTLINE_STEPS:
					c.draw_texture_rect(tex, Rect2(r.position + Vector2.from_angle(TAU * k / RaidGlyphs.OUTLINE_STEPS) * o, r.size), false,
						look.glyph_ink)
			# a dark fill on a paper tile: the silhouette alone (an ink outline under ink would close every cut-out)
			c.draw_texture_rect(tex, r, false, fill)
		else:
			var px: int = maxi(8, int(minf(size.x, size.y) * 0.62))
			c.draw_string(Palette.display(), Vector2(0, size.y * 0.5 + px * 0.35), abbr, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, fill))
	return c


## SC3b: the mipmapped glyph copies by glyph id.
static var _mip: Dictionary = {}


## SC3b: glyph `gid` of the raid look with mipmaps (made once per glyph from the imported texture's image).
static func glyph_mipmapped(look: RaidLook, gid: String) -> Texture2D:
	if _mip.has(gid):
		return _mip[gid]
	var src: Texture2D = RaidGlyphs.texture(look, gid)
	var out: Texture2D = src
	var img: Image = src.get_image() if src != null else null
	if img != null and not img.is_empty():
		img.decompress()
		img.generate_mipmaps()
		out = ImageTexture.create_from_image(img)
	_mip[gid] = out
	return out


## The glyph id of a weapon / device (its own, else its first role's; "" = none yet).
static func glyph_id(look: RaidLook, rk: RaidContent, key: String, is_device: bool) -> String:
	if is_device:
		return String(look.device_glyphs.get(key, ""))
	return RaidLookMarks.weapon_glyph(look, rk, key)


## The weapon and device keys that have no pictogram yet (what art still owes; sorted).
static func missing_glyphs(rk: RaidContent) -> Array[String]:
	var look: RaidLook = RaidLook.shared()
	var out: Array[String] = []
	for k in rk.weapons.keys():
		if not RaidGlyphs.has(look, glyph_id(look, rk, String(k), false)):
			out.append("weapon:" + String(k))
	for k in rk.devices.keys():
		if not RaidGlyphs.has(look, glyph_id(look, rk, String(k), true)):
			out.append("device:" + String(k))
	IdSort.sort_ids(out)
	return out


## The class badge: a round plate in the class color with the class glyph (the plates' corner badge).
static func class_badge(cls: String, size: float) -> Control:
	var c := Panel.new()
	c.add_theme_stylebox_override("panel", box(class_color(cls), Palette.PAPER, 3.0, int(size * 0.5)))
	c.custom_minimum_size = Vector2(size, size)
	c.size = Vector2(size, size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look: RaidLook = RaidLook.shared()
	var gid: String = String(look.class_glyphs.get(cls.to_upper(), ""))
	c.draw.connect(func() -> void:
		RaidGlyphs.draw(c, look, gid, Vector2(size, size) * 0.5, size * 0.6, Palette.PAPER))
	return c
