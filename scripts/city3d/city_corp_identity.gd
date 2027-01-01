class_name CityCorpIdentity
extends RefCounted
## PROCGEN slice 9 (S9.1): the identity table lookup. A corporation with a `CorpIdentityData` file gets its massing
## bias, facade palette, sign family and detail vocabulary on its tower parcels; every other corporation (and the
## off-territory sprawl) has no entry and keeps today's behaviour.

const DIR := "res://content/city/corp_identity/"
static var _cache: Dictionary = {}


## The identity of `corp`, or null (no entry: today's look).
static func of(corp: StringName) -> CorpIdentityData:
	if corp == &"":
		return null
	if not _cache.has(corp):
		var path := "%s%s.tres" % [DIR, corp]
		_cache[corp] = load(path) as CorpIdentityData if ResourceLoader.exists(path) else null
	return _cache[corp]


## The facade palette of `corp` when its identity has one, else an empty array.
static func palette(corp: StringName) -> Array[Color]:
	var d := of(corp)
	return d.facade_palette if d != null else ([] as Array[Color])


## True when `corp`'s identity lists detail `tag`.
static func has_detail(corp: StringName, tag: StringName) -> bool:
	var d := of(corp)
	return d != null and d.detail_vocab.has(String(tag))


## Clears the cache (tests).
static func reset() -> void:
	_cache.clear()
