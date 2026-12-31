class_name RoomWhat
extends RefCounted
## What a fight room of theirs is: the one large thing that stands in it, how it is laid out, and the one colour it is lit in. Seen through its window from
## the street (`RoomWindow`), on the way in and during the fight (`RoomStory`, `WorldRoom`, `RoomLock`) it is always the same.
## It follows from the room's place in the run alone. Colours: `rooms.lock.story.rooms`. It says nothing about who waits there.

const TANKS := &"tanks"
const LOCKERS := &"lockers"
const EGGS := &"eggs"
const CAGE := &"cage"  ## an elite's
const SAMPLES := &"samples"  ## a server rack's, the target's
## What the side walls of each are (`route_room.gdshader`, `other_wall`): tiles, ice, brick, cables, slats.
const WALLS: Dictionary[StringName, int] = {TANKS: 1, LOCKERS: 2, EGGS: 3, CAGE: 4, SAMPLES: 5}
## What an ordinary fight can have, in turn; each in `LAYOUTS` ways.
const TURNS: Array[StringName] = [TANKS, LOCKERS, EGGS]
const LAYOUTS := 2
const STORES := 3
## So many turns on from one lane to the next. Rooms side by side differ; from any room to the next one the thing or its layout does.
const PER_LANE := 2

var what := TANKS
var layout := 0
## What the store behind its door keeps (`route_room.gdshader`, `store_fill`).
var store := 0
## The room's key light, and what its walls take of it (a tint).
var key := Palette.WHITE_HOT
var tint := Palette.WHITE_HOT


## What a `kind` room is that is the `lane`th of step `layer`; null for a room nobody fights in.
static func of(kind: String, elite: bool, layer: int, lane: int) -> RoomWhat:
	if kind != RoomMaterial.FIGHT_KIND and kind != "server_rack":
		return null
	var turn := posmod(layer - 1 + PER_LANE * lane, TURNS.size() * LAYOUTS)
	var out := RoomWhat.new()
	out.layout = turn / TURNS.size()
	out.what = SAMPLES if kind == "server_rack" else (CAGE if elite else TURNS[turn % TURNS.size()])
	var look: Dictionary = StreetRouteConfigData.shipped().rooms["lock"]["story"]["rooms"][String(out.what)]
	out.store = posmod(turn, STORES)
	out.key = RoomMaterial.rgb(look["key"])
	out.tint = RoomMaterial.rgb(look["tint"])
	return out


## What room `r` of a route's data is (`rooms()`: kind, elite, layer, lane).
static func of_room(r: Dictionary) -> RoomWhat:
	return of(String(r.get("kind", "")), bool(r.get("elite", false)), int(r.get("layer", 1)), int(r.get("lane", 0)))
