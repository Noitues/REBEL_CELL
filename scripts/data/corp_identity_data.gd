class_name CorpIdentityData
extends Resource
## PROCGEN slice 9 (S9.1): one corporation's identity on its tower parcels. One per corporation that has
## one, `content/city/corp_identity/<corp>.tres`, id `corp_identity_<corporation id>`. A corporation without a
## file keeps today's look. Read-only at runtime (CityCorpIdentity loads it).
## Numbers that already live in a config (Solace: `city_sol_height_k`, `city_sol_min_floors`, the `solace_*` kit
## colours) stay there; the table names the bias and carries what had no home: the facade palette and the
## porthole rows.

const ID_PREFIX := "corp_identity_"

@export var id: StringName
@export var corporation_id: StringName
## Massing bias id: `plinth_midrise` = the plinth and mid-rise of the `city_sol_*` layout (heights and floors from there).
@export var massing_bias: StringName = &""
## Palette id (names the facade palette below; reviewers and the lint feed read it).
@export var palette_id: StringName = &""
## The facade albedo of the corporation's buildings (replaces `CityConfig.district_mats[corp]` when not empty).
@export var facade_palette: Array[Color] = []
## Sign family id (the neon / sign kit keys on it; empty = the city default).
@export var sign_family: StringName = &""
## Detail vocabulary ids, in priority order (`porthole_rows`, `capsule_bays`, ...).
@export var detail_vocab: PackedStringArray = PackedStringArray()
## Oval porthole rows on the clinic / mid-rise wall (kit part 5): pitch along the wall and per storey band in metres of
## the kit's own unit (x across, y up), the oval's half size as shares of the pitch (x, y); (0, 0) pitch = no portholes.
@export var porthole_pitch: Vector2 = Vector2.ZERO
@export var porthole_size: Vector2 = Vector2(0.32, 0.22)
## The facade's leaf-green glass emission scale at the portholes (1 = the clinic band's).
@export var porthole_glass_k: float = 1.0
## S9b: how much of the facade's ungraded colour survives the night grade (0 = none, the grade flattens it; 1 = all).
@export_range(0.0, 1.0) var grade_keep: float = 0.0
## S9b: the roughness class tag the corporation's kit buildings write so the post can find them (a building tag, 0.5 to 1,
## distinct from the plain 1.0 and the street / neon / park classes); read only when `grade_keep` > 0.
@export_range(0.5, 1.0) var grade_tag: float = 0.8


## `corp_identity_<corporation id>`.
static func id_for(corp: StringName) -> StringName:
	return StringName(ID_PREFIX + String(corp))


## Empty when valid.
func validate() -> PackedStringArray:
	var e := PackedStringArray()
	if corporation_id == &"":
		e.append("corporation_id is empty.")
	elif id != id_for(corporation_id):
		e.append("id must be %s." % id_for(corporation_id))
	if palette_id == &"":
		e.append("palette_id is empty.")
	if facade_palette.is_empty():
		e.append("facade_palette is empty.")
	if sign_family == &"":
		e.append("sign_family is empty.")
	if detail_vocab.is_empty():
		e.append("detail_vocab is empty.")
	if porthole_pitch.x < 0.0 or porthole_pitch.y < 0.0:
		e.append("porthole_pitch must not be negative.")
	if porthole_size.x <= 0.0 or porthole_size.x > 0.5 or porthole_size.y <= 0.0 or porthole_size.y > 0.5:
		e.append("porthole_size must be in (0, 0.5].")
	return e
