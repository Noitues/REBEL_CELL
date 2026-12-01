class_name NbMotifCategory
extends RefCounted
## NB1j: an image category of the notebook cover (designer 2026-11-26: "roughly 10 different categories of images to choose from for
## the big, medium, and small images, and then like minded words. Each category should have 3-8 different types in it").
##
## A category is one self-contained file under `DIR` (`motifs/<id>.gd`, no class_name) that extends this class and:
##   - in `_init()` sets `id` (StringName, the file's base name), `display_name`, `words` (WORDS_MIN..WORDS_MAX like-minded cover
##     words, upper case, at most WORD_LEN_MAX characters) and calls `add_type(type_id, tiers, drips)` TYPES_MIN..TYPES_MAX times
##     (`tiers` a mask of Tier: HERO = the cover's one extra-large image and the big anchors, MID, SMALL; type ids are unique across
##     all categories);
##   - overrides `paint(type_id, p, col, col2, key)`: paints that type into the `NbPainter` in motif units (half-size 1, centre at the
##     origin, y down, within +-NbMotifs.REACH), a pure function of its arguments (seeded variation by `key` through NbHash; hero
##     detail when `p.hero`).
## The registry (`all`) finds every category file in DIR by itself, sorted by file name, so a new category is one new file.

enum Tier { HERO = 1, MID = 2, SMALL = 4 }
const TIERS: Array[int] = [Tier.HERO, Tier.MID, Tier.SMALL]
const TIER_NAMES: Array[String] = ["hero", "mid", "small"]
const DIR := "res://scripts/ui/kit/notebook_art/motifs/"
const TYPES_MIN := 3
const TYPES_MAX := 8
const WORDS_MIN := 8
const WORDS_MAX := 15
const WORD_LEN_MAX := 12

var id: StringName = &""
var display_name: String = ""
var words: Array[String] = []
## One Dictionary per type: {"id": StringName, "tiers": int (Tier mask), "drips": bool}.
var types: Array[Dictionary] = []

static var _all: Array = []
static var _loaded: bool = false


## Adds a type: its id, the size tiers it is painted for (a Tier mask) and whether paint drips run off its bottom.
func add_type(type_id: StringName, tiers: int, drips: bool = true) -> void:
	types.append({"id": type_id, "tiers": tiers, "drips": drips})


## Paints type `type_id` into `p` (motif units). Every category file overrides this.
func paint(type_id: StringName, _p: NbPainter, _col: Color, _col2: Color, _key: int) -> void:
	push_error("NbMotifCategory %s: no painter for %s" % [id, type_id])


## The ids of this category's types, in their order.
func type_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for t in types:
		out.append(t["id"])
	return out


## The ids of the types painted for size tier `tier` (a Tier value).
func types_for(tier: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for t in types:
		if int(t["tiers"]) & tier:
			out.append(t["id"])
	return out


## Every category, sorted by file name (loaded once).
static func all() -> Array:
	if _loaded:
		return _all
	_loaded = true
	var names: Array[String] = []
	for f in DirAccess.get_files_at(DIR):
		var base: String = f.trim_suffix(".remap")  # an exported build lists x.gd.remap / x.gdc
		if base.ends_with(".gd") or base.ends_with(".gdc"):
			var stem: String = base.get_basename()
			if not names.has(stem):
				names.append(stem)
	IdSort.sort_ids(names)
	for stem in names:
		var scr: Script = load(DIR + stem + ".gd")
		if scr == null or not scr.can_instantiate():
			push_error("NbMotifCategory: %s does not load" % stem)
			continue
		var cat: NbMotifCategory = scr.new()
		_all.append(cat)
	return _all


## The category `cat_id` (null when there is none).
static func find(cat_id: StringName) -> NbMotifCategory:
	for c in all():
		if (c as NbMotifCategory).id == cat_id:
			return c
	return null


## The ids of every category, in registry order.
static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for c in all():
		out.append((c as NbMotifCategory).id)
	return out


# --- shared painting helpers for category files ---------------------------------------------------

## The gunmetal of a motif painted in `col`.
static func metal_of(col: Color) -> Color:
	return NbMotifArt.METAL.lerp(col, NbMotifArt.METAL_TINT)


## `pts` rotated by `a` radians about the origin, then moved by `off`.
static func xf(pts: PackedVector2Array, a: float, off: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in pts:
		out.append(q.rotated(a) + off)
	return out


## A stadium (capsule) from `a` to `b` of radius `r`.
static func capsule(a: Vector2, b: Vector2, r: float, n: int = 10) -> PackedVector2Array:
	var d: Vector2 = (b - a).normalized()
	var base: float = d.angle()
	var out := PackedVector2Array()
	for i in n + 1:
		var t: float = base - PI * 0.5 + PI * float(i) / float(n)
		out.append(b + Vector2(cos(t), sin(t)) * r)
	for i in n + 1:
		var t2: float = base + PI * 0.5 + PI * float(i) / float(n)
		out.append(a + Vector2(cos(t2), sin(t2)) * r)
	return out


## A tube along `pts` (cable, rod, strand): ink, dark body, base tone and a thin light along the lit side.
static func tube(p: NbPainter, pts: PackedVector2Array, w: float, base: Color) -> void:
	p.stroke(pts, w + p.outer_w(0.9) * 2.0, NbPainter.INK)
	p.stroke(pts, w, NbPainter.tone(base, -1.0))
	p.stroke(NbPainter.moved(pts, NbPainter.LIGHT * w * 0.14), w * 0.62, base)
	p.stroke(NbPainter.moved(pts, NbPainter.LIGHT * w * 0.3), w * 0.18, Color(NbPainter.tone(base, 2.0), 0.85))


## NB1j: the hero finish of a big painted shape: tonal steps, mottling and pits (only when `p.hero`; the painter adds wear to each
## hero plate by itself).
static func hero_finish(p: NbPainter, shape: PackedVector2Array, base: Color, key: int) -> void:
	if not p.hero:
		return
	p.tonal_steps(shape, base, NbMotifArt.HERO_STEPS - 2, 0.035, 0.1)
	p.mottle(shape, base, 60, 0.1, key + 19)
	p.pits(shape, floori(NbMotifArt.HERO_PITS * 0.25), Vector2(0.003, 0.009), base, key + 31)
