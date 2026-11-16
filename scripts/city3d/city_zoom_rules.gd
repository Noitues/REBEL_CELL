class_name CityZoomRules
extends RefCounted
## ART zoom rules (art/netrun-zoom round 1, docs ZOOM_RULES.md sections 1 and 5): pure maths, view only. The five zoom bands by screen scale (px per BU, ppb), their
## hysteresis, the street-level camera (long lens, eye at 4 m, lens shift), the dolly from the city view to it, the pixel-constant ink, the fog curve and the
## minimum-pixel size rule. Nothing here reads or writes game state; every number is a CityConfig zr_* value.

enum Band { CITY, DISTRICT, NEAR, STREET, CLOSE }
const BAND_COUNT := 5


## The four band edges (ppb) of `cfg`.
static func edges(cfg: CityConfig) -> PackedFloat32Array:
	var e := cfg.zr_band_edges
	return PackedFloat32Array([e.x, e.y, e.z, e.w])


## The band of focus screen scale `ppb`, no hysteresis (the stateless reading; tests and the shader tables).
static func band_of(cfg: CityConfig, ppb: float) -> int:
	var b := 0
	for e in edges(cfg):
		if ppb >= e:
			b += 1
	return b


## The band after `ppb` given the band `prev`: it rises at the edge and falls only below `edge * (1 - zr_hyst_out)`, so a camera hovering on an edge does not flicker.
## The dwell (zr_dwell_s) is the caller's: see `CityZoomRules.dwell_ok`.
static func band_next(cfg: CityConfig, prev: int, ppb: float) -> int:
	var e := edges(cfg)
	var b := prev
	while b < BAND_COUNT - 1 and ppb >= e[b]:
		b += 1
	while b > 0 and ppb < e[b - 1] * (1.0 - cfg.zr_hyst_out):
		b -= 1
	return b


## True when a band change is allowed `since_s` seconds after the last one.
static func dwell_ok(cfg: CityConfig, since_s: float) -> bool:
	return since_s >= cfg.zr_dwell_s


## The cross-fade zone (ppb in, ppb out) around band edge `i` (0..3): +-zr_fade_zone of the edge.
static func zone(cfg: CityConfig, i: int) -> Vector2:
	var e: float = edges(cfg)[clampi(i, 0, 3)]
	return Vector2(e * (1.0 - cfg.zr_fade_zone), e * (1.0 + cfg.zr_fade_zone))


## 0 below edge `i`'s zone, 1 above it, smooth between (the share of the band above that edge that is shown).
static func above(cfg: CityConfig, i: int, ppb: float) -> float:
	var z := zone(cfg, i)
	return smoothstep(z.x, z.y, ppb)


## The weight of band `b` at `ppb`: above its lower edge's fade and below its upper edge's (the five weights sum to 1).
static func weight(cfg: CityConfig, b: int, ppb: float) -> float:
	var lo := 1.0 if b == 0 else above(cfg, b - 1, ppb)
	var hi := 0.0 if b >= BAND_COUNT - 1 else above(cfg, b, ppb)
	return lo - hi


## A fade by an explicit (in, out) ppb pair: smoothstep(x, y, ppb).
static func fade(range_ppb: Vector2, ppb: float) -> float:
	return smoothstep(range_ppb.x, range_ppb.y, ppb)


## Screen scale at depth `d_bu` for a vertical field of view `fov_v_deg` at a viewport `view_h` px tall (px per BU at the 1080 reference when view_h = 1080).
static func ppb_at(fov_v_deg: float, d_bu: float, view_h: float = 1080.0) -> float:
	return view_h * 0.5 / (d_bu * tan(deg_to_rad(fov_v_deg) * 0.5))


## The distance (BU) at which a vertical fov gives `ppb`.
static func dist_for(fov_v_deg: float, ppb: float, view_h: float = 1080.0) -> float:
	return view_h * 0.5 / (ppb * tan(deg_to_rad(fov_v_deg) * 0.5))


## CityIsoCamera.fov_deg is the HORIZONTAL fov (KEEP_WIDTH); these convert from and to the vertical one at 16:9 (`aspect`).
static func fov_h_of(fov_v_deg: float, aspect: float = 16.0 / 9.0) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(fov_v_deg) * 0.5) * aspect))


static func fov_v_of(fov_h_deg: float, aspect: float = 16.0 / 9.0) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(fov_h_deg) * 0.5) / aspect))


## The final street camera: eye `eye_bu` over the ground, looking horizontally along `look` (unit world X/Z) at the far frontage base point `frontage` (world, ground height),
## the distance chosen so the frontage has `zr_ppb_target` px per BU, the lens shifted so the horizon sits at `zr_horizon` of the frame height.
static func street_cam(cfg: CityConfig, frontage: Vector3, look: Vector2, viewport: Vector2 = Vector2(1920, 1080)) -> CityIsoCamera:
	var c := CityIsoCamera.new()
	var d := dist_for(cfg.zr_fov, cfg.zr_ppb_target, viewport.y)
	var l := look.normalized()
	c.viewport = viewport
	c.yaw_deg = rad_to_deg(atan2(-l.y, l.x))
	c.pitch_deg = 0.0
	c.fov_deg = fov_h_of(cfg.zr_fov, viewport.x / viewport.y)
	c.shift_y = cfg.zr_horizon - 0.5
	c.near_bu = cfg.zr_near
	c.ortho = 2.0 * d * tan(deg_to_rad(c.fov_deg) * 0.5)
	var eye := Vector3(frontage.x - l.x * d, frontage.y + cfg.zr_eye_bu, frontage.z - l.y * d)
	c.target = eye + c.forward() * d
	return c


