extends Control
## Motion lab (dev tool, not exported; ANIMATION_HANDOFF 3): loops any animation id from
## content/config/ui_motion.tres on real UI pieces (a ZineCard, a
## StickerButton, SEND IT, a ZinePanel, a number) with sliders for duration,
## delay and amplitude, ease/trans pickers, enabled, and a 0.25x-2x speed control. "Copy
## values" prints the entry's .tres lines (and puts them on the clipboard) to paste back.
## The lab tunes a duplicate of the table (Motion.use_config); the file never changes.
##
## Run:      godot --path . res://tools/design_lab/motion_lab.tscn
## Capture:  godot --path . res://tools/design_lab/motion_lab.tscn -- --demo-anim=card_hover
##   --demo-anim=<id> selects <id> and plays it once, DEMO_START_FRAME frames in, then
##   holds; --demo-speed=<x> sets the speed. See ANIMATION_HANDOFF 6 for Movie Maker.
##   --demo-check=<frames> (ANIM-R5) prints, that many frames after the demo starts, which
##   scripts read the id ("motion_lab: <id> read by [...]"; the lab alone means no real piece).
##
## ANIM-R5: every demo shows its id's real motion. A motion the game plays with a Motion
## helper on a piece (a pop, a fade, a slide) plays with that helper on a lab piece; every
## other motion plays on the real piece that reads it: a
## fresh kit piece ("screen": the drop layer, the Heat poster, a toast, the top bar), Fx
## (the flash, the jack and its CONNECTING bar and RAID INCOMING stamp), the HQ scene on a
## demo campaign in the lab's own save slot ("hq": its city map's selection, a defence
## dropping, a raid, the influence spreading) or the netrun scene ("netrun": a route move).
## test_motion_lab_demos.gd plays every demo with Motion.recording on and checks it.

## The frame (from the first processed frame, 0-based) a --demo-anim capture starts on.
const DEMO_START_FRAME := 6
## Seconds between loop replays after a motion ends.
const LOOP_GAP := 0.6
## Stand-in length for motions that have no duration of their own (Fx freeze, loops).
const LOOP_HOLD := 1.2
## Travel for demos whose amplitude isn't a distance (flights to an icon), px.
const DEMO_TRAVEL := 160.0
## The number a roll counts up to.
const ROLL_TO := 1250
## Text typed by the per-character demos.
const TYPE_TEXT := "> PIRATE RADIO: the grid is listening"
## Control column width and the stage's left edge (px).
const PANEL_W := 380.0
## Slider ranges: duration and delay seconds; amplitude runs to 3x the entry (at least 2).
const DURATION_MAX := 3.0
const DELAY_MAX := 2.0
const AMP_MIN_RANGE := 2.0
const AMP_RANGE_MULT := 3.0
const SLIDER_STEP := 0.005

const EASES := ["IN", "OUT", "IN_OUT", "OUT_IN"]
const TRANSES := ["LINEAR", "SINE", "QUINT", "QUART", "QUAD", "EXPO", "ELASTIC", "CUBIC", "CIRC", "BOUNCE", "BACK", "SPRING"]

