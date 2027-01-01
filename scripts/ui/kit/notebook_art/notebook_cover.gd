class_name NotebookCover
extends Control
## NB1.2 / NB1e: the cover layer of a closed ROSTER / ARCHIVE notebook, GENERATED IN CODE from (book, seed) (A-202, designer
## 2026-11-26: "the entire look procedurally generatable by the code base"). A portrait composition book, black, a cloth binding
## down the left edge (nothing is drawn over it) and on the front a clutter in four parts, by area: graffiti WORDS (35 %, the
## title's own face and forms: tags, outlined, block and full throw-ups), painted MOTIFS (30 %, `NbMotifs`: skull, gear, chip, bolt,
## robot head, mech mask, eye, circuit glyph, spray can, padlock, terminal, antenna), die-cut STICKERS and boxed stamps (15 %) and
## coloured LETTERS (20 %), with a few spray splats between. The pieces sit apart with dark cover showing between them (like
## nb_ref_1 / nb_ref_2), no big empty areas. The colours come from a lead set picked by the seed (`lead_palette`). The label box
## (white, rounded, neon glow, top edge LABEL_TOP_K down the cover) is left clear.
## Words are the game's own vocabulary (corporations, the four rigs' classes, GDD terms), each at most once on a cover.
## NB1j: the images and words come from the image categories (`NbMotifCategory`): per seed a LEAD category gives the hero image and
## most words, 1-2 SUPPORT categories the rest (`cover_categories`); WORDS is the fallback once their words run out.
##
## The generator: `NotebookCover.generate(ci, rect, seed)` draws the front into any CanvasItem's draw callback (ClosedNotebook's
## art slot when `cover_art_path` is empty; no texture, no node). `NotebookCover.new(seed, size)` is the Control form (the bake
## tool's source for the optional PNG cache, the lab, tests). Same (seed, size) = the same cover.
## View only: the Control ignores the mouse.

const WORDS: Array[String] = [
	"HALCYON", "MERIDIAN", "ORBITAL", "SOLACE", "REBEL CELL", "NEVER SLEEP", "TRUST NO ONE",
	"GHOST", "BREAKER", "RIGGER", "BOTNET", "FIREWALL", "MAINFRAME", "LOCKDOWN", "KILLZONE",
	"SAPPER", "HEAT", "SURGE", "DEFRAG", "DECOY", "SNIPE", "RELAY", "TURRET", "PORT SCAN",
]
const STAMPS: Array[String] = ["LOCKDOWN", "HEAT", "FIREWALL", "MAINFRAME", "KILLZONE", "SURGE"]
## NB1f: the coloured tags are whole short game words (never a lone letter or a glyph pair).
const TAG_WORDS: Array[String] = [
	"ICE", "HACK", "ROOT", "NODE", "ZERO", "BYTE", "SYNC", "VOID", "RAID", "CELL", "GRID", "PING", "TRACE", "LINK",
]
## NB1f: the painted images come in three sizes (half-size px at the design size): 1-3 big anchors, mid ones, small ones.
const MOTIF_ANCHOR_S := Vector2(64.0, 76.0)
## NB1g: an anchor stays nearly upright (degrees, +-) so its box is 22-32 % of the cover width.
const ANCHOR_ROT_DEG := 6.0
const ANCHOR_BUDGET_K := 0.5
## NB1j: the categories of a cover: a lead (only categories with a hero type lead) and SUPPORT_N.x .. SUPPORT_N.y support ones; the
## share of the images after the hero and of the words drawn from the lead (the rest from the supports).
const SUPPORT_N := Vector2i(1, 2)
const LEAD_IMAGE_K := 0.45
const LEAD_WORD_K := 0.6
const MOTIF_MID_S := Vector2(27.0, 40.0)
const MOTIF_SMALL_S := Vector2(12.0, 17.0)
## NB1i: besides the hero, 0 .. ANCHORS_MAX - 1 images at the NB1h anchor size (the hero is the only large one).
const ANCHORS_MAX := 2
## NB1i: ONE hero image per cover (designer 2026-11-26: "one extra large image, rest your current size"): a skull, robot head or mech
## mask (by seed) at HERO_S half-size (its box about 40-48 % of the cover width), nearly upright, in the lower half below the label
## like nb_ref_2's skull (centre x across HERO_X_K of the free span, y across HERO_Y_K of the room below the label), counted at
## HERO_BUDGET_K of its area in the motif budget, painted with its hero-scale detail.
const HERO_S := Vector2(112.0, 122.0)
const HERO_ROT_DEG := 3.0
const HERO_X_K := Vector2(0.2, 0.8)
const HERO_Y_K := Vector2(0.35, 0.75)
const HERO_BUDGET_K := 0.35
## NB1i: a few tags / stickers sit over the hero's edges (drawn above it): how many, and how far in from its box edge (share of the
## box) their centres sit.
const HERO_EDGE_PIECES := 3
const HERO_EDGE_IN_K := 0.12
## The order the edge spots are tried in (corners and sides alternate: top-left, bottom-right, mid-right, top-right, bottom-left, mid-left).
const HERO_EDGE_ORDER: Array[int] = [0, 5, 3, 1, 4, 2]
## After the anchors the motifs go mid, small, small, mid, small, small ...
const MOTIF_CYCLE: Array[int] = [1, 2, 2, 1, 2, 2]
const NEON: Array[Color] = [
	NbPalette.H_FF3DA8, NbPalette.H_5CE1FF, NbPalette.H_7CFF3A, NbPalette.H_B04DFF, NbPalette.H_FF8A2A, NbPalette.H_FFE85A,
]
## The lead colour sets (a lead colour twice, then the accents); an odd seed leads pink / cyan, an even one acid green / orange.
const LEAD_ODD: Array[Color] = [
	NbPalette.H_FF3DA8, NbPalette.H_5CE1FF, NbPalette.H_FF3DA8, NbPalette.H_5CE1FF, NbPalette.H_B04DFF, NbPalette.H_FFE85A,
]
const LEAD_EVEN: Array[Color] = [
	NbPalette.H_7CFF3A, NbPalette.H_FF8A2A, NbPalette.H_7CFF3A, NbPalette.H_FF8A2A, NbPalette.H_FFE85A, NbPalette.H_5CE1FF,
]
## Tag forms by hash share: SPRAY below the first, OUTLINE below the second, else BLOCK.
const TAG_SPRAY_SHARE := 0.4
const TAG_OUTLINE_SHARE := 0.7
const COVER_BLACK := NbPalette.H_0D0B14
const SPINE_BLACK := NbPalette.H_15131B
const SPINE_THREAD := NbPalette.H_2E2B38
const GLOW_CYAN := NbPalette.H_5CE1FF
## The cover at its design size; every size below scales with size.x / DESIGN_W.
const DESIGN_SIZE := Vector2(560.0, 740.0)
## NB1f: the cloth binding is 1.75 x the original (the build's closed_spine_w times SPINE_WIDEN_K, see the patch; the stand-alone one is 0.065 x 1.75 of the width).
const SPINE_K := 0.11375
const SPINE_WIDEN_K := 1.75
const CORNER_R_K := 0.045
## The label box: share of the front's width and height, and its top (NB1e: the box sits high on the book, top edge 14 % down,
## like nb_ref_1).
const LABEL_W_K := 0.76
const LABEL_H_K := 0.27
## NB2: the box sits higher still: a thin band of black marble (about 5.5 % of the cover height) above it, so a book parked at the
## bottom of the screen shows band + title box + the large title (designer 2026-11-28 2.2-2.4).
const LABEL_TOP_K := 0.055
## NB2: the lettered title's centre, as a share of the label's height from its top (the upper part of the box; big book: its lines
## sit below). The host (`ClosedNotebook`) places the word with `title_baseline_y`.
const TITLE_Y_K := 0.3
const TITLE_Y_BIG_K := 0.28
## NB2: the baseline sits this share of the font size below the word's centre.
const TITLE_BASE_K := 0.36
## NB2: a parked book shows the top of the cover down to this share of the label box (the box bottom is never visible).
const PARK_BOX_SHARE := 0.8
## The centred label of the build's notebook (NotebookLook cover_label_share) the generated cover leaves clear (the big
## book's taller label: pass `label_h_mul`).
const BAKED_LABEL_SHARE := Vector2(0.78, 0.3)
## Placement: the boxes of all pieces together fill this share of the free front (outside the label); the mix by box area; how much of
## the smaller of two boxes may be covered by the other; tries per piece.
const BOX_FILL := 0.95
## NB1i: a little less clutter than NB1h (about 15-20 % fewer pieces, more marble showing): the share of BOX_FILL the pieces after the
## hero may fill.
const CLUTTER_K := 0.66
const MIX_WORD := 0.31
const MIX_MOTIF := 0.36
const MIX_STICKER := 0.15
const MIX_LETTER := 0.18
const OVERLAP_MAX := 0.2
const TRIES := 60
const MAX_FAILS := 40
## Decorations that are not counted in the mix.
## Notes a placed word / motif as used (a word and a motif show once on a cover until the pool runs out).
static func _mark_used(used: Dictionary, e: Dictionary) -> void:
	if e["grp"] == G_WORD:
		used[e["text"]] = true
	elif e["grp"] == G_MOTIF:
		used["m%d" % int(e["motif"])] = true
		if not e.get("hero", false):  # the hero is not one of the tiered images
			used["mn"] = int(used.get("mn", 0)) + 1
	elif e["grp"] == G_LETTER:
		used["t" + String(e["text"])] = true


