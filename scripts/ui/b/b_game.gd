class_name BGame
extends Control
## Campaign B game root (S8a): one scene flow for a whole campaign. It owns the BCampaignSession, shows the view of
## the session's screen, applies the views' intents to the session (rule 4: views never change state) and words
## every refusal through BWords. Top bar: save / load (BCampaignSave), seeded restart of a fight, the session log (dev
## panel with a raw move line), MENU. S8b's standalone screens are mounted (S8a2): the end screen on the session's end
## screen (`mounts`), HQ as an overlay opened from the map (`open_hq`), the menu as an overlay
## (`open_menu`). A raid is briefed and fought in the city (`BCityPage`).

## Emitted after every applied intent (tests and the capture tool wait on it): the move and the session's answer.
signal applied(move: String, result: Dictionary)

const LOG_ROWS := 40
## PERF4: the screens by session screen id, as paths: loaded when first shown and warmed on a loader thread once the title
## shows (`_warm_screens`), never preloaded (their preloads were ~5 s of the ~20 s before the title).
const VIEW_PATHS: Dictionary = {
	BCampaignState.SCREEN_OPS: "res://scripts/ui/b/b_ops_view.gd",
	BCampaignState.SCREEN_MAP: "res://scripts/ui/b/b_map_view.gd",
	BCampaignState.SCREEN_NETRUN: "res://scripts/ui/b/b_street_view.gd",
	BCampaignState.SCREEN_FIGHT: "res://scripts/ui/b/b_fight_view.gd",
	# SC3: the room reward pages, the TERMINAL and the lost room's printout (B-107 plates)
	BCampaignState.SCREEN_REWARD: "res://scripts/ui/b_reward/b_reward_screen.gd",
	BCampaignState.SCREEN_SAFE: "res://scripts/ui/b/b_offer_view.gd",
	BCampaignState.SCREEN_EVENT: "res://scripts/ui/b_reward/b_reward_screen.gd",
	BCampaignState.SCREEN_NRWARD: "res://scripts/ui/b/b_netrun_reward_view.gd",
}
const PENDING_VIEW := preload("res://scripts/ui/b/b_pending_view.gd")
## FWB9 (B4): the four-wedge fight a street run opens when the switch is on (FwFightScreen, bound to the session's fight).
const FW_FIGHT_PATH := "res://scenes/fw/fw_fight.tscn"
const FW_MOUNT := "fw_fight"
## FWB32: four-wedge is the shipped street fight (FwSeamConfigData); `--fw` is now a no-op kept for old command lines.
const FW_FLAG := "--fw"
## FWB32: the dev flag that starts new campaigns on the Takeover netrun fight, for comparison (`godot --path . -- --takeover`).
const TAKEOVER_FLAG := "--takeover"
const TITLE_VIEW := preload("res://scripts/ui/b/b_title_view.gd")
## New campaigns are offered with a seed from 1 to this.
const SEEDS := CampaignPage.SEEDS
const HQ_PATH := "res://scripts/ui/hq_table/hq_table.gd"
## The way between the city map and HQ (`RootWay`); loaded late like HQ itself.
const ROOT_WAY_PATH := "res://scripts/ui/city_view/root_way.gd"
const END_PATH := "res://scenes/b/b_end.tscn"
## PERF4: seconds after the title shows before the screens are asked for on the loader thread (its first frames draw first).
const WARM_DELAY_S := 0.5
## The ARCHIVE as a screen of its own.
const DOSSIER_PATH := "res://scripts/ui/b_hq/b_dossier_screen.gd"


## PERF4: the script of session screen `screen` (the pending page for a screen with none).
static func view_of(screen: String) -> Script:
	var p: String = VIEW_PATHS.get(screen, "")
	return PENDING_VIEW if p == "" else _res(p) as Script


## PERF4: true when script `sc` is session screen `screen`'s (compared by path: nothing is loaded to answer).
static func _is_view(sc: Script, screen: String) -> bool:
	return sc != null and sc.resource_path == String(VIEW_PATHS.get(screen, "-"))


## PERF4: the resource at `p`: the warm-up's when it was asked for on the loader thread (waits for it), else loaded now.
static func _res(p: String) -> Resource:
	if ResourceLoader.load_threaded_get_status(p) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		return ResourceLoader.load_threaded_get(p)
	return load(p)


## NB1w: the size of the closed SLAP STACK that rises under a fight (the fight view's flip rect in a body under the HUD bar).
static func fight_cover_size() -> Vector2:
	var page_pos: Vector2 = (load(VIEW_PATHS[BCampaignState.SCREEN_FIGHT]) as GDScript).get_script_constant_map()["PAGE_POS"]
	var view_h: float = float(ProjectSettings.get_setting("display/window/size/viewport_height")) - BODY_TOP
	return Vector2(HandPage.BOARD_SIZE.x, maxf(0.0, minf(HandPage.BOARD_SIZE.y, view_h - page_pos.y) - HandPage.FLIP_HEADER_H))


## NB1w: every notebook cover the game shows, painted on a thread at its real size (the first ROSTER / ARCHIVE / SLAP STACK opening then has no
## 0.3 - 0.5 s hitch). Not before the title is seen: painted while the game loads they held its first picture up for as long as they took.
static func warm_covers() -> void:
	var covers: Array[Array] = [ClosedNotebook.cover_of(TranslationServer.translate("ROSTER"), NotebookCoverArt.STYLE_ROSTER, NotebookLook.shared().closed_size)]
	covers.append_array((_res(HQ_PATH) as GDScript).call("covers"))
	covers.append(ClosedNotebook.cover_of(TranslationServer.translate("SLAP STACK"), NotebookCoverArt.STYLE_ROSTER, fight_cover_size()))
	NbCoversAhead.start(covers)


## PERF4: every screen asked for on the loader thread, once the title shows (their first opening then finds them loaded).
func _warm_screens() -> void:
	if not _covered:
		_covered = true
		warm_covers()
	var paths: Array[String] = [HQ_PATH, END_PATH]
	for p: String in VIEW_PATHS.values():
		if not paths.has(p):
			paths.append(p)
	paths.append(DOSSIER_PATH)
	for p: String in paths:
		if not ResourceLoader.has_cached(p) and ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_request(p)
	RunWorld.prepare()
	while RunWorld.is_on() and gs == null and not RunWorld.is_prepared():
		await get_tree().process_frame
	if RunWorld.is_on() and gs == null:
		RunWorld.open_ahead(stage.size)


## S8b mount point: screen id -> PackedScene of a standalone screen built in parallel (HQ workshop / recruit, end and
## dossier, the save / load menu). Contract: `setup(session)` plus the signals `intent(move)`, `closed()`,
## `new_campaign(seed)`. A mounted screen wins over the S8a view of the same screen id.
var mounts: Dictionary = {}
## The three campaigns a player can have, and the file the one on show is saved in: a slot's, or one of its own (tests, jump starts).
var slots := BSaveSlots.of_player()
var save_path: String = slots.path_of(1)
static var _covered := false
## Makes and plays back campaigns while the screen goes on.
var loader := BCampaignLoader.new()
## Has the old map's model made once nobody waits for anything.
var map_ahead := MapAhead.new(self)
## The campaign that is waited for behind the veil ("": none).
var _wants := ""
var _wants_new := false
var _veil: Control = null
## SAVE2: the campaign is saved after every applied move; the session log goes to `log_dir` (tests point both elsewhere).
var autosave: bool = true
## How the program is left (a test puts its own in).
var leave_program: Callable = func() -> void: Fx.lights_out(get_tree().quit)
var session_log_on: bool = true
var log_dir: String = BSessionLog.DIR
var session_log: BSessionLog = null
var gs: BCampaignSession = null
## The screen's view (or the title).
var view: Control = null
var _view_script: Script = null
var _body: Control = null
var _top: HBoxContainer = null
var _status: Label = null
## HUD1: the one HUD bar of every Campaign B screen (RUN | Heat | HQ | credits | CREW | MENU), built here from the session.
var hud: HudBar = null
## What a netrun shows in its place, on every page but the fight, which has its own.
var card: BRunnerCard = null
var _card_waits := false
## Who was sent from the city, on the way down to the card.
var _goes: RunnerGoesDown = null
## SC4a: the dev strip (SEED text, SAVE / LOAD / RESTART FIGHT / LOG) is drawn; F2 (or F3) toggles, F4 opens the session log while it is shown. Starts from
## `CampaignConfigData.b_dev_strip` (the Resource is never written).
var dev_strip: bool = false
## FWB32: new campaigns run their netrun fights on Takeover (the --takeover dev flag; the shipped switch, four-wedge, is FwSeamConfigData's).
var takeover_flag: bool = false:
	set(on):
		takeover_flag = on
		loader.netrun_fight = FwSeamConfigData.FIGHT_TAKEOVER if on else ""