## How each id is shown (kind) and on what (target). Unlisted ids pop the sticker.
const DEMOS := {
	&"screen_flash": ["fx_flash", "stage"],
	&"saved_stamp": ["screen", "saved"], &"toast": ["screen", "toast"],
	&"jack_in": ["jack_in", "stage"], &"jack_out": ["jack_out", "stage"], &"jack_fade_reduced": ["jack_reduced", "stage"],
	&"heat_pulse": ["heat", "stage"], &"heat_letters_shake": ["shake", "number"], &"poster_stamp": ["screen", "poster"],
	&"hq_crt_hum": ["screen", "hum"], &"radio_type": ["screen", "radio"], &"jack_ring_breathe": ["screen", "jack"], &"polaroid_tilt": ["screen", "dossier"],
	&"site_outline_draw": ["hq", "select"], &"map_camera_ease": ["hq", "select"], &"route_crawl": ["netrun", "route"], &"asset_drop": ["hq", "drop"],
	&"raid_move": ["hq", "raid"], &"turret_trace": ["hq", "raid"], &"raid_flip": ["hq", "raid"],
	&"route_pulse": ["netrun", "route"], &"node_pop": ["netrun", "route"], &"visited_dim": ["netrun", "route"],
	&"panel_in": ["screen", "glass"], &"panel_crt_roll": ["screen", "glass"], &"panel_drop": ["screen", "paper"],
	&"menu_cursor_blink": ["screen", "menu"], &"menu_type": ["screen", "menu"], &"menu_highlight": ["screen", "menu"],
	&"mainframe_sign_warmup": ["screen", "mainframe"], &"mainframe_trace": ["screen", "mainframe"], &"buy_fly": ["screen", "buy"], &"note_flap": ["screen", "flap"],
	&"loot_fan": ["screen", "loot"], &"loot_pick": ["screen", "pick"], &"count_up": ["screen", "hud"],
	&"dispatch_type": ["screen", "subtitle"], &"subtitle_bar_in": ["screen", "subtitle"],
	&"drip_grow": ["screen", "drip"], &"drip_halo": ["screen", "halo"],
	&"beacon_blink": ["screen", "city"], &"city_traffic": ["screen", "city"], &"hq_sign_flicker": ["screen", "city"],
	&"sticky_bump": ["screen", "hud"], &"number_roll": ["screen", "hud"],
	&"ice_lock_ring": ["hq", "raid_ice"], &"decoy_fire": ["hq", "raid"], &"raid_hit_effect": ["hq", "raid"],
	&"node_damage_number": ["hq", "raid"], &"forecast_stamp_resolve": ["pop", "panel"],
	&"drag_pickup": ["pop", "sticker"], &"drag_follow": ["screen", "drop_carry"], &"drop_settle": ["screen", "drop_land"],
	&"drop_reject": ["screen", "drop_refuse"], &"loadout_swap": ["screen", "drop_land"], &"crew_assign": ["pop", "card"],
	&"influence_crossfade": ["hq", "influence"], &"influence_spread": ["hq", "influence"],
	&"page_flip": ["kit", "page_flip"],
	&"press_dip": ["screen", "rows"], &"menu_page_in": ["screen", "rows"], &"raid_continue_in": ["hq", "raid"], &"raid_report_in": ["slide_x", "panel"],
	# ANIM-5 (map, raid, jack and Heat):
	&"jack_scanlines": ["jack_in", "stage"], &"raid_step_gap": ["hq", "raid"], &"raid_step_beat": ["hq", "raid"], &"raid_phase_gap": ["hq", "raid"], &"raid_approach": ["hq", "raid"], &"raid_settle": ["hq", "raid"], &"home_lag": ["hq", "raid"],
	&"minimap_pulse": ["hq", "grid"], &"select_ring_ease": ["hq", "select"], &"legend_fold": ["hq", "legend"],
	# ANIM-4 (HQ drag and drop; in context: hq_scene --demo-anim=drag_*):
	&"drop_stamp": ["screen", "drop_land"], &"market_fly": ["screen", "market"],
	# ANIM-6 (screens): "screen" builds a fresh piece on the stage (a menu, the Mainframe sign, a
	# loot row, the top bar, a dossier...) and plays the real motion on it.
	&"saved_stamp_in": ["screen", "saved"], &"pad_prompts_in": ["fade_in", "sticker"], &"focus_tip_in": ["fade_in", "panel"],
	&"event_outcome_pop": ["pop", "sticker"], &"event_choice_stamp": ["screen", "stamp"], &"sold_stamp": ["screen", "buy"],
	&"caption_crossfade": ["screen", "caption"], &"city_sign_pick": ["screen", "city"],
	# ANIM-4b (drag and drop in the run; in context: netrun_scene --demo-shop / --demo-loot
	# --demo-anim=drag_*):
	&"drop_buy": ["screen", "drop_buy"], &"shred_feed": ["screen", "drop_shred"],
	# ANIM-R1 (the first fix batch; in context: hq_scene / netrun_scene --demo-anim=<id>):
	&"jack_arrive": ["jack_in", "stage"], &"jack_arrival_wait": ["jack_in", "stage"],
	&"select_ring_pulse": ["hq", "select"], &"loot_reject": ["screen", "reject"], &"home_number_fly": ["hq", "raid_ice"], &"influence_mark": ["hq", "influence"], &"territory_stamp_hold": ["hq", "influence"], &"territory_stamp_wipe": ["hq", "influence"], &"heat_number_pop": ["screen", "poster"], &"heat_banner": ["screen", "poster"],
	&"toast_note_hold": ["screen", "toast_note"], &"stamp_fade_in": ["screen", "stamp"],
	# ANIM-R2 (city, maps and transitions; in context: hq_scene / netrun_scene --demo-anim=<id>):
	&"city_bake_fade": ["hq", "influence"], &"jack_connect": ["jack_in", "stage"], &"raid_outcome_stagger": ["hq", "raid"], &"raid_result_banner": ["hq", "raid"], &"asset_drop_stamp": ["hq", "drop"], &"influence_tint": ["hq", "influence"], &"route_target_pulse": ["netrun", "route"],
	&"price_refusal": ["screen", "refusal"],
	# ANIM-R3 (city, raid, jack, heat and route; in context: hq_scene --demo-raid --demo-anim=asset_drop):
	&"asset_drop_wait": ["hq", "drop_wait"], &"asset_drop_grow": ["hq", "drop"], &"forecast_change": ["hq", "drop"], &"jack_dissolve": ["jack_in", "stage"],
	# ANIM-R4 (city, raid, Heat, route and HQ):
	&"forecast_change_fade": ["hq", "drop"], &"raid_incoming_hold": ["jack_in", "stage"], &"forecast_road_pulse": ["hq", "drop"],
	&"mainframe_sign_strike": ["screen", "mainframe"],
	&"mainframe_sign_flicker": ["screen", "mainframe"],
	&"event_type": ["screen", "radio"],
	# ANIM-R5 (netrun screens; in context: netrun_scene --demo-shop --demo-buy): the top bar
	# CARDS tag a flight lands on (HudStats.land_pulse).
	&"flight_land_pulse": ["screen", "land_pulse"],
	# ANIM-R6 rules: the flight's and the stamp's shares, on the real flight and stamp.
	&"flight_lift_share": ["screen", "pick"], &"flight_fade_share": ["screen", "buy"],
	&"choice_stamp_down_share": ["screen", "stamp"], &"choice_stamp_hold_share": ["screen", "stamp"],
	# ANIM-R6 city: the raid volley's stagger (a raid with two guns) and the Heat pulse's rise.
	&"raid_shot_stagger": ["hq", "raid"], &"heat_pulse_rise": ["heat", "stage"], &"raid_threat_withdraw": ["hq", "raid"],
	# ANIM-R6 combat: the tutorial's Next (TutorialOverlay plays it with Motion.loop_pulse).
	&"tutorial_next_pulse": ["pulse", "sticker"],

	# ART-1 1B material kit: each entry on a fresh real piece (KitDemo: a VinylSticker, a
	# CrtTerminalPanel, a GreasePencilMark, a DecryptedHoloPanel, a LightSpill, BinaryBits).
	&"crt_type_on": ["kit", "crt_type_on"], &"crt_caret_blink": ["kit", "crt_caret_blink"], &"crt_hex_scroll": ["kit", "crt_hex_scroll"],
	&"gate_keycard_stagger": ["kit", "gate_keycard_stagger"], &"gate_socket_ring": ["kit", "gate_socket_ring"], &"gate_breach_ready": ["kit", "gate_breach_ready"],
	&"sticker_slap": ["kit", "sticker_slap"], &"sticker_peel": ["kit", "sticker_peel"], &"sticker_dissolve": ["kit", "sticker_dissolve"],
	&"sticker_gloss_sweep": ["kit", "sticker_gloss_sweep"], &"sticker_sweep_period": ["kit", "sticker_sweep_period"], &"sticker_peel_back": ["kit", "sticker_peel_back"], &"sticker_corner_flutter": ["kit", "sticker_corner_flutter"],
	&"sticker_hover": ["kit", "sticker_hover"], &"sticker_press": ["kit", "sticker_press"],
	&"pencil_write_on": ["kit", "pencil_write_on"], &"pencil_wipe": ["kit", "pencil_wipe"], &"pencil_glint": ["kit", "pencil_glint"],
	&"holo_bands": ["kit", "holo_bands"], &"light_spill_breathe": ["kit", "light_spill_breathe"], &"bits_flight": ["kit", "bits_flight"],
	# ART-0 F (ported from art-pass W2 / W8a): kit behaviour on the real pieces (a native
	# button's pad focus, a refused sticker, a confirm opened and closed as a modal).
	&"focus_scale": ["screen", "kit_focus"], &"button_refused": ["screen", "kit_refused"],
	&"modal_in": ["screen", "modal_open"], &"modal_out": ["screen", "modal_close"],
	# ART-10 4C (round 33 ui_chrome): the title's SIMULATE
	# glitch and REBEL_CELL neon sign loops, the ON AIR ticker.
	&"title_glitch_burst": ["screen", "title_glitch"], &"title_sign_flicker": ["screen", "title_sign"],
	&"on_air_ticker": ["screen", "ticker"],
	# ART-7 3B: the jack-in transition along a link (Fx.jack_in_link).
	&"jack_terminal_type": ["jack_link", "stage"], &"jack_link_rain": ["jack_link", "stage"], &"jack_crt_collapse": ["jack_link", "stage"],
	&"jack_hold_crt": ["jack_link", "stage"],
	# NA-25: the street entry's beats on one strip (EntryTimelineDemo).
	&"entry_terminal": ["screen", "entry"], &"entry_rain": ["screen", "entry"], &"entry_collapse": ["screen", "entry"], &"entry_dive": ["entry", "in"], &"entry_reveal": ["entry", "in"], &"entry_reveal_lead": ["entry", "in"], &"entry_reveal_write": ["entry", "in"], &"entry_reveal_dissolve": ["entry", "in"], &"entry_mark": ["entry", "in"], &"entry_mark_hold": ["entry", "in"], &"entry_mark_slap": ["entry", "in"], &"entry_mark_stagger": ["entry", "in"], &"entry_mark_rings": ["entry", "in"], &"entry_mark_numbers": ["entry", "in"], &"entry_mark_target": ["entry", "in"], &"entry_ui_in": ["entry", "in"], &"entry_zoom": ["entry", "in"], &"entry_zoom_settle": ["entry", "in"], &"entry_toggle": ["entry", "toggle"], &"entry_select_hold": ["entry", "out"],
	# ART-9 4A: the MAINFRAME's sign takeover and rain on its facade, the stock wheel's spin, the
	# loot sheet's peel and the event's CAM feed, on the real pieces.
	&"mainframe_takeover": ["screen", "takeover"], &"mainframe_rain": ["screen", "rain"],
	&"shop_wheel_spin": ["screen", "stock_wheel"], &"loot_peel": ["screen", "peel"], &"event_cam_noise": ["screen", "cam"],
	# ART-6 3A (raid presentation): on the HQ's real raid pages.
	&"raid_mark_write": ["hq", "raid"], &"raid_mark_hold": ["hq", "raid"], &"raid_mark_wipe": ["hq", "raid"],
	&"raid_breached_write": ["hq", "raid_breached"], &"raid_bits_burst": ["hq", "raid_breached"],
	&"raid_slow_field": ["hq", "raid"], &"raid_ice_grow": ["hq", "raid_ice"], &"raid_repair_rise": ["hq", "raid_repair"], &"raid_beacon_idle": ["hq", "raid_repair"],
	&"raid_route_write": ["hq", "raid_setup"], &"raid_route_wipe": ["hq", "raid"],
	&"raid_dock_circle": ["hq", "raid_drag"], &"raid_drag_arrow": ["hq", "raid_drag"],
	# B3 (review section c): the mid-run raid's INCOMING transition, from the route page.
	&"raid_incoming": ["netrun", "raid_interlude"],

	# ART-11 4D: the campaign lost lock (RansomLock over the stage), the audit dossier
	# (AuditDossier), each the real piece.
	&"ransom_glitch": ["screen", "ransom"], &"ransom_wipe": ["screen", "ransom"], &"ransom_padlock": ["screen", "ransom"],
	&"ransom_notice_in": ["screen", "ransom"], &"ransom_verb_stamp": ["screen", "ransom"], &"ransom_sticker_curl": ["screen", "ransom"],
	&"ransom_sticker_drop": ["screen", "ransom"], &"ransom_sticker_stagger": ["screen", "ransom"], &"ransom_countdown": ["screen", "ransom"],
	&"ransom_wipe_hold": ["screen", "ransom"], &"ransom_cut": ["screen", "ransom"],
	&"dossier_open": ["screen", "dossier_file"], &"dossier_stamp": ["screen", "dossier_file"], &"dossier_note": ["screen", "dossier_file"],
	&"dossier_note_stagger": ["screen", "dossier_file"], &"dossier_poster": ["screen", "dossier_won"],
	# ART-9 4B: the portrait feeds (idle, talking, stationed) and DISPATCH's voice trace.
	&"portrait_feed": ["screen", "feed"], &"portrait_blink": ["screen", "feed"], &"portrait_talk": ["screen", "feed"],
	&"dispatch_trace": ["screen", "feed"],
	# ART-5 5c: the city's motion layers on a small grid city (CityMotionLayers, in 3D).
	&"sky_lane_cars": ["screen", "city_motion"], &"street_cars": ["screen", "city_motion"],
	&"holo_billboard": ["screen", "city_motion"], &"aviation_blink": ["screen", "city_motion"],
	&"searchlight_sweep": ["screen", "city_motion"], &"chopper_orbit": ["screen", "city_motion"],
	&"drone_orbit": ["screen", "city_motion"], &"police_strobe": ["screen", "city_motion"],
	&"alarm_beacon": ["screen", "city_motion"], &"heat_node_light": ["screen", "city_motion"],
	&"city_light_fade": ["screen", "city_motion"],
	# ART-5 5e: the Cell's blackout reveal on 5b's district model (CityView3D.play_cell_reveal).
	&"cell_fist_reveal": ["screen", "cell_fist_reveal"],
	# ABANDON-QUIT: the abandon-run dialog with its verb held (the lime ring fills, then it confirms).
	&"dialog_hold_confirm": ["screen", "hold_confirm"],
	# MO1: the Waves fight's own motion (WavesMotion) on a real WavesFight: a card play by kind, an END TURN, a lost fight.
	&"waves_hit_flash": ["waves", "strike"], &"waves_card_fade": ["waves", "strike"], &"waves_bump_shake": ["waves", "strike"],
	&"waves_turn": ["waves", "turn"], &"waves_twist_nudge": ["waves", "twist"], &"waves_unit_slide": ["waves", "slide"],
	&"waves_fire_gap": ["waves", "end"], &"waves_land_gap": ["waves", "end"], &"waves_phase_gap": ["waves", "end"],
	&"waves_ring_step": ["waves", "end"], &"waves_slice_pulse": ["waves", "end"], &"waves_replay_dim": ["waves", "end"],
	&"waves_star_stagger": ["waves", "result"], &"waves_result_hold": ["waves", "result"],
	# MO3: the hit language (target mark, held flash, the number on its target, the kill) and the sequenced replay.
	&"waves_mark_lead": ["waves", "strike"], &"waves_hit_hold": ["waves", "strike"], &"waves_hit_number": ["waves", "strike"],
	&"waves_kill_fade": ["waves", "strike"], &"waves_shot": ["waves", "end"], &"waves_beat": ["waves", "end"],
	&"waves_replay_budget": ["waves", "end"], &"waves_wave_enter": ["waves", "end"], &"waves_hp_beat": ["waves", "result"],
	&"waves_hurt": ["waves", "result"],&"waves_turn_lead": ["waves", "turn"], &"waves_turn_ghost": ["waves", "turn"],
	&"waves_guard": ["waves", "brace"],
	&"waves_key_miss_out": ["waves", "keymiss"], &"waves_key_miss_back": ["waves", "keymiss"],
}
## MO1: the Waves demos' fights (seeds tried for a hand that holds the card), the END TURN demo's fight, and the turns a
## lost fight's demo may take.
const WAVES_SEED_CAP := 30
const WAVES_END_SEED := 5
const WAVES_TURN_CAP := 24
## ART-11 4D: the lock demo's nodes on the stage (px from its top-left; the first is home).
const RANSOM_NODES: Array[Vector2] = [Vector2(450, 300), Vector2(250, 180), Vector2(640, 170), Vector2(180, 430), Vector2(700, 420)]

