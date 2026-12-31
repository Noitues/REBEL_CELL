class_name CityBFieldImage
extends RefCounted
## PG4q (A-208): the per-prism building fields as a float texture the building shader reads (`bf_tex`). The prism index rides in
## INSTANCE_CUSTOM.y (`FacadeRules.pack_index`), so the shader finds a prism's texels without another instance channel. Four RGBAF texels
## per prism, `PER_ROW` prisms per row (width = PER_ROW x TEXELS):
##   texel 0: type (CityBuildingsConfigData.TYPES index, 255 = none), age, storeys, retail_ground (0 / 1)
##   texel 1: wealth, look land use (CityZoneMap byte, PG4s: cbd / commercial in corp territory), lit_seed's low 24 bits (exact in a float), flags (1 corp, 2 campus, 4 top part, 8 has a podium below)
##   texel 2: d_hq (m), p_tower, retail_front, night_k
##   texel 3: party fractions per world direction (+x, -x, +z, -z): the share of the wall a neighbour hides (no windows there)
## A prism with no S5 building (`bid` < 0) reads the record of its own `fld` (BASE3, `CityInfillField`); an HQ stand-in, or the stack off, is all zero with type 255.

const PER_ROW := 1024
const TEXELS := 4
const FLAG_CORP := 1
const FLAG_CAMPUS := 2
const FLAG_TOP := 4
const FLAG_PODIUM := 8


## The field image of `m` (empty-sized 1x1 when the model has no fields).
static func of(m: CityModel) -> Image:
	var rows := maxi(1, ceili(float(m.prisms.size()) / float(PER_ROW)))
	var img := Image.create(PER_ROW * TEXELS, rows, false, Image.FORMAT_RGBAF)
	var f := m.fields
	if f == null:
		return img
	var bl := f.buildings
	for n in m.prisms.size():
		var pr: Dictionary = m.prisms[n]
		var bid: int = pr["bid"]
		var x := (n % PER_ROW) * TEXELS
		var y := n / PER_ROW
		if bid < 0:
			var fld: Dictionary = pr.get("fld", {})
			if fld.is_empty():
				img.set_pixel(x, y, Color(255.0, 0.0, 0.0, 0.0))
				continue
			# BASE3: a building the stack did not make (infill, Site, entrance, Solace) carries its own field record.
			var xf := 0
			if fld["corp"] != &"":
				xf |= FLAG_CORP
			if int(pr["part"]) == int(pr["parts_n"]) - 1:
				xf |= FLAG_TOP
			if int(pr["part"]) > 0:
				xf |= FLAG_PODIUM
			img.set_pixel(x, y, Color(float(fld["type"]), fld["age"], float(fld["storeys"]), 1.0 if fld["retail_ground"] else 0.0))
			img.set_pixel(x + 1, y, Color(fld["wealth"], float(fld["land_use"]), float(int(fld["lit_seed"]) & 0xFFFFFF), float(xf)))
			img.set_pixel(x + 2, y, Color(fld["d_hq"], fld["p_tower"], fld["retail_front"], fld["night_k"]))
			continue
		var flags := 0
		if f.corp[bid] != &"":
			flags |= FLAG_CORP
		if bl.parcels.campus[bid] == 1 and f.corp[bid] != &"":
			flags |= FLAG_CAMPUS
		if int(pr["part"]) == int(pr["parts_n"]) - 1:
			flags |= FLAG_TOP
		if int(pr["part"]) > 0:
			flags |= FLAG_PODIUM
		img.set_pixel(x, y, Color(float(bl.type[bid]), bl.age[bid], float(bl.storeys[bid]), float(bl.retail_ground[bid])))
		img.set_pixel(x + 1, y, Color(f.wealth[bid], float(f.look_land_use[bid]), float(bl.lit_seed[bid] & 0xFFFFFF), float(flags)))
		img.set_pixel(x + 2, y, Color(f.d_hq[bid], f.p_tower[bid], f.retail_front[bid], f.night_k[bid]))
		var pf := PackedFloat32Array([m.prism_party_fraction(n, 0), m.prism_party_fraction(n, 1), m.prism_party_fraction(n, 2), m.prism_party_fraction(n, 3)])
		img.set_pixel(x + 3, y, Color(pf[0], pf[1], pf[2], pf[3]))
	return img


## The decoded record of prism `n` from `img` (the CPU side of the texture, for tests and tools).
static func unpack(img: Image, n: int) -> Dictionary:
	var x := (n % PER_ROW) * TEXELS
	var y := n / PER_ROW
	var a := img.get_pixel(x, y)
	var b := img.get_pixel(x + 1, y)
	var c := img.get_pixel(x + 2, y)
	var d := img.get_pixel(x + 3, y)
	return {"type": int(a.r + 0.5), "age": a.g, "storeys": int(a.b + 0.5), "retail_ground": a.a > 0.5, "wealth": b.r, "land_use": int(b.g + 0.5),
		"lit_seed": int(b.b + 0.5), "flags": int(b.a + 0.5), "d_hq": c.r, "p_tower": c.g, "retail_front": c.b, "night_k": c.a,
		"party": PackedFloat32Array([d.r, d.g, d.b, d.a])}
