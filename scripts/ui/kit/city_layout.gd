class_name CityLayout
extends RefCounted
## Where the campaign's Grid sits in the city (view-only): Sites are laid out like the
## Grid data inside the corporation's territory, the boss end towards its HQ. Shared by
## the Grid, raid and netrun map overlays so a Site is the same building everywhere.

const RIGHT := Vector2(1, -1)
const DOWN := Vector2(1, 1)
## The home Site's name on the maps (never its id).
const HOME_LABEL := "HOME SERVER"
## What a Site's status means (map tooltips).
const STATUS_TIPS := {GridState.SiteStatus.CORPORATE: "Corporate: run it to clear it.",
	GridState.SiteStatus.CLEARED: "Cleared: claim it to build a node of your network.",
	GridState.SiteStatus.CLAIMED: "Claimed: part of your network; it defends in raids.",
	GridState.SiteStatus.TAKEN: "TAKEN by a raid: run it again to take it back."}
## H23 #6: what each Site kind is and does (map and mini-map tooltips), led by its kind
## word (CityMapOverlay.kind_word) and the icon's shape, so a newcomer learns the icons
## without the legend.
## H24 K5: the Heat reduction Site is a drop with a flame and a down arrow (the snowflake
## is ICE's icon on the top bar).
const KIND_TIPS := {CityMapOverlay.KIND_TIER: "Site (hexagon, its tier inside): a corporate server on the Grid; clear it, then claim it for your network.", # TR
	CityMapOverlay.KIND_EXPLOIT: "Exploit Site (diamond): clearing it gives an Exploit for the Central Server breach.", # TR
	CityMapOverlay.KIND_HEAT: "Heat reduction Site (drop, flame and down arrow): clearing it lowers Heat.", # TR
	CityMapOverlay.KIND_CENTRAL_SERVER: "Central Server (star): the corporation's core.", # TR
	CityMapOverlay.KIND_HOME: "HOME SERVER: your network's heart; if its integrity reaches 0 the campaign is lost."} # TR


## A Site's hover text on the city maps (H21 #14): name and tier (with its difficulty,
## H22: the tier pips' meaning in words), then (H23 #6) its kind and what it does, then
## its status.
static func site_tip(site_label: String, tier: int, status: int, kind: String) -> String:
	var home := kind == CityMapOverlay.KIND_HOME
	var parts := PackedStringArray()
	parts.append("%s." % site_label if home else "%s (%s: %s)." % [site_label, CityMapOverlay.tier_text(tier),
		CityMapOverlay.tr_word("difficulty %d of %d") % [tier, CityMapOverlay.TIER_PIPS_MAX]])
	parts.append(CityMapOverlay.tr_word(String(KIND_TIPS.get(kind, KIND_TIPS[CityMapOverlay.KIND_TIER]))))
	if not home:
		parts.append(CityMapOverlay.tr_word(String(STATUS_TIPS.get(status, ""))))
	return " ".join(parts)


## H24 K7: the home Site's map name, translated ("CORE").
static func home_label() -> String:
	return CityMapOverlay.tr_word(HOME_LABEL)


## Grid point (lots) for every Site id of `corp`'s City Grid.
## ART-5 5e: the layout is spread by CityConfig.site_spread (x2: the Grid frames at ortho
## ~440 as round 39) and aimed into the corporation's own territory (site_aim_deg turns
## the layout round its HQ, site_mirror flips it across its run axis), the boss end staying
## next to the HQ. Presentation only: the Grid's rules never read it.
## NA-12: the heading and mirror come from the running campaign's city plan (CityPlan.current:
## the A2 plan's heading for its seed, CityA2Builder).
static func site_points(corp: CorporationData) -> Dictionary:
	return site_points_in(corp, CityPlan.current())


## NA-12: the Site layout of `corp` on the city of `plan` (its HQ, heading and mirror).
static func site_points_in(corp: CorporationData, plan: CityPlan) -> Dictionary:
	return site_points_aimed(corp, float(plan.site_aim.get(corp.id, 0.0)), bool(plan.site_mirror.get(corp.id, false)),
		spread_of(corp.id), plan)


## Lots per unit of the layout's run (the Grid's left-right) and cross (up-down) axes at
## spread 1, the gap the boss end keeps from the HQ's centre, and the cross axis' offset.
const RUN_HALF := 7.5
const CROSS_HALF := 5.0
const BOSS_GAP := 3.5
const CROSS_OFFSET := 2.5


## ART-5 5e: the layout spread of corporation `id` (CityConfig.site_spread).
static func spread_of(_id: StringName) -> float:
	return maxf(CityView3D.CONFIG.site_spread, 0.1)