var _dev_nodes: Array[Control] = []
var _msg: Label = null
var _log_panel: PanelContainer = null
var _log_text: Label = null
var _dev_line: LineEdit = null
## The open overlay screen (HQ workshop or menu; null = none).
var overlay: Control = null
## Art lane B (transitions v6, T2 / T4): the netrun street kept under a room's screens (fight, reward, terminal, shop) while its
## camera stands in the room's combat pose (BStreetMotion); null = none. See `_street_flow`.
var street_bg: Control = null
## Art lane B: the room bits overlay (T3 / T4) and the jack's map side (T1 / T5); `jacking` while the jack-in holds the map.
var fx: BRoomFx = null
var jack: BJackRun = null
var jacking: bool = false
## The screens a street room opens (the street stays under them).
## Art lane B: the most frames the jack-in waits under its frozen frame for the street's city to be drawn.
const JACK_WAIT_FRAMES := 900
## SC5h: the body starts under the host bar; the raid screens run full-bleed under it (the city fills the empty band; the bar's buttons float over).
## HUD1: the one HUD bar's height; every screen lays out under it (the body starts here).
const BODY_TOP := HudBar.BAND_HEIGHT
const RAID_SCREENS: Array[String] = [BCampaignState.SCREEN_BRIEF, BCampaignState.SCREEN_RAID, BCampaignState.SCREEN_AFTER]
## What a screen is to the panels (PanelLayer.MODES); what is not here is the city.
const PANEL_MODES := {BCampaignState.SCREEN_OPS: &"first", BCampaignState.SCREEN_NETRUN: &"run", BCampaignState.SCREEN_REWARD: &"run", BCampaignState.SCREEN_SAFE: &"run",
	BCampaignState.SCREEN_EVENT: &"run", BCampaignState.SCREEN_NRWARD: &"run", BCampaignState.SCREEN_FIGHT: &"fight",
	BCampaignState.SCREEN_BRIEF: &"raid", BCampaignState.SCREEN_RAID: &"raid", BCampaignState.SCREEN_AFTER: &"raid", BCampaignState.SCREEN_END: &"over"}
const ROOM_SCREENS: Array[String] = [BCampaignState.SCREEN_FIGHT, BCampaignState.SCREEN_REWARD, BCampaignState.SCREEN_SAFE,
	BCampaignState.SCREEN_EVENT]


## The World behind a run (slice 1 of the join).
var stage: BStage = null
## How a run ends in the picture, up to the city.
var ending: BRunEnd = null
## How the campaign ends in the picture, up to its file.
var last: BCampaignEnd = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().node_added.connect(_on_node_added_sound)  # M1AUDIO: a press on any button of the game clicks
	var bg := ColorRect.new()
	_ground = bg
	bg.color = Palette.NIGHT_SKY
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	loader.made.connect(_on_made)
	add_child(loader)
	add_child(map_ahead)
	stage = BStage.new()
	add_child(stage)
	stage.intent.connect(func(m: String) -> void: apply_intent(m))
	stage.page_due.connect(_lay_page)
	stage.page_leaves.connect(_page_leaves)
	stage.stands.connect(refresh)
	ending = BRunEnd.new()
	ending.intent.connect(func(m: String) -> void: apply_intent(m))
	ending.over.connect(refresh)
	ending.bar.connect(_on_stage_ui)
	ending.fell.connect(func() -> void:
		if view != null:
			BView.bury(view)
		view = null
		_view_script = null)
	stage.page_fades.connect(func(k: float) -> void:
		if view != null:
			view.modulate.a = k)
	stage.ui_changed.connect(_on_stage_ui)
	_body = Control.new()
	_body.name = "Body"
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE  # an empty frame lies over the street: the press is meant for the houses
	_body.child_order_changed.connect(_frame_takes_mouse)
	add_child(_body)
	fit_under_bar(_body, true)
	card = BRunnerCard.new()
	card.visible = false
	add_child(card)
	# art lane B: the bits between the netrun room and its screens (T3 / T4) over the body, and the jack's map side (T1 / T5)
	fx = BRoomFx.new()
	add_child(fx)
	jack = BJackRun.new()
	add_child(jack)
	jack.map_released.connect(_pz_detach)
	mounts[BCampaignState.SCREEN_END] = END_PATH  # PERF4: a path, loaded when the end screen first shows
	var cc: CampaignConfigData = load("res://content/config/campaign_config.tres") as CampaignConfigData
	dev_strip = cc != null and cc.b_dev_strip
	_build_top()
	_build_log()
	add_child(ending)
	last = BCampaignEnd.new()
	last.over.connect(refresh)
	add_child(last)
	for n in _dev_nodes:  # DV1: the flag decides the strip from the first frame
		n.visible = dev_strip
	var jump: String = BJumpDriver.state_of_args(OS.get_cmdline_user_args())
	takeover_flag = OS.get_cmdline_user_args().has(TAKEOVER_FLAG)
	var boss1: String = boss1_of_args(OS.get_cmdline_user_args())
	if boss1 != "":
		start_boss1(boss1)  # BV1: `godot --path . -- --boss1=<scenario id>` opens straight into that AUTOCLAVE fight
	elif jump != "":
		start_jump(jump)  # JS1: `godot --path . -- --jump=<state>` opens straight into the state
	else:
		if not own_file():
			slots.take_over()
			save_path = slots.path_of(maxi(1, slots.latest()))
		show_title()


func _build_top() -> void:
	_top = HBoxContainer.new()
	_top.name = "TopBar"
	_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top.offset_bottom = BODY_TOP
	_top.add_theme_constant_override("separation", 10)
	add_child(_top)
	hud = HudBar.new()
	hud.name = "HudBar"
	hud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.custom_minimum_size.y = HudBar.BAND_HEIGHT
	hud.set_screen("", "")
	hud.loadout_button.visible = false
	hud.daemon_button.visible = false
	hud.menu_button.name = "Menu_MENU"  # the bar's MENU is the host's MENU (tests and captures find it by this name)
	hud.menu_pressed.connect(open_menu)
	_top.add_child(hud)
	hud.make_way(PanelLayer.LOOK.tabs_at, null)  # PAUSE, HQ and CREW hang in the bar's row
	# The dev SEED words (the status label stays in the tree; the credit flights anchor on the bar).
	_status = Label.new()
	_status.name = "Status"
	_status.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.BASE_SIZE))
	_top.add_child(_status)
	for pair in [[tr("SAVE"), save_game], [tr("LOAD"), load_game], [tr("RESTART FIGHT"), restart],
			[tr("LOG [F4]"), toggle_log]]:
		var b := Button.new()
		b.text = pair[0]
		GlassPanel.style_chip(b)
		b.name = "Menu_" + String(pair[0]).split(" ")[0]
		var f: Callable = pair[1]
		b.pressed.connect(func() -> void: f.call())
		_top.add_child(b)
		_dev_nodes.append(b)
	var b1menu: OptionButton = _boss1_menu()
	_top.add_child(b1menu)
	_dev_nodes.append(b1menu)
	_msg = Label.new()
	_msg.name = "Refusal"
	_msg.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_msg.offset_top = -30
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.LABEL))
	_msg.add_theme_color_override("font_color", BView.PENCIL_RED)
	_msg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_msg)


## SC4a: shows or hides the dev strip (F3, or a capture). The status label stays in the tree (it anchors the credit flights);
## the player view only drops the SEED words from its text and the dev buttons / log panel from view.
func set_dev_strip(on: bool) -> void:
	dev_strip = on
	for n in _dev_nodes:
		n.visible = on
	if not on and _log_panel != null:
		_log_panel.visible = false
	refresh()


var _panel_place: PanelPlace


## Says to the panels always within reach (WorldPanels) which mode the screen is and what they may ask of it. PAUSE, HQ and CREW are theirs, with their
## tabs and keys; the title has none.
func _tell_panels() -> void:
	_panel_place = WorldPanels.here(self, PANEL_MODES.get(gs.c.screen, &"city"), Callable(), not is_node_ready())
	var p := _panel_place
	p.session = func() -> BCampaignSession: return gs
	p.act = func(m: String) -> void: apply_intent(m)
	p.look_up = _look_up
	# also before the page stands, and on the NETWORK map: the table opens from there too, and its tab is the mouse's only way out of it
	var on_city := BCityPage.is_on() and gs.c.screen in [BCampaignState.SCREEN_MAP, BCampaignState.SCREEN_BRIEF]
	p.hq = _toggle_table if on_city and gs.c.adv.is_empty() and not (view is BCityPage and (view as BCityPage).holds()) else Callable()
	p.save = func() -> bool: return not autosave or save_game(true)
	p.leave = _to_title
	p.restart_campaign = func() -> void: new_campaign(gs.c.seed)
	p.show_deck = _show_deck if gs.c.screen == BCampaignState.SCREEN_MAP and not mounts.has(gs.c.screen) else Callable()


## The ARCHIVE's [kind, id] of what lies under `at`: the tagged control there, else what the screen itself says (a wedge, a raid unit).
func _look_up(at: Vector2) -> PackedStringArray:
	var h: Variant = view.get("held") if view != null else null
	if (h is int and int(h) >= 0) or (h is String and String(h) != ""):
		return PackedStringArray()  # something is in the hand: this press puts it back
	var hov: Control = get_viewport().gui_get_hovered_control()
	var out: PackedStringArray = ArchiveLookup.find(hov) if hov != null else PackedStringArray()
	if out.size() != 2 and view != null and view.has_method("lookup_at"):
		out = view.call("lookup_at", at)
	elif out.size() != 2 and view != null and view.get_meta("mounted", "") == FW_MOUNT:
		out = _fw_look_up()
	return out


## The machine of the four-wedge fight, when the pointer is on a wedge of its and no card is in the hand.
func _fw_look_up() -> PackedStringArray:
	var fight: FwFightView = view.get("view")
	var s: FwState = gs.ss.fw.state
	var pos: int = fight.overlay.pos_at(fight.frame_mouse(), true)
	if (view.get("controller") as FwFightController).picked >= 0 or pos == -1 \
			or s.wedges[FwBossModel.slot_at(s, gs.ss.fw.content, pos)].o != FwFight.OWNER_CORP:
		return PackedStringArray()
	return PackedStringArray([ArchiveLookup.ENEMIES, gs.ss.fw.enemy_id])