## NB1i: the hero image (key 1) and the few pieces over its edges (keys 2 ..): placed first, so the rest fills around them. Adds
## them to `out` / `rects`, charges the groups' budgets and returns the last key used.
static func _place_hero(out: Array[Dictionary], rects: Array[Rect2], groups: Array[Dictionary], used: Dictionary, p_seed: int, front: Rect2, keep: Rect2, u: float) -> int:
	var key: int = 1
	var spec: Dictionary = _spec(G_MOTIF, p_seed, key, u, used)
	var hero_ids: Array[int] = NbMotifs.ids_in(cover_categories(p_seed)[0], NbMotifCategory.Tier.HERO)
	spec["motif"] = hero_ids[NbHash.index(p_seed, 6161, hero_ids.size())]
	spec["hero"] = true
	spec["rot"] = deg_to_rad(NbHash.range_f(p_seed, 6162, -HERO_ROT_DEG, HERO_ROT_DEG))
	var s: float = NbHash.range_f(p_seed, 6163, HERO_S.x, HERO_S.y) * u
	var half: Vector2 = _half_extent(Vector2(s * 2.0, s * 2.5), spec["rot"])
	var room: float = front.end.y - keep.end.y
	if half.y * 2.0 > room:  # a short cover (the big book's taller label): the hero shrinks to the room below the label
		s *= room / (half.y * 2.0)
		half = _half_extent(Vector2(s * 2.0, s * 2.5), spec["rot"])
	spec["s"] = s
	spec["box"] = Vector2(s * 2.0, s * 2.5)
	var lo := Vector2(front.position.x + half.x, keep.end.y + half.y)
	var hi := Vector2(front.end.x - half.x, front.end.y - half.y)
	var pos := Vector2(lerpf(lo.x, hi.x, NbHash.range_f(p_seed, 6164, HERO_X_K.x, HERO_X_K.y)), lerpf(lo.y, maxf(hi.y, lo.y), NbHash.range_f(p_seed, 6165, HERO_Y_K.x, HERO_Y_K.y)))
	spec["pos"] = pos
	spec["rect"] = Rect2(pos - half, half * 2.0)
	spec["key"] = key
	spec["sd"] = p_seed
	_mark_used(used, spec)
	rects.append(spec["rect"])
	out.append(spec)
	_charge(groups, G_MOTIF, (spec["rect"] as Rect2).get_area() * HERO_BUDGET_K)
	# the pieces over its edges: corners and sides of its box, a few picked by seed (one a coloured tag, the rest stickers)
	var hr: Rect2 = spec["rect"]
	var inset: Vector2 = hr.size * HERO_EDGE_IN_K
	var spots: Array[Vector2] = [
		hr.position + inset, Vector2(hr.end.x - inset.x, hr.position.y + inset.y), Vector2(hr.position.x + inset.x, hr.get_center().y),
		Vector2(hr.end.x - inset.x, hr.get_center().y), Vector2(hr.position.x + inset.x, hr.end.y - inset.y), hr.end - inset,
	]
	var first: int = NbHash.index(p_seed, 6170, spots.size())
	var placed: int = 0
	for k in spots.size():
		if placed >= HERO_EDGE_PIECES:
			break
		var at: Vector2 = spots[HERO_EDGE_ORDER[(first + k) % HERO_EDGE_ORDER.size()]]
		key += 1
		var grp: StringName = G_LETTER if placed == 0 else G_STICKER
		var pc: Dictionary = _spec(grp, p_seed, key, u, used)
		var ph: Vector2 = _half_extent(pc["box"], pc["rot"])
		var c := Vector2(clampf(at.x, front.position.x + ph.x, front.end.x - ph.x), clampf(at.y, front.position.y + ph.y, front.end.y - ph.y))
		var r := Rect2(c - ph, ph * 2.0)
		if r.intersects(keep) or _crowded(r, rects.slice(1)):
			continue
		pc["pos"] = c
		pc["rect"] = r
		pc["key"] = key
		pc["sd"] = p_seed
		pc["over"] = true
		_mark_used(used, pc)
		rects.append(r)
		out.append(pc)
		_charge(groups, grp, r.get_area())
		placed += 1
	return key


static func _charge(groups: Array[Dictionary], grp: StringName, area: float) -> void:
	for g in groups:
		if g["grp"] == grp:
			g["spent"] = float(g["spent"]) + area


## The hole pass: its grid, the biggest bare patch left alone (cells) and the most pieces it adds.
const HOLE_GRID := Vector2i(16, 20)
const HOLE_MAX := 7
const HOLE_PASSES := 24
## NB2b: the last-resort image of the hole pass shrinks by HOLE_FIT_STEP per try (down to HOLE_FIT_MIN of its size) to fit a thin strip.
const HOLE_FIT_STEP := 0.85
const HOLE_FIT_MIN := 0.45
const SPLATS := 5
const SCUFFS := 36
const LABEL_MARGIN := 4.0
## A box shrunk to this share is the piece's ink (the density test).
const FILL_INK := 0.6
## NB1i: the hero's painted head fills more of its box: this share of its width and height (centred on the head, above the drips).
const HERO_INK := Vector2(0.82, 0.7)
## Piece sizes (px at the design size): word font, throw-up font, letter font, motif half-size, sticker half-size.
const WORD_S := Vector2(26.0, 46.0)
const THROW_S := Vector2(38.0, 56.0)
const LETTER_S := Vector2(26.0, 44.0)
const STICKER_S := Vector2(22.0, 32.0)
const STAMP_S := 15.0
## The share of stickers that are boxed stamps, of words that are full throw-ups, of tags set upright.
const STAMP_SHARE := 0.25
const THROW_SHARE := 0.35
const UPRIGHT_SHARE := 0.28
## Mix groups, and the paint layer each draws on (low first).
const G_WORD := &"word"
const G_MOTIF := &"motif"
const G_STICKER := &"sticker"
const G_LETTER := &"letter"
const G_DECO := &"deco"
## Turn weight of a group in the placement (the big pieces go early, while there is room).
const TURN_WEIGHT: Dictionary = {&"motif": 1.6, &"word": 1.15, &"letter": 1.0, &"sticker": 0.8}
const LAYERS: Dictionary = {&"letter": 0, &"word": 1, &"deco": 2, &"motif": 3, &"sticker": 4}
## NB1i: the layer of the pieces set over the hero's edges (above everything).
const LAYER_OVER := 5

