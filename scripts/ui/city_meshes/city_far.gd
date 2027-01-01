class_name CityFar
extends RefCounted
## The whole browser city as it is seen from far off: masses, soil and streets, and the map of its blocks. Read-only for all who borrow it; whose ground a
## place is, power and Heat are not in it, those are uniforms of whoever draws.

const ALL := Rect2(CityBlockMap.FROM, CityBlockMap.FROM, CityBlockMap.WIDE, CityBlockMap.WIDE)

var city: RaidBoardCity
## The masses, in tiles.
var masses: Array[ArrayMesh] = []
var soil: ArrayMesh
var road: ArrayMesh
## What stands on the blocks without a house (CityYards.boxes).
var yards: Array[Array] = []
var blocks: CityBlockMap
var quarters: CityQuarters


## Builds it from `p_city`. Runs on any thread.
static func build(p_city: RaidBoardCity, look: RaidBoardLookData) -> CityFar:
	var out := CityFar.new()
	out.city = p_city
	out.blocks = CityBlockMap.build(p_city, look.metre)
	var guides := CityGuides.of(p_city)
	out.quarters = CityQuarters.build()
	var bare := RaidBoardModel.new()
	bare.city = p_city
	bare.data = {"blocks": nobodys(p_city), "streets": [], "targets": [], "box": [0, 0, 0, 0]}
	out.soil = RaidBoardMesher.new(look).ground(bare, ALL)
	var mesher := CityViewMesher.new(look.metre)
	out.masses = mesher.mass_tiles(p_city, out.blocks, guides)
	out.yards = CityYards.boxes(p_city, mesher.bare)
	out.road = CityViewMesher.new(look.metre).streets(p_city, look.deck_height, guides)
	return out


## Every block of `city` nobody's.
static func nobodys(city: RaidBoardCity) -> Array:
	var out := []
	out.resize(city.blocks.size())
	out.fill(0)
	return out


## All masses as one mesh, for who has to look at each: put together anew for whoever asks. No variable: `CityShelf` keeps those.
func whole_mass() -> ArrayMesh:
	var out := ArrayMesh.new()
	for t in masses:
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t.surface_get_arrays(0), [], {}, t.surface_get_format(0))
	return out