## CREW asks for the Slap Stack of `op_id`: the map lays it out.
func _show_deck(op_id: int) -> void:
	if view != null and view.has_method("open_stack"):
		view.set("sel_op", op_id)
		view.call("open_stack")


## The player left from PAUSE; the campaign is saved by then.
func _to_title() -> void:
	if overlay != null:
		BView.bury(overlay)
		overlay = null
	if _to_city != null:
		_to_city.hide()  # it hangs over everything: not over the way home, nor over the title
	if view is BEndPage and (view as BEndPage).home(show_title):
		return
	if stage.view != null and RunBridge.home(self, stage.view, show_title):
		return
	if TitleCity.takes() and RunBridge.home_from_city(self, BCityPage.facts_of(gs).model, show_title, not view is BCityPage):
		return
	show_title()


## The campaign that is over makes room for another: the next free slot, or its own.
func _next_campaign() -> void:
	var slot := 0 if own_file() else slots.first_free()
	if slot == 0:
		slot = slots.slot_of(save_path)
	(view as BEndPage).home(show_title, slot)


func _build_log() -> void:
	_log_panel = PanelContainer.new()
	_log_panel.name = "LogPanel"
	_log_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_log_panel.offset_left = -520
	_log_panel.offset_top = 34
	_log_panel.visible = false
	add_child(_log_panel)
	var v := VBoxContainer.new()
	_log_panel.add_child(v)
	var head := Label.new()
	head.text = tr("SESSION LOG (dev)")
	v.add_child(head)
	_dev_line = LineEdit.new()
	_dev_line.name = "DevMove"
	_dev_line.placeholder_text = tr("raw move id, Enter applies (dev)")
	_dev_line.text_submitted.connect(func(t: String) -> void:
		_dev_line.clear()
		apply_intent(t.strip_edges()))
	v.add_child(_dev_line)  # JUMPFIX: the line sits under the head, inside the 720 px frame (it was the panel's last row)
	_log_text = Label.new()
	_log_text.name = "LogText"
	_log_text.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
	_log_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_text.clip_text = true
	v.add_child(_log_text)


func _exit_tree() -> void:
	CardIcons.finish_prefetch()  # PERF4: the pictograms' warm-up
	NbCoversAhead.finish()
	CityPlan.b_campaign_seed = 0  # RC1: the campaign's city leaves with the game
	if _kept_map != null and is_instance_valid(_kept_map):
		BView.bury(_kept_map)
		_kept_map = null
	BView.leave_buried()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_F4 and dev_strip:
		toggle_log()
		accept_event()
	elif k != null and k.pressed and not k.echo and k.keycode == KEY_F5 and dev_strip and BCampaignSession.dev_allowed:
		apply_intent("dev:win")  # JUMPFIX: the fight on screen is won (a jump start / dev run only; refused otherwise)
		accept_event()
	elif k != null and k.pressed and not k.echo and (k.keycode == KEY_F2 or k.keycode == KEY_F3):
		set_dev_strip(not dev_strip)
		accept_event()


## The title. No campaign is on show there: what was is in its file.
func show_title() -> void:
	gs = null
	network_open = false
	_to_city_sign()
	session_log = null
	_msg.text = ""
	_ground.visible = not TitleCity.takes()  # the title stands in the World, which lies deeper still
	stage.leave()
	last.drop()
	_drop_street_bg()
	_set_view(TITLE_VIEW)
	AudioEvents.music_for_screen(AudioEvents.TITLE_SCREEN)  # M1AUDIO
	WorldPanels.left(self)
	fit_under_bar(_body, false)  # TITLE1: the title runs full bleed (no HUD bar over it)
	view.call("setup", self)
	_status.text = ""  # TITLE1: the sign is the title; no status words over it
	hud.visible = false
	_top.visible = true
	if CityView3D.can_render() and is_inside_tree():
		get_tree().create_timer(WARM_DELAY_S).timeout.connect(_warm_screens)  # PERF4: after the title's first frames


## A new campaign from `seed`, in the file that is on show; the same seed replays the same city and fights.
func new_campaign(p_seed: int) -> void:
	_bring(loader.ask_new(p_seed), true)


const BOSS1_ARG := "--boss1="


## BV1: the scenario id named by `--boss1=<id>` among `args`, or "".
static func boss1_of_args(args: PackedStringArray) -> String:
	for a in args:
		if a.begins_with(BOSS1_ARG):
			return a.substr(BOSS1_ARG.length())
	return ""


## BV1 (dev): opens an AUTOCLAVE boss fight of the dev scenario `id` (BBoss1Scenarios): a campaign at its HQ boss fight (the jump
## start), the fight replaced by the scenario's deck, implants, heat and held sites. Sets the campaign lever bossProto 1 for this
## process. False (and a note) when the scenario or the jump is missing.
func start_boss1(id: String) -> bool:
	TakeoverContent.shared().levers["bossProto"] = 1
	if not start_jump(BJumpDriver.CAMPAIGN_BOSS):
		return false
	if not BBoss1Builder.swap(gs, id):
		_msg.text = "no boss1 scenario '%s'" % id  # a dev tool's words, not game text
		return false
	_msg.text = ""
	refresh()
	return true


## BV1: the dev strip's scenario list (BOSS1): choosing a row starts that AUTOCLAVE fight.
func _boss1_menu() -> OptionButton:
	var ob := OptionButton.new()
	ob.name = "Menu_BOSS1"
	ob.add_item("BOSS1 (dev)")
	var rows: Array = []
	# the export is read when the list first opens (BuildB starts a BGame often; the file is large)
	ob.get_popup().about_to_popup.connect(func() -> void:
		if rows.is_empty():
			rows.append_array(BBoss1Scenarios.list_any())
			for r in rows:
				ob.add_item(String(r["name"]).replace("HQ boss AUTOCLAVE: ", ""))
			ob.select(0))
	ob.item_selected.connect(func(k: int) -> void:
		if k > 0 and k - 1 < rows.size():
			start_boss1(String(rows[k - 1]["id"]))
		ob.select(0))
	return ob


## JS1: opens the campaign straight into jump state `state` (BJumpDriver plays the current rules to it from its seed), writes it to
## its own save slot (rewritten at every start, so it never goes stale) and uses that slot as this session's save path, so SAVE and
## LOAD in the game's menu work on it and never touch the real campaign save. A state that cannot be reached shows the title.
func start_jump(state: String) -> bool:
	BJumpDriver.enable()
	var seed_n: int = int(BJumpDriver.SEEDS.get(state, 0))
	if seed_n != 0:
		if CityView3D.can_render() and city_seed_of(seed_n) != 0:
			CityView3D.prefetch_model(CityView3D.CONFIG, city_seed_of(seed_n))
		join_city(seed_n)
	var d := BJumpDriver.new()
	var g: BCampaignSession = d.run(state, BCitySource.maker())
	if g == null:
		show_title()
		push_warning("jump start '%s' failed: %s" % [state, d.failure])  # a dev tool's words, not game text
		_msg.text = d.failure
		return false
	save_path = BJumpDriver.slot_path(state)
	_drop_street_bg()
	BView.free_buried(true)
	gs = g
	save_game()
	_msg.text = ""
	refresh()
	return true


## Applies one move of the views (or the dev line); a refusal is worded on screen. Returns the session's answer.
func apply_intent(m: String) -> Dictionary:
	if gs == null or m == "":
		return {"ok": false, "why": BCampaignSession.WHY_UNKNOWN}
	BView.free_buried(true)
	var screen_before: String = String(gs.c.screen)
	var fw_before: FwStreetAdapter = gs.ss.fw if gs.ss != null else null
	var owned_before: int = fw_before.state.owned("P") if fw_before != null else 0
	var guided: bool = fw_before != null and not FwGuideModel.lines(fw_before.state, fw_before.content).is_empty()
	var r: Dictionary = gs.move(m)
	_play_move_sounds(m, r, screen_before, fw_before, owned_before, guided)
	_msg.text = "" if bool(r["ok"]) else BWords.why(r)
	refresh()
	_log_action(screen_before, m, r)
	if autosave:
		save_game(true)  # SAVE2: every move is saved (a refused one is an input of the replay too): screen changes, fight / raid ends, reward picks, END TURN
	applied.emit(m, r)
	return r


## M1AUDIO: every button added under this game plays the press click.
func _on_node_added_sound(n: Node) -> void:
	if n is BaseButton and is_ancestor_of(n):
		var click: Callable = AudioEvents.play.bind(&"ui_press")
		if not (n as BaseButton).pressed.is_connected(click):  # TOOLS2: a kept map re-enters the tree; its buttons already click
			(n as BaseButton).pressed.connect(click)


## M1AUDIO: the sounds of one applied move (AudioEvents maps events to AudioDirector sounds; the rules never call it).
func _play_move_sounds(m: String, r: Dictionary, screen_before: String, fw_before: FwStreetAdapter, owned_before: int, guided: bool) -> void:
	var info: Dictionary = {"guided": guided}
	if fw_before != null and bool(r["ok"]):
		info["wedges_gain"] = fw_before.state.owned("P") - owned_before
		info["fight_over"] = "" if not fw_before.is_over() else fw_before.outcome()
	if screen_before == BCampaignState.SCREEN_RAID and m == "round" and bool(r["ok"]) and gs.raid != null:
		info["site_lost"] = gs.raid.site_lost_now()
	AudioEvents.play_all(AudioEvents.events_for(m, bool(r["ok"]), screen_before, String(gs.c.screen), info))


## The refusal line now shown ("" = none).
func refusal_text() -> String:
	return _msg.text


## Shows a refusal the view found itself (a wedge it cannot aim at, say) without a move.
func show_refusal(text: String) -> void:
	_msg.text = text