static var _cache: Dictionary = {}
static var _marble_cache: Dictionary = {}

## NB1f / NB1g: the composition-book marble, generated by code from the seed (an image of this size, stretched over the front).
## NB1g: fine and tight like the real cover: mostly black, many small white flecks (denser where a slow density field is high) and
## thin white / grey veins, no big grey blobs. Frequencies are per image pixel (1 px is about 1.75 design px).
const MARBLE_PX := Vector2i(320, 422)
const MARBLE_WHITE := NbPalette.H_F4F1E8
const MARBLE_WHITE_SHARE := 0.92
const MARBLE_DENSITY_FREQ := 0.02
const MARBLE_FLECK_FREQ := 0.3
const MARBLE_FLECK_CUT := Vector2(0.76, 0.63)
const MARBLE_FLECK_EDGE := 0.05
const MARBLE_VEIN_FREQ := Vector2(0.034, 0.08)
const MARBLE_VEIN_W := Vector2(0.1, 0.14)
const MARBLE_VEIN_ALPHA := Vector2(0.9, 0.55)
const MARBLE_VEIN_WARP := 18.0
## Veins show where the density field is above this share.
const MARBLE_VEIN_ZONE := 0.1

var cover_seed: int = 0:
	set(v):
		cover_seed = v
		_rebuild()
## Baked mode (the slot texture): no cloth binding, no label box drawn, the label keep-out is the notebook look's centred label
## (BAKED_LABEL_SHARE) so the build's own label sits over it. Set before the first draw.
var baked: bool = false:
	set(v):
		baked = v
		_rebuild()
var draw_label: bool = true:
	set(v):
		draw_label = v
		queue_redraw()
var _elems: Array[Dictionary] = []


func _init(p_seed: int = 1, p_size: Vector2 = DESIGN_SIZE) -> void:
	name = "NotebookCover"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = p_size
	custom_minimum_size = p_size
	NbFontWarm.attach(self)
	cover_seed = p_seed
	resized.connect(_rebuild)


## The cover seed of a notebook: the title's hash, with the parity that picks the lead colours (ROSTER leads pink / cyan, ARCHIVE
## acid green / orange; `archive` true = even).
static func seed_for(p_title: String, archive: bool) -> int:
	return ((NbHash.seed_of(p_title) & 0xFFFFFF) << 1) + (0 if archive else 1)


## The front of the book (right of the spine), local px.
func body_rect() -> Rect2:
	var sp: float = 0.0 if baked else size.x * SPINE_K
	return Rect2(sp, 0.0, size.x - sp, size.y)


## The lead colour set for a seed.
static func lead_palette(p_seed: int) -> Array[Color]:
	return LEAD_ODD if p_seed % 2 != 0 else LEAD_EVEN


## The label box (kept clear of art), local px.
func label_rect() -> Rect2:
	return label_for(size, baked)


## The label box of a cover of `p_size` (`h_mul`: a taller label, the big book's).
static func label_for(p_size: Vector2, p_baked: bool = false, h_mul: float = 1.0) -> Rect2:
	if p_baked:
		var lw: float = p_size.x * BAKED_LABEL_SHARE.x
		var lh: float = p_size.y * BAKED_LABEL_SHARE.y * h_mul
		return Rect2((p_size.x - lw) * 0.5, p_size.y * LABEL_TOP_K, lw, lh)
	var sp: float = p_size.x * SPINE_K
	var bw: float = p_size.x - sp
	var w: float = bw * LABEL_W_K
	return Rect2(sp + (bw - w) * 0.5, p_size.y * LABEL_TOP_K, w, p_size.y * LABEL_H_K * h_mul)


## NB2: the baseline y of the lettered title of `px` size in `label` (the cover's label, host px).
static func title_baseline_y(label: Rect2, px: float, big: bool = false) -> float:
	return label.position.y + label.size.y * (TITLE_Y_BIG_K if big else TITLE_Y_K) + px * TITLE_BASE_K


## NB2: the vertical extent (top, bottom) the lettered title's glyphs take, about its centre +- TITLE_BASE_K * px.
static func title_band(label: Rect2, px: float, big: bool = false) -> Vector2:
	var c: float = label.position.y + label.size.y * (TITLE_Y_BIG_K if big else TITLE_Y_K)
	return Vector2(c - px * TITLE_BASE_K, c + px * TITLE_BASE_K)


## NB2: how much of a cover of height `cover_h` a book parked at the bottom of the screen shows: the marble band and
## PARK_BOX_SHARE of the title box (always short of the box's bottom edge).
static func parked_visible_h(cover_h: float, h_mul: float = 1.0) -> float:
	var lab: Rect2 = label_for(Vector2(1.0, cover_h), true, h_mul)
	return lab.position.y + lab.size.y * PARK_BOX_SHARE


## The layout: one Dictionary per element (kind, grp, pos, rot, s, col, col2, text, motif, rect (its bounding box), key, sd).
func elements() -> Array[Dictionary]:
	return _elems


## A hash of a cover's layout (the same (seed, size) gives the same number, another seed another): what "the same image" means for
## the pure plan (the windowed capture compares real pixels).
static func signature(p_seed: int, p_size: Vector2, p_baked: bool = true) -> int:
	var h: int = 17
	for e in layout(p_seed, p_size, p_baked):
		var pos: Vector2 = e["pos"]
		h = (h * 31 + int(String(e["kind"]).hash()) + int(pos.x * 7.0) + int(pos.y * 13.0) + int(float(e["s"]) * 5.0) + int(String(e["text"]).hash()) + int(e["motif"]) * 101) & 0x7FFFFFFF
	return h


## The cover's layout for (seed, size): pure and deterministic; nothing intersects the label box; pieces keep apart.
static func layout(p_seed: int, p_size: Vector2, p_baked: bool = false, label_h_mul: float = 1.0) -> Array[Dictionary]:
	var ck: String = "%d|%d|%d|%d|%d" % [p_seed, roundi(p_size.x), roundi(p_size.y), 1 if p_baked else 0, roundi(label_h_mul * 100.0)]
	NbCoversAhead.finish()
	if _cache.has(ck):
		return _cache[ck]
	var u: float = p_size.x / DESIGN_SIZE.x
	var sp: float = 0.0 if p_baked else p_size.x * SPINE_K
	var front := Rect2(sp + 8.0 * u, 8.0 * u, p_size.x - sp - 16.0 * u, p_size.y - 16.0 * u)
	var keep := label_for(p_size, p_baked, label_h_mul).grow(LABEL_MARGIN * u)
	var free_area: float = front.get_area() - front.intersection(keep).get_area()
	var total: float = free_area * BOX_FILL * CLUTTER_K
	var out: Array[Dictionary] = []
	var rects: Array[Rect2] = []
	var key: int = 0
	var used: Dictionary = {}
	# the groups take turns, the one furthest under its share of the budget first, so the mix holds whatever room is left
	var groups: Array[Dictionary] = []
	for entry in [[G_MOTIF, MIX_MOTIF], [G_WORD, MIX_WORD], [G_LETTER, MIX_LETTER], [G_STICKER, MIX_STICKER]]:
		groups.append({"grp": entry[0], "budget": total * float(entry[1]), "spent": 0.0, "fails": 0})
	key = _place_hero(out, rects, groups, used, p_seed, front, keep, u)
	while true:
		var g: Dictionary = {}
		var best: float = -1.0
		for cand in groups:
			if float(cand["spent"]) >= float(cand["budget"]) or int(cand["fails"]) >= MAX_FAILS:
				continue
			var deficit: float = (1.0 - float(cand["spent"]) / float(cand["budget"])) * float(TURN_WEIGHT[cand["grp"]])
			if deficit > best:
				best = deficit
				g = cand
		if g.is_empty():
			break
		key += 1
		var spec: Dictionary = _spec(g["grp"], p_seed, key, u, used)
		var e: Dictionary = _place(spec, p_seed, key, front, keep, u, rects)
		if e.is_empty():
			g["fails"] = int(g["fails"]) + 1
			continue
		g["fails"] = 0
		_mark_used(used, e)
		rects.append(e["rect"])
		out.append(e)
		var spent_area: float = (e["rect"] as Rect2).get_area()
		if e["grp"] == G_MOTIF and float(e["s"]) >= MOTIF_ANCHOR_S.x * u:
			spent_area *= ANCHOR_BUDGET_K  # NB1g: a big anchor counts part of its area, so the mid and small images still fit
		g["spent"] = float(g["spent"]) + spent_area
	key = _fill_holes(out, rects, p_seed, key, p_size, front, keep, u, used)
	# a few spray splats between (not counted in the mix; they may touch)
	for i in SPLATS:
		key += 1
		var spec: Dictionary = _spec(G_DECO, p_seed, key, u, used)
		var e: Dictionary = _place(spec, p_seed, key, front, keep, u, rects)
		if not e.is_empty():
			rects.append(e["rect"])
			out.append(e)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var la: int = LAYER_OVER if a.get("over", false) else int(LAYERS[a["grp"]])
		var lb: int = LAYER_OVER if b.get("over", false) else int(LAYERS[b["grp"]])
		return la < lb if la != lb else int(a["key"]) < int(b["key"]))
	_cache[ck] = out
	return out


