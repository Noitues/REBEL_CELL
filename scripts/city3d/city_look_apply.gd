class_name CityLookApply
extends RefCounted
## A-208 city look (art): packs `CityLookConfigData` into the `lk_*` uniforms of `shaders/city/city_look208.gdshaderinc` (the building
## shader's facade material, grime, ramp and window families). `pack` is pure (tested); `apply` sets the uniforms on a material.

const MAX_SWATCHES := 32
const MIX_STRIDE := 8
## Lab switch (tools/city_look/city_look_capture only, never the game): pack as if `look_on` were false, for the "defaults = before" diff.
static var lab_off := false


## The uniforms (name -> value) for `look` at `m_per_bu` metres per world unit (CityConfig.fr_m_per_bu). With the look off (or
## `lab_off`) only `lk_on` 0 is set: every other uniform keeps the shader's declared default, the identity (the city as before A-208).
static func pack(look: CityLookConfigData, m_per_bu: float) -> Dictionary:
	var u := {}
	if not look.look_on or lab_off:
		u[&"lk_on"] = 0.0
		return u
	u[&"lk_on"] = 1.0
	var sw: Array[Vector3] = []
	var fam: Array[Vector2] = []
	for f: StringName in CityLookConfigData.FAMILIES:
		var s: Array[Color] = look.swatches_of(f)
		fam.append(Vector2(sw.size(), s.size()))
		for c: Color in s:
			sw.append(_v3(c))
	while sw.size() < MAX_SWATCHES:
		sw.append(Vector3.ZERO)
	u[&"lk_sw"] = sw.slice(0, MAX_SWATCHES)
	u[&"lk_fam"] = fam
	var tf: Array[Vector4] = []
	var lit: Array[Vector4] = []
	var mix_old := PackedFloat32Array()
	var mix_new := PackedFloat32Array()
	var wf: Array = look.win_families.keys()
	for t: StringName in CityBuildingsConfigData.TYPES:
		var fl: Array = look.family_by_type.get(t, [&"concrete"])
		var ids: Array[float] = []
		for k in 3:
			ids.append(float(CityLookConfigData.FAMILIES.find(StringName(fl[mini(k, fl.size() - 1)]))))
		tf.append(Vector4(fl.size(), ids[0], ids[1], ids[2]))
		var ak: Vector2 = look.age_k.get(StringName(look.win_group.get(t, &"")), Vector2.ONE)
		lit.append(Vector4(float(look.lit_base.get(t, 0.0)), ak.x, ak.y, 0.0))
		for i in MIX_STRIDE:
			var key: Variant = wf[i] if i < wf.size() else &""
			mix_old.append(float(look.win_mix_old.get(t, {}).get(key, 0.0)))
			mix_new.append(float(look.win_mix_new.get(t, {}).get(key, 0.0)))
	u[&"lk_type_fam"] = tf
	u[&"lk_lit"] = lit
	u[&"lk_mix_old"] = mix_old
	u[&"lk_mix_new"] = mix_new
	var wc: Array[Vector3] = []
	for k: Variant in wf:
		wc.append(_v3(look.win_families[k]))
	while wc.size() < MIX_STRIDE:
		wc.append(Vector3.ZERO)
	u[&"lk_win_col"] = wc
	u[&"lk_win_n"] = wf.size()
	u[&"lk_glass_min"] = look.glass_min_wealth
	u[&"lk_tint"] = Vector2(look.corp_tint, look.terr_tint)
	u[&"lk_roof_tar"] = _v3(look.roof_tar)
	u[&"lk_roof_tar_k"] = look.roof_tar_k
	u[&"lk_roof_clean"] = _v3(look.roof_clean)
	u[&"lk_corp_wealth"] = look.corp_wealth
	u[&"lk_bu_per_m"] = 1.0 / m_per_bu
	u[&"lk_facet_m"] = look.facet_cell_m
	u[&"lk_facet_jit"] = look.facet_jitter
	u[&"lk_grime_age"] = look.grime_age
	u[&"lk_splash"] = Vector2(look.splash_m, look.splash_dark)
	u[&"lk_streak"] = Vector4(look.streak_per_10m, look.streak_w, look.streak_min_w_m, look.streak_dark)
	u[&"lk_streak_len"] = look.streak_len
	u[&"lk_crown"] = Vector2(look.crown_share, look.crown_dark)
	u[&"lk_patch_share"] = look.patch_share
	var plu := PackedFloat32Array()
	for lu: StringName in CityZonesConfigData.LAND_USES:
		plu.append(1.0 if look.patch_land.has(lu) else 0.0)
	u[&"lk_patch_lu"] = plu
	u[&"lk_ramp_shadow"] = _v3(look.ramp_shadow)
	u[&"lk_ramp_mid"] = _v3(look.ramp_mid)
	u[&"lk_ramp_lit"] = _v3(look.ramp_lit)
	u[&"lk_glow"] = look.albedo_glow
	u[&"lk_lit_max"] = look.lit_max
	u[&"lk_reroll"] = Vector2(look.floor_reroll, look.window_reroll)
	u[&"lk_crest"] = look.crest_red_share
	u[&"lk_curtain"] = look.curtain_k
	u[&"lk_win_emit"] = look.win_emit
	var grid: Array[Vector4] = []
	var dark := PackedFloat32Array()
	for t: StringName in CityBuildingsConfigData.TYPES:
		var g := StringName(look.win_group.get(t, &""))
		grid.append(look.win_grid_m.get(g, Vector4.ONE))
		dark.append(1.0 if look.win_dark_groups.has(g) else 0.0)
	u[&"lk_win_grid"] = grid
	u[&"lk_win_dark"] = dark
	u[&"lk_unlit_glass"] = _v3(look.unlit_glass)
	u[&"lk_win_first_m"] = look.win_first_m
	u[&"lk_grime_gain"] = look.grime_gain
	u[&"lk_body_keep"] = look.body_keep
	u[&"lk_win_k"] = look.win_emit_k
	return u


## fill2: the night toon ramp of landmark `corp` (CityLookConfigData.landmark_ramp_corps): [shadow, mid, lit], or [] to keep its own.
static func landmark_ramp(look: CityLookConfigData, corp: StringName) -> Array[Color]:
	if look == null or not look.look_on or lab_off or not look.landmark_ramp_corps.has(corp):
		return []
	return [look.ramp_shadow, look.ramp_mid, look.ramp_lit]


## Sets the look's uniforms on building material `m` (a shader that includes city_look208.gdshaderinc).
static func apply(m: ShaderMaterial, look: CityLookConfigData, m_per_bu: float) -> void:
	var u := pack(look, m_per_bu)
	for k: StringName in u:
		m.set_shader_parameter(k, u[k])


static func _v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)