## Saves the campaign to `save_path`; false when there is nothing to save or the file cannot be written.
func save_game(quiet: bool = false) -> bool:
	if gs == null:
		return false
	# SAVE2: through the temp file; a failed write leaves the last good save as it was
	if not BSaveFile.write_atomic(save_path, BCampaignSave.to_text(BCampaignSave.save(gs))):
		SignalBus.save_failed.emit(save_path, FileAccess.get_open_error())  # NOT SAVED, whoever asked for it
		if not quiet:
			_msg.text = tr("The save could not be written.")
		return false
	if not quiet:
		_msg.text = tr("Saved.")
	return true


## SAVE2: the session log (one line per action) of the campaign on screen; started on its first action.
func _log_action(screen_before: String, m: String, r: Dictionary) -> void:
	if not session_log_on or gs == null:
		return
	if session_log == null or session_log.seed_n != gs.c.seed:
		session_log = BSessionLog.new()
		session_log.open(gs.c.seed, save_path, gs.netrun_fight, log_dir)
	var outcome: String = ""
	if bool(r["ok"]):
		outcome = "credits %d, heat %d, moves %d" % [gs.c.credits, gs.c.heat, gs.c.moves]
	else:
		outcome = String(r.get("why", ""))
	session_log.action(screen_before, m, bool(r["ok"]), outcome, String(gs.c.screen))


## SAVE2: the folder the session logs are in (made if missing), as the OS path.
func log_folder() -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(log_dir))
	return ProjectSettings.globalize_path(log_dir)


## Loads the campaign from `save_path` (the save replays its inputs); a refused save is worded and changes nothing.
func load_game() -> bool:
	var key := loader.ask_saved(save_path)
	if key == "":
		_msg.text = tr("No save yet.")
		return false
	return _bring(key, false)


## True when the campaign on show is saved in a file of its own, in none of the slots.
func own_file() -> bool:
	return slots.slot_of(save_path) == 0


## The slot of the running campaign saved last (0: none is running).
func running_slot() -> int:
	return 0 if own_file() else slots.latest(true)


## The seed a new campaign is offered with, the same one until a campaign has begun: every city that is built stays in memory. The rules never
## read the clock.
func fresh_seed() -> int:
	if _offered == 0:
		_offered = 1 + int(Time.get_unix_time_from_system()) % SEEDS
	return _offered


var _offered := 0


## The campaign `made` of the loader is on show from now on, saved in `path`; its screen is not shown yet (`refresh`). Why not, in words; "": it is.
func take_campaign(made: Variant, path: String, fresh: bool) -> String:
	if not made is BCampaignSession:
		return BHqWhy.text(made as Dictionary) if made is Dictionary else "This save cannot be loaded."
	# one that opens elsewhere than it was saved keeps its file as it is, as a copy: the next move writes over it
	if (made as BCampaignSession).left_old_raid and not BSaveFile.keep_copy(path):
		return "This save cannot be loaded: its file could not be copied."
	_drop_street_bg()
	BView.free_buried(true)
	gs = made
	save_path = path
	session_log = null
	_prefetch_after(city_seed_of(gs.c.seed))
	_msg.text = ""
	if fresh:
		_offered = 0
		_fw_switch(gs)
		_guided_switch(gs)
		if autosave:
			save_game(true)  # a new campaign can be continued at once
	return ""


## Shows the campaign `key` of the loader, behind the veil when it is not there yet. False: it cannot be loaded.
func _bring(key: String, fresh: bool) -> bool:
	if not loader.has(key):
		_wants = key
		_wants_new = fresh
		if _veil == null:
			_veil = Control.new() if TitleCity.takes() else BLoadingVeil.new()  # over the city what is on show stays, and hears nothing
			_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			add_child(_veil)
		return true
	_wants = ""
	if _veil != null:
		_veil.queue_free()
		_veil = null
	var stopped := {}
	if fresh and gs != null and gs.c.screen != BCampaignState.SCREEN_END and TitleCity.stands():
		stopped = {"model": BCityPage.facts_of(gs).model, "people": EndCampaign.living(gs), "hand": _in_hand()}
	var why := take_campaign(loader.take(key), save_path, fresh)
	if why != "":
		_msg.text = why
		return false
	if not RunBridge.up(self, stage.view, BCityPage.facts_of(gs).model, refresh, stopped):
		refresh()
	return true


## Where the photos of our people lie on the city now (`PeopleRow.seats`); {}: another screen is on show.
func _in_hand() -> Dictionary[String, Vector4]:
	var city := view as BCityPage
	if city == null or overlay != null or stage.view != null or city.round.view == null:
		return {}
	return city.round.view.hand.seats()


func _on_made(key: String) -> void:
	if key == _wants:
		_bring(key, _wants_new)


## PERF2: the city seed campaign seed `p_seed` builds its city on (BCampaignSession.new_campaign's), or 0 without a city.
static func city_seed_of(p_seed: int) -> int:
	var cc := load(BCityConfigData.CONFIG_PATH) as BCityConfigData
	if cc == null or not cc.city_mode or not CityView3D.can_render():
		return 0
	return RngStreams.city_seed_for(maxi(1, p_seed))


## True while a campaign is waited for behind the loading veil.
func loading() -> bool:
	return _wants != ""


## PERF4: walks every link route the map draws (the map view's _layout_city links: neighboring stations, each first-tier site home) into
## the city map's walk memo, for a session not yet shown (the new campaign's worker: the first map open walked them, ~0.1 s).
static func warm_routes(p_gs: BCampaignSession) -> void:
	var m: BCityMap = p_gs.city
	if m == null:
		return
	for s in p_gs.c.sites:
		var a := [int(s["col"]), int(s["row"])]
		for nid in p_gs.nbr_ids(String(s["id"])):
			var o: Dictionary = p_gs.c.site(String(nid))
			if not o.is_empty() and String(nid) > String(s["id"]):
				m.route_walk([a, [int(o["col"]), int(o["row"])]])
		if int(s["col"]) == 1:
			var home_path: Array = [a, [0, int(s["row"])]]
			if int(s["row"]) != m.our_row:
				home_path.append([0, m.our_row])
			m.route_walk(home_path)


## PERF2: waits for campaign seed `p_seed`'s prefetched city model (none running: nothing; the campaign builds it).
func join_city(p_seed: int) -> void:
	var cs := city_seed_of(p_seed)
	if cs != 0 and CityView3D.model_job_running(CityView3D.CONFIG, cs):
		CityView3D.join_model(CityView3D.CONFIG, cs)
	if cs != 0:
		_prefetch_after(cs)


## What a campaign on city seed `cs` needs next: the pictograms, and the old map's model (at once where that map is the campaign's city).
func _prefetch_after(cs: int) -> void:
	if cs == 0:
		return
	map_ahead.ask(cs, not BCityPage.is_on())
	CardIcons.prefetch(load(CardIconLook.PATH) as CardIconLook)  # PERF4: the crew pick's and rewards' pictograms


## The fight or raid on show from its first move again (the campaign replays from its seed to there).
func restart() -> void:
	if gs == null:
		return
	var g: Variant = gs.restart()
	if g is BCampaignSession:
		gs = g
		_msg.text = ""
		refresh()
		if autosave:
			save_game(true)
	else:
		_msg.text = tr("Restart works inside a fight or a raid.")


func toggle_log() -> void:
	_log_panel.visible = not _log_panel.visible
	_refresh_log()


## The top bar's note on a street's unbanked credits ("   +10 UNBANKED"; "" when none): the banked CREDITS plus these is the
## runner's purse (the shop's WALLET, the runner plate), so the two numbers read as two quantities (SC4e).
static func status_unbanked(c: BCampaignState) -> String:
	if c.street == null or c.street.unb_credits <= 0:
		return ""
	return "   " + (TranslationServer.translate("+%d UNBANKED") % c.street.unb_credits)


## HUD1: gives `c` the room under the HUD bar at one height constant: the frame the screens were laid out for (this root's
## height) scaled to the height left below the bar (`under`), or the whole root (not `under`). The width grows by the same
## factor, so a screen laid out to anchors fills it and a fixed 1280 x 720 frame is never clipped by the bar.
func fit_under_bar(c: Control, under: bool) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var k: float = 1.0
	if under and size.y > BODY_TOP:
		k = (size.y - BODY_TOP) / size.y
	c.scale = Vector2.ONE * k
	c.position = Vector2(0.0, BODY_TOP if under else 0.0)
	c.size = Vector2(size.x / k, size.y)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _body != null:
		fit_under_bar(_body, hud.visible)
		if overlay != null and is_instance_valid(overlay):
			fit_under_bar(overlay, not overlay.has_meta("whole_screen") and not _barless())


