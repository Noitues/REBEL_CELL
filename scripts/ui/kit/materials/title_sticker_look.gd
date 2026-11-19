class_name TitleStickerLook
extends Resource
## A-202 title option A (round 33 ui_chrome, designer-locked): the look of the title's three baked plan stickers,
## BREACH, SIMULATE (the glitch set: calm and burst frames on one die-cut) and OVERTHROW (its last O the rebel-fist
## pictogram). Read by TitleStickerCanvas and TitleStickerGlitch, baked by tools/art/title_sticker_baker.tscn. Colours
## are Palette tokens; this holds the sizes, seeds and glitch amounts. Read-only at runtime.

const PATH := "res://content/config/title_sticker_look.tres"

## The bake's scale over the kit's 1x sticker (the kit's edge, keyline, extrude, track and the glitch px grow by it).
@export var scale_k: float = 2.0
## The lettering size of the baked words (px in the baked image: the concept's 60 board px at 2x).
@export var lettering_px: int = 120
## Per word: the seed of its glyph jitter (the concept's seeds 50 / 51 / 52).
@export var seeds: Dictionary = {"BREACH": 50, "SIMULATE": 51, "OVERTHROW": 52}
## OVERTHROW: the letter slot (0-based) the fist pictogram takes (the last O).
@export var fist_slot: int = 7
## The fist's slot: its advance as a share of the O's, its height as a share of the caps.
@export var fist_advance_k: float = 1.18
@export var fist_height_k: float = 1.16
## The fist fill's top: the REBEL_CELL red lightened by this share (a vertical gradient like every sticker fill).
@export var fist_top_lift: float = 0.18
## SIMULATE glitch (round 33 menu33.glitch_art): the pink / green split ghosts' offset (1x px), the strengths of the
## calm frame and the burst frames, how many burst frames.
@export var split_px: float = 3.0
@export var calm_strength: float = 0.6
@export var burst_strength: float = 1.0
@export var burst_frames: int = 2
## Shifted bands: count = int(band_k x strength - 0.5); height and sideways shift ranges (1x px).
@export var band_k: float = 3.0
@export var band_h: Vector2 = Vector2(3.0, 9.0)
@export var band_shift: Vector2 = Vector2(3.0, 7.0)
## Scan lines over the letters: count = int(line_base + line_k x strength); thickness range (1x px); the fill
## grown by `line_grow_px` (1x) is where they show.
@export var line_base: float = 2.0
@export var line_k: float = 2.0
@export var line_h: Vector2 = Vector2(1.0, 2.0)
@export var line_grow_px: float = 2.0
## TITLE1 (b_title_look.tres `verb_art`): the file key each word bakes to under VerbSticker.ART_DIR (`<key>.png`,
## `<key>_burst_N.png`); "" = not baked (OVERTHROW keeps the concept's fist art; set a key to bake the kit fist;
## A-217: SIMULATE is off the title, so it is not baked: key it "simulate" to rebuild its glitch set).
@export var bake_keys: Dictionary = {"BREACH": "breach", "SIMULATE": "", "OVERTHROW": ""}
## The baked drop shadow (VerbSticker shows concept art with its own shadow): its offset as a share of the lettering
## size (VerbSticker.SHADOW_SHARE's slant), its alpha (under 0.5, so the die-cut body stays the opaque rect) and the
## blur (two box-blur passes of this radius, px).
@export var shadow_offset_k: Vector2 = Vector2(0.05, 0.1)
@export var shadow_alpha: float = 0.45
@export var shadow_blur_px: int = 4
## The split ghosts' alpha (the concept's 0.95).
@export var ghost_alpha: float = 0.95

static var _shared: TitleStickerLook = null


## The look from config.
static func shared() -> TitleStickerLook:
	if _shared == null:
		_shared = load(PATH) as TitleStickerLook
	return _shared