## The hole pass: the biggest patch of cells no piece's ink covers (a 16 x 20 grid over the cover, label excluded) gets one piece at
## its centre, the mix group furthest under its share first; repeated while a patch is bigger than HOLE_MAX cells (at most HOLE_PASSES
## pieces), so the cover never leaves a big empty area. Returns the last key used.
static func _fill_holes(out: Array[Dictionary], rects: Array[Rect2], p_seed: int, key_from: int, p_size: Vector2, front: Rect2, keep: Rect2, u: float, used: Dictionary) -> int:
	var key: int = key_from
	var skip: Dictionary = {}  # NB1i: cells of a patch no piece could fill (the next pass looks at the next patch)
	for pass_i in HOLE_PASSES:
		var bare: Dictionary = {}
		for gx in HOLE_GRID.x:
			for gy in HOLE_GRID.y:
				var cell := Rect2(p_size.x * float(gx) / float(HOLE_GRID.x), p_size.y * float(gy) / float(HOLE_GRID.y), p_size.x / float(HOLE_GRID.x), p_size.y / float(HOLE_GRID.y))
				if cell.intersects(keep.grow(-LABEL_MARGIN * u)) or not front.intersects(cell) or skip.has(Vector2i(gx, gy)):
					continue
				var hit: bool = false
				for e in out:
					if ink_rect(e).intersects(cell):
						hit = true
						break
				if not hit:
					bare[Vector2i(gx, gy)] = cell.get_center()
		var seen: Dictionary = {}
		var best: Array[Vector2] = []
		var best_cells: Array[Vector2i] = []
		for c in bare:
			if seen.has(c):
				continue
			var stack: Array[Vector2i] = [c]
			var group: Array[Vector2] = []
			var cells: Array[Vector2i] = []
			seen[c] = true
			while not stack.is_empty():
				var cur: Vector2i = stack.pop_back()
				group.append(bare[cur])
				cells.append(cur)
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: Vector2i = cur + d
					if bare.has(nx) and not seen.has(nx):
						seen[nx] = true
						stack.append(nx)
			if group.size() > best.size():
				best = group
				best_cells = cells
		if best.size() <= HOLE_MAX:
			break
		var mid := Vector2.ZERO
		for p in best:
			mid += p
		mid /= float(best.size())
		# NB1i: aim at the patch's own cell nearest its centroid (an L-shaped strip round the label has its centroid in the label)
		var aim: Vector2 = best[0]
		for q in best:
			if q.distance_squared_to(mid) < aim.distance_squared_to(mid):
				aim = q
		mid = aim
		var area: Dictionary = mix_of(out)
		var order: Array = [[G_MOTIF, MIX_MOTIF], [G_WORD, MIX_WORD], [G_LETTER, MIX_LETTER], [G_STICKER, MIX_STICKER]]
		order.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) - float(area.get(a[0], 0.0)) > float(b[1]) - float(area.get(b[0], 0.0)))
		order.append([G_MOTIF, -1.0])  # NB1i: last, a small painted image (fits a thin strip beside the label)
		var placed: bool = false
		for entry in order:
			key += 1
			var spec: Dictionary = _spec(entry[0], p_seed, key, u, used)
			if float(entry[1]) < 0.0:
				var ss: float = NbHash.range_f(p_seed, key * 13 + 4, MOTIF_SMALL_S.x, MOTIF_SMALL_S.y) * u
				spec["s"] = ss
				spec["motif"] = _pick_motif(p_seed, key, 2, used)
				spec["box"] = Vector2(ss * 2.0, ss * 2.0 + (ss * 0.5 if NbMotifs.drips(int(spec["motif"])) else 0.0))
			var half: Vector2 = _half_extent(spec["box"], spec["rot"])
			var pos := Vector2(clampf(mid.x, front.position.x + half.x, front.end.x - half.x), clampf(mid.y, front.position.y + half.y, front.end.y - half.y))
			var r := Rect2(pos - half, half * 2.0)
			if float(entry[1]) < 0.0:
				# NB2b: the thin band above the (higher) label and the strips beside it are narrower than a small image: it shrinks to fit
				var fit: float = 1.0
				while r.intersects(keep) and fit > HOLE_FIT_MIN:
					fit *= HOLE_FIT_STEP
					spec["s"] = float(spec["s"]) * HOLE_FIT_STEP
					spec["box"] = (spec["box"] as Vector2) * HOLE_FIT_STEP
					half = _half_extent(spec["box"], spec["rot"])
					pos = Vector2(clampf(mid.x, front.position.x + half.x, front.end.x - half.x), clampf(mid.y, front.position.y + half.y, front.end.y - half.y))
					r = Rect2(pos - half, half * 2.0)
			if r.intersects(keep):
				continue
			spec["pos"] = pos
			spec["rect"] = r
			spec["key"] = key
			spec["sd"] = p_seed
			_mark_used(used, spec)
			rects.append(r)
			out.append(spec)
			placed = true
			break
		if not placed:
			for c in best_cells:
				skip[c] = true
	return key


## The box of a piece's ink (the density test and the hole pass): its box shrunk to FILL_INK, the hero's to HERO_INK around its head.
static func ink_rect(e: Dictionary) -> Rect2:
	var r: Rect2 = e["rect"]
	if e.get("hero", false):
		var head := Rect2(r.position, Vector2(r.size.x, r.size.y * 0.8))  # the box's lowest fifth is the drips' run
		var sz: Vector2 = head.size * HERO_INK
		return Rect2(head.get_center() - sz * 0.5, sz)
	var k: float = (1.0 - FILL_INK) * 0.5
	return r.grow_individual(-r.size.x * k, -r.size.y * k, -r.size.x * k, -r.size.y * k)


## The area share of each mix group in a layout (the groups' boxes, over all counted boxes).
static func mix_of(elems: Array[Dictionary]) -> Dictionary:
	var area: Dictionary = {}
	var sum: float = 0.0
	for e in elems:
		if e["grp"] == G_DECO:
			continue
		var a: float = (e["rect"] as Rect2).get_area()
		area[e["grp"]] = float(area.get(e["grp"], 0.0)) + a
		sum += a
	for g in area:
		area[g] = float(area[g]) / maxf(sum, 1.0)
	return area