## HUD1: fills the one HUD bar from the session: Heat gauge (value, band word), then RUN HP (in a run), HQ n/m, credits
## (banked, "+n" unbanked in a run) and CREW n/m. The same on every Campaign B screen (the end screen's own bar is filled
## by this too); the MENU button is the bar's.
static func fill_hud(bar: HudBar, g: BCampaignSession, in_run: bool = true, heat: int = -1) -> void:
	var c: BCampaignState = g.c
	bar.visible = true
	var marks: Array[int] = []
	for m in g.cr.heat_marks:
		marks.append(int(m))
	bar.set_heat(c.heat if heat < 0 else heat, g.K.lv("heatMax"), marks, false)
	var items: Array = []
	var caps: Array = []
	var run: Dictionary = run_health(g) if in_run else {}
	if not run.is_empty():
		var op: BOperativeState = g.ss.runner()
		items.append([TextDb.mark("OPERATIVE"), str(int(run["hp"])), "/%d" % int(run["max"]),
			(TranslationServer.translate("%s: operative integrity %d / %d") % [op.cs if op != null else "?", int(run["hp"]), int(run["max"])]), "hp"])
		caps.append([0, (op.cs if op != null else "NETRUN").to_upper(), TranslationServer.translate("The runner on this netrun.")])
	if run.is_empty():  # M4FIX: one health number per mode: a netrun shows only the operative's integrity, HQ integrity belongs to the map and raids
		items.append([TextDb.mark("HQ"), str(c.hq_hp), "/%d" % c.hq_max, TranslationServer.translate("HQ integrity: at 0 the campaign is lost."), "home"])
	var unb: int = c.street.unb_credits if c.street != null and in_run else 0
	# RS1b pass 10 (judge raid_ig13: "CREDITS 0 beside RAID BUDGET 35 reads as a contradiction"): in a raid the bar's
	# chip is the campaign's BANKED credits; the shelf's RAID BUDGET is the raid's own purse
	var cr_word: String = "CREDITS"  # designer 11-17: the HUD shows the same things on every screen; the raid budget has its own name (RH2)
	items.append([TextDb.mark(cr_word), str(c.credits), ("+%d" % unb) if unb > 0 else "",
		(TranslationServer.translate("Credits banked: %d.") % c.credits) + ((" %d more are unbanked until the netrun ends." % unb) if unb > 0 else ""), "banked"])
	items.append([TextDb.mark("CREW"), str(c.crew.size()), "/%d" % g.roster_cap(),
		TranslationServer.translate("Crew: operatives alive (captured ones count) of the crew places."), "crew"])
	var dim: Array[StringName] = []
	if c.screen == BCampaignState.SCREEN_OPS:
		dim.append(StatIcon.CREW)  # OP1: the crew joins at START
	bar.stats.dimmed_icons = dim
	bar.set_stats(items, caps)


## HUD1 + M4FIX: the operative's integrity in a netrun ({hp, max}), {} outside a run. It is the fight's OPERATIVE number on the fight's
## integrity scale: live in a fight, the run health carried to that scale (FwStreetAdapter.integrity_in) everywhere else in the netrun.
static func run_health(g: BCampaignSession) -> Dictionary:
	return g.run_health()


var _hud_prev: Dictionary = {}
var _hud_prev_gs: int = 0


## FXW1: a "+N" / "-N" sticker on the HUD item whose number just changed (credits, crew, heat), through the kit
## (FxFamNumberPop; the Heat tag is a FxStickerSlap). `now` = {credits, crew, heat}. Nothing on the first look at a session, a new
## session, or with motion off: the HUD's own number is the end state. The deltas are read off the session, never the other way.
func _hud_changes(now: Dictionary, gs_id: int) -> void:
	var prev: Dictionary = _hud_prev
	var same: bool = gs_id == _hud_prev_gs
	_hud_prev = now
	_hud_prev_gs = gs_id
	if not same or prev.is_empty() or not Motion.animating() or not is_inside_tree():
		return
	for item in [&"credits", &"crew", &"heat"]:
		var d: int = int(now[item]) - int(prev[item])
		if d != 0:
			_hud_pop.call_deferred(item, d, int(now[item]))


## The sticker of one HUD change (deferred: the bar has laid its items out).
func _hud_pop(item: StringName, d: int, value: int) -> void:
	if not is_inside_tree() or hud == null or not is_instance_valid(hud):
		return
	var word: String = ("+%d" if d > 0 else "%d") % d
	var seed: int = hash(["hud", String(item), d, value])
	var ink: Color = Palette.CELL_ACID if d > 0 else Palette.CELL_PINK
	var c: Dictionary = FxFamNumberPop.sticker_ctx(card.money_rect(), word, seed, ink) if card.visible and item == &"credits" else FxFamNumberPop.hud_ctx(self, item, word, seed, ink)
	if c.is_empty():
		return
	if item == &"heat":
		c["poly_color"] = ink
		FxStickerSlap.play(c, self, false, &"heat_tag")
		return
	FxFamNumberPop.play(&"credits_count" if item == &"credits" else &"hud_tag", c, self)


## Redraws the top bar, the log and the screen's view.
func refresh() -> void:
	if gs == null:
		return
	CityPlan.b_campaign_seed = gs.c.city_seed  # RC1: every view draws this campaign's own city (0 = golden mode: the default city)
	var c: BCampaignState = gs.c
	if view is BCityPage and (view as BCityPage).holds():  # somebody is on the way down: the city stays until the camera stands in the street
		return
	if c.street != null and not view is BCityPage:
		BCityPage.remember(gs)
	AudioEvents.music_for_screen(String(c.screen))  # M1AUDIO: one bed per screen context
	_status.text = (tr("SEED %d") % c.seed) if dev_strip else ""
	_tell_panels()
	fill_hud(hud, gs, true, ending.heat_told(c.heat))
	if gs.get_instance_id() != _hud_prev_gs:  # another campaign: its numbers stand at once
		hud.stats.complete_motion()
		hud.heat_gauge.complete_motion()
	_hud_changes({&"credits": c.credits, &"crew": c.crew.size(), &"heat": c.heat}, gs.get_instance_id())
	card.show_run(_runner_name(), int(gs.run_health().get("hp", 0)), gs.free_losses(), c.credits, c.street.unb_credits if c.street != null else 0)
	hud.visible = c.screen != BCampaignState.SCREEN_END and not _barless()  # the end screen carries its own bar (the same fill)
	_top.visible = c.screen != BCampaignState.SCREEN_END  # ... and the dev strip would sit over it
	var on_city: bool = _city_or(view_of(c.screen)) == BCityPage
	_ground.visible = not on_city and not (c.screen == BCampaignState.SCREEN_OPS and TitleCity.stands())
	fit_under_bar(_body, hud.visible and not on_city)
	_show_card()
	if ending.takes(gs, stage, view):
		if is_instance_valid(view) and ending.is_ancestor_of(view):  # it drops away there
			view = null
			_view_script = null
		_frame_page(ending.pays_out())
		_refresh_log()
		return
	if last.takes(gs, stage, ending, view):
		_ground.hide()
		_frame_page(false)
		if view is FwFightScreen and last.is_ancestor_of(view):
			view = null  # its papers fall off the door there
		elif view is BCityPage and last.showing() == null:
			_refresh_log()  # the raid's board stands on it until the camera is up
			return
		elif view != null:
			BView.bury(view)
			view = null
		_view_script = null
		_refresh_log()
		return
	if ending.stage != null:  # the run is told: what comes now lies over it or takes it over
		if ending.lies_under() and c.screen == BCampaignState.SCREEN_NRWARD:
			move_child(ending, _body.get_index())
			_frame_page(true)
		elif not on_city and not (c.screen == BCampaignState.SCREEN_END and BEndPage.is_on()):
			ending.drop()
	if ending.stage == null and stage.show_run(gs):
		_drop_street_bg()
		_frame_page(not view is FwFightScreen)  # a won fight keeps the whole picture until its page has faded off the lock
		_refresh_log()
		return
	if c.screen == BCampaignState.SCREEN_END and BEndPage.is_on():
		_show_end()
		return
	if mounts.has(c.screen):
		_drop_street_bg()
		_show_mounted(c.screen)
		_refresh_log()
		return
	if c.screen == BCampaignState.SCREEN_FIGHT and gs.ss != null and gs.ss.fw != null:
		_drop_street_bg()
		_show_fw()
		_refresh_log()
		return
	var sc: Script = _city_or(view_of(c.screen))
	if _street_flow(sc):
		_refresh_log()
		return
	if sc != _view_script:
		_set_view(sc)
		if view is BCityPage:
			(view as BCityPage).brings = ending.hand_over(stage)
			(view as BCityPage).round.view.answered.connect(ending.let_go, CONNECT_ONE_SHOT)
		if view is BNetrunRewardView and ending.lies_under():
			ending.lay_loot(view as BNetrunRewardView)
	if _is_view(sc, BCampaignState.SCREEN_FIGHT):
		view.set("dev", dev_strip)  # BOSSUI1: the boss panel's site toggles are dev only
	(view as BView).refresh(gs)
	if sc == BCityPage:
		hud.visible = false  # the city has its own Heat line and tabs
	_to_city_sign()
	_refresh_log()


## What lies under every screen; the city's page is drawn on the World, which lies deeper still.
var _ground: ColorRect = null
## The city is the campaign's map (`BCityPage`): the port's own map stands behind its NETWORK, and a raid that was called waits there until it is taken up.
var network_open: bool = false
var _to_city: RaidSticker = null
const TO_CITY := "TO THE CITY"


## The view of the screen that is on, `sc`: the city's page where the city stands for it.
func _city_or(sc: Script) -> Script:
	if gs.c.screen != BCampaignState.SCREEN_MAP:
		network_open = false
	if not BCityPage.is_on() or network_open:
		return sc
	return BCityPage if gs.c.screen in [BCampaignState.SCREEN_MAP, BCampaignState.SCREEN_BRIEF] else sc


func open_network(on: bool = true) -> void:
	network_open = on
	if on and map_ahead.is_waiting():
		map_ahead.ask(city_seed_of(gs.c.seed), true)
	refresh()


func _to_city_sign() -> void:
	if _to_city != null:
		_to_city.visible = network_open and overlay == null  # the HQ table takes the whole picture
		return
	if not network_open:
		return
	_to_city = RaidSticker.new(TO_CITY, UiTheme.HEADING, RaidSticker.YELLOW, -2.0)
	_to_city.focus_mode = Control.FOCUS_NONE
	_to_city.pressed.connect(open_network.bind(false))
	add_child(_to_city)
	_to_city.reset_size()
	_to_city.position = Vector2((size.x - _to_city.size.x) * 0.5, BODY_TOP + 12.0)


