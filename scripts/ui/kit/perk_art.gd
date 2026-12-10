class_name PerkArt
extends RefCounted
## FWB31 (art NF13, designer 2B): the placeholder perk stickers of v24, keyed by the perks_v24.json ids (talents AFTER, REFIT, ...;
## implants I_DEADMAN, I_LEECH, ...). Talent = a round violet die (the talent wheel's sticker slots), implant = a green chip die with
## pins (the notebook's implant chip, replacing the letter die). A Campaign B id (`b_implant_deadman`, `b_talent_refit`) resolves by
## stripping its prefix, so the art lights up when content carries the v24 ids; an id with no art returns null and the caller draws
## its old face. View only: textures are read-only assets in `assets/ui/perks/` (png 128 px, transparent).

const DIR := "res://assets/ui/perks/"
const IMPLANT_PREFIX := "I_"
const CONTENT_IMPLANT := "B_IMPLANT_"
const CONTENT_TALENT := "B_TALENT_"

static var _cache: Dictionary = {}


## The perks_v24.json key of a content id (`b_implant_deadman` -> `I_DEADMAN`, `b_talent_refit` -> `REFIT`; a key stays as it is).
static func key_of(id: String) -> String:
	var u: String = id.to_upper()
	if u.begins_with(CONTENT_IMPLANT):
		return IMPLANT_PREFIX + u.trim_prefix(CONTENT_IMPLANT)
	if u.begins_with(CONTENT_TALENT):
		return u.trim_prefix(CONTENT_TALENT)
	return u


## The sticker texture of `id` (a talent or implant), null when there is no art for it.
static func texture(id: String) -> Texture2D:
	var k: String = key_of(id)
	if _cache.has(k):
		return _cache[k]
	var path: String = "%sperk_%s.png" % [DIR, k]
	var t: Texture2D = load(path) as Texture2D if k != "" and ResourceLoader.exists(path) else null
	_cache[k] = t
	return t


## True when `id` has a perk sticker.
static func has(id: String) -> bool:
	return texture(id) != null


## Draws the sticker of `id` in `r` on `ci`; false (nothing drawn) when there is no art for it.
static func draw(ci: CanvasItem, id: String, r: Rect2, modulate: Color = Palette.NO_TINT) -> bool:
	var t: Texture2D = texture(id)
	if t == null:
		return false
	ci.draw_texture_rect(t, r, false, modulate)
	return true