## ART-5 5c city motion demo: the grid city's seed, its hardened nodes (lots), the camera
## (ortho BU: the MEDIUM car tier; the locked iso yaw and pitch; distance BU).
const CITY_MOTION_SEED := 7
const CITY_MOTION_NODES: Array[Vector2] = [Vector2(27, 27), Vector2(33, 29), Vector2(30, 34)]
const CITY_MOTION_ORTHO := 240.0
const CITY_MOTION_YAW := 135.0
const CITY_MOTION_PITCH := 40.0
const CITY_MOTION_DISTANCE := 900.0
## ART-5 5e: the reveal demo's part of the city (lots, round the Cell's district) and its
## camera (ortho BU).
const CELL_REVEAL_LOTS := Rect2i(18, 20, 34, 34)
const CELL_REVEAL_ORTHO := 260.0

## Screen demos (ANIM-6): the top bar's values before and after a change, the text a
## subtitle demo says, and how long the frames between a menu's focus moves are (s).
const HUD_BEFORE := [["HEAT", "12", "/100"], ["SCHEMATICS", "40", ""], ["CYCLES", "85", ""], ["CARDS", "10", ""]]
const HUD_AFTER := [["HEAT", "12", "/100"], ["SCHEMATICS", "40", ""], ["CYCLES", "140", ""], ["CARDS", "11", ""]]
const SUBTITLE_TEXT := "Jacking you in. The rack is two hops out: keep your Heat down."
const MENU_STEP := 0.45
## How long a screen demo holds before it loops (s).
const SCREEN_LOOP := 2.5
## ANIM-R5 context demos: the scenes, the lab's own save slot (never the player's), the
## frames a scene lays out (and its city's camera eases) before its motion plays, how long
## a context demo holds before it loops (s), and the demo campaign's seed.
const HQ_SCENE := "res://scenes/hq/hq_scene.tscn"
const NETRUN_SCENE := "res://scenes/netrun_map/netrun_scene.tscn"
const LAB_SLOT := "motion_lab"
const CONTEXT_SETTLE := 20
## Plan 1 M10: the menu-rows demo presses its first line this many seconds in, for this long.
const PRESS_DEMO_AT := 0.5
const PRESS_DEMO_HOLD := 0.15
const CONTEXT_BAKE_FRAMES := 240
const CONTEXT_LOOP := 6.0
## NA-25: the entry demo's replay gap (s) and the step its timeline is driven with (s of game time per call).
const ENTRY_LOOP := 4.0
const ENTRY_STEP := 0.25
const ENTRY_MAX_STEPS := 400
const DEMO_CAMPAIGN_SEED := 1
## The jack demos' destination line and the raid interlude's stamp (translated).
const JACK_DESTINATION := "SOLACE // THE RACK"
## ART-7 3B: the link jack demo's loop length (s) and the route Heat demo's Heat.
const JACK_LINK_LOOP := 6.0
## ANIM-R6 C14: the words the game stamps (RunManager.jack_note: "RAID INCOMING" over the
## raiding corporation), for the demo campaign's corporation.
const RAID_NOTE := "RAID INCOMING\n%s"
const RAID_CORP := &"solace"


## ANIM-R6 C14: the RAID INCOMING stamp as the game words it (translated, the corporation's
## name from its content).
static func _raid_note() -> String:
	var corp := RunManager.lookup().get_content(RAID_CORP)
	return TranslationServer.translate(RAID_NOTE) % (TextDb.t(corp, "display_name") if corp != null else "")
const HEAT_FROM := 20
const HEAT_TO := 30
const HEAT_MAX := 100
const HEAT_MARKS: Array[int] = [25, 50, 75]
const REFUSAL_TAG := "CYCLES"
const REFUSAL_TEXT := "NEED 40 CYCLES"
const TOAST_TEXT := "NOT ENOUGH RAM"

## ANIM-R5 HQ demos: the demo campaign's Schematics and the raid demo's defences (a turret
## shoots, a decoy draws fire, an ICE lock holds).
const DEMO_SCHEMATICS := 400
const DEMO_DEFENCES: Array[StringName] = [&"turret", &"decoy"]
## The ICE raid: an ICE lock holds a link and home, undefended, is hit.
const DEMO_ICE_DEFENCES: Array[StringName] = [&"ice_lock"]
## The drop demo's forecast change at CORE (a defence lowers the damage home takes).
const DEMO_FORECAST_FROM := 50
const DEMO_FORECAST_TO := 45


## ANIM-R5: the HQ or netrun scene a context demo plays in (and its host).
var _context: Control = null
var _context_host: Control = null
## NA-25: the street route the entry demos play on, built once and kept across the 16 entry demos.
var _entry_host: Control = null
var _entry_view: StreetRouteView = null
var _entry_cover: EntryCover = null
var _screen_host: Control = null
var _hud: HudStats = null

var _cfg: UiMotionData
var _id: StringName = &"card_hover"
var _loop := true
var _demo := false
var _frames := 0
var _generation := 0
## ANIM-R5 --demo-check: the frame the readers are printed on (-1: no check).
var _check_at := -1

var _pieces: Dictionary = {}  # target name -> Control
var _rest: Dictionary = {}    # target name -> {position, scale, rotation, modulate}
var _number: Label
var _typed: Label
var _stage: Control

var _ids: OptionButton
var _dur: HSlider
var _delay: HSlider
var _amp: HSlider
var _ease: OptionButton
var _trans: OptionButton
var _enabled: CheckBox
var _speed: HSlider
var _loop_box: CheckBox
var _values: Label
var _syncing := false


func _ready() -> void:
	UiTheme.apply(self)
	# Tune a duplicate: the loaded table is never modified (CLAUDE.md rule 3).
	_cfg = (load(Motion.CONFIG_PATH) as UiMotionData).duplicate(true)
	Motion.use_config(_cfg)
	var bg := ColorRect.new()
	bg.color = Palette.NIGHT_SKY
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_build_stage()
	_record_rest()
	_build_panel()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--demo-anim="):
			_id = StringName(arg.trim_prefix("--demo-anim="))
			_demo = true
			_loop = false
		elif arg.begins_with("--demo-speed="):
			Motion.set_speed(float(arg.trim_prefix("--demo-speed=")))
		elif arg.begins_with("--demo-set="):
			_apply_sets(arg.trim_prefix("--demo-set="))
		elif arg.begins_with("--demo-check="):
			_check_at = DEMO_START_FRAME + int(arg.trim_prefix("--demo-check="))
	if not Motion.has(_id):
		push_error("motion_lab: no motion id '%s'." % _id)
		_id = &"card_hover"
	_speed.value = Motion.speed
	_loop_box.set_pressed_no_signal(_loop)
	_select(_id)


## Variant capture: `--demo-set=wheel_spin.duration=0.35,wheel_spin.amplitude=2` tunes the
## lab's copy of the table (the file never changes).
func _apply_sets(spec: String) -> void:
	for part in spec.split(",", false):
		var kv := part.split("=")
		var path := kv[0].split(".")
		if kv.size() != 2 or path.size() != 2 or _cfg.find(StringName(path[0])) == null:
			push_error("motion_lab: bad --demo-set part '%s'." % part)
			continue
		var e := _cfg.find(StringName(path[0]))
		var field := StringName(path[1])
		if field in [&"ease", &"trans"]:
			e.set(field, int(kv[1]))
		elif field == &"enabled":
			e.set(field, kv[1] == "true")
		else:
			e.set(field, float(kv[1]))
		print("motion_lab: %s.%s = %s" % [path[0], path[1], kv[1]])


func _exit_tree() -> void:
	Motion.use_config(null)
	Motion.set_speed(1.0)
	_clear_context()


func _process(_delta: float) -> void:
	if _demo and _frames == DEMO_START_FRAME:
		print("motion_lab: %s starts on frame %d (speed %.2fx)" % [_id, _frames, Motion.speed])
		if _check_at >= 0:
			Motion.start_recording()
		_play()
	if _frames == _check_at:
		print("motion_lab: %s read by %s" % [_id, Motion.readers(_id)])
		Motion.stop_recording()
	_frames += 1


# --- Stage ------------------------------------------------------------------------------

func _build_stage() -> void:
	_stage = Control.new()
	_stage.position = Vector2(PANEL_W, 0)
	_stage.size = Vector2(1280 - PANEL_W, 720)
	add_child(_stage)
	var sticker := StickerButton.new("SITE T1", Palette.NOTE_YELLOW, -3.0)
	sticker.position = Vector2(40, 40)
	_add_piece("sticker", sticker)
	var panel := ZinePanel.new("DISPATCH", 1.5)
	panel.position = Vector2(40, 140)
	panel.size = Vector2(260, 150)
	_typed = Label.new()
	_typed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_typed.text = TYPE_TEXT
	panel.content.add_child(_typed)
	_add_piece("panel", panel)
	var card := ZineCard.new("OVERCLOCK", 2, "Deal 8. Nudge +1.", 0)
	card.position = Vector2(60, 400)
	card.size = card.custom_minimum_size
	_add_piece("card", card)
	_number = Label.new()
	_number.text = "HEAT 42"
	_number.add_theme_font_override("font", Palette.marker())
	_number.add_theme_font_size_override("font_size", 40)
	_number.add_theme_color_override("font_color", Palette.CELL_PINK)
	_number.position = Vector2(620, 40)
	_add_piece("number", _number)
	var send := DripButton.new("SEND IT", "[Space]", DripButton.DRIP_PINK, 44, DripButton.SEND_IT_DRIPS)
	send.position = Vector2(600, 540)
	send.size = send.custom_minimum_size
	_add_piece("send", send)
	_pieces["stage"] = _stage


func _add_piece(key: String, c: Control) -> void:
	_stage.add_child(c)
	_pieces[key] = c


func _record_rest() -> void:
	for key in _pieces:
		var c: Control = _pieces[key]
		_rest[key] = {"position": c.position, "scale": c.scale, "rotation": c.rotation, "modulate": c.modulate}