## The page of the screen on show, over the room of the World it belongs to (`BStage.page_due`).
func _lay_page() -> void:
	var c: BCampaignState = gs.c
	if c.screen == BCampaignState.SCREEN_FIGHT and gs.ss != null and gs.ss.fw != null:
		_frame_page(false)  # the ring hangs on the room's door: the fight has the whole picture, as on its plates
		_card_waits = stage.moving()
		_show_fw()
		_show_card()
		stage.stage_fight(view as FwFightScreen)
		return
	_frame_page(true)
	var sc: Script = view_of(c.screen)
	if sc != _view_script:
		_set_view(sc)
		view.set_meta(&"room_behind", true)
	(view as BView).refresh(gs)
	_show_card()


## The page on show goes; `carried`: it stays lying in the room while the camera leaves.
func _page_leaves(carried: bool) -> void:
	_frame_page(true)
	if view == null:
		return
	if _is_view(_view_script, BCampaignState.SCREEN_MAP):
		_keep_map(view)
	elif carried:
		for c in view.get_children():
			if c is GlassScrim:
				(c as GlassScrim).visible = false  # it darkened the room for reading: the things stay there, the dark does not
		stage.passage.carry(view)
	else:
		BView.bury(view)
	view = null
	_view_script = null
	_show_card()


## The frame keeps the mouse off the street only while a page is in it.
func _frame_takes_mouse() -> void:
	_body.mouse_filter = Control.MOUSE_FILTER_STOP if _body.get_child_count() > 0 else Control.MOUSE_FILTER_IGNORE


## A page under the bar, or (not `under`) one that has the whole picture, as every page of a netrun and of its end has.
func _frame_page(under: bool) -> void:
	hud.visible = under and not _barless()
	fit_under_bar(_body, hud.visible)
	_show_card()


## In a netrun the runner's card stands for the bar; over its end lies the city's own; a campaign that has not begun has nothing to count.
func _barless() -> bool:
	return gs.c.street != null or ending.stage != null or gs.c.screen == BCampaignState.SCREEN_OPS


## The name of who is on the street; "" when nobody is.
func _runner_name() -> String:
	var runner := gs.c.op(gs.c.street.op) if gs.c.street != null else null
	return runner.cs if runner != null else ""


## A fight's page has its own at the same place, but only when all of it is there: until then this one stays, or it would blink.
func _show_card() -> void:
	card.visible = gs.c.street != null and gs.c.screen != BCampaignState.SCREEN_END and ending.stage == null and (not view is FwFightScreen or _card_waits) and not view is BCityPage


func _runner_goes(_site: int, person: int) -> void:
	var round := (view as BCityPage).round
	if round.stand_of.is_valid() and round.view.hand.photos.size() > person and person >= 0:
		_goes = RunnerGoesDown.start(self, round.view.hand.photos[person], round.view.world(), round.stand_of.call(), card.panel_rect())
		(view as BCityPage).in_street.connect(func() -> void:
			if is_instance_valid(_goes):
				_goes.land(), CONNECT_ONE_SHOT)


## The bar comes and goes with the street's page.
func _on_stage_ui(k: float) -> void:
	hud.modulate.a = k
	if _card_waits and k >= 1.0:  # the fight's page is whole
		_card_waits = false
		_show_card()


## FWB32: the --takeover flag on a new campaign (before its first street); `--fw` and no flag keep the shipped four-wedge.
func _fw_switch(g: BCampaignSession) -> void:
	if takeover_flag and g != null:
		g.netrun_fight = FwSeamConfigData.FIGHT_TAKEOVER


## FWB36: a new campaign opens its first street with the guided fight (FwSeamConfigData.guided_first; four-wedge only, never Takeover).
func _guided_switch(g: BCampaignSession) -> void:
	var seam: FwSeamConfigData = FwSeamConfigData.shipped()
	g.guided_first = seam != null and seam.guided_first == 1 and g.fw_perks()


## FWB9: the four-wedge fight scene for the street fight on screen, bound to the session's fight; its moves come back as intents.
func _show_fw() -> void:
	if view == null or not is_instance_valid(view) or view.get_meta("mounted", "") != FW_MOUNT:
		if view != null:
			BView.bury(view)
		view = (_res(FW_FIGHT_PATH) as PackedScene).instantiate()
		view.set("bound", true)
		view.set_meta("mounted", FW_MOUNT)
		_body.add_child(view)
		_view_script = null
		view.connect("intent", func(m: String) -> void: apply_intent(m))
	view.call("bind", gs.ss.fw.state, gs.ss.fw.content)
	(view as FwFightScreen).view.show_name(_runner_name())


## The end of the campaign, over the city.
func _show_end() -> void:
	_ground.hide()
	if view is BEndPage:
		return
	_drop_street_bg()
	if view != null:
		BView.bury(view)
	var end := BEndPage.new()
	view = end
	_view_script = null
	_body.add_child(end)
	end.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end.title_pressed.connect(_to_title)
	end.new_pressed.connect(_next_campaign)
	end.is_up.connect(stage.leave)
	end.is_up.connect(ending.let_go)
	end.setup(gs, last.hand_over())
	if ending.stage != null:
		end.view.take_over(ending.hand_over(stage))


## Mounts S8b's standalone screen `scene` for session screen `screen` (see `mounts`).
func mount_screen(screen: String, scene: PackedScene) -> void:
	mounts[screen] = scene
	if gs != null and gs.c.screen == screen:
		refresh()


func _show_mounted(screen: String) -> void:
	var mv: Variant = mounts[screen]
	var scene: PackedScene = _res(mv) as PackedScene if mv is String else mv as PackedScene
	if _view_script != null or view == null or view.get_meta("mounted", "") != screen:
		if view != null:
			BView.bury(view)
		view = scene.instantiate()
		view.set_meta("mounted", screen)
		_body.add_child(view)
		_view_script = null
		if view.has_signal("intent"):
			view.connect("intent", func(m: String) -> void: apply_intent(m))
		if view.has_signal("closed"):
			view.connect("closed", show_title if screen == BCampaignState.SCREEN_END else refresh)
		if view.has_signal("new_campaign"):
			view.connect("new_campaign", new_campaign)
		if view.has_signal("menu_requested"):
			view.connect("menu_requested", toggle_menu)
	if view.has_method("setup"):
		view.call("setup", gs)


## Opens HQ, the table of notebooks (HqTable), over the whole of the shown screen; its moves go through the session and
## come back to it as `show_result`; it closes on Esc or when a move leaves the map (a raid opened, say).
func open_hq() -> void:
	if gs == null:
		return
	_close_overlay()
	var hq := (_res(HQ_PATH) as GDScript).new() as Control
	hq.name = "HqOverlay"
	hq.call("setup", gs)
	hq.set_meta("whole_screen", true)
	_open_overlay(hq, false)
	if view is BCityPage:
		(_res(ROOT_WAY_PATH) as GDScript).call("over", hq, (view as BCityPage).round.view)
	hq.connect("intent", func(m: String) -> void:
		var sc: String = gs.c.screen
		var r: Dictionary = apply_intent(m)
		if overlay != hq:
			return
		if gs.c.screen != sc:
			_close_overlay()
		else:
			hq.call("show_result", m, r))
	hq.connect("closed", _close_overlay)


## The HQ tab and its key on the city: the table comes, and goes when it is there.
func _toggle_table() -> void:
	if overlay != null and overlay.has_meta("whole_screen"):
		_close_overlay()
	else:
		open_hq()


## The city map's MARKET door: HQ, with WAR CHEST taken up and open at its ARMORY.
func open_market() -> void:
	open_hq()
	if overlay != null:
		overlay.call("to_market")  # by name: this script is loaded before the screens' looks are


## SC1: opens the ARCHIVE over the shown screen; for BWorkshopScreen.TAB_WEAPONS the ARMORY of HQ. Its moves go through the session and come back to it as
## `show_result`; a sibling tab opens that screen, the DEFENSE door the HQ upgrades (`open_hq`), ESC closes; a move that
## leaves the screen (a raid called, say) closes it.
func open_workshop(tab: String) -> void:
	if gs == null:
		return
	if tab == BWorkshopScreen.TAB_WEAPONS:
		open_market()
		return
	_close_overlay()
	var sc: Script = _res(DOSSIER_PATH) as Script
	var ws: BWorkshopScreen = sc.new()
	ws.name = "WorkshopOverlay"
	_open_overlay(ws)
	ws.setup(gs)
	ws.intent.connect(func(m: String) -> void:
		var s0: String = gs.c.screen
		var r: Dictionary = apply_intent(m)
		if overlay != ws:
			return
		if gs.c.screen != s0:
			_close_overlay()
		else:
			ws.show_result(m, r))
	ws.closed.connect(_close_overlay)
	ws.tab_requested.connect(open_workshop)
	ws.defense_requested.connect(open_hq)


## PAUSE, and away with it again when it is open.
func toggle_menu() -> void:
	WorldPanels.layer().toggle(&"pause")


## PAUSE (WorldPanels): the tab in the bar, Esc, and whoever asks here.
func open_menu() -> void:
	WorldPanels.layer().open(&"pause")


func _open_overlay(c: Control, under_bar: bool = true) -> void:
	overlay = c
	if view is BCityPage:
		(view as BCityPage).hears(false)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	fit_under_bar(c, under_bar and not _barless())  # HUD1: the HQ screens lay out under the HUD bar
	move_child(c, _log_panel.get_index())
	_to_city_sign()