static func _half_extent(box: Vector2, rot: float) -> Vector2:
	return Vector2(absf(cos(rot)) * box.x + absf(sin(rot)) * box.y, absf(sin(rot)) * box.x + absf(cos(rot)) * box.y) * 0.5


## The next unused word (probing on from the hashed pick), so a word shows once on a cover (`used` is filled when a word is placed).
## NB1j: from the lead category's words (LEAD_WORD_K of the picks) or a support category's, then the other cover categories', then
## WORDS.
static func _pick_word(p_seed: int, key: int, used: Dictionary) -> String:
	var cats: Array[StringName] = cover_categories(p_seed)
	var first: int = 0 if NbHash.unit(p_seed, key * 13 + 12) < LEAD_WORD_K else 1 + NbHash.index(p_seed, key * 13 + 14, cats.size() - 1)
	var lists: Array = []
	for k in cats.size():
		lists.append(NbMotifCategory.find(cats[(first + k) % cats.size()]).words)
	lists.append(WORDS)
	for list in lists:
		var words: Array[String] = list
		var i: int = NbHash.index(p_seed, key * 13 + 3, words.size())
		for k in words.size():
			var w: String = words[(i + k) % words.size()]
			if not used.has(w):
				return w
	return WORDS[NbHash.index(p_seed, key * 13 + 3, WORDS.size())]


## NB1j: the categories of the cover of `p_seed`: the lead first (a category with a hero type), then its 1-2 supports, all different.
static func cover_categories(p_seed: int) -> Array[StringName]:
	var leads: Array[StringName] = []
	for c in NbMotifCategory.ids():
		if not NbMotifCategory.find(c).types_for(NbMotifCategory.Tier.HERO).is_empty():
			leads.append(c)
	var out: Array[StringName] = [leads[NbHash.index(p_seed, 6150, leads.size())]]
	var all_ids: Array[StringName] = NbMotifCategory.ids()
	var n: int = mini(SUPPORT_N.x + NbHash.index(p_seed, 6151, SUPPORT_N.y - SUPPORT_N.x + 1), all_ids.size() - 1)
	var i: int = NbHash.index(p_seed, 6152, all_ids.size())
	while out.size() < n + 1:
		if not out.has(all_ids[i % all_ids.size()]):
			out.append(all_ids[i % all_ids.size()])
		i += 1
	return out


## All words a cover may show (every category's words and WORDS).
static func word_pool() -> Array[String]:
	var out: Array[String] = WORDS.duplicate()
	for c in NbMotifCategory.all():
		for w in (c as NbMotifCategory).words:
			if not out.has(w):
				out.append(w)
	return out


## NB1j: the motif of a painted image of size tier `tier` (0 anchor, 1 mid, 2 small): an anchor is a hero type of the cover's
## categories, a mid / small one a type of that tier from the lead (LEAD_IMAGE_K of the picks) or a support category; the next one not
## on the cover yet, then any category's.
static func _pick_motif(p_seed: int, key: int, tier: int, used: Dictionary) -> int:
	var cats: Array[StringName] = cover_categories(p_seed)
	var mask: int = [NbMotifCategory.Tier.HERO, NbMotifCategory.Tier.MID, NbMotifCategory.Tier.SMALL][tier]
	var first: int = 0 if NbHash.unit(p_seed, key * 13 + 15) < LEAD_IMAGE_K else 1 + NbHash.index(p_seed, key * 13 + 16, cats.size() - 1)
	var pools: Array = []
	for k in cats.size():
		pools.append(NbMotifs.ids_in(cats[(first + k) % cats.size()], mask))
	var any: Array[int] = []
	for c in NbMotifCategory.ids():
		any.append_array(NbMotifs.ids_in(c, mask))
	pools.append(any)
	for pool in pools:
		var ids: Array[int] = pool
		if ids.is_empty():
			continue
		var i: int = NbHash.index(p_seed, key * 13 + 3, ids.size())
		for k in ids.size():
			if not used.has("m%d" % ids[(i + k) % ids.size()]):
				return ids[(i + k) % ids.size()]
	return any[NbHash.index(p_seed, key * 13 + 3, any.size())]


## NB1f: the size tier of the nth painted image of a cover (0 anchor, 1 mid, 2 small): NB1i: the first 0-1 (by seed) are anchors
## (the hero is placed apart, see `_place_hero`).
static func _motif_tier(p_seed: int, nth: int) -> int:
	var anchors: int = NbHash.index(p_seed, 5151, ANCHORS_MAX)
	if nth < anchors:
		return 0
	return MOTIF_CYCLE[(nth - anchors) % MOTIF_CYCLE.size()]


## One piece before it has a place: kind, size, box, rotation, colours, text.
static func _spec(grp: StringName, p_seed: int, key: int, u: float, used: Dictionary) -> Dictionary:
	var pal: Array[Color] = lead_palette(p_seed)
	var col: Color = pal[NbHash.index(p_seed, key * 13 + 1, pal.size())]
	var col2: Color = pal[NbHash.index(p_seed, key * 13 + 9, pal.size())]
	if col2 == col:
		col2 = pal[(NbHash.index(p_seed, key * 13 + 9, pal.size()) + 1) % pal.size()]
	var rot: float = deg_to_rad(NbHash.range_f(p_seed, key * 13 + 2, -24.0, 24.0))
	var kind: StringName = &"tag"
	var text: String = ""
	var motif: int = -1
	var form: int = 0
	var s: float = 0.0
	var box := Vector2.ZERO
	match grp:
		G_WORD:
			text = _pick_word(p_seed, key, used)
			if NbHash.unit(p_seed, key * 13 + 10) < THROW_SHARE:
				kind = &"throw"
				s = NbHash.range_f(p_seed, key * 13 + 4, THROW_S.x, THROW_S.y) * u
				box = Vector2(float(text.length()) * s * 0.5 + s * 0.8, s * 1.7)
				rot = deg_to_rad(NbHash.range_f(p_seed, key * 13 + 2, -12.0, 12.0))
			else:
				s = NbHash.range_f(p_seed, key * 13 + 4, WORD_S.x, WORD_S.y) * u
				box = Vector2(float(text.length()) * s * 0.5 + s * 0.5, s * 1.3)
				var fh: float = NbHash.unit(p_seed, key * 13 + 6)
				form = int(GraffitiPaint.Style.SPRAY) if fh < TAG_SPRAY_SHARE else (int(GraffitiPaint.Style.OUTLINE) if fh < TAG_OUTLINE_SHARE else int(GraffitiPaint.Style.BLOCK))
				if NbHash.unit(p_seed, key * 13 + 8) < UPRIGHT_SHARE:
					rot = (PI * 0.5 if NbHash.unit(p_seed, key * 13 + 11) < 0.5 else -PI * 0.5) + rot * 0.3
		G_LETTER:
			kind = &"letter"
			var ti: int = NbHash.index(p_seed, key * 13 + 3, TAG_WORDS.size())
			for k in TAG_WORDS.size():  # the next tag word not on the cover yet
				if not used.has("t" + TAG_WORDS[(ti + k) % TAG_WORDS.size()]):
					ti = (ti + k) % TAG_WORDS.size()
					break
			text = TAG_WORDS[ti]
			s = NbHash.range_f(p_seed, key * 13 + 4, LETTER_S.x, LETTER_S.y) * u
			box = Vector2(float(text.length()) * s * 0.62 + s * 0.2, s * 1.2)
			var fh2: float = NbHash.unit(p_seed, key * 13 + 6)
			form = int(GraffitiPaint.Style.SPRAY) if fh2 < 0.45 else (int(GraffitiPaint.Style.OUTLINE) if fh2 < 0.7 else int(GraffitiPaint.Style.BLOCK))
		G_MOTIF:
			kind = &"motif"
			var tier: int = _motif_tier(p_seed, int(used.get("mn", 0)))
			motif = _pick_motif(p_seed, key, tier, used)  # NB1j: from the cover's categories (an anchor is a hero type)
			var span: Vector2 = MOTIF_ANCHOR_S if tier == 0 else (MOTIF_MID_S if tier == 1 else MOTIF_SMALL_S)
			s = NbHash.range_f(p_seed, key * 13 + 4, span.x, span.y) * u
			box = Vector2(s * 2.0, s * 2.0 + (s * 0.5 if NbMotifs.drips(motif) else 0.0))
			var lean: float = ANCHOR_ROT_DEG if tier == 0 else 14.0
			rot = deg_to_rad(NbHash.range_f(p_seed, key * 13 + 2, -lean, lean))
		G_STICKER:
			if NbHash.unit(p_seed, key * 13 + 13) < STAMP_SHARE:
				kind = &"stamp"
				text = STAMPS[NbHash.index(p_seed, key * 13 + 3, STAMPS.size())]
				s = STAMP_S * u
				box = Vector2(float(text.length()) * s * 0.62 + 18.0 * u, s * 1.9)
				rot = deg_to_rad(NbHash.range_f(p_seed, key * 13 + 2, -9.0, 9.0))
			else:
				kind = &"sticker"
				s = NbHash.range_f(p_seed, key * 13 + 5, STICKER_S.x, STICKER_S.y) * u
				box = Vector2(s * 2.2, s * 2.2)
		_:
			kind = &"splat"
			s = NbHash.range_f(p_seed, key * 13 + 5, 8.0, 15.0) * u
			box = Vector2(s * 2.6, s * 2.6 + 34.0 * u)
			rot = 0.0
	return {"kind": kind, "grp": grp, "rot": rot, "s": s, "col": col, "col2": col2, "form": form, "text": text, "motif": motif, "box": box}


