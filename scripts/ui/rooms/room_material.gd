class_name RoomMaterial
extends RefCounted
## The look of one room of a run (`route_room.gdshader`): plates, grime, stickers, the corporation's crest, the door and the store behind it. The same for
## the rooms of today's street (`RouteRig`) and the halls in the World (`WorldRoom`). Numbers: `StreetRouteConfigData.rooms`.

const SHADER := preload("res://shaders/city/route_room.gdshader")
## The kind of room that is fought in: its door is the lock, and opens when the fight is won.
const FIGHT_KIND := "router"


## The material of a `kind` room of corporation `corp_id` ("" = no crest).
static func make(kind: String, elite: bool, corp_id: String) -> ShaderMaterial:
	var look: Dictionary = StreetRouteConfigData.shipped().rooms
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"energy", float(look["energy_idle"]))
	mat.set_shader_parameter(&"door", int((look["doors"] as Dictionary).get(kind, 0)))
	mat.set_shader_parameter(&"walked_light", rgb(look["walked_light"]))
	var art := StreetRouteOverlay.art_for(kind, elite)
	if art != null:
		mat.set_shader_parameter(&"mark", art)
	# In a fight room the lock hangs on that door, no sticker (board fight_rest of group "fight").
	mat.set_shader_parameter(&"mark_k", 0.0 if kind == FIGHT_KIND else 1.0)
	mat.set_shader_parameter(&"store_light", rgb(look["store_light"]))
	mat.set_shader_parameter(&"store_gain", float(look["store_gain"]))
	mat.set_shader_parameter(&"store_depth", float(look["store_depth"]))
	var crest_at := String(look["crest"]) % corp_id
	if ResourceLoader.exists(crest_at):
		mat.set_shader_parameter(&"crest", load(crest_at))
		mat.set_shader_parameter(&"crest_k", float(look["crest_k"]))
	var ours := load(String(look["cell_sticker"])) as Texture2D
	mat.set_shader_parameter(&"mark_b", ours)
	mat.set_shader_parameter(&"mark_b_aspect", float(ours.get_width()) / maxf(1.0, float(ours.get_height())))
	return mat


## The colour a `kind` room is lit in.
static func color_of(kind: String, elite: bool) -> Color:
	var look: Dictionary = StreetRouteConfigData.shipped().rooms
	return rgb(look["elite"] if elite and kind == FIGHT_KIND else look["colors"][kind])


## `a` ([r, g, b]) as a colour.
static func rgb(a: Array) -> Color:
	return Color(float(a[0]), float(a[1]), float(a[2]))