## ANIM-R5: takes a context demo's scene away and forgets its campaign (the lab's own slot;
## the player's save is never touched).
func _clear_context() -> void:
	if _context_host != null and is_instance_valid(_context_host):
		_context_host.queue_free()
	_context_host = null
	_context = null
	if RunManager.save_slot == LAB_SLOT:
		RunManager.delete_save()
		RunManager.save_slot = RunManager.DEFAULT_SLOT
		RunManager.reset()


## Takes a screen demo's piece away (the stage's own pieces show again).
func _clear_screen() -> void:
	if _screen_host != null:
		_screen_host.queue_free()
	_screen_host = null
	_hud = null


func _reset_stage() -> void:
	_clear_screen()
	if _entry_host != null and is_instance_valid(_entry_host):
		_entry_host.visible = false
	_clear_context()
	for key in _pieces:
		var c: Control = _pieces[key]
		Motion.stop(c)
		if _rest.has(key):
			var r: Dictionary = _rest[key]
			c.position = r["position"]
			c.scale = r["scale"]
			c.rotation = r["rotation"]
			c.modulate = r["modulate"]
		c.pivot_offset = c.size * 0.5
	_number.text = "HEAT 42"
	_typed.visible_ratio = 1.0


# --- Playback ---------------------------------------------------------------------------

## Plays the selected motion once on its piece; loops (after LOOP_GAP) when looping.
func _play() -> void:
	_generation += 1
	_reset_stage()
	var e := Motion.entry(_id)
	if e == null:
		return
	var demo: Array = DEMOS.get(_id, ["pop", "sticker"])
	var target: Control = _pieces.get(demo[1], _pieces["sticker"])
	var amp := e.amplitude
	var length := Motion.delay_of(_id) + Motion.seconds(_id)
	match String(demo[0]):
		"pop":
			Motion.pop(target, _id)
		"pulse_scale":
			Motion.pop(target, _id)
		"lift":
			Motion.run(_id, target, ^"position:y", target.position.y - amp)
		"drop":
			Motion.slide_in(target, Vector2(0, -amp), _id)
		"drop_away":
			Motion.run(_id, target, ^"position:y", target.position.y + amp)
		"slide_x":
			Motion.slide_in(target, Vector2(-(amp if amp > 1.0 else DEMO_TRAVEL), 0), _id)
		"fly":
			Motion.run(_id, target, ^"position", target.position + Vector2(DEMO_TRAVEL * 2.0, -DEMO_TRAVEL))
		"shake":
			Motion.shake(target, _id, ^"position")
		"blink":
			Motion.blink(target, _id)
		"pulse":
			Motion.loop_pulse(target, ^"modulate:a", _id)
			length = LOOP_HOLD * 2.0
		"fade_out":
			Motion.fade(target, 0.0, _id)
		"fade_to":
			Motion.fade(target, amp, _id)
		"fade_in":
			target.modulate.a = 0.0
			Motion.fade(target, 1.0, _id)
		"tilt":
			Motion.run(_id, target, ^"rotation_degrees", target.rotation_degrees + amp)
		"spin":
			Motion.run(_id, target, ^"rotation", target.rotation + PI)
		"roll":
			Motion.number_roll(_number, 0, ROLL_TO, _id)
		"type":
			_typed.visible_ratio = 0.0
			var per_char := Motion.seconds(_id)
			length = per_char * TYPE_TEXT.length()
			if Motion.live(_id):
				create_tween().tween_property(_typed, "visible_ratio", 1.0, length)
			else:
				_typed.visible_ratio = 1.0
		"flash":
			# ART-0 E: a full-screen flash is T4 only (ART_BIBLE v2 5.3).
			Fx.flash(Color.WHITE, amp, Motion.seconds(_id), VfxTier.T4)
		"fx_flash":
			# ANIM-R5: Fx's own flash (its strength and time from `screen_flash`; T4).
			Fx.flash(Color.WHITE, -1.0, -1.0, VfxTier.T4)
		"heat":
			# ANIM-R2 R8 / ANIM-R3 B9: a Heat crossing distorts round the poster only.
			Fx.heat_pulse_at(target.get_global_rect())
		"jack_in":
			# ANIM-R5: with its CONNECTING line (and the raid interlude's stamp for its id).
			Fx.jack_in(func() -> void: pass, -1.0, JACK_DESTINATION, _raid_note() if _id == &"raid_incoming_hold" else "")
		"jack_out":
			Fx.jack_out(func() -> void: pass, -1.0, JACK_DESTINATION)
		"jack_reduced":
			_play_jack_reduced()
		"jack_link":
			# ART-7 3B: the netrun jack along a stand-in link across the stage.
			Fx.jack_in_link(func() -> void: pass, {"from": "RELAY_4", "to": "DEPOT_15",
				"points": PackedVector2Array([Vector2(PANEL_W + 160, 520), Vector2(PANEL_W + 560, 300)])}, JACK_DESTINATION)
			length = JACK_LINK_LOOP
		"screen":
			_play_screen(String(demo[1]))
			length = SCREEN_LOOP
		"hq", "netrun":
			_play_context(String(demo[0]), String(demo[1]))
			length = CONTEXT_LOOP
		"entry":
			await _play_entry(demo[1] == "out", demo[1] == "toggle")
			length = ENTRY_LOOP
		"kit":
			length = maxf(_play_kit(StringName(demo[1])), LOOP_HOLD)
		"waves":
			length = maxf(_play_waves(String(demo[1])), LOOP_HOLD)
	_show_values()
	if _loop:
		_replay_later(maxf(length, 0.0) + LOOP_GAP)


func _replay_later(seconds: float) -> void:
	var gen := _generation
	get_tree().create_timer(seconds).timeout.connect(func() -> void:
		if is_inside_tree() and gen == _generation and _loop:
			_play())



# --- Screen demos (ANIM-6) -------------------------------------------------------------------

## MO1: the Waves fight's motion on a fresh real WavesFight over the stage: `what` = strike / turn / twist / slide (a card
## of that kind played from the hand), end (an END TURN replay) or result (a fight lost to its stamp). Returns its length (s).
func _play_waves(what: String) -> float:
	if _screen_host != null:
		_screen_host.queue_free()
	_screen_host = Control.new()
	_screen_host.name = "WavesDemo"
	_screen_host.position = Vector2(PANEL_W, 0)
	_screen_host.size = Vector2(1280 - PANEL_W, 720)
	add_child(_screen_host)
	var f := WavesFight.new()
	_screen_host.add_child(f)
	if what == "keymiss":
		# F5: a number key with the cursor off every target: the card flies to the cursor and back (nothing is played).
		f.start_fight(&"router", true, WavesRules.load_default().class_data.run_hp, 1)
		for i in f.slot_kinds().size():
			var kind: StringName = f.slot_kinds()[i]
			if kind != &"" and not f._plays_of(kind).is_empty():
				f._key_miss(kind)
				return Motion.seconds(&"waves_key_miss_out") + Motion.seconds(&"waves_key_miss_back")
		return 0.0
	var effects := {"strike": [WavesCardData.Effect.STRIKE], "turn": [WavesCardData.Effect.TURN],
		"twist": [WavesCardData.Effect.TWIST], "slide": [WavesCardData.Effect.PULL, WavesCardData.Effect.SHOVE],
		"brace": [WavesCardData.Effect.BRACE]}
	if effects.has(what):
		for seed_value in range(1, WAVES_SEED_CAP):
			f.start_fight(&"router", true, WavesRules.load_default().class_data.run_hp, seed_value)
			for a in f.session.legal_plays():
				if (effects[what] as Array).has(f.rules.card(a.card).effect):
					f.click_slot(f.slot_kinds().find(a.card))
					f.play(a)
					return f.motion.seconds_total
		return 0.0
	f.start_fight(&"elite", true, WavesRules.load_default().class_data.run_hp, WAVES_END_SEED)
	if what == "result":
		f.session.state.run_hp = 1  # dev demo: a fight about to be lost
		for i in WAVES_TURN_CAP:
			if f.session.is_over():
				break
			f.motion.complete_motion()
			if f.lethal_banner_text() != "":
				f.end_turn()  # the first press asks
			f.end_turn()
		return f.motion.seconds_total
	f.end_turn()
	return f.motion.seconds_total


## ART-1 1B: a material-kit motion on a fresh real piece (KitDemo) over the stage. Returns
## its length (s).
func _play_kit(id: StringName) -> float:
	if _screen_host != null:
		_screen_host.queue_free()
	_screen_host = Control.new()
	_screen_host.name = "KitDemo"
	_screen_host.position = Vector2(PANEL_W, 0)
	_screen_host.size = Vector2(1280 - PANEL_W, 720)
	add_child(_screen_host)
	var bg := ColorRect.new()
	bg.color = Palette.DESK_DARK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_host.add_child(bg)
	return KitDemo.play(id, _screen_host)


## NA-25: the street entry (`reverse`: the jack-out) on the real StreetRouteView, driven by its own timeline: one view is
## built for all the entry demos, a fresh EntryCover is stepped (ENTRY_STEP s of game time per call, no wall-clock wait)
## until it ends. `zoom`: the Grid / Route toggle's timeline (NA-25b) instead of the street entry's.
func _play_entry(reverse: bool, zoom: bool = false) -> void:
	var gen := _generation
	_clear_screen()
	if _entry_view == null or not is_instance_valid(_entry_view):
		RunManager.scene_switching_enabled = false
		RunManager.save_slot = LAB_SLOT
		RunManager.delete_save()
		RunManager.new_campaign(DEMO_CAMPAIGN_SEED)
		var s := RunManager.start_run()
		if s == null:
			return
		var data := StreetRouteView.build_data(s, RunManager.corporation)
		if data.error != "":
			push_warning("motion_lab: the street entry cannot be built (%s)" % data.error)
			return
		_entry_host = Control.new()
		_entry_host.name = "EntryDemo"
		_entry_host.position = Vector2(PANEL_W, 0)
		_entry_host.size = Vector2(1280 - PANEL_W, 720)
		add_child(_entry_host)
		var cfg := CityView3D.CONFIG
		_entry_view = StreetRouteView.new()
		_entry_view.size = _entry_host.size
		_entry_host.add_child(_entry_view)
		_entry_view.setup(data, CityModel.shared(cfg, CityPlan.current_seed()), "", [], NetrunPoseBuilder.successors(data.run_graph, ""))
	_entry_host.visible = true
	if _entry_cover != null and is_instance_valid(_entry_cover):
		_entry_cover.free()
	_entry_cover = EntryCover.new()
	_entry_view.add_child(_entry_cover)
	_entry_cover.set_process(false)  # stepped below, not by wall-clock frames
	_entry_cover.start(_entry_view, reverse, EntryBeats.ZOOM_BEATS if zoom else EntryBeats.STREET_BEATS)
	var n := 0
	while is_instance_valid(_entry_cover) and _entry_cover.playing and n < ENTRY_MAX_STEPS and gen == _generation:
		_entry_cover._process(ENTRY_STEP)
		await get_tree().process_frame  # the overlay draws its beats on a rendered frame
		n += 1