## Finds a place for a spec: tries along the R2 sequence (an even spread), then hashed spots; a spot must stay out of the label
## keep-out and mostly clear of the placed boxes. Empty when none fits.
static func _place(spec: Dictionary, p_seed: int, key: int, front: Rect2, keep: Rect2, u: float, rects: Array[Rect2]) -> Dictionary:
	var rot: float = spec["rot"]
	var half: Vector2 = _half_extent(spec["box"], rot)
	var deco: bool = spec["grp"] == G_DECO
	for t in TRIES:
		var ux: float = NbHash.unit(p_seed, key * 131 + t * 2)
		var uy: float = NbHash.unit(p_seed, key * 131 + t * 2 + 1)
		if t == 0:
			var o: float = NbHash.unit(p_seed, 7777)
			ux = fposmod(o + float(key) * 0.7548776662, 1.0)
			uy = fposmod(o * 0.5 + float(key) * 0.5698402910, 1.0)
		var px: float = front.position.x + half.x + ux * maxf(front.size.x - half.x * 2.0, 1.0)
		var py: float = front.position.y + half.y + uy * maxf(front.size.y - half.y * 2.0, 1.0)
		var r := Rect2(Vector2(px, py) - half, half * 2.0)
		if r.intersects(keep):
			continue
		if not deco and _crowded(r, rects):
			continue
		var out: Dictionary = spec.duplicate()
		out["pos"] = Vector2(px, py)
		out["rect"] = r
		out["key"] = key
		out["sd"] = p_seed
		return out
	return {}


## True when `r` covers more than OVERLAP_MAX of the smaller of it and a placed box.
static func _crowded(r: Rect2, rects: Array[Rect2]) -> bool:
	for o in rects:
		if not r.intersects(o):
			continue
		var inter: float = r.intersection(o).get_area()
		if inter > OVERLAP_MAX * minf(r.get_area(), o.get_area()):
			return true
	return false


# --- the generator --------------------------------------------------------------------------------

## Draws the generated front art into `ci` (inside its draw callback): the layout for (`p_seed`, `rect.size`) with its top-left at
## `rect.position`; no board, no binding, no label (the caller draws those). `label_h_mul` as `layout` (the big book).
static func generate(ci: CanvasItem, rect: Rect2, p_seed: int, label_h_mul: float = 1.0) -> void:
	var elems: Array[Dictionary] = layout(p_seed, rect.size, true, label_h_mul)
	paint(ci, rect.position, rect.size, p_seed, elems)


## NB1h: paints (and caches) every motif texture of the cover of (`p_seed`, `p_size`) for an on-screen scale `screen_scale`, so the
## first draw finds them warm (call while loading). Returns the number of motifs. Pure apart from the NbMotifs cache.
static func prewarm(p_seed: int, p_size: Vector2, screen_scale: float = 1.0, label_h_mul: float = 1.0) -> int:
	var all := motifs(p_seed, p_size, screen_scale, label_h_mul)
	for m: Array in all:
		NbMotifs.texture(m[0], m[1], m[2], m[3], m[4], m[5])
	return all.size()


## The motifs of that cover, each as what `NbMotifs.texture` is asked for.
static func motifs(p_seed: int, p_size: Vector2, screen_scale: float = 1.0, label_h_mul: float = 1.0) -> Array[Array]:
	var out: Array[Array] = []
	for e in layout(p_seed, p_size, true, label_h_mul):
		if e["kind"] == &"motif":
			var s: float = e["s"]
			out.append([int(e["motif"]), NbMotifs.half_px_for(s * screen_scale), e["col"], e["col2"], int(e["sd"]) * 977 + int(e["key"]), e.get("hero", false)])
	return out


## Paints `elems` (a layout of `p_seed` for a front of `p_size`) with the top-left at `origin`: scuffs, then every piece.
static func paint(ci: CanvasItem, origin: Vector2, p_size: Vector2, p_seed: int, elems: Array[Dictionary], front_left: float = 0.0) -> void:
	var u: float = p_size.x / DESIGN_SIZE.x
	var front_rect := Rect2(origin + Vector2(front_left, 0.0), p_size - Vector2(front_left, 0.0))
	ci.draw_texture_rect(NbTexHold.keep(ci, marble_texture(p_seed)), front_rect, false)
	_paint_scuffs(ci, Rect2(origin + Vector2(front_left, 0.0), p_size - Vector2(front_left, 0.0)), p_seed, u)
	for e in elems:
		_paint_element(ci, e, origin, u)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## NB1f: the marble of a seed: black irregular blotches and white ones (soft grey edge), thin white / grey veins through the black and
## dark ones through the white, a few white flecks, all from domain-warped simplex noise seeded by `p_seed` (pure, cached per seed).
static func marble_texture(p_seed: int) -> ImageTexture:
	NbCoversAhead.finish()
	if _marble_cache.has(p_seed):
		return _marble_cache[p_seed]
	return take_marble(p_seed, marble_image(p_seed))


## Keeps `painted` as the marble of a seed; main thread.
static func take_marble(p_seed: int, painted: Image) -> ImageTexture:
	var tex := ImageTexture.create_from_image(painted)
	_marble_cache[p_seed] = tex
	return tex


