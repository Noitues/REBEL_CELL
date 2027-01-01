class_name BRaidLook
extends RefCounted
## Raid screen placeholder look (S8c; art's raid look replaces it under `scripts/ui/raid/look/`). One color per role
## and per class, the same everywhere they show (shop, crew, map pads, playback; PORT_SPEC 7.3 "role colors
## consistent"). Colors come from the Palette in content order (role / class order of the content), never by name.

const SWATCHES: Array[Color] = [Palette.CELL_ACID, Palette.CORP_SOLACE, Palette.CRT_AMBER, Palette.NEON_VIOLET,
	Palette.CELL_PINK, Palette.RESIST_GOLD, Palette.CORP_HALCYON, Palette.CORP_ORBITAL, Palette.NOTE_YELLOW,
	Palette.CORP_MERIDIAN, Palette.TERMINAL_TEXT, Palette.STICKER_PINK]
## Faint cell grid, sockets and other rule geometry (set 8: system marks are cyan; placeholder teal here).
## The player's plan is pencil.
const GRID := Palette.TERMINAL_TEXT
const ROUTE := Palette.PENCIL_THREAT
const PLAN := Palette.PENCIL_PLAN
const BAD := Palette.HARM
## Our barricades on the road (playback): the bar's fill is the hp left.
const WALL := Palette.RESIST_GOLD


## The color of role `role` (a role id of the raid content; unknown ids get the plain ink).
static func role_color(k: RaidContent, role: String) -> Color:
	var ids: Array = k.roles.keys()
	IdSort.sort_ids(ids)
	var i: int = ids.find(role)
	return SWATCHES[i % SWATCHES.size()] if i >= 0 else Palette.TEXT_MID


## The role of weapon `key` (its first role; "" = none).
static func weapon_role(k: RaidContent, key: String) -> String:
	var w: BWeaponData = k.weapons.get(key)
	return String(w.roles[0]) if w != null and not w.roles.is_empty() else ""


## The color of weapon `key` (its role's).
static func weapon_color(k: RaidContent, key: String) -> Color:
	return role_color(k, weapon_role(k, key))


## The color of operative class `cls` among the campaign's classes `order`.
static func class_color(order: PackedStringArray, cls: String) -> Color:
	var i: int = order.find(cls)
	return SWATCHES[(i + 1) % SWATCHES.size()] if i >= 0 else Palette.TEXT_MID


## The color of corp unit kind `kind` (the unit row's own color).
static func unit_color(k: RaidContent, kind: String) -> Color:
	var u: Resource = k.units.get(kind)
	var hex: String = String(u.get("color")) if u != null else ""
	return Color.from_string(hex, Palette.HARM) if hex != "" else Palette.HARM


## The short tag of weapon `key` (its abbreviation) with `st` stars.
static func weapon_tag(k: RaidContent, key: String, st: int) -> String:
	var w: BWeaponData = k.weapons.get(key)
	var ab: String = w.abbr if w != null and w.abbr != "" else key.left(3)
	return ab + "*".repeat(maxi(0, st - 1))