## A screen motion on a fresh piece over the stage (the stage's own pieces hide). Returns
## its length (s).
func _play_screen(what: String) -> void:
	if _screen_host != null:
		_screen_host.queue_free()
	_screen_host = Control.new()
	_screen_host.name = "ScreenDemo"
	_screen_host.position = Vector2(PANEL_W, 0)
	_screen_host.size = Vector2(1280 - PANEL_W, 720)
	add_child(_screen_host)
	var bg := ColorRect.new()
	bg.color = Palette.NIGHT_SKY
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_host.add_child(bg)
	_hud = HudStats.new()
	_hud.position = Vector2(30, 16)
	_hud.size = Vector2(820, 60)
	_screen_host.add_child(_hud)
	_hud.items = HUD_BEFORE.duplicate(true)
	var length := LOOP_HOLD
	match what:
		"glass", "paper":
			var page: Control = TerminalWindow.new("CITY GRID // SOLACE") if what == "glass" else ZinePanel.new("TERMINAL EVENT", -1.0)
			page.position = Vector2(120, 160)
			page.size = Vector2(560, 300)
			var words := Label.new()
			words.text = "%s\n%s\n> JACK IN" % [TYPE_TEXT, SUBTITLE_TEXT]
			words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			words.add_theme_color_override("font_color", Palette.TERMINAL_TEXT if what == "glass" else Palette.INK)
			(page.body if page is TerminalWindow else (page as ZinePanel).content).add_child(words)
			_screen_host.add_child(page)
			PageTransition.enter(page, PageTransition.Look.GLASS if what == "glass" else PageTransition.Look.PAPER)
		"menu":
			var win := TerminalWindow.new("REBEL_CELL // MAIN MENU")
			win.position = Vector2(120, 140)
			win.custom_minimum_size = Vector2(420, 0)
			_screen_host.add_child(win)
			for t in ["Continue", "Campaigns", "Tutorial", "Codex", "Options"]:
				var b := Button.new()
				b.text = t
				b.theme_type_variation = &"MenuItem"
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				win.body.add_child(b)
			MenuMotion.attach(win.body)
			(win.body.get_child(0) as Button).grab_focus()
			# ANIM-R5: the window held weakly (the next demo may free it before a step).
			var win_ref: WeakRef = weakref(win)
			for k in 3:
				var at := MENU_STEP * (k + 1)
				get_tree().create_timer(at).timeout.connect(func() -> void:
					var w := win_ref.get_ref() as TerminalWindow
					if w != null:
						(w.body.get_child(k + 1) as Button).grab_focus())
			length = MENU_STEP * 4.0
		"rows":
			# Plan 1 M10: a menu's plain lines dip when pressed and come in one after another.
			var rows_win := TerminalWindow.new("REBEL_CELL // MENU")
			rows_win.position = Vector2(120, 140)
			rows_win.custom_minimum_size = Vector2(420, 0)
			_screen_host.add_child(rows_win)
			for t in ["Continue", "Campaigns", "Options"]:
				var rb := Button.new()
				rb.text = t
				rows_win.body.add_child(rb)
			PressDip.attach(rows_win.body)
			PressDip.rise(rows_win.body.get_children())
			# Held weakly: the next demo may free the window before a step.
			var row_ref: WeakRef = weakref(rows_win.body.get_child(0))
			get_tree().create_timer(PRESS_DEMO_AT).timeout.connect(func() -> void:
				var down := row_ref.get_ref() as Button
				if down != null:
					down.button_down.emit()
					get_tree().create_timer(PRESS_DEMO_HOLD).timeout.connect(func() -> void:
						var up := row_ref.get_ref() as Button
						if up != null:
							up.button_up.emit()))
			length = PRESS_DEMO_AT + PRESS_DEMO_HOLD + Motion.seconds(&"press_dip")
		"mainframe", "takeover", "rain":
			# ART-9 4A: the sign on its facade (rain on the rain facade).
			var facade := MainframeFacade.new(&"rain" if what == "rain" else &"night")
			facade.position = Vector2.ZERO
			facade.size = Vector2(1280 - PANEL_W, 720)
			_screen_host.add_child(facade)
			if what == "takeover":
				facade.sign.take_over()
				length = MainframeSign.takeover_frames(MainframeSign.SEQUENCE_ORDER[0]).size() / maxf(1.0, Motion.amplitude(&"mainframe_takeover"))
			else:
				facade.sign.warm_up()
				length = Motion.delay_of(&"mainframe_trace") + Motion.seconds(&"mainframe_trace")
		"stock_wheel":
			var wheel := SliceStockWheel.new()
			wheel.size = Vector2(1280 - PANEL_W, 720)
			wheel.hub = Vector2((1280 - PANEL_W) * 0.5, 820)
			_screen_host.add_child(wheel)
			for k in 3:
				var it := ShopItem.new("SHIM %d" % (4 + k), -1, "", k).on_shelf(ShopItem.Shelf.SLICE, 1.0, [&"shim_6", &"shim_8", &"shim_10"][k])
				it.slice_type = RC.SliceType.SHIM
				it.slice_output = 4 + k
				it.with_price(100)
				wheel.add_item(it, k, 3)
				it.with_buy("BUY")
			wheel.spin_in()
			length = Motion.delay_of(&"shop_wheel_spin") + Motion.seconds(&"shop_wheel_spin")
		"peel":
			var sheet := LootSheet.new("LOOT SHEET // FIGHT WON // PICK 1 OF 3", "", "x1 CARD TAKEN")
			sheet.position = Vector2(140, 220)
			_screen_host.add_child(sheet)
			for i in 3:
				var card := ZineCard.new(["OVERCLOCK", "JAM", "CACHE"][i], i + 1, "Deal 8. Nudge +1.", i)
				card.hotkey = ""
				sheet.row.add_child(card)
			await get_tree().process_frame
			await get_tree().process_frame
			if not is_instance_valid(sheet):
				return
			var first := sheet.row.get_child(1) as ZineCard
			var at := first.get_global_rect()
			sheet.peel(Rect2(at.position - sheet.global_position, at.size), first.accent)
			FlightFx.fly(self, first, _hud.icon_point(StatIcon.CARDS), &"loot_pick", "", Motion.amplitude(&"loot_pick"))
			first.modulate.a = 0.0
			length = Motion.seconds(&"loot_peel") + Motion.seconds(&"loot_pick")
		"cam":
			var feed := CamFeed.new("CAM 04  LOCKED WARD", Palette.CORP_SOLACE)
			feed.position = Vector2(200, 200)
			feed.size = Vector2(420, 300)
			_screen_host.add_child(feed)
			length = 2.0
		"buy", "pick", "loot", "flap":
			var row := HBoxContainer.new()
			row.position = Vector2(160, 300)
			row.add_theme_constant_override("separation", 14)
			_screen_host.add_child(row)
			for i in 3:
				var card := ZineCard.new(["OVERCLOCK", "JAM", "CACHE"][i], i + 1, "Deal 8. Nudge +1.", i)
				card.hotkey = ""
				if what in ["buy", "flap"]:
					card.with_price(45 + i * 20)
					card.with_buy("BUY")
				row.add_child(card)
			await get_tree().process_frame
			await get_tree().process_frame
			if not is_instance_valid(row):
				return
			var first := row.get_child(1) as ZineCard
			match what:
				"loot":
					var r := row.get_global_rect()
					for i in 3:
						(row.get_child(i) as ZineCard).fan_in(Vector2(r.get_center().x, r.end.y + 74.0), Motion.amplitude(&"loot_fan") * (i - 1.0), Motion.delay_of(&"loot_fan") * i)
				"flap":
					first.buy_button.flap(true)
				"buy":
					FlightFx.fly(self, first, _hud.icon_point(StatIcon.CARDS), &"buy_fly", "SOLD")
					first.visible = false
					_hud.items = HUD_AFTER.duplicate(true)
				"pick":
					FlightFx.fly(self, first, _hud.icon_point(StatIcon.CARDS), &"loot_pick", "", Motion.amplitude(&"loot_pick"))
					first.visible = false
					_hud.items = HUD_AFTER.duplicate(true)
			length = 1.0
		"land_pulse":
			# ANIM-R6 B7: the real top bar (HudBar.land_pulse, as the netrun plays it): a card's
			# landing pulses CARDS, a Daemon's pops the DAEMONS icon, a chip's pops VIEW LOADOUT.
			_hud.visible = false
			var bar := HudBar.new()
			bar.name = "LandBar"
			bar.position = Vector2(20, 12)
			bar.size = Vector2(1280 - PANEL_W - 40, HudBar.BAND_HEIGHT)
			_screen_host.add_child(bar)
			bar.set_stats(HUD_BEFORE.duplicate(true))
			bar.set_daemons([&"twin_pointer"] as Array[StringName])
			bar.loadout_button.visible = true
			await get_tree().process_frame
			if not is_instance_valid(bar):
				return
			for kind in ["card", "daemon", "chip"]:
				bar.land_pulse(kind)
			length = Motion.delay_of(&"flight_land_pulse") + Motion.seconds(&"flight_land_pulse")
		"stamp":
			var b := Button.new()
			b.text = "Pay them off (-20 Cycles)"
			b.theme_type_variation = &"NoteButton"
			b.position = Vector2(180, 300)
			_screen_host.add_child(b)
			await get_tree().process_frame
			await get_tree().process_frame
			FlightFx.stamp_on(self, b, "")
			b.visible = false
		"hud":
			await get_tree().process_frame
			_hud.items = HUD_AFTER.duplicate(true)
			length = Motion.seconds(&"count_up")
		"caption":
			_hud.captions = [[0, "CAMPAIGN"]]
			await get_tree().process_frame
			_hud.captions = [[0, "CAMPAIGN"], [2, "THIS RUN"]]
		"subtitle":
			Dialogue.clear()
			Dialogue.dock_at(Rect2(PANEL_W + 30, 90, 820, 60), 2)
			Dialogue.say(RC.Voice.DISPATCH, SUBTITLE_TEXT)
			length = SUBTITLE_TEXT.length() * Motion.seconds(&"dispatch_type")
		"feed":
			# ART-9 4B: a live feed, a talking one, a stationed one and DISPATCH's trace.
			var modes := [PortraitFeed.Mode.IDLE, PortraitFeed.Mode.TALK, PortraitFeed.Mode.STATIONED, PortraitFeed.Mode.VOICE]
			for i in modes.size():
				var f := PortraitFeed.dispatch() if modes[i] == PortraitFeed.Mode.VOICE else PortraitFeed.new(&"rigger", &"op_1", "SPROCKET", modes[i])
				f.site = "LANE 15 RELAY"
				f.position = Vector2(30 + i * 210, 160)
				f.size = Vector2(196, 218)
				_screen_host.add_child(f)
			length = maxf(Motion.amplitude(&"portrait_blink"), Motion.entry(&"portrait_feed").duration)
		"drip", "halo":
			DripButton.reset_growth()
			var send := DripButton.new("SEND IT", "[Space]", DripButton.DRIP_PINK, 44, DripButton.SEND_IT_DRIPS)
			send.position = Vector2(260, 280)
			send.size = send.custom_minimum_size
			_screen_host.add_child(send)
			if what == "halo":
				send.settle_motion()
				send._set_hot(true)
			length = Motion.seconds(&"drip_grow")
		"saved":
			Fx.show_saved()
			length = Motion.delay_of(&"saved_stamp") + Motion.seconds(&"saved_stamp")
		"hum", "radio", "jack", "dossier":
			match what:
				"hum":
					var mon := TerminalWindow.new("CITY GRID // SOLACE")
					mon.position = Vector2(120, 140)
					mon.custom_minimum_size = Vector2(520, 260)
					_screen_host.add_child(mon)
					CrtHum.attach(mon)
					length = Motion.entry(&"hq_crt_hum").duration * 2.0
				"radio":
					var radio := ZineNote.new("PIRATE RADIO", Vector2(300, 150))
					radio.position = Vector2(200, 200)
					_screen_host.add_child(radio)
					radio.append(TYPE_TEXT)
					radio.append("vs Solace Collections | ICE 0")
					await get_tree().process_frame
					length = Typing.type_in(radio.label, _id if _id == &"event_type" else &"radio_type")
				"jack":
					var jack := ZineStamp.new("JACK IN", Palette.CELL_PINK)
					jack.icon_kind = StatIcon.JACK_IN
					jack.position = Vector2(300, 240)
					jack.size = Vector2(160, 160)
					_screen_host.add_child(jack)
					jack.breathe()
					length = Motion.entry(&"jack_ring_breathe").duration * 2.0
				"dossier":
					var card := CrewCard.new("VEX", "BREAKER", 1, 30, 40, "HP 30/40 · DECK 10", -1.5)
					card.position = Vector2(300, 150)
					_screen_host.add_child(card)
					await get_tree().process_frame
					card.tilt_polaroid(true)
		"toast":
			var t := Toast.new()
			_screen_host.add_child(t)
			t.show_text(TOAST_TEXT, Vector2(300, 300))
		"toast_note":
			ToastNote.show_on(_screen_host, TOAST_TEXT)
		"poster":
			var poster := HeatPoster.new()
			poster.position = Vector2(200, 110)
			_screen_host.add_child(poster)
			await get_tree().process_frame
			if not is_instance_valid(poster):
				return
			poster.set_heat(HEAT_FROM, HEAT_MAX, HEAT_MARKS)
			poster.set_heat(HEAT_TO, HEAT_MAX, HEAT_MARKS)
		"refusal":
			await get_tree().process_frame
			if is_instance_valid(_hud):
				_hud.flash_refusal(REFUSAL_TAG, REFUSAL_TEXT)
		"reject":
			var card := ZineCard.new("JAM", 1, "Deal 8. Nudge +1.", 0)
			card.hotkey = ""
			card.position = Vector2(260, 260)
			_screen_host.add_child(card)
			await get_tree().process_frame
			await get_tree().process_frame
			if is_instance_valid(card):
				FlightFx.fly(self, card, card.get_global_rect().get_center() + Vector2(0.0, Motion.amplitude(&"loot_reject")), &"loot_reject")
				card.visible = false
		"drop_land", "drop_buy", "drop_shred", "drop_refuse", "drop_carry", "market":
			await _play_drop(what)
			length = 1.5
		"kit_focus":
			# ART-0 F: a pad player's focus on a native button grows it about its centre
			# (UiFocus, `focus_scale`); the pad is in use for this focus move only.
			var b := Button.new()
			b.text = "JACK IN"
			b.position = Vector2(260, 300)
			_screen_host.add_child(b)
			UiFocus.install_on(b)
			await get_tree().process_frame
			if not is_instance_valid(b):
				return
			var pad_was := Settings.pad_active
			Settings.pad_active = true
			b.grab_focus()
			Settings.pad_active = pad_was
		"kit_refused":
			# ART-0 F: a refused sticker (KitState: HARM outline flash, no-entry mark).
			var s := StickerButton.new("RESPIN")
			s.position = Vector2(260, 300)
			_screen_host.add_child(s)
			await get_tree().process_frame
			if is_instance_valid(s):
				s.refuse()
			length = Motion.seconds(KitState.REFUSED_MOTION)
		"modal_open", "modal_close":
			# ART-0 F: a modal opens (fade and grow, `modal_in`), then closes (`modal_out`).
			var m := ConfirmDialog.new(TYPE_TEXT)
			m.position = Vector2(220, 240)
			_screen_host.add_child(m)
			PageTransition.open_modal(m)
			if what == "modal_close":
				await get_tree().create_timer(Motion.seconds(&"modal_in") + LOOP_GAP).timeout
				if is_instance_valid(m):
					PageTransition.close_modal(m)
		"title_glitch":
			# ART-10 4C: SIMULATE's glitch loop (bursts on frames 9-10 and 27-28 of 48).
			var sim := VerbSticker.new("SIMULATE", VerbSticker.Fill.GLITCH, 48.0, 1.5)
			sim.position = Vector2(220, 280)
			_screen_host.add_child(sim)
			length = Motion.seconds(&"title_glitch_burst")
		"title_sign":
			# ART-10 4C: the REBEL_CELL neon sign's idle loop.
			var sign_board := NeonSign.new()
			sign_board.position = Vector2(60, 220)
			_screen_host.add_child(sign_board)
			length = Motion.seconds(&"title_sign_flicker")
		"ticker":
			# ART-10 4C: the ON AIR ticker's crawl.
			var t := OnAirTicker.new(PackedStringArray(["PIRATE RADIO 88.1", "HALCYON RAISES FARES AGAIN"]))
			t.position = Vector2(0, 600)
			t.size = Vector2(1280 - PANEL_W, 32)
			_screen_host.add_child(t)
			length = 4.0 * Motion.seconds(&"on_air_ticker")
		"city_motion":
			_city_motion_demo()
			length = Motion.entry(&"sky_lane_cars").duration
		"hold_confirm":
			# ABANDON-QUIT: an abandon-run dialog; the pad holds BURN IT until the ring is full.
			var d := ExitDialogs.abandon_run({"operative": "GHOST", "cycles": 140, "cards_added": 2, "firmware": 1,
				"daemons": 1, "assets": 0, "rank": 2, "heat": 12, "tier": 2})
			d.position = Vector2(160, 80)
			_screen_host.add_child(d)
			d.start_hold()
			length = AbandonDialog.hold_seconds()
		"cell_fist_reveal":
			_cell_fist_reveal_demo()
			length = Motion.entry(CityView3D.CELL_REVEAL_MOTION).duration
		"ransom":
			# ART-11 4D: Halcyon's lock over the stage: tearing, the wipe, padlocks on five nodes,
			# the notice and its verb, the countdown, the stickers curling and dropping, the cut.
			var lock := RansomLock.new()
			_screen_host.add_child(lock)
			var host := _screen_host
			lock.nodes_provider = func() -> Array:
				var pts: Array = []
				if is_instance_valid(host):
					for i in RANSOM_NODES.size():
						pts.append({"at": host.global_position + RANSOM_NODES[i], "home": i == 0})
				return pts
			var specs: Array[Dictionary] = [{"text": "CELL DEFENSE"}, {"asset": &"turret", "text": "TURRET"}, {"asset": &"ice_lock", "text": "ICE LOCK"},
				{"asset": &"decoy", "text": "DECOY"}, {"text": "REBEL_CELL", "fill": VinylSticker.Fill.PINK, "size": UiTheme.TITLE}]
			lock.setup(&"halcyon", "Halcyon Civic", 0, 50, specs)
			length = lock.motion_end() + Motion.seconds(RansomLock.HOLD) + Motion.seconds(RansomLock.CUT)
		"dossier_file", "dossier_won":
			# ART-11 4D: a lost campaign's audit dossier opening, stamped, its notes slapping on;
			# M14 parity END-03: a won one (AT LARGE) with its CORP DOWN poster's beat.
			var f := DossierFacts.new()
			f.won = what == "dossier_won"
			f.boss_name = "Civic Mind"
			f.corporation_id = &"halcyon"
			f.corporation_name = "Halcyon Civic"
			f.cell_number = 3
			f.runs_started = 8
			f.deaths = 2
			f.raids_won = 3
			f.raids_lost = 1
			f.held = 3
			f.down = 1
			f.taken = 1
			f.home_max = 50
			f.heat = 82
			f.heat_max = 100
			f.heat_marks.assign([25, 50, 75])
			f.heat_levels.assign([25, 50, 75])
			f.crew.assign([{"id": &"op_1", "name": "Vex", "class_id": &"breaker", "class_name": "Breaker", "rank": 3, "alive": true, "runs": 7, "post": "Firewall Relay"},
				{"id": &"op_2", "name": "Ash", "class_id": &"ghost", "class_name": "Ghost", "rank": 2, "alive": false, "runs": 4, "post": ""}])
			f.most_troublesome = f.crew[0]
			f.next_ice = 2
			var prints: Array[Dictionary] = [{"caption": "HOME SERVER - 0/50"}, {"caption": "NODES AT THE END"}]
			if f.won:
				prints[0] = {"caption": "CIVIC MIND - OFFLINE"}  # the boss's print: the poster takes its place
			var dossier := AuditDossier.new(f, prints)
			dossier.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_screen_host.add_child(dossier)
			length = dossier.motion_end()
		"entry":
			# NA-25: the street entry's beats at their real times, one playhead.
			var strip := EntryTimelineDemo.new()
			_screen_host.add_child(strip)
			length = strip.length()
		"city":
			var city := NeonCity.new()
			city.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			city.district = &"solace"
			_screen_host.add_child(city)
			_screen_host.move_child(_hud, -1)
			length = Motion.entry(&"hq_sign_flicker").duration
	print("motion_lab: screen demo %s, %.2f s" % [what, length])


