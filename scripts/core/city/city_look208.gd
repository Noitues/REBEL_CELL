class_name CityLook208
extends RefCounted
## A-208 city look (art, the designer-approved keyframe): the CPU mirror of the facade and window rules that
## `shaders/city/city_look208.gdshaderinc` draws from a building's fields. Pure: every number comes from `CityLookConfigData`
## (`content/config/city/city_look.tres`); the draws `u` are the caller's (the shader hashes them from lit_seed).


## grime = clamp((1 - wealth) * (grime_age - age), 0, 1): stains, facet roughness and patch panels scale with it.
static func grime(look: CityLookConfigData, wealth: float, age: float) -> float:
	return clampf((1.0 - wealth) * (look.grime_age - age), 0.0, 1.0)


## The facade family of a building of `type_id` at `wealth` for draw `u` (0..1): one of its type's families, glass drops to concrete
## below `glass_min_wealth`.
static func family(look: CityLookConfigData, type_id: StringName, wealth: float, u: float) -> StringName:
	var fl: Array = look.family_by_type.get(type_id, [&"concrete"])
	var fam := StringName(fl[mini(int(u * fl.size()), fl.size() - 1)])
	if fam == &"glass" and wealth < look.glass_min_wealth:
		fam = &"concrete"
	return fam


## The swatch of family `fam` for draw `u` (0..1).
static func swatch(look: CityLookConfigData, fam: StringName, u: float) -> Color:
	var sw: Array[Color] = look.swatches_of(fam)
	return sw[mini(int(u * sw.size()), sw.size() - 1)]


## The roof colour over facade `facade`: clean at or above `corp_wealth`, else tar lerped toward the facade.
static func roof(look: CityLookConfigData, wealth: float, facade: Color) -> Color:
	if wealth >= look.corp_wealth:
		return look.roof_clean
	return look.roof_tar.lerp(facade, look.roof_tar_k)


## The facet tone jitter amplitude at grime `g`.
static func facet_jitter(look: CityLookConfigData, g: float) -> float:
	return lerpf(look.facet_jitter.x, look.facet_jitter.y, g)


## The lit window share of a building of `type_id` and `age`.
static func lit_share(look: CityLookConfigData, type_id: StringName, age: float) -> float:
	var k: Vector2 = look.age_k[StringName(look.win_group[type_id])]
	return minf(float(look.lit_base[type_id]) * lerpf(k.x, k.y, age), look.lit_max)


## The window family mix (family -> weight, summing to 1) of a building of `type_id` and `age`.
static func window_mix(look: CityLookConfigData, type_id: StringName, age: float) -> Dictionary:
	var a: Dictionary = look.win_mix_old.get(type_id, {})
	var b: Dictionary = look.win_mix_new.get(type_id, {})
	var out := {}
	for fam: Variant in look.win_families:
		var w := lerpf(float(a.get(fam, 0.0)), float(b.get(fam, 0.0)), age)
		if w > 0.0:
			out[StringName(fam)] = w
	return out


## The whole look of one building for draws `u_fam`, `u_sw` (0..1): {family, facade, roof, grime, jitter, lit}.
static func of(look: CityLookConfigData, type_id: StringName, wealth: float, age: float, u_fam: float, u_sw: float) -> Dictionary:
	var fam := family(look, type_id, wealth, u_fam)
	var c := swatch(look, fam, u_sw)
	var g := grime(look, wealth, age)
	return {"family": fam, "facade": c, "roof": roof(look, wealth, c), "grime": g, "jitter": facet_jitter(look, g),
		"lit": lit_share(look, type_id, age)}
