class_name StreetRouteConfigData
extends Resource
## NA-23: every tuning number of the street netrun view (room interiors, the grease-pencil links, vinyl stickers, option
## chips, the TARGET mark and edge arrow, the hover power cut, the camera tween). The shipped values live in
## `content/config/street_route.tres`. Camera timings and the occlusion ease stay in `NetrunArtConfigData` (`rig.t_step`,
## `t_zoom`, `t_hover_in`, `t_hover_out`, `occlusion.ease_s`). Read-only at runtime; PIPELINE_SPEC 9.2-9.5b.

## Where the shipped config lives.
const CONFIG_PATH := "res://content/config/street_route.tres"

static var _shipped: StreetRouteConfigData = null

## Room interiors: kind colours (rgb), the shell gains, the frame, the prop colour, the elite colour.
@export var rooms: Dictionary = {}
## Link states (9.2): per state colour, width px at 1080, dash [on, off] px (empty = solid), alpha, glow; the hand wobble,
## the clear pad round a sticker, the reveal seconds.
@export var links: Dictionary = {}
## Stickers (9.3): radius px at 1080, anchor on the room (share of its left edge / height), number chip size, minimum
## sticker size at 720p.
@export var stickers: Dictionary = {}
## The red TARGET mark and its edge arrow (9.5b): visible-share switch, hysteresis, cross-fade, margins.
@export var target: Dictionary = {}
## The hover power cut (9.4): grade levels, mask grow / blur, ease seconds.
@export var hover: Dictionary = {}
## The frame: usable-area margins (HUD, legend strip, ROUTE window), the legend strip.
@export var frame: Dictionary = {}
## The street fog and its fog-only lights (calibrated on the netrun camera for the 12.1 value band; NA-24 owns the dressing):
## the fog density multiplier at OVERVIEW and at DECISION (eased by `zoom_detail`), `front_sym`, the lights.
@export var atmosphere: Dictionary = {}
## The street's look on the city (NA-23c): `building` = `city_building` uniform overrides the rig sets on the netrun street only
## (wash, floor-band trims), `lane` = the lane lines (`gain`, `sat` of `route_lane`), `haze` = [OVERVIEW, DECISION] depth-haze
## density (`haze_k`; the near DECISION frame keeps its facades), `exposure` = [OVERVIEW, DECISION] tonemap exposure (the 12.1 value
## band solved on both framings; `atmosphere.exposure` is the fallback of a pose-less rig),
## `frame` = [OVERVIEW, DECISION] brightness factor of the room frame bars.
@export var look: Dictionary = {}

## The ways into a room and out of it (`RoomPassage`): per passage its `motion` (the `ui_motion.tres` entry whose duration is the
## whole length) and its keyframes in seconds, each a span [from, to] or a moment. `common` holds what they share: the camera's
## lead (the room is centred by this share of the way), the power cut left during the push, the light a room keeps behind its page,
## and from where to where on the way out (share of nearness) what we left in the room goes.
## `stays` (`in_page`, an event in the World): the camera does not go in, the page lies over the street; it only moves along until the room's middle is at `room_at` (shares of the picture), beside the page.
## `slide`: the page over the street slides in from below it, and on the way out off again. `ours` (`out`): when the room we leave turns ours, once the camera is out of its window.
@export var passages: Dictionary = {}
## The route on the World's street (`WorldRouteView`): `on` (the run's page stands on it, not on the old city), `city`, `districts`, `map` (the browser's city, its places, whose ground is whose),
## `decision_up` (metres above the ground the choice looks at), `overview_least`, `decision_least` (least
## metres of street across the picture), `branch_boost` (the hovered branch), `here_at` (px of 1280x720 from the run's place in GRID VIEW to its YOUR RUN), `back_at` (the lower right corner of BACK TO THE STREET), `energy_most` (the most a hall shines, whatever its page asks), `overview_pitch`, `overview_up` (degrees the overview looks down, how high above the street it looks at), (the halls' own numbers are `passages.common.hall`, there `lamp_gain_of` = a stronger lamp for a kind whose things stand dark before it; `at_rest[kind]` = what makes a room nobody fights in a place of its own, places in shares of the picture at rest: `margin`, one `light` at `light_at` (its third number BU from the wall), `light_gain`, `light_reach` BU, `light_rest` beyond it, `opening` through the back wall: `at`, `thick`, `deep`, `panes`, `gain` and what lies behind: `alley` (`sign`: px under the top, size on its plate), `picture` or a lit `store`; `word` written there; `ours_at` = where our sticker goes on the wall (shares of it, from its foot); `things` [left, top, right, foot, from, to BU off the wall, StreetRoomKit.Surface, colour]), `room_air` (metres kept round the rooms shown), `hover_lean` (share of the way the camera leans to a room),
## `window_at` (share of the way in at which the camera is before the window),
## `shutter_in` (BU the shutters hang behind a window), `shutter_each` (seconds between one shutter and the next when they first come down), `shutter_s` (seconds one takes to roll up), `slit` (how far the ones ajar are up, least and most),
## `bloom` (THE BLOOM there: `reach` metres its vines grow from a window along and up, `full` metres behind its front until a house is overgrown, `creep_s` seconds
## the front creeps when it has moved, `glow` its light in each band of `BloomRules.Band`),
## `sky` (`RunSky`, the air behind the street: `power` from the street and in the overview, `reach` metres of a lane either way, `cars` in each, `car` metres long and thick, `car_light`, `tail` and
## `head` their colours, `lanes` [metres behind, up, metres a second], `signs` [metres along, behind, up, wide, high, picture, colour]).
@export var world: Dictionary = {}