## ART-5 5c: the city's motion layers (CityMotionLayers) on a small grid city in a 3D
## viewport, through the same seam as the real city (CityMotionSite): HUNTED with three
## hardened nodes and suspicion, every layer on, crossfading from day to night.
func _city_motion_demo() -> void:
	var box := SubViewportContainer.new()
	box.stretch = true
	box.position = Vector2(0, 80)
	box.size = Vector2(1280 - PANEL_W, 640)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	box.add_child(vp)
	_screen_host.add_child(box)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Palette.NIGHT_SKY
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var site := CityMotionSite.grid()
	var layers := CityMotionLayers.new()
	vp.add_child(layers)
	layers.set_light(CityMotionLayers.Daylight.DAY, true)
	layers.setup(CityMotionConfigData.shipped(), site, CITY_MOTION_SEED)
	var nodes: Array[Vector3] = []
	for lot in CITY_MOTION_NODES:
		nodes.append(site.lot_to_world(lot))
	layers.set_heat(CityHeatRig.Band.HUNTED, nodes)
	layers.set_light(CityMotionLayers.Daylight.NIGHT, true)
	layers.set_ortho(CITY_MOTION_ORTHO, box.size.x)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = CITY_MOTION_ORTHO
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.far = CITY_MOTION_DISTANCE * 2.0
	var yaw := deg_to_rad(CITY_MOTION_YAW)
	var pitch := deg_to_rad(CITY_MOTION_PITCH)
	# CityIsoCamera's frame: the view runs along (cos yaw cos pitch, -sin pitch, -sin yaw cos pitch).
	var back := Vector3(-cos(yaw) * cos(pitch), sin(pitch), sin(yaw) * cos(pitch))
	vp.add_child(cam)
	cam.look_at_from_position(site.home + back * CITY_MOTION_DISTANCE, site.home, Vector3.UP)
	cam.make_current()


