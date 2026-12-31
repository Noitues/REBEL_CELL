class_name BCityConfigData
extends Resource
## Campaign B on the real city (slice RC1, designer rulings 2026-11-16, docs/design/campaign_b/REAL_CITY.md): the
## numbers that lay the campaign's street grid, its raids and its netrun rooms on the seeded 3D city's lots and
## streets (`BCityMap`). Port-only (not imported from the prototype). Read-only at runtime; the shipped values live in
## `content/config/b_city_config.tres`. Lengths are city lots.

const CONFIG_PATH := "res://content/config/b_city_config.tres"
const CUT_LAST_STRETCH := &"last_stretch"
const CUT_WHOLE_ROUTE := &"whole_route"

@export_group("Mode and corporation")
## City mode on: the game plays the city-built raid layouts and netrun rooms (false = the prototype's own layouts
## everywhere, golden mode).
@export var city_mode: bool = true
## The corporation of every city-mode campaign ("Always solace."): a name of the campaign rules' `corps`.
@export var corp: String = "Solace"
## The corporation's territory id on the city plan (its HQ rect).
@export var corp_territory: StringName = &"solace"
## Our HQ's territory id on the city plan.
@export var home_territory: StringName = &"rebel_cell"

@export_group("Stations (the campaign street grid on the city)")
## Lots between two avenues (campaign rows) across the HQ-to-HQ axis.
@export var station_row_lots: float = 12.0
## A station's building is looked for at most this far (Chebyshev lots) from its aim point.
@export var station_search_lots: int = 24

@export_group("Raids")
## How a road raid is cut (the designer's open question, 2026-11-16): `last_stretch` (default): `raid_cell_lots_min`
## cells, only the last stretch of the route before our HQ, the waves entering at the board edge on a real street, the
## whole route drawn on the city map; `whole_route`: the window holds the whole route, cells grow to fit it.
@export var road_cut: StringName = CUT_LAST_STRETCH
## Lots per raid cell side (whole_route: at least; the cells grow until the window holds the whole route).
@export var raid_cell_lots_min: int = 1
## Lots per raid cell side of a site raid (a window round the site's own building).
@export var site_raid_cell_lots: int = 1
## Two lane entries at least this many cells apart (Chebyshev).
@export var raid_entry_gap: int = 4
## Coarser cells tried (one lot more each) when the validator refuses a cut, before lanes are dropped.
@export var raid_cut_retries: int = 3
## RS1b (designer A-187 / A-188, 2026-11-17: "raid stops are far too far apart"): the route's stop boards lie on a
## compact local graph of real street lots (the first stop at its real door, the rest along the real walk toward our
## HQ, `raid_stop_spacing_lots` apart) instead of at each site's far-away door. false = the stops' real doors (the
## geometry before RS1b, bit for bit).
@export var raid_compact: bool = true
## RS1b: the most street lots (walk steps) between two consecutive stop boards on the compact graph (a stop keeps its
## real step along the walk when that is nearer). A board is 9 x 1 lots wide (RC1), so 9 lots leaves the boards side by side
## and a route of target + 2 sites + home spans at most 48 lots, one plan frame at the B5 block scale.
@export var raid_stop_spacing_lots: int = 16

@export_group("Netrun rooms")
## Lots of street per netrun layer (A-127: one layer every 2 lots).
@export var room_pitch_lots: float = 2.0
## A room's building is looked for at most this far (Chebyshev lots) from its point on the street.
@export var room_search_lots: int = 6
## A room with no free building in that reach looks again at 2x, 3x, ... up to this many times the reach (a sparse
## park block, the Solace lawn). RC2: with underground rooms on, an open lot is always in the first reach on seeds 1-8
## (1, 2 and 5 steps lay the same rooms), so the shipped value dropped back from 5 to 1.
@export var room_search_steps: int = 3
## RC1b (art A-142): a room stands only in a building the city view draws as one (BCitySource.drawn_building): a
## footprint of at least this many lots and a roof at least this high (BU). Lower or smaller cells draw as garden pods,
## lawn or nothing.
@export var room_min_lots: int = 1
@export var room_min_bu: float = 6.0