## The marble image of a seed (see `marble_texture`).
static func marble_image(p_seed: int) -> Image:
	var w: int = MARBLE_PX.x
	var h: int = MARBLE_PX.y
	var dens: PackedByteArray = _noise_bytes(p_seed + 11, MARBLE_DENSITY_FREQ, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2, 0.0, w, h)
	var fleck: PackedByteArray = _noise_bytes(p_seed + 303, MARBLE_FLECK_FREQ, FastNoiseLite.TYPE_SIMPLEX, 2, 0.0, w, h)
	var vein_a: PackedByteArray = _noise_bytes(p_seed + 202, MARBLE_VEIN_FREQ.x, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2, MARBLE_VEIN_WARP, w, h)
	var vein_b: PackedByteArray = _noise_bytes(p_seed + 404, MARBLE_VEIN_FREQ.y, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 1, MARBLE_VEIN_WARP * 0.5, w, h)
	var black: Color = COVER_BLACK
	var white: Color = MARBLE_WHITE.darkened(1.0 - MARBLE_WHITE_SHARE)
	var grey: Color = black.lerp(white, 0.6)
	var out := PackedByteArray()
	out.resize(w * h * 3)
	for i in w * h:
		var d: float = smoothstep(0.3, 0.7, float(dens[i]) / 255.0)
		var cut: float = lerpf(MARBLE_FLECK_CUT.x, MARBLE_FLECK_CUT.y, d)
		var fv: float = float(fleck[i]) / 255.0
		var m: float = smoothstep(cut, cut + MARBLE_FLECK_EDGE, fv)
		var c: Color = black.lerp(white, m * (0.75 + 0.25 * fv))
		if d > MARBLE_VEIN_ZONE:
			var la: float = 1.0 - smoothstep(0.0, MARBLE_VEIN_W.x, absf(float(vein_a[i]) / 255.0 - 0.5) * 2.0)
			var lb: float = 1.0 - smoothstep(0.0, MARBLE_VEIN_W.y, absf(float(vein_b[i]) / 255.0 - 0.5) * 2.0)
			c = c.lerp(white, la * MARBLE_VEIN_ALPHA.x).lerp(grey, lb * MARBLE_VEIN_ALPHA.y)
		out[i * 3] = int(c.r * 255.0)
		out[i * 3 + 1] = int(c.g * 255.0)
		out[i * 3 + 2] = int(c.b * 255.0)
	return Image.create_from_data(w, h, false, Image.FORMAT_RGB8, out)


## One seeded noise field as bytes (0-255), `fractal` octaves, optionally domain-warped by `warp` px.
static func _noise_bytes(p_seed: int, freq: float, kind: int, octaves: int, warp: float, w: int, h: int) -> PackedByteArray:
	var n := FastNoiseLite.new()
	n.noise_type = kind as FastNoiseLite.NoiseType
	n.seed = p_seed
	n.frequency = freq
	n.fractal_octaves = octaves
	if warp > 0.0:
		n.domain_warp_enabled = true
		n.domain_warp_amplitude = warp
		n.domain_warp_frequency = freq * 0.7
	return n.get_image(w, h, false, false, true).get_data()


static func _paint_scuffs(ci: CanvasItem, front: Rect2, p_seed: int, u: float) -> void:
	for i in int(SCUFFS):
		var p := front.position + Vector2(NbHash.unit(p_seed, 9000 + i * 3), NbHash.unit(p_seed, 9001 + i * 3)) * front.size
		var a: float = NbHash.range_f(p_seed, 9002 + i * 3, 0.0, TAU)
		var l: float = NbHash.range_f(p_seed, 9500 + i, 6.0, 26.0) * u
		ci.draw_line(p, p + Vector2(cos(a), sin(a)) * l, NbPalette.N_1_1_1_0p07, 1.0)


static func _paint_element(ci: CanvasItem, e: Dictionary, origin: Vector2, u: float) -> void:
	var xf := Transform2D(float(e["rot"]), origin + (e["pos"] as Vector2))
	var s: float = e["s"]
	var col: Color = e["col"]
	var key: int = e["key"]
	var sd: int = e["sd"]
	match e["kind"]:
		&"tag", &"throw", &"letter":
			_paint_word(ci, e, xf, u)
		&"motif":
			ci.draw_set_transform_matrix(xf)
			NbMotifs.draw(ci, int(e["motif"]), s, col, e["col2"], sd * 977 + key, e.get("hero", false))
		&"stamp":
			ci.draw_set_transform_matrix(xf)
			_paint_stamp(ci, e["text"], s, col, u)
		&"splat":
			ci.draw_set_transform_matrix(xf)
			_paint_splat(ci, s, col, sd, key, u)
		_:
			ci.draw_set_transform_matrix(xf)
			_paint_sticker(ci, s, col, key, u)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## A word, tag or letter: the text in the graffiti face through `GraffitiPaint` (spray / outlined / block / full forms), with a few
## clumped drips in its own colour (black cover: the outline's dark would not show). Tiny ones carry none.
static func _paint_word(ci: CanvasItem, e: Dictionary, xf: Transform2D, u: float) -> void:
	var text: String = e["text"]
	var s: float = e["s"]
	var col: Color = e["col"]
	var key: int = e["key"]
	var sd: int = e["sd"]
	var f := GraffitiTitle.face()
	var fs: int = maxi(int(s), 8)
	var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * GraffitiPaint.OVERLAP_K
	var base := Vector2(-w * 0.5, fs * 0.35)
	var n: int = 0
	if fs >= int(26.0 * u):
		n = 3 + NbHash.index(sd, key * 5 + 1, 4)
	if e["kind"] == &"throw":
		GraffitiPaint.paint(ci, base, text, fs, sd * 131 + key, n, GraffitiPaint.Style.FULL, col, e["col2"], xf, col)
	else:
		GraffitiPaint.paint(ci, base, text, fs, sd * 131 + key, n, e["form"] as GraffitiPaint.Style, col.lightened(0.25), col, xf, col)