## ART-5 5e: the Cell's blackout reveal on the real piece: a CityView3D of the city round
## the Cell's district (5b's district model on it, where the 3D city draws), framed on the
## district, playing `play_cell_reveal` (the lights go dark until the fist shows).
func _cell_fist_reveal_demo() -> void:
	var cfg: CityConfig = CityView3D.CONFIG
	var box := SubViewportContainer.new()
	box.stretch = true
	box.position = Vector2(0, 80)
	box.size = Vector2(1280 - PANEL_W, 640)
	_screen_host.add_child(box)
	var view := CityView3D.new()
	view.size = Vector2i(box.size)
	view.use_model(CityModel.build(cfg, CITY_MOTION_SEED, CELL_REVEAL_LOTS))
	box.add_child(view)
	var centre := NeonCity.hq_of(CityView3D.CELL) + Vector2(NeonCity.HQ_LOTS, NeonCity.HQ_LOTS) * 0.5
	view.set_iso(CityIsoCamera.make(cfg, view.lot_world(centre), CELL_REVEAL_ORTHO, box.size))
	view.play_cell_reveal()


## ANIM-R5: the jack under reduce effects (its fade, `jack_fade_reduced`): reduce effects
## on for this jack only (the setting's value, never saved), then back.
func _play_jack_reduced() -> void:
	var was := Settings.reduce_effects
	Settings.reduce_effects = true
	Fx.apply_settings()
	await Fx.jack_in(func() -> void: pass, -1.0, JACK_DESTINATION)
	Settings.reduce_effects = was
	Fx.apply_settings()


## ANIM-R5: the real DropLayer on a card and a slot: a landing (`loadout_swap`, its settle
## and stamp), a purchase (`drop_buy`), a shred (`shred_feed`), a refusal (`drop_reject`),
## a carry's aim (`drag_follow`) and the market's flight (`market_fly`).
func _play_drop(what: String) -> void:
	var layer := DropLayer.new()
	_screen_host.add_child(layer)
	var card := ZineCard.new("OVERCLOCK", 2, "Deal 8. Nudge +1.", 0)
	card.hotkey = ""
	card.position = Vector2(140, 280)
	_screen_host.add_child(card)
	var slot := Panel.new()
	slot.position = Vector2(560, 250)
	slot.size = Vector2(200, 260)
	_screen_host.add_child(slot)
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(layer):
		return
	layer.ghost_maker = func(_p: Dictionary, _holder: Control) -> Control:
		var copy := ZineCard.new("OVERCLOCK", 2, "Deal 8. Nudge +1.", 0)
		copy.hotkey = ""
		return copy
	var refuse := what == "drop_refuse"
	layer.check = func(_p: Dictionary, _t: Dictionary) -> String:
		return "FULL" if refuse else ""
	var p := {"kind": "card"}
	if what == "drop_buy":
		p["motion"] = &"drop_buy"
		p["land"] = "buy"
	elif what == "drop_shred":
		p["land"] = "shred"
	layer.add_target("slot", ["card"], "slot", 0, DropLayer.rect_of(slot))
	layer.add_source(card, p)
	if what == "market":
		layer.buy_flight(p, card.get_global_rect(), DropLayer.rect_of(slot))
		return
	if what == "drop_carry":
		# The carried copy follows the aim from one target to the next (`drag_follow`).
		var other := Panel.new()
		other.position = Vector2(820, 250)
		other.size = slot.size
		_screen_host.add_child(other)
		layer.add_target("other", ["card"], "slot", 1, DropLayer.rect_of(other))
	layer.start_carry(card)
	if what == "drop_carry":
		layer.step_aim(1)
	else:
		layer.drop_on("slot")


## ANIM-R5: a motion in the HQ or the netrun scene (the real screen, on a demo campaign in
## the lab's own save slot): `what` names what it plays.
func _play_context(scene: String, what: String) -> void:
	_clear_screen()
	_clear_context()
	RunManager.scene_switching_enabled = false
	RunManager.save_slot = LAB_SLOT
	RunManager.delete_save()
	_context_host = Control.new()
	_context_host.size = Vector2(1280, 720)
	add_child(_context_host)
	var host := _context_host
	if scene == "netrun":
		_context = load(NETRUN_SCENE).instantiate()
		host.add_child(_context)
		_context.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_context.new_campaign(DEMO_CAMPAIGN_SEED)
		_context.start_run(1)
		var s := RunManager.netrun
		var first: StringName = s.available_nodes()[0]
		s.run.current_node_id = first
		s.run.visited.append(first)
		if what == "route":
			# NA-26: the run's route is the street view; the map motions (pulse, node pop, dim, target pulse, hover reach)
			# play on the City Grid view's CityMapOverlay, which the zoom-out shows.
			_context._grid_zoomed = true
		_context._show_map()
	else:
		_demo_campaign(what)
		_context = load(HQ_SCENE).instantiate()
		host.add_child(_context)
		_context.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for f in CONTEXT_SETTLE:
		await get_tree().process_frame
	# As the scenes' own captures: the city's look baked and its camera settled first (a
	# change then spreads from what was seen), at most CONTEXT_BAKE_FRAMES.
	for f in CONTEXT_BAKE_FRAMES:
		if not is_instance_valid(host) or host != _context_host:
			return
		var city: NeonCity = _context.background.city if scene == "netrun" or _context.background.visible else _context.wireframe.city
		if city.showing_current_look() and city.camera_settled() and city.bake_fade >= 1.0:
			break
		await get_tree().process_frame
	if not is_instance_valid(host) or host != _context_host:
		return
	var hq := _context
	var c := RunManager.campaign
	match what:
		"route":
			# Plan 1 M5 made a fight open as the pulse lands, so entering a fight can leave the route before
			# the landing's own motions (node_pop, visited_dim) start. The demo plays the move on the route
			# itself (a settled travel: a view, no game state changes), whatever the open node's type.
			var ov := hq.city_overlay as CityMapOverlay
			if ov != null and ov.nodes.size() > 1:
				ov.travel(ov.nodes[0]["id"], ov.nodes[1]["id"])
		"raid_interlude":
			# B3: a raid queued mid-run: the route page goes into the raid (RaidIncoming).
			DemoSetup.queue_raid_interlude(RunManager.netrun, RunManager.config())
			hq._show_current()
		"select":
			hq.show_grid()
			await get_tree().process_frame
			if is_instance_valid(hq):
				hq.select_site(hq.stepped_site(1))
		"grid":
			# The HQ's minimap pulses a Site whose status changed since it was last seen.
			hq.show_hq()
			await get_tree().process_frame
			if not is_instance_valid(hq):
				return
			_claim_next(c)
			hq.show_hq()
		"legend":
			# The City Grid's key folds its rows away and opens them again.
			hq.show_grid()
			for f in CONTEXT_SETTLE:
				await get_tree().process_frame
			if is_instance_valid(hq) and hq.grid_legend != null:
				var legend: MapLegend = hq.grid_legend
				legend.set_opened(true)
				legend.set_opened(false)
				await get_tree().create_timer(Motion.delay_of(&"legend_fold") + Motion.seconds(&"legend_fold")).timeout
				if is_instance_valid(legend):
					legend.set_opened(true)
		"drop", "drop_wait":
			hq.show_raid()
			for f in CONTEXT_SETTLE:
				await get_tree().process_frame
			if not is_instance_valid(hq):
				return
			var site := _defended_site(c)
			c.armory = [&"turret"]
			hq.deploy_asset(0, site)
			await get_tree().process_frame
			if not is_instance_valid(hq):
				return
			if what == "drop_wait":
				# The drop waits for a camera that never settles, at most `asset_drop_wait`.
				hq.city_overlay.drop_asset(site, func() -> bool: return false, tr("TURRET"))
			else:
				# The drop as the raid setup plays it: CORE's forecast changes (its number rises
				# when the pulse along the threat road arrives).
				var core := c.grid.home_site_id
				hq.city_overlay.drop_asset(site, Callable(), tr("TURRET"),
					[{"site": core, "from": DEMO_FORECAST_FROM, "to": DEMO_FORECAST_TO}], hq.threat_road(site))
		"raid", "raid_ice", "raid_breached", "raid_repair":
			hq.show_raid()
			for f in CONTEXT_SETTLE:
				await get_tree().process_frame
			if is_instance_valid(hq):
				hq.fight_raid()
		"raid_setup":
			# ART-6 3A: the setup's pencil routes, holo and terminals.
			hq.show_raid()
		"raid_report":
			# ART-6 3A: the after-action report and its CELL HOLDS sticker.
			hq.show_raid()
			for f in CONTEXT_SETTLE:
				await get_tree().process_frame
			if is_instance_valid(hq):
				hq.fight_raid()
				if hq.playout != null and is_instance_valid(hq.playout):
					hq.playout.skip_pressed()
				else:
					hq.show_raid_summary()
		"raid_drag":
			# ART-6 3A: a defence carried over the map (the HQ's scripted drag).
			hq.show_raid()
			for f in CONTEXT_SETTLE:
				await get_tree().process_frame
			if is_instance_valid(hq):
				hq._demo_drag("drag_asset")
		"influence":
			# A second Site cleared and claimed: the tint spreads from it once its look bakes.
			_claim_next(c)
			var city: NeonCity = hq.background.city if hq.background.visible else hq.wireframe.city
			city.sync_influence()
	print("motion_lab: %s demo %s" % [scene, what])