@export_group("Underground rooms and the street frame (RC2)")
## RC2 (designer 2026-11-16, "Don't think just above ground, but below as well"): a room with no drawn building in reach
## stands in an underground room under the nearest open lot in that reach (park, plaza, lawn, bare ground, or a cell
## too low or small to draw as a building), before the search widens. false = buildings only (RC1b).
@export var underground_rooms: bool = true
## An underground room's footprint (lots per side; the lots must all be open and free, else it shrinks to 1).
@export var underground_lots: int = 2
## An underground room's depth below grade (BU) before the frame rule clamps it.
@export var underground_depth_bu: float = 9.0
## The frame rule never clamps an underground room shallower than this (BU).
@export var underground_min_bu: float = 3.6
## Layers in one street frame (BStreetStage.WINDOW_LAYERS, A-127): the window the span bound is checked on.
@export var frame_layers: float = 3.5
## The most combined span (BU) one street frame may hold: its tallest above-grade room plus its deepest underground
## room. Over it, a lower building in reach replaces the tallest room, else the underground rooms are clamped.
@export var frame_span_max_bu: float = 40.0
## RC2b (art A-145: the in-street pose must frame a whole step): the farthest apart (BU, HORIZONTAL, measured along the
## netrun street between the rooms' street anchors; lots x the city's lot_bu) a node's room and the rooms of all its
## options may stand. Not frame_span_max_bu (that one bounds height, above + below grade). 0 = off.
@export var step_span_max_bu: float = 242.0

@export_group("The straight street run (RC3)")
## RC3 (designer 2026-11-16: "Netruns should be a single straight street. We should be looking at the buildings on that
## street."): every netrun stands on ONE straight run of main-network street lots near the site's door, its rooms on the
## run's frontage buildings (at a storey) or underground (basements, subway / utility rooms under the street, plazas under
## open lots); BCityMap.street_run. false = the RC2b placement along the real walk.
@export var straight_run: bool = true
## A run is a candidate when one of its street lots lies at most this far (Chebyshev lots) from the site's door.
@export var run_door_reach_lots: int = 6
## No candidate in that reach seats the layers: the reach grows to 2x, 3x, ... up to this many times.
@export var run_reach_steps: int = 3
## true: a run whose frontage holds the site's own building wins before the frontage count (the netrun then ends in the
## site's building); false (the brief's order): the most frontage buildings first, the site's building only breaks ties.
@export var run_own_first: bool = false
## About this share of a netrun's rooms stands underground (designer 2026-11-16: "About 40 % underground is fine"):
## per layer, the nodes past the running share go below grade (the site's own building never). Rooms with no frontage
## building free in the step reach go below too, so 0.35 lays 40.8 % underground on seeds 1-8 + 11 (0.4: 44.5 %).
@export var run_underground_share: float = 0.35
## BU per storey of a frontage building (its floors = roof / this, at least 1).
@export var storey_bu: float = 1.8
## The highest storey a room is placed at (storeys spread 0 .. min(floors - 1, this) over the layers).
@export var storey_max: int = 7
## Tier 1 underground rooms (subway / utility rooms right under the street) reach this far below grade (BU); tier 2
## (basements and plazas) reach `underground_depth_bu`, which the frame rule may clamp.
@export var under_street_depth_bu: float = 3.6
## Lots of the near side (between the camera and the street, opposite the frontage) street_run lists for art to flatten.
@export var near_side_lots: int = 2
## SY6b (prototype v47 raid routes, city mode): a claimed site is a stop of a raid's route when its door lies at most this
## far (Chebyshev lots) from the real street walk between the target site's door and our HQ's door.
@export var route_pass_lots: int = 4