func _close_overlay() -> void:
	if overlay != null:
		BView.bury(overlay)
		overlay = null
		if view is BCityPage:
			(view as BCityPage).hears(true)
		refresh()


func _refresh_log() -> void:
	if gs == null or not _log_panel.visible:
		return
	var lines: PackedStringArray = []
	for e in gs.log.slice(maxi(0, gs.log.size() - LOG_ROWS)):
		lines.append(JSON.stringify(e))
	_log_text.text = "\n".join(lines)


func _set_view(sc: Script) -> void:
	if view != null:
		if _is_view(_view_script, BCampaignState.SCREEN_MAP) and gs != null:
			_keep_map(view)
		else:
			BView.bury(view)
	if _is_view(sc, BCampaignState.SCREEN_MAP) and _take_kept_map():
		_view_script = sc
		return
	view = sc.new()
	view.name = "View"
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_body.add_child(view)
	_view_script = sc
	if view.has_signal("intent"):
		view.connect("intent", func(m: String) -> void: apply_intent(m))
		if view.has_signal("refused"):
			view.connect("refused", show_refusal)
		if view.has_signal("hq_requested"):
			view.connect("hq_requested", open_hq)
		if view.has_signal("workshop_requested"):
			view.connect("workshop_requested", open_market.unbind(1))
		if view is BCityPage:
			(view as BCityPage).network_requested.connect(open_network)
			(view as BCityPage).raid_requested.connect(func() -> void:
				_panel_place.hq = Callable()  # no table and no MARKET over a raid: its HQ tab is the page of the notebook
				(view as BCityPage).play_raid())
			(view as BCityPage).raid_done.connect(refresh)
			(view as BCityPage).in_street.connect(refresh)
			(view as BCityPage).round.sent.connect(_runner_goes)
			(view as BCityPage).telling.connect(func(on: bool) -> void:
				if on:
					WorldPanels.left(self)  # PAUSE, HQ and CREW come when the news are told
				else:
					_tell_panels())
		if view.has_signal("restart_requested"):
			view.connect("restart_requested", restart)




# ---------------------------------------------------------------- art lane B: the street under a room's screens (T1 - T5)

## Art lane B (transitions v6, B-107): the screen flow of a netrun on the real screens. Returns true when it has shown the screen
## itself. Headless (no city drawn) none of this runs and the screens change at once.
## - T1 (map to street): the jack's map side over the map (BJackRun), the street switched in under its frozen frame; the dive,
##   REVEAL, MARK and ZOOM play on the street (CityZoomToRun, BStreetMotion K_ENTRY).
## - T2 / T3 (street to a room's screen): the street view stays under it (`street_bg`); its camera moves into the room's combat
##   pose; the room's screen shows when the move lands, a fight's board built by the bits out of the room (BRoomFx).
## - Fight to reward: only the wheel breaks to bits into the room; the room turns our colour (won) or flickers (lost); the reward
##   page blooms from the room, the loss page rises as bits and types on.
## - T4 (back on the street): the page goes back into the room (each reward as bits to the purse and the deck), then the move back.
## - T5 (the street left from a room: a lost room or the street over): the page goes, the move back (lost: held on the room while
##   its wall goes up), the jack-out's street side backwards, the select hold, then the map under the jack's map side.
func _street_flow(sc: Script) -> bool:
	var c: BCampaignState = gs.c
	if jacking:
		return true  # the jack-in holds the map until its switch shows the street
	if street_bg == null:
		if c.screen == BCampaignState.SCREEN_NETRUN and c.street != null and _is_view(_view_script, BCampaignState.SCREEN_MAP) \
				and view != null and CityView3D.can_render() and BStreetMotion.animates():
			_jack_in(sc)
			return true
		if not ROOM_SCREENS.has(c.screen) or c.street == null or view == null or not view.has_method("can_dock") \
				or not bool(view.call("can_dock")):
			return false
		street_bg = view
		view = null
		_view_script = null
		_set_view(sc)
		view.set_meta(&"room_behind", true)  # PCN2: the fight's backdrop keeps the entered room readable on the right
		(view as BView).refresh(gs)
		var room_view: Control = view
		room_view.visible = false
		var mo: BStreetMotion = street_bg.get("motion")
		var show_room := func(_k: StringName) -> void:
			if not is_instance_valid(room_view):
				return
			room_view.visible = true
			if street_bg != null and street_bg.has_method("set_under_room"):
				street_bg.call("set_under_room", true)  # PERF5g
			# PCN2 NR13: the wheel un-dissolves from the center out, the rim fills, the notebook rises and flips, SEND IT slaps
			# (BFightCine); a press during the camera move lands it all at once
			if room_view.has_method("play_enter"):
				room_view.call("play_enter", fx.skipped)
		mo.finished.connect(show_room, CONNECT_ONE_SHOT)
		mo.play(CityZoomMotion.K_T2, c.street.cur)
		var wc0: Dictionary = _wheel_of(room_view)
		if not wc0.is_empty() and BStreetMotion.animates():
			# PCN2 NR13: the room sticker's bits fly to the wheel center while the camera moves into the room
			# (the room's sticker, slapped on at the jack-in, is what dissolves into them)
			var sp: Vector2 = street_bg.call("dissolve_room_sticker", c.street.cur) if street_bg.has_method("dissolve_room_sticker") else Vector2.INF
			# POLISH1 M12: the lambda holds weak refs, never the nodes: a lambda whose captured node was freed errors on every call
			var bg_w: WeakRef = weakref(street_bg)
			var fx_w: WeakRef = weakref(fx)
			var from_fn := func() -> Vector2:
				# the street view is gone when a fast driver / skip leaves the screen mid-flight: fall back to the room's centre
				var bg_ref: Control = bg_w.get_ref() as Control
				var fx_ref: Control = fx_w.get_ref() as Control
				if not sp.is_finite() or bg_ref == null or fx_ref == null:
					return _room_px()
				return sp + bg_ref.global_position - fx_ref.global_position
			fx.fly(from_fn, wc0["c"])
		return true
	var bmo: BStreetMotion = street_bg.get("motion")
	if ROOM_SCREENS.has(c.screen):
		if sc == _view_script or c.screen != BCampaignState.SCREEN_REWARD or _wheel_of(view).is_empty():
			return false  # the next room screen over the same street (a shop's or a terminal's own pages)
		# the fight's end: only the wheel to bits into the room, the room's colour, then the reward or the loss page
		var board: Control = view
		var wc2: Dictionary = _wheel_of(board)
		view = null
		_view_script = null
		_set_view(sc)
		(view as BView).refresh(gs)
		var won: bool = c.offer == null or c.offer.kind != StreetOfferState.K_LOST
		var at: Vector2 = _room_px()
		fx.wheel_out(wc2["c"], wc2["r0"], wc2["r1"], at, board)
		bmo.play(CityZoomMotion.K_WON if won else CityZoomMotion.K_LOSE)
		if won:
			fx.rise(view)  # PCN2 CB27: the reward notebook rises from the bottom
		else:
			fx.loss_page(view)
		return true
	var bg: Control = street_bg
	var at2: Vector2 = _room_px()
	if bg.has_method("set_under_room"):
		bg.call("set_under_room", false)  # PERF5g: the street's camera moves back: full rate
	street_bg = null
	var page: Control = view if view != bg else null
	# the rewards fly off a won fight's page, and off any page that names its own (SC3: the TERMINAL's implant or upgrade to
	# the deck); a shop's page just goes back into the room
	var targets: Array[Vector2] = []
	var sources: Array[Vector2] = []
	if page != null and (bmo.mode == CityZoomMotion.Mode.COMBAT_WON or page.has_method("reward_flights")):
		_reward_flights(page, targets, sources)
	view = bg
	if c.screen == BCampaignState.SCREEN_NETRUN and c.street != null:
		_view_script = sc
		(view as BView).refresh(gs)
		var bmo_w: WeakRef = weakref(bmo)  # POLISH1 M12: weak refs, never the freed node (a lambda with a freed capture errors on call)
		var back := func() -> void:
			var bmo_ref: BStreetMotion = bmo_w.get_ref() as BStreetMotion  # null when the street was left before the flight ended
			if bmo_ref != null:
				bmo_ref.play(CityZoomMotion.K_T4, bmo_ref.room)
		if page != null:
			fx.close_page(page, at2, targets, back, sources)
		else:
			back.call()
		return true
	# T5: the street is left from a room
	_view_script = null
	var lost: bool = not c.last.is_empty() and int(c.last.get("node", -1)) == bmo.room and String(c.last.get("outcome", "")) == "lost"
	var link: Dictionary = BJackRun.link_for(c, "")
	var bg_w: WeakRef = weakref(bg)  # POLISH1 M12: weak refs (see above)
	var bmo_w2: WeakRef = weakref(bmo)
	var leave := func() -> void:
		var bg_ref: Control = bg_w.get_ref() as Control
		var bmo_ref: BStreetMotion = bmo_w2.get_ref() as BStreetMotion
		if bg_ref != null and bmo_ref != null:
			_leave_street(bg_ref, bmo_ref, lost, link)
	if page != null:
		fx.close_page(page, at2, targets, leave, sources)
	else:
		leave.call()
	return true