## Clears and claims the first launchable Site of `c` not yet claimed.
func _claim_next(c: CampaignState) -> void:
	var corp := RunManager.corporation
	for sd in RunManager.launchable_sites():
		if not c.grid.is_claimed(sd.id):
			var run := RunState.new()
			run.site_id = sd.id
			CampaignRules.on_run_completed(c, corp, RunManager.config(), run)
			CampaignRules.claim(c, corp, RunManager.config(), RunManager.lookup(), sd.id, &"firewall_relay")
			return


## A claimed Site of `c` that isn't home (the demo's defence goes there).
func _defended_site(c: CampaignState) -> StringName:
	for id in c.grid.claimed_ids():
		if id != c.grid.home_site_id:
			return id
	return c.grid.home_site_id


## ANIM-R5: the demo campaign the HQ demos play on (the lab's own slot): a Site next to home
## cleared and claimed, defended by a turret, a decoy and an ICE lock, and a raid queued.
## ART-6 3A: the repair demo's Safehouse integrity (of 30: hurt, standing).
const REPAIR_DEMO_INTEGRITY := 15


func _demo_campaign(what: String) -> void:
	RunManager.new_campaign(DEMO_CAMPAIGN_SEED)
	var c := RunManager.campaign
	var corp := RunManager.corporation
	c.schematics = DEMO_SCHEMATICS
	var first: StringName = corp.city_grid.get_site(c.grid.home_site_id).links[0]
	var run := RunState.new()
	run.site_id = first
	CampaignRules.on_run_completed(c, corp, RunManager.config(), run)
	CampaignRules.claim(c, corp, RunManager.config(), RunManager.lookup(), first, &"firewall_relay")
	if what in ["raid", "raid_ice", "raid_setup", "raid_report"]:
		var defences := DEMO_ICE_DEFENCES if what == "raid_ice" else DEMO_DEFENCES
		c.armory = defences.duplicate()
		for i in defences.size():
			CampaignRules.deploy_asset(c, RunManager.config(), RunManager.lookup(), 0, first)
	elif what == "raid_drag":
		c.armory = DEMO_DEFENCES.duplicate()  # ART-6 3A: the cards to carry
	elif what == "raid_breached":
		c.grid.home_integrity = 1  # ART-6 3A: an undefended home that falls
	elif what == "raid_repair":
		# ART-6 3A: a Rigger stationed on a damaged Safehouse patches it as the raid runs.
		c.grid.sites[first]["node_type"] = "safehouse"
		c.grid.sites[first]["integrity"] = REPAIR_DEMO_INTEGRITY
		c.armory = DEMO_DEFENCES.duplicate()
		for i in DEMO_DEFENCES.size():
			CampaignRules.deploy_asset(c, RunManager.config(), RunManager.lookup(), 0, first)
		DemoSetup.only_class(c, RunManager.lookup().get_content(&"rigger") as ClassData)
		CampaignRules.station(c, RunManager.lookup(), c.living_operatives()[0].id, first)
	if c.pending_raids.is_empty():
		CampaignRules.queue_raid(c, corp, RC.RaidTriggerSource.STORY, &"", "motion lab")


# --- Controls ---------------------------------------------------------------------------

func _build_panel() -> void:
	var back := ColorRect.new()
	back.color = Color(Palette.INK, 0.92)
	back.position = Vector2.ZERO
	back.size = Vector2(PANEL_W, 720)
	add_child(back)
	var box := VBoxContainer.new()
	box.position = Vector2(12, 10)
	box.size = Vector2(PANEL_W - 24, 700)
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	box.add_child(_caption("MOTION LAB  (ui_motion.tres)"))
	_ids = OptionButton.new()
	for id in _cfg.ids():
		_ids.add_item(String(id))
	_ids.item_selected.connect(func(i: int) -> void: _select(StringName(_ids.get_item_text(i))))
	box.add_child(_ids)
	_dur = _slider(box, "duration (s)", 0.0, DURATION_MAX, &"duration")
	_delay = _slider(box, "delay (s)", 0.0, DELAY_MAX, &"delay")
	_amp = _slider(box, "amplitude", 0.0, AMP_MIN_RANGE, &"amplitude")
	box.add_child(_caption("ease"))
	_ease = OptionButton.new()
	for n in EASES:
		_ease.add_item(n)
	_ease.item_selected.connect(func(i: int) -> void: _set_field(&"ease", i))
	box.add_child(_ease)
	box.add_child(_caption("trans"))
	_trans = OptionButton.new()
	for n in TRANSES:
		_trans.add_item(n)
	_trans.item_selected.connect(func(i: int) -> void: _set_field(&"trans", i))
	box.add_child(_trans)
	_enabled = CheckBox.new()
	_enabled.text = "enabled"
	_enabled.toggled.connect(func(on: bool) -> void: _set_field(&"enabled", on))
	box.add_child(_enabled)
	box.add_child(_caption("speed (x)"))
	_speed = HSlider.new()
	_speed.min_value = Motion.SPEED_MIN
	_speed.max_value = Motion.LAB_SPEED_MAX
	_speed.step = Motion.SPEED_MIN / 5.0
	_speed.value_changed.connect(func(v: float) -> void:
		Motion.set_speed(v)
		_show_values())
	box.add_child(_speed)
	_loop_box = CheckBox.new()
	_loop_box.text = "loop"
	_loop_box.toggled.connect(func(on: bool) -> void:
		_loop = on
		if on:
			_play())
	box.add_child(_loop_box)
	var row := HBoxContainer.new()
	box.add_child(row)
	var play := Button.new()
	play.text = "Play"
	play.pressed.connect(_play)
	row.add_child(play)
	var copy := Button.new()
	copy.text = "Copy values"
	copy.pressed.connect(_copy_values)
	row.add_child(copy)
	var reset := Button.new()
	reset.text = "Reset id"
	reset.pressed.connect(_reset_entry)
	row.add_child(reset)
	_values = Label.new()
	_values.add_theme_font_override("font", Palette.mono())
	_values.add_theme_font_size_override("font_size", 13)
	_values.add_theme_color_override("font_color", Palette.CELL_ACID)
	box.add_child(_values)


func _caption(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Palette.mono())
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Palette.PAPER)
	return l


func _slider(box: VBoxContainer, caption: String, lo: float, hi: float, field: StringName) -> HSlider:
	box.add_child(_caption(caption))
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = SLIDER_STEP
	s.allow_greater = true
	s.value_changed.connect(func(v: float) -> void: _set_field(field, v))
	box.add_child(s)
	return s


func _select(id: StringName) -> void:
	_id = id
	var e := _cfg.find(id)
	_syncing = true
	for i in _ids.item_count:
		if _ids.get_item_text(i) == String(id):
			_ids.select(i)
	_amp.max_value = maxf(AMP_MIN_RANGE, absf(e.amplitude) * AMP_RANGE_MULT)
	_dur.value = e.duration
	_delay.value = e.delay
	_amp.value = e.amplitude
	_ease.select(e.ease)
	_trans.select(e.trans)
	_enabled.button_pressed = e.enabled
	_syncing = false
	_show_values()
	if not _demo:
		_play()


func _set_field(field: StringName, value: Variant) -> void:
	if _syncing:
		return
	var e := _cfg.find(_id)
	e.set(field, value)
	_show_values()


func _reset_entry() -> void:
	var file: UiMotionData = load(Motion.CONFIG_PATH)
	var src := file.find(_id)
	var e := _cfg.find(_id)
	for f in [&"duration", &"delay", &"ease", &"trans", &"amplitude", &"enabled"]:
		e.set(f, src.get(f))
	_select(_id)


func _show_values() -> void:
	if _values == null:
		return
	var e := _cfg.find(_id)
	_values.text = "%s\n%s %s  x%.2f" % [Motion.tres_lines(e), EASES[e.ease], TRANSES[e.trans], Motion.speed]


## Prints the selected entry's .tres lines and copies them to the clipboard.
func _copy_values() -> void:
	var lines := Motion.tres_lines(_cfg.find(_id))
	print("; ui_motion.tres  [sub_resource id=\"m_%s\"]\n%s" % [_id, lines])
	DisplayServer.clipboard_set(lines)