## Keys each Dictionary field must hold.
const REQUIRED: Dictionary = {
	"rooms": ["colors", "elite", "wall_gain", "floor_gain", "ceil_gain", "side_gain", "prop", "frame", "frame_bu", "frame_gain",
		"glass_pad_bu", "energy_idle", "energy_lit",
		"energy_walked", "walked_light", "walked_k", "doors", "cell_sticker", "door_gap", "store_light", "store_gain", "store_depth", "crest", "crest_k"],
	"links": ["walked", "option", "ahead", "past", "wobble_px", "clear_pad_px", "ref_h"],
	"stickers": ["radius_px", "anchor", "chip_px", "min_px_720", "ref_h"],
	"target": ["switch_share", "hysteresis", "fade_s", "margin_px", "circle_pad_px"],
	"hover": ["cut_level", "cut_desat", "branch_boost", "type_glow", "grow_px", "blur_px", "mask_scale"],
	"frame": ["top_px", "bottom_px", "left_px", "left_min_px", "fit_step", "fit_max", "right_px", "ref_h"],
	"atmosphere": ["air", "density", "exposure", "front_sym", "glow_count", "glow_energy", "glow_range", "glow_height", "glow_side", "haze_mul"],
	"look": ["building", "lane", "haze", "exposure", "frame", "ground", "hide_a2_features", "post", "wash_zoom", "post_zoom"],
	"world": ["on", "city", "districts", "map", "branch_boost", "here_at", "back_at", "energy_most", "overview_least", "overview_pitch", "overview_up", "decision_least", "decision_up", "room_air", "hover_lean", "window_at", "shutter_in", "shutter_s", "shutter_each", "slit", "bloom", "sky", "helix"],
	"passages": ["common", "in_fight", "in_elite", "in_rack", "in_shop", "in_still", "in_page", "out"],
}


## Problems of this config: a missing key, a bad range. Empty when sound.
func validate() -> PackedStringArray:
	var errs := PackedStringArray()
	for field: String in REQUIRED:
		var d: Dictionary = get(field)
		for key: String in REQUIRED[field]:
			if not d.has(key):
				errs.append("%s.%s missing" % [field, key])
	if errs.is_empty():
		if float(hover["cut_level"]) < 0.0 or float(hover["cut_level"]) > 1.0:
			errs.append("hover.cut_level must be within 0..1")
		if float(frame["fit_step"]) <= 1.0 or float(frame["fit_max"]) < 1.0:
			errs.append("frame.fit_step must be over 1 and frame.fit_max at least 1")
		if float(target["switch_share"]) <= 0.0 or float(target["switch_share"]) >= 1.0:
			errs.append("target.switch_share must be within 0..1")
		for kind: String in ["router", "terminal", "mainframe", "server_rack", "rest", "workshop", "cache"]:
			if not (rooms["colors"] as Dictionary).has(kind):
				errs.append("rooms.colors.%s missing" % kind)
		for id: String in passages:
			if id != "common":
				errs.append_array(_passage_problems(id, passages[id]))
	return errs


## Problems of one passage: no motion entry, no `page` keyframe, or a span that ends before it starts.
static func _passage_problems(id: String, plan: Dictionary) -> PackedStringArray:
	var errs := PackedStringArray()
	for key: String in ["motion", "page", "camera"]:
		if not plan.has(key):
			errs.append("passages.%s.%s missing" % [id, key])
	for key: String in plan:
		var span := plan[key] as Array if plan[key] is Array else []
		if not span.is_empty() and (span.size() != 2 or float(span[0]) < 0.0 or float(span[1]) <= float(span[0])):
			errs.append("passages.%s.%s must be [start, end] with start before end" % [id, key])
	return errs


## The shipped config (loaded once, then cached).
static func shipped() -> StreetRouteConfigData:
	if _shipped == null:
		_shipped = load(CONFIG_PATH) as StreetRouteConfigData
	return _shipped