## ART-5 5e: the Site layout of `corp` turned `aim_deg` round its HQ (0: the boss end to the
## right of the Grid, as 5a laid it), mirrored across the run axis when `mirror`, spread by
## `spread`; the boss end (the Grid data's right edge) stays BOSS_GAP from the HQ's centre.
## `plan`: the city (null = the running campaign's, CityPlan.current).
static func site_points_aimed(corp: CorporationData, aim_deg: float, mirror: bool, spread: float, plan: CityPlan = null) -> Dictionary:
	var out := {}
	var min_p := Vector2(1e9, 1e9)
	var max_p := Vector2(-1e9, -1e9)
	for sd in corp.city_grid.sites:
		if sd != null:
			min_p = min_p.min(sd.map_position)
			max_p = max_p.max(sd.map_position)
	var span := (max_p - min_p).max(Vector2(1, 1))
	var a := RIGHT.rotated(deg_to_rad(aim_deg))
	var b := DOWN.rotated(deg_to_rad(aim_deg)) * (-1.0 if mirror else 1.0)
	var hq := plan.hq_of(corp.id) if plan != null else NeonCity.hq_of(corp.id)
	var centre := hq + Vector2(NeonCity.HQ_LOTS * 0.5, NeonCity.HQ_LOTS * 0.5)
	var origin := centre - a * (BOSS_GAP + RUN_HALF * spread) + b * CROSS_OFFSET
	var ids: Array[StringName] = []
	var pts := PackedVector2Array()
	for sd in corp.city_grid.sites:
		if sd == null:
			continue
		var uv := (sd.map_position - min_p) / span * 2.0 - Vector2.ONE
		ids.append(sd.id)
		pts.append(origin + a * uv.x * RUN_HALF * spread + b * uv.y * CROSS_HALF * spread)
	# The A2 plan's Solace Sites keep off the plinth circle (CitySolaceDistrict.shift_sites), as its lots were made.
	if plan != null and plan.a2 != null:
		pts = CitySolaceDistrict.shift_sites(pts, centre, CityA2Builder.plinth_lots(CityPlan.plan_config(), corp.id, CityView3D.CONFIG.lot_bu))
	for i in ids.size():
		out[ids[i]] = pts[i]
	return out


## NA-12 r2: the Site layout of `corp` in unit form (each Site's `uv` in [-1, 1]^2, as site_points_aimed spreads it),
## in its Grid's Site order, for the A2 Site heading check (CityA2Builder.site_points_at).
static func site_uvs(corp: CorporationData) -> PackedVector2Array:
	var min_p := Vector2(1e9, 1e9)
	var max_p := Vector2(-1e9, -1e9)
	for sd in corp.city_grid.sites:
		if sd != null:
			min_p = min_p.min(sd.map_position)
			max_p = max_p.max(sd.map_position)
	var span := (max_p - min_p).max(Vector2(1, 1))
	var out := PackedVector2Array()
	for sd in corp.city_grid.sites:
		if sd != null:
			out.append((sd.map_position - min_p) / span * 2.0 - Vector2.ONE)
	return out


## ART-5 5e (the spread sweep): of layout `points` of `corp`, how many Sites stand in its own
## territory (`city.territory_at` of the Site's lot), which territories the others fall in,
## how many sit on an HQ plaza or off the city, and how many share a lot with another Site.
static func spread_report(city: NeonCity, corp: CorporationData, points: Dictionary) -> Dictionary:
	var cfg: CityConfig = CityView3D.CONFIG
	var r := {"sites": 0, "in": 0, "off": {}, "hq": 0, "out": 0, "dup": 0}
	var lots := {}
	var ids: Array = points.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		var p: Vector2 = points[id]
		var l := Vector2i(floori(p.x), floori(p.y))
		r["sites"] = int(r["sites"]) + 1
		var t := city.territory_at(l.x, l.y)
		if t == corp.id:
			r["in"] = int(r["in"]) + 1
		else:
			var off: Dictionary = r["off"]
			off[t] = int(off.get(t, 0)) + 1
		for tr in city.plan().territories:
			if tr["id"] != &"" and Rect2(tr["at"], Vector2(NeonCity.HQ_LOTS, NeonCity.HQ_LOTS)).has_point(Vector2(l) + Vector2(0.5, 0.5)):
				r["hq"] = int(r["hq"]) + 1
		if not Rect2(cfg.city_rect).has_point(Vector2(l)):
			r["out"] = int(r["out"]) + 1
		if lots.has(l):
			r["dup"] = int(r["dup"]) + 1
		lots[l] = true
	return r


## The active run's path on the Grid (screen px at the reference scale).
const RUN_PATH_WIDTH := 6.0