static func _paint_stamp(ci: CanvasItem, text: String, s: float, col: Color, u: float) -> void:
	var f := Palette.display()
	var fs: int = maxi(int(s), 8)
	var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var r := Rect2(-w * 0.5 - 8.0 * u, -fs * 0.95, w + 16.0 * u, fs * 1.9)
	ci.draw_rect(r, NbPalette.N_0p04_0p03_0p08_0p9)
	ci.draw_rect(r, col, false, maxf(2.0, 2.5 * u))
	ci.draw_string(f, Vector2(-w * 0.5, fs * 0.38), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	# tick marks along the lower edge, like a barcode run
	for i in 6:
		var x: float = r.position.x + 6.0 * u + float(i) * (r.size.x - 12.0 * u) / 5.0
		ci.draw_line(Vector2(x, r.end.y - 5.0 * u), Vector2(x, r.end.y - 1.0), col, 1.5)


static func _paint_splat(ci: CanvasItem, s: float, col: Color, sd: int, key: int, u: float) -> void:
	ci.draw_circle(Vector2.ZERO, s * 1.45, Color(col, 0.16))
	ci.draw_circle(Vector2.ZERO, s, col)
	ci.draw_circle(Vector2(-s * 0.3, -s * 0.3), s * 0.28, NbPalette.N_1_1_1_0p45)
	for i in 7:
		var a: float = NbHash.range_f(sd, key * 17 + i, 0.0, TAU)
		var d: float = s * NbHash.range_f(sd, key * 17 + 30 + i, 1.3, 2.1)
		ci.draw_circle(Vector2(cos(a), sin(a)) * d, s * NbHash.range_f(sd, key * 17 + 60 + i, 0.07, 0.2), col)
	for i in 2:
		var dx: float = s * NbHash.range_f(sd, key * 17 + 90 + i, -0.6, 0.6)
		var dl: float = NbHash.range_f(sd, key * 17 + 100 + i, 14.0, 34.0) * u
		GraffitiTitle.draw_drip(ci, Vector2(dx, 0.0), dl, int(s * 6.0), col)


static func _paint_sticker(ci: CanvasItem, s: float, col: Color, key: int, u: float) -> void:
	var shape: int = key % 5
	var pts := _sticker_poly(shape, s)
	var border: float = maxf(4.0, s * 0.13)
	# drop shadow, the white die-cut border, then the colour field and its glyph
	ci.draw_colored_polygon(_offset_poly(pts, border, Vector2(3.0 * u, 4.0 * u)), NbPalette.N_0_0_0_0p5)
	ci.draw_colored_polygon(_offset_poly(pts, border, Vector2.ZERO), NbPalette.H_F4F1E8)
	ci.draw_colored_polygon(pts, col.darkened(0.15))
	ci.draw_colored_polygon(_offset_poly(pts, -s * 0.12, Vector2.ZERO), col)
	var ink := NbPalette.N_0p05_0p04_0p1_1p0
	match shape:
		0:  # bolt
			ci.draw_colored_polygon(PackedVector2Array([Vector2(s * 0.1, -s * 0.55), Vector2(-s * 0.3, s * 0.05), Vector2(-s * 0.02, s * 0.05), Vector2(-s * 0.12, s * 0.55), Vector2(s * 0.3, -s * 0.08), Vector2(s * 0.03, -s * 0.08)]), ink)
		1:  # eye
			ci.draw_colored_polygon(_eye_poly(s * 0.62, s * 0.3), ink)
			ci.draw_circle(Vector2.ZERO, s * 0.17, col)
			ci.draw_circle(Vector2.ZERO, s * 0.08, ink)
		2:  # chevrons
			for i in 3:
				var y: float = (float(i) - 1.0) * s * 0.28
				ci.draw_polyline(PackedVector2Array([Vector2(-s * 0.32, y - s * 0.12), Vector2(0.0, y + s * 0.1), Vector2(s * 0.32, y - s * 0.12)]), ink, maxf(3.0, s * 0.1))
		3:  # power mark
			ci.draw_arc(Vector2.ZERO, s * 0.36, deg_to_rad(-60.0), deg_to_rad(240.0), 24, ink, maxf(3.0, s * 0.1))
			ci.draw_line(Vector2(0.0, -s * 0.5), Vector2(0.0, -s * 0.05), ink, maxf(3.0, s * 0.1))
		_:  # cross-hair
			ci.draw_arc(Vector2.ZERO, s * 0.36, 0.0, TAU, 28, ink, maxf(3.0, s * 0.08))
			ci.draw_line(Vector2(-s * 0.55, 0.0), Vector2(s * 0.55, 0.0), ink, maxf(2.0, s * 0.06))
			ci.draw_line(Vector2(0.0, -s * 0.55), Vector2(0.0, s * 0.55), ink, maxf(2.0, s * 0.06))
	# a gloss streak across the vinyl
	ci.draw_line(Vector2(-s * 0.55, -s * 0.5), Vector2(-s * 0.1, -s * 0.8), NbPalette.N_1_1_1_0p35, maxf(2.0, s * 0.07))


# --- the Control form ------------------------------------------------------------------------------

func _rebuild() -> void:
	_elems = layout(cover_seed, size, baked)
	queue_redraw()


func _draw() -> void:
	var u: float = size.x / DESIGN_SIZE.x
	var sp: float = 0.0 if baked else size.x * SPINE_K
	var cr: float = size.x * CORNER_R_K
	# the board: black, right corners rounded
	draw_colored_polygon(_rounded_poly(Rect2(Vector2.ZERO, size), 0.0, cr), COVER_BLACK)
	paint(self, Vector2.ZERO, size, cover_seed, _elems, sp)
	if draw_label and not baked:
		_draw_label(u)
	if not baked:
		_draw_spine(sp, u)
	# the board's edge: a thin lighter rim so the black cover reads on a dark desk
	var edge := _rounded_poly(Rect2(Vector2.ZERO, size), 0.0, cr)
	edge.append(edge[0])
	draw_polyline(edge, NbPalette.N_1_1_1_0p16, maxf(1.5, 2.0 * u))


func _draw_spine(sp: float, u: float) -> void:
	draw_rect(Rect2(0.0, 0.0, sp, size.y), SPINE_BLACK)
	# cloth weave: fine horizontal threads, and the two stitched seams
	var y: float = 0.0
	while y < size.y:
		draw_line(Vector2(0.0, y), Vector2(sp, y), Color(SPINE_THREAD, 0.5), 1.0)
		y += 3.0 * u
	draw_line(Vector2(sp, 0.0), Vector2(sp, size.y), NbPalette.N_0_0_0_0p8, 3.0 * u)
	draw_line(Vector2(sp - 3.0 * u, 0.0), Vector2(sp - 3.0 * u, size.y), NbPalette.N_1_1_1_0p1, 1.0)
	var sy: float = 14.0 * u
	while sy < size.y:
		draw_line(Vector2(sp * 0.5, sy), Vector2(sp * 0.5, sy + 7.0 * u), Color(SPINE_THREAD, 0.9), 1.5)
		sy += 22.0 * u


func _draw_label(u: float) -> void:
	var r := label_rect()
	var sb := StyleBoxFlat.new()
	sb.bg_color = NbPalette.H_F6F4EE
	sb.set_corner_radius_all(int(20.0 * u))
	sb.border_color = NbPalette.N_0p05_0p05_0p08_1p0
	sb.set_border_width_all(maxi(2, int(3.0 * u)))
	sb.shadow_color = Color(GLOW_CYAN, 0.55)
	sb.shadow_size = int(26.0 * u)
	draw_style_box(sb, r)
	# a pink second glow under the cyan, off to one side
	var sb2 := StyleBoxFlat.new()
	sb2.bg_color = NbPalette.N_0_0_0_0
	sb2.set_corner_radius_all(int(20.0 * u))
	sb2.shadow_color = Color(NEON[0], 0.25)
	sb2.shadow_size = int(14.0 * u)
	sb2.shadow_offset = Vector2(4.0 * u, 5.0 * u)
	draw_style_box(sb2, r)
	draw_style_box(sb, r)


## A rounded rectangle as a polygon; the left corners follow `left_r`, the right ones `right_r`.
static func _rounded_poly(r: Rect2, left_r: float, right_r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps: int = 8
	var corners: Array = [
		[Vector2(r.end.x - right_r, r.position.y + right_r), -PI * 0.5, right_r],
		[Vector2(r.end.x - right_r, r.end.y - right_r), 0.0, right_r],
		[Vector2(r.position.x + left_r, r.end.y - left_r), PI * 0.5, left_r],
		[Vector2(r.position.x + left_r, r.position.y + left_r), PI, left_r],
	]
	for c in corners:
		for i in steps + 1:
			var a: float = float(c[1]) + float(i) / float(steps) * PI * 0.5
			pts.append((c[0] as Vector2) + Vector2(cos(a), sin(a)) * float(c[2]))
	return pts


static func _sticker_poly(shape: int, s: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match shape:
		0:  # hexagon
			for i in 6:
				var a: float = TAU * float(i) / 6.0 + PI / 6.0
				pts.append(Vector2(cos(a), sin(a)) * s)
		1:  # circle
			for i in 28:
				var a: float = TAU * float(i) / 28.0
				pts.append(Vector2(cos(a), sin(a)) * s)
		2:  # shield
			pts = PackedVector2Array([Vector2(-s, -s * 0.9), Vector2(s, -s * 0.9), Vector2(s, s * 0.1), Vector2(0.0, s * 1.05), Vector2(-s, s * 0.1)])
		3:  # rounded square
			pts = _rounded_poly(Rect2(-s * 0.9, -s * 0.9, s * 1.8, s * 1.8), s * 0.3, s * 0.3)
		_:  # starburst
			for i in 16:
				var a: float = TAU * float(i) / 16.0
				var r: float = s * (1.0 if i % 2 == 0 else 0.78)
				pts.append(Vector2(cos(a), sin(a)) * r)
	return pts


## The polygon pushed outward by `d` px from its centroid (a cheap die-cut border) and moved by `by`.
static func _offset_poly(pts: PackedVector2Array, d: float, by: Vector2) -> PackedVector2Array:
	var c := Vector2.ZERO
	for p in pts:
		c += p
	c /= float(pts.size())
	var out := PackedVector2Array()
	for p in pts:
		var dir: Vector2 = (p - c).normalized()
		out.append(p + dir * d + by)
	return out


static func _eye_poly(w: float, h: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 13:
		var t: float = float(i) / 12.0
		pts.append(Vector2(lerpf(-w, w, t), -h * sin(t * PI)))
	for i in range(11, 0, -1):
		var t2: float = float(i) / 12.0
		pts.append(Vector2(lerpf(-w, w, t2), h * sin(t2 * PI)))
	return pts