@export_group("The run ends at the site (RC4)")
## RC4 (designer 2026-11-16: "End at or adjacent to the site. Can we achieve 100%?"): the netrun's LAST room (the last
## layer's one node, the site node) is the site's own building (the Solace HQ for the HQ netrun), or a frontage building
## adjacent to it; a hard constraint on the run pick (inside it RC3's preferences hold). false = RC3's pick.
@export var run_end_at_site: bool = true
## "Adjacent" by a shared lot edge: a frontage building whose cell lies at most this many lots (Manhattan, between the
## nearest lots of the two cells; 1 = sharing a lot edge) from the site's own cell.
@export var run_end_adjacent_lots: int = 1
## "Adjacent" across the street: the last room's frontage building faces the site's own building directly across the
## run's street (the first non-street lot opposite the room's run lot, at most `run_end_across_lots` lots away, is the
## site's). The site then stands on the near (camera) side; it counts only after every run with the site (or an
## edge neighbor) on the frontage failed. false = edge neighbors only.
@export var run_end_across: bool = true
## The Solace HQ stands in its own grounds (no street lot touches its rect on any seed of the sample: its door is 4-13
## lots out): the HQ netrun ends at the HQ when its last room's frontage lot lies within this many lots (Chebyshev) of
## the HQ's rect; that room is the HQ itself (the landmark art draws).
@export var run_end_hq_lots: int = 10
## How far (lots, from the run lot, the far curb's lot included) "directly across the street" looks.
@export var run_end_across_lots: int = 3
## The run may continue past the walk's end by up to this many straight street lots (the site is the end of the walk,
## not of the street); 0 = the run is exactly the walk.
@export var run_end_extend_lots: int = 0
## NS1 look rule (art A-184 / A-186: the netrun E side camera reads a run left to right only when its frontage side is -1;
## the camera never swaps sides and the view never mirrors): the frontage side the pick prefers, 0 = off (the RC4 pick bit
## for bit), -1 / +1 = prefer that side. It only breaks ties the frontage quality leaves (building count, open lots, the end
## class) and then ranks runs of that side first among equal quality: never a poorer frontage or a worse end for the side.
## No rule reads the run (kinds, pays, Heat, rewards come from the web), so it is a look rule (test_b_street_run_side.gd).
@export var run_prefer_side: int = 0
## RC4 lever, on since RC4b (designer 2026-11-16: "make that change, and do the extra floors to reach the last few."): a
## site only takes a building that stands beside a straight street long enough for a netrun of `site_run_layers` layers
## to end at it (BCityMap.fronts_run); moves the stations, so the raid cuts change. false = RC1's nearest building.
@export var site_on_straight_run: bool = true
## The layers that test assumes (the street depth lever, streetDepth).
@export var site_run_layers: int = 8
## RC4 (designer 2026-11-16: "I dont know why we have a rule to avoid putting rooms in tall buildings. Its ok to do it,
## just keep the room nodes to that tall buildings bottom floors." and "just let it go off screen and we only keep its
## netrun room nodes in frame"): a frontage building taller than frame_span_max_bu - the shallowest underground tier
## (RC3 left it without rooms) takes rooms, on storeys 0 .. min(floors - 1, tall_room_max_storey) only; the frame rule
## counts it up to its highest room's storey, not its roof. false = RC3 (no room on it).
@export var tall_rooms: bool = true
## The highest storey (0 = street level) a room on a tall building stands at.
@export var tall_room_max_storey: int = 2
## RC4b (designer 2026-11-16, "do the extra floors to reach the last few"): stacked floors. A room that finds no frontage
## building storey and no underground slot inside its layer's step reach (it would widen) may take a second room on a
## frontage building of its layer, up to this many storeys above the layer's storey (then below it), within the
## building's floors and its storey cap (storey_max; tall_room_max_storey on a tall building). 0 = RC4 (one room per
## building and storey).
@export var run_stack_storeys: int = 1
## RC4b stacked floors below grade: after the storeys (run_stack_storeys), a room may take the lower level under a
## run street lot whose road-level room (subway / utility, tier 0) is taken: the lower drop (tier 1, underground_depth_bu,
## clamped by the frame rule). It is what seats the runs whose frontage has no building (RC4b table). false = above only.
@export var run_stack_under: bool = true
## RC4b candidate, measured (REAL_CITY.md RC4b): the run pick checks the seat on the real web (BStreetRun.pick's `web`)
## instead of the fullest web the generator can lay. Needs the web wherever a run is picked (run_of(id, layers, web)).
@export var run_seat_real_web: bool = false
## PZ2D (designer 2026-11-28, 1A: "a band of storeys near the street plus one underground level"): on the final stretch
## (BStreetRun.place_final) a column's rooms above grade take storeys 0 .. final_band_storeys - 1 of its building only (the
## end room too), and at most `final_under_rooms` rooms go under it (the shallowest seat first). Rows that fit neither
## take the column's further underground slots (counted in "deep"), never a storey over the band.
@export var final_band_storeys: int = 3
@export var final_under_rooms: int = 1
## PZ2E (designer 2026-11-28, "netrun spacing (shorter stretch, no shared columns)"): on the final stretch each run lot has
## `final_lot_slots` sub-columns along its frontage, `final_slot_step_lots` (lots) apart, centred on the lot; a layer takes
## one sub-column, so several layers share a lot (BStreetRun.place_final). 4 x 0.25 on the 60.6 m lot: 15 m apart, a 9 m
## room keeps 3 m inside the lot's edges.
@export var final_lot_slots: int = 4
@export var final_slot_step_lots: float = 0.25


