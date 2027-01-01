class_name RoomWhat
extends RefCounted
## What a fight room of theirs is: the enemy that waits there, the one large thing it is known by, and the two lights it stands in. One enemy, one picture:
## it follows from the enemy's id alone, so it is the same in every street, seen through its window (`RoomWindow`), on the way in and during the fight
## (`RoomStory`, `WorldRoom`, `RoomLock`). Which enemy has which: `rooms.lock.story.foes`.

## The families: what stands along the side walls, and what these are made of.
const TANKS := &"tanks"
const LOCKERS := &"lockers"
const EGGS := &"eggs"
const CAGE := &"cage"  ## the elites'
const SAMPLES := &"samples"  ## the racks'
## What the side walls of each are (`route_room.gdshader`, `other_wall`): tiles, ice, brick, cables, slats.
const WALLS: Dictionary[StringName, int] = {TANKS: 1, LOCKERS: 2, EGGS: 3, CAGE: 4, SAMPLES: 5}
const RACK := "server_rack"
const STORES := 3
## So many turns on from one lane to the next, where nobody says who waits.
const PER_LANE := 2

var foe := ""
var what := TANKS
## What it is known by (`RoomFoe.FORMS`); "" for the thing of its family.
var form := &""
## 1: everything is on the other side, and something else is broken.
var layout := 0
## What the store behind its door keeps (`route_room.gdshader`, `store_fill`).
var store := 0
## The light its thing gives, the cooler one from the other side, what the walls take of all light (a tint), and what glows in the thing.
var key := Palette.WHITE_HOT
var cool := Palette.WHITE_HOT
var tint := Palette.WHITE_HOT
var body := Palette.WHITE_HOT
## What that thing keeps of its light while the wheel is played.
var rests := 0.5


## What a `kind` room is where `p_foe` waits; null for a room nobody fights in. Without one (labs, old saves) its place in the run says who: the `lane`th of
## step `layer`.
static func of(kind: String, elite: bool, layer: int, lane: int, p_foe: String = "") -> RoomWhat:
	if kind != RoomMaterial.FIGHT_KIND and kind != RACK:
		return null
	var story := _story()
	var turn := maxi(0, layer - 1) + PER_LANE * lane
	var out := RoomWhat.new()
	out.foe = p_foe
	if not (story["foes"] as Dictionary).has(p_foe):
		var some: Array = story["unnamed"]["rack" if kind == RACK else ("elite" if elite else "fight")]
		out.foe = some[turn % some.size()]
	var look: Dictionary = story["foes"][out.foe]
	out.what = StringName(look["family"])
	out.form = StringName(look["form"])
	out.layout = int(look["left"])
	out.store = turn % STORES
	out.key = RoomMaterial.rgb(look["key"])
	out.cool = RoomMaterial.rgb(look["cool"])
	out.tint = RoomMaterial.rgb(look["tint"])
	out.body = RoomMaterial.rgb(look["body"])
	out.rests = float(look.get("rests", story["rests"]))
	return out


## What room `r` of a route's data is (`rooms()`: kind, elite, layer, lane, foe; `left`, where the way one looks in says on which side its thing is seen).
static func of_room(r: Dictionary) -> RoomWhat:
	var out := of(String(r.get("kind", "")), bool(r.get("elite", false)), int(r.get("layer", 1)), int(r.get("lane", 0)), String(r.get("foe", "")))
	if out != null and r.has("left"):
		out.layout = int(bool(r["left"]))
	return out


## What a room of `kind` that nobody fights in shows in its window (`RoomFoe.FORMS`); "" for its own furniture.
static func form_of(kind: String) -> StringName:
	return StringName(_story()["others"].get(kind, ""))


static func _story() -> Dictionary:
	return StreetRouteConfigData.shipped().rooms["lock"]["story"]
