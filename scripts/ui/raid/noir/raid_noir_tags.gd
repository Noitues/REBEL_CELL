class_name RaidNoirTags
extends Control
## A-196 raid noir stage (integration): the noir planning layer's node tags over the stage picture (the N5 concept's
## compact "C2 . TARGET . STASH 0/1"): per node building a short leader from its roof to a glass chip in its role's
## ink, and per crew member stashed there a round badge with their initial and "<CALLSIGN> STASHED". View only: the
## raid view fills `tags` (Call Down) from the stage's node tops projected through the seated camera and the
## campaign's stations; it never changes state.

## [{at: Vector2 (picture px, the roof's centre), text, ink, crew: PackedStringArray (callsigns)}].
var tags: Array[Dictionary] = []
## A-196 blend: the placement cells' bounds (picture px) the tags keep clear of.
var avoid: Array[Rect2] = []
## A-203 pass 4: the rect the chips stay inside (picture px; no area = the whole picture), and the briefing's threat:
## the corp's route from its end to our HQ (picture px), drawn dashed with arrowheads in `threat_ink`.
var safe: Rect2 = Rect2()
var threat: PackedVector2Array = PackedVector2Array()
var threat_ink: Color = Color.WHITE
var look: RaidNoirStageLook = RaidNoirStageLook.shared()


func _init() -> void:
	name = "RaidNoirTags"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The corp's route to our HQ: dashes over a dark edge, an arrowhead every so often pointing the way.
func _threat() -> void:
	var acc: float = 0.0
	for i in range(1, threat.size()):
		var a: Vector2 = threat[i - 1]
		var b: Vector2 = threat[i]
		if a == Vector2.INF or b == Vector2.INF:
			continue
		var L: float = a.distance_to(b)
		var d: Vector2 = (b - a) / maxf(L, 0.001)
		var t: float = 0.0
		while t < L:
			var e: float = minf(t + 14.0, L)
			draw_line(a + d * t, a + d * e, Color(Palette.NET_BG_OUTER, 0.8), 6.0)
			draw_line(a + d * t, a + d * e, threat_ink, 3.0)
			t = e + 9.0
		acc += L
		if L > 60.0:
			var m: Vector2 = a + d * L * 0.5
			var o: Vector2 = d.orthogonal()
			draw_colored_polygon(PackedVector2Array([m + d * 12.0, m - d * 8.0 + o * 10.0, m - d * 8.0 - o * 10.0]), threat_ink)


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var mono: Font = load(Palette.FONT_MONO) as Font
	if mono != null:
		font = mono
	var fs: int = look.tag_px
	if threat.size() > 1:
		_threat()
	var laid: Array[Rect2] = []
	for t: Dictionary in tags:
		var at: Vector2 = t["at"]
		if at == Vector2.INF:
			continue
		var ink: Color = t["ink"]
		var chip_at: Vector2 = at + look.tag_offset
		# int22: a tag that would sit under the top HUD band drops below its anchor instead
		if chip_at.y < look.tag_top_min_px:
			chip_at.y = at.y - look.tag_offset.y
		# A-196 blend: a tag never lies over a placement cell (pushed up until clear)
		var tw0: float = font.get_string_size(String(t["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + look.tag_pad * 2.0
		for k in look.tag_avoid_tries:
			var rr := Rect2(chip_at - Vector2(0.0, fs * 0.8), Vector2(tw0, fs * 1.6))
			var hit: bool = false
			for a: Rect2 in avoid + laid:
				if a.intersects(rr):
					hit = true
					break
			if not hit:
				break
			chip_at.y -= look.tag_avoid_step
		if safe.has_area():
			chip_at.x = clampf(chip_at.x, safe.position.x, maxf(safe.position.x, safe.end.x - tw0))
			chip_at.y = clampf(chip_at.y, safe.position.y + fs * 0.8, maxf(safe.position.y + fs * 0.8, safe.end.y - fs * 0.8))
		var text: String = String(t["text"])
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var r := Rect2(chip_at - Vector2(0.0, fs * 0.8), Vector2(w + look.tag_pad * 2.0, fs * 1.6))
		laid.append(r.grow(4.0))
		draw_line(at, Vector2(r.position.x, r.get_center().y), Color(ink, look.tag_leader_alpha), look.tag_leader_px, true)
		draw_circle(at, look.tag_leader_px * 1.8, ink)
		draw_rect(r, Color(Palette.NOIR_SKY, look.tag_fill_alpha))
		draw_rect(r, ink, false, look.tag_edge_px)
		draw_string(font, Vector2(r.position.x + look.tag_pad, r.get_center().y + fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
		var crew: PackedStringArray = t.get("crew", PackedStringArray())
		var by: float = r.end.y + look.badge_r + look.tag_pad
		for cs in crew:
			var bc := Vector2(r.position.x + look.badge_r, by)
			draw_circle(bc, look.badge_r + look.tag_edge_px, Palette.NOIR_NODE_CYAN)
			draw_circle(bc, look.badge_r, Palette.NOIR_SKY)
			var ini: String = cs.left(1).to_upper()
			var iw: float = font.get_string_size(ini, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, bc + Vector2(-iw * 0.5, fs * 0.36), ini, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Palette.TEXT_HI)
			var word: String = tr("%s STASHED") % cs.to_upper()  # TR
			var ww: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, look.badge_px).x
			var wr := Rect2(bc + Vector2(look.badge_r + look.tag_pad, -look.badge_px * 0.75), Vector2(ww + look.tag_pad * 2.0, look.badge_px * 1.5))
			draw_rect(wr, Color(Palette.NOIR_SKY, look.tag_fill_alpha))
			draw_rect(wr, Palette.NOIR_NODE_CYAN, false, 1.0)
			draw_string(font, Vector2(wr.position.x + look.tag_pad, wr.get_center().y + look.badge_px * 0.36), word, HORIZONTAL_ALIGNMENT_LEFT, -1, look.badge_px, Palette.NOIR_NODE_CYAN)
			by += look.badge_r * 2.0 + look.tag_pad