## T4 / T5 after the page has gone: the move back (lost: the lost room's wall goes up), the jack-out's street side, the select hold,
## then the map under the jack's map side.
func _leave_street(bg: Control, bmo: BStreetMotion, lost: bool, link: Dictionary) -> void:
	if view != bg:
		return
	var exit := func(_k: StringName) -> void:
		if view != bg:
			return
		# PCN1 (NR14 beats 1-3): the pen wipes, the walls seal with rising bits, the plate breaks back into the 3D street; a press
		# there lands the rest of the jack-out at once (one press, one end state)
		var skip: bool = false
		if bg.has_method("depart"):
			skip = await bg.call("depart")
		if view != bg:
			return
		var to_map := func(_k2: StringName) -> void:
			if view != bg:
				return
			var hold_s: float = Motion.seconds_live(&"entry_select_hold") if BStreetMotion.animates() and not skip else 0.0
			if hold_s > 0.0:
				await get_tree().create_timer(hold_s).timeout
			if view != bg:
				return
			var sw := func() -> void:
				if view == bg:
					refresh()
				else:
					_pz_detach()
			jack.jack_out(sw, func() -> Control: return view, skip)
		bmo.finished.connect(to_map, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		if not skip:
			_pz_map_under(bg)
		var from_wide: bool = bmo.mode == CityZoomMotion.Mode.WIDE
		bmo.play(CityZoomMotion.K_EXIT)
		if skip:
			bmo.complete_motion()
		elif from_wide and bg.has_method("plate_hidden") and bool(bg.call("plate_hidden")) and bmo.kind == CityZoomMotion.K_EXIT:
			# PCN1: the departure has sealed the walls already, and from the street wide the zoom-out beat stands still: the exit's
			# street side starts at its dive back (the jack-in's zoom reversed)
			var xb: PackedFloat32Array = CityZoomMotion.exit_beats(CityView3D.CONFIG)
			bmo.seek(xb[0] + xb[1] + xb[2])
		if bmo.kind != CityZoomMotion.K_EXIT and bmo.mode != CityZoomMotion.Mode.AWAY:
			# the street could not play the exit (no framing yet): straight on
			if bmo.finished.is_connected(to_map):
				bmo.finished.disconnect(to_map)
			to_map.call(&"")
	bmo.finished.connect(exit, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	var back: StringName = CityZoomMotion.K_T4_LOST if lost else CityZoomMotion.K_T4
	bmo.play(back, bmo.room)
	if bmo.kind != back and bmo.mode != CityZoomMotion.to_mode(back):
		# the street could not play the move back (no room framed, e.g. the street ended on the street): straight on, or the
		# street would stay up over a campaign that has already left it
		if bmo.finished.is_connected(exit):
			bmo.finished.disconnect(exit)
		exit.call(&"")


## T1: the jack's map side over the map, the street shown under its frozen frame (the switch waits, capped, until the street's city
## is drawn and its dive has begun).
func _jack_in(sc: Script) -> void:
	jacking = true
	if view != null and view.has_method("hold_city_build"):
		view.call("hold_city_build", true)  # PERF6
	var wmap0: WeakRef = weakref(view)  # weak: a screen change while the dive plays frees the map (a captured freed node logs an error)
	var sw := func() -> void:
		var map0: Control = wmap0.get_ref() as Control
		jacking = false
		if view != null and is_instance_valid(view) and view.has_method("hold_city_build"):
			view.call("hold_city_build", false)  # PERF6
		var mcam: CityIsoCamera = _pz_map_cam(map0)
		_set_view(sc)
		if mcam != null and view.has_method("set_map_cam"):
			view.call("set_map_cam", mcam)  # PZ1: the dive starts on the map's own live camera
		(view as BView).refresh(gs)
		if mcam != null and map0 != null and _kept_map == map0 and map0.get_parent() == null:
			_body.add_child(map0)  # PZ1: the map's picture over the dive's first stretch, then out of the tree again (map_released)
			jack.map_over(map0, view, true)
		var v: Control = view
		for i in JACK_WAIT_FRAMES:
			if not is_instance_valid(v) or view != v or not v.has_method("city_built"):
				break
			if bool(v.call("zooming")) or bool(v.call("look_3d")):
				break
			await get_tree().process_frame
	var map: Control = view
	jack.jack_in(self, gs.c.street.site_id if gs.c.street != null else "", map, sw)


## PZ1: the live camera of map view `m` for the jack's dive (null: no map camera, PZ1 off, or nothing animates).
func _pz_map_cam(m: Control) -> CityIsoCamera:
	if not CityView3D.CONFIG.zr_pz_on or not BStreetMotion.animates() or m == null or not is_instance_valid(m) \
			or not m.has_method("jack_follow"):
		return null
	var c: Variant = m.get("cam")
	return (c as CityIsoCamera).copy() if c is CityIsoCamera else null


## PZ1 (jack-out): the kept map goes back in the tree over the street `bg`, unseen, laid out for the campaign as it is now
## (the camera it will show), and the street's dive back lands on that camera while the map's picture comes in over its last
## stretch (BJackRun.map_over). Nothing when no map is kept (a jump start into the street: the PCN1 city pose and fade).
func _pz_map_under(bg: Control) -> void:
	var m: Control = _kept_map
	if m == null or not is_instance_valid(m) or _pz_map_cam(m) == null or not bg.has_method("set_map_cam") \
			or _kept_map_seed != gs.c.city_seed or gs.c.screen != BCampaignState.SCREEN_MAP:
		return
	if m.get_parent() == null:
		_body.add_child(m)
	_body.move_child(m, -1)
	m.call("jack_picture", 0.0)
	(m as BView).refresh(gs)
	m.call("jack_chrome", 0.0)
	bg.call("set_map_cam", _pz_map_cam(m))
	jack.map_over(m, bg, false)


## PZ1: the map that lay over the jack's dive goes back to itself and, while it is only kept (not the view), out of the tree.
func _pz_detach() -> void:
	jack.map_release()
	if _kept_map != null and is_instance_valid(_kept_map) and _kept_map != view and _kept_map.get_parent() != null:
		_kept_map.get_parent().remove_child(_kept_map)


## The fight screen `v`'s wheel in the overlay's px ({c, r0, r1}); {} for a screen with no wheel.
func _wheel_of(v: Control) -> Dictionary:
	if v == null or not is_instance_valid(v) or not _is_view(v.get_script() as Script, BCampaignState.SCREEN_FIGHT):
		return {}
	var k: Dictionary = (v.get_script() as Script).get_script_constant_map()
	return {"c": v.global_position - fx.global_position + (k["CENTER"] as Vector2), "r0": float(k["R_IN"]), "r1": float(k["R_OUT"])}


## The chosen room's centre in the overlay's px (the middle of the body when unknown).
func _room_px() -> Vector2:
	var bg: Control = street_bg if street_bg != null else view
	var mo: BStreetMotion = bg.get("motion") if bg != null and is_instance_valid(bg) else null
	if mo != null:
		var p: Vector2 = mo.room_px(mo.room, bg.size)
		if p.is_finite():
			return p + bg.global_position - fx.global_position
	return _body.global_position - fx.global_position + _body.size * _body.scale * 0.5


## Where the rewards land (v6 W6): the purse in the top bar, the deck at the bottom of the screen (overlay px).
func _reward_targets() -> Array[Vector2]:
	var at: Vector2 = card.money_rect().get_center() if card.visible else hud.stats.icon_point(&"banked")
	var purse: Vector2 = (at if at != Vector2.INF else hud.global_position) - fx.global_position
	var deck: Vector2 = Vector2(fx.size.x * 0.5, fx.size.y)
	return [purse, deck]


## The seam with the reward screens (build SC3): a reward page may answer `reward_flights() -> Array[Dictionary]`, one entry per
## reward taken: {"from": Vector2 (global px of the item on the page), "to": "purse" or "deck"}; each streams its bits from there.
## Without it: one stream from the page's middle to each of the purse and the deck. Fills `targets` and `sources` (overlay px).
func _reward_flights(page: Control, targets: Array[Vector2], sources: Array[Vector2]) -> void:
	var ends: Array[Vector2] = _reward_targets()
	if not page.has_method("reward_flights"):
		targets.append_array(ends)
		return
	for f: Dictionary in page.call("reward_flights"):
		sources.append((f.get("from", Vector2.ZERO) as Vector2) - fx.global_position)
		targets.append(ends[0] if String(f.get("to", "")) == "purse" else ends[1])


## PERF1: the map view kept out of the tree while another screen shows (its 3D city took ~14 s to build again after every
## netrun); `_kept_map_seed` is the city seed it draws.
var _kept_map: Control = null
var _kept_map_seed: int = 0


func _keep_map(v: Control) -> void:
	if _kept_map != null and _kept_map != v and is_instance_valid(_kept_map):
		BView.bury(_kept_map)
	if v.get_parent() != null:
		v.get_parent().remove_child(v)
	_kept_map = v
	_kept_map_seed = gs.c.city_seed


## Puts the kept map view back as the view when it draws this campaign's city (true); a kept map of another city is let go.
func _take_kept_map() -> bool:
	if _kept_map == null or not is_instance_valid(_kept_map):
		_kept_map = null
		return false
	if gs == null or _kept_map_seed != gs.c.city_seed:
		BView.bury(_kept_map)
		_kept_map = null
		return false
	view = _kept_map
	_kept_map = null
	jack.map_release()
	if view.get_parent() == _body:
		_body.move_child(view, -1)  # PZ1: it already lies over the dive back's last stretch: shown where it is, no re-entry
	else:
		if view.get_parent() != null:
			view.get_parent().remove_child(view)
		_body.add_child(view)
	return true


## Art lane B: lets go of the street kept under a room's screen (a new or loaded campaign, the title, a mounted screen).
func _drop_street_bg() -> void:
	jacking = false
	if jack != null:
		_pz_detach()
	if fx != null:
		fx.complete_motion()
	if street_bg != null:
		BView.bury(street_bg)
		street_bg = null