## The shipped config.
static func shipped() -> BCityConfigData:
	return load(CONFIG_PATH) as BCityConfigData


## Every rule this config breaks, in words (empty when sound).
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if corp == "":
		out.append("City config: corp is empty.")
	if corp_territory == &"" or home_territory == &"" or corp_territory == home_territory:
		out.append("City config: corp_territory and home_territory must be two different ids.")
	if station_row_lots <= 0.0:
		out.append("City config: station_row_lots must be above 0.")
	if station_search_lots < 1 or room_search_lots < 1 or room_search_steps < 1:
		out.append("City config: the search radii must be at least 1 lot.")
	if road_cut != CUT_LAST_STRETCH and road_cut != CUT_WHOLE_ROUTE:
		out.append("City config: road_cut must be last_stretch or whole_route.")
	if route_pass_lots < 0:
		out.append("City config: route_pass_lots must be at least 0.")
	if raid_stop_spacing_lots < 1:
		out.append("City config: raid_stop_spacing_lots must be at least 1.")
	if raid_cell_lots_min < 1 or site_raid_cell_lots < 1:
		out.append("City config: raid cells must be at least 1 lot.")
	if raid_entry_gap < 1 or raid_cut_retries < 0:
		out.append("City config: raid_entry_gap must be at least 1 and raid_cut_retries at least 0.")
	if room_pitch_lots <= 0.0:
		out.append("City config: room_pitch_lots must be above 0.")
	if room_min_lots < 1 or room_min_bu < 0.0:
		out.append("City config: room_min_lots must be at least 1 and room_min_bu at least 0.")
	if underground_lots < 1 or underground_min_bu <= 0.0 or underground_depth_bu < underground_min_bu:
		out.append("City config: underground_lots must be at least 1 and 0 < underground_min_bu <= underground_depth_bu.")
	if frame_layers <= 0.0 or frame_span_max_bu <= underground_min_bu:
		out.append("City config: frame_layers must be above 0 and frame_span_max_bu above underground_min_bu.")
	if step_span_max_bu < 0.0:
		out.append("City config: step_span_max_bu must not be negative (0 = off).")
	if run_door_reach_lots < 0 or run_reach_steps < 1 or near_side_lots < 0:
		out.append("City config: run_door_reach_lots and near_side_lots must not be negative, run_reach_steps at least 1.")
	if run_underground_share < 0.0 or run_underground_share > 1.0:
		out.append("City config: run_underground_share must be within 0..1.")
	if storey_bu <= 0.0 or storey_max < 0:
		out.append("City config: storey_bu must be above 0 and storey_max at least 0.")
	if tall_room_max_storey < 0 or site_run_layers < 1 or run_end_hq_lots < 0:
		out.append("City config: tall_room_max_storey and run_end_hq_lots must be at least 0, site_run_layers at least 1.")
	if run_prefer_side < -1 or run_prefer_side > 1:
		out.append("City config: run_prefer_side must be -1, 0 or 1.")
	if run_stack_storeys < 0:
		out.append("City config: run_stack_storeys must not be negative (0 = off).")
	if run_end_adjacent_lots < 1 or run_end_across_lots < 1 or run_end_extend_lots < 0:
		out.append("City config: run_end_adjacent_lots and run_end_across_lots must be at least 1, run_end_extend_lots at least 0.")
	if final_band_storeys < 1 or final_under_rooms < 0:
		out.append("City config: final_band_storeys must be at least 1 and final_under_rooms at least 0.")
	if final_lot_slots < 1 or final_slot_step_lots < 0.0 or final_slot_step_lots * float(final_lot_slots - 1) >= 1.0:
		out.append("City config: final_lot_slots at least 1, final_slot_step_lots at least 0, the sub-columns inside one lot.")
	if under_street_depth_bu <= 0.0 or under_street_depth_bu > underground_depth_bu:
		out.append("City config: 0 < under_street_depth_bu <= underground_depth_bu.")
	return out