## One step of the dolly zoom: the camera at `w` (0..1) from the district ortho camera `a` (ortho, iso pitch) to the street camera `b`. The focus ppb moves in log space, the
## fov rises from zr_dolly_fov0 to the street's while the distance shrinks to hold the focus ppb (ppb = view_h / 2 / (d tan(fov/2))), the pitch, yaw and lens shift ease with it.
static func dolly_cam(cfg: CityConfig, a: CityIsoCamera, b: CityIsoCamera, w: float) -> CityIsoCamera:
	var k := clampf(w, 0.0, 1.0)
	var e := k * k * k * (k * (k * 6.0 - 15.0) + 10.0)  # smootherstep
	var ppb_a := a.viewport.x / a.ortho
	var ppb_b := b.viewport.x / b.ortho
	var c := a.copy()
	var ppb := exp(lerpf(log(ppb_a), log(ppb_b), e))
	c.ortho = a.viewport.x / ppb
	var fa := fov_h_of(cfg.zr_dolly_fov0, a.viewport.x / a.viewport.y)
	c.fov_deg = exp(lerpf(log(fa), log(b.fov_deg), e))
	c.pitch_deg = lerpf(a.pitch_deg, b.pitch_deg, e)
	c.yaw_deg = a.yaw_deg + wrapf(b.yaw_deg - a.yaw_deg, -180.0, 180.0) * e
	c.shift_y = b.shift_y * smoothstep(0.55, 1.0, k)
	c.near_bu = b.near_bu
	c.target = a.target.lerp(b.target, e)
	return c


## The ink width in px (at 1080p) a perspective view at focus `ppb` draws: band tables of zr_ink_px (city/district, near, street, close), blended across the edges.
static func ink_px(cfg: CityConfig, ppb: float) -> float:
	var t := cfg.zr_ink_px
	var v := t.x
	v = lerpf(v, t.y, above(cfg, 1, ppb))
	v = lerpf(v, t.z, above(cfg, 2, ppb))
	v = lerpf(v, t.w, above(cfg, 3, ppb))
	return v


## The post ink_width uniform of a perspective view: the r6 ink width scaled by ink_px / the city ink px (zr_ink_px.x), so a pixel stays a pixel at any depth.
static func ink_width(cfg: CityConfig, ppb: float) -> float:
	return cfg.r6_ink_width * ink_px(cfg, ppb) / maxf(cfg.zr_ink_px.x, 0.01)


## Minimum-pixel rule: the size (BU) of a thin thing of real size `real_bu` that must cover at least `min_px` px at screen scale `ppb`.
static func min_px_size(real_bu: float, min_px: float, ppb: float) -> float:
	return maxf(real_bu, min_px / maxf(ppb, 0.001))


## The distance fog share at `d_bu` BU from the eye: 1 - exp(-(d / D)^p), clamped.
static func fog_at(cfg: CityConfig, d_bu: float) -> float:
	return minf(1.0 - exp(-pow(maxf(d_bu, 0.0) / cfg.zr_fog_d_bu, cfg.zr_fog_pow)), cfg.zr_fog_max)


## The sky's visibility: ppb fade times the pitch fade (pitch in degrees below the horizon).
static func sky_k(cfg: CityConfig, ppb: float, pitch_deg: float) -> float:
	return smoothstep(cfg.zr_fade_sky.x, cfg.zr_fade_sky.y, ppb) * (1.0 - smoothstep(cfg.zr_sky_pitch.x, cfg.zr_sky_pitch.y, pitch_deg))


## True when the zoom rules apply to `cam`: a perspective camera in the Near-street band or closer (the City and District reading is the r43 pixels).
static func active_for(cfg: CityConfig, cam: CityIsoCamera) -> bool:
	return cfg.zoom_rules_on and cam.perspective() and CityZoomLayers.focus_ppb(cam) >= cfg.zr_band_edges.y * (1.0 - cfg.zr_fade_zone)


## Round 2 tower fade (the CPU mirror of city_building.gdshader): the share (0..1) a fragment `zl_bu` over its building's base, on a building `bld_h_bu` tall, seen from `view_d_bu`, blends toward the sky
## value. The upper shaft above zr_tfade_h_bu fades with height; a whole tall building fades with distance; a body under the gate height (35 m) at any distance is untouched. `gate` is the rules'
## facade fade (0..1).
static func tower_fade(cfg: CityConfig, zl_bu: float, bld_h_bu: float, view_d_bu: float, gate: float = 1.0) -> float:
	var by_h := smoothstep(cfg.zr_tfade_h_bu.x, cfg.zr_tfade_h_bu.y, zl_bu)
	var by_d := smoothstep(cfg.zr_tfade_dist_bu.x, cfg.zr_tfade_dist_bu.y, view_d_bu) * smoothstep(cfg.zr_tfade_h_bu.x, cfg.zr_tfade_h_bu.y, bld_h_bu)
	return cfg.zr_tfade_k * clampf(maxf(by_h, by_d), 0.0, 1.0) * gate


## The lit-window emission multiplier at tower fade share `tf` (crown accents within zr_tfade_crown_bu of the roof keep their light).
static func tower_lit(cfg: CityConfig, tf: float, below_roof_bu: float) -> float:
	if below_roof_bu < cfg.zr_tfade_crown_bu:
		return 1.0
	return lerpf(1.0, cfg.zr_tfade_lit, tf)
