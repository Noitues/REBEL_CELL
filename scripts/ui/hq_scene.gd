extends Control
## HQ scene: start screen (seed, ICE, home server, profile), HQ (roster, recruit, station,
## boosts, unlocks, Rank 3 segment swaps, Armory, story, pending raids), City Grid (Site
## status and actions, node install with unlock gating, upgrades), raid setup with exact
## projection, the raid playout with speed controls, the summary, campaign end. Every
## action goes through RunManager and CampaignRules; the scene only displays state.

## H24 S3/S4: the words in these constants are translation keys (the "# TR" marker exports
## them), translated where they are shown; every panel shows its words as given
## (TextDb.shown_as_given), translated once where it is built.
const STATUS_NAMES := {GridState.SiteStatus.CORPORATE: "corporate", GridState.SiteStatus.CLEARED: "cleared", # TR
	GridState.SiteStatus.CLAIMED: "claimed", GridState.SiteStatus.TAKEN: "TAKEN"} # TR

## Screen numbers on the HUD strip, by panel name (STYLE_GUIDE 4, "Neon city"); the
## titles are `screen_title`.
const SCREEN_NUMBERS := {"start": "00", "hq": "01", "raid": "03", "raid_playout": "03", "raid_summary": "03", "raid_tide": "03"}

## The home server's name on the Grid, the raid map and the orders (never its id).
const HOME_LABEL := "HOME SERVER" # TR
## Event types that pop a toast (H20: the log strip is optional): refusals in pink,
## news in acid.
const TOAST_WARN_EVENTS: Array[String] = ["refused", "deploy_failed", "undock_failed"]
const TOAST_NEWS_EVENTS: Array[String] = ["unlocked"]
## Glyphs for Site objectives and facts on badges (the map uses the same).
const GLYPH_EXPLOIT := "◈"
const GLYPH_HEAT := "❄"
const GLYPH_CENTRAL_SERVER := "✦"
const GLYPH_HOME := "⌂"
const GLYPH_NODE := "⬡"
const GLYPH_RULE := "!"
const GLYPH_UPGRADE := "▲"
const GLYPH_GUARD := "☻"
## Raid setup: the projection stamp's side and a node's target button width (px).
const PROJECTION_STAMP := 124.0
## The pause menu's least top (px); it opens under the subtitle band.
const PAUSE_TOP := 100.0
## How much of the text scale the forecast stamp's size follows.
const PROJECTION_FOLLOW := 0.3
## The forecast stamp's words (H22 #9): a caption over the verdict.
## A-076 A1: the chip's what-if lines.
const CHIP_HOME := "HOME %d → %d (%s)" # TR
const CHIP_DOWN := "%d DOWN" # TR
const CHIP_TAKEN := "%d TAKEN" # TR
const CHIP_HEAT := "HEAT %s" # TR
const CHIP_SCHEMATICS := "SCHEMATICS %s" # TR
const CHIP_INFECTED := "INFECTED %d%% → %d%%" # TR
const FORECAST_CAPTION := "IF THE RAID\nRUNS NOW:" # TR
## ANIM-5: the playout's forecast stamp, resolved: the caption over the real verdict.
const RESULT_CAPTION := "RAID\nRESULT:" # TR
const PLAYING_CAPTION := "RAID\nIN PROGRESS:" # TR
const PLAYING_WORD := "..." # TR
## The raid setup's big button (H24 S14: "RUN THE RAID" read like attacking).
const START_DEFENSE := "START DEFENSE" # TR
## B3 (review Q10, round 40 `raid_view_v3` / round 44 `raid_setup.png`): the raid setup's yellow
## title sticker (the DEFENCE hand is open; the HQ idle page keeps no title).
const RAID_SETUP_TITLE := "RAID SETUP" # TR
## Words the screens translate that sit in the core's data (H24 S1: exported by the "# TR"
## marker): run kinds, raid outcomes, Exploit types and rule modifier names.
const RUN_KIND_WORDS := ["netrun", "patrol", "reclaim", "boss"] # TR
const OUTCOME_WORDS := ["HOLDS", "DOWN", "TAKEN", "PASSED"] # TR
## ART-6 3A: the home server's label outcome when it falls (shown_outcome; RaidVerdict.BREACHED's word).
const OUTCOME_BREACHED := "breached"
const EXPLOIT_WORDS := ["Intel", "Breach", "Virus"] # TR
const MODIFIER_WORDS := ["Heat Gain", "Heat Sink", "Heat Objective Sites", "Elite Frequency", "Cycle Price", "Shop Stock", # TR
	"Raid Strength", "Raid Extra Wave", "Enemy Resistance", "Death Heat", "Exploit Heat", "Boss Phase Early", # TR
	"Boss Extra Pointer", "Starting Bug Card", "No First Turn Free Nudge", "Repair Cost", "Taken Raid Strength", # TR
	"Purge Threshold", "Boss Strength"] # TR
const TARGET_BUTTON_WIDTH := 150.0
## The launch button on a Site's card: the same words as the HQ's JACK IN stamp (H21 #21).
const JACK_IN := "JACK IN" # TR
## ART-10 4C: the screen-title stickers (lettering px at 1.0, tilt in degrees).
const TITLE_STICKER_PX := 30.0
const TITLE_STICKER_TILT := -3.0
## What each Site status means (the selected Site card's status badge).
const STATUS_TIPS := {GridState.SiteStatus.CORPORATE: "Corporate: run it to clear it.", # TR
	GridState.SiteStatus.CLEARED: "Cleared: claim it to build a node of your network.", # TR
	GridState.SiteStatus.CLAIMED: "Claimed: part of your network; it defends in raids.", # TR
	GridState.SiteStatus.TAKEN: "TAKEN by a raid: run it again to take it back."} # TR

var _status: Label
## Top strip: screen title and the status line (`_status`).
var hud: HudBar
## The subtitles' band under the top bar (H21 #11).
var subtitle_strip: SubtitleStrip
## "More below" at the foot of a page that scrolls on (H21 #15).
var more_hint: ScrollHint
var _panel_host: PanelContainer
## B9: the bar under the page that pins START at big text; the text scale it pins from.
var _start_bar: HBoxContainer = null
const START_PIN_FROM := 2.0
## B5: the kit's CRT glass behind the page host (shown on glass pages).
var _panel_glass: CrtTerminalPanel = null
var _log: RichTextLabel
var _panel: Control = null
var panel_name: String = ""
var background: CyberdeckBackground
var wireframe: WireframeBackground
## B1a (review D19, section d): the world's darkening under the UI, the panels' shadows and the
## light spill (UiScrimPools), over the city and under every page.
var scrim: UiScrimPools
var playout: RaidPlayoutPanel = null
## The raid setup's map key (placed clear of the nodes).
var raid_legend: MapLegend = null
## The Grid map's key, on the map (H23 #3), and the passes fitting the map so far.
var grid_legend: MapLegend = null
## ART-5 5a: the Grid's player camera on the 3D city (wheel, drag, WASD, the pad's right
## stick) and its minimap terminal (on the map's foot, left of the key); freed with the page.
var grid_controls: CityGridControls = null
var grid_minimap: CityMinimap = null
## ART-5 5e: the Grid map's off-screen TARGET arrow (null off the Grid or headless 2D).
var grid_target: TargetEdgeMarker = null
## Leans shorter than this (screen px) are not worth a new frame.
const GRID_LEAN_MIN := 1.0
## The map drawn on the city (Grid, raids); freed when another panel opens.
var city_overlay: CityMapOverlay = null
var _settings_panel: PauseMenu = null
var _last_warned_raid: String = ""
## Site picked on the Grid map (its card and actions show in the side column) or the
## raid target node.
var selected_site: StringName = &""
## Operative picked on a dossier: VIEW LOADOUT and the Daemon tray show them.
var selected_operative: StringName = &""
## Pad button prompts at the foot of the screen (H23 S11).
var pad_prompts: PadPrompts
## ANIM-4: the page's prompts (restored when a carry ends).
var _page_prompts: Array = []
## ANIM-4: drag and drop on the HQ, the Grid and the raid setup (DropLayer).
var drops: DropLayer
## ANIM-4: the Grid's JACK IN (a drop target).
var _jack_button: Button = null
## ANIM-4: pages whose items the pick-up key takes (the pad prompt names it).
const DRAG_PANELS: Array[String] = ["hq", "raid"]
## Whether the last page entered a new panel (its entrance plays) or rebuilt the same one.
var entering: bool = false


func _ready() -> void:
	UiTheme.apply(self)
	MotionSkip.register(self)  # ANIM-R6 C13: the page's pops complete with every other motion
	# Capture variants (ANIM-6): --demo-set / --demo-speed tune a copy of the motion table.
	MotionDemo.apply_args()
	# Subtitles sit in the top band, clear of every control on these screens (H20).
	Dialogue.dock_default()
	_prewarm_for_jack_in()
	_build_ui()
	var args := OS.get_cmdline_user_args()
	for a in args:
		# Design review: portrait and slice-icon styles.
		if a.begins_with("--demo-portrait="):
			PortraitArt.style = int(a.trim_prefix("--demo-portrait="))
		elif a.begins_with("--demo-iconstyle="):
			SliceIcon.style = int(a.trim_prefix("--demo-iconstyle="))
		elif a.begins_with("--demo-text-scale="):
			# ANIM-R2 R13 captures: the screen at a text size (1.3, 1.6). ANIM-R3 B9: this run
			# only, never saved to the player's settings (like --demo-scale).
			Settings.text_scale = float(a.trim_prefix("--demo-text-scale="))
			Settings.changed.emit()
	# ANIM-R6 C16: the campaign's end page in context (--demo-campaign-end=won|lost).
	for a in args:
		var outcome := demo_end_of(a)
		if outcome >= 0:
			demo_campaign_end(outcome)
			return
	if args.has("--demo-start"):
		RunManager.save_slot = "demo"
		show_start()
		return
	for a in args:
		if a.begins_with("--demo-v2="):
			_demo_v2(a.trim_prefix("--demo-v2="))  # v2 port S7: a v2 campaign's screens for the capture sheets
			return
	if args.has("--demo-hq") or args.has("--demo-grid") or args.has("--demo-raid") or args.has("--demo-playout"):
		# Dev shortcut for screenshots: godot --path . -- --demo-grid (own save slot)
		RunManager.save_slot = "demo"
		new_campaign(1)
		for a in args:
			if a.begins_with("--demo-corp="):
				# Screenshot campaign against another corporation (bypasses Profile unlocks,
				# campaign-only).
				var corp := RunManager.lookup().get_content(StringName(a.trim_prefix("--demo-corp="))) as CorporationData
				if corp != null:
					var home := RunManager.lookup().get_content(RunManager.DEFAULT_HOME) as HomeServerVariantData
					RunManager.corporation = corp
					RunManager.campaign = CampaignRules.new_campaign(corp, RunManager.config(), RunManager.lookup(), 1,
						RunManager.lookup().get_content(RunManager.DEFAULT_CLASS) as ClassData, home.core, 0, home)
					show_hq()
		if args.has("--demo-classes"):
			# Screenshot roster: one operative of every class (bypasses Profile unlocks,
			# campaign-only, never saved to the profile).
			var classes: Array[ClassData] = []
			for id in [&"ghost", &"rigger", &"botnet", &"wrecker", &"phantom", &"overclocker", &"hivemind"]:
				classes.append(RunManager.lookup().get_content(id) as ClassData)
			DemoSetup.roster_of(RunManager.campaign, classes)  # ANIM-R6 C16: views write no state
			show_hq()
		for a in args:
			# ANIM-R2 R1 / R9 profiling: from the HQ page the Grid opens N frames in, the HQ comes
			# back N frames later and the Grid opens again N frames after that (a re-open).
			if a.begins_with("--demo-grid-open="):
				var n := int(a.trim_prefix("--demo-grid-open="))
				MotionDemo.after_frames(self, n, show_grid)
				MotionDemo.after_frames(self, n * 2, show_hq)
				MotionDemo.after_frames(self, n * 3, show_grid)
		if args.has("--demo-grid") or args.has("--demo-raid") or args.has("--demo-playout"):
			var c := RunManager.campaign
			DemoSetup.set_schematics(c, DEMO_SCHEMATICS)
			var grid_data := RunManager.corporation.city_grid
			var first: StringName = grid_data.get_site(grid_data.home_site_id).links[0]
			CampaignRules.on_run_completed(c, RunManager.corporation, RunManager.config(), _demo_run(first))
			CampaignRules.claim(c, RunManager.corporation, RunManager.config(), RunManager.lookup(), first, &"firewall_relay")
			DemoSetup.set_armory(c, DEMO_ARMORY)
			if args.has("--demo-raid") or args.has("--demo-playout"):
				CampaignRules.deploy_asset(c, RunManager.config(), RunManager.lookup(), 0, first)
				show_raid()
				if args.has("--demo-playout"):
					fight_raid()
				for a in args:
					# ANIM-R1 M2 profiling: the setup shows, START DEFENSE is pressed N frames in.
					if a.begins_with("--demo-playout-delay="):
						MotionDemo.after_frames(self, int(a.trim_prefix("--demo-playout-delay=")), fight_raid)
			else:
				for sd in grid_data.sites:
					if sd.objective == RC.SiteObjective.EXPLOIT:
						selected_site = sd.id
						break
				show_grid()
		# ANIM-5 frame capture: `--demo-anim=<id>` plays one motion once the city has baked.
		for a in args:
			if a.begins_with("--demo-anim="):
				_demo_anim.call_deferred(a.trim_prefix("--demo-anim="))
		return
	if RunManager.campaign == null and RunManager.has_save():
		RunManager.resume()
	if RunManager.campaign == null:
		show_start()
	elif RunManager.campaign.is_over():
		show_end()
	elif not RunManager.open_due_venue_event():  # EV-02 hosts: an HQ_VIEW event owed after a netrun waits here
		show_hq()


## v2 port S7 capture shortcut (`--demo-v2=hq|raid`): a fresh v2 campaign (Waves fights), its HQ, or the story raid's PLAN
## beat on the tide screen (a few claimed districts, the story raid pending). The Waves route and fight are the netrun
## scene's own (`--demo-run --demo-v2`, with `--demo-combat` for the fight). Own save slot.
const DEMO_V2_FRAMES := 60


func _demo_v2(kind: String) -> void:
	RunManager.save_slot = "demo"
	new_campaign(1)
	if kind != "raid":
		return
	var c := RunManager.campaign
	var corp := RunManager.corporation
	var cfg := RunManager.config()
	var ring: Array[StringName] = []
	for l in corp.city_grid.get_site(corp.city_grid.home_site_id).links:
		ring.append(l)
	IdSort.sort_ids(ring)
	for id in ring.slice(0, 3):
		var run := RunState.new()
		run.site_id = id
		CampaignRules.on_run_completed(c, corp, cfg, run)
		CampaignRules.claim(c, corp, cfg, RunManager.lookup(), id, &"relay")
	c.pending_raids.clear()
	# the story raid, as SolaceTideCampaign queues it after the first netruns (demo only: the capture needs it at once)
	c.pending_raids.append({"raid_id": "raid_claim", "source": RC.RaidTriggerSource.STORY, "site_id": "", "corporation": String(c.corporation_id),
		"model": "tide", "cadence": SolaceTideCampaign.REASON_STORY})
	show_hq()
	MotionDemo.after_frames(self, DEMO_V2_FRAMES, _demo_tide_to_plan)


## Steps the tide screen from DECAY / DRAW on to the PLAN beat (capture only).
func _demo_tide_to_plan() -> void:
	if tide_screen == null or not is_instance_valid(tide_screen):
		return
	var tries := 0
	while tide_screen.flow.phase != TideRaidFlow.Phase.PLAN and tries < 4:
		tide_screen.cont()
		tries += 1


# --- Public API (buttons and the integration tests) ---------------------------------------

## Best ICE per corporation (GDD 3.4) and the road to REBEL_CELL.
func ice_records_text() -> String:
	var p := RunManager.profile
	var lookup := RunManager.lookup()
	var parts := PackedStringArray()
	var cleared := 0
	var total := 0
	var need := RunManager.config().rebel_cell_unlock_ice
	var corp_ids := lookup.ids_of_class(&"CorporationData")
	for id in corp_ids:
		var corp := lookup.get_content(id) as CorporationData
		if corp == null or RunManager.is_hibernated(corp.id):
			continue
		if corp.generated_from_profile and not CampaignRules.corporation_available(p, lookup, corp):
			continue
		parts.append("%s %s" % [TextDb.t(corp, "display_name"), HudStats.ice_value(p.best_ice_for(corp.id))])
		if not corp.generated_from_profile:
			total += 1
			if p.best_ice_for(corp.id) >= need:
				cleared += 1
	var tail := (tr("Something opens at ICE %d everywhere (%d/%d).") % [need, cleared, total]) if cleared < total else ""
	return tr("Best ICE: %s. %s") % [", ".join(parts), tail]


## Starts the campaign a share code describes (GAP_ANALYSIS P2 12). Locked choices fall
## back like the start panel (RunManager.new_campaign). Returns false for a bad code.
func start_from_code(code: String) -> bool:
	var d := CampaignCode.decode(code)
	if d.is_empty():
		var refused: Array[Dictionary] = [{"type": "refused", "text": tr("That is not a campaign code.")}]
		_report(refused)
		return false
	new_campaign(int(d["seed"]), int(d["ice"]), d["home"], d["class"], d["corporation"])
	return true


func new_campaign(seed: int, ice: int = 0, home_variant_id: StringName = RunManager.DEFAULT_HOME, class_id: StringName = RunManager.DEFAULT_CLASS, corporation_id: StringName = RunManager.DEFAULT_CORPORATION) -> void:
	RunManager.new_campaign(seed, corporation_id, ice, home_variant_id, class_id)
	# ANIM-R6 D11: the log strip (an Options switch) translates its words.
	_log.append_text("[b]%s[/b] %s\n" % [tr("New campaign"), tr("(seed %d, ICE %d, %s) against %s. Story path: %s.") % [seed, RunManager.campaign.ice_level,
		RunManager.campaign.home_variant_id, TextDb.t(RunManager.corporation, "display_name"), RunManager.campaign.story_path_id]])
	show_hq()


func resume() -> void:
	if RunManager.scene_change_pending():
		return
	if RunManager.resume():
		_log.append_text("[b]%s[/b]\n" % tr("Resumed."))
		if RunManager.has_active_run():
			RunManager.go_to_netrun()
		else:
			show_hq()
	else:
		_log.append_text("[color=orange]%s[/color]\n" % tr("Nothing to resume."))
		notify(tr("Nothing to resume."), true)


## ANIM-R1 M8: whether the screen a jack out lands on is built and framed (Fx keeps its
## cover up until then): a page is on, the city behind it was drawn under the current
## camera (its placement: every map node and label in place), and no map fit or legend
## placement is still waiting for a redraw. ANIM-R2 R1: the city's image is not waited for;
## it fades in over the night sky when its bake lands.
func arrival_ready() -> bool:
	if _panel == null or not is_instance_valid(_panel) or not _panel.is_inside_tree():
		return false
	var city: NeonCity = background.city if background.visible else wireframe.city
	if city != null and city.is_visible_in_tree():
		if not city.camera_settled():
			return false
		if get_tree().process_frame.is_connected(fit_hq_map):
			return false
	return true


## Plan 1 M9: the page that entered under the jack's opaque cover and whether it came back to the HQ.
var _arriving_page: Control = null
var _arriving_back: bool = false


## Plan 1 M9: plays the arriving page's entrance once the jack's cover lifts (see `_set_panel`); a
## page replaced meanwhile (or freed) plays nothing.
func _enter_page_now() -> void:
	var p := _arriving_page
	_arriving_page = null
	if p == null or not is_instance_valid(p) or p != _panel or not p.is_inside_tree():
		return
	PageTransition.enter(p, PageTransition.look_of(p), UiFocus.focus_first.bind(p), -1 if _arriving_back else 1)


func launch(site_id: StringName, operative_id: StringName) -> bool:
	# ANIM-R1 M1: a press during the jack (a second JACK IN) does nothing.
	if RunManager.scene_change_pending() or _jack_starting:
		return false
	var err := RunManager.launch_error(operative_id, site_id)
	if err != "":
		_log.append_text("[color=orange]%s[/color]\n" % err)
		notify(err, true)
		return false
	# ANIM-R3 B1: the run is built (and saved) at the jack's scene switch, under its opaque
	# cover (at once when no jack plays): it took ~45 ms of the cover's first frame.
	if _jack_pressed():
		RenderingServer.frame_post_draw.connect(_jack_on_drawn.bind(RunManager.go_to_netrun.bind(_start_launched.bind(operative_id, site_id), site_id)),
			CONNECT_ONE_SHOT)
		return true
	RunManager.go_to_netrun(_start_launched.bind(operative_id, site_id), site_id)
	return RunManager.netrun != null or RunManager.scene_change_pending()


## F2 B9: JACK IN shows its press state at once. The jack's first frames wait on the netrun scene and the city's loading (the first
## press looked dead for a second): the sticker reads JACKING IN... and the jack starts after that frame was drawn. Scene changes off
## (tests, tools): nothing here, the jack starts at once. True when the start was deferred.
func _jack_pressed() -> bool:
	if not RunManager.scene_switching_enabled or DisplayServer.get_name() == "headless":
		return false  # nothing is drawn headless: the jack starts at once
	_jack_starting = true
	if _jack_button != null and is_instance_valid(_jack_button) and _jack_button is VerbSticker:
		(_jack_button as VerbSticker).set_label(tr(JACKING_IN))
	return true


func _jack_on_drawn(start: Callable) -> void:
	_jack_starting = false
	if is_inside_tree():
		start.call()


const JACKING_IN := "JACKING IN..." # TR
var _jack_starting := false


## ANIM-R3 B1: starts the launched run (RunManager.go_to_netrun calls it at the switch).
func _start_launched(operative_id: StringName, site_id: StringName) -> void:
	var s := RunManager.start_run(operative_id, site_id)
	if s == null:
		return
	_report(s.last_events)
	# H24 S15: the briefing belongs to the run's route (it ends when the player leaves it).
	Dialogue.briefing(RunManager.campaign.corporation_id, site_id, RunManager.campaign.campaign_seed, "route")


func claim(site_id: StringName, node_type_id: StringName) -> void:
	_report(CampaignRules.claim(RunManager.campaign, RunManager.corporation, RunManager.config(), RunManager.lookup(), site_id, node_type_id, RunManager.profile))
	RunManager.autosave()
	show_grid()


func repair(site_id: StringName) -> void:
	_report(CampaignRules.repair(RunManager.campaign, RunManager.config(), RunManager.lookup(), site_id))
	RunManager.autosave()
	show_grid()


func upgrade(site_id: StringName) -> void:
	_report(CampaignRules.upgrade_node(RunManager.campaign, RunManager.config(), RunManager.lookup(), site_id))
	RunManager.autosave()
	show_grid()


func repair_home() -> void:
	_report(CampaignRules.repair_home(RunManager.campaign, RunManager.config()))
	RunManager.autosave()
	show_hq()


func recruit(class_id: StringName = RunManager.DEFAULT_CLASS) -> void:
	var before := RunManager.campaign.roster.size()
	_report(RunManager.recruit(class_id))
	RunManager.autosave()
	show_hq()
	# ANIM-6: the new operative's dossier drops onto the crew with its tape.
	var c := RunManager.campaign
	if c.roster.size() > before and _panel != null:
		var card := _panel.find_child("Crew_%s" % c.roster[c.roster.size() - 1].id, true, false) as Control
		if card != null:
			PageTransition.enter(card, PageTransition.Look.PAPER)


func station(operative_id: StringName, site_id: StringName) -> void:
	_report(CampaignRules.station(RunManager.campaign, RunManager.lookup(), operative_id, site_id))
	RunManager.autosave()
	_refresh_after_crew_move()


func recall(operative_id: StringName) -> void:
	CampaignRules.recall(RunManager.campaign, operative_id)
	RunManager.autosave()
	_refresh_after_crew_move()


## PB-SOL-1 B-07: stationing from the raid setup stays on the setup (its forecast and crew line
## follow); anywhere else it is the HQ page.
func _refresh_after_crew_move() -> void:
	if panel_name == "raid":
		show_raid()
	else:
		show_hq()


func buy_heat_reduction() -> void:
	_report(CampaignRules.buy_heat_reduction(RunManager.campaign, RunManager.config()))
	RunManager.autosave()
	show_hq()


func buy_boost(boost_id: StringName) -> void:
	var spent := RunManager.campaign.schematics
	var button := _market_button("Boost_%s" % boost_id)
	_report(CampaignRules.buy_boost(RunManager.campaign, RunManager.config(), boost_id))
	_stamp_sold(button, spent)
	RunManager.autosave()
	show_hq()


func purchase_unlock(unlock_id: StringName) -> void:
	var spent := RunManager.campaign.schematics
	var button := _market_button("Unlock_%s" % unlock_id)
	_report(CampaignRules.purchase_unlock(RunManager.campaign, RunManager.profile, RunManager.lookup(), unlock_id))
	_stamp_sold(button, spent)
	RunManager.save_profile()
	RunManager.autosave()
	show_hq()


## A Black Market button on the page on screen (null when none).
func _market_button(button_name: String) -> Control:
	return _panel.find_child(button_name, true, false) as Control if _panel != null else null


## ANIM-6: a Black Market buy stamps SOLD where its button was (when Schematics were spent).
func _stamp_sold(button: Control, schematics_before: int) -> void:
	if button != null and RunManager.campaign.schematics < schematics_before:
		FlightFx.stamp_on(self, button, tr("SOLD"))


func swap_segment(operative_id: StringName, index: int, segment_id: StringName) -> void:
	_report(CampaignRules.swap_ring_segment(RunManager.campaign, RunManager.lookup(), operative_id, index, segment_id))
	RunManager.autosave()
	show_hq()


func deploy_asset(armory_index: int, site_id: StringName) -> void:
	# ANIM-R3 B5: the forecast before, so the drop can show what it changed.
	var was := forecast_values()
	var events := CampaignRules.deploy_asset(RunManager.campaign, RunManager.config(), RunManager.lookup(), armory_index, site_id)
	_report(events)
	RunManager.autosave()
	if panel_name == "raid":
		wireframe.hold_camera()  # ANIM-5: the map holds still while the page rebuilds
	show_raid()
	if not events.is_empty() and String(events[0].get("type", "")) != "refused":
		play_asset_drop(site_id, was)


## ANIM-R4 H10: the Sites' clear previews (CampaignRules.clear_preview: a copy of the
## campaign runs each Site's clear; ~4 ms a Site, ~44 ms of the Grid's first frame) kept for
## the campaign state they were worked out for (`_previews_key`: the state's serialised hash),
## worked out ahead on the HQ page a Site a frame, else when the Grid needs them.
var _previews: Dictionary = {}
var _previews_key: int = 0
var _warm_sites: Array[StringName] = []
## The cache key the running warm pass started from (ANIM-R5 P14).
var _warm_key: int = 0
## Campaign hashes worked out (`campaign_key`), for tests (ANIM-R5 P14).
static var campaign_hashes: int = 0


## The campaign state's key for the preview cache (its serialised form's hash).
static func campaign_key(c: CampaignState) -> int:
	if c == null:
		return 0
	campaign_hashes += 1
	return var_to_str(c.to_dict()).hash()


## Drops the cached previews when the campaign changed since they were worked out.
func _sync_previews() -> void:
	var key := campaign_key(RunManager.campaign)
	if key != _previews_key:
		_previews.clear()
		_previews_key = key


## Site `s`'s clear preview for the campaign as it stands (cached: `_sync_previews` first).
func clear_preview_of(s: SiteData) -> Dictionary:
	if not _previews.has(s.id):
		_previews[s.id] = CampaignRules.clear_preview(RunManager.campaign, RunManager.corporation, RunManager.config(), s, RunManager.lookup())
	return _previews[s.id]


## ANIM-R4 H10: works out the open runs' previews ahead, one a frame, while the HQ page shows
## (the Grid opens with them ready). Stops when the page changes.
func _warm_previews() -> void:
	if RunManager.campaign == null:
		return
	_sync_previews()
	_warm_key = _previews_key
	_warm_sites.clear()
	var sites := RunManager.launchable_sites()
	sites.append_array(RunManager.patrol_sites())
	for s in sites:
		if not _previews.has(s.id):
			_warm_sites.append(s.id)
	if not _warm_sites.is_empty() and is_inside_tree() and not get_tree().process_frame.is_connected(_warm_preview_step):
		get_tree().process_frame.connect(_warm_preview_step, CONNECT_ONE_SHOT)


## ANIM-R5 P14: the campaign is hashed once per warm pass (`_warm_previews`), not every frame
## (var_to_str of the whole campaign each frame). A step stops when the cache has been re-keyed
## since (the Grid's `_sync_previews` found the campaign changed); a preview worked out after
## a change the pass did not see is keyed to the old state, which the next sync drops.
func _warm_preview_step() -> void:
	if panel_name != "hq" or RunManager.campaign == null or _warm_sites.is_empty() or not is_inside_tree():
		return
	if _previews_key != _warm_key:
		_warm_sites.clear()
		return
	var sd := CampaignRules.site_data(RunManager.corporation, _warm_sites.pop_front())
	if sd != null:
		clear_preview_of(sd)
	if not _warm_sites.is_empty() and not get_tree().process_frame.is_connected(_warm_preview_step):
		get_tree().process_frame.connect(_warm_preview_step, CONNECT_ONE_SHOT)


## ANIM-R3 B5: the raid forecast's integrity after the raid per node (site id -> int; home
## included); {} with no raid pending.
func forecast_values() -> Dictionary:
	var out := {}
	var projection := RunManager.project_raid() if RunManager.campaign != null else null
	if projection == null:
		return out
	for id in projection.nodes:
		out[String(id)] = int(projection.nodes[id].get("after", 0))
	return out


## ANIM-R3 B5: the forecast numbers that moved since `was` (forecast_values), by Site id:
## [{"site", "from", "to"}].
func forecast_changes(was: Dictionary) -> Array:
	var out: Array = []
	if was.is_empty():
		return out
	var now := forecast_values()
	var ids := now.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		if was.has(id) and int(was[id]) != int(now[id]):
			out.append({"site": StringName(id), "from": int(was[id]), "to": int(now[id])})
	return out


## ANIM-5 (4.14): the asset just deployed on `site_id` drops onto its node with a stamp
## (the hook drag-and-drop deploying calls; the end state at once without motion).
## ANIM-R3 B5: `was` (forecast_values before the change) lets the landing show the forecast
## numbers it changed.
func play_asset_drop(site_id: StringName, was: Dictionary = {}) -> void:
	if city_overlay != null and is_instance_valid(city_overlay):
		# ANIM-R2 R6: it drops once the camera has panned to the page's new frame, and keeps its
		# name under it.
		var placed: Array = RunManager.campaign.grid.site(site_id).get("assets", []) if RunManager.campaign != null else []
		var label := _display(StringName(placed[placed.size() - 1])) if not placed.is_empty() else ""
		var bg := wireframe
		city_overlay.drop_asset(site_id, func() -> bool: return not is_instance_valid(bg) or not bg.camera_easing(), label, forecast_changes(was), threat_road(site_id))


## ANIM-R4 H11b: the road threats take from `site_id` to CORE (the Grid's next hops toward
## home, as the threat routes are drawn): the drop's pulse runs it. [] when there is none.
func threat_road(site_id: StringName) -> Array:
	var c := RunManager.campaign
	if c == null or RunManager.corporation == null:
		return []
	var road: Array = [site_id]
	var cur := site_id
	var guard := 0
	while cur != c.grid.home_site_id and guard < ROAD_HOPS_MAX:
		guard += 1
		cur = c.grid.next_hop(cur, c.grid.home_site_id, RunManager.corporation.city_grid)
		if cur == &"" or road.has(cur):
			return []
		road.append(cur)
	return road if cur == c.grid.home_site_id else []


## The most hops a drop's road to CORE may take (as CityLayout.threat_paths).
const ROAD_HOPS_MAX := 12


func move_asset(from_site: StringName, index: int, to_site: StringName) -> void:
	_report(CampaignRules.move_asset(RunManager.campaign, RunManager.config(), RunManager.lookup(), from_site, index, to_site))
	RunManager.autosave()
	show_raid()


## C9 (W3-RAID): the NO CREW line over START DEFENSE, and the confirm's words.
## RAID-FIX B5: the warning's backing plate padding, and the clear gap above it (px at text 1.0; the focus
## bracket stands 10 px outside the STATION line, so the gap is that plus 8).
const WARN_PLATE_PAD := 4.0
const WARN_PLATE_GAP := 8.0
const NO_CREW_WARNING := "NO CREW STATIONED: %d alive, %d stationed. Nobody will help your nodes." # TR
const CREW_COUNT := "Crew: %d (Stationed: %d)" # TR
const NO_CREW_ASK := "No crew is stationed. Start the defense anyway?" # TR
const NO_CREW_BODY := "Cancel, pick one of your nodes on the map, then press STATION on this raid setup. An unstationed raid hits an unaided network." # TR
## The open START DEFENSE confirm (null when none).
var _defense_confirm: ConfirmDialog = null


## C9 (W3-RAID): START DEFENSE. At 0 crew it asks first (the defense stays allowed: YES runs it);
## otherwise it starts at once. `fight_raid` is the start itself.
func request_start_defense() -> void:
	if not CampaignRules.raid_crew_warning(RunManager.campaign):
		fight_raid()
		return
	if _defense_confirm != null and is_instance_valid(_defense_confirm):
		return
	var gain := best_station_words()  # RAID-FIX B4: what stationing would gain, from this screen
	var d := ConfirmDialog.new(tr(NO_CREW_ASK), "START DEFENSE", "CANCEL", "NO CREW", tr(NO_CREW_BODY) + ("\n" + gain if gain != "" else ""), false, "", "") # TR
	_defense_confirm = d
	d.confirmed.connect(fight_raid)
	d.resized.connect(func() -> void: d.position = ((size - d.size) * 0.5).floor())
	d.position = ((size - d.custom_minimum_size) * 0.5).floor()
	add_child(d)


# --- Phase 3: the Solace Infected Tide raid screen ------------------------------------------------
## The tide raid screen (TideRaidScreen) while one is open (null otherwise).
var tide_screen: TideRaidScreen = null
## The flow it plays (TideRaidFlow).
var tide_flow: TideRaidFlow = null
## The gap round the tide screen's panels in the map's free part (px).
const TIDE_FREE_MARGIN := 16.0


## True when the campaign plays the Infected Tide and a raid is pending: the raid is played on the tide screen, not the resolver's.
func tide_raid_pending() -> bool:
	var c := RunManager.campaign
	return c != null and RunManager.corporation != null and CampaignRules.uses_tide(RunManager.corporation) \
		and SolaceTideCampaign.active(c) and not RunManager.pending_raid().is_empty()


## Opens the pending Solace raid on the tide screen: DECAY, DRAW, PLAN, FORECAST, REVEAL, RESPONSE, the playout, the aftermath and the HQ step.
func show_tide_raid() -> void:
	var c := RunManager.campaign
	var flow := TideRaidFlow.open(c, RunManager.corporation, RunManager.config(), RunManager.pending_raid())
	if flow == null:
		show_hq()
		return
	hand_tab = HandTab.CREW
	tide_flow = flow
	var screen := TideRaidScreen.new()
	tide_screen = screen
	_fit_tide_screen()
	var host_box := _panel_host.get_parent() as Control
	if host_box != null and not host_box.resized.is_connected(_fit_tide_screen):
		host_box.resized.connect(_fit_tide_screen)
	screen.finished.connect(_tide_done)
	screen.beat.connect(_tide_beat)
	screen.hud_changed.connect(_refresh_status)
	_set_panel(screen, "raid_tide")
	var g := tide_graph(flow)
	_mount_city_map(g["nodes"], g["edges"], CityMapOverlay.Look.ISOLATE, Vector2(0.36, 0.5), playout_zoom())
	city_overlay.tag_rule = CityMapOverlay.TagRule.LIT
	screen.setup(flow, city_overlay)
	get_tree().process_frame.connect(_frame_tide, CONNECT_ONE_SHOT)


## A beat of the tide raid: the top bar follows the screen's numbers.
func _tide_beat(_label: String) -> void:
	# The raid is not dealt with until its aftermath: RAIDS holds the count it had when the response was committed through the playout.
	hud_raids_shown = tide_flow.raids_shown() if tide_flow != null else -1
	_refresh_status()
	_tide_city_grade(tide_flow.phase if tide_flow != null else TideRaidFlow.Phase.DONE)


## Round 43: the city view steps back (the raid-mode grade) while the raid is forecast, revealed, answered and played, and returns to full look at the plan and the aftermath (TideRaidGrade). A view only.
func _tide_city_grade(phase: int, immediate: bool = false) -> void:
	if wireframe == null or wireframe.city == null:
		return
	TideRaidGrade.apply(wireframe.city.view3d, phase, TideFx.look(), immediate)


## The tide screen fills the page's visible room (it follows the page host when the bars above change its height).
func _fit_tide_screen() -> void:
	if tide_screen == null or not is_instance_valid(tide_screen):
		return
	var host_box := _panel_host.get_parent() as Control
	tide_screen.custom_minimum_size = Vector2(size.x, host_box.size.y - 2.0) if host_box != null and host_box.size.y > 200.0 		else Vector2(size.x, maxf(size.y - hud.get_global_rect().end.y, 200.0))


## The city graph of the tide raid: the Cell's network (claimed and TAKEN Sites, HOME, the Genome Core) and every Site on a raid line.
func tide_graph(flow: TideRaidFlow) -> Dictionary:
	var c := RunManager.campaign
	var corp := RunManager.corporation
	var want := {}
	var board := flow.board()
	want[board.home] = true
	want[board.core] = true
	for id in c.grid.sites.keys():
		var status := c.grid.status_of(id)
		if status == GridState.SiteStatus.CLAIMED or status == GridState.SiteStatus.TAKEN:
			want[id] = true
	for l in flow.lines():
		for cell in l["line"]["cells"]:
			want[cell] = true
	var g := CityLayout.grid_graph(c, corp, [], &"")
	var nodes: Array[Dictionary] = []
	for n in g["nodes"]:
		if want.has(n["id"]):
			n["assets"] = []
			nodes.append(n)
	var edges: Array[Dictionary] = []
	for e in g["edges"]:
		if want.has(e["a"]) and want.has(e["b"]):
			edges.append(e)
	return {"nodes": nodes, "edges": edges}


## Fits the raid's Sites into the map's free part (the page minus the tide screen's panels) once the page is laid out.
func _frame_tide() -> void:
	if panel_name != "raid_tide" or city_overlay == null or not is_instance_valid(city_overlay):
		return
	var pts := PackedVector2Array()
	for n in city_overlay.nodes:
		pts.append(Vector2(city_overlay.lot_of(n["id"])) + Vector2(0.5, 0.5))
	var scr := tide_screen.get_global_rect() if tide_screen != null and is_instance_valid(tide_screen) else get_global_rect()
	var top := scr.position.y + TideRaidScreen.HUD_H + TIDE_FREE_MARGIN * 1.5
	var left := scr.position.x + TideRaidScreen.DECK_W + TIDE_FREE_MARGIN * 2.0
	var area := Rect2(Vector2(left, top), Vector2(scr.end.x - TideRaidScreen.PANEL_W - TIDE_FREE_MARGIN * 3.0 - left, scr.end.y - TideRaidScreen.HAND_H - TIDE_FREE_MARGIN * 2.0 - top))
	wireframe.frame_points(pts, area, playout_zoom(), RaidZoomFit.zoom_of(CityView3D.CONFIG.zoom_ortho_max, size.x))


## The tide raid and its HQ step are over: the end page when the campaign is lost, else the HQ (a hub event first when one is owed).
func _tide_done() -> void:
	_tide_city_grade(TideRaidFlow.Phase.DONE)
	tide_screen = null
	tide_flow = null
	wireframe.city.release_influence()
	if RunManager.campaign.is_over():
		show_end()
	elif not RunManager.open_due_venue_event():
		show_hq()


func fight_raid() -> void:
	# ANIM-5: the playout starts from the Grid as it stood (a view copy, read only) and the
	# city holds its pre-raid tint until the raid has played; the result spreads at the end.
	var before := RunManager.campaign.duplicate_state() if RunManager.campaign != null else null
	# Parity fix (RAID-08): where START DEFENSE was, for its peel (the playout page is not laid
	# out yet when the peel starts).
	var start := _panel.find_child("RunRaid", true, false) as Control if _panel != null and is_instance_valid(_panel) else null
	_start_was = start.get_global_rect() if start != null and start.is_visible_in_tree() else Rect2()
	wireframe.city.pin_influence(CityInfluence.of(RunManager.campaign, RunManager.corporation))
	if Motion.animating() and RunManager.campaign != null:
		hud_home_shown = RunManager.campaign.grid.home_integrity  # ANIM-R1 M4: HOME rolls down as hits land
		# ANIM-R4 H11a: Heat and RAIDS hold too, until the feed tells what changes them.
		hud_heat_shown = RunManager.campaign.heat
		hud_raids_shown = RunManager.campaign.pending_raids.size()
	var events := RunManager.fight_raid()
	_note_raid_outcome(events)  # ART-6 3A: the report prints the Heat and the reward
	_report(events)
	if events.is_empty():
		wireframe.city.release_influence()
	show_raid_playout(events, before)
	# ANIM-R1 M2: the post-raid look bakes while the raid plays (the pre-raid one stays
	# pinned), so the result spreads at the end without the ~2 s freeze of a bake then.
	if before != null and not events.is_empty():
		_prebake_playout(before, CityInfluence.of(RunManager.campaign, RunManager.corporation))


# --- Drag and drop (Animation pass ANIM-4) --------------------------------------------------
# Every drop mirrors a button: the layer emits the intent, and `_on_dropped` makes the same
# call that button makes. Whether a target takes an item is the rules' own answer, asked of
# a copy of the campaign (`_dry`), so nothing here decides a rule.

## Sets the page's pad prompts (kept, so a carry can swap them and put them back).
func set_page_prompts(list: Array) -> void:
	_page_prompts = list
	if drops == null or drops.mode != DropLayer.Mode.CARRY:
		pad_prompts.set_prompts(list)


func _on_carry_changed(carrying: bool) -> void:
	pad_prompts.set_prompts([[&"ui_accept", "Drop"], [&"ui_cancel", "Cancel"]] if carrying else _page_prompts) # TR


## Raid setup: every claimed node on the map and in YOUR NODES takes assets; the DEFENSE
## LOADOUT takes a placed asset back; the target node's assets drag off the map too.
func _register_raid_drops(claimed: Array[StringName], loadout: Control) -> void:
	for site_id in claimed:
		var sid: StringName = site_id
		var on_map := _map_node_rect(sid).has_area()
		# The node's own asset drop (ANIM-5's hook) is the landing on the map.
		drops.add_target("node:%s" % sid, ["asset", "placed"], "node", sid, _map_node_rect.bind(sid), true, false)
		var row := _panel.find_child("Order_%s" % sid, true, false) as Control
		if row != null:
			drops.add_target("row:%s" % sid, ["asset", "placed"], "node", sid, DropLayer.rect_of(row), not on_map)
	drops.add_target("armory", ["placed"], "armory", &"", DropLayer.rect_of(loadout))
	var overlay := city_overlay
	overlay.set_drag_forwarding(func(at: Vector2) -> Variant:
		var id := overlay.node_at(at)
		var assets := RunManager.campaign.grid.assets_on(id) if id != &"" else []
		if id == &"" or id != selected_site or assets.is_empty():
			return null
		return drops.begin_drag(null, _placed_payload(id, assets.size() - 1, assets[assets.size() - 1]), _map_node_rect(id), overlay), Callable(), Callable())


## Node `site_id`'s icon on the city map (global; empty when it is not on the map).
func _map_node_rect(site_id: StringName) -> Rect2:
	if city_overlay == null or not is_instance_valid(city_overlay) or not city_overlay.is_inside_tree():
		return Rect2()
	for n in city_overlay.nodes:
		if n["id"] == site_id:
			var p := city_overlay.icon_at(site_id)
			if p.x == INF:
				return Rect2()
			var xf := city_overlay.get_global_transform()
			var r := city_overlay.icon_radius(n) * xf.get_scale().x
			var c := xf * p
			return Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
	return Rect2()


## Whether `target` takes `payload`: "" yes, a reason (the rules' own refusal) no, or
## DropLayer.SKIP when the target is no place for it (where it already is).
func drop_error(payload: Dictionary, target: Dictionary) -> String:
	var c := RunManager.campaign
	if c == null:
		return DropLayer.SKIP
	var cfg := RunManager.config()
	var lookup := RunManager.lookup()
	var value: Variant = target.get("value")
	match [String(payload.get("kind", "")), String(target.get("kind", ""))]:
		["asset", "node"]:
			return _named(_dry(func(d: CampaignState) -> Array[Dictionary]: return CampaignRules.deploy_asset(d, cfg, lookup, int(payload["index"]), value)), [value])
		["placed", "node"]:
			if value == payload["site"]:
				return DropLayer.SKIP
			return _named(_dry(func(d: CampaignState) -> Array[Dictionary]: return CampaignRules.move_asset(d, cfg, lookup, payload["site"], int(payload["index"]), value)), [value, payload["site"]])
		["placed", "armory"]:
			return _dry(func(d: CampaignState) -> Array[Dictionary]: return CampaignRules.move_asset(d, cfg, lookup, payload["site"], int(payload["index"]), &""))
		["crew", "station"]:
			if CampaignRules.stationed_site(c, payload["op"]) == value:
				return DropLayer.SKIP
			return _named(_dry(func(d: CampaignState) -> Array[Dictionary]: return CampaignRules.station(d, lookup, payload["op"], value)), [value])
		["crew", "recall"]:
			var op := c.get_operative(payload["op"])
			if CampaignRules.stationed_site(c, payload["op"]) == &"":
				return tr("%s is at HQ already.") % (op.name if op != null else String(payload["op"]))
			return CampaignRules.recall_error(c, payload["op"])
		["crew", "jack"]:
			# ANIM-R1 (designer ruling 2026-09-27): a chip on JACK IN only picks who runs
			# it; the operative's own eligibility, not whether a run could start now.
			return _pick_error(payload["op"], value)
		["recruit", "roster"]:
			var cls := lookup.get_content(payload["cls"]) as ClassData
			return _dry(func(d: CampaignState) -> Array[Dictionary]: return CampaignRules.recruit(d, cfg, cls))
		["boost", "queue"]:
			return _dry(func(d: CampaignState) -> Array[Dictionary]: return CampaignRules.buy_boost(d, cfg, payload["boost"]))
		["segment", "ring"]:
			var op := c.get_operative(payload["op"])
			var current: StringName = op.ring_segment_ids[int(value)] if op != null and int(value) < op.ring_segment_ids.size() else &""
			if current == payload["segment"]:
				return DropLayer.SKIP
			return _dry(func(d: CampaignState) -> Array[Dictionary]: return CampaignRules.swap_ring_segment(d, lookup, payload["op"], int(value), payload["segment"]))
	return DropLayer.SKIP


## ANIM-R1 (designer ruling): picks operative `operative_id` in the Site card's list (a
## crew chip dropped on JACK IN) and puts focus on JACK IN; nothing starts.
func pick_operative(operative_id: StringName) -> void:
	# HQ-B: the runner is the hand's lifted card; the page rebuilds with it, focus on JACK IN.
	_hq_focus = "Launch"
	pick_runner(operative_id)


## Why operative `operative_id` can't run Site `site_id` ("" when they can), whatever
## else is under way (a pick is not a launch).
func _pick_error(operative_id: StringName, site_id: StringName) -> String:
	var c := RunManager.campaign
	var site := CampaignRules.site_data(RunManager.corporation, site_id)
	var op := c.get_operative(operative_id)
	if site == null or op == null:
		return DropLayer.SKIP
	var cls := RunManager.lookup().get_content(op.class_id) as ClassData
	return CampaignRules.launch_error(c, RunManager.corporation, RunManager.config(), op, cls, site)


## Runs rule call `f` on a copy of the campaign: its refusal text, or "" when it would go
## through. The real campaign is never touched.
func _dry(f: Callable) -> String:
	var events: Array[Dictionary] = f.call(RunManager.campaign.duplicate_state())
	for e in events:
		if String(e.get("type", "")) == "refused":
			return String(e.get("text", "refused"))
	return ""


## `text` (a rules refusal) with the Site ids in `ids` written as the screens name them
## (the rules speak in ids: "t1_a has no free asset slot").
func _named(text: String, ids: Array) -> String:
	for id in ids:
		if String(id) != "" and text.contains(String(id)):
			text = text.replace(String(id), site_name(StringName(String(id))))
	return text


## What a dragged item looks like (its ghost and flying copies): an asset card, a crew
## Polaroid, or a note with the item's name.
func drop_ghost(payload: Dictionary, _source: Control) -> Control:
	var c := RunManager.campaign
	var lookup := RunManager.lookup()
	match String(payload.get("kind", "")):
		"asset", "placed":
			var aid := StringName(String(payload["asset"]))
			var data := lookup.get_content(aid) as DefenseAssetData
			var card := AssetCard.new(aid, TextDb.t(data, "display_name") if data != null else String(aid), data.integrity if data != null else 0, 1)
			card.set_effect(data)
			card.size = card.custom_minimum_size
			return card
		"crew":
			var op := c.get_operative(payload["op"]) if c != null else null
			var chip := CrewChip.new(op.class_id if op != null else &"", payload["op"], op.name if op != null else "")
			chip.size = chip.custom_minimum_size
			return chip
		"recruit":
			var cls := lookup.get_content(payload["cls"]) as ClassData
			var rookie := CrewChip.new(payload["cls"], &"", TextDb.t(cls, "display_name") if cls != null else "")
			rookie.size = rookie.custom_minimum_size
			return rookie
		"boost":
			for b in RunManager.config().netrun_boosts:
				if b != null and b.id == payload["boost"]:
					return _note_ghost(TextDb.t(b, "display_name"))
		"segment":
			var seg := lookup.get_content(payload["segment"]) as RingSegmentData if payload["segment"] != &"" else null
			return _note_ghost(TextDb.t(seg, "display_name") if seg != null else tr("Class default"))
	return null


## A taped note with `text` (already translated): the ghost of a boost or a segment.
func _note_ghost(text: String) -> Control:
	var b := Button.new()
	b.theme_type_variation = &"NoteButton"
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.text = text
	b.size = b.get_combined_minimum_size()
	return b


## A valid drop: the same call the item's button makes (the layer already flies the copy).
func _on_dropped(payload: Dictionary, target: Dictionary) -> void:
	var value: Variant = target.get("value")
	var flight: Dictionary = drops.last_flight
	match [String(payload.get("kind", "")), String(target.get("kind", ""))]:
		["asset", "node"]:
			# The button path: pick the node as the target, then press the card.
			selected_site = value
			deploy_asset(int(payload["index"]), value)
			_focus_named.call_deferred("Target_%s" % value)
		["placed", "node"]:
			var was := forecast_values()
			move_asset(payload["site"], int(payload["index"]), value)
			play_asset_drop(value, was)
			_focus_named.call_deferred("Target_%s" % value)
		["placed", "armory"]:
			move_asset(payload["site"], int(payload["index"]), &"")
		["crew", "station"]:
			station(payload["op"], value)
			drops.reveal_on_land(flight, _panel.find_child("Crew_%s" % payload["op"], true, false) as Control, false)
			_focus_in.call_deferred("Crew_%s" % payload["op"])
		["crew", "recall"]:
			recall(payload["op"])
			drops.reveal_on_land(flight, _panel.find_child("Crew_%s" % payload["op"], true, false) as Control, false)
			_focus_in.call_deferred("Crew_%s" % payload["op"])
		["crew", "jack"]:
			# ANIM-R1 (designer ruling 2026-09-27: "prefer select, then jack in"): the drop
			# picks the operative in the list; only pressing JACK IN starts the run. HQ-B: dropped
			# on a Site, it selects that Site too.
			if value is StringName and value != &"":
				selected_site = value
			pick_operative(payload["op"])
		["recruit", "roster"]:
			_market_apply(payload, flight, func() -> void: recruit(payload["cls"]))
		["boost", "queue"]:
			_market_apply(payload, flight, func() -> void: buy_boost(payload["boost"]))
		["segment", "ring"]:
			swap_segment(payload["op"], int(value), payload["segment"])


## A drop the target refuses: nothing changes; the rules' reason shows, as a button's
## refusal does.
func _on_refused(_payload: Dictionary, _target: Dictionary, reason: String) -> void:
	_log.append_text("[color=orange]%s[/color]\n" % reason)
	notify(reason, true)


## A Black Market purchase by click: it buys as before, then the item flies from the
## button to where it went (the new operative in the crew, the boost in the next run's
## kit), which shows as the copy lands.
func _market_buy(button: Control, payload: Dictionary, apply: Callable) -> void:
	var from := button.get_global_rect() if button != null and button.is_inside_tree() else Rect2()
	var before := _market_count(payload)
	apply.call()
	if _market_count(payload) > before and from.has_area():
		var f := drops.buy_flight(payload, from, _market_rect.bind(payload))
		drops.reveal_on_land(f, _market_node(payload))


## A purchase dropped on its target: bought as by the button; the new item shows as the
## landing copy stamps down.
func _market_apply(payload: Dictionary, flight: Dictionary, apply: Callable) -> void:
	var before := _market_count(payload)
	apply.call()
	if _market_count(payload) > before:
		drops.reveal_on_land(flight, _market_node(payload))


func _market_count(payload: Dictionary) -> int:
	var c := RunManager.campaign
	if c == null:
		return 0
	return c.roster.size() if String(payload.get("kind", "")) == "recruit" else c.pending_boosts.size()


## Where a purchase shows on the page now: the newest dossier, or the next run's kit.
func _market_node(payload: Dictionary) -> Control:
	if _panel == null:
		return null
	if String(payload.get("kind", "")) == "recruit":
		var c := RunManager.campaign
		var card := _panel.find_child("Crew_%s" % c.roster[c.roster.size() - 1].id, true, false) as Control if c != null and not c.roster.is_empty() else null
		# HQ-B: from the MARKET hand the new operative lands on the CREW tab.
		return card if card != null else _panel.find_child("Tab_CREW", true, false) as Control
	return _panel.find_child("QueuedBoosts", true, false) as Control


func _market_rect(payload: Dictionary) -> Rect2:
	var n := _market_node(payload)
	return n.get_global_rect() if n != null and n.is_inside_tree() else Rect2()


## Focus on the first usable control inside `node_name` (an operative's dossier).
func _focus_in(node_name: String) -> void:
	var n := _panel.find_child(node_name, true, false) if _panel != null else null
	var first := UiFocus.first_focusable(n) if n != null else null
	if first != null:
		first.grab_focus()


func _focus_named(node_name: String) -> void:
	var n := _panel.find_child(node_name, true, false) as Control if _panel != null else null
	if n != null and n.is_visible_in_tree():
		n.grab_focus()


# --- Panels ---------------------------------------------------------------------------------

func _set_panel(p: Control, name: String) -> void:
	# B9: the pinned START leaves with its page.
	if _start_bar != null and is_instance_valid(_start_bar):
		_start_bar.visible = false
		_start_bar.custom_minimum_size.y = 0.0
		for pinned in _start_bar.get_children():
			_start_bar.remove_child(pinned)
			pinned.queue_free()
	# ART-11 4D: the campaign lost lock goes with its page.
	if name != "end_lock" and end_lock != null and is_instance_valid(end_lock):
		_free_end_lock(end_lock)
		end_lock = null
	# 12p: a dossier built ahead in the lock's hold goes too when another page comes instead.
	if _end_dossier != null and is_instance_valid(_end_dossier) and p != _end_dossier:
		_end_dossier.queue_free()
	_end_dossier = null
	# ANIM-4: the old page's drop targets go with it (a flight in the air keeps going).
	if drops != null:
		drops.reset()
	if _panel != null:
		_panel.queue_free()
	# ART-5 5a: the City Grid is the unified 3D city; ART-3 6w: the raid's pages too (setup,
	# playout, report), holding the RAID band (see-through buildings, management lanes). The
	# other net pages keep the 2D city until their views move onto it.
	if name != "raid_tide":
		_tide_city_grade(TideRaidFlow.Phase.DONE, true)  # round 43: any other page shows the city at full look
	if wireframe != null:
		wireframe.use_city3d(name == "hq" or name in RAID_CITY_PAGES, CityLod.Band.RAID)
		# ART-R1 4a (D5): no lime glow pools under the Cell's nodes on the HQ's pages, socket halos only.
		if wireframe.city != null:
			wireframe.city.ring_halos = true
	_clear_city_map()
	# City map screens: clicks fall through the empty panel area to the map.
	var on_city := name in ["hq", "raid", "raid_playout", "raid_summary", "raid_tide", "end_lock"] or name.begins_with("city")
	(_panel_host.get_parent() as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE if on_city else Control.MOUSE_FILTER_STOP
	_panel_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# M14 12Q-WORDS (L41): the campaign's end pages give DISPATCH's verdict a two-line band (at big
	# text it ended in "…" on one line), as the netrun's run end does; every other page one line.
	if subtitle_strip != null and is_instance_valid(subtitle_strip):
		subtitle_strip.set_lines(END_SUBTITLE_LINES if name in END_PAGES else 1)
	_panel = p
	# ANIM-6: a new page enters (glass slides in, back to the HQ from the left); the same page
	# rebuilt after an action just shows.
	# HQ-B: the HQ and its raid setup are one page (a tab switch, not a new page).
	entering = name != panel_name and not (name in HQ_PAGES and panel_name in HQ_PAGES)
	var back := name == "hq" and panel_name != ""
	panel_name = name
	# ANIM-5: only the Grid and the playout ease their camera; any other page shows its
	# frame at once.
	if wireframe != null and not name in ["hq", "raid", "raid_playout", "raid_tide"]:
		wireframe.settle_camera()
	# H24 S4: the page shows its words as given (translated once, where they are built).
	TextDb.shown_as_given(p)
	if p.get_parent() != _panel_host:  # 12p: a page built ahead is already mounted (the dossier)
		_panel_host.add_child(p)
	if more_hint != null and is_instance_valid(more_hint):
		# B9: the setup page scrolls at big text with START in its head: the foot tag says MORE ABOVE.
		more_hint.show_above = name == "start"
		# ANIM-R6 C15: the HQ page's own snap (the others keep theirs: the raid setup's card row
		# is taller than any snap would keep whole).
		more_hint.snap_rows = name == "hq"
		more_hint.reset_snap()
	# Screens built from terminal windows let the city show between them.
	# ANIM-R5 P4: the campaign's end too (it was a near-opaque glass page of terminal lines).
	_panel_host.theme_type_variation = &"" if name in ["hq", "start", "raid", "raid_playout", "raid_summary", "raid_tide", "end", "end_lock"] or name.begins_with("city") else UiTheme.CRT_GLASS_PANEL
	_panel_glass.visible = _panel_host.theme_type_variation != &""  # B5: the kit glass is the glass page's fill
	# HQ-B (Q6): the HQ shows no title (the HEAT gauge holds the bar's first slot). B3 (review
	# Q10, round 44 `raid_setup.png`): while the DEFENCE hand is open the page is the raid setup:
	# its yellow RAID SETUP title sticker.
	hud.set_screen("" if name in HQ_PAGES else String(SCREEN_NUMBERS.get(name, "")),
		tr(RAID_SETUP_TITLE) if name == "raid" else ("" if name in HQ_PAGES else screen_title(name)),
		VerbSticker.title_art(RAID_SETUP_TITLE) if name == "raid" else "")  # B3 b: the title pages' size class
	hud.visible = name != "start"  # B5 (review section f, round 44 new_campaign): no top bar on the new campaign page
	if not name in HEAT_BUTTON_PAGES:
		close_heat_terminal(false)
	if not name in HQ_PAGES:
		hq_map_mode(false)  # HQ-B: the map mode is the HQ's (and its raid setup's) only
	# H24 S15: lines tied to the screen being left end here.
	Dialogue.enter_screen(name)
	set_page_prompts(prompts_for(name))
	UiWrap.fit(p)
	UiFocus.link_layout(p)
	# ANIM-R3 B5: the raid playout goes on from the raid setup's map: it shows whole at once
	# (a page entrance showed a dim, half-drawn map for its first frames).
	# ART-11 4D: the campaign's end plays its own motion (the lock, the dossier's cover).
	if entering and not name in ["raid_playout", "raid_tide", "end_lock", "end"]:
		if _panel_host.theme_type_variation == &"" and name != "start":
			PageTransition.glass_is_windows(p)  # ANIM-R1 M11: the roll band crosses the windows only
		if Fx.cover_opaque():
			# Plan 1 M9: the jack's cover is still opaque (a jack out arriving): the layout settles in
			# as the cover lifts, where it shows, not behind it (the arrival then read as a snap).
			_arriving_page = p
			_arriving_back = back
			if not Fx.cover_lifting.is_connected(_enter_page_now):
				Fx.cover_lifting.connect(_enter_page_now, CONNECT_ONE_SHOT)
			UiFocus.focus_first(p)
		else:
			PageTransition.enter(p, PageTransition.look_of(p), UiFocus.focus_first.bind(p), -1 if back else 1)
	else:
		UiFocus.focus_first(p)
	_scroll_to_top.call_deferred()
	# Worlds (STYLE_GUIDE 1): the room is a cyberdeck, the Grid and raids are wireframe.
	var net := name in ["hq", "raid", "raid_playout", "raid_summary", "raid_tide", "end_lock"] or name.begins_with("city")
	background.visible = not net
	wireframe.visible = net
	AudioDirector.play_music("raid" if name.begins_with("raid") else "hq",
		RunManager.campaign.corporation_id if RunManager.campaign != null else &"")
	if RunManager.campaign != null:
		var band := RunManager.campaign.heat_majors_crossed(RunManager.config())
		background.heat_band = band
		# ANIM-R5 P2: a raid's playout holds the Heat band of before the raid (as it holds the
		# pre-raid tint): a band crossed by the raid is a new look, rebaked mid-raid.
		wireframe.corp_creep = (_creep_band if _creep_band >= 0 else band) / 3.0
		wireframe.corp_color = Palette.corp_color(RunManager.campaign.corporation_id)
		background.set_district(RunManager.campaign.corporation_id)
		wireframe.set_district(RunManager.campaign.corporation_id)
	_refresh_status()


## B8: the playout page's title once the raid is over: the RaidVerdict's words on one line
## ("CELL HOLDS", "BREACHED", "1 DOWN, 1 TAKEN").
static func raid_result_title(verdict: String) -> String:
	return verdict.replace("\n", ", ")


## Panel `p_name`'s title on the HUD strip, translated (H24 S3: the drawn titles never
## were).
static func screen_title(p_name: String) -> String:
	match p_name:
		"start":
			return TranslationServer.translate("JACK A CAMPAIGN IN")
		"hq":
			return TranslationServer.translate("CYBERDECK HQ")
		"raid":
			return TranslationServer.translate(RAID_SETUP_TITLE)
		"raid_playout":
			return TranslationServer.translate("RAID IN PROGRESS")
		"raid_tide":
			return TranslationServer.translate("INFECTED TIDE RAID")
		"raid_summary":
			return TranslationServer.translate("RAID REPORT")
		"codex":
			return TranslationServer.translate("CODEX")
		"end":
			return TranslationServer.translate("CAMPAIGN END")
	return ""


## A new panel opens at its top (the first focus lands before layout and can
## otherwise leave the scroll part-way down, hiding the header row).
func _scroll_to_top() -> void:
	var scroll := _panel_host.get_parent() as ScrollContainer
	if scroll != null:
		scroll.scroll_vertical = 0
		# Again next frame, without awaiting: a page freed meanwhile just drops the call
		# (an await resumed on a freed HQ and logged "class instance is gone").
		# A bound method, not a lambda (DECISIONS "Animation pass - bake crash"): a freed HQ drops
		# the call, a freed scroll is only skipped (the lambda logged "capture was freed").
		_scroll_later = scroll
		if not get_tree().process_frame.is_connected(_reset_scroll):
			get_tree().process_frame.connect(_reset_scroll, CONNECT_ONE_SHOT)


## The scroll `_scroll_to_top` resets again next frame (null when none).
var _scroll_later: ScrollContainer = null


func _reset_scroll() -> void:
	if is_instance_valid(_scroll_later):
		_scroll_later.scroll_vertical = 0
	_scroll_later = null


## VIEW LOADOUT: an operative's deck and spinner. A dossier's Loadout button opens its
## operative (and selects them); the top bar opens the selected one, and NEXT OPERATIVE
## in the view cycles through the living crew (H20).
func open_loadout(op: OperativeState = null) -> void:
	var c := RunManager.campaign
	if c == null or has_node("LoadoutView"):
		return
	if op == null:
		op = selected_op()
		if op == null:
			return
	select_operative(op.id)
	var view := LoadoutView.new(op, RunManager.lookup(), RunManager.config().shop_slices, c.living_operatives())
	view.operative_changed.connect(select_operative)
	view.closed.connect(_on_loadout_closed)
	add_child(view)
	_wire_drops(view.drops)  # ANIM-4: ring segment swaps dropped in the view come here


## F15: CLOSE leaves the crew hand's picked polaroid on the operative the top bar shows
## (NEXT OPERATIVE moved the selection while the hand was behind the view).
func _on_loadout_closed() -> void:
	if panel_name == "hq" and selected_operative != &"":
		pick_runner(selected_operative)


## The Daemon tray of the selected operative (top bar DAEMONS icon).
func open_daemons() -> void:
	var op := selected_op()
	if op == null or has_node("DaemonTray"):
		return
	add_child(DaemonTray.new(op.daemon_ids, RunManager.lookup(), hud.daemon_button.get_global_rect().end.x, op.name))


## Makes `operative_id` the operative the top bar's VIEW LOADOUT and DAEMONS show.
func select_operative(operative_id: StringName) -> void:
	selected_operative = operative_id
	_refresh_status()


## HQ-B (Q9): the Codex, in the pause menu (the start page's Codex line opens it there).
func open_codex() -> void:
	if _settings_panel == null:
		open_settings()
	if _settings_panel != null:
		_settings_panel.show_codex()


func open_settings() -> void:
	if _settings_panel != null:
		_settings_panel.queue_free()
		_settings_panel = null
		return
	_settings_panel = PauseMenu.new()
	_settings_panel.position = Vector2((size.x - PauseMenu.MENU_SIZE.x) / 2.0, SubtitleStrip.top_below(PAUSE_TOP))  # under the subtitle band (H22: the top bar grows with its words)
	_settings_panel.resumed.connect(open_settings)
	# ART-0 F (ported from art-pass W8a, §10 rule 6): the open modals close before the title.
	_settings_panel.quit_to_title.connect(func() -> void: open_settings(); PageTransition.after_modals(self, RunManager.go_to_title))
	add_child(_settings_panel)
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("open_settings"):
		open_settings()
		get_viewport().set_input_as_handled()
		return
	# HQ-B (Q1): H, or the pad's View (the run's rewind button; the HQ has no rewind), drops
	# the Heat terminal from the gauge.
	if panel_name in HEAT_BUTTON_PAGES and _settings_panel == null and (event.is_action_pressed(HeatGauge.OPEN_ACTION)
			or (event is InputEventJoypadButton and event.is_action_pressed(&"rewind"))):
		toggle_heat_terminal()
		get_viewport().set_input_as_handled()
		return
	# B4 (art director): M shows or hides the HQ's minimap (hidden by default).
	if panel_name == "hq" and _settings_panel == null and event.is_action_pressed(MINIMAP_ACTION):
		toggle_minimap()
		get_viewport().set_input_as_handled()
		return
	# H24 K1: the pad's key button (Y) opens and folds the Grid's map key at big text.
	if event.is_action_pressed("cycle_target") and panel_name in HQ_PAGES and grid_legend != null \
			and is_instance_valid(grid_legend) and grid_legend.visible and grid_legend.foldable():
		grid_legend.set_opened(not grid_legend.opened)
		get_viewport().set_input_as_handled()
		return
	# HQ-B: LB / RB (Q / E) switch the hand's tabs; R opens the raid setup (RAID SETUP [R]).
	if panel_name in HQ_PAGES and _settings_panel == null and not has_node("LoadoutView") and not has_node("DaemonTray"):
		for step in [[&"nudge_left", -1], [&"nudge_right", 1]]:
			if event.is_action_pressed(step[0]) and not event.is_echo():
				open_hand(posmod(hand_tab + int(step[1]), TAB_WORDS.size()))
				get_viewport().set_input_as_handled()
				return
		if event.is_action_pressed(&"toggle_ring") and not event.is_echo() and RunManager.campaign != null and not RunManager.campaign.pending_raids.is_empty():
			open_hand(HandTab.DEFENCE)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("cycle_target") and panel_name in ["raid", "raid_playout", "raid_summary"] and raid_legend != null \
			and is_instance_valid(raid_legend) and raid_legend.visible and raid_legend.foldable():
		# ANIM-R2 R13: the raid's folding key opens and folds as the Grid's does.
		raid_legend.set_opened(not raid_legend.opened)
		get_viewport().set_input_as_handled()
		return
	# B-MENU (PT-002 C8): a keyboard has the raid setup's two verbs without the mouse: Enter, with nothing
	# focused, is START DEFENSE; Backspace is BACK TO THE HQ.
	if panel_name == "raid" and _settings_panel == null and event is InputEventKey and (event as InputEventKey).pressed \
			and not (event as InputEventKey).echo and not has_node("LoadoutView") and not has_node("DaemonTray") \
			and (_defense_confirm == null or not is_instance_valid(_defense_confirm)):
		var key := (event as InputEventKey).keycode
		var focused := get_viewport().gui_get_focus_owner()
		if key == KEY_BACKSPACE:
			PageTransition.after_modals(self, show_hq)
			get_viewport().set_input_as_handled()
			return
		if (key == KEY_ENTER or key == KEY_KP_ENTER) and focused == null:
			request_start_defense()
			get_viewport().set_input_as_handled()
			return
	# B goes back to the HQ from the Grid and the raid setup (H23 S11). H24 S6: only a pad's
	# B: a keyboard's Esc is ui_cancel too and must not leave when open_settings is bound
	# elsewhere.
	if event is InputEventJoypadButton and event.is_action_pressed("ui_cancel") and not event.is_action("open_settings") and panel_name in BACK_PANELS \
			and _settings_panel == null and not has_node("LoadoutView") and not has_node("DaemonTray"):
		# ART-0 F (ported from art-pass W8a, §10 rule 6): a modal never outlives a page change.
		PageTransition.after_modals(self, show_hq)
		get_viewport().set_input_as_handled()


## Panels B leaves for the HQ (their "Back to HQ" button).
const BACK_PANELS: Array[String] = ["raid"]
## ANIM-R6 C7: the pad prompt of the maps' folding key (exported for the translators).
const KEY_PROMPT := "Key" # TR


# --- ANIM-R6 C13: the page's short pops complete with every other motion ----------------------

## The page's pops (Motion.pop on a piece of the page: a verdict stamp landing, the SITES
## badge's bump, a crew card popping as a drop lands) are motion like any other: a press
## while one plays completes it (and every other running motion) by the one rule
## (MotionSkip.handle). The HQ answers for them (MotionSkip.GROUP).
func _input(event: InputEvent) -> void:
	if MotionSkip.is_press(event) and motion_running():
		MotionSkip.handle(event, self)


## MotionSkip: a pop plays on a piece of the page.
func motion_running() -> bool:
	return not popping().is_empty()


## MotionSkip: every pop at its rest.
func complete_motion() -> void:
	for n in popping():
		Motion.stop(n)


## ANIM-R6 C13: the page's pieces whose pop plays now (tests).
func popping() -> Array[Node]:
	var out: Array[Node] = []
	if _panel == null or not is_instance_valid(_panel) or not is_inside_tree():
		return out
	var key := StringName(Motion.META_PREFIX + "scale")
	if _panel.has_meta(key):
		out.append(_panel)
	for n in _panel.find_children("*", "CanvasItem", true, false):
		if n.has_meta(key):
			out.append(n)
	# HQ-B (a): the Heat gauge's bump (a Site claimed) is the HQ's too.
	if hud != null and is_instance_valid(hud) and hud.heat_gauge != null and hud.heat_gauge.has_meta(key):
		out.append(hud.heat_gauge)
	return out


## The pad prompts of panel `p_name` (H23 S11): A presses the focused control, B goes back
## where the panel has a Back to HQ, Menu opens the settings.
static func prompts_for(p_name: String) -> Array:
	var out: Array = [[&"ui_accept", "Select"]] # TR
	# ANIM-4: the pick-up key carries the focused item to a target (D-pad, A drops).
	if p_name in DRAG_PANELS:
		out.append([&"end_turn", "Pick up"]) # TR
	if p_name in BACK_PANELS:
		out.append([&"ui_cancel", "Back"]) # TR
	# HQ-B: the hand's tabs, the Heat terminal and the map key.
	if p_name == "hq":
		out.append([&"nudge_right", "Tabs"]) # TR
		out.append([&"rewind", "Heat"]) # TR
		out.append([&"cycle_target", KEY_PROMPT])
	out.append([&"open_settings", "Settings"]) # TR
	return out


## C7 (PB-PT-003b): a locked choice's price tag, with the currency named ("UNLOCKS · 60 SCHEMATICS").
static func unlock_price_words(cost: int) -> String:
	return TranslationServer.translate("UNLOCKS ·") + " " + TilePicker.ICON_SLOT + str(cost)  # the Schematics icon is drawn in the slot (W0 SCREENSFIX: one line, no word)


## C7: the New Campaign page's line on the unlock currency: its name, the balance held (the live
## campaign's Schematics; unlocks are bought from them at the HQ Black Market) and how it is earned.
static func unlock_balance_line(held: int) -> String:
	return TranslationServer.translate("%d held, earned in a campaign.") % held


## Parity NEWC-01..04 (designer 2026-10-05): the new campaign page is the art pass build's
## planning table (ported from art-m13-final scripts/ui/hq_scene.gd `show_start`, W8b) in the
## v2 kit. The pickers are tiles, every choice visible at once with locked ones showing their
## unlock (NEWC-01, NEWC-04: no dropdown, no popup list): Target as corporation tiles (hue
## stripe, crest, `Best ICE`), ICE as a big `- n +` stepper, Home server as tiles (house icon,
## lock, `UNLOCKS · cost`), Crew as portrait tiles (the class's v2 bust). Main's NEW CAMPAIGN
## title sticker stays (B1b pencil audit: the TRUST NO ONE pencil is gone, a joke in pencil, not a
## plan; review section f), and the one verb, START, is a pink vinyl sticker
## at the head's right end, where the eye ends (NEWC-02). The seed, today's run and the share
## codes are main's own and stay, on plain cyan terminals (lime is focus only, v2 §2.10); the
## share code row folds away under its terminal (NEWC-03). Choices come from the profile's
## unlocks as before (RunManager.available_*); a locked tile can't be picked.
func show_start() -> void:
	# The pickers' tile sizes at text scale 1.0 (px, they grow to hold their words) and the
	# crew's portrait swatch.
	# Art director (B5 fix 3, round 44): the target and home-server tiles are compact, five to a row at 1.0, so the
	# crew shows without scrolling beside the right column.
	const CORP_TILE := Vector2(172, 60)
	const CORP_TILE_BIG := Vector2(224, 76)  # from COMPACT_UP_TO up the page scrolls and the names need the room
	const COMPACT_UP_TO := 1.3
	const CORP_SWATCH := 36.0
	const HOME_TILE := Vector2(172, 52)
	const CREW_TILE := Vector2(176, 76)
	const CREW_SWATCH := 56.0
	# The START sticker's lettering size (px at 1.0) and tilt (degrees), the seed's top value.
	const START_PX := 36.0
	const START_TILT := 2.0
	const SEED_MAX := 999999
	# From this text scale today's run and the share codes stack (side by side the run's lines
	# wrapped in a narrow column).
	const CODES_STACK_FROM := 1.6
	# Today's run beside the share codes: its share of the row (the codes' is 1).
	const DAILY_SHARE := 0.6
	# B5 (round 44): the TRUST NO ONE slogan sticker's lettering (px at 1.0) and tilt; the right column's width
	# (today's run and the share codes beside the planning table, px at 1.0).
	const SLOGAN_PX := 18.0
	const SLOGAN_TILT := 3.0
	const SIDE_W := 260.0  # round 44: the right column is about a quarter of the page
	var lookup := RunManager.lookup()
	var profile := RunManager.profile
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	var head := HBoxContainer.new()
	head.name = "PageHead"
	head.add_theme_constant_override("separation", 24)
	# ART-10 4C (v2 §1.2, §2.10): the yellow title sticker. B1b (pencil audit): no pencil motto
	# here; pencil is for true plans (round 19), and TRUST NO ONE plans nothing.
	head.add_child(_title_sticker(tr("NEW CAMPAIGN"), "NEW CAMPAIGN"))
	# B5 (round 44 `new_campaign.png`): TRUST NO ONE is a small white-vinyl sticker slogan (a motto, not a plan:
	# never pencil); not a verb (no focus, no sweep).
	var slogan := VerbSticker.new(tr("TRUST NO ONE"), VerbSticker.Fill.WHITE, SLOGAN_PX, SLOGAN_TILT)
	slogan.pre_translated = true
	slogan.name = "Slogan"
	slogan.focus_mode = Control.FOCUS_NONE
	slogan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slogan.ambient_sweep = false
	slogan.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(slogan)
	var head_gap := Control.new()
	head_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(head_gap)
	box.add_child(head)
	var setup := CrtWindow.new(tr("NEW CAMPAIGN // [HQ] the deck is warm. Jack a campaign in."))
	setup.name = "PlanningTable"
	# B5 (round 44 `new_campaign.png`): today's run and the share codes in a column right of the planning table
	# (they stack under it at big text, as before).
	var table_row := HBoxContainer.new()
	table_row.name = "TableRow"
	table_row.add_theme_constant_override("separation", 14)
	setup.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table_row.add_child(setup)
	box.add_child(table_row)
	# B5 (review section f: "Dim the city behind"): the page pools the city under it (UiScrimPools, 0.55).
	UiScrimPools.mark_panel(box, true, false)
	# A group's head: its icon and words in terminal CAPS (cyan: the Cell's own system).
	var plan_head := func(words: String, icon: StringName) -> HBoxContainer:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UiTheme.SP_S)
		var mark := IconMark.standalone(icon, UiTheme.font_px(UiTheme.LABEL), PaletteSkins.chrome(Palette.NET_CYAN))
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(mark)
		row.add_child(Chrome.caps_label(words.to_upper(), UiTheme.LABEL, PaletteSkins.chrome(Palette.NET_CYAN)))
		return row
	# What unlocks a locked choice: the Black Market's price ("UNLOCKS · 80"), or the ICE every
	# corporation must be cleared at (REBEL_CELL's free unlock); the tooltip says where to buy.
	var unlock_words := func(u: ProfileUnlockData) -> String:
		if u != null and u.schematic_cost > 0:
			return unlock_price_words(u.schematic_cost)
		if u != null and u.requires_all_corporations_at_ice >= 0:
			return tr("OPENS AT ICE %d EVERYWHERE") % u.requires_all_corporations_at_ice
		return tr("LOCKED")
	var unlock_tip := func(u: ProfileUnlockData) -> String:
		if u == null:
			return ""
		if u.schematic_cost > 0:
			return "%s %s" % [TextDb.t(u, "description"), tr("Buy it at the HQ Black Market with campaign Schematics (%d).") % u.schematic_cost]
		return tr("Clear every corporation at ICE %d to open it.") % u.requires_all_corporations_at_ice
	# Locked choices after the open ones, cheapest first, then by id (deterministic).
	var locked_order := func(a: Resource, b: Resource) -> bool:
		var ua := CampaignRules.unlock_for(lookup, a)
		var ub := CampaignRules.unlock_for(lookup, b)
		# A price before a free, earned unlock; then the price; then the id.
		var fa := ua == null or ua.schematic_cost <= 0
		var fb := ub == null or ub.schematic_cost <= 0
		if fa != fb:
			return fb
		var ka: int = 0 if fa else ua.schematic_cost
		var kb: int = 0 if fb else ub.schematic_cost
		return ka < kb or (ka == kb and String(a.get("id")) < String(b.get("id")))
	# Each picker starts on the game's default choice (the daily run's, a share code's) when it
	# is open, else on the first open one.
	var pick_default := func(open: Array, id: StringName) -> int:
		for i in open.size():
			if open[i].get("id") == id:
				return i
		return 0
	# A locked tile refused: the toast says what it is and how it opens.
	var refused_note := func(i: int, pick: TilePicker) -> void:
		var t: Dictionary = pick.tiles[i]
		notify(tr("%s is locked. %s") % [String(t.get("name", "")), String(t.get("tip", t.get("unlock", "")))], true)
	# TARGET: every corporation, the open ones first (main's order); a locked REBEL_CELL stays
	# a secret (no spoiler, as the ICE records): CLASSIFIED, no crest.
	var corps := RunManager.available_corporations()
	var open_ids := {}
	var corp_tiles: Array[Dictionary] = []
	for corp in corps:
		open_ids[corp.id] = true
		corp_tiles.append({"name": TextDb.t(corp, "display_name"), "meta": tr("Best ICE: %s") % HudStats.ice_value(profile.best_ice_for(corp.id)),
			"corp": corp.id})
	var locked_corps: Array[Resource] = []
	for id in lookup.ids_of_class(&"CorporationData"):
		var corp := lookup.get_content(id) as CorporationData
		if corp != null and not open_ids.has(corp.id) and not RunManager.is_hibernated(corp.id):
			locked_corps.append(corp)
	locked_corps.sort_custom(locked_order)
	for res in locked_corps:
		var corp := res as CorporationData
		var u := CampaignRules.unlock_for(lookup, corp)
		var secret := corp.generated_from_profile
		corp_tiles.append({"name": tr("CLASSIFIED") if secret else TextDb.t(corp, "display_name"), "corp": corp.id, "redacted": secret,
			"locked": true, "unlock": unlock_words.call(u), "unlock_icon": StatIcon.SCHEMATICS if u != null and u.schematic_cost > 0 else &"", "tip": unlock_tip.call(u)})
	# C7 (PB-PT-003b): name the currency, show the balance, say how it is earned.
	var currency_note := Chrome.body_label(unlock_balance_line(RunManager.campaign.schematics if RunManager.campaign != null else 0), UiTheme.BODY, StatIcon.color_of(StatIcon.SCHEMATICS))  # W0 SCREENSFIX: body size, the Schematics color
	currency_note.name = "UnlockCurrencyNote"
	UiWrap.whole_words(currency_note)
	currency_note.mouse_filter = Control.MOUSE_FILTER_PASS
	currency_note.tooltip_text = UiTip.fold(tr("Schematics are the campaign's currency. Earn them from Server Racks, raid wins and spare Cycles; spend them on unlocks at the HQ Black Market."))
	# (on the Target head's row, at its right end: a row of its own pushed the crew past the screen's foot)
	var target_head: HBoxContainer = plan_head.call(tr("Target:"), StatIcon.MAP)
	setup.body.add_child(target_head)
	# W0 SCREENSFIX (art review): the currency line sits directly under the TARGET heading, left-aligned, with the HUD's Schematics icon.
	var currency_row := HBoxContainer.new()
	currency_row.name = "UnlockCurrencyRow"
	currency_row.add_theme_constant_override("separation", UiTheme.SP_S)
	var currency_icon := IconMark.new(StatIcon.SCHEMATICS, StatIcon.color_of(StatIcon.SCHEMATICS))
	currency_icon.custom_minimum_size = Vector2.ONE * currency_note.get_combined_minimum_size().y
	currency_row.add_child(currency_icon)
	currency_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	currency_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	currency_row.add_child(currency_note)
	setup.body.add_child(currency_row)
	var corp_pick := PlanningPicker.new(corp_tiles, 0, CORP_TILE if Settings.text_scale < COMPACT_UP_TO else CORP_TILE_BIG, CORP_SWATCH if Settings.text_scale < COMPACT_UP_TO else PlanningPicker.SWATCH_W)
	corp_pick.name = "CorporationPicker"
	corp_pick.value = pick_default.call(corps, RunManager.DEFAULT_CORPORATION)
	corp_pick.refused.connect(refused_note.bind(corp_pick))
	setup.body.add_child(corp_pick)
	# ICE: a big stepper fronting the spin box (each corporation has its own ICE ladder, GDD 3.4).
	var first_corp: StringName = corps[corp_pick.selected()].id if not corps.is_empty() else RunManager.DEFAULT_CORPORATION
	var cap := RunManager.ice_cap(first_corp)
	var ice_head: HBoxContainer = plan_head.call(tr("ICE difficulty (0-%d):") % cap, StatIcon.ICE)
	var ice_label := ice_head.get_child(1) as Label
	ice_label.mouse_filter = Control.MOUSE_FILTER_PASS
	ice_label.tooltip_text = UiTip.fold(tr("ICE is the difficulty ladder: each level adds a rule against the Cell. Clear a level to unlock the next one for this corporation."))
	setup.body.add_child(ice_head)
	var ice_spin := SpinBox.new()
	ice_spin.name = "IceSpin"
	ice_spin.min_value = 0
	ice_spin.max_value = cap
	ice_spin.value = 0
	var ice_row := HBoxContainer.new()
	ice_row.name = "IceRow"
	ice_row.add_theme_constant_override("separation", UiTheme.SP_M)
	ice_row.add_child(ValueStepper.new(ice_spin, "Ice"))
	var ice_text := _para(_ice_description(0))
	ice_text.name = "IceText"
	ice_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ice_row.add_child(ice_text)
	setup.body.add_child(ice_row)
	ice_spin.value_changed.connect(func(v: float) -> void: ice_text.text = _ice_description(int(v)))
	corp_pick.tile_chosen.connect(func(i: int) -> void:
		var corp_cap := RunManager.ice_cap(corps[i].id)
		ice_spin.max_value = corp_cap
		ice_label.text = (tr("ICE difficulty (0-%d):") % corp_cap).to_upper())
	# HOME SERVER: the variants, the open ones first.
	var variants := RunManager.available_home_variants()
	var home_tiles: Array[Dictionary] = []
	var locked_homes: Array[Resource] = []
	for v in variants:
		home_tiles.append({"name": TextDb.t(v, "display_name"), "icon": StatIcon.HOME, "tip": TextDb.t(v, "description")})
	for id in lookup.ids_of_class(&"HomeServerVariantData"):
		var v := lookup.get_content(id) as HomeServerVariantData
		if v != null and not variants.has(v):
			locked_homes.append(v)
	locked_homes.sort_custom(locked_order)
	for res in locked_homes:
		var u := CampaignRules.unlock_for(lookup, res)
		home_tiles.append({"name": TextDb.t(res, "display_name"), "icon": StatIcon.HOME, "locked": true, "unlock": unlock_words.call(u), "unlock_icon": StatIcon.SCHEMATICS if u != null and u.schematic_cost > 0 else &"",
			"tip": "%s %s" % [TextDb.t(res, "description"), unlock_tip.call(u)]})
	setup.body.add_child(plan_head.call(tr("Home server:"), StatIcon.HOME))
	var home_pick := PlanningPicker.new(home_tiles, 0, HOME_TILE)
	home_pick.name = "HomePicker"
	home_pick.value = pick_default.call(variants, RunManager.DEFAULT_HOME)
	home_pick.refused.connect(refused_note.bind(home_pick))
	setup.body.add_child(home_pick)
	# CREW: the first operative's class, as portraits.
	var classes := RunManager.available_classes()
	var class_tiles: Array[Dictionary] = []
	var locked_classes: Array[Resource] = []
	for cls in classes:
		class_tiles.append({"name": TextDb.t(cls, "display_name"), "class": cls.id, "tip": TextDb.t(cls, "description")})
	# V1f: a v2 (Waves) campaign lists no parked v1 classes: only the available ones.
	var v2_campaign := true  # S10: every campaign is a v2 (Waves) campaign
	for id in lookup.ids_of_class(&"ClassData"):
		var cls := lookup.get_content(id) as ClassData
		if cls != null and not classes.has(cls) and not v2_campaign:
			locked_classes.append(cls)
	locked_classes.sort_custom(locked_order)
	for res in locked_classes:
		var u := CampaignRules.unlock_for(lookup, res)
		class_tiles.append({"name": TextDb.t(res, "display_name"), "class": res.get("id"), "locked": true, "unlock": unlock_words.call(u), "unlock_icon": StatIcon.SCHEMATICS if u != null and u.schematic_cost > 0 else &"",
			"tip": "%s %s" % [TextDb.t(res, "description"), unlock_tip.call(u)]})
	setup.body.add_child(plan_head.call(tr("Crew:"), StatIcon.OPERATIVE))
	var class_pick := PlanningPicker.new(class_tiles, 0, CREW_TILE, CREW_SWATCH)
	class_pick.name = "ClassPicker"
	class_pick.value = pick_default.call(classes, RunManager.DEFAULT_CLASS)
	class_pick.refused.connect(refused_note.bind(class_pick))
	setup.body.add_child(class_pick)
	# The city seed (ART-10 4C, audit P3: the words say what it does, with a tooltip).
	var seed_row := HBoxContainer.new()
	seed_row.name = "SeedRow"
	seed_row.add_theme_constant_override("separation", UiTheme.SP_S)
	var seed_label := Chrome.caps_label(tr("City seed (same seed, same city):").to_upper(), UiTheme.LABEL, PaletteSkins.chrome(Palette.NET_CYAN))
	seed_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seed_label.mouse_filter = Control.MOUSE_FILTER_PASS
	seed_label.tooltip_text = UiTip.fold(tr("The seed builds the campaign's city and runs: the same seed gives the same campaign. Share it with a friend to play the same city."))
	seed_row.add_child(seed_label)
	var seed_spin := SpinBox.new()
	seed_spin.min_value = 0
	seed_spin.max_value = SEED_MAX
	seed_spin.value = 1
	seed_spin.name = "SeedSpin"
	seed_spin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seed_row.add_child(seed_spin)
	var next_seed := _icon(_button(tr("Next seed"), func() -> void: seed_spin.value = int(seed_spin.value) + 1), StatIcon.RUNS)
	next_seed.tooltip_text = UiTip.fold(tr("Try the next city: the seed goes up by one."))
	next_seed.name = "SeedNext"
	seed_row.add_child(next_seed)
	setup.body.add_child(seed_row)
	# START: the one verb, a pink vinyl sticker at the head's right end (NEWC-02).
	var start_btn := VerbSticker.new(tr("START"), VerbSticker.Fill.PINK, START_PX, START_TILT)
	start_btn.pre_translated = true
	start_btn.name = "StartCampaign"
	start_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	start_btn.tooltip_text = UiTip.fold(tr("Start a new campaign with this plan: the target, ICE, home server, crew and city seed."))
	start_btn.pressed.connect(func() -> void:
		var ci := corp_pick.selected()
		var hi := home_pick.selected()
		var ki := class_pick.selected()
		new_campaign(int(seed_spin.value), int(ice_spin.value), variants[hi].id if hi < variants.size() else RunManager.DEFAULT_HOME,
			classes[ki].id if ki < classes.size() else RunManager.DEFAULT_CLASS,
			corps[ci].id if ci < corps.size() else RunManager.DEFAULT_CORPORATION))
	head.add_child(start_btn)
	# Today's run and the share codes, side by side on plain cyan terminals (NEWC-03).
	var code_split := BoxContainer.new()
	code_split.name = "CodesSplit"
	code_split.add_theme_constant_override("separation", 14)
	if Settings.text_scale >= CODES_STACK_FROM:
		code_split.vertical = true
		box.add_child(code_split)
	else:
		code_split.vertical = true  # B5: a column beside the planning table
		code_split.custom_minimum_size.x = SIDE_W
		code_split.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		table_row.add_child(code_split)
	var daily := CrtWindow.new(tr("TODAY'S RUN"))
	daily.name = "DailyRun"
	daily.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	daily.size_flags_stretch_ratio = DAILY_SHARE
	daily.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	code_split.add_child(daily)
	var today := Time.get_date_dict_from_system()
	var daily_seed := CampaignCode.daily_seed(today["year"], today["month"], today["day"])
	daily.tag_label.text = "%04d-%02d-%02d" % [today["year"], today["month"], today["day"]]
	for line in daily_lines(daily_seed):
		daily.body.add_child(_label(line))
	var daily_btn := _icon(_button(tr("Daily run"), func() -> void: new_campaign(daily_seed)), StatIcon.PLAY)
	daily_btn.name = "DailyRunButton"
	daily_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	daily.body.add_child(daily_btn)
	var codes := CrtWindow.new(tr("SHARE CODES"))
	codes.name = "ShareCodes"
	codes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	codes.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	code_split.add_child(codes)
	codes.body.add_child(_para(tr("A share code holds a whole plan: target, ICE, city seed, home server and crew.")))
	# The code row folds away under its toggle (the build's SHARE CODES drawer).
	var code_row := HFlowContainer.new()
	code_row.name = "CodesRow"
	code_row.visible = false
	var code_edit := LineEdit.new()
	code_edit.name = "CodeEdit"
	code_edit.placeholder_text = tr("RC1-corporation-ice-seed-home-class")
	code_edit.custom_minimum_size.x = CODE_FIELD_MIN
	# M14 12Q-MENUS (QA matrix P3: at 2.0 the placeholder read "RC1-corporation-ice-s"): the field is as wide as its
	# whole placeholder at the text size (the row wraps Start from code under it when it must).
	var fit_code := func() -> void:
		if code_row.is_visible_in_tree() and code_row.size.x > 0.0:
			code_edit.custom_minimum_size.x = code_field_width(code_edit)
	code_row.resized.connect(fit_code)
	code_row.visibility_changed.connect(fit_code)
	# Esc leaves the field (a focused LineEdit would otherwise swallow it).
	code_edit.gui_input.connect(func(ev: InputEvent) -> void:
		if ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("open_settings"):
			code_edit.release_focus()
			code_edit.accept_event()
			UiFocus.focus_first(_panel))
	code_row.add_child(code_edit)
	code_row.add_child(_icon(_button(tr("Start from code"), func() -> void: start_from_code(code_edit.text)), StatIcon.PLAY))
	var codes_toggle := _icon(_button(tr("Enter a share code"), func() -> void:
		code_row.visible = not code_row.visible
		UiFocus.link_layout(_panel)
		if code_row.visible:
			code_edit.grab_focus.call_deferred()), StatIcon.MORE)
	codes_toggle.name = "CodesToggle"
	codes_toggle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	codes.body.add_child(codes_toggle)
	codes.body.add_child(code_row)
	var lower := HBoxContainer.new()
	lower.add_theme_constant_override("separation", 14)
	box.add_child(lower)
	var menu := CrtWindow.new(tr("CYBERDECK"))
	menu.custom_minimum_size.x = 300
	menu.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	lower.add_child(menu)
	var records := CrtWindow.new(tr("PROFILE // RECORDS"), Palette.CELL_PINK)
	records.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lower.add_child(records)
	if RunManager.has_save():
		menu.body.add_child(_icon(_button(tr("Resume saved campaign"), resume), StatIcon.CONTINUE))
	var p := profile
	records.body.add_child(_para(tr("Profile: %d campaigns started, %d won, %d lost; %d runs completed, %d operatives lost, raids %d/%d; best ICE %s.") % [
		p.campaigns_started, p.campaigns_won, p.campaigns_lost, p.runs_completed, p.operatives_lost, p.raids_won, p.raids_lost, HudStats.ice_value(p.best_ice)]))
	records.body.add_child(_para(ice_records_text()))
	var unlock_names := PackedStringArray()
	for uid in p.unlocks:
		var ud := lookup.get_content(uid) as ProfileUnlockData
		unlock_names.append(TextDb.t(ud, "display_name") if ud != null else String(uid))
	records.body.add_child(_para(tr("Unlocks: %s") % (", ".join(unlock_names) if not unlock_names.is_empty() else tr("none yet (buy them at HQ with campaign Schematics)"))))
	var options_btn := _button(tr("Options"), open_settings)
	InputPrompt.inside(options_btn, &"open_settings")  # W4-PROMPTS-2: the shared chip, not text in the button
	options_btn.name = "OptionsButton"
	menu.body.add_child(_icon(options_btn, StatIcon.SETTINGS))
	# HQ-B (Q9): the Codex is the pause menu's (one Codex); this button opens it there.
	menu.body.add_child(_icon(_button(tr("Codex"), open_codex), StatIcon.CODEX))
	menu.body.add_child(_icon(_button(tr("Back to title"), RunManager.go_to_title), StatIcon.EXIT))
	_as_menu(menu.body)
	_set_panel(box, "start")
	# B9: at 2.0 the page is far taller than the screen and START scrolls away with its head: it
	# is pinned in a bar under the page instead (1.0 and 1.6 keep it in the head).
	if Settings.text_scale >= START_PIN_FROM - 0.001 and start_btn.get_parent() == head:
		head.remove_child(start_btn)
		_start_bar.add_child(start_btn)
		# W1R1-MISC: the pinned START keeps the sticker safe margin from the right and bottom edges.
		var gap := Control.new()
		gap.name = "StartMargin"
		gap.custom_minimum_size = Vector2(Fx.sticker_margin(), 0.0)
		_start_bar.add_child(gap)
		start_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_start_bar.custom_minimum_size.y = start_btn.get_combined_minimum_size().y + Fx.sticker_margin()
		_start_bar.visible = true


## M14 12Q-MENUS: the share-code field's width (px): its whole placeholder at its font, its box's margins and a
## caret's room, at least CODE_FIELD_MIN, never past its row.
static func code_field_width(edit: LineEdit) -> float:
	var words := edit.get_theme_font(&"font").get_string_size(edit.placeholder_text, HORIZONTAL_ALIGNMENT_LEFT, -1, edit.get_theme_font_size(&"font_size")).x
	var box := edit.get_theme_stylebox(&"normal")
	var w := ceilf(words + (box.get_minimum_size().x if box != null else 0.0) + edit.get_theme_constant(&"caret_width") + CODE_FIELD_SLACK)
	var row := edit.get_parent() as Control
	var most := row.size.x if row != null and row.size.x > 0.0 else w
	return clampf(w, minf(CODE_FIELD_MIN, most), maxf(most, CODE_FIELD_MIN))


const CODE_FIELD_MIN := 360.0
const CODE_FIELD_SLACK := 8.0


## Today's daily run as display lines: the fixed setup, then the day's modifiers (the
## list is empty until daily modifiers are designed; DECISIONS.md open question).
func daily_lines(seed: int) -> PackedStringArray:
	var lines := PackedStringArray()
	lines.append(tr("> SEED     %d") % seed)
	lines.append(tr("> TARGET   %s") % TextDb.t(RunManager.lookup().get_content(RunManager.DEFAULT_CORPORATION), "display_name"))
	lines.append(tr("> ICE      0"))
	lines.append(tr("> HOME     %s") % TextDb.t(RunManager.lookup().get_content(RunManager.DEFAULT_HOME), "display_name"))
	lines.append(tr("> CREW     %s") % TextDb.t(RunManager.lookup().get_content(RunManager.DEFAULT_CLASS), "display_name"))
	var mods := daily_modifiers(seed)
	lines.append(tr("> MODIFIERS"))
	if mods.is_empty():
		lines.append(tr("    none today"))
	for m in mods:
		lines.append("    + %s" % m)
	return lines


## The day's modifier descriptions (none yet: the daily run fixes only the seed).
func daily_modifiers(_seed: int) -> PackedStringArray:
	return PackedStringArray()


## The cumulative ICE ladder up to `level`, one line.
func _ice_description(level: int) -> String:
	if level <= 0:
		return tr("ICE 0: the baseline rules.")
	var parts := PackedStringArray()
	for l in RunManager.config().ice_ladder:
		if l != null and l.level <= level and l.description != "":
			parts.append("%d %s" % [l.level, TextDb.t(l, "description")])
	return tr("ICE %d: %s") % [level, " | ".join(parts)]


## HQ-B (M14, HQ redesign direction B "THE HAND", designer rulings 2026-10-05): the HQ is the
## live 3D city at the RAID band (the raid setup's view, 6w), and the Grid page folds into it.
## Over the city: the raid's paper work order at the top left while one is pending (RAID
## SETUP under it), the hand of cards along the foot behind its CREW / MARKET / DEFENCE tabs,
## the selected Site's card at the right over the one pink sticker slot (JACK IN), and the
## minimap with the folded MAP KEY at the top right. Click a Site (or step them with the pad
## on the map), pick the runner's card, press JACK IN. Every action goes through the rules.
## The DEFENCE tab with a raid pending is the raid setup on this same page (`show_raid`).
func show_hq() -> void:
	if RunManager.campaign == null:
		show_start()
		return
	# Back from the raid setup (B, the CREW tab, a page that left it): the crew's hand.
	if hand_tab == HandTab.DEFENCE and not RunManager.campaign.pending_raids.is_empty():
		hand_tab = HandTab.CREW
	_build_hq_page("hq")


## HQ-B: builds the HQ page as `page_name`: "hq" (the CREW / MARKET / DEFENCE hands) or "raid"
## (the DEFENCE hand as the raid setup, in place: the same city, camera, card row and slot).
func _build_hq_page(page_name: String) -> void:
	if tide_raid_pending():  # Phase 3: a Solace raid is played on its own screen
		show_tide_raid()
		return
	# v2 port S7 (GDD 5.3): a rank-up pick is owed: its page comes before the HQ.
	if page_name == "hq" and CampaignRules.rank_pick_operative(RunManager.campaign, RunManager.config()) != null:
		show_rank_pick()
		return
	# CITY-A2 r2: the city takes the campaign's city seed before the page lays out and fits on it (the poll would switch
	# it a moment later: the Sites' lots, and so the fit, moved under a framing that should hold).
	if wireframe != null and wireframe.city != null:
		wireframe.city.follow_city_seed()
	var c := RunManager.campaign
	var corp := RunManager.corporation
	var cfg := RunManager.config()
	var raid_mode := page_name == "raid"
	# The camera stays where the player left it when the same page rebuilds (a pick, a buy, a tab).
	var keep := _city_frame() if panel_name in HQ_PAGES and city_overlay != null and is_instance_valid(city_overlay) else {}
	# The DEFENCE hand's setup and back: the same camera, corrected only if what the map shows
	# no longer sits in its room (the setup's map fits its network and the raid's routes).
	var switched := not keep.is_empty() and panel_name != page_name
	var shown_before := _built_selection if not keep.is_empty() else &""
	_sync_previews()
	# ANIM-R4 H10: what the pages this one leads to need is made ahead.
	AudioDirector.prewarm_music(["raid", "netrun", "combat"], c.corporation_id)
	if not raid_mode:
		_warm_previews.call_deferred()
	_jack_button = null
	var launchable := RunManager.launchable_sites()
	launchable.append_array(RunManager.patrol_sites())
	if selected_site == &"" or CampaignRules.site_data(corp, selected_site) == null:
		selected_site = idle_pick(launchable)
	# HQ-B (e): a saved run waiting: its Site is the selection (its resume jacks along that link).
	if RunManager.has_active_run() and not raid_mode and CampaignRules.site_data(corp, resume_site()) != null:
		selected_site = resume_site()
	if selected_op() != null:
		selected_operative = selected_op().id
	if selected_site != _built_selection:
		card_page = 0  # 12Q-HQ: a new selection opens its card on its first page
	var pending := RunManager.pending_raid()
	var raid: RaidData = CampaignRules.raid_data(pending, RunManager.lookup()) if not pending.is_empty() else null
	var projection: RaidResolver.RaidResult = RunManager.project_raid() if not pending.is_empty() else null
	var page := Control.new()
	page.name = "HqPage"
	hq_page = page
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# The map cursor: the pad's place on the map (left / right step the Sites, the map follows).
	var cursor := HqMapCursor.new()
	cursor.name = "MapCursor"
	cursor.stepped.connect(_cursor_step)
	cursor.tooltip_text = UiTip.fold(UiTip.for_input(tr("The city: click a Site to select it; the wheel zooms, a drag pans."),
		tr("The city: left and right step through the Sites; down to the hand.")))
	page.add_child(cursor)
	# The work order while a raid is pending (corp paper), RAID SETUP under it; in the setup the
	# whole forecast with the Cell's stamp.
	if raid != null:
		# It scrolls inside its room at big text (the map keeps its part).
		var order := VBoxContainer.new()
		order.name = "WorkOrder"
		order.add_theme_constant_override("separation", 8)
		order.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var paper_scroll := ScrollContainer.new()
		paper_scroll.name = "WorkOrderPaper"
		paper_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		paper_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		paper_scroll.follow_focus = true  # YOUR NETWORK's rows in the setup (the pad)
		paper_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		order.add_child(paper_scroll)
		var paper := VBoxContainer.new()
		paper.name = "WorkOrderBox"
		paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		paper_scroll.add_child(paper)
		# B3 (review Q9, round 44 `raid_setup.png`): YOUR NETWORK is in the right column under
		# THREAT INTEL (`_defence_cards`); the left column is the title's work order alone.
		if raid_mode:
			# Room for the paper's clip over the paper (parity RAID-02).
			var clip_room := Control.new()
			clip_room.name = "ClipRoom"
			clip_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
			clip_room.custom_minimum_size.y = maxf(RaidPaper.CLIP_TOP * Settings.text_scale - HqLayout.MARGIN, 0.0)  # the page margin holds the rest of the clip
			paper.add_child(clip_room)
		if raid_mode:
			# BIG-TEXT: the work order is built to fit its room (`_fit_order`): smaller down to the
			# floor, then folded to title + TARGET + UNITS with a MORE tab for the rest. BIG-TEXT b:
			# a folded page is never smaller than the text at 1.0 (`HqLayout.base_floor`).
			var order_fit := FitBuildBox.new()
			order_fit.name = "WorkOrderFit"
			order_fit.builder = func(_m: float, d: int) -> Control: return _raid_card(raid, pending, projection, false, d)
			# Whole, else folded in two pages, else in three (each page never under the 1.0 size).
			order_fit.details = [0, FitBuildBox.fold(2), FitBuildBox.fold(3)]
			order_fit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			# BIG-TEXT b (art director): the tab that turns a folded work order to its other page, a
			# paper index tab out of the sheet's foot (under the footer, never over its redactions or
			# meta line), turned with the sheet; shown only when the order is folded. A MenuChip:
			# pad and keyboard reach it, linked to the map cursor (`_fit_order`).
			var more := PaperIndexTab.new(ORDER_MORE)
			more.name = "OrderMore"
			more.tuck = HqLayout.PAGE_TAB_TUCK * Settings.text_scale
			more.refit()
			more.visible = false
			more.tooltip_text = UiTip.fold(tr("The rest of the work order: the forecast, what it would cost."))
			more.pressed.connect(toggle_order_page)
			order_fit.add_child(more)
			order_fit.tab = more
			order_fit.tab_tuck = more.tuck
			order_fit.fit(HqLayout.ORDER_WIDTH * HqLayout.words_scale(Settings.text_scale), INF)
			paper.add_child(order_fit)
		else:
			paper.add_child(_raid_card(raid, pending, projection, true))
		var setup := MenuChip.new(tr("RAID SETUP"), "", Palette.CELL_PINK)
		setup.name = "RaidSetup"
		InputPrompt.inside(setup, &"toggle_ring")
		setup.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		setup.pressed.connect(show_raid)
		setup.tooltip_text = UiTip.fold(tr("RAID SETUP: a raid is coming along the red pencil routes: set up the defense."))
		setup.visible = not raid_mode
		order.add_child(setup)
		page.add_child(order)
		if raid_mode:
			# A-073: the forecast chip is the page's own child, placed beside the paper (`_place_forecast_chip`),
			# so it takes no room from the work order (it keeps its pre-chip size, rows and stamps).
			page.add_child(_forecast_chip(projection))
	# The hand: its tabs and the cards of the deck picked.
	page.add_child(_hand_tabs())
	var hand := ScrollContainer.new()
	hand.name = "Hand"
	hand.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hand.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	hand.follow_focus = true
	hand.mouse_filter = Control.MOUSE_FILTER_PASS
	var cards := HBoxContainer.new()
	cards.name = "HandCards"
	cards.alignment = BoxContainer.ALIGNMENT_BEGIN
	cards.add_theme_constant_override("separation", roundi(HqLayout.GAP * 2.0 * HqLayout.object_scale(Settings.text_scale)))
	cards.custom_minimum_size.y = (HqLayout.CARD.y + HqLayout.LIFT + CrewHandCard.TAG_ROOM) * HqLayout.object_scale(Settings.text_scale)
	hand.add_child(cards)
	page.add_child(hand)
	if raid_mode:
		_fill_defence_hand(cards)
	else:
		match hand_tab:
			HandTab.MARKET:
				_fill_market_hand(cards)
			HandTab.DEFENCE:
				_fill_armory_hand(cards)
			_:
				_fill_crew_hand(cards, launchable)
	for k in cards.get_children():
		(k as Control).size_flags_vertical = Control.SIZE_SHRINK_END  # on the hand's foot
	# 12Q-HQ (L30, L53): a hand wider than its box pages (HandPager, `_place_hq`); this tab turns it.
	if not raid_mode:
		var hand_more := _page_tab(HandPager.TAB_NAME, tr("The hand's next page: the rest of the cards and offers."), turn_hand_page)
		if Settings.text_scale < TAB_LINE_BELOW - 0.001:
			cards.add_child(hand_more)  # at the row's end (the tabs carry their counts)
		else:
			# At big text it heads the tabs column (one-line tabs leave it the room): the row keeps its width.
			var deck_tabs := page.get_node("HandTabs") as VBoxContainer
			hand_more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hand_more.alignment = HORIZONTAL_ALIGNMENT_CENTER
			deck_tabs.add_child(hand_more)
			deck_tabs.move_child(hand_more, 0)
	# The card column: the selected Site's card (its facts, IF CLEARED, its actions); in the
	# setup THREAT INTEL and YOUR NETWORK. It scrolls inside its room at big text (the minimap
	# and the key keep theirs).
	var column := ScrollContainer.new()
	column.name = "CardColumn"
	column.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	column.follow_focus = true
	column.mouse_filter = Control.MOUSE_FILTER_PASS
	var stack := VBoxContainer.new()
	stack.name = "CardStack"
	stack.alignment = BoxContainer.ALIGNMENT_END
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Room round the cards for their glow and scrim (the scroll clips at its edge).
	var card_margin := MarginContainer.new()
	card_margin.name = "CardMargin"
	card_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		# B3: the raid setup's column keeps only the backing's side room (THREAT INTEL and YOUR NETWORK fit at 1.6).
		var share := 2.0 if not raid_mode else (1.0 if side in ["margin_left", "margin_right"] else 0.0)
		card_margin.add_theme_constant_override(side, roundi(DecryptedHoloPanel.BACKING_OUT * share))
	card_margin.add_child(stack)
	column.add_child(card_margin)
	var site := CampaignRules.site_data(corp, selected_site)
	if raid_mode:
		_defence_cards(stack, raid, pending, projection)
	elif site != null:
		var card := _site_card(site, launchable, c.living_operatives(), _node_choices())
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stack.add_child(card)
	page.add_child(column)
	if site != null and not raid_mode:
		# 12Q-HQ (L31-L34): a card taller than its column pages its rows (CardPager); this tab turns
		# it, placed with the column (`_place_card_tab`) and drawn over it.
		page.add_child(_page_tab(CARD_TAB_NAME, tr("The card's next page: the rest of its rows and actions."), turn_card_page))
	# The verb slot: the one pink sticker (JACK IN for a runnable Site, a saved run's resume;
	# START DEFENSE with Speed / Skip in the setup).
	var verb_sites: Array[SiteData] = []
	if not raid_mode:
		verb_sites = launchable
	page.add_child(_verb_slot(site if not raid_mode else null, verb_sites, raid_mode))
	# The pirate radio as one ON AIR line (Q7) at the foot, under the hand.
	var dj_line := Dialogue.line("dj", RC.Voice.NARRATOR, c.corporation_id, &"", c.runs_started + c.runs_completed * 7)
	var dj_text := Dialogue.voice_text(dj_line) if dj_line != null else tr("lo-fi loop: HQ")
	var ticker := OnAirTicker.new(PackedStringArray([dj_text, tr("vs %s | ICE %d%s") % [TextDb.t(corp, "display_name"), c.ice_level, tr(" | ASSIST") if c.is_assisted() else ""]]))
	ticker.name = "OnAir"
	ticker.tooltip_text = UiTip.fold("%s\n%s" % [dj_text, campaign_code_line()])
	ticker.mouse_filter = Control.MOUSE_FILTER_PASS
	page.add_child(ticker)
	# B4 (D7, bible 4.13): the corp news as a holo toast at the foot (hidden until news comes).
	page.add_child(CorpNewsToast.new(c.corporation_id))
	_mark_scrim(page)
	_set_panel(page, page_name)
	page.resized.connect(_place_hq)
	for piece in page.get_children():
		if piece is Control:
			(piece as Control).minimum_size_changed.connect(_queue_place_hq)
	for deep in ["WorkOrder/WorkOrderPaper/WorkOrderBox", "Hand/HandCards", "CardColumn/CardMargin/CardStack"]:
		var n := page.get_node_or_null(deep) as Control
		if n != null:
			n.minimum_size_changed.connect(_queue_place_hq)
	# The map on the city: every Site as its v4 marker, the Cell's nodes as their raid sockets
	# on uplink pads; a pending raid's routes as red pencil: dashed (a what-if) at the HQ, solid
	# with each node's forecast in the setup.
	var g := hq_graph(projection if raid_mode else null)
	if not raid_mode:
		g = hq_idle_graph(g)
	_mount_city_map(g["nodes"], g["edges"], CityMapOverlay.Look.ISOLATE, keep.get("anchor", HQ_ANCHOR), keep.get("scale", 1.0),
		keep.get("focus", Vector2.INF))
	if raid_mode:
		# B3 (review D5, the clutter rule): no node tags on the raid map (status on the node; the
		# name is the tooltip; a row lit from YOUR NETWORK or the pad shows its node's name).
		city_overlay.tag_rule = CityMapOverlay.TagRule.LIT
	city_overlay.selected_id = selected_site
	city_overlay.boss_exploits = Vector2i(c.exploits.size(), cfg.min_exploits_for_breach)
	if not raid_mode:
		# B4 (D7): a hidden Site leaves no disc on the ground decal either.
		city_overlay.decal_shown_only = true
		# B3's clutter rule (D7): at most one tag, the selection's; the lit (hovered) Site's too.
		city_overlay.tag_rule = CityMapOverlay.TagRule.FOCUS
		city_overlay.prereq_ids = prereqs_of(selected_site)  # W3-GRID (C4)
		# The selection is marked by its vignette and its tag; the lime ring only while the pad /
		# keyboard is on the map (the MapCursor has the focus).
		var cursor_node := page.get_node("MapCursor") as Control
		city_overlay.select_ring_shown = cursor_node.has_focus()
		var ov := city_overlay
		cursor_node.focus_entered.connect(func() -> void:
			if is_instance_valid(ov):
				ov.select_ring_shown = true)
		cursor_node.focus_exited.connect(func() -> void:
			if is_instance_valid(ov):
				ov.select_ring_shown = false)
		city_overlay._feed_decal()
	if raid_mode:
		city_overlay.node_clicked.connect(func(id: StringName) -> void:
			if RunManager.campaign.grid.is_claimed(id):
				select_target(id))
	else:
		city_overlay.node_clicked.connect(select_site)
		city_overlay.node_hovered.connect(_hq_hover_tag)
	_mount_hq_routes(projection, raid_mode)
	_mount_node_marks(RaidNodeMarks.of_grid(c.grid))
	wireframe.city.set_city_life(GridCityLife.of(c, corp, cfg))
	_mount_hq_map_tools(page, g)
	if not raid_mode:
		_mount_plan_pencil(page, site, launchable)
	hq_map_mode(true)
	_place_hq()
	_sync_hq_band()
	_built_selection = selected_site
	if keep.is_empty():
		_hq_fit_pending = true
		_hq_fit_passes = 0
		if not get_tree().process_frame.is_connected(fit_hq_map):
			get_tree().process_frame.connect(fit_hq_map, CONNECT_ONE_SHOT)
	elif switched:
		_hq_fit_pending = true
		_hq_fit_passes = 1  # corrections only: the camera holds when the map already fits
		if not get_tree().process_frame.is_connected(fit_hq_map):
			get_tree().process_frame.connect(fit_hq_map, CONNECT_ONE_SHOT)
	else:
		wireframe.ease_camera()
		# The map follows a new selection (a Site or the setup's target picked off the map: the
		# pad's cursor, a YOUR NETWORK row) once the page is laid out.
		if selected_site != shown_before:
			_follow_selected.call_deferred()
	if raid_mode:
		_register_raid_drops(c.grid.claimed_ids(), hand)
		set_page_prompts(prompts_for("raid") + [[&"cycle_target", KEY_PROMPT]])
		# ANIM-R1 M2: the playout's zoomed map baked behind the setup, so START DEFENSE opens onto
		# a city that is already there.
		_prebake_playout.call_deferred(c, null)
	else:
		_register_hq_drops_b(launchable)
		tell_new_beats()  # HQ-B (f, Q8): a beat revealed since the HQ last showed: corp news
		_hq_idle()
	_link_hq_focus(page)
	if _hq_focus != "":
		_focus_named.call_deferred(_hq_focus)
		_hq_focus = ""
	if _last_warned_raid != String(pending.get("raid_id", "")) and not pending.is_empty():
		_last_warned_raid = String(pending.get("raid_id", ""))
		# G2R-7 (D7, bible 4.13): corp news is the holo toast at the foot, on the raid setup too: never a
		# standing band under the title.
		intercept_raid_warning(StringName(String(pending.get("raid_id", ""))))


## HQ-B: the pages that are the HQ (its hands, and the DEFENCE hand's raid setup).
const HQ_PAGES: Array[String] = ["hq", "raid"]


## HQ-B: the one call point where the HQ (and its raid setup) turns the city's map mode on
## (designer ruling 2026-10-05: raid and netrun views grey the city and lower its opacity so the
## nodes and links pop). S-MAPVIEW's map mode follows the view band (on at RAID / NETRUN): the HQ
## holds the RAID band, zoomed out past the raid range the GRID band (Q4: the whole city, map
## mode off). The HQ draws no dimming of its own.
func hq_map_mode(on: bool) -> void:
	if on:
		_sync_hq_band()


## HQ-B: the hand's decks behind the tabs.
enum HandTab { CREW, MARKET, DEFENCE }
## The deck the hand shows (kept across rebuilds).
var hand_tab: int = HandTab.CREW
## The tabs' words (translation keys).
const TAB_WORDS: Array[String] = ["CREW", "MARKET", "DEFENSE"] # TR
## Node-name ids of the hand tabs (kept as shipped; the shown words are TAB_WORDS).
const TAB_IDS: Array[String] = ["CREW", "MARKET", "DEFENCE"]
## From this text scale the tabs show their word only (the count in the tooltip).
const TAB_LINE_BELOW := MapLegend.FOLD_SCALE
## Where the camera frames the HQ's map before its fit (screen share), and the frame waiting.
const HQ_ANCHOR := Vector2(0.45, 0.42)
var _hq_fit_pending: bool = false
## A control to focus once the HQ page is rebuilt (the map cursor after a step, a card).
var _hq_focus: String = ""
## The map tools on the HQ page: the minimap terminal and the folded MAP KEY line.
var hq_minimap: CityMinimap = null
var hq_legend: MapLegend = null
## HQ-B: the HQ page on screen (its name may take a suffix while the last one is freed).
var hq_page: Control = null


## The city camera's frame now: {scale, focus, anchor}.
func _city_frame() -> Dictionary:
	var city := wireframe.city
	return {"scale": city.scale.x, "focus": city.focus_grid if city.focus_grid != Vector2.INF else Vector2.INF, "anchor": city.focus_anchor}


## HQ-B: the tabs, one MenuChip each with its count under the word (CREW 3 / 4, MARKET the
## Schematics, DEFENCE the raids pending or the Armory); the open one is filled. LB / RB
## (Q / E) switch them.
func _hand_tabs() -> VBoxContainer:
	var c := RunManager.campaign
	var cfg := RunManager.config()
	var tabs := VBoxContainer.new()
	tabs.name = "HandTabs"
	tabs.add_theme_constant_override("separation", 6)
	tabs.alignment = BoxContainer.ALIGNMENT_END
	# W3-HQ R7: CREW's count and MARKET's Schematics are the top bar's; only DEFENSE keeps its line.
	var lines := ["", "",
		(tr("RAID %d") % c.pending_raids.size()) if not c.pending_raids.is_empty() else armory_words()]
	var tips := [UiTip.for_input(tr("CREW: your operatives as cards. Pick the runner, drag a card onto one of your nodes to station them."),
			tr("CREW: your operatives as cards. Pick the runner; pick a card up and move it onto one of your nodes to station them.")),
		tr("MARKET: recruits, the next run's boosts and Profile unlocks, paid in Schematics."),
		tr("DEFENSE: the Armory's defense cards; with a raid pending, the raid setup.")]
	for i in TAB_WORDS.size():
		var hot := i == HandTab.DEFENCE and not c.pending_raids.is_empty()
		# At big text the count under the word goes to the tooltip (the column keeps the hand's
		# height; the top bar shows the same numbers).
		var small := Settings.text_scale < TAB_LINE_BELOW - 0.001
		var tab := MenuChip.new(tr(TAB_WORDS[i]), lines[i] if small else "", Palette.CELL_PINK if hot else PaletteSkins.chrome(Palette.NET_CYAN))
		tab.pre_translated = true
		tab.name = "Tab_%s" % TAB_IDS[i]
		tab.plate = &"tab"  # ui31.tabs: the open one filled
		tab.refit()
		tab.selected = i == hand_tab
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.alignment = HORIZONTAL_ALIGNMENT_CENTER
		tab.tooltip_text = UiTip.fold(tips[i] if small or lines[i] == "" else "%s (%s)" % [tips[i], lines[i]])
		tab.pressed.connect(open_hand.bind(i))
		tabs.add_child(tab)
	return tabs


## HQ-B: shows deck `tab` in the hand (CREW, MARKET, DEFENCE). DEFENCE with a raid pending is
## the raid setup.
func open_hand(tab: int) -> void:
	if tab == HandTab.DEFENCE and RunManager.campaign != null and not RunManager.campaign.pending_raids.is_empty():
		hand_tab = tab
		show_raid()
		return
	if tab != hand_tab:
		hand_page = 0  # 12Q-HQ: another deck opens on its first page
	hand_tab = tab
	_hq_focus = "Tab_%s" % TAB_IDS[tab]
	if panel_name in HQ_PAGES:
		wireframe.hold_camera()
	show_hq()


## v2 port S7 (GDD 7.4): the DOSEs the next netrun carries from the defense deck: held, and a 0..min(carry max, held)
## choice that sets `RunManager.launch_doses`. Null when the campaign is not v2 or no DOSE is held.
func _dose_row(c: CampaignState) -> Control:
	if not SolaceTideCampaign.active(c):
		return null
	var held: int = c.corp_theme.solace.tide.dose_cards().size()
	var top := mini(RunManager.config().dose_carry_max, held)
	if held <= 0 or top <= 0:
		RunManager.launch_doses = 0
		return null
	RunManager.launch_doses = clampi(RunManager.launch_doses, 0, top)
	var row := HBoxContainer.new()
	row.name = "DoseCarry"
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 6)
	var word := _label(tr("DOSE: %d held, carry") % held)
	word.name = "DoseHeld"
	word.add_theme_color_override(&"font_color", HudSkin.TERMINAL_TEXT)
	row.add_child(word)
	var count := _label(str(RunManager.launch_doses))
	count.name = "DoseCount"
	var less := _button("-", Callable())
	var more := _button("+", Callable())
	less.name = "DoseLess"
	more.name = "DoseMore"
	var sync := func() -> void:
		count.text = str(RunManager.launch_doses)
		less.disabled = RunManager.launch_doses <= 0
		more.disabled = RunManager.launch_doses >= top
	less.pressed.connect(func() -> void:
		RunManager.launch_doses = maxi(0, RunManager.launch_doses - 1)
		sync.call())
	more.pressed.connect(func() -> void:
		RunManager.launch_doses = mini(top, RunManager.launch_doses + 1)
		sync.call())
	less.tooltip_text = UiTip.fold(tr("Carry one DOSE fewer into the next netrun."))
	more.tooltip_text = UiTip.fold(tr("Carry one more DOSE from the defense deck into the next netrun (at most %d).") % top)
	row.add_child(less)
	row.add_child(count)
	row.add_child(more)
	sync.call()
	return row


## v2 port S7 (GDD 5.3): the rank-up pick page. The operative who is owed a pick chooses SOCKET, REFIT or GUARD on
## reward stickers; a press takes the pick (`CampaignRules.take_rank_pick`), autosaves and returns to the HQ (or the
## next owed pick).
func show_rank_pick() -> void:
	var c := RunManager.campaign
	var cfg := RunManager.config()
	var op := CampaignRules.rank_pick_operative(c, cfg)
	if op == null:
		show_hq()
		return
	var options := CampaignRules.rank_pick_options(c, cfg, op)
	var ts := Settings.text_scale
	var page := VBoxContainer.new()
	page.name = "RankPickPage"
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_theme_constant_override("separation", 14)
	var title := _label(tr("RANK %d // %s // CHOOSE A REWARD") % [op.rank, op.name.to_upper()])
	title.name = "RankPickTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(title)
	var row := HBoxContainer.new()
	row.name = "RankPickRow"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	page.add_child(row)
	var first: Control = null
	for i in options.size():
		var pick := options[i]
		var sticker := ZineCard.new(tr(String(RANK_PICK_NAMES.get(pick, String(pick)))), -1, _rank_pick_text(pick, cfg), i).scaled(ts)
		sticker.name = "RankPick_%s" % pick
		sticker.fit_whole = true
		sticker.hotkey = ""
		sticker.custom_minimum_size = RANK_PICK_CARD * ts
		sticker.tooltip_text = UiTip.fold(_rank_pick_text(pick, cfg))
		sticker.pressed.connect(take_rank_pick.bind(op.id, pick))
		row.add_child(sticker)
		if first == null:
			first = sticker
	_set_panel(page, "rank_pick")
	if first != null:
		UiFocus.focus_first.call_deferred(page)


## The rank-up picks' sticker names and the words under them (a translation key each).
const RANK_PICK_NAMES := {&"socket": "SOCKET", &"refit": "REFIT", &"guard2": "GUARD"} # TR
const RANK_PICK_CARD := Vector2(210, 260)


func _rank_pick_text(pick: StringName, cfg: CampaignConfigData) -> String:
	match pick:
		CampaignRules.RANK_PICK_SOCKET:
			return tr("an extra Firmware socket (capacity)")
		CampaignRules.RANK_PICK_REFIT:
			return tr("%s -> %s, +1 block") % [WavesHand.slice_name(cfg.rank_refit_from).to_upper(), WavesHand.slice_name(cfg.rank_refit_to).to_upper()]
		CampaignRules.RANK_PICK_GUARD:
			return tr("your station card shields its Site for %d beams") % cfg.rank_guard_shield_beams
	return ""


## A rank-up pick pressed: the rules take it, the campaign saves, the HQ shows (or the next owed pick).
func take_rank_pick(operative_id: StringName, pick: StringName) -> void:
	_report(CampaignRules.take_rank_pick(RunManager.campaign, RunManager.config(), operative_id, pick))
	RunManager.autosave()
	show_hq()


## F5 (PB-V2-005 B8): the next number key (1-9) presses a hand card, printed on it; `group` counts the keys already given.
func _key_next(group: Control, card: Control) -> void:
	var n := 0
	for k in group.get_children():
		if k.has_meta(KeyBind.META):
			n += 1
	if n < 9:
		KeyBind.attach(group, card, (KEY_1 + n) as Key)


## HQ-B: the crew as cards in roster order, the flatlined last (Q12); the runner's card is
## lifted; a card that can't run the selected Site is greyed with the rule's reason. A press
## picks the runner (VIEW LOADOUT and DAEMONS follow); a drag stations them on one of your
## nodes, brings them back on CORE, or picks them for a Site.
func _fill_crew_hand(cards: HBoxContainer, launchable: Array[SiteData]) -> void:
	var c := RunManager.campaign
	var lookup := RunManager.lookup()
	var order: Array[OperativeState] = []
	for op in c.roster:
		if op.alive:
			order.append(op)
	for op in c.roster:
		if not op.alive:
			order.append(op)
	var runnable := false
	for s in launchable:
		if s.id == selected_site:
			runnable = true
	if CampaignRules.needs_crew(c):
		_fill_recover_cards(cards)
	for op in order:
		var where := CampaignRules.stationed_site(c, op.id)
		var card := CrewHandCard.new(op.class_id, op.id, op.name, op.rank)
		card.name = "Crew_%s" % op.id
		card.dead = not op.alive
		if not op.alive:
			card.status = tr(CrewHandCard.FLATLINED)
			card.status_color = Palette.TEXT_MID
		elif op.on_post:
			card.status = tr(ON_POST_WORD)  # v2 port S7: on post until the next raid closes
			card.status_color = Palette.RESIST_GOLD
		elif op.wounded:
			card.status = tr(WOUNDED_WORD)  # v2 port S7: sits out the next netrun
			card.status_color = Palette.END_STAMP_RED
		elif where != &"":
			card.status = tr(CrewHandCard.ON_SITE) % site_name(where).to_upper()
			card.status_color = PaletteSkins.chrome(Palette.NET_CYAN)
		else:
			card.status = tr(CrewHandCard.READY)
		if op.alive and runnable:
			card.refusal = _pick_error(op.id, selected_site)
			if card.refusal == DropLayer.SKIP:
				card.refusal = ""
		card.picked = op.alive and op.id == selected_operative
		var cls := lookup.get_content(op.class_id) as ClassData
		# B4 (orchestrator relay): the card's words translated once (the line was a bare literal).
		card.tooltip_text = UiTip.fold("%s%s%s%s" % [tr(CREW_CARD_TIP) % [op.name, op.rank, TextDb.t(cls, "display_name") if cls != null else String(op.class_id),
			RunManager.config().run_hp, LoadoutView.deck_size_of(op), op.daemon_ids.size()],
			(" " + tr("Stationed on %s.") % site_name(where)) if where != &"" else "",
			("\n" + card.refusal) if card.refusal != "" else "",
			("\n" + UiTip.for_input(tr("Press to pick them as the runner. Drag the card onto one of your nodes to station them there, or onto your HOME SERVER to bring them back."),
				tr("Press to pick them as the runner. Pick the card up and move it onto one of your nodes to station them there, or onto your HOME SERVER to bring them back."))) if op.alive else ""])
		card.disabled = not op.alive
		var oid := op.id
		card.pressed.connect(pick_runner.bind(oid))
		if op.alive:
			drops.add_source(card, {"kind": "crew", "op": op.id, "motion": &"crew_assign", "prefer": where})  # a press picks the runner; a drag or the pick-up key carries
		card.rest_tilt = CrewHandCard.rest_tilt_for(cards.get_child_count())
		if op.alive:
			_key_next(cards, card)
		cards.add_child(card)
		if op.alive and where != &"" and op.id == selected_operative:
			var recall_chip := MenuChip.new(tr("RECALL"), site_name(where).to_upper())
			recall_chip.name = "Recall_%s" % op.id
			recall_chip.pre_translated = true
			recall_chip.size_flags_vertical = Control.SIZE_SHRINK_END
			recall_chip.set_meta(HandPager.GLUE, true)  # 12Q-HQ: on its card's page
			recall_chip.tooltip_text = UiTip.fold(tr("Bring %s back from %s.") % [op.name, site_name(where)])
			var no_recall := CampaignRules.recall_error(c, oid)
			if no_recall != "":
				recall_chip.disabled = true  # v2 port S7: on post, the rules refuse the recall
				recall_chip.tooltip_text = UiTip.fold(no_recall)
			recall_chip.pressed.connect(recall.bind(oid))
			cards.add_child(recall_chip)


## W3-HQ C6: every operative is flatlined: the recruit offer stands where the crew cards are (the
## Market's stays too). One HIRE card per class; the price is the rules' (`rookie_price`: the
## emergency price while nobody is alive, free in the shipped config).
func _fill_recover_cards(cards: HBoxContainer) -> void:
	var c := RunManager.campaign
	var price := CampaignRules.rookie_price(c, RunManager.config())
	for cls in RunManager.available_classes():
		var cid := cls.id
		var card := CrewHandCard.new(cid, &"", TextDb.t(cls, "display_name"), 0)
		card.hire = true
		card.name = "Recover_%s" % cid
		card.status = tr(RECOVER_FREE) if price <= 0 else tr("%d SCHEMATICS") % price
		card.status_color = Palette.RESIST_GOLD
		card.tooltip_text = UiTip.fold(tr(RECOVER_TIP) % [TextDb.t(cls, "display_name"), card.status])
		card.pressed.connect(recruit.bind(cid))
		_key_next(cards, card)
		cards.add_child(card)


const RECOVER_FREE := "FREE" # TR
## v2 port S7: a crew card's status chip for an operative on post / wounded (CampaignRules.busy_error says why in full).
const ON_POST_WORD := "ON POST" # TR
const WOUNDED_WORD := "WOUNDED" # TR
const RECOVER_TIP := "Every operative is flatlined. Press to hire a %s rookie (%s); then JACK IN." # TR


## A crew card's tooltip: name, rank, class, HP, deck and Daemons (a translation key).
const CREW_CARD_TIP := "%s R%d, %s. Run HP %d, DECK %d, DAEMONS %d." # TR


## HQ-B: picks operative `operative_id` as the runner (the lifted card); nothing starts.
func pick_runner(operative_id: StringName) -> void:
	select_operative(operative_id)
	_hq_focus = "Crew_%s" % operative_id
	if panel_name == "hq":
		wireframe.hold_camera()
		show_hq()


## HQ-B: the Black Market as the hand (direction_B_market.jpg): HIRE cards for the recruits,
## the next run's boosts as stickers over gold price tags, Profile unlocks as terminal chips,
## each group under its caption. A press buys (the item flies to where it went); a drag onto
## its target buys too (a recruit onto the CREW tab, a boost onto the next run's kit).
func _fill_market_hand(cards: HBoxContainer) -> void:
	var c := RunManager.campaign
	var cfg := RunManager.config()
	var lookup := RunManager.lookup()
	var recruits := _market_group(cards, "Recruits", tr("RECRUIT"))
	for cls in RunManager.available_classes():
		var cid := cls.id
		var pay := {"kind": "recruit", "cls": cid, "motion": &"crew_assign"}
		var price := CampaignRules.rookie_price(c, cfg)
		var card := CrewHandCard.new(cid, &"", TextDb.t(cls, "display_name"), 0)
		card.hire = true
		card.name = "Recruit_%s" % cls.id
		card.status = tr("%d SCHEMATICS") % price
		card.status_color = Palette.RESIST_GOLD
		card.tooltip_text = UiTip.fold("%s\n%s" % [TextDb.t(cls, "description"), UiTip.for_input(tr("Press to hire (it joins the crew), or drag it onto the CREW tab."),
			tr("Press to hire (it joins the crew), or pick it up and move it onto the CREW tab."))])
		var ref: Array = [card]
		card.pressed.connect(func() -> void: _market_buy(ref[0], pay, func() -> void: recruit(cid)))
		drops.add_source(card, pay)
		_key_next(recruits, card)
		recruits.add_child(card)
	var boosts := _market_group(cards, "Boosts", tr("NEXT RUN'S BOOSTS"))
	for b in cfg.netrun_boosts:
		if b == null:
			continue
		var bid := b.id
		var pay := {"kind": "boost", "boost": bid}
		var stack := VBoxContainer.new()
		stack.alignment = BoxContainer.ALIGNMENT_END
		stack.add_theme_constant_override("separation", 4)
		var sticker := VerbSticker.new(TextDb.t(b, "display_name").to_upper(), VerbSticker.Fill.BLUE, BOOST_STICKER_PX, BOOST_STICKER_TILT)
		sticker.pre_translated = true
		sticker.name = "Boost_%s" % b.id
		sticker.tooltip_text = UiTip.fold(TextDb.t(b, "description"))
		sticker.disabled = c.pending_boosts.has(b.id) or c.schematics < b.cost
		var ref: Array = [sticker]
		sticker.pressed.connect(func() -> void: _market_buy(ref[0], pay, func() -> void: buy_boost(bid)))
		drops.add_source(sticker, pay)
		stack.add_child(sticker)
		var tag := PriceTag.new(tr("%d SCHEMATICS") % b.cost)
		tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		stack.add_child(tag)
		boosts.add_child(stack)
	# ANIM-4: the next run's kit (always shown: the boosts' drop target).
	var queued := PackedStringArray()
	for bid in c.pending_boosts:
		for b in cfg.netrun_boosts:
			if b != null and b.id == bid:
				queued.append(TextDb.t(b, "display_name"))
	var queue := Label.new()
	queue.name = "QueuedBoosts"
	queue.text = tr("queued: %s") % (", ".join(queued) if not queued.is_empty() else "-")
	queue.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	queue.mouse_filter = Control.MOUSE_FILTER_PASS
	queue.size_flags_vertical = Control.SIZE_SHRINK_END
	queue.set_meta(HandPager.GLUE, true)  # 12Q-HQ: with the last boost (its drop target)
	queue.tooltip_text = UiTip.fold(UiTip.for_input(tr("The boosts bought for the next run. Drag a boost here to buy it."), tr("The boosts bought for the next run. Pick a boost up and move it here to buy it.")))
	boosts.add_child(queue)
	var unlocks := _market_group(cards, "Unlocks", tr("PROFILE UNLOCKS"))
	# Two rows of chips (one column of them ran up over the map; one at big text), as many columns as they need;
	# 12Q-HQ: each column is a unit of the hand's pages (HandPager).
	unlocks.add_theme_constant_override("separation", UNLOCK_GAP)
	var col: VBoxContainer = null
	var any := false
	var big := Settings.text_scale >= TAB_LINE_BELOW - 0.001
	for id in lookup.ids_of_class(&"ProfileUnlockData"):
		var u := lookup.get_content(id) as ProfileUnlockData
		# Free unlocks (REBEL_CELL) open by themselves once their requirements are met.
		if u == null or RunManager.profile.has_unlock(u.id) or u.schematic_cost == 0:
			continue
		any = true
		var uid := u.id
		var chip := MenuChip.new(TextDb.t(u, "display_name"), tr("%d SCHEMATICS") % u.schematic_cost)
		chip.pre_translated = true
		chip.name = "Unlock_%s" % u.id
		chip.tooltip_text = UiTip.fold(TextDb.t(u, "description"))
		chip.disabled = c.schematics < u.schematic_cost
		chip.pressed.connect(purchase_unlock.bind(uid))
		if big:
			chip.wrap_px = UNLOCK_WRAP * Settings.text_scale  # 12Q-HQ: a long name wraps in the hand
			chip.refit()
		if col == null or col.get_child_count() >= (1 if big else UNLOCK_ROWS):
			col = _unlock_column(unlocks)
		col.add_child(chip)
	if not any:
		var done := Label.new()
		done.text = tr("everything unlocked")
		_unlock_column(unlocks).add_child(done)


## 12Q-HQ: a column of the market's Profile unlock chips (UNLOCK_ROWS of them) in `row`.
func _unlock_column(row: HBoxContainer) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.name = "UnlockCol_%d" % row.get_child_count()
	col.add_theme_constant_override("separation", UNLOCK_GAP)
	col.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(col)
	return col


## 12Q-HQ: the gap between the Profile unlock chips (px), across and down.
const UNLOCK_GAP := 6


## The boost stickers' lettering (px at 1.0) and tilt (degrees).
const BOOST_STICKER_PX := 22.0
const BOOST_STICKER_TILT := -2.0
## The Profile unlocks' rows in the market hand.
const UNLOCK_ROWS := 2
## 12Q-HQ: at big text an unlock chip's name wraps past this width (px at 1.0, x the text scale), one
## chip a column (a wrapped chip stands as tall as the hand).
const UNLOCK_WRAP := 150.0


## A captioned group in the market hand (`id` names it), returned for its items.
func _market_group(cards: HBoxContainer, id: String, caption: String) -> HBoxContainer:
	var box := VBoxContainer.new()
	box.name = id
	box.add_theme_constant_override("separation", 4)
	var cap := Label.new()
	cap.name = "Caption"
	cap.text = caption
	cap.add_theme_font_override("font", Palette.mono())
	cap.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
	cap.add_theme_color_override("font_color", PaletteSkins.chrome(Palette.NET_CYAN))
	box.add_child(cap)
	var row := HBoxContainer.new()
	row.name = "Items"
	row.add_theme_constant_override("separation", roundi(HqLayout.GAP * HqLayout.object_scale(Settings.text_scale)))
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(row)
	cards.add_child(box)
	return row


## HQ-B (b): the DEFENCE hand with no raid pending: the Armory's defence cards (they deploy in
## a raid's setup), or what the Armory is when it is empty.
func _fill_armory_hand(cards: HBoxContainer) -> void:
	var c := RunManager.campaign
	var lookup := RunManager.lookup()
	var seen := {}
	for aid in c.armory:
		if seen.has(aid):
			continue
		seen[aid] = true
		var data := lookup.get_content(aid) as DefenseAssetData
		var card := AssetCard.new(aid, TextDb.t(data, "display_name") if data != null else String(aid), data.integrity if data != null else 0, c.armory.count(aid))
		card.set_effect(data)
		card.name = "Armory_%s" % aid
		card.tooltip_text = UiTip.fold("%s\n%s\n%s" % [TextDb.t(data, "description") if data != null else "", card.numbers_tip(), armory_tip()])
		card.focus_mode = Control.FOCUS_ALL
		cards.add_child(card)
	if c.armory.is_empty():
		var empty := _para(tr("Armory empty: runs bank assets from their drops."))
		empty.name = "ArmoryEmpty"
		empty.custom_minimum_size.x = HqLayout.CARD.x * 2.0
		cards.add_child(empty)


## HQ-B: the one pink sticker slot (bottom right): JACK IN for a runnable Site with the picked
## runner (the run's resume while a saved run waits); its system word under it. Named "Launch".
func _verb_slot(site: SiteData, launchable: Array[SiteData], raid_mode: bool = false) -> Control:
	var c := RunManager.campaign
	var slot := VBoxContainer.new()
	slot.name = "VerbSlot"
	slot.alignment = BoxContainer.ALIGNMENT_END
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_theme_constant_override("separation", 4)
	if raid_mode:
		_defence_verb(slot)
		return slot
	var runnable := false
	for s in launchable:
		if site != null and s.id == site.id:
			runnable = true
	var resume := RunManager.has_active_run()
	var v := {"verb": VERB_JACK_IN, "price": -1} if resume else site_verb(site, runnable)
	var verb := String(v.get("verb", ""))
	if verb == "":
		return slot
	var sticker := VerbSticker.new(tr(verb), VerbSticker.Fill.PINK, VERB_STICKER_PX, VERB_STICKER_TILT)
	sticker.pre_translated = true
	sticker.name = VERB_NODE_NAMES.get(verb, "Verb")
	sticker.size_flags_horizontal = Control.SIZE_SHRINK_END
	var sid: StringName = site.id if site != null else &""
	if verb == VERB_JACK_IN:
		sticker.add_to_group(Fx.JACK_FOCUS_GROUP)
		_jack_button = sticker
		if resume:
			sticker.tooltip_text = UiTip.fold(tr("JACK IN: back into the run you left."))
			sticker.pressed.connect(resume_run)
		else:
			sticker.tooltip_text = UiTip.fold(tr("JACK IN to %s: start a %s here with %s.") % [site_name(sid), tr(CampaignRules.run_kind_for(c, site)), selected_op().name if selected_op() != null else "-"])
			sticker.pressed.connect(press_verb.bind(v, sid))
			# W3-HQ C6: enabled exactly when the rules let a living operative launch there.
			sticker.disabled = not CampaignRules.can_deploy(c, RunManager.corporation, RunManager.config(), RunManager.lookup(), site)
			if sticker.disabled:
				# V1i B8: a press on the greyed JACK IN says why (it was silent), and what recovers the crew.
				var blocked_why := jack_blocked_why(site)
				sticker.tooltip_text = UiTip.fold(blocked_why)
				sticker.blocked_pressed.connect(func() -> void: notify(blocked_why, true))
	else:
		sticker.tooltip_text = UiTip.fold(verb_tip(v, site))
		sticker.pressed.connect(press_verb.bind(v, sid))
	slot.add_child(sticker)
	if verb == VERB_JACK_IN:
		KeyBind.attach(slot, sticker, KEY_J)  # F5 (PB-V2-005 B8): JACK IN [J]
	# Q11: the price in a gold tag under the sticker (bible 1.2: never on the sticker).
	if int(v.get("price", -1)) >= 0:
		var tag := PriceTag.new(tr(PRICE_WORDS) % int(v["price"]))
		tag.name = "VerbPrice"
		tag.size_flags_horizontal = Control.SIZE_SHRINK_END
		slot.add_child(tag)
	if verb != VERB_JACK_IN:
		return slot
	if not resume:
		var doses := _dose_row(c)
		if doses != null:
			slot.add_child(doses)
	var word := Label.new()
	word.name = "SystemWord"
	word.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	word.text = jack_system_word(site)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# B4: on its plate the system word wraps at its spaces (never cut mid-name), whole in its
	# tooltip too.
	word.autowrap_mode = TextServer.AUTOWRAP_WORD
	word.mouse_filter = Control.MOUSE_FILTER_PASS
	word.tooltip_text = word.text
	word.add_theme_font_override("font", Palette.mono())
	word.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
	word.add_theme_color_override("font_color", HudSkin.TERMINAL_TEXT)
	_keyline(word)
	# B4 (art director: "bare text on the world; give it a terminal plate"): the system word
	# lies on a small terminal plate (dark glass, the terminal edge), never on the city.
	var plate := PanelContainer.new()
	plate.name = "SystemWordPlate"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.size_flags_horizontal = Control.SIZE_FILL
	var box := StyleBoxFlat.new()
	box.bg_color = PaletteSkins.chrome(HudSkin.TERMINAL_BG)
	box.border_color = PaletteSkins.chrome(HudSkin.TERMINAL_EDGE)
	box.set_border_width_all(1)
	box.content_margin_left = UiTheme.SP_S
	box.content_margin_right = UiTheme.SP_S
	box.content_margin_top = UiTheme.SP_XS
	box.content_margin_bottom = UiTheme.SP_XS
	plate.add_theme_stylebox_override(&"panel", box)
	plate.add_child(word)
	slot.add_child(plate)
	# Q3: a raid pending fires mid-run (the rule kept). B4 (art director: the pink line repeated
	# the INTERCEPTED toast): it is said in the system word's and JACK IN's tooltips, not on the map.
	if not resume and not c.pending_raids.is_empty():
		word.tooltip_text = UiTip.fold("%s\n> %s\n%s" % [word.text, tr(RAID_MID_RUN),
			tr("A raid is pending: JACK IN now and it hits your network as an interlude in the run (or defend first: RAID SETUP).")])
	return slot


## B4 (art director: "the HQ system word under JACK IN needs an ink keyline (>= 3 px at 1080p)
## or a plate"): the system word's ink keyline, its width in layout px (720 tall: x1.5 at 1080).
const SYSTEM_WORD_KEYLINE := 2


## B4: gives a system word on the city an ink keyline (it reads over a lit block).
func _keyline(l: Label) -> void:
	l.add_theme_constant_override("outline_size", SYSTEM_WORD_KEYLINE)
	l.add_theme_color_override("font_outline_color", Palette.GLYPH_INK)


## The verb stickers' node names (tests and the pad find them by these).
const VERB_NODE_NAMES := {VERB_JACK_IN: "Launch", VERB_CLAIM: "Claim", VERB_REPAIR: "Repair", VERB_UPGRADE: "Upgrade", VERB_PATCH: "Patch"}


## What verb `v` does on `site`, in its tooltip.
func verb_tip(v: Dictionary, site: SiteData) -> String:
	var c := RunManager.campaign
	match String(v.get("verb", "")):
		VERB_CLAIM:
			return tr("CLAIM %s: build a %s here (%d Schematics). It joins your network and defends in raids.") % [site_name(site.id), _display(StringName(String(v.get("node", "")))), int(v["price"])]
		VERB_REPAIR:
			return tr("REPAIR %s: bring the DOWN node back online (%d Schematics).") % [site_name(site.id), int(v["price"])]
		VERB_UPGRADE:
			return tr("UPGRADE %s: one level up from level %d (%d Schematics).") % [site_name(site.id), c.grid.upgrade_level_of(site.id), int(v["price"])]
		VERB_PATCH:
			return tr("PATCH HOME SERVER: +%d integrity (%d Schematics).") % [int(v.get("points", 0)), int(v["price"])]
	return ""


## The verb sticker's lettering (px at 1.0) and tilt (degrees).
const VERB_STICKER_PX := 46.0
const VERB_STICKER_TILT := -3.0
## Q3: the system word while a raid waits (a translation key).
const RAID_MID_RUN := "raid incoming mid-run" # TR


## HQ-B (bible 1.3: a word over its system word): what JACK IN does, as the deck types it:
## `> jack --from <owned end> --to <Site>`; with a raid pending, `raid incoming mid-run` (Q3).
func jack_system_word(site: SiteData) -> String:
	var at := site
	if RunManager.has_active_run():
		# The resume jacks along the saved run's own link.
		at = CampaignRules.site_data(RunManager.corporation, resume_site())
	if at == null:
		return ""
	var link := RunManager.jack_link(at.id)
	return tr(JackSequence.LINE_JACK) % [String(link.get("from", "")), String(link.get("to", site_name(at.id)))]


## HQ-B (e): the Site a saved run was started on (&"" with none waiting): its resume jacks along
## that Site's link on the HQ's city, as every netrun start does.
func resume_site() -> StringName:
	return RunManager.netrun.run.site_id if RunManager.has_active_run() else &""


## HQ-B (e): JACK IN while a saved run waits: back into it (one run at a time) with the same
## link jack (4.6) from its Site (the deck monitor's CRT push is gone with the deck).
func resume_run() -> void:
	if RunManager.scene_change_pending() or _jack_starting:
		return
	if _jack_pressed():
		RenderingServer.frame_post_draw.connect(_jack_on_drawn.bind(RunManager.go_to_netrun.bind(Callable(), resume_site())), CONNECT_ONE_SHOT)
		return
	RunManager.go_to_netrun(Callable(), resume_site())


## HQ-B: the HQ's map graph: every Site as the Grid draws it (v4 markers, links, threat
## arrows), the Cell's nodes as their raid sockets (on uplink pads, with stationed beacons)
## and the assets placed on them.
func hq_graph(projection: RaidResolver.RaidResult = null) -> Dictionary:
	var c := RunManager.campaign
	var g := grid_graph()
	for n: Dictionary in g["nodes"]:
		n["threat_corp"] = String(c.corporation_id)
		if not c.grid.is_claimed(n["id"]):
			continue
		n["assets"] = c.grid.assets_on(n["id"])
		# In the raid setup each node of the Cell's carries its forecast (3A: the ring, the tag).
		var res: Dictionary = projection.nodes.get(String(n["id"]), {}) if projection != null else {}
		if not res.is_empty():
			var outcome := shown_outcome(String(res["outcome"]), n["id"] == c.grid.home_site_id, int(res["after"]))
			n["color"] = Palette.CELL_ACID if outcome == "holds" else Palette.CELL_PINK
			n["result"] = "%s → %s %s" % [res["before"], res["after"], outcome_word(outcome)]
			n["label"] = site_name(n["id"])
			n["tip"] = tr("%s: integrity (HP) %s → %s in the raid. %s") % [site_name(n["id"]), res["before"], res["after"], outcome_tip(outcome)]
		n["socket"] = raid_socket(n["id"], res, projection != null, c)
	if projection == null:
		return g
	# The raid setup (S-MAPVIEW, designer 2026-10-05): the major (raid) nodes only, the Cell's
	# network and the Sites its threats take; the HQ's other hands show every Site (the Grid).
	var major := RaidMapNodes.major_ids(c, RaidMapNodes.route_paths(projection.events), projection.nodes)
	var nodes: Array[Dictionary] = []
	for n: Dictionary in g["nodes"]:
		if major.has(n["id"]):
			nodes.append(n)
	var edges: Array[Dictionary] = []
	for e: Dictionary in g["edges"]:
		if major.has(e["a"]) and major.has(e["b"]):
			if e.get("arrows", false):
				e["pencil"] = true  # ART-6 3A: the threat routes are the pencil's (RaidRouteLayer)
			edges.append(e)
	return {"nodes": nodes, "edges": edges}


## B4 (review D7, round 44 `hq_idle.png`, designer: "about 16 pinned markers"): the HQ idle's
## map, decluttered from `g` (hq_graph without a projection): the Cell's nodes are their v4
## markers (the lime fists, CORE's heart; no raid sockets, pads or asset pips: those are the
## DEFENCE hand's), only the Sites bible 4.5 pins show (Exploit and Heat objective, yours,
## cleared, taken, the boss; a selectable plain Site hides until hovered or selected), one
## name tag (the selected Site's; a hovered one gets its tag while pointed at,
## `_hq_hover_tag`), and a link only where both its ends show (round 44: a hidden Site's links
## hide with it); the threat routes stay. Pure on its input.
func hq_idle_graph(g: Dictionary) -> Dictionary:
	var shown := {}
	var nodes: Array[Dictionary] = []
	for n: Dictionary in g["nodes"]:
		var m := n.duplicate()
		m.erase("socket")
		m.erase("assets")
		if m.has("marker"):
			var spec: Dictionary = (m["marker"] as Dictionary).duplicate()
			spec["pinned"] = pinned_at_hq(spec)
			m["marker"] = spec
			m["pinned"] = spec["pinned"]
		var id: StringName = m["id"]
		# ART-R1 1a: no name tag at rest (the orange ring is the reachable cue; the tag shows on
		# hover only); a locked Site says why on hover and click.
		if not (m.has("marker") and String((m["marker"] as Dictionary).get("avail", "")) == SiteMarker.AV_NEXT):
			var lock := lock_line(CampaignRules.site_data(RunManager.corporation, id))
			if lock != "":
				m["tip"] = "%s\n%s" % [m.get("tip", ""), lock]
				m["locked"] = true  # W3-POLISH F1: its hover file carries no DECRYPTED stamp
		if id == selected_site or bool(m.get("pinned", true)) or prereqs_of(selected_site).has(id):
			shown[id] = true
		# Every Site keeps its name; B3's clutter rule (TagRule.FOCUS) shows the one tag.
		m["label"] = String(m.get("name", m.get("label", "")))
		nodes.append(m)
	var edges: Array[Dictionary] = []
	for e: Dictionary in g["edges"]:
		if e.get("arrows", false) or (shown.has(e["a"]) and shown.has(e["b"])):
			edges.append(e)
	return {"nodes": nodes, "edges": edges}


## B4 (review D7, round 44 `hq_idle.png`): the HQ idle's map dim for the scrim (UiScrimPools
## `set_map_dim_source`): the network's fit rect (the box round the Cell's nodes as drawn;
## outside it the city is darkened to x0.68 and slightly desaturated, inside to x0.86) and the
## selected Site (fully lit in a soft vignette round it). {} off the HQ idle (the raid setup is
## a raid view: its own map mode), with no map, or with no node of the Cell's on screen.
func hq_map_dim() -> Dictionary:
	if panel_name != "hq" or city_overlay == null or not is_instance_valid(city_overlay) or RunManager.campaign == null \
			or not city_overlay.is_visible_in_tree():
		return {}
	var box := Rect2()
	var first := true
	for id in RunManager.campaign.grid.claimed_ids():
		var r := _map_node_rect(id)
		if not r.has_area():
			continue
		box = r if first else box.merge(r)
		first = false
	if first:
		return {}
	var sel := _map_node_rect(selected_site)
	return {"rect": box, "focus": sel.get_center() if sel.has_area() else Vector2.INF}


## M14 perf slice (art director's approach): the HQ idle's keep rect for the city's far LOD
## (NeonCity.far_lod_source), global canvas px: the network rect (hq_map_dim) grown by the map
## dim's vignette (UiScrimLook margin + feather) and CityConfig.far_lod_pad_px, all at the
## scrim look's reference height. No area (full quality everywhere) off the idle, as the dim.
func far_lod_rect() -> Rect2:
	var d := hq_map_dim()
	if d.is_empty():
		return Rect2()
	var look := UiScrimPools.LOOK
	var k := get_viewport_rect().size.y / maxf(look.reference_height, 1.0)
	return (d["rect"] as Rect2).grow((look.map_dim_margin_px + look.map_dim_feather_px + CityView3D.CONFIG.far_lod_pad_px) * k)


## B4 (review section f: "idle verb is JACK IN; UPGRADE / CLAIM only once a node is
## selected"): the Site the HQ picks when the player has picked none: the first of `launchable`
## (the Grid's order) whose verb is JACK IN (a corporate Site a run can start from), else the
## first runnable one (a patrol), else CORE.
func idle_pick(launchable: Array[SiteData]) -> StringName:
	for s in launchable:
		if String(site_verb(s, true).get("verb", "")) == VERB_JACK_IN:
			return s.id
	if not launchable.is_empty():
		return launchable[0].id
	return RunManager.campaign.grid.home_site_id


## B4 (bible 4.5 "Pinned (always shown)"): true when a v4 marker `spec` shows on the HQ idle's
## map whatever the pointer does: an Exploit, Heat-objective or boss Site, CORE, and every Site
## that is no longer plainly the corporation's (yours, cleared, taken, down). A selectable
## plain Site is not pinned (D7: the ring of orange markers was the clutter).
static func pinned_at_hq(spec: Dictionary) -> bool:
	return String(spec.get("kind", "")) != SiteMarker.KIND_SITE or String(spec.get("status", "")) != SiteMarker.ST_CORPORATE


## B4 (D7: "others get a tag on hover"): the hovered Site's name tag on the HQ idle's map,
## while it is pointed at (the selected one keeps its own).
func _hq_hover_tag(id: StringName) -> void:
	if city_overlay == null or not is_instance_valid(city_overlay) or panel_name != "hq":
		return
	# The hovered Site lights (a hidden one shows while pointed at, bible 4.5) and takes its
	# tag (B3's TagRule.FOCUS: the selection and the lit node).
	city_overlay.hover_id = id
	# W3-GRID (C4): pointing at a locked Site rings the Sites to clear first (the selection's, when off all).
	city_overlay.prereq_ids = prereqs_of(id if id != &"" else selected_site)


## HQ-B: the pending raid's routes on the HQ map in red pencil, their entries lettered: dashed
## (a what-if) at the HQ, solid (the resolver's projection: preview equals result) in the
## setup, written on when they change; the stationed beacons and uplink pads.
func _mount_hq_routes(projection: RaidResolver.RaidResult = null, solid: bool = false) -> void:
	if city_overlay == null or not is_instance_valid(city_overlay):
		return
	raid_routes = RaidRouteLayer.new(city_overlay)
	# 12Q-HQ (L31, L43): the HQ's map marks lie under its panels and terminals (the red pencil was
	# on the scene's raid pencil layer, over every UI): laid in the page's own marks layer.
	raid_routes.pool_host = _hq_marks_layer()
	city_overlay.add_child(raid_routes)
	city_overlay.add_child(RaidBeaconLayer.new(city_overlay))
	if projection != null:
		var paths := raid_route_paths(projection.events)
		if solid:
			var key := str(paths)
			raid_routes.set_routes(paths, key != _routes_shown)
			_routes_shown = key
		else:
			raid_routes.set_routes([] as Array[Array], false)
			raid_routes.set_what_if(paths)
	_mount_uplink_pads()


## 12Q-HQ: the HQ page's map marks layer (the raid's red pencil): over the map and the map
## cursor, under every panel of the page (the work order, the hand, the card, the verb) and the
## Heat terminal over it. Null off the HQ page.
func _hq_marks_layer() -> Control:
	if hq_page == null or not is_instance_valid(hq_page):
		return null
	var marks := hq_page.get_node_or_null(HQ_MARKS) as Control
	if marks == null:
		marks = Control.new()
		marks.name = HQ_MARKS
		marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marks.focus_mode = Control.FOCUS_NONE
		hq_page.add_child(marks)
		marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var cursor := hq_page.get_node_or_null("MapCursor")
		hq_page.move_child(marks, cursor.get_index() + 1 if cursor != null else 0)
	return marks


## 12Q-HQ: the marks layer's name in the HQ page.
const HQ_MARKS := "MapMarks"


## HQ-B: the minimap terminal and the folded MAP KEY at the top right, the player's camera
## (wheel, drag, WASD, the right stick; zooming out past the raid range takes the GRID band,
## Q4) and the off-screen TARGET arrow (Q5: the Central Server outside the fit).
func _mount_hq_map_tools(page: Control, graph: Dictionary = {}) -> void:
	var c := RunManager.campaign
	hq_legend = MapLegend.new(c.corporation_id, true, true)
	hq_legend.name = "MapLegend"
	hq_legend.always_fold = true
	hq_legend.use_site_markers(not c.pending_raids.is_empty())
	city_overlay.raid_lens = panel_name == "raid" or not c.pending_raids.is_empty()  # RAID-FIX C1: no player-target red during a raid
	if panel_name == "raid":
		# H23 S4: the raid setup's key lists what its map shows (the major nodes).
		hq_legend.show_only(MapLegend.keys_of(graph, c.grid))
	hq_legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(hq_legend)
	TextDb.translates_itself(hq_legend)
	hq_legend.show_all_changed.connect(func(on: bool) -> void:
		if city_overlay != null and is_instance_valid(city_overlay):
			city_overlay.show_all = on
			city_overlay.tags_all = on)
	hq_legend.fold_changed.connect(_place_hq)
	grid_legend = hq_legend
	raid_legend = hq_legend if panel_name == "raid" else null
	grid_controls = null
	grid_minimap = null
	grid_target = null
	hq_minimap = null
	if wireframe.city3d:
		hq_minimap = CityMinimap.new()
		hq_minimap.name = "HqMinimap"
		hq_minimap.visible = minimap_shown() and Settings.text_scale < MapLegend.FOLD_SCALE - 0.001
		page.add_child(hq_minimap)
		grid_minimap = hq_minimap
		grid_controls = CityGridControls.new(wireframe.city, self, _hq_apply_frame)
		grid_controls.sites_of = _minimap_sites
		page.add_child(grid_controls)
		grid_controls.attach(city_overlay, hq_minimap)
		grid_target = TargetEdgeMarker.make(city_overlay)
		grid_target.avoid.append(hq_legend)
		grid_target.avoid.append(hq_minimap)
		grid_target.limit = func() -> Rect2: return hq_free_rect()  # G2R-2: the chip never runs under the Site card
		page.add_child(grid_target)
		grid_target.pan_requested.connect(grid_controls.centre_on)
		# B4 (round 44): the off-screen TARGET carries its boss chip beside the red pencil.
		grid_target.chip_text = CityMapOverlay.tr_word(SiteMarker.BOSS_CHIP) % [c.exploits.size(), RunManager.config().min_exploits_for_breach]
		if not wireframe.city.rebuilt.is_connected(grid_controls.sync_minimap):
			wireframe.city.rebuilt.connect(grid_controls.sync_minimap)


## B4 (round 44 "the one plan"): the yellow wax arrow along JACK IN's link, from the network's
## owned end to the selected Site, while JACK IN is the verb (a run can start there now; not a
## saved run's resume, which jacks along its own link). Under the page's panels, over the map.
func _mount_plan_pencil(page: Control, site: SiteData, launchable: Array[SiteData]) -> void:
	var plan := HqPlanPencil.new()
	page.add_child(plan)
	page.move_child(plan, page.get_node("MapCursor").get_index() + 1)
	plan.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if site == null or RunManager.has_active_run():
		return
	var runnable := false
	for s in launchable:
		if s.id == site.id:
			runnable = true
	if String(site_verb(site, runnable).get("verb", "")) != VERB_JACK_IN:
		return
	var from := CampaignRules.jack_from_site(RunManager.corporation, RunManager.campaign, site.id)
	if from != &"":
		plan.set_plan(city_overlay, from, site.id)


## HQ-B: a frame the player's camera asks for (wheel, drag, keys, minimap, edge arrow): the
## city takes it and the view band follows its zoom (Q4).
func _hq_apply_frame(z: float, f: Vector2, a: Vector2) -> void:
	_frame_city(z, f, a)
	_sync_hq_band()
	wireframe.city.update_camera()


## HQ-B (Q4): the HQ holds the RAID band (see-through buildings, management lanes) up to the
## raid range's widest frame (`raid_fit_max`); zoomed out past it the city takes the GRID band
## (solid buildings, the whole city).
func _sync_hq_band() -> void:
	if wireframe == null or not panel_name in HQ_PAGES:
		return
	wireframe.use_city3d(true, hq_band())


## HQ-B (Q4): the view band for the HQ's camera now.
func hq_band() -> int:
	if panel_name == "raid":
		return CityLod.Band.RAID  # the setup is a raid view (S-MAPVIEW: map mode) at any fit
	# B4 (round 44 `hq_idle.png`, designer: "build the HQ to round 44"): the HQ's own hands
	# show the city at the City Grid look (solid buildings, the city's full life) at any zoom;
	# the network's surroundings are dimmed by the scrim's map dim instead (D7).
	return CityLod.Band.GRID


## Ortho slack (BU) at the band's edge (a fit at the clamp stays in the RAID band).
const HQ_BAND_SLACK := 1.0


## HQ-B: places the page's pieces by HqLayout (on every resize: text scale, window).
func _place_hq() -> void:
	if not is_inside_tree() or _panel == null or not is_instance_valid(_panel) or _panel != hq_page:  # PERF1: a queued relayout of a scene that left the tree
		return
	var page := _panel
	var o_scale := HqLayout.object_scale(Settings.text_scale)
	# The ON AIR line (Q7, D20: the HQ keeps it). B4 (round 44: the hand and the verb reach the
	# page's foot, the corp news toast sits between them): it lies in the foot's gap between the
	# hand's last card and the verb slot when that gap is wide enough; else along the page's
	# whole foot with the rest laid out above it (big text, a full hand).
	var ticker := page.get_node_or_null("OnAir") as Control
	var gap := _hq_foot_gap(page)
	var foot := 0.0
	if ticker != null:
		var th := ticker.get_combined_minimum_size().y
		if gap.size.x >= ON_AIR_MIN_W * o_scale:
			ticker.position = Vector2(gap.position.x, page.size.y - HqLayout.MARGIN - th)
			ticker.size = Vector2(gap.size.x, th)
		else:
			foot = th
			ticker.position = Vector2(0.0, page.size.y - foot)
			ticker.size = Vector2(page.size.x, foot)
	var area := Vector2(page.size.x, maxf(1.0, page.size.y - foot))
	var order := page.get_node_or_null("WorkOrder") as Control
	var r := HqLayout.rects(area, Settings.text_scale, order != null)
	# The tabs stand on the foot (as tall as their words need), the hand beside them.
	var tabs := page.get_node("HandTabs") as Control
	var tmin := tabs.get_combined_minimum_size()
	var tr_: Rect2 = r["tabs"]
	tabs.size = Vector2(maxf(tr_.size.x, tmin.x), maxf(tr_.size.y, tmin.y))
	tabs.position = Vector2(tr_.position.x, area.y - HqLayout.MARGIN - tabs.size.y)
	var verb := page.get_node("VerbSlot") as Control
	var vr: Rect2 = r["verb"]
	var vmin := verb.get_combined_minimum_size()
	# B3 b: in the raid setup the slot is as tall as its sticker and strip (the card column runs down to it).
	verb.size = Vector2(maxf(vr.size.x, vmin.x), vmin.y if panel_name == "raid" else maxf(vr.size.y, vmin.y))
	verb.position = Vector2(area.x - HqLayout.MARGIN - verb.size.x, area.y - HqLayout.MARGIN - verb.size.y)
	var hand := page.get_node("Hand") as Control
	var hr: Rect2 = r["hand"]
	var hand_h := maxf(hr.size.y, (hand.get_child(0) as Control).get_combined_minimum_size().y)
	hand.position = Vector2(tabs.position.x + tabs.size.x + HqLayout.GAP, area.y - HqLayout.MARGIN - hand_h)
	# The card column: its width, or what its widest card needs.
	var column := page.get_node("CardColumn") as Control
	var col_w := maxf((r["card"] as Rect2).size.x, (column.get_child(0) as Control).get_combined_minimum_size().x)
	if panel_name == "raid":
		# The setup's right column (THREAT INTEL, YOUR NETWORK, IF PLACED; B3, Q9) at the objects' scale,
		# never under what its panels need; the map keeps its middle.
		col_w = maxf(HqLayout.CARD_COLUMN * o_scale, (column.get_child(0) as Control).get_combined_minimum_size().x)
	else:
		# 12Q-HQ (L33, L34): at big text the selected card widens with the words (its title and rows
		# wrap less, so fewer pages), up to a share of the page; the hand pages in what is left.
		col_w = maxf(col_w, minf(HqLayout.CARD_COLUMN * Settings.text_scale, area.x * CARD_COLUMN_SHARE))
		# A paged card keeps the width its widest page needs (the CLAIM tiles): no page narrows it.
		var shown_card := column.find_child("SelectedSite", true, false) as Control
		var margin := column.get_child(0) as MarginContainer
		if shown_card != null and margin != null:
			col_w = maxf(col_w, CardPager.full_width(shown_card) + float(margin.get_theme_constant("margin_left") + margin.get_theme_constant("margin_right")))
	# B3: in the setup the column's card margin (the holo backing's room) reaches into the page margin, so
	# YOUR NETWORK under THREAT INTEL leaves the defence hand its three cards whole at 2.0.
	var col_x := area.x - (HqLayout.MARGIN - (DecryptedHoloPanel.BACKING_OUT if panel_name == "raid" else 0.0)) - col_w
	if panel_name != "raid" and Settings.text_scale >= TAB_LINE_BELOW - 0.001 and verb.size.x < col_w:
		# 12Q-HQ (L33): at big text the verb slot is as wide as the card column over it: its system word
		# wraps on fewer lines, so the card keeps that room (the hand ends at the column either way).
		verb.size.x = col_w
		verb.position.x = area.x - HqLayout.MARGIN - verb.size.x
	hand.size = Vector2(maxf(1.0, minf(verb.position.x, col_x) - HqLayout.GAP - hand.position.x), hand_h)
	_page_hand(hand)  # 12Q-HQ: a hand wider than its box pages (HandPager)
	var foot_top := minf(hand.position.y, tabs.position.y)
	# BIG-TEXT: in the raid setup the work order may use the dead room over the tabs and the cards (the hand box and
	# the tabs box are taller than what shows), down to the lifted card's top.
	var order_foot := foot_top
	if panel_name == "raid":
		var tallest := 0.0
		for kid in (hand.get_child(0) as Control).get_children():
			tallest = maxf(tallest, (kid as Control).get_combined_minimum_size().y)
		order_foot = maxf(foot_top, minf(tabs.position.y + tabs.size.y - tabs.get_combined_minimum_size().y,
				hand.position.y + hand_h - tallest - HqLayout.LIFT * o_scale))
	if order != null:
		var o: Rect2 = r["order"]
		# What the paper's scroll leaves (RAID SETUP, the setup's instruction line) and their gaps.
		var chip_h := order.get_combined_minimum_size().y + order.get_theme_constant("separation")
		# BIG-TEXT b: the paper is built to what its scroll shows (it never scrolls in the setup).
		_fit_order(order, o, order_foot - HqLayout.GAP - o.position.y - chip_h)
		# The paper scrolls in what RAID SETUP leaves it (the chip always shows).
		var paper := order.get_node("WorkOrderPaper/WorkOrderBox") as Control
		order.position = o.position
		order.size = Vector2(maxf(o.size.x, paper.get_combined_minimum_size().x), minf(paper.get_combined_minimum_size().y + chip_h, maxf(chip_h + 1.0, order_foot - HqLayout.GAP - o.position.y)))
	_place_forecast_chip(page, order)
	var top := HqLayout.MARGIN
	var bottom_now := _column_foot(verb)
	if hq_minimap != null and is_instance_valid(hq_minimap):
		# The minimap is optional at the raid zoom (proposal §1 #20): it gives its room to a card
		# that needs it (CLAIM's tiles), and shows only below the key's fold scale.
		var key_h := hq_legend.fit_size().y + HqLayout.GAP if hq_legend != null and is_instance_valid(hq_legend) else 0.0
		var need := (column.get_child(0) as Control).get_combined_minimum_size().y
		hq_minimap.visible = minimap_shown() and Settings.text_scale < MapLegend.FOLD_SCALE - 0.001 \
			and need <= bottom_now - (top + hq_minimap.get_combined_minimum_size().y + HqLayout.GAP + key_h)
	if hq_minimap != null and is_instance_valid(hq_minimap) and hq_minimap.visible:
		var ms := hq_minimap.get_combined_minimum_size()
		hq_minimap.size = ms
		hq_minimap.position = Vector2(area.x - HqLayout.MARGIN - ms.x, top)
		top += ms.y + HqLayout.GAP
	if hq_legend != null and is_instance_valid(hq_legend):
		# Opened, the key lays its rows out in columns across its share of the page (one tall
		# column ran off the screen's foot at big text).
		hq_legend.set_strip_width(area.x * HQ_KEY_SHARE)
		var ls := hq_legend.get_combined_minimum_size()
		hq_legend.size = ls
		if panel_name == "raid" and hud != null and is_instance_valid(hud):
			# B3 (review Q9 / the THREAT INTEL fit; round 44: no resource bar on the setup): the
			# folded MAP KEY stands in the empty top bar, left of its corner chips, so THREAT INTEL
			# and YOUR NETWORK take the card column's whole height and the map keeps its room.
			var band := hud.get_global_rect()
			var fold := hq_legend.fit_size()
			# Top level: the page's scroll would clip it in the bar (a top-level item draws on the canvas).
			hq_legend.top_level = true
			var right := hud.daemon_button.get_global_rect().position.x if hud.daemon_button.is_visible_in_tree() else band.end.x
			hq_legend.global_position = Vector2(right - HqLayout.GAP - fold.x, band.get_center().y - fold.y * 0.5)
		else:
			hq_legend.position = Vector2(area.x - HqLayout.MARGIN - ls.x, top)
			top += hq_legend.fit_size().y + HqLayout.GAP
	var bottom := _column_foot(verb)
	if panel_name == "raid":
		# B3 (the THREAT INTEL fit at 1.6): the setup's column starts at the page's top (its key
		# stands on the map) and ends at the verb's sticker.
		top = RAID_COLUMN_TOP
		bottom = verb.position.y
		_fit_intel(column.get_child(0) as Control, col_w, bottom - top)
		_fit_network(column.get_child(0) as Control, bottom - top, col_w)
	if panel_name != "raid":
		# 12Q-HQ: the card pages in its room (CardPager); a terminal card's MORE tab takes its room under it.
		bottom -= _page_card(column, col_w, bottom - top, col_x, bottom)
	column.size = Vector2(col_w, maxf(1.0, minf((column.get_child(0) as Control).get_combined_minimum_size().y, bottom - top)))
	column.position = Vector2(col_x, bottom - column.size.y)
	if panel_name != "raid":
		_place_card_tab(column)
	var was_free := _hq_free
	_hq_free = Rect2(Vector2(order.position.x + order.size.x + HqLayout.MARGIN if order != null else HqLayout.MARGIN, HqLayout.MARGIN), Vector2.ZERO)
	_hq_free.end = Vector2(column.position.x - HqLayout.MARGIN, foot_top - HqLayout.MARGIN)
	_hq_free.size = _hq_free.size.max(Vector2.ONE)
	# The pieces settled into a new map room after the fit (a panel grew a line): fit again.
	if was_free.has_area() and not _hq_fit_pending and city_overlay != null and is_instance_valid(city_overlay) \
			and Engine.get_process_frames() - _hq_fit_ended <= HQ_SETTLE_FRAMES \
			and (absf(was_free.size.x - _hq_free.size.x) > HQ_REFIT_PX or absf(was_free.size.y - _hq_free.size.y) > HQ_REFIT_PX \
			or was_free.position.distance_to(_hq_free.position) > HQ_REFIT_PX):
		_hq_fit_pending = true
		_hq_fit_passes = 0
		if not get_tree().process_frame.is_connected(fit_hq_map):
			get_tree().process_frame.connect(fit_hq_map, CONNECT_ONE_SHOT)
	var cursor := page.get_node("MapCursor") as Control
	cursor.position = _hq_free.position
	cursor.size = _hq_free.size
	# A relayout moves what has the focus: its scrolling column shows it whole again.
	var f := get_viewport().gui_get_focus_owner()
	for sc in [column, order.get_node("WorkOrderPaper") if order != null else null]:
		if f != null and sc is ScrollContainer and (sc as ScrollContainer).is_ancestor_of(f):
			(sc as ScrollContainer).ensure_control_visible.call_deferred(f)
	if city_overlay != null and is_instance_valid(city_overlay):
		city_overlay.screen_rect = page.get_global_rect()
		var avoid: Array[Control] = [tabs, hand, verb, column]
		for extra in [order, hq_minimap, hq_legend, ticker]:
			if extra != null and is_instance_valid(extra):
				avoid.append(extra)
		city_overlay.avoid_controls(avoid)
		if grid_target != null and is_instance_valid(grid_target):
			grid_target.panels = avoid.duplicate()  # G2R2-1: pencil under a panel counts as off frame
	_place_corp_news()


## B3: the raid setup's card column's top (page px): THREAT INTEL starts right under the bar.
const RAID_COLUMN_TOP := 0.0
## B3 b: the gap between THREAT INTEL, YOUR NETWORK and IF PLACED in the setup's column (px).
const RAID_STACK_GAP := 0


## 12Q-HQ (QA matrix L30-L34, L53): the page of the hand and of the selected card shown (view
## memory: another tab or another selection opens on the first page), and their page counts.
var hand_page: int = 0
var card_page: int = 0
var _hand_pages: int = 1
var _card_pages: int = 1
## 12Q-HQ: the selected card's MORE tab in the card column.
const CARD_TAB_NAME := "CardMore"
## 12Q-HQ: the most of the page's width the selected card's column widens to at big text.
const CARD_COLUMN_SHARE := 0.5
## 12Q-HQ (ART-5 acceptance): room kept between the card column's foot and the verb sticker as
## drawn (px at 1.0, x the objects' scale: the breathing ring's swell).
const VERB_CLEAR := 6.0


## 12Q-HQ: a MORE / BACK tab (a slim terminal MenuChip at body size, as THREAT INTEL's) that
## `turn` pages; as wide as its widest word, so a turn never moves what is beside it. Hidden
## until paged.
func _page_tab(node_name: String, tip: String, turn: Callable) -> MenuChip:
	var tab := MenuChip.new(tr(ORDER_BACK), "", PaletteSkins.chrome(Palette.NET_CYAN))
	tab.name = node_name
	tab.pre_translated = true
	tab.plate = &""
	tab.label_step = UiTheme.BODY
	tab.refit()
	var widest := tab.custom_minimum_size.x
	tab.text = tr(ORDER_MORE)
	tab.min_width = widest
	tab.refit()
	tab.visible = false
	tab.size_flags_vertical = Control.SIZE_SHRINK_END
	tab.tooltip_text = UiTip.fold(tip)
	tab.pressed.connect(turn)
	return tab


## 12Q-HQ (L30, L53): deals the hand into pages of its box (HandPager) and shows `hand_page`.
func _page_hand(hand: Control) -> void:
	var cards := hand.get_node_or_null("HandCards") as HBoxContainer
	var tab := _panel.find_child(HandPager.TAB_NAME, true, false) as MenuChip if cards != null else null
	if tab == null:
		return
	var r := HandPager.apply(cards, hand.size.x, hand_page, tab, tr(ORDER_MORE), tr(ORDER_BACK))
	_hand_pages = int(r["pages"])
	hand_page = int(r["page"])
	if bool(r["changed"]):
		(hand as ScrollContainer).scroll_horizontal = 0
		_relink_hq_focus.call_deferred()


## 12Q-HQ (L31-L34): deals the selected card's rows into pages of the column's `room` (px) at
## width `col_w` (CardPager) and shows `card_page`; the column stands at `col_x` and ends at `foot`
## (page px). Returns the room the column keeps under the card for its MORE tab (px; 0 when the
## tab stands in a holo's foot beside the stamp or on the map beside a terminal card's foot, or
## when the card does not page).
func _page_card(column: Control, col_w: float, room: float, col_x: float, foot: float) -> float:
	var margin := column.get_child(0) as MarginContainer
	var stack := margin.get_child(0) as Control if margin != null else null
	var card := stack.get_node_or_null("SelectedSite") as Control if stack != null else null
	var tab := _panel.get_node_or_null(CARD_TAB_NAME) as MenuChip
	if card == null or tab == null:
		return 0.0
	var side := float(margin.get_theme_constant("margin_left") + margin.get_theme_constant("margin_right"))
	var vert := float(margin.get_theme_constant("margin_top") + margin.get_theme_constant("margin_bottom"))
	var ts := tab.get_combined_minimum_size()
	_card_tab_beside = _beside_card_foot(col_x, foot, ts)
	var tab_h := 0.0 if card is RaidHolo or _card_tab_beside.has_area() else ts.y + HqLayout.GAP
	var r := CardPager.apply(card, col_w - side, room - vert, card_page, tab, tab_h, tr(ORDER_MORE), tr(ORDER_BACK))
	_card_pages = int(r["pages"])
	card_page = int(r["page"])
	if bool(r["changed"]):
		_relink_hq_focus.call_deferred()
	return tab_h if tab.visible else 0.0


## 12Q-HQ: where a terminal card's MORE tab of size `ts` stands outside the column: in the verb slot left of
## its sticker when the slot has the room, else on the map left of the card's foot
## (the column at `col_x`, ending at `foot`), when nothing of the page is there (the work order,
## the hand and its tabs, the map key); an empty rect when the spot is taken.
func _beside_card_foot(col_x: float, foot: float, ts: Vector2) -> Rect2:
	# In the verb slot left of its sticker, under the card's foot (the slot is as wide as the column
	# at big text; nothing else stands left of the sticker's row).
	var verb := _panel.get_node_or_null("VerbSlot") as Control
	if verb != null:
		for k in verb.get_children():
			if k is VerbSticker:
				var sw := (k as Control).get_combined_minimum_size()
				if verb.size.x - sw.x - HqLayout.GAP >= ts.x and sw.y >= ts.y:
					return Rect2(Vector2(verb.position.x, verb.position.y + verb.size.y - verb.get_combined_minimum_size().y), ts)
				break
	var spot := Rect2(Vector2(col_x - HqLayout.GAP - ts.x, foot - ts.y), ts)
	if spot.position.x < HqLayout.MARGIN or spot.position.y < HqLayout.MARGIN:
		return Rect2()
	for name in ["WorkOrder", "Hand", "HandTabs"]:
		var n := _panel.get_node_or_null(name) as Control
		if n != null and n.visible and Rect2(n.position, n.size).intersects(spot):
			return Rect2()
	if hq_legend != null and is_instance_valid(hq_legend) and not hq_legend.top_level and Rect2(hq_legend.position, hq_legend.size).intersects(spot):
		return Rect2()
	return spot


## 12Q-HQ: the spot beside a terminal card's foot its MORE tab took at the last page (empty: none).
var _card_tab_beside: Rect2 = Rect2()


## 12Q-HQ: puts the card's MORE tab at the card's foot, at its left: in a holo's foot (the room it
## keeps under its rows for the DECRYPTED stamp, which stands at the right), on the map beside a
## terminal card's foot when that spot is free, else under it in the room the column kept for it
## (page px, from the column as placed).
func _place_card_tab(column: Control) -> void:
	var tab := _panel.get_node_or_null(CARD_TAB_NAME) as Control
	var margin := column.get_child(0) as MarginContainer
	var card := column.find_child("SelectedSite", true, false) as Control
	if tab == null or margin == null or card == null or not tab.visible:
		return
	var ts := tab.get_combined_minimum_size()
	tab.size = ts
	var left := column.position.x + float(margin.get_theme_constant("margin_left"))
	var foot := column.position.y + column.size.y - float(margin.get_theme_constant("margin_bottom"))
	if card is RaidHolo:
		var box := card.get_theme_stylebox(&"panel")
		var rows_end := foot - (box.content_margin_bottom if box != null else 0.0)
		tab.position = Vector2(left + RaidHolo.PAD * Settings.text_scale, maxf(rows_end, foot - ts.y))
	elif _card_tab_beside.has_area():
		tab.position = _card_tab_beside.position
	else:
		tab.position = Vector2(left, column.position.y + column.size.y + HqLayout.GAP)


## 12Q-HQ: the pad's paths again once a page turned (the shown cards and actions changed).
func _relink_hq_focus() -> void:
	if _panel != null and is_instance_valid(_panel) and _panel == hq_page:
		_link_hq_focus(_panel)


## 12Q-HQ: turns the hand to its next page (after the last, its first); the tab keeps the focus.
func turn_hand_page() -> void:
	hand_page = (hand_page + 1) % maxi(_hand_pages, 1)
	_turned(HandPager.TAB_NAME)


## 12Q-HQ: turns the selected card to its next page (after the last, its first).
func turn_card_page() -> void:
	card_page = (card_page + 1) % maxi(_card_pages, 1)
	_turned(CARD_TAB_NAME)


func _turned(tab_name: String) -> void:
	_place_hq()
	var tab := _panel.find_child(tab_name, true, false) as Control if _panel != null and is_instance_valid(_panel) else null
	if tab != null and tab.is_visible_in_tree():
		tab.grab_focus.call_deferred()


## 12Q-HQ (ART-5 acceptance: at 2.0 the selected Site's card ran under JACK IN): where the card
## column ends over the verb slot (page px): above the verb sticker as drawn (its tilt lifts a
## corner over its box, the breathing ring swells it), a gap above that.
func _column_foot(verb: Control) -> float:
	if verb.get_child_count() == 0:
		var end := verb.position.y + verb.size.y  # no verb (a Site not reachable yet): the card takes its room too
		# W3-POLISH F4: but never down over the ON AIR line when that stands in the foot gap (it ran
		# on under the card's left foot and cut CORE's last line).
		var air := verb.get_parent().get_node_or_null("OnAir") as Control if verb.get_parent() != null else null
		if air != null and air.visible and air.position.y > 0.0 and air.size.x < verb.get_parent().size.x - 1.0:
			end = minf(end, air.position.y - HqLayout.GAP)
		return end
	var foot := verb.position.y
	for k in verb.get_children():
		if k is VerbSticker:
			var s := (k as Control).get_combined_minimum_size()
			var turn := (k as Control).rotation
			foot -= maxf(0.5 * (absf(s.x * sin(turn)) + s.y * cos(turn)) - 0.5 * s.y, 0.0) + VERB_CLEAR * HqLayout.object_scale(Settings.text_scale)
			break
	return foot - HqLayout.GAP


## B4 (art director: "the minimap is hidden by default, toggled with [M] and the MAP KEY,
## never a standing panel"): the minimap shows while the player has turned it on (M, kept
## across the HQ's rebuilds: view memory, never game state) or while the MAP KEY is open.
static var minimap_open: bool = false
## The runtime action that toggles it (Settings.RUNTIME_ACTIONS: M).
const MINIMAP_ACTION := &"toggle_minimap"


## B4: true when the HQ's minimap shows (room allowing).
func minimap_shown() -> bool:
	return minimap_open or (hq_legend != null and is_instance_valid(hq_legend) and hq_legend.opened)


## B4: M: the minimap on or off.
func toggle_minimap() -> void:
	minimap_open = not minimap_open
	_place_hq()


## HQ-B: the share of the page's width the opened map key may span.
const HQ_KEY_SHARE := 0.6
## B4: the narrowest foot gap (px at 1.0) the ON AIR line lies in (its baked ON AIR block takes
## about 170 of them; narrower, it runs along the whole foot) and the corp news toast lies in.
const ON_AIR_MIN_W := 520.0
const CORP_NEWS_MIN_W := 240.0


## B4: the foot's gap between the hand's last card and the verb slot (page px; its x span: the
## ON AIR line's and the corp news toast's room), from the page's widths alone (HqLayout).
func _hq_foot_gap(page: Control) -> Rect2:
	var r := HqLayout.rects(page.size, Settings.text_scale, page.get_node_or_null("WorkOrder") != null)
	var tabs := page.get_node_or_null("HandTabs") as Control
	var cards := page.get_node_or_null("Hand/HandCards") as Control
	var verb := page.get_node_or_null("VerbSlot") as Control
	if tabs == null or cards == null or verb == null:
		return Rect2()
	var tabs_w := maxf((r["tabs"] as Rect2).size.x, tabs.get_combined_minimum_size().x)
	var x0 := (r["tabs"] as Rect2).position.x + tabs_w + HqLayout.GAP * 2.0 + cards.get_combined_minimum_size().x + HqLayout.GAP * 2.0
	var vw := maxf((r["verb"] as Rect2).size.x, verb.get_combined_minimum_size().x)
	var x1 := page.size.x - HqLayout.MARGIN - vw - HqLayout.GAP * 2.0
	return Rect2(x0, 0.0, maxf(0.0, x1 - x0), page.size.y)


## B4: puts the corp news toast in the foot's gap over the ON AIR line (or over the foot band),
## as wide as its words up to that gap.
func _place_corp_news() -> void:
	if _panel == null or not is_instance_valid(_panel) or _panel != hq_page:
		return
	var t := _panel.get_node_or_null(CorpNewsToast.NODE_NAME) as CorpNewsToast
	var ticker := _panel.get_node_or_null("OnAir") as Control
	if t == null or ticker == null:
		return
	# In the foot's gap between the hand and the verb (round 44), its foot on the page's (the ON
	# AIR line in that gap waits under it) or on the ON AIR band's top when the line runs along
	# the whole foot; the whole foot's width when even the gap is too narrow.
	var gap := _hq_foot_gap(_panel)
	var in_gap := ticker.size.x < _panel.size.x - 1.0
	var x := gap.position.x
	var room := gap.size.x
	var over_hand := -1.0
	if panel_name == "raid":
		# G2R2-2: on the raid setup the toast takes the ON AIR line's place in the foot band for its
		# hold, then the line returns: never over the map (CORE, the pencil, the paper).
		t.set_width(ticker.size.x)
		t.position = Vector2(ticker.position.x, ticker.position.y + ticker.size.y - t.size.y)
		if t.visible:
			_settle_corp_news.call_deferred()
		ticker.modulate.a = 0.0 if t.visible else 1.0
		if not t.visibility_changed.is_connected(_place_corp_news):
			t.visibility_changed.connect(_place_corp_news)
		return
	if room < CORP_NEWS_MIN_W * HqLayout.object_scale(Settings.text_scale):
		# A full hand (big text): 12Q-HQ (L49: it covered the polaroids' names) over the map, its
		# foot on the hand's top, between the work order (or the tabs) and the card column.
		var tabs := _panel.get_node("HandTabs") as Control
		var hand := _panel.get_node("Hand") as Control
		var column := _panel.get_node("CardColumn") as Control
		var order := _panel.get_node_or_null("WorkOrder") as Control
		x = tabs.position.x + tabs.size.x + HqLayout.GAP
		var past_order := order.position.x + order.size.x + HqLayout.GAP if order != null and order.visible else x
		# Right of the work order when that leaves it its room; else from the tabs (over the order's foot).
		if column.position.x - HqLayout.GAP - past_order >= CORP_NEWS_MIN_W * HqLayout.object_scale(Settings.text_scale):
			x = maxf(x, past_order)
		room = maxf(1.0, column.position.x - HqLayout.GAP - x)
		over_hand = hand.position.y - HqLayout.GAP
	t.set_width(room)
	var foot := ticker.position.y + ticker.size.y if in_gap else ticker.position.y - HqLayout.GAP
	if over_hand >= 0.0:
		foot = over_hand
	t.position = Vector2(x, foot - t.size.y)
	if t.visible:
		_settle_corp_news.call_deferred()  # a wrapped label reports its height a frame late
	# While the news shows over it, the ON AIR line in the gap waits (one strip in the foot).
	ticker.modulate.a = 0.0 if t.visible and in_gap else 1.0
	if not t.visibility_changed.is_connected(_place_corp_news):
		t.visibility_changed.connect(_place_corp_news)


## B4: the toast's height once its words have wrapped (its foot stays on the ON AIR line's).
func _settle_corp_news() -> void:
	if _panel == null or not is_instance_valid(_panel):
		return
	var t := _panel.get_node_or_null(CorpNewsToast.NODE_NAME) as CorpNewsToast
	var ticker := _panel.get_node_or_null("OnAir") as Control
	if t == null or ticker == null:
		return
	var foot := t.position.y + t.size.y
	t.size.y = t.get_combined_minimum_size().y
	t.position.y = foot - t.size.y


## HQ-B: the map's free part as last placed (page px).
var _hq_free: Rect2 = Rect2()


## HQ-B: lays the page out again once this frame's sizes have settled (a piece's minimum size
## changed: a sticker refitted for the text size, a card's rows wrapped).
func _queue_place_hq() -> void:
	if not get_tree().process_frame.is_connected(_place_hq):
		get_tree().process_frame.connect(_place_hq, CONNECT_ONE_SHOT)


## HQ-B: the map's free part (global px, or page px with `local`): the page less the work
## order, the hand, the tabs, the ON AIR line and the right column, where the camera fits the
## network.
func hq_free_rect(local: bool = false) -> Rect2:
	if _panel == null or not is_instance_valid(_panel) or _panel != hq_page:
		return Rect2()
	return _hq_free if local else Rect2(_panel.get_global_rect().position + _hq_free.position, _hq_free.size)


## HQ-B (Q5): the lots the HQ's camera fits: the Cell's network, the Sites a run can start
## from now (patrols too) and a pending raid's routes; the Central Server shows by its edge
## arrow when it falls outside.
func hq_fit_lots() -> PackedVector2Array:
	var out := PackedVector2Array()
	if city_overlay == null or not is_instance_valid(city_overlay) or RunManager.campaign == null:
		return out
	var want := {}
	for id in hq_fit_ids():
		want[id] = true
	for n in city_overlay.nodes:
		if want.has(n["id"]):
			out.append(Vector2(city_overlay.lot_of(n["id"])) + Vector2(0.5, 0.5))
	return out


## HQ-B (Q5): the Sites the HQ's camera fits: the Cell's network and a pending raid's routes,
## and at the HQ (not in the raid setup) every Site a run can start from now.
func hq_fit_ids() -> Array[StringName]:
	var c := RunManager.campaign
	var ids: Array[StringName] = []
	if panel_name == "raid" and not c.pending_raids.is_empty():
		# The setup fits what its map shows: the major (raid) nodes (S-MAPVIEW).
		var projection := RunManager.project_raid()
		for id in RaidMapNodes.major_ids(c, RaidMapNodes.route_paths(projection.events), projection.nodes).keys():
			ids.append(StringName(String(id)))
		return ids
	ids.append_array(c.grid.claimed_ids())
	# B4 (designer, HQ framing: "the page frames the Cell's network"; round 44 hq_idle): the HQ
	# idle frames the network and its frontier (the Sites a run can start from now, next to it;
	# a pending raid's routes and the patrols no longer widen it); the off-screen TARGET has its
	# red pencil edge arrow.
	for s in RunManager.launchable_sites():
		ids.append(s.id)
	return ids




## HQ-B: frames the HQ's map once its page is laid out: the fit lots in the free part at the
## raid zoom (RaidZoomFit, clamped to the raid range), then up to HQ_FIT_PASSES corrections
## on the icons as drawn (a socket floats over its roof: the lots alone frame a little low),
## never out past the raid range; then the held picture eases to it.
func fit_hq_map() -> void:
	if not is_inside_tree():  # PERF1: a frame callback that outlived the scene (left the tree mid-fit): nothing to fit, and no get_tree()
		_hq_fit_pending = false
		_hq_fit_passes = 0
		return
	if not panel_name in HQ_PAGES or city_overlay == null or not is_instance_valid(city_overlay):
		_hq_fit_pending = false
		return
	var free := hq_free_rect()
	var lots := hq_fit_lots()
	if not free.has_area() or lots.is_empty():
		_end_hq_fit()
		return
	var scr := get_global_rect()
	var city := wireframe.city
	if _hq_fit_passes == 0:
		_frame_city(RaidZoomFit.fit_zoom(CityView3D.CONFIG, lots, free.size * hq_fit_share(), size.x), _centre_of(lots), (free.get_center() - scr.position) / scr.size)
	else:
		var box: Rect2 = wireframe.unrigged(hq_fit_box)  # the camera's picture, not a held one
		var aim := Rect2(free.get_center() - free.size * hq_fit_share() * 0.5, free.size * hq_fit_share())
		if not box.has_area() or aim.encloses(box):
			_end_hq_fit()
			return
		var k := 1.0
		if box.size.x > aim.size.x or box.size.y > aim.size.y:
			k = minf(aim.size.x / box.size.x, aim.size.y / box.size.y)
		# The raid setup frames its whole network and the routes (the map stays in the RAID band):
		# past the raid range when its panels leave the map little room (big text).
		var floor_zoom := RaidZoomFit.zoom_of(CityView3D.CONFIG.zoom_ortho_max if panel_name == "raid" else CityView3D.CONFIG.raid_fit_max, size.x)
		k = clampf(k, floor_zoom / maxf(floor_zoom, city.scale.x), 1.0)
		var focus_at := scr.position + city.focus_anchor * scr.size
		var anchor := (aim.get_center() - (box.get_center() - focus_at) * k - scr.position) / scr.size
		_frame_city(city.scale.x * k, city.focus_grid, anchor)
	_hq_fit_passes += 1
	_sync_hq_band()
	city.update_camera()
	if grid_controls != null and is_instance_valid(grid_controls):
		grid_controls.sync_minimap()
	if _hq_fit_passes > HQ_FIT_PASSES:
		_end_hq_fit()
		return
	if not get_tree().process_frame.is_connected(fit_hq_map):  # B3 b: a relayout may have asked already
		get_tree().process_frame.connect(fit_hq_map, CONNECT_ONE_SHOT)


## How far the map's free part may move or change size (px) before the HQ fits again.
const HQ_REFIT_PX := 8.0
## Frames after a fit in which the page may still settle (a later change is the player's:
## a Site picked, a card lifted; the camera holds).
const HQ_SETTLE_FRAMES := 12
var _hq_fit_ended: int = -1000000


## Correction passes of the HQ's fit after the first frame, and the passes so far.
const HQ_FIT_PASSES := 4
## The share of the free part the fitted Sites take (designer 2026-10-05: err on showing more
## city round the network).
const HQ_FIT_SHARE := 0.65
## The raid setup's share: its map fits the network and the routes (the overlay spreads crowded
## icons apart, so a further zoom out never helps a big network).
const HQ_SETUP_FIT_SHARE := 0.9


## The share of the free part the fit aims for on this page.
func hq_fit_share() -> float:
	return HQ_SETUP_FIT_SHARE if panel_name == "raid" else HQ_FIT_SHARE
var _hq_fit_passes: int = 0


func _end_hq_fit() -> void:
	_hq_fit_pending = false
	_hq_fit_ended = Engine.get_process_frames()
	_hq_fit_passes = 0
	# Parity GRID-12's idea, carried over (orchestrator 2026-10-05): once fitted, the camera
	# pans (never zooms) the way that shows the most city in the map, every fitted Site kept in
	# the free part (a network on the city's edge left a third of the map past the last block).
	# (Not in the raid setup: it centres its network and the routes; the pan sent them to the
	# map's edge.)
	if panel_name == "hq" and city_overlay != null and is_instance_valid(city_overlay) and hq_page != null:
		# G2R-1: first the frame off the city's edge (the network kept in view), then the lean.
		_frame_grid(wireframe.city.scale.x, wireframe.city.focus_grid, wireframe.city.focus_anchor)
		wireframe.city.update_camera()
		var held: Array[Rect2] = []
		for id in hq_fit_ids():
			var r := _map_node_rect(id)
			if r.has_area():
				held.append(r)
		var free := hq_free_rect()
		# B4: the city is counted where the map shows (the free part; the panels cover the rest).
		var area := free
		if not held.is_empty() and free.has_area():
			var pan: Vector2 = wireframe.unrigged(func() -> Vector2: return grid_city_pan(free, area, held))
			if pan.length() >= GRID_LEAN_MIN:
				var city := wireframe.city
				_frame_grid(city.scale.x, city.focus_grid, city.focus_anchor + pan / get_global_rect().size)
				city.update_camera()
				if grid_controls != null and is_instance_valid(grid_controls):
					grid_controls.sync_minimap()
			# A network wider than the raid range's widest view leaves some Sites out: the
			# selected one is panned in (its card and verb speak of it).
			_hold_selected_in(free)
	wireframe.ease_camera()


## The selection the page last showed (a rebuild with another one follows it on the map).
var _built_selection: StringName = &""


## HQ-B: the map follows the selection: the selected Site panned into the map's free part.
func _follow_selected() -> void:
	if panel_name in HQ_PAGES and not _hq_fit_pending and city_overlay != null and is_instance_valid(city_overlay):
		_hold_selected_in(hq_free_rect())


## HQ-B: pans (never zooms) the camera the least way that brings the selected Site's icon
## inside `free` (global px, less the layout margin); nothing when it is in already.
func _hold_selected_in(free: Rect2) -> void:
	if selected_site == &"":
		return
	var r: Rect2 = wireframe.unrigged(func() -> Rect2: return _map_node_rect(selected_site))
	# W3-GRID (C4): a locked Site brings the Sites to clear first into the free part with it.
	for pid in prereqs_of(selected_site):
		var pr: Rect2 = wireframe.unrigged(func() -> Rect2: return _map_node_rect(pid))
		if pr.has_area() and r.has_area():
			r = r.merge(pr)
	var room := free.grow(-HqLayout.MARGIN)
	if not r.has_area() or not room.has_area() or room.encloses(r):
		return
	var d := Vector2.ZERO
	if r.position.x < room.position.x:
		d.x = room.position.x - r.position.x
	elif r.end.x > room.end.x:
		d.x = room.end.x - r.end.x
	if r.position.y < room.position.y:
		d.y = room.position.y - r.position.y
	elif r.end.y > room.end.y:
		d.y = room.end.y - r.end.y
	var city := wireframe.city
	_frame_grid(city.scale.x, city.focus_grid, city.focus_anchor + d / get_global_rect().size)
	city.update_camera()
	if grid_controls != null and is_instance_valid(grid_controls):
		grid_controls.sync_minimap()


## HQ-B: the screen box (global px) round the icons of the Sites the HQ's camera fits.
func hq_fit_box() -> Rect2:
	var box := Rect2()
	var first := true
	for id in hq_fit_ids():
		var r := _map_node_rect(id)
		if not r.has_area():
			continue
		box = r if first else box.merge(r)
		first = false
	return box


## HQ-B: the map cursor stepped (pad left / right): the next Site in the Grid's order is
## selected and the cursor keeps the focus.
func _cursor_step(step: int) -> void:
	_hq_focus = "MapCursor"
	if panel_name == "raid":
		# The setup steps through the Cell's nodes (the defences' targets).
		var claimed := RunManager.campaign.grid.claimed_ids()
		if not claimed.is_empty():
			select_target(claimed[posmod(claimed.find(selected_site) + step, claimed.size())])
		return
	step_site(step)


## HQ-B: the HQ's drag targets: your nodes on the map take a crew card (station; CORE
## recalls), each runnable Site takes one (picks them as its runner), the CREW tab takes a
## recruit, the next run's kit a boost.
func _register_hq_drops_b(launchable: Array[SiteData]) -> void:
	var c := RunManager.campaign
	for site_id in c.grid.claimed_ids():
		var sid: StringName = site_id
		var kind := "recall" if sid == c.grid.home_site_id else "station"
		drops.add_target("%s:%s" % [kind, sid], ["crew"], kind, sid, _map_node_rect.bind(sid))
	for s in launchable:
		if not c.grid.is_claimed(s.id):
			drops.add_target("site:%s" % s.id, ["crew"], "jack", s.id, _map_node_rect.bind(s.id))
	var crew_tab := _panel.find_child("Tab_CREW", true, false) as Control
	if crew_tab != null:
		drops.add_target("roster", ["recruit"], "roster", null, DropLayer.rect_of(crew_tab))
	var queue := _panel.find_child("QueuedBoosts", true, false) as Control
	if queue != null:
		drops.add_target("queue", ["boost"], "queue", null, DropLayer.rect_of(queue))
	if _jack_button != null:
		drops.add_target("jack", ["crew"], "jack", selected_site, DropLayer.rect_of(_jack_button))


## HQ-B: the pad's paths on the HQ: the map cursor first; down from it to the hand (the
## lifted card), up from the hand back to it; the tabs left of the hand, the card's actions
## and the verb at the right; the work order's RAID SETUP above the map.
func _link_hq_focus(page: Control) -> void:
	var cursor := page.get_node("MapCursor") as Control
	var cards: Array[Control] = []
	_usable_in(page.get_node("Hand"), cards)
	var tabs: Array[Control] = []
	_usable_in(page.get_node("HandTabs"), tabs)
	var card_actions: Array[Control] = []
	_usable_in(page.get_node("CardColumn"), card_actions)
	var card_more := page.get_node_or_null(CARD_TAB_NAME) as Control
	if card_more != null and card_more.is_visible_in_tree():
		card_actions.append(card_more)  # 12Q-HQ: the card's MORE tab, after its actions
	var verb: Array[Control] = []
	_usable_in(page.get_node("VerbSlot"), verb)
	var setup := page.find_child("RaidSetup", true, false) as Control
	var lifted: Control = null
	for k in cards:
		if k is CrewHandCard and (k as CrewHandCard).picked:
			lifted = k
	if lifted == null and not cards.is_empty():
		lifted = cards[0]
	if lifted != null:
		cursor.focus_neighbor_bottom = cursor.get_path_to(lifted)
	elif not tabs.is_empty():
		cursor.focus_neighbor_bottom = cursor.get_path_to(tabs[0])
	var key: Control = hq_legend.fold_button if hq_legend != null and is_instance_valid(hq_legend) else null
	if setup != null:
		cursor.focus_neighbor_top = cursor.get_path_to(setup)
		setup.focus_neighbor_bottom = setup.get_path_to(cursor)
		if key != null:
			setup.focus_neighbor_right = setup.get_path_to(key)
	elif key != null:
		cursor.focus_neighbor_top = cursor.get_path_to(key)
	if key != null:
		key.focus_neighbor_bottom = key.get_path_to(cursor)
		key.focus_neighbor_left = key.get_path_to(setup if setup != null else cursor)
		if not card_actions.is_empty():
			card_actions[0].focus_neighbor_top = card_actions[0].get_path_to(key)
	if not card_actions.is_empty():
		cursor.focus_neighbor_right = cursor.get_path_to(card_actions[0])
	for i in cards.size():
		var k := cards[i]
		k.focus_neighbor_top = k.get_path_to(cursor)
		if i > 0:
			k.focus_neighbor_left = k.get_path_to(cards[i - 1])
		elif not tabs.is_empty():
			k.focus_neighbor_left = k.get_path_to(tabs[mini(hand_tab, tabs.size() - 1)])
		if i + 1 < cards.size():
			k.focus_neighbor_right = k.get_path_to(cards[i + 1])
		elif not verb.is_empty():
			k.focus_neighbor_right = k.get_path_to(verb[0])
	for i in tabs.size():
		var t := tabs[i]
		if i > 0:
			t.focus_neighbor_top = t.get_path_to(tabs[i - 1])
		else:
			t.focus_neighbor_top = t.get_path_to(cursor)
		if i + 1 < tabs.size():
			t.focus_neighbor_bottom = t.get_path_to(tabs[i + 1])
		if not cards.is_empty():
			t.focus_neighbor_right = t.get_path_to(cards[0])
	for v in verb:
		if not card_actions.is_empty():
			v.focus_neighbor_top = v.get_path_to(card_actions[card_actions.size() - 1])
		if not cards.is_empty():
			v.focus_neighbor_left = v.get_path_to(cards[cards.size() - 1])
	if not card_actions.is_empty() and not verb.is_empty():
		card_actions[card_actions.size() - 1].focus_neighbor_bottom = card_actions[card_actions.size() - 1].get_path_to(verb[0])
	for a in card_actions:
		if a.focus_neighbor_left == NodePath():
			a.focus_neighbor_left = a.get_path_to(cursor)


## The focusable controls under `node`, in tree order.
func _usable_in(node: Node, out: Array[Control]) -> void:
	for child in node.get_children():
		if child is Control and (child as Control).is_visible_in_tree() and (child as Control).focus_mode != Control.FOCUS_NONE \
				and (child is BaseButton and not (child as BaseButton).disabled):
			out.append(child)
			continue
		_usable_in(child, out)


## Node types the player can install, in id order (home cores excluded); locked ones
## are listed but disabled.
func _node_choices() -> Array[NetworkNodeData]:
	var out: Array[NetworkNodeData] = []
	for id in RunManager.lookup().ids_of_class(&"NetworkNodeData"):
		var node := RunManager.lookup().get_content(id) as NetworkNodeData
		if node != null and node.node_type != RC.NetworkNodeType.HOME_SERVER and node.install_cost > 0:
			out.append(node)
	return out


## HQ-B (b): the City Grid page folded into the HQ (the HQ is the raid-band city with every
## Site on it): the Grid opens the HQ with its selected Site.
func show_grid() -> void:
	show_hq()


## Parity fix (GRID-12): the boss's TARGET pencil (circle and word) as global rects: the
## Grid's fit, lean and pan hold it on the map with the nodes (it sat half under the minimap
## or the side column). Empty without a shown Central Server.
func _grid_pencil_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if city_overlay == null or not is_instance_valid(city_overlay) or not city_overlay.is_inside_tree():
		return out
	var xf := city_overlay.get_global_transform()
	for n in city_overlay.nodes:
		if CityMapOverlay.is_boss(n) and city_overlay.marker_shown(n):
			var l := city_overlay.boss_layout(n)
			for key in ["circle", "word"]:
				if l.has(key):
					out.append(xf * (l[key] as Rect2))
	return out


## Parity fix (GRID-12): the pan (screen px) that shows the most of the city in the map's
## `area` (global) while every node (icon and tier pips) stays inside `free` (global): the
## best of GRID_CITY_STEPS² pans over the room the nodes leave, the shortest on a tie.
func grid_city_pan(free: Rect2, area: Rect2, held: Array[Rect2] = []) -> Vector2:
	# HQ-B: the HQ holds only its fitted Sites (`held`) in the free part.
	var rects: Array[Rect2] = held.duplicate() if not held.is_empty() else LegendSpot.node_rects(city_overlay, false)
	rects.append_array(_grid_pencil_rects())
	if rects.is_empty():
		return Vector2.ZERO
	var box := rects[0]
	for r in rects:
		box = box.merge(r)
	var aim := free.grow(-LegendSpot.FIT_INSET) if free.size.x > LegendSpot.FIT_INSET * 4.0 and free.size.y > LegendSpot.FIT_INSET * 4.0 else free
	# Per axis: the pans that hold the box in `aim` (which may move a node or the pencil back
	# onto the map); where the box is wider than `aim`, no pan on that axis.
	var lo := aim.position - box.position
	var hi := aim.end - box.end
	for axis in 2:
		if lo[axis] > hi[axis]:
			lo[axis] = 0.0
			hi[axis] = 0.0
	var best := Vector2.ZERO
	var best_share := -1.0  # a pan in the range always wins (it may have to move the box in)
	for i in GRID_CITY_STEPS + 1:
		for j in GRID_CITY_STEPS + 1:
			var d := Vector2(lerpf(lo.x, hi.x, float(i) / GRID_CITY_STEPS), lerpf(lo.y, hi.y, float(j) / GRID_CITY_STEPS))
			var share := grid_on_city_share(area, d)
			if share > best_share + 0.0001 or (is_equal_approx(share, best_share) and d.length() < best.length()):
				best = d
				best_share = share
	return best


## Parity fix (GRID-12): the share of the map `area`'s (global) sample points whose ground lies
## on the city (the config's city rect), with the camera panned by `pan` screen px.
func grid_on_city_share(area: Rect2, pan: Vector2 = Vector2.ZERO) -> float:
	var city := wireframe.city
	var to_page := get_global_transform().affine_inverse()
	var cfg_rect := Rect2(CityView3D.CONFIG.city_rect)
	var focus := city.focus_grid if city.focus_grid != Vector2.INF else Vector2.ZERO
	var on := 0
	for i in GRID_CITY_SAMPLES:
		for j in GRID_CITY_SAMPLES:
			var p := to_page * (area.position + area.size * Vector2((i + 0.5) / GRID_CITY_SAMPLES, (j + 0.5) / GRID_CITY_SAMPLES))
			if cfg_rect.has_point(CityMapCamera.grid_at(p - pan, size, focus, city.focus_anchor, city.scale.x, city.tile_b())):
				on += 1
	return float(on) / float(GRID_CITY_SAMPLES * GRID_CITY_SAMPLES)


## Parity fix (GRID-12): the pans tried per axis and the map's sample points per side.
const GRID_CITY_STEPS := 8
const GRID_CITY_SAMPLES := 12


## ANIM-R5 P8: the run rows' gains read as what clearing gives, never as buttons: a caption
## before them ("IF CLEARED:"), the Sites a clear opens named as Sites, CLAIMABLE for a Site
## that can be claimed.
const GAIN_CAPTION := "IF CLEARED:" # TR
const GAIN_OPENS_ONE := "OPENS %d SITE" # TR
const GAIN_OPENS := "OPENS %d SITES" # TR
## ANIM-R6 C15: what claiming means, in the badge's own words (CLAIMABLE left a beginner asking).
const GAIN_CLAIMABLE := "CAN BE YOUR NODE" # TR


## H24 K4: what clearing Site `s` gives and risks (`preview` = CampaignRules.clear_preview),
## one Badge each with its icon and a tooltip: the Exploit, the Heat change (a drop:
## the cooling icon), a raid it brings, the win, Schematics, the Sites it opens (names
## and kinds in the tooltip), and whether it can be claimed; "no gain" for a patrol.
func run_gains(_site: SiteData, preview: Dictionary) -> Array[Badge]:
	var out: Array[Badge] = []
	if bool(preview.get("won", false)):
		out.append(Badge.new(CityMapOverlay.tr_word("WIN"), Palette.CELL_ACID, "", CityMapOverlay.tr_word("Clearing it wins the campaign.")).with_icon(StatIcon.WON))
	var ex := int(preview.get("exploit", -1))
	if ex >= 0:
		var ename := String(RC.ExploitType.keys()[ex]).capitalize()
		out.append(Badge.new(CityMapOverlay.tr_word("EXPLOIT"), Palette.CELL_ACID, "", CityMapOverlay.tr_word("Clearing it gives the %s Exploit for the Central Server breach.") % ename).with_icon(StatIcon.EXPLOITS))
	var heat := int(preview.get("heat", 0))
	if heat != 0:
		out.append(Badge.new(CityMapOverlay.tr_word("HEAT %s") % TextDb.signed(heat), Palette.NET_CYAN if heat < 0 else StatIcon.color_of(StatIcon.HEAT), "",
			CityMapOverlay.tr_word("Clearing it changes Heat by %s.") % TextDb.signed(heat)).with_icon(StatIcon.COOLING if heat < 0 else StatIcon.HEAT))
	if bool(preview.get("raid", false)):
		# W3-GRID (C3): the warning names the Heat line it crosses (the rule's own list).
		var crossed: Array = preview.get("crosses", [])
		var line := CityMapOverlay.tr_word("Clearing it now brings a raid on your network.")
		if not crossed.is_empty():
			line = CityMapOverlay.tr_word("Clearing it takes Heat past %d: that brings a raid on your network.") % int(crossed.back())
		out.append(Badge.new(CityMapOverlay.tr_word("RAID"), Palette.CELL_PINK, "", line).with_icon(StatIcon.RAIDS))
	var sch := int(preview.get("schematics", 0))
	if sch != 0:
		out.append(Badge.new(TextDb.signed(sch), Palette.NET_CYAN, "", CityMapOverlay.tr_word("Clearing it gives %s Schematics.") % TextDb.signed(sch)).with_icon(StatIcon.SCHEMATICS))
	var opens: Array = preview.get("opens", [])
	if not opens.is_empty():
		var named := PackedStringArray()
		for id in opens:
			named.append(_site_kind_name(id))
		# ANIM-R5 P8: says what opens ("OPENS 1" read as a count of nothing).
		out.append(Badge.new(CityMapOverlay.tr_word(GAIN_OPENS_ONE if opens.size() == 1 else GAIN_OPENS) % opens.size(), Palette.NET_CYAN, "",
			CityMapOverlay.tr_word("Clearing it opens %d more Sites to runs: %s.") % [opens.size(), "; ".join(named)]).with_icon(StatIcon.LINKS))
	if bool(preview.get("claimable", false)):
		# ANIM-R5 P8: a quality, not a verb (CLAIM read as a button on the row).
		out.append(Badge.new(CityMapOverlay.tr_word(GAIN_CLAIMABLE), Palette.CELL_TURF, "", CityMapOverlay.tr_word("Once cleared you can claim it (Schematics): it becomes a node of your network, which raids come for.")).with_icon(StatIcon.CLAIM))
	if out.is_empty():
		out.append(Badge.new(CityMapOverlay.tr_word("NO GAIN"), Color(Palette.PAPER, 0.6), "", CityMapOverlay.tr_word("A patrol: loot, Heat and Rank from the run, no objective.")).with_icon(StatIcon.RUNS))
	for b in out:
		b.name = "Gain_%d" % out.find(b)
	return out


## ART-5 5a: the Grid's Sites for the minimap: yours lime, the target red, the rest white.
func _minimap_sites() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if city_overlay == null or not is_instance_valid(city_overlay):
		return out
	for n in city_overlay.nodes:
		var kind := "site"
		if String(n.get("kind", "")) == CityMapOverlay.KIND_HOME or String(n.get("mark", "")) == CityMapOverlay.MARK_SPRAY:
			kind = "you"
		elif String(n.get("kind", "")) == CityMapOverlay.KIND_CENTRAL_SERVER:
			kind = "target"
		out.append({"at": Vector2(city_overlay.lot_of(n["id"])) + Vector2(0.5, 0.5), "kind": kind})
	return out


## Mounts the map overlay on the net city and frames the camera on it. `zoom` > 1 moves
## the camera in; `focus` (grid) overrides the graph's centre.
func _mount_city_map(nodes: Array[Dictionary], edges: Array[Dictionary], look: int, anchor: Vector2, zoom: float = 1.0, focus: Vector2 = Vector2.INF) -> void:
	_clear_city_map()
	var city := wireframe.city
	city_overlay = CityMapOverlay.new(city)
	# H24 S4: the node tips come translated (the screens build them), shown as given.
	city_overlay.tooltip_auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	city.add_child(city_overlay)
	city_overlay.set_look(look)
	city_overlay.set_graph(nodes, edges)
	_frame_city(zoom, city_overlay.centre() if focus == Vector2.INF else focus, anchor)


## RAID-VIS F2 / F3: the per-node outcome marks on the mounted map (`RaidNodeMarkLayer`): the standing DOWN / TAKEN
## ones from the Grid (the HQ, the Grid and the raid setup, until the node is repaired or reclaimed), or the
## raid's own, HOLDS included (the report). A TAKEN Site next to the territory is written ENTRY POINT.
func _mount_node_marks(marks: Dictionary) -> void:
	var c := RunManager.campaign
	if city_overlay == null or c == null:
		return
	var layer := RaidNodeMarkLayer.new(city_overlay)
	city_overlay.add_child(layer)
	layer.set_marks(marks, Palette.corp_color(c.corporation_id), RaidOutcome.entry_points(c.grid, RunManager.corporation.city_grid))
	layer.avoid = _hud_word_rects
	_node_marks = layer


## A-085: the rects of the HUD's words and usable buttons (global px), which the ENTRY POINT label keeps off.
func _hud_word_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for n in find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or (city_overlay != null and city_overlay.is_ancestor_of(c)) or c.size.x <= 0.0:
			continue
		if (c is Label and (c as Label).text != "") or (c is BaseButton and not (c as BaseButton).disabled) or c is HudStats:
			out.append(c.get_global_rect())
	return out


## The mounted map's mark layer (null when none).
var _node_marks: RaidNodeMarkLayer = null


## G2R-1: `_frame_city` for the HQ's own framing (once fitted, lean, follow the selection): the frame
## never shows past the city's edge, but only so far as the network (the fitted Sites and the
## selected one) stays in the map's free part; the network wins over the edge.
func _frame_grid(zoom: float, focus: Vector2, anchor: Vector2) -> void:
	var free := hq_free_rect()
	if panel_name == "hq" and free.has_area() and wireframe.city.city3d and focus != Vector2.INF:
		var scr := get_global_rect()
		# The network: the fitted Sites and the selected one, each held where its icon is drawn (the
		# icon floats over its lot: its offset from the lot's ground point, at the camera now).
		var city := wireframe.city
		var cur_focus: Vector2 = city.focus_grid if city.focus_grid != Vector2.INF else Vector2.ZERO
		var ids := hq_fit_ids()
		if selected_site != &"" and not ids.has(selected_site):
			ids.append(selected_site)
		var keep := PackedVector2Array()
		var keep_off := PackedVector2Array()
		var half := 0.0
		for n in city_overlay.nodes:
			if not ids.has(n["id"]):
				continue
			var r := _map_node_rect(n["id"])
			if not r.has_area():
				continue
			var g := Vector2(city_overlay.lot_of(n["id"])) + Vector2(0.5, 0.5)
			keep.append(g)
			var off := r.get_center() - scr.position - CityMapCamera.screen_of(g, size, cur_focus, city.focus_anchor, city.scale.x, city.tile_b())
			keep_off.append(off * (zoom / maxf(city.scale.x, 0.0001)))  # measured at the camera now, held at `zoom`
			half = maxf(half, r.size.y * 0.5)
		var rect := Rect2(free.position - scr.position, free.size)
		if rect.size.x > LegendSpot.FIT_INSET * 4.0 and rect.size.y > LegendSpot.FIT_INSET * 4.0:
			rect = rect.grow(-LegendSpot.FIT_INSET)
		if rect.size.y > half * 6.0 and rect.size.x > half * 6.0:
			rect = rect.grow(-half)  # the whole icon, not only its centre, stays in the free part
		var f := CityMapCamera.keep_on_city(CityView3D.CONFIG, size, focus, anchor, zoom, wireframe.city.tile_b(), keep, rect, keep_off)
		zoom = float(f["scale"])
		focus = f["focus"]
		anchor = f["anchor"]
	_frame_city(zoom, focus, anchor)


## Camera on the net city: zoom and put grid point `focus` at screen fraction `anchor`.
func _frame_city(zoom: float, focus: Vector2, anchor: Vector2) -> void:
	var city := wireframe.city
	city.scale = Vector2(zoom, zoom)
	city.offset_left = 0
	city.offset_top = 0
	city.offset_right = size.x / zoom - size.x
	city.offset_bottom = size.y / zoom - size.y
	city.focus_grid = focus
	city.focus_anchor = anchor
	city.refresh()
	wireframe.sync_hold()  # ANIM-5: a held frame stays on screen through the change


func _clear_city_map() -> void:
	if city_overlay != null and is_instance_valid(city_overlay):
		city_overlay.queue_free()
	city_overlay = null
	var city := wireframe.city
	if city.view3d != null and not city.view3d.uplink_pads.is_empty():
		city.view3d.set_uplink_pads([])  # ART-3 6w: the raid's pads go with its map
	if city.focus_grid != Vector2.INF or city.scale != Vector2.ONE:
		city.focus_grid = Vector2.INF
		city.scale = Vector2.ONE
		city.offset_right = 0
		city.offset_bottom = 0
		city.refresh()


## The campaign's Grid as a graph for the city overlay (CityLayout.grid_graph).
func grid_graph() -> Dictionary:
	return CityLayout.grid_graph(RunManager.campaign, RunManager.corporation, _threat_paths(), selected_site, true)


## Pending raids' routes, entry -> home, for the map's corporate arrows.
func _threat_paths() -> Array[Array]:
	return CityLayout.threat_paths(RunManager.campaign, RunManager.corporation)


## Selects a Site clicked on the Grid map and redraws the Grid with its actions first.
## ANIM-5 (4.14): the picture holds the old frame while the page refits and then eases
## to the new one (the camera leans toward the Site, `grid_lean`).
func select_site(site_id: StringName) -> void:
	if panel_name in HQ_PAGES:
		wireframe.hold_camera()
	selected_site = site_id
	show_grid()


## Selects the Site `step` places after the selected one in the Grid's order (wraps), so a
## pad reaches every Site without the map (H20).
func step_site(step: int) -> void:
	var to := stepped_site(step)
	if to != &"":
		select_site(to)


## The Site `step` places after the selected one in the Grid's order (wraps; &"" when the
## Grid has none).
func stepped_site(step: int) -> StringName:
	var sites := RunManager.corporation.city_grid.sites.filter(func(s: SiteData) -> bool: return s != null)
	if sites.is_empty():
		return &""
	var i := 0
	for k in sites.size():
		if sites[k].id == selected_site:
			i = k
	return sites[posmod(i + step, sites.size())].id


## Site `id`'s name and kind for a tooltip ("Kill-Switch Authority, a T2 Exploit Site").
func _site_kind_name(id: StringName) -> String:
	var sd := CampaignRules.site_data(RunManager.corporation, id)
	if sd == null:
		return site_name(id)
	var kind := CityLayout.site_kind(RunManager.campaign, sd)
	if kind == CityMapOverlay.KIND_HOME:
		return tr("%s, your home server") % tr(CityLayout.HOME_LABEL)
	var word := CityMapOverlay.kind_word(kind)  # already translated
	if SiteText.is_named(sd):
		return tr("%s, a T%d %s") % [SiteText.label(sd), sd.tier, word]
	return tr("a T%d %s") % [sd.tier, word if kind == CityMapOverlay.KIND_TIER else tr("%s Site") % word]


## The glyph the map puts on a Site (objective, tier, CORE).
func _site_glyph(site: SiteData) -> String:
	var c := RunManager.campaign
	if site.id == c.grid.home_site_id:
		return GLYPH_HOME
	match CampaignRules.site_objective(c, site):
		RC.SiteObjective.EXPLOIT:
			return GLYPH_EXPLOIT
		RC.SiteObjective.HEAT_REDUCTION:
			return GLYPH_HEAT
		RC.SiteObjective.CENTRAL_SERVER:
			return GLYPH_CENTRAL_SERVER
	return CityMapOverlay.tier_text(site.tier)


## The picked Site as a card (H20, replacing the Site list): its facts as badges (status,
## objective, node and integrity, upgrades, assets, station) and the actions it allows now
## (launch, claim, repair, upgrade). Named "SelectedSite".
func _site_card(site: SiteData, launchable: Array[SiteData], living: Array[OperativeState], choices: Array[NetworkNodeData]) -> Control:
	var c := RunManager.campaign
	var cfg := RunManager.config()
	var lookup := RunManager.lookup()
	var s := c.grid.site(site.id)
	var status := int(s["status"])
	# B4 (review section c, round 44): a corporate (or taken) Site's file is hacked intel, a
	# holo; the Cell's own nodes (cleared, claimed, CORE) keep their terminal cards.
	if status == GridState.SiteStatus.CORPORATE or status == GridState.SiteStatus.TAKEN:
		return _site_holo(site, launchable, living)
	var accent := Palette.CELL_TURF if status == GridState.SiteStatus.CLAIMED else (Palette.NET_CYAN if status == GridState.SiteStatus.CLEARED else Palette.corp_color(c.corporation_id))
	var card_title := site_name(site.id)
	if status == GridState.SiteStatus.CLAIMED:
		# B4 (round 44): "CORE  //  HOME SERVER": the node and its type.
		card_title = "%s  //  %s" % [site_name(site.id).to_upper(), _display(c.grid.node_type_of(site.id)).to_upper()]
		if site_name(site.id).to_upper() == _display(c.grid.node_type_of(site.id)).to_upper():
			card_title = site_name(site.id).to_upper()  # W3-POLISH F4: CORE is "HOME SERVER", once
	var card := CrtWindow.new(card_title, accent)
	card.name = "SelectedSite"
	card.set_meta(&"shows", [site.id, int(status)])  # ANIM-R3 B6: what refresh_site_card compares
	# H24 K7: tier and status words translated here, once.
	card.tag_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	card.tag_label.text = "%s // %s" % [CityMapOverlay.tier_text(site.tier), CityMapOverlay.tr_word(String(STATUS_NAMES.get(status, "?"))).to_upper()]
	var facts := HFlowContainer.new()
	facts.name = "SiteFacts"
	facts.add_theme_constant_override("h_separation", 10)
	facts.add_theme_constant_override("v_separation", 4)
	card.body.add_child(facts)
	var status_badge := Badge.new(CityMapOverlay.tr_word(String(STATUS_NAMES.get(status, "?"))), accent, _site_glyph(site), tr(String(STATUS_TIPS.get(status, ""))))
	status_badge.name = "StatusBadge"
	if status == GridState.SiteStatus.CLAIMED:
		# ANIM-R3 B6: a claimed Site says so plainly (CLAIMED with the claim mark), and offers
		# no CLAIM.
		status_badge.text = CityMapOverlay.tr_word(String(STATUS_NAMES[status])).to_upper()
		status_badge.with_icon(StatIcon.CLAIM)
	elif CityLayout.site_kind(c, site) == CityMapOverlay.KIND_HEAT:
		status_badge.with_icon(StatIcon.COOLING)  # H24 K5: the Heat reduction Site's own icon
	facts.add_child(status_badge)
	var objective := CampaignRules.site_objective(c, site)
	if objective == RC.SiteObjective.EXPLOIT:
		var ename := exploit_name(site.exploit_type)
		facts.add_child(Badge.new(ename, Palette.CELL_ACID, GLYPH_EXPLOIT, tr("Clear this Site for the %s Exploit (%d/%d for the breach).") % [ename, c.exploits.size(), cfg.min_exploits_for_breach]).with_icon(StatIcon.EXPLOITS))
	elif objective == RC.SiteObjective.HEAT_REDUCTION:
		var dh := HeatRules.scaled_delta(c, site.heat_change, cfg)
		facts.add_child(Badge.new(CityMapOverlay.tr_word("Heat %s") % TextDb.signed(dh), Palette.NET_CYAN, GLYPH_HEAT, tr("Clearing this Site changes Heat by %d.") % dh).with_icon(StatIcon.COOLING if dh < 0 else StatIcon.HEAT))
	elif objective == RC.SiteObjective.CENTRAL_SERVER:
		facts.add_child(Badge.new(tr("CENTRAL SERVER"), Palette.corp_color(c.corporation_id), GLYPH_CENTRAL_SERVER, tr("The corporation's core. The breach needs %d Exploits.") % cfg.min_exploits_for_breach))
	elif site.objective == RC.SiteObjective.HEAT_REDUCTION:
		facts.add_child(Badge.new(CityMapOverlay.tr_word("off"), Color(Palette.NET_CYAN, 0.6), GLYPH_HEAT, tr("This Site's Heat objective is switched off at this ICE level.")).with_icon(StatIcon.COOLING))
	if c.grid.is_claimed(site.id):
		_node_rows(card, site, facts)
	var row := HFlowContainer.new()
	row.name = "SiteActions"
	row.add_theme_constant_override("h_separation", 8)
	card.body.add_child(row)
	var launchable_here := false
	for l in launchable:
		if l.id == site.id:
			launchable_here = true
	# ART-5 5d (Group 1 naive audit P2): a Site with no JACK IN says why, and what to do first.
	var why := why_not_runnable(site, launchable_here, living)
	if site.id == c.grid.home_site_id and String(site_verb(site, false).get("verb", "")) != "":
		why = ""  # B4 (round 44): CORE with a verb (PATCH) needs no note; a full CORE says why
	if why != "":
		var note := Label.new()
		note.name = "WhyNot"
		note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # translated here, once
		note.text = why
		note.theme_type_variation = UiTheme.BODY_TEXT
		note.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.BODY))
		note.add_theme_color_override("font_color", Palette.TEXT_HI)
		UiWrap.whole_words(note)
		note.custom_minimum_size.x = MIN_NOTE_WIDTH
		card.body.add_child(note)
		card.body.move_child(note, row.get_index())
	if launchable_here and not living.is_empty():
		# HQ-B: the runner is the hand's lifted card; JACK IN is the verb slot's sticker. The card
		# names who runs it (or the rule's reason they can't).
		var runner := selected_op()
		var runner_line := Label.new()
		runner_line.name = "Runner"
		runner_line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var why_runner := _pick_error(runner.id, site.id) if runner != null else ""
		if why_runner == DropLayer.SKIP:
			why_runner = ""
		runner_line.text = (tr("RUNNER: %s R%d") % [runner.name, runner.rank]) if runner != null else ""
		if why_runner != "":
			runner_line.text += "  //  " + why_runner
		runner_line.add_theme_color_override("font_color", Palette.HARM if why_runner != "" else Palette.CELL_ACID)
		UiWrap.whole_words(runner_line)
		runner_line.custom_minimum_size.x = MIN_NOTE_WIDTH
		card.body.add_child(runner_line)
		card.body.move_child(runner_line, row.get_index())
	# HQ-B (b): the crew's posts on the node card: the runner stations here (a free post on an
	# active node of yours) or comes back from here.
	var who := selected_op()
	if who != null and c.grid.is_active_node(site.id) and site.id != c.grid.home_site_id:
		var node_data := lookup.get_content(c.grid.node_type_of(site.id)) as NetworkNodeData
		var here := CampaignRules.stationed_site(c, who.id) == site.id
		if here:
			var oid := who.id
			var rb := _button(tr("Recall %s") % who.name, func() -> void: recall(oid))
			rb.name = "RecallHere"
			_add_tip(row, rb, tr("Bring %s back from %s.") % [who.name, site_name(site.id)])
			var no_recall := CampaignRules.recall_error(c, oid)
			if no_recall != "":
				rb.disabled = true  # v2 port S7
				rb.tooltip_text = UiTip.fold(no_recall)
		elif node_data != null and node_data.station_slots > 0 and c.grid.stationed_on(site.id) == &"":
			var oid := who.id
			var sid := site.id
			var sb := _button(tr("Station %s") % who.name, func() -> void: station(oid, sid))
			sb.name = "StationHere"
			_add_tip(row, sb, tr("%s guards %s (%s): the class's station bonus helps it hold in raids.") % [who.name, site_name(site.id), TextDb.t(node_data, "description")])
	# HQ-B (d): what clearing it gives and risks (the rules' own preview: preview equals result),
	# for a Site a run can start from.
	if launchable_here and site.id != c.grid.home_site_id:
		var gains := _gains_row(site)
		card.body.add_child(gains)
		card.body.move_child(gains, row.get_index())
	# HQ-B (d) (Q11, q11_a_claim.png): a cleared Site of the Cell's to build on: the node tiles
	# with their prices (the locked ones show their unlock); the pick sets CLAIM's price.
	if c.grid.is_cleared(site.id) and site.claimable:
		var cap := Label.new()
		cap.name = "PickCaption"
		cap.set_meta(CardPager.WITH_NEXT, true)  # 12Q-HQ: on its tiles' page
		cap.text = tr("PICK THE NODE TO BUILD")
		cap.add_theme_font_override("font", Palette.mono())
		cap.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
		cap.add_theme_color_override("font_color", PaletteSkins.chrome(Palette.NET_CYAN))
		card.body.add_child(cap)
		var tiles := GridContainer.new()
		tiles.name = "NodeTiles"
		tiles.columns = NODE_TILE_COLUMNS
		tiles.add_theme_constant_override("h_separation", 6)
		tiles.add_theme_constant_override("v_separation", 6)
		card.body.add_child(tiles)
		var picked := claim_choice()
		for node in choices:
			var available := CampaignRules.node_available(RunManager.profile, lookup, node)
			var unlock := _unlock_cost_of(node)
			var tile := MenuChip.new(TextDb.t(node, "display_name"), (tr("%d SCHEM.") % node.install_cost) if available else (tr("unlock %d") % unlock if unlock > 0 else tr("locked")))
			tile.pre_translated = true
			tile.name = "NodeTile_%s" % node.id
			tile.plate = &"tile"  # settings.py tiles: the picked one filled
			tile.refit()
			tile.selected = node.id == picked
			tile.disabled = not available
			tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tile.tooltip_text = UiTip.fold(TextDb.t(node, "description"))
			var nid := node.id
			tile.pressed.connect(pick_claim.bind(nid))
			tiles.add_child(tile)
		card.body.move_child(cap, row.get_index())
		card.body.move_child(tiles, row.get_index())
	# HQ-B (d): a Site whose verb is not JACK IN but a run can start from (a cleared or claimed
	# Site's patrol): PATROL IT INSTEAD, a chip on the card (the slot holds CLAIM / UPGRADE ...).
	if launchable_here and site_verb(site, true).get("verb", "") != VERB_JACK_IN and not living.is_empty():
		var sid5 := site.id
		var patrol := MenuChip.new(tr("PATROL IT INSTEAD"), tr("a full run, no objective"))
		patrol.pre_translated = true
		patrol.name = "PatrolHere"
		patrol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		patrol.tooltip_text = UiTip.fold(tr("JACK IN to %s for a patrol with %s: loot, Heat and Rank from the run, no objective.") % [site_name(sid5), selected_op().name if selected_op() != null else "-"])
		patrol.pressed.connect(func() -> void:
			var op := selected_op()
			if op != null:
				launch(sid5, op.id))
		row.add_child(patrol)
	return card


## The node tiles' columns on the CLAIM card.
const NODE_TILE_COLUMNS := 2
## B4: the holo Site file's row captions (translation keys).
const ROW_TYPE := "TYPE" # TR
const ROW_REWARDS := "REWARDS" # TR
const ROW_LINK := "LINK" # TR
const ROW_STATUS := "STATUS" # TR


## B4 (review section c, round 44 `hq_idle.png`): the selected corporate Site's file as a
## decrypted holo (SiteHoloCard, named "SelectedSite"): "T2 // NAME" over "CORP // SITE FILE
## n"; TYPE (its kind and the run it starts), REWARDS (the rules' clear preview: preview equals
## result), LINK (the owned end JACK IN runs from) or why it can't be run; IF CLEARED (the same
## badges); the runner's refusal when the lifted card can't run it (the RUNNER tag on the
## crew's polaroid names who goes).
func _site_holo(site: SiteData, launchable: Array[SiteData], living: Array[OperativeState]) -> SiteHoloCard:
	var c := RunManager.campaign
	# ART-5 acceptance: the corp's letterhead name (MERIDIAN FREIGHT), as the holo's doc says; the
	# full name cut Meridian's file number off at 1.0.
	var corp_word := CorpPaperPanel.letterhead_of(RunManager.corporation)
	if corp_word == "":
		corp_word = TextDb.t(RunManager.corporation, "display_name").to_upper()
	var title := "%s  //  %s" % [CityMapOverlay.tier_text(site.tier), SiteText.objective_word(site, c.grid.home_site_id).to_upper()]
	var card := SiteHoloCard.new(c.corporation_id, title, tr(SiteHoloCard.FILE_LINE) % [corp_word, "%03d" % SiteHoloCard.file_number(site.id)])
	card.set_meta(&"shows", [site.id, int(c.grid.status_of(site.id))])  # ANIM-R3 B6: what refresh_site_card compares
	var launchable_here := false
	for l in launchable:
		if l.id == site.id:
			launchable_here = true
	var kind := CityLayout.site_kind(c, site)
	var kind_word := CityMapOverlay.kind_word(kind) if kind != CityMapOverlay.KIND_TIER else tr("Site")
	var type_text := kind_word
	if launchable_here:
		type_text = "%s  //  %s" % [kind_word, tr(CampaignRules.run_kind_for(c, site))]
	card.add_row("TypeRow", tr(ROW_TYPE), type_text)
	if c.grid.status_of(site.id) == GridState.SiteStatus.TAKEN:
		card.add_row("StatusRow", tr(ROW_STATUS), CityMapOverlay.tr_word(String(STATUS_NAMES[GridState.SiteStatus.TAKEN])))
	var preview := clear_preview_of(site) if launchable_here else {}
	var rewards := reward_words(site, preview)
	if rewards != "":
		card.add_row("RewardsRow", tr(ROW_REWARDS), rewards)
	var why := why_not_runnable(site, launchable_here, living)
	if why == "" and launchable_here:
		var from_id := CampaignRules.jack_from_site(RunManager.corporation, c, site.id)
		if from_id != &"":
			card.add_row("LinkRow", tr(ROW_LINK), tr("from %s") % site_name(from_id).to_upper())
	if not launchable_here and c.grid.status_of(site.id) == GridState.SiteStatus.CORPORATE and card.holo != null and card.holo.stamp_slot != null:
		card.holo.stamp_slot.visible = false  # W3-GRID (C4): no DECRYPTED on a Site that is not reachable yet
	if launchable_here and site.id != c.grid.home_site_id:
		card.add_row("FlatlineRow", tr(ROW_FLATLINE), flatline_words(site))
		# RAID-FIX C4: a RAID tag when a flatline or the Site's own Heat would cross the next raid threshold.
		var raid_at := raid_tag_at(site)
		if raid_at > 0:
			var raid_value := card.add_row("RaidTagRow", tr("RAID"), tr(FLATLINE_RAID) % raid_at)
			raid_value.add_theme_color_override("font_color", Palette.HARM)
	if why != "":
		var note := card.add_line(why, Palette.TEXT_HI, UiTheme.BODY)
		note.name = "WhyNot"
		note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		note.custom_minimum_size.x = MIN_NOTE_WIDTH
	if launchable_here and not living.is_empty():
		var runner := selected_op()
		var why_runner := _pick_error(runner.id, site.id) if runner != null else ""
		if why_runner == DropLayer.SKIP:
			why_runner = ""
		if why_runner != "" and runner != null:
			var line := card.add_line(tr("RUNNER: %s R%d") % [runner.name, runner.rank] + "  //  " + why_runner, Palette.HARM, UiTheme.BODY)
			line.name = "Runner"
			line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		if site.id != c.grid.home_site_id:
			card.body.add_child(_gains_row(site))
	return card


## B4 (round 44 `hq_node_selected.png`): a node of the Cell's on its terminal card: the header
## "CORE  //  HOME SERVER" (the node's type) with the YOURS tag, then INTEGRITY (the bare Anton
## number and its pip bar), DEFENCES (the assets on it), LINKS (its powered links to the Cell's
## other nodes) and STATIONED; CORE's card ends with `> HQ ACTIONS`: HEAT SCRUB as a terminal
## action (review section c: Heat SCRUB also on the home node; the same purchase as the Heat
## terminal's, at the rules' price). A plain node keeps its status badge (CLAIMED and its
## upgrade level) in `facts`; CORE's header says it.
func _node_rows(card: TerminalWindow, site: SiteData, facts: HFlowContainer) -> void:
	var c := RunManager.campaign
	var cfg := RunManager.config()
	var lookup := RunManager.lookup()
	var s := c.grid.site(site.id)
	var home := site.id == c.grid.home_site_id
	var down := int(s["condition"]) == GridState.Condition.DOWN
	var node_col := Palette.CELL_ACID if not down else Palette.RESIST_GOLD
	var node_type := c.grid.node_type_of(site.id)
	var node_data := lookup.get_content(node_type) as NetworkNodeData
	card.tag_label.text = tr("YOURS") if not down else tr("DOWN")
	if home:
		var badge := facts.get_node_or_null("StatusBadge")
		if badge != null:
			facts.remove_child(badge)
			badge.free()
	if c.grid.upgrade_level_of(site.id) > 0:
		facts.add_child(Badge.new(TextDb.signed(c.grid.upgrade_level_of(site.id)), Palette.CELL_ACID, GLYPH_UPGRADE, tr("Node upgrade level %d.") % c.grid.upgrade_level_of(site.id)))
	# HQ-B: CORE's integrity is the home server's (the grid keeps it apart from its Site row).
	var integ := c.grid.home_integrity if home else int(s["integrity"])
	var most := c.grid.home_max_integrity if home else int(s["max_integrity"])
	var readout := IntegrityReadout.new(integ, most, node_col)
	readout.name = "Integrity"
	readout.tooltip_text = UiTip.fold(TextDb.t(node_data, "description") if node_data != null else "")
	_kv_row(card.body, "IntegrityRow", tr("INTEGRITY"), readout)
	var defences := PackedStringArray()
	for aid in c.grid.assets_on(site.id):
		defences.append(_display(aid).to_upper())
	_kv_row(card.body, "DefencesRow", tr("DEFENSES"), _kv_value("  +  ".join(defences) if not defences.is_empty() else tr("none")))
	var powered := 0
	var sd := CampaignRules.site_data(RunManager.corporation, site.id)
	for other in RunManager.corporation.city_grid.sites:
		if other == null or other.id == site.id or not c.grid.is_active_node(other.id):
			continue
		if (sd != null and sd.links.has(other.id)) or other.links.has(site.id):
			powered += 1
	_kv_row(card.body, "LinksRow", tr("LINKS"), _kv_value(tr("%d powered") % powered))
	var guard := c.grid.stationed_on(site.id)
	var guard_op := c.get_operative(guard) if guard != &"" else null
	var st := _kv_value(guard_op.name if guard_op != null else tr("none"))
	if guard_op != null:
		st.tooltip_text = UiTip.fold(tr("An operative is stationed here: their class's station bonus helps the node in raids."))
	_kv_row(card.body, "StationedRow", tr("STATIONED"), st)
	if not home:
		return
	var head := Label.new()
	head.name = "HqActionsCaption"
	head.set_meta(CardPager.WITH_NEXT, true)  # 12Q-HQ: on HEAT SCRUB's page
	head.text = tr("> HQ ACTIONS")
	head.add_theme_font_override("font", Palette.mono())
	head.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
	head.add_theme_color_override("font_color", PaletteSkins.chrome(Palette.NET_CYAN))
	card.body.add_child(head)
	var amount := HeatRules.scaled_delta(c, -cfg.heat_purchase_amount, cfg)
	var price := CampaignRules.heat_purchase_price(c, cfg)
	var scrub := MenuChip.new(tr("HEAT SCRUB  %s HEAT") % TextDb.signed(amount), tr("%d SCHEMATICS") % price)
	scrub.pre_translated = true
	scrub.name = "CoreHeatScrub"
	InputPrompt.inside(scrub, HeatGauge.OPEN_ACTION)
	scrub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scrub.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var scrub_why := CampaignRules.scrub_error(c, cfg)
	scrub.disabled = scrub_why != ""
	scrub.tooltip_text = UiTip.fold(tr("SCRUB HEAT: pay %d Schematics, Heat %s (the Heat terminal's purchase).") % [price, TextDb.signed(amount)])
	scrub.pressed.connect(buy_heat_reduction)
	card.body.add_child(scrub)
	if scrub_why != "":
		# W3-GRID (C3): a Scrub that cannot be bought says why, on the card and in the tip.
		scrub.tooltip_text = UiTip.fold("%s\n%s" % [tr(SCRUB_WHY) % tr(scrub_why), scrub.tooltip_text])
		var why_label := Label.new()
		why_label.name = "CoreHeatScrubWhy"
		why_label.text = tr(SCRUB_WHY) % tr(scrub_why)
		why_label.autowrap_mode = TextServer.AUTOWRAP_WORD
		why_label.add_theme_font_override("font", Palette.mono())
		why_label.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
		why_label.add_theme_color_override("font_color", Palette.HARM)
		card.body.add_child(why_label)


## B4: a terminal card's row: `caption` (mono caps) and `value` beside it.
func _kv_row(into: Control, row_name: String, caption: String, value: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = row_name
	row.add_theme_constant_override("separation", roundi(SiteHoloCard.ROW_GAP * Settings.text_scale))
	var cap := Label.new()
	cap.name = "Caption"
	cap.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	cap.text = caption
	cap.custom_minimum_size.x = SiteHoloCard.CAPTION_W * Settings.text_scale
	cap.add_theme_font_override("font", Palette.mono())
	cap.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
	cap.add_theme_color_override("font_color", Palette.TEXT_MID)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cap)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(value)
	into.add_child(row)
	return row


## B4: a terminal row's value words (mono, paper white).
func _kv_value(text: String) -> Label:
	var l := Label.new()
	l.name = "Value"
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.text = text
	l.add_theme_font_override("font", Palette.mono())
	l.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.BODY))
	l.add_theme_color_override("font_color", Palette.PAPER)
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	UiWrap.whole_words(l)
	return l


## B4: the holo's REWARDS words from the rules' clear preview `preview` (Schematics, the
## Exploit, a win; "" when it gives none of them).
func reward_words(site: SiteData, preview: Dictionary) -> String:
	var parts := PackedStringArray()
	if bool(preview.get("won", false)):
		parts.append(CityMapOverlay.tr_word("Clearing it wins the campaign."))
	var sch := int(preview.get("schematics", 0))
	if sch != 0:
		parts.append(tr("%s Schematics") % TextDb.signed(sch))
	var ex := int(preview.get("exploit", -1))
	if ex >= 0:
		parts.append(tr("the %s Exploit") % exploit_name(site.exploit_type))
	return ", ".join(parts)


## HQ-B (d): the IF CLEARED row: the caption and one badge per gain of the rules' preview.
func _gains_row(site: SiteData) -> HFlowContainer:
	var gains := HFlowContainer.new()
	gains.name = "IfCleared"
	gains.add_theme_constant_override("h_separation", 8)
	gains.add_theme_constant_override("v_separation", 4)
	var cap := Label.new()
	cap.name = "GainsCaption"
	cap.text = tr(GAIN_CAPTION)
	cap.add_theme_font_override("font", Palette.mono())
	cap.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
	cap.add_theme_color_override("font_color", PaletteSkins.chrome(Palette.NET_CYAN))
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gains.add_child(cap)
	for g: Badge in run_gains(site, clear_preview_of(site)):
		gains.add_child(g)
	return gains


## The Schematics a Profile unlock that opens node type `node` costs (0 when none is listed).
func _unlock_cost_of(node: NetworkNodeData) -> int:
	var u := CampaignRules.unlock_for(RunManager.lookup(), node)
	return u.schematic_cost if u != null else 0


## ART-5 5d: the "why not" note's narrowest width (px; it wraps inside the card).
const MIN_NOTE_WIDTH := 120.0
const WHY_CORE := "This is your HOME SERVER: you defend it in raids; you never run it." # TR
const WHY_BREACH := "The Central Server's breach needs %d Exploits; you hold %d. Clear the Exploit Sites (gold keys) first." # TR
const WHY_FROM := "Not reachable yet. Clear a Site linked to it first: %s (ringed on the map). Then it opens with an orange ring and JACK IN shows here." # TR
## V1i B8: why JACK IN at `site` cannot work now, in words that also name what fixes it: nobody alive (hire the free rookie),
## the runner is on post / wounded (hire a rookie, or wait), or the Site's own rule. Never "".
func jack_blocked_why(site: SiteData) -> String:
	var c := RunManager.campaign
	if CampaignRules.needs_crew(c):
		return tr(WHY_CREW)
	var cfg := RunManager.config()
	var lookup := RunManager.lookup()
	var first := ""
	for op in c.living_operatives():
		var cls := lookup.get_content(op.class_id) as ClassData
		var err := CampaignRules.launch_error(c, RunManager.corporation, cfg, op, cls, site)
		if err == "":
			return ""
		if first == "":
			first = err
	if CampaignRules.ready_operatives(c).is_empty():
		return first + " " + tr(WHY_BUSY_CREW)
	return first


const WHY_BUSY_CREW := "Hire a rookie in the MARKET to run now (free when no one can run)." # TR
const WHY_FAR :="Not reachable yet. Clear the Sites between it and your network first; it opens when a linked Site is yours." # TR
const WHY_CREW := "No operative is alive. Open the CREW tab and hire a rookie (free when nobody is left), then JACK IN." # TR


## ART-5 5d (Group 1 naive audit P2): why Site `site` shows no JACK IN, in plain words, with
## what to do first ("" when it can be run now).
func why_not_runnable(site: SiteData, launchable_here: bool, living: Array[OperativeState]) -> String:
	var c := RunManager.campaign
	var corp := RunManager.corporation
	if site.id == c.grid.home_site_id:
		return tr(WHY_CORE)
	if launchable_here:
		return "" if not living.is_empty() else tr(WHY_CREW)
	if CampaignRules.site_objective(c, site) == RC.SiteObjective.CENTRAL_SERVER and c.exploits.size() < RunManager.config().min_exploits_for_breach:
		return tr(WHY_BREACH) % [RunManager.config().min_exploits_for_breach, c.exploits.size()]
	var from := PackedStringArray()
	for id in GridAccess.site_access(c, corp, RunManager.config(), site)["prereqs"]:
		from.append(site_name(id))
	from.sort()
	return tr(WHY_FROM) % ", ".join(from) if not from.is_empty() else tr(WHY_FAR)


## W3-GRID (C4): the one-line lock reason a not-reachable Site carries on its node (hover and
## click): which Site(s) to clear first, or the breach's Exploits. "" for a reachable Site,
## your CORE and your own Sites.
func lock_line(site: SiteData) -> String:
	var c := RunManager.campaign
	if site.id == c.grid.home_site_id or c.grid.is_claimed(site.id) or c.grid.is_cleared(site.id):
		return ""
	var access := GridAccess.site_access(c, RunManager.corporation, RunManager.config(), site)
	if bool(access["reachable"]):
		return ""
	match String(access["why"]):
		GridAccess.WHY_BREACH:
			return tr(LOCK_BREACH) % [int(access["exploits_needed"]), int(access["exploits_held"])]
		GridAccess.WHY_FROM:
			var names := PackedStringArray()
			for id in access["prereqs"]:
				names.append(site_name(id))
			return tr(LOCK_FROM) % ", ".join(names)
	return tr(LOCK_FAR)


## V1i B5 (PB-V2-002: three testers read this row as the Heat the HQ would show after JACK IN): the row is a forecast of a flatline, not a
## jack-in cost; the gauge in the top bar is the Heat now.
const ROW_FLATLINE := "IF FLATLINED" # TR
const FLATLINE_WORDS := "HEAT %s -> %d" # TR
const FLATLINE_RAID := "RAID AT HEAT %d" # TR
## W3-POLISH F3: the no-break space that keeps "HEAT +11 -> 33" in one piece.
const NBSP := "\u00a0"
const SCRUB_WHY := "SCRUB UNAVAILABLE: %s" # TR


## W3-GRID (C3): what an operative's death on a run at `site` would do to Heat, worked out by
## HeatRules.forecast (the rule the death applies): "HEAT +11 -> 36", with the raid threshold it crosses.
func flatline_words(site: SiteData) -> String:
	var c := RunManager.campaign
	var f := HeatRules.forecast(c, HeatRules.death_heat(c, RunManager.config(), site.tier), RunManager.config())
	# W3-POLISH F3: "HEAT +N -> T" stays whole on one line; the raid line stands on its own line.
	var text := (tr(FLATLINE_WORDS) % [TextDb.signed(int(f["delta"])), int(f["after"])]).replace(" ", NBSP)
	if bool(f["raid"]):
		text += "\n" + tr(FLATLINE_RAID) % int((f["crosses"] as Array).back())
	return text


## RAID-FIX C4: the raid threshold's Heat that a flatline on `site` or its own Heat change would cross (0: none), by
## HeatRules' own forecast.
func raid_tag_at(site: SiteData) -> int:
	var c := RunManager.campaign
	var cfg := RunManager.config()
	var flat := HeatRules.raid_crossed_by(c, HeatRules.death_heat(c, cfg, site.tier), cfg)
	var run := HeatRules.raid_crossed_by(c, site.heat_change, cfg) if site.heat_change > 0 else 0
	return maxi(flat, run)


const LOCK_BREACH :="LOCKED: the breach needs %d Exploits (you hold %d)." # TR
const LOCK_FROM := "LOCKED: clear %s first (ringed on the map)." # TR
const LOCK_FAR := "LOCKED: clear the Sites between it and your network first." # TR


## W3-GRID (C4): the Sites to clear before Site `id` opens (ringed on the map); empty when it
## is open, yours, or has no single Site to name.
func prereqs_of(id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	var site := CampaignRules.site_data(RunManager.corporation, id)
	if site == null or RunManager.campaign == null or lock_line(site) == "":
		return out
	out.assign(GridAccess.site_access(RunManager.campaign, RunManager.corporation, RunManager.config(), site)["prereqs"])
	return out


## HQ-B (c) (direction_B_defence.jpg): the raid setup is the HQ's DEFENCE hand, in place: the
## same page, the same camera, the same card row and sticker slot. The routes go solid (the
## resolver's projection: preview equals result), the Cell's sockets carry their forecast,
## the work order prints the whole forecast with its stamp, the hand holds the Armory's
## defence cards (press: deploy to the target; drag onto any of your nodes), the card column
## holds THREAT INTEL and YOUR NETWORK (each node's forecast; pick the target), and the
## sticker slot holds START DEFENSE with the Speed / Skip strip under it. B or the CREW tab
## goes back to the crew; the raid waits until the defence starts.
func show_raid() -> void:
	var c := RunManager.campaign
	if tide_raid_pending():
		show_tide_raid()
		return
	if c == null or RunManager.pending_raid().is_empty():
		hand_tab = HandTab.CREW
		show_hq()
		return
	hand_tab = HandTab.DEFENCE
	var claimed := c.grid.claimed_ids()
	if not claimed.has(selected_site):
		selected_site = claimed[claimed.size() - 1] if not claimed.is_empty() else &""
	_build_hq_page("raid")


## HQ-B (c): the DEFENCE hand in the raid setup: the Armory's defence cards (3A's AssetCard,
## what each does in a line and a pictogram). A press deploys it to the target (the node
## picked on the map or in YOUR NETWORK); a drag puts it on any of your nodes (the grease
## pencil's IF PLACED forecast while carried). Named "AssetCards" (the row) for the tests.
func _fill_defence_hand(cards: HBoxContainer) -> void:
	var c := RunManager.campaign
	var lookup := RunManager.lookup()
	cards.name = "AssetCards"
	var seen := {}
	for i in c.armory.size():
		var aid: StringName = c.armory[i]
		if seen.has(aid):
			continue
		seen[aid] = true
		var data := lookup.get_content(aid) as DefenseAssetData
		var card := AssetCard.new(aid, TextDb.t(data, "display_name") if data != null else String(aid), data.integrity if data != null else 0, c.armory.count(aid))
		card.set_effect(data)
		card.name = "Asset_%s" % aid
		card.tooltip_text = UiTip.fold(tr("%s\n%s\nPress to deploy it to %s (the target: pick another node on the map or in YOUR NETWORK).") % [TextDb.t(data, "description") if data != null else "", card.numbers_tip(), site_name(selected_site)]
			+ " " + UiTip.for_input(tr("Or drag it onto any of your nodes."), tr("Or pick it up and move it onto any of your nodes.")))
		card.disabled = selected_site == &"" or not c.grid.is_active_node(selected_site)
		# RAID-FIX B3: before placing, the card says what placing it changes (also in the IF PLACED terminal).
		var effect := asset_effect_words(i, selected_site)
		if effect != "":
			card.tooltip_text = UiTip.fold(tr("IF PLACED on %s: %s") % [site_name(selected_site), effect]) + "\n" + card.tooltip_text
			card.set_meta(&"effect_words", effect)
		var index := i
		card.pressed.connect(func() -> void: deploy_asset(index, selected_site))
		card.mouse_entered.connect(point_card.bind(index))
		card.focus_entered.connect(point_card.bind(index))
		card.mouse_exited.connect(func() -> void: if not card.has_focus(): hide_if_placed())
		card.focus_exited.connect(func() -> void: if not card.is_hovered(): hide_if_placed())
		drops.add_source(card, {"kind": "asset", "index": index, "asset": aid, "prefer": selected_site})
		cards.add_child(card)
	if c.armory.is_empty():
		var empty := _para(tr("Armory empty: runs bank assets from their drops."))
		empty.name = "ArmoryEmpty"
		empty.custom_minimum_size.x = HqLayout.CARD.x * 2.0
		cards.add_child(empty)
	# RAID-FIX B3: what placing the card pointed at (hovered or focused) changes, in words, beside the
	# cards (the right column's IF PLACED terminal can be crowded out at Heat 75).
	var plate := PanelContainer.new()
	plate.name = "HandEffect"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plate.custom_minimum_size.x = HAND_EFFECT_W * Settings.text_scale
	var box := UiTheme.box(HudSkin.TERMINAL_BG, PaletteSkins.chrome(Palette.NET_CYAN), 1, 8, 6)
	plate.add_theme_stylebox_override("panel", box)
	var lines := VBoxContainer.new()
	lines.name = "HandEffectLines"
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 2)
	plate.add_child(lines)
	var labels: Array[Label] = []
	for n in ["HandEffectWords", "HandEffectNode", "HandEffectHome"]:
		var words := Label.new()
		words.name = n
		words.add_theme_font_override("font", Palette.mono())
		words.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
		words.add_theme_color_override("font_color", PaletteSkins.chrome(Palette.TERMINAL_TEXT))
		words.autowrap_mode = TextServer.AUTOWRAP_WORD
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.add_child(words)
		labels.append(words)
	plate.visible = false
	cards.add_child(plate)
	_hand_effect = plate
	_hand_effect_words = labels[0]
	_hand_effect_node = labels[1]
	_hand_effect_home = labels[2]


## RAID-FIX B3: the hand's effect plate beside the cards, and its width (px at text 1.0).
const HAND_EFFECT_W := 300.0
var _hand_effect: Control = null
var _hand_effect_words: Label = null
var _hand_effect_node: Label = null
var _hand_effect_home: Label = null
## RAID-VIS F4: the last `if_placed_lines` call's parts: {effect, node, home, node_sev, home_sev} (sev: 1 better, 0 same, -1 worse).
var if_placed_parts: Dictionary = {}


## HQ-B (c): the raid setup's card column: THREAT INTEL (the decrypted holo: each entry route,
## its units and what they go for) over YOUR NETWORK (each node's forecast chip; its target
## button makes it the defences' target, the target's row withdraws or moves its assets).
func _defence_cards(stack: VBoxContainer, raid: RaidData, pending: Dictionary, projection: RaidResolver.RaidResult) -> void:
	stack.alignment = BoxContainer.ALIGNMENT_BEGIN  # B3: THREAT INTEL whole at the column's top
	stack.add_theme_constant_override("separation", RAID_STACK_GAP)
	# BIG-TEXT: THREAT INTEL is built to fit the column (`_fit_intel`), never cut mid-line. BIG-TEXT
	# b (art director): whole down to `HqLayout.FIT_FLOOR`, then paged like the work order (page 1
	# the threats A / B..., page 2 their routes and the scanned strip; MORE / BACK), each page
	# never smaller than the text at 1.0; a page short even then lists fewer routes.
	var intel_fit := FitBuildBox.new()
	intel_fit.name = "ThreatIntelFit"
	intel_fit.builder = func(_m: float, d: int) -> Control: return _threat_intel(raid, pending, projection, d)
	_intel_others = -1.0
	intel_fit.details = intel_levels(raid_route_groups(projection).size())
	intel_fit.floor_mul = HqLayout.FIT_FLOOR
	var more := MenuChip.new(ORDER_MORE, "", DecryptedHoloPanel.ink(RaidSkin.of(RunManager.campaign.corporation_id).holo))
	more.name = "IntelMore"
	more.plate = &""  # a terminal chip in the holo's ink, out of the holo's foot
	more.label_step = UiTheme.BODY
	more.refit()
	more.visible = false
	more.tooltip_text = UiTip.fold(tr("The other page of THREAT INTEL: the threats, or their routes and the scanned strip."))
	more.pressed.connect(toggle_intel_page)
	intel_fit.add_child(more)
	intel_fit.tab = more
	intel_fit.tab_tuck = HqLayout.PAGE_TAB_TUCK * Settings.text_scale
	intel_fit.tab_x = RaidHolo.PAD * Settings.text_scale
	intel_fit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intel_fit.fit(HqLayout.CARD_COLUMN * HqLayout.words_scale(Settings.text_scale), INF)
	stack.add_child(intel_fit)
	# B3 (review Q9, round 44): YOUR NETWORK under THREAT INTEL, never over the map or the pencil;
	# the column scrolls its rows ("more below").
	stack.add_child(_your_network(projection))
	# RAID-VIS F4 (A-082): no floating IF PLACED terminal; its lines fold into the hand-effect plate.


## The Armory index the hand-effect plate shows.
var if_placed_index: int = -1


## B3: a defence card at Armory `index` is pointed at or focused: the hand-effect plate shows what it
## would change on the target.
func point_card(index: int) -> void:
	show_if_placed(index)
	if _hand_effect != null and is_instance_valid(_hand_effect):
		_hand_effect.visible = _hand_effect_words.text != ""


## B3: hides the hand-effect plate (the card left the pointer and the focus).
func hide_if_placed() -> void:
	if _hand_effect != null and is_instance_valid(_hand_effect):
		_hand_effect.visible = false


## RAID-VIS F4 (A-082): fills the hand-effect plate with what placing the Armory's defence at `index` on the
## target would change: the effect sentence, the node change, the home change (at most 4 lines), the last two in
## severity ink (lime better, red worse, plain the same). Nothing to place: the plate stays empty.
func show_if_placed(index: int) -> void:
	var c := RunManager.campaign
	if_placed_index = index if c != null and index >= 0 and index < c.armory.size() else -1
	if_placed_parts = {}
	if if_placed_index >= 0 and selected_site != &"" and c.grid.is_active_node(selected_site):
		if_placed_lines({"kind": "asset", "index": if_placed_index, "asset": c.armory[if_placed_index]}, selected_site)
	if _hand_effect_words == null or not is_instance_valid(_hand_effect_words):
		return
	var parts := if_placed_parts
	var rows: Array = [[_hand_effect_words, "effect", 0], [_hand_effect_node, "node", int(parts.get("node_sev", 0))], [_hand_effect_home, "home", int(parts.get("home_sev", 0))]]
	for r in rows:
		var l := r[0] as Label
		l.text = String(parts.get(r[1], ""))
		l.visible = l.text != ""
		l.add_theme_color_override("font_color", PaletteSkins.chrome(if_placed_ink(int(r[2]))))


## RAID-VIS F4: the severity ink of a change: 1 better (lime), -1 worse (red), 0 the plate's plain ink.
static func if_placed_ink(sev: int) -> Color:
	if sev > 0:
		return Palette.CELL_ACID
	if sev < 0:
		return Palette.HARM
	return Palette.TERMINAL_TEXT


## Parity RAID-06 (round 40): YOUR NETWORK (each node's forecast chip; its target button makes
## it the defences' target, the target's row withdraws or moves its assets).
func _your_network(projection: RaidResolver.RaidResult) -> RaidTerminal:
	var c := RunManager.campaign
	var claimed := c.grid.claimed_ids()
	var orders_win := RaidTerminal.new(tr("YOUR NETWORK"), Palette.NET_CYAN)
	orders_win.name = "NodeOrders"
	# B3 b (round 44 `raid_setup.png`: "9 NODES" in the header): the node count is the header's tag.
	orders_win.tag_label.text = tr(NETWORK_COUNT_ONE) if claimed.size() == 1 else tr(NETWORK_COUNT) % claimed.size()
	var orders := VBoxContainer.new()
	orders.name = "Orders"
	orders.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	orders.add_theme_constant_override("separation", 4)
	orders_win.body.add_child(orders)
	_network_rows.clear()
	_network_core_name = null
	_network_win = orders_win
	_network_mode = NetworkMode.FULL
	_network_peek = false
	for site_id in claimed:
		var row := _node_order_row(site_id, projection, claimed)
		if site_id != c.grid.home_site_id:
			_network_rows.append(row)
		else:
			_network_core_name = row.find_child("Target_%s" % site_id, true, false) as Control
		orders.add_child(row)
	# BIG-TEXT b (art director): from 1.6, short of room, the terminal is one row: CORE and its
	# forecast at the left, the node count at the right; the whole block returns on hover or focus.
	var one := HBoxContainer.new()
	one.name = "NetworkRow"
	one.visible = false
	one.add_theme_constant_override("separation", UiTheme.SP_S)
	var home := c.grid.home_site_id
	var core := Button.new()
	core.name = "NetworkRowCore"
	core.flat = true
	core.alignment = HORIZONTAL_ALIGNMENT_LEFT
	core.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	core.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	core.text = tr(NETWORK_ROW) % [site_name(home).to_upper(), _network_forecast_words(home, projection)]
	core.add_theme_font_override("font", Palette.mono_arrows())
	core.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.BODY))
	for key in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color"]:
		core.add_theme_color_override(key, PaletteSkins.chrome(Palette.TERMINAL_TEXT))
	core.tooltip_text = UiTip.fold(tr("YOUR NETWORK, folded to your HOME SERVER: point at it or focus it for every node."))
	core.pressed.connect(func() -> void: select_target(home))
	one.add_child(core)
	var count := Label.new()
	count.name = "NetworkRowCount"
	count.text = orders_win.tag_label.text
	count.add_theme_font_override("font", Palette.mono())
	count.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
	count.add_theme_color_override("font_color", Palette.CELL_ACID)
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	one.add_child(count)
	orders_win.body.add_child(one)
	orders_win.body.move_child(one, 0)
	orders_win.mouse_entered.connect(_network_hover)
	orders_win.mouse_exited.connect(_network_hover)
	if not get_viewport().gui_focus_changed.is_connected(_network_focus):
		get_viewport().gui_focus_changed.connect(_network_focus)
	return orders_win


## BIG-TEXT b: the one-row YOUR NETWORK's words ("> CORE  HP 50 → 40 HOLDS").
const NETWORK_ROW := "> %s  %s" # TR


## BIG-TEXT b: node `site_id`'s forecast as its chip says it ("HP 50 → 40 HOLDS").
func _network_forecast_words(site_id: StringName, projection: RaidResolver.RaidResult) -> String:
	var n: Dictionary = projection.nodes.get(String(site_id), {})
	if n.is_empty():
		return ""
	var outcome := shown_outcome(String(n.get("outcome", "")), site_id == RunManager.campaign.grid.home_site_id, int(n.get("after", 1)))
	return tr("HP %s → %s %s") % [n.get("before", "?"), n.get("after", "?"), outcome_word(outcome)]


## B3 b: the header's node count (round 44 "9 NODES").
const NETWORK_COUNT := "%d NODES" # TR
const NETWORK_COUNT_ONE := "1 NODE" # TR
## B3 b (art director): YOUR NETWORK collapsed to its header and the CORE row (the other nodes
## are picked on the map): the rows it hides, CORE's name button (the pad's stop), the window and
## how it shows now. BIG-TEXT b: FULL every row; CORE its header and the CORE row; ROW one row
## (from `HqLayout.NETWORK_ROW_SCALE`); `_network_peek` while the pointer or the focus is on it.
enum NetworkMode { FULL, CORE, ROW }
var _network_rows: Array[Control] = []
var _network_core_name: Control = null
var _network_win: Control = null
var _network_mode: NetworkMode = NetworkMode.FULL
var _network_peek: bool = false


## B3 b (art director: at big text YOUR NETWORK stays visible, never below the fold): the
## setup's card column holds `room` px; when THREAT INTEL and the whole of YOUR NETWORK need more
## (IF PLACED stands over the map beside the column, RAID-FIX D6: it takes no room here), YOUR NETWORK keeps its header
## and the CORE row. Returns whether it is collapsed.
func _fit_network(stack_holder: Control, room: float, col_w: float = 0.0) -> bool:
	if _network_win == null or not is_instance_valid(_network_win):
		return false
	_set_network_mode(NetworkMode.FULL)
	var need := stack_holder.get_combined_minimum_size().y
	var mode := NetworkMode.FULL
	if need > room + 0.5:
		var small := _network_smallest()
		if small == NetworkMode.ROW and not _network_peek:
			mode = NetworkMode.ROW
		elif small == NetworkMode.CORE and not _network_rows.is_empty():
			mode = NetworkMode.CORE
	_set_network_mode(mode)
	if mode == NetworkMode.ROW:
		var side := float(stack_holder.get_theme_constant("margin_left")) + float(stack_holder.get_theme_constant("margin_right")) if stack_holder is MarginContainer else 0.0
		_fit_network_row(col_w - side)
	var compact := mode != NetworkMode.FULL
	# Where even THREAT INTEL alone is taller than the column (text 2.0), the collapsed YOUR
	# NETWORK leads the column, so it is never below the fold (THREAT INTEL scrolls under it).
	var win := _network_win
	var stack := win.get_parent()
	if stack != null:
		var intel := stack.get_node_or_null("ThreatIntelFit") as Control
		var lead := not _network_peek and need > room + 0.5 and intel != null and intel.get_combined_minimum_size().y + float((stack as VBoxContainer).get_theme_constant("separation")) \
			+ (win as Control).get_combined_minimum_size().y > room + 0.5
		var want := 0 if lead else (intel.get_index() + 1 if intel != null else win.get_index())
		if win.get_index() != want and (lead or win.get_index() < (intel.get_index() if intel != null else 0)):
			stack.move_child(win, want if lead else intel.get_index())
	return compact


## The smallest YOUR NETWORK at the player's text scale: one row from 1.6, else its header and CORE.
func _network_smallest() -> NetworkMode:
	return NetworkMode.ROW if Settings.text_scale >= HqLayout.NETWORK_ROW_SCALE - 0.001 else NetworkMode.CORE


## Shows YOUR NETWORK whole (FULL), as its header and CORE row (CORE) or as one row (ROW).
func _set_network_mode(mode: NetworkMode) -> void:
	if mode == _network_mode or _network_win == null or not is_instance_valid(_network_win):
		return
	_network_mode = mode
	for r in _network_rows:
		r.visible = mode == NetworkMode.FULL
	var orders := _network_win.find_child("Orders", true, false) as Control
	var one := _network_win.find_child("NetworkRow", true, false) as Control
	if orders != null:
		orders.visible = mode != NetworkMode.ROW
	if one != null:
		one.visible = mode == NetworkMode.ROW
	if _network_win is RaidTerminal:
		(_network_win as RaidTerminal).set_header_shown(mode != NetworkMode.ROW)


## BIG-TEXT b: the one row's words at the largest size that fits `width` (px, the terminal's), never
## smaller than at 1.0 (past that, the row ends in an ellipsis).
func _fit_network_row(width: float) -> void:
	var core := _network_win.find_child("NetworkRowCore", true, false) as Button
	var count := _network_win.find_child("NetworkRowCount", true, false) as Control
	if core == null or count == null or width <= 0.0:
		return
	var one := core.get_parent() as HBoxContainer
	var box := core.get_theme_stylebox(&"normal")
	var room := width - float(CrtTerminalPanel.PAD.x) * 2.0 - count.get_combined_minimum_size().x - float(one.get_theme_constant("separation")) \
		- (box.get_minimum_size().x if box != null else 0.0)
	var f := Palette.mono_arrows()
	var px := UiTheme.font_px(UiTheme.BODY)
	var lo := UiTheme.font_px_at(UiTheme.BODY, 1.0)
	while px > lo and f.get_string_size(core.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	core.add_theme_font_size_override("font_size", px)


## BIG-TEXT b: the pointer came onto or left YOUR NETWORK (its whole block shows while it is there).
func _network_hover() -> void:
	if _network_win == null or not is_instance_valid(_network_win):
		return
	var over := Rect2(Vector2.ZERO, _network_win.size).has_point(_network_win.get_local_mouse_position())
	_set_network_peek(over or _network_has_focus())


## BIG-TEXT b: the focus moved: YOUR NETWORK shows whole while the focus is in it; focus on its one
## row opens the block on CORE's name (the pad goes on through the rows).
func _network_focus(f: Control) -> void:
	if _network_win == null or not is_instance_valid(_network_win) or not _network_win.is_inside_tree():
		return
	var inside := f != null and _network_win.is_ancestor_of(f)
	var over := Rect2(Vector2.ZERO, _network_win.size).has_point(_network_win.get_local_mouse_position())
	_set_network_peek(inside or (over and _network_peek))
	if inside and f.name == "NetworkRowCore" and _network_core_name != null and is_instance_valid(_network_core_name):
		_network_core_name.grab_focus.call_deferred()


func _network_has_focus() -> bool:
	var f := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	return f != null and _network_win.is_ancestor_of(f)


func _set_network_peek(on: bool) -> void:
	if on == _network_peek:
		return
	_network_peek = on
	if on and _network_mode != NetworkMode.ROW:
		return  # nothing folded to open
	_place_hq()
	if on:
		var column := _network_win.get_parent()
		while column != null and not (column is ScrollContainer):
			column = column.get_parent()
		if column != null:
			(column as ScrollContainer).ensure_control_visible.call_deferred(_network_win)


## BIG-TEXT: THREAT INTEL gets the setup column's height less what YOUR NETWORK needs collapsed
## (its header and the CORE row), and is built smaller (down to `HqLayout.FIT_FLOOR`, then with
## fewer routes) until every line of it fits: never cut mid-line, never under the fold.
func _fit_intel(holder: Control, col_w: float, room: float) -> void:
	var fit := holder.find_child("ThreatIntelFit", true, false) as FitBuildBox
	if fit == null:
		return
	# Measure with YOUR NETWORK at its smallest; `_fit_network` decides after. BIG-TEXT b: not while
	# the focus is in it (folding it would drop the focus): the last measure holds.
	if not (_network_win != null and is_instance_valid(_network_win) and _network_win.is_inside_tree() and _network_has_focus()) or _intel_others < 0.0:
		_set_network_mode(_network_smallest())
		_intel_others = holder.get_combined_minimum_size().y - fit.get_combined_minimum_size().y
	var others := _intel_others
	var side := float(holder.get_theme_constant("margin_left")) + float(holder.get_theme_constant("margin_right")) if holder is MarginContainer else 0.0
	# BIG-TEXT b: a page wears its MORE / BACK tab under the holo (that much less room for it).
	fit.fit(col_w - side, room - others, room - others - _tab_room(fit))
	_word_tab(fit)
	fit.show_tab(fit.level != 0)


## BIG-TEXT b: the room a fit box's page tab takes under its panel (px).
func _tab_room(fit: FitBuildBox) -> float:
	if fit.tab == null or not is_instance_valid(fit.tab):
		return 0.0
	return maxf(fit.tab.get_combined_minimum_size().y - fit.tab_tuck, 0.0)


## BIG-TEXT b: a paged panel's tab says MORE, and BACK on its last page.
func _word_tab(fit: FitBuildBox) -> void:
	var more := fit.tab as MenuChip
	if more == null:
		return
	var n := FitBuildBox.pages_of(fit.level)
	var word := ORDER_BACK if n > 0 and fit.page >= n - 1 else ORDER_MORE
	if more.text != word:
		more.text = word
		more.refit()


## BIG-TEXT b: turns a paged panel to its next page (after the last, back to its first) and lays
## the page out again; the tab keeps the focus.
func _turn_page(fit: FitBuildBox) -> void:
	if fit == null:
		return
	var n := maxi(FitBuildBox.pages_of(fit.level), 1)
	fit.page = (fit.page + 1) % n
	_place_hq()
	if fit.tab != null:
		fit.tab.grab_focus.call_deferred()


## BIG-TEXT b: what the column's other panels took at the last THREAT INTEL measure (px; < 0 before one).
var _intel_others: float = -1.0


## BIG-TEXT b: turns a paged THREAT INTEL to its other page (MORE / BACK).
func toggle_intel_page() -> void:
	_turn_page(_panel.find_child("ThreatIntelFit", true, false) as FitBuildBox if _panel != null else null)


## BIG-TEXT: the folded work order's tab words and the rows on its first page (TARGET, UNITS) when
## it folds in two.
const ORDER_MORE := "MORE" # TR
const ORDER_BACK := "BACK" # TR
const ORDER_PAGE_ROWS := 2


## BIG-TEXT: turns the folded work order to its next page (MORE; BACK on the last).
func toggle_order_page() -> void:
	_turn_page(_panel.find_child("WorkOrderFit", true, false) as FitBuildBox if _panel != null else null)


## BIG-TEXT: builds the work order to fit `avail` px of height (what the page leaves it) at
## `width`: the paper, then the MORE / BACK tab when it is folded.
func _fit_order(order: Control, o: Rect2, avail: float) -> void:
	var fit := order.find_child("WorkOrderFit", true, false) as FitBuildBox
	var more := fit.tab as MenuChip if fit != null else null
	if fit == null or more == null:
		return
	var clip_room := order.find_child("ClipRoom", true, false) as Control
	var clip_h := clip_room.custom_minimum_size.y if clip_room != null else 0.0
	# BIG-TEXT b: the index tab sticks out under the sheet's foot at its left, inside the sticker
	# safe margin (B5c) from the screen's edge; a folded page leaves it its room.
	var paper_x := (order.get_parent() as Control).get_global_rect().position.x + o.position.x
	fit.tab_x = maxf(RaidPaper.PAD * Settings.text_scale, Fx.sticker_margin() - paper_x)
	fit.tab_left_min = Fx.sticker_margin()  # its turned corner too
	fit.fit(o.size.x, avail - clip_h, avail - clip_h - _tab_room(fit))
	_word_tab(fit)
	var shown := fit.level != 0
	if more.visible != shown:
		fit.show_tab(shown)
		var cursor := _panel.get_node_or_null("MapCursor") as Control
		if shown and cursor != null:
			more.focus_neighbor_bottom = more.get_path_to(cursor)
			cursor.focus_neighbor_top = cursor.get_path_to(more)


## B3 b: whether YOUR NETWORK is collapsed now (tests).
func network_collapsed() -> bool:
	return _network_mode != NetworkMode.FULL


## BIG-TEXT b: whether YOUR NETWORK is one row now (tests).
func network_one_row() -> bool:
	return _network_mode == NetworkMode.ROW


## HQ-B (c): the sticker slot in the raid setup: START DEFENSE (3A's pink RaidSticker) with
## the Speed / Skip strip under it (greyed until the playout).
func _defence_verb(slot: VBoxContainer) -> void:
	var run_btn := RaidSticker.new(tr(START_DEFENSE), START_STICKER_STEP, RaidSticker.PINK)
	run_btn.name = "RunRaid"
	run_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	run_btn.pressed.connect(request_start_defense)
	run_btn.tooltip_text = UiTip.fold(tr("Start the defense: the raid plays out on the map; the result matches the forecast."))
	# B5c (art director): the sticker keeps the screen's sticker safe margin from the right edge (Fx.sticker_margin);
	# the Speed / Skip strip under it lines up with it.
	var safe := MarginContainer.new()
	safe.name = "RunRaidSafe"
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe.size_flags_horizontal = Control.SIZE_SHRINK_END
	safe.add_theme_constant_override(&"margin_right", roundi(Fx.sticker_margin()))
	var verbs := VBoxContainer.new()
	verbs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	verbs.add_theme_constant_override("separation", 12)  # A-076 A2: the warning has room under the Crew line
	safe.add_child(verbs)
	slot.add_child(safe)
	var crew_alive := RunManager.campaign.living_operatives().size()
	var crew_stationed := CampaignRules.stationed_count(RunManager.campaign)
	var crew_line := Label.new()
	crew_line.name = "CrewCount"
	crew_line.text = tr(CREW_COUNT) % [crew_alive, crew_stationed]
	crew_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	crew_line.add_theme_font_override("font", Palette.display())
	crew_line.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
	crew_line.add_theme_color_override("font_color", Palette.TEXT_MID)
	crew_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	verbs.add_child(crew_line)
	var post := _station_crew_button()
	if post != null:
		verbs.add_child(post)
		# RAID-FIX B3: what stationing changes, in words, before pressing it (also on the line's focus).
		if post.has_meta(&"effect_words"):
			var eff := Label.new()
			eff.name = "StationEffect"
			eff.text = tr(STATION_EFFECT) % String(post.get_meta(&"effect_words"))
			eff.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			eff.add_theme_font_override("font", Palette.mono())
			eff.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
			eff.add_theme_color_override("font_color", PaletteSkins.chrome(Palette.TERMINAL_TEXT))
			eff.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UiWrap.whole_words(eff)
			verbs.add_child(eff)
	if CampaignRules.raid_crew_warning(RunManager.campaign):
		# C9, ruling 4: nobody stationed: the warning stands over the sticker (the press then asks first).
		var warn := Label.new()
		warn.name = "NoCrewWarning"
		warn.text = tr(NO_CREW_WARNING) % [crew_alive, crew_stationed]
		warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		warn.add_theme_font_override("font", Palette.display())
		warn.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
		warn.add_theme_color_override("font_color", Palette.HARM_INK)
		warn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		warn.set_meta(Fx.META_SAVED_AVOID, true)  # A-076 A2: the red warning wins: the SAVED toast keeps off it
		UiWrap.whole_words(warn)
		# RAID-FIX B5 (A-079): a CRT backing plate (TERMINAL_BG) so the red line reads over the city, and a
		# gap under the focused STATION line's bracket (it stands outside the line).
		var plate := PanelContainer.new()
		plate.name = "NoCrewPlate"
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.size_flags_horizontal = Control.SIZE_FILL
		var pbox := StyleBoxFlat.new()
		pbox.bg_color = PaletteSkins.chrome(Palette.TERMINAL_BG)
		pbox.set_content_margin_all(WARN_PLATE_PAD * Settings.text_scale)
		plate.add_theme_stylebox_override("panel", pbox)
		plate.add_child(warn)
		var gap := MarginContainer.new()
		gap.name = "NoCrewGap"
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gap.size_flags_horizontal = Control.SIZE_FILL
		gap.add_theme_constant_override(&"margin_top", roundi(WARN_PLATE_GAP * Settings.text_scale))
		gap.add_child(plate)
		verbs.add_child(gap)
	verbs.add_child(run_btn)
	var strip := RaidSpeedStrip.new(RunManager.config().raid_step_cap)
	strip.name = "SpeedStrip"
	strip.size_flags_horizontal = Control.SIZE_SHRINK_END
	verbs.add_child(strip)


## PB-SOL-1 B-07 / C-10: the raid setup's own stationing: the runner (the CREW tab's pick) takes
## the target node, or comes back from it. Null when nobody can (no living crew, no free post).
func _station_crew_button() -> Button:
	var c := RunManager.campaign
	var who := selected_op()
	if who == null or selected_site == &"" or not c.grid.is_active_node(selected_site) or selected_site == c.grid.home_site_id:
		return null
	var oid := who.id
	var sid := selected_site
	var b: Button
	if CampaignRules.stationed_site(c, oid) == sid:
		b = _crt_line(tr(RECALL_LINE) % who.name.to_upper(), func() -> void: recall(oid))
		b.name = "RecallCrew"
		b.tooltip_text = UiTip.fold(tr("Bring %s back from %s.") % [who.name, site_name(sid)])
		var no_recall := CampaignRules.recall_error(c, oid)
		if no_recall != "":
			b.disabled = true  # v2 port S7
			b.tooltip_text = UiTip.fold(no_recall)
		return b
	var node_data := RunManager.lookup().get_content(c.grid.node_type_of(sid)) as NetworkNodeData
	if node_data == null or node_data.station_slots <= 0 or (c.grid.stationed_on(sid) != &"" and c.grid.stationed_on(sid) != oid):
		return null
	b = _crt_line(tr(STATION_LINE) % who.name.to_upper(), func() -> void: station(oid, sid))
	b.name = "StationCrew"
	b.tooltip_text = UiTip.fold(tr("Station %s on %s: the class's station bonus helps it hold in raids. Pick another node on the map to post them elsewhere.") % [who.name, site_name(sid)])
	var fx_words := String(station_effect(oid, sid)["words"])
	if fx_words != "":
		b.tooltip_text = UiTip.fold(tr(STATION_EFFECT) % fx_words + "\n" + tr("Station %s on %s: the class's station bonus helps it hold in raids. Pick another node on the map to post them elsewhere.") % [who.name, site_name(sid)])
		b.set_meta(&"effect_words", fx_words)
	return b


## A-076 A3: the raid setup's crew lines as a CRT menu line (YOUR NETWORK's column style: flat, mono,
## terminal text; the theme's focus brackets), the words already upper-cased and translated.
const STATION_LINE := "> STATION %s HERE" # TR
const RECALL_LINE := "> RECALL %s" # TR


func _crt_line(text: String, on_pressed: Callable) -> Button:
	var b := _button(text, on_pressed)
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.add_theme_font_override("font", Palette.mono_arrows())
	b.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.BODY))
	for key in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color"]:
		b.add_theme_color_override(key, PaletteSkins.chrome(Palette.TERMINAL_TEXT))
	return b


## ART-3 6w: the raid's pages on the unified 3D city at the RAID band.
const RAID_CITY_PAGES: Array[String] = ["raid", "raid_playout", "raid_summary", "raid_tide"]


## Makes claimed node `site_id` the raid setup's target (map click, or its target button
## in the node orders for the pad and keyboard; H20).
func select_target(site_id: StringName) -> void:
	# ANIM-4: the target already picked stays as it is (no rebuild), so a press on its node
	# can go on into a drag of its assets.
	if panel_name == "raid" and site_id == selected_site and _panel != null:
		var same := _panel.find_child("Target_%s" % site_id, true, false) as Control
		if same != null:
			same.grab_focus.call_deferred()
		return
	var from_cursor := _hq_focus == "MapCursor"  # HQ-B: a pad step on the map keeps the map's focus
	selected_site = site_id
	if panel_name == "raid":
		wireframe.hold_camera()  # ANIM-5: the map holds still while the page rebuilds
	show_raid()
	var b := _panel.find_child("Target_%s" % site_id, true, false) as Control if _panel != null else null
	if b != null and not from_cursor:
		b.grab_focus.call_deferred()


# --- ART-6 3A raid presentation: setup panels (ART_BIBLE v2 §4.8 "Panels by fiction") -----------
## The raid's words for its targets' routing rules (THREAT INTEL and the work order's TARGET).
const RAID_TARGETS := {RC.ThreatRouting.SHORTEST_TO_HOME: "HOME SERVER", RC.ThreatRouting.HIGHEST_VALUE: "highest-value node", # TR
	RC.ThreatRouting.WEAKEST_NODE: "weakest node"} # TR
## The intercepted work order's lines (corp paper, §1.2).
const ORDER_KIND := "RAID INCOMING  //  %s" # TR
## The raid setup's sentence (a TextDb ui key, translated by TextDb.ui_text: B3 b's paper tooltip).
const RAID_INTRO_KEY := "ui.raid_intro"
const ORDER_UNITS := "%d IN %d WAVE" # TR
const ORDER_UNITS_MANY := "%d IN %d WAVES" # TR
## START DEFENSE's sticker lettering (px at text scale 1.0) and THREAT INTEL's width beside
## the loadout (px at 1.0).
const START_STICKER_STEP := UiTheme.TITLE


## The raid at a glance as the corp's own intercepted WORK ORDER (ART_BIBLE v2 §4.8: corp
## paper with its letterhead, redactions and INTERCEPTED; round 20-21 `memo_glass`): the
## raid's name, its target, units, entry Sites, strength and what it would cost if it ran
## now (the forecast is exact), with the Cell's forecast stamp on it; the raid's warning in
## the tooltip. Named "RaidCard"; its values keep their names (HomeForecast, ThreatsStopped,
## RaidStrength) for the pad and the tests.
## HQ-B: what set a pending raid off, as the work order prints it ("HEAT 50 CROSSED").
func raid_trigger_words(pending: Dictionary) -> String:
	match int(pending.get("source", -1)):
		RC.RaidTriggerSource.HEAT_THRESHOLD:
			return tr("HEAT %d CROSSED") % int(pending.get("heat", 0))
		RC.RaidTriggerSource.TERRITORY_CLAIM, RC.RaidTriggerSource.NODE_BUILT:
			return tr("NODE BUILT")
		RC.RaidTriggerSource.RETALIATION:
			return tr("RETALIATION")
		RC.RaidTriggerSource.CORE:
			return tr("CORE RAID")
	return tr("ORDERS")


func _raid_card(raid: RaidData, pending: Dictionary, projection: RaidResolver.RaidResult, compact: bool = false, page: int = 0) -> Control:
	var c := RunManager.campaign
	var cfg := RunManager.config()
	var skin := RaidSkin.of(c.corporation_id)
	var number := skin.order_number(StringName(String(pending.get("raid_id", raid.id))), int(pending.get("heat", c.heat)))
	var card := RaidPaper.new(c.corporation_id, TextDb.t(raid, "display_name").to_upper(), RaidPaper.STAMP_INTERCEPTED, number)
	card.name = "RaidCard"
	card.tooltip_text = UiTip.fold(TextDb.t(raid, "warning_text"))
	if not compact:
		card.custom_minimum_size.x = HqLayout.ORDER_PAPER_W * Settings.text_scale  # A-076: the paper keeps its pre-chip width
		# B3 b (art director): no instruction panel over the paper (it covered the work order and
		# said what the paper and START DEFENSE say); its sentence is the paper's tooltip.
		card.tooltip_text = UiTip.fold(TextDb.ui_text(RAID_INTRO_KEY) + "\n" + card.tooltip_text)
	card.set_sub(tr(ORDER_KIND) % number)
	var row := HBoxContainer.new()
	row.name = "RaidFacts"
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.body.add_child(row)
	var fields := VBoxContainer.new()
	fields.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fields.add_theme_constant_override("separation", 1)
	fields.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(fields)
	# The rows go into the fields column (RaidPaper.add_row adds to its body: borrow it).
	var paper_body := card.body
	card.body = fields
	var targets := PackedStringArray()
	var units := 0
	for w in raid.waves:
		for t in w.threats:
			if t == null:
				continue
			units += 1
			var word := tr(String(RAID_TARGETS.get(t.routing, "")))
			if word != "" and not targets.has(word):
				targets.append(word)
	var total := projection.threats_destroyed + projection.threats_reached_home + _still_active(projection)
	var target_l := card.add_row(tr("TARGET"), ", ".join(targets).to_upper(), Palette.INK, "RaidTarget")
	_tip_label(target_l, tr("What the threats go for (their routing rule)."))
	var waves := raid.waves.size()
	var units_l := card.add_row(tr("UNITS"), (tr(ORDER_UNITS) if waves == 1 else tr(ORDER_UNITS_MANY)) % [units, waves], Palette.INK, "RaidUnits")
	var entries := PackedStringArray()
	for e in CampaignRules.raid_entries(c, RunManager.corporation, pending):
		entries.append(site_name(e))
	# The entry Sites in the units' tooltip (the pencil circles and letters them on the map).
	_tip_label(units_l, tr("Threats come into the city at %d Sites: %s. The red pencil routes on the map show where they go.") % [entries.size(), ", ".join(entries)])
	if compact:
		# HQ-B (direction_B.png): at the HQ the order reads at a glance: where they come in and what
		# set them off; the exact forecast is the raid setup's (RAID SETUP / DEFENCE).
		var letters := PackedStringArray()
		for i in entries.size():
			letters.append(RaidRouteMark.letter_of(i))
		var entry_l := card.add_row(tr("ENTRY SITES"), "%d (%s)" % [entries.size(), ", ".join(letters)], Palette.INK, "RaidEntries")
		_tip_label(entry_l, ", ".join(entries))
		card.add_row(tr("TRIGGER"), raid_trigger_words(pending), Palette.INK, "RaidTrigger")
		card.body = paper_body
		return card
	var strength := card.add_row(tr("STRENGTH"), tr("STRENGTH %s%%") % TextDb.signed(roundi(CampaignRules.raid_strength_pct(c, cfg, pending, RunManager.corporation))),
		Palette.INK, "RaidStrength")
	_tip_label(strength, tr("How much stronger than normal the threats are (from Heat, ICE and taken Sites). 0% is normal strength."))
	var stopped := card.add_row(tr("THREATS STOPPED"), tr("%d / %d") % [projection.threats_destroyed, total], Palette.GAIN_INK if projection.threats_destroyed == total and total > 0 else Palette.INK, "ThreatsStopped")
	_tip_label(stopped, tr("Threats your nodes destroy: %d of the %d that come. The rest reach your nodes or the home server.") % [projection.threats_destroyed, total])
	var l := RaidVerdict.losses(_raid_dict(projection))
	if int(l["down"]) + int(l["taken"]) > 0:
		card.add_row(tr("DOWN / TAKEN"), "%d / %d" % [int(l["down"]), int(l["taken"])], Palette.HARM_INK, "RaidLosses")
	for e in projection.events:
		if e.get("type", "") in ["link_frozen", "link_altered"]:
			var link := card.add_row(tr("LINK"), tr("FROZEN") if e["type"] == "link_frozen" else tr("ALTERED"), Palette.HARM_INK)
			_tip_label(link, String(e["text"]))
	card.body = paper_body
	# BIG-TEXT: a folded work order shows TARGET and UNITS on its first page and the rest after
	# (BIG-TEXT b: over two pages, or three where two are too tall at the 1.0 size), the stamp on
	# the last; every row is built either way (the pad and the tests find them by name).
	var p := FitBuildBox.page_of(page)
	var n := FitBuildBox.pages_of(page)
	if p != 0:
		var kids := fields.get_children()
		var rows := kids.size() / 2
		# Two pages: TARGET and UNITS, then the rest; three: TARGET alone, then the rest halved.
		var first := ORDER_PAGE_ROWS if n == 2 else 1
		for i in kids.size():
			var r := i / 2  # a row and its rule
			var on := 1 if r < first else 2 + (r - first) * (n - 1) / maxi(rows - first, 1)
			(kids[i] as Control).visible = on == p
		card.drop_stamp()
		card.sub_label.visible = p == 1 and n == 2  # later pages are rows: the title says which order
		# BIG-TEXT b: in three pages (the tightest room) the later pages leave the title to page 1
		# (the letterhead and the footer say which document).
		card.title_label.visible = p == 1 or n < 3
	return card


## A-073: the forecast chip stands just right of the work order, its foot on the paper's foot (over
## the map's left margin). The paper is not resized for it.
func _place_forecast_chip(page: Control, order: Control) -> void:
	var chip := page.get_node_or_null("Projection") as Control
	if chip == null or order == null:
		return
	var paper_foot := order.position.y + order.size.y - order.get_theme_constant("separation")
	chip.size = chip.get_combined_minimum_size()
	chip.position = Vector2(order.position.x + order.size.x + HqLayout.GAP, paper_foot - chip.size.y)


## A-073 (art bible 1.2): the paper carries only corp fields and stamps, so the Cell's forecast
## is a small CRT terminal chip beside the work order, not a disc on it. Same words, same verdict
## colour; the tooltip says it is a projection. Named "Projection".
func _forecast_chip(projection: RaidResolver.RaidResult) -> ForecastChip:
	var clean := RaidVerdict.clean_projection(projection)
	var cfg := RunManager.config()
	var out := RaidOutcome.project(projection, cfg)
	var tier_col := RaidVerdict.tier_color_projection(projection, cfg)
	var dmg_col := RaidVerdict.damage_color_of_tier(int(RaidOutcome.project(projection, cfg)["tier"]))
	# RAID-FIX B1: the verdict word alone heads the chip (the cost is the outcome block below, so no
	# verdict is wider than the chip); the outcome block never folds.
	var chip := ForecastChip.new(FORECAST_CAPTION, raid_verdict(projection).get_slice(String.chr(10), 0), tier_col, RaidVerdict.icon_of(clean))
	chip.tooltip_text = UiTip.fold(forecast_tip(projection))
	# A-076 A1: the live what-if numbers (X -> Y) are the Cell's forecast, so they live on the chip, not the paper.
	var lost_home := projection.home_after < projection.home_before
	var home := chip.add_line("HomeForecast", tr(CHIP_HOME) % [projection.home_before, projection.home_after, TextDb.signed(projection.home_after - projection.home_before)],
		(dmg_col if int(out["tier"]) != RaidOutcome.Tier.CLEAN else Palette.WARN) if lost_home else Palette.TERMINAL_TEXT)
	home.tooltip_text = UiTip.fold(tr("Your home server now and after the raid: %d → %d integrity. At 0 the campaign is lost. Exact: the playout matches it.") % [projection.home_before, projection.home_after])
	home.mouse_filter = Control.MOUSE_FILTER_PASS
	# RAID-FIX B1: nodes DOWN / TAKEN, Heat and Schematics, always on the chip (the MORE fold of the
	# work order hides flavour rows only, never these).
	var down := int(out["down"])
	var taken := int(out["taken"])
	if down + taken > 0:
		var parts := PackedStringArray()
		if taken > 0:
			parts.append(tr(CHIP_TAKEN) % taken)
		if down > 0:
			parts.append(tr(CHIP_DOWN) % down)
		var nodes_l := chip.add_line("NodesForecast", " / ".join(parts), dmg_col)
		nodes_l.tooltip_text = UiTip.fold(tr("Nodes of your network the raid brings DOWN (offline until repaired) or TAKES (lost to the corporation)."))
		nodes_l.mouse_filter = Control.MOUSE_FILTER_PASS
	if int(out["heat_delta"]) != 0:
		var heat_l := chip.add_line("HeatForecast", tr(CHIP_HEAT) % TextDb.signed(int(out["heat_delta"])), dmg_col if int(out["heat_delta"]) > 0 else Palette.TERMINAL_TEXT)
		heat_l.tooltip_text = UiTip.fold(tr("The Heat a lost raid adds."))
		heat_l.mouse_filter = Control.MOUSE_FILTER_PASS
	if int(out["schematics_delta"]) != 0:
		var sch_l := chip.add_line("SchematicsForecast", tr(CHIP_SCHEMATICS) % TextDb.signed(int(out["schematics_delta"])), Palette.TERMINAL_TEXT)
		sch_l.tooltip_text = UiTip.fold(tr("The Schematics a clean defense pays."))
		sch_l.mouse_filter = Control.MOUSE_FILTER_PASS
	var infection := SolaceRaidRules.preview(projection, RunManager.config())
	if bool(infection["applies"]):
		var lost_at := int(infection["lost_step"])
		var inf := chip.add_line("InfectionForecast", tr(CHIP_INFECTED) % [int(infection["now_pct"]), int(infection["end_pct"])],
			Palette.HARM if lost_at >= 0 else Palette.TERMINAL_TEXT)
		inf.mouse_filter = Control.MOUSE_FILTER_PASS
		inf.tooltip_text = UiTip.fold((tr("CITY LOST at step %d.") % lost_at if lost_at >= 0 else tr("The city holds.")) + " "
			+ tr("The infection rises +%d%% per step; the Cell's defense takes %d%% off if CELL HOLDS (no node TAKEN). Exact: the playout matches it.") % [int(infection["rate_pct"]), int(infection["decay_pct"])])
	return chip


## ART-6 3A: the raid map's pencil routes (null off a raid page).
var raid_routes: RaidRouteLayer = null


## ART-6 3A: lays the pencil routes `paths` (Site id sequences) on the city map, written on.
func _mount_raid_routes(paths: Array[Array]) -> void:
	if city_overlay == null or not is_instance_valid(city_overlay):
		return
	raid_routes = RaidRouteLayer.new(city_overlay)
	city_overlay.add_child(raid_routes)
	city_overlay.add_child(RaidBeaconLayer.new(city_overlay))  # the R3 beacons of stationed operatives
	# Written on when they change (a new raid, a defence that turns a threat), not on every
	# rebuild of the page (picking a target).
	var key := str(paths)
	raid_routes.set_routes(paths, key != _routes_shown)
	_routes_shown = key
	_mount_uplink_pads()


var _routes_shown: String = ""


## ART-3 6w (bible §4.8 raid language B): the Cell's nodes on the raid map as the concept's
## uplink pads on their buildings' roofs, risers up the corner facing their street, on the 3D
## city (once its model is built). A view: it reads the map as laid out.
func _mount_uplink_pads() -> void:
	var view := wireframe.city.view3d if wireframe != null and wireframe.city3d else null
	if view == null:
		return
	if view.model == null:
		if not view.model_ready.is_connected(_mount_uplink_pads):
			view.model_ready.connect(_mount_uplink_pads, CONNECT_ONE_SHOT)
		return
	view.set_uplink_pads(RaidUplinkPads.of(view.model, view.cfg, raid_uplink_nodes()))


## ART-3 6w: the raid map's nodes that carry an uplink pad: the Cell's own (claimed at the time
## the map shows, home included), each with its building's lot and its street door, in the
## map's order.
func raid_uplink_nodes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if city_overlay == null or not is_instance_valid(city_overlay) or RunManager.campaign == null:
		return out
	for n in city_overlay.nodes:
		if not n.has("socket"):
			continue
		var id: StringName = n["id"]
		out.append({"id": id, "lot": city_overlay.lot_of(id), "door": Vector2(city_overlay.street_door(id)) + Vector2(0.5, 0.5)})
	return out


## ART-6 3A: the raid setup is the page (the drag pencil draws only there).
func _raid_page_open() -> bool:
	return panel_name == "raid"


## RAID-FIX B3: the effect in words of placing the Armory's asset at `index` on `site_id` ("kills 1 of 2,
## TAKEN > HOLDS"), from the rules on a copy (exact: preview equals result). Empty when it cannot be placed.
func asset_effect_words(index: int, site_id: StringName) -> String:
	var c := RunManager.campaign
	var pending := RunManager.pending_raid()
	if c == null or pending.is_empty() or site_id == &"" or not c.grid.is_active_node(site_id) or index < 0 or index >= c.armory.size():
		return ""
	var cfg := RunManager.config()
	var lookup := RunManager.lookup()
	var copy := c.duplicate_state()
	CampaignRules.deploy_asset(copy, cfg, lookup, index, site_id)
	var now := RunManager.project_raid()
	var then := CampaignRules.project_raid(copy, RunManager.corporation, cfg, lookup, pending)
	return RaidVerdict.if_placed_words(RaidOutcome.if_placed(now, then, site_id, c.armory[index]), outcome_word)


## RAID-FIX B3/B4: the effect in words of stationing operative `op_id` on `site_id` (the same words as a
## placed asset: "TAKEN > HOLDS, Home +9"); a dictionary {"words": String, "score": int} where score ranks
## the gain (Home kept, nodes saved). Empty words when nothing changes or the post is refused.
func station_effect(op_id: StringName, site_id: StringName) -> Dictionary:
	var c := RunManager.campaign
	var pending := RunManager.pending_raid()
	var none := {"words": "", "score": -1}
	if c == null or pending.is_empty() or site_id == &"" or not c.grid.is_active_node(site_id):
		return none
	var cfg := RunManager.config()
	var lookup := RunManager.lookup()
	var copy := c.duplicate_state()
	var ev := CampaignRules.station(copy, lookup, op_id, site_id)
	if ev.is_empty() or String(ev[0].get("type", "")) != "stationed":
		return none
	var now := RunManager.project_raid()
	var then := CampaignRules.project_raid(copy, RunManager.corporation, cfg, lookup, pending)
	var d := RaidOutcome.if_placed(now, then, site_id, &"")
	if not bool(d["changed"]):
		return none
	return {"words": RaidVerdict.if_placed_words(d, outcome_word), "score": int(d["home_gain"]) + int(d["nodes_saved"]) * 100 + int(d["kills"])}


## RAID-FIX B4: the NO CREW confirm's line on what stationing would gain: the best post (ties by
## Site id) for the picked operative, else the first living one. Empty when no post helps.
func best_station_words() -> String:
	var c := RunManager.campaign
	if c == null:
		return ""
	var who := selected_op()
	if who == null:
		return ""
	var ids: Array[StringName] = []
	for id in c.grid.claimed_ids():
		if id != c.grid.home_site_id:
			ids.append(id)
	IdSort.sort_ids(ids)
	var best_id: StringName = &""
	var best := {"words": "", "score": -1}
	for id in ids:
		var e := station_effect(who.id, id)
		if int(e["score"]) > int(best["score"]):
			best = e
			best_id = id
	if String(best["words"]) == "":
		return ""
	return tr(STATION_GAIN) % [who.name.to_upper(), site_name(best_id).to_upper(), String(best["words"])]


const STATION_GAIN := "Stationing %s on %s would change: %s." # TR
const STATION_EFFECT := "STATION: %s" # TR


## ART-6 3A: the IF PLACED terminal's lines for carrying `payload` onto node `site_id`: the
## defence and the node, then what the forecast would change (that node's outcome, home's
## integrity), from the rules on a copy of the campaign (exact: preview equals result).
func if_placed_lines(payload: Dictionary, site_id: Variant) -> Array:
	var c := RunManager.campaign
	var pending := RunManager.pending_raid()
	if c == null or pending.is_empty() or not (site_id is StringName):
		return []
	var sid: StringName = site_id
	var cfg := RunManager.config()
	var lookup := RunManager.lookup()
	var copy := c.duplicate_state()
	match String(payload.get("kind", "")):
		"asset":
			CampaignRules.deploy_asset(copy, cfg, lookup, int(payload["index"]), sid)
		"placed":
			CampaignRules.move_asset(copy, cfg, lookup, payload["site"], int(payload["index"]), sid)
		_:
			return []
	var now := RunManager.project_raid()
	var then := CampaignRules.project_raid(copy, RunManager.corporation, cfg, lookup, pending)
	var lines: Array = ["%s > %s" % [_display(StringName(String(payload.get("asset", "")))).to_upper(), site_name(sid).to_upper()]]
	var a: Dictionary = now.nodes.get(String(sid), {})
	var b: Dictionary = then.nodes.get(String(sid), {})
	var parts := {"node": "", "node_sev": 0}
	if not a.is_empty() and not b.is_empty():
		var node_line := "%s  %s > %s" % [site_name(sid).to_upper(), outcome_word(String(a["outcome"])), outcome_word(String(b["outcome"]))]
		lines.append(node_line)
		parts["node"] = node_line
		parts["node_sev"] = signi(_outcome_rank(String(a["outcome"])) - _outcome_rank(String(b["outcome"])))
	var home_line := tr("HOME SERVER %d > %d") % [now.home_after, then.home_after]
	lines.append(home_line)
	# RAID-FIX A3: the change in words of effect (RaidOutcome.if_placed).
	var effect := RaidVerdict.if_placed_words(RaidOutcome.if_placed(now, then, sid, StringName(String(payload.get("asset", "")))), outcome_word)
	lines.append(effect)
	parts["effect"] = effect.replace("\n", " ")
	parts["home"] = home_line
	parts["home_sev"] = signi(then.home_after - now.home_after)
	if_placed_parts = parts
	return lines


## RAID-VIS F4: how bad a node outcome is (0 holds or passed, 1 down, 2 taken), for the severity ink.
static func _outcome_rank(outcome: String) -> int:
	match outcome:
		"taken":
			return 2
		"down":
			return 1
	return 0


## A paper value label with a tooltip (hovered, it shows the old badge's words).
func _tip_label(l: Label, tip: String) -> void:
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.tooltip_text = UiTip.fold(tip)


## A projection as the dictionary RaidVerdict reads.
static func _raid_dict(p: RaidResolver.RaidResult) -> Dictionary:
	return {"campaign_lost": p.campaign_lost, "home_before": p.home_before, "home_after": p.home_after, "nodes": p.nodes}


## ART-6 3A: THREAT INTEL as decrypted holo (ART_BIBLE v2 §4.8; round 21 `intel_holo`): the
## corp seal cracked + DECRYPTED, one row per entry route (its letter, the units entering
## there, what they go for), the scanned threats under them. From the projection (exact:
## the playout matches it). Named "ThreatIntel".
func _threat_intel(raid: RaidData, pending: Dictionary, projection: RaidResolver.RaidResult, detail: int = 0) -> RaidHolo:
	# BIG-TEXT b: `detail` is the page (0 whole, 1 the threats, 2 their routes and the strip) and a
	# step that lists fewer routes (and leaves the strip) when even a page at the 1.0 size is too tall.
	var page := FitBuildBox.page_of(detail)
	var step := FitBuildBox.step_of(detail)
	# RAID-FIX D6: a step is a chunked fold (`intel_levels`): page p lists routes (p-1) * rows .. p * rows - 1, whole
	# (threats, stats, route), so every threat's HP and DMG is on some page. Step 0 pages by content instead.
	var chunked := step >= 1
	var rows_max := INTEL_ROWS_MAX + 1 - step if chunked else INTEL_ROWS_MAX
	var first_row := (page - 1) * rows_max if chunked else 0
	var c := RunManager.campaign
	var holo := RaidHolo.new(c.corporation_id, tr("THREAT INTEL // SCAN"), RaidHolo.key_of(StringName(String(pending.get("raid_id", raid.id)))))
	holo.name = "ThreatIntel"
	var groups := raid_route_groups(projection)
	var units: Array[Dictionary] = []
	var seen := {}
	for gi in groups.size():
		var g: Dictionary = groups[gi]
		var names := PackedStringArray()
		var counts := {}
		var rules := PackedStringArray()
		for cid: StringName in g["threats"]:
			var td: ThreatData = RunManager.lookup().get_content(cid) as ThreatData if RunManager.lookup().has(cid) else null
			var nm := TextDb.t(td, "display_name").to_upper() if td != null else String(cid).to_upper()
			if not counts.has(nm):
				names.append(nm)
			counts[nm] = int(counts.get(nm, 0)) + 1
			var rule := tr(String(RAID_TARGETS.get(td.routing if td != null else RC.ThreatRouting.SHORTEST_TO_HOME, "")))
			if not rules.has(rule):
				rules.append(rule)
			if not seen.has(cid):
				seen[cid] = true
				units.append({"type": RaidVehicle.type_of(td), "name": nm, "letter": "%s%d" % [g["letter"], units.size() + 1]})
		if gi < first_row or gi >= first_row + rows_max:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(RaidRouteMark.new(String(g["letter"])))
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 0)
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		holo.body.add_child(row)
		var listed := PackedStringArray()
		for nm in names:
			listed.append(nm if int(counts[nm]) == 1 else "%d %s" % [int(counts[nm]), nm])
		var head := holo.add_line(" + ".join(listed), Palette.AUTO, UiTheme.BODY)
		head.name = "Threats_%s" % g["letter"]
		head.reparent(words)
		var sub := holo.add_line("> " + " / ".join(rules) + "  //  " + site_name(StringName(String(g["entry"]))))
		sub.name = "Route_%s" % g["letter"]
		sub.reparent(words)
		# RAID-FIX B2: HP and damage (and speed when over 1 step) of each kind of threat on the route.
		var stat_parts := PackedStringArray()
		var stats: Dictionary = g.get("stats", {})
		var done := {}
		for cid: StringName in g["threats"]:
			if done.has(cid) or not stats.has(cid):
				continue
			done[cid] = true
			stat_parts.append(threat_stats_words(stats[cid]))
		if stat_parts.size() == 1:
			# One kind on the route: its numbers ride on the threat's own line (no extra row to crowd the column).
			head.text += "  " + stat_parts[0]
		else:
			var stat_l := holo.add_line(" | ".join(stat_parts), Palette.AUTO, UiTheme.CAPTION)
			stat_l.name = "ThreatStats_%s" % g["letter"]
			stat_l.reparent(words)
			words.move_child(stat_l, 1)
			stat_l.visible = chunked or page != 2
		head.visible = chunked or page != 2
		sub.visible = chunked or page != 1
	if not chunked and groups.size() > rows_max:
		holo.add_line(tr("+%d more routes (lettered on the map)") % (groups.size() - rows_max))

	if groups.is_empty():
		holo.add_line(tr("No threats can reach your network."))
	# The scanned threats strip at the base text size (bigger text keeps the map its room: the
	# names say the same).
	# BIG-TEXT b: a paged THREAT INTEL carries the strip on its second page (at any size).
	var strip := (page == 0 and Settings.text_scale / FitBuildBox.building_mul <= INTEL_STRIP_SCALE_MAX) or (page == 2 and step == 0)
	if not units.is_empty() and strip:
		holo.body.add_child(RaidIntelStrip.new(c.corporation_id, units))
	return holo


## RAID-FIX B2: a threat's numbers, compact: "HP 12  DMG 5" and "  SPD 2" when it moves more than one step.
const THREAT_STATS := "HP %d  DMG %d" # TR
const THREAT_SPEED := "  SPD %d" # TR


static func threat_stats_words(st: Dictionary) -> String:
	var out := TranslationServer.translate(THREAT_STATS) % [int(st["hp"]), int(st["damage"])]
	if int(st.get("speed", 1)) > 1:
		out += TranslationServer.translate(THREAT_SPEED) % int(st["speed"])
	return out


## THREAT INTEL shows its scanned threats strip up to this text scale.
const INTEL_STRIP_SCALE_MAX := 1.0
## THREAT INTEL lists at most this many entry routes (A, B, C) on a page.
const INTEL_ROWS_MAX := 3


## RAID-FIX D6: THREAT INTEL's fit levels for `groups` entry routes, most complete first. Up to INTEL_ROWS_MAX routes
## the panel is whole, then paged by content (threats / routes), then chunked; more routes than that are always chunked
## (step s lists INTEL_ROWS_MAX + 1 - s routes a page, MORE / BACK turning them): no route is ever only "+N more".
static func intel_levels(groups: int) -> Array[int]:
	var out: Array[int] = []
	if groups <= INTEL_ROWS_MAX:
		out.append(0)
		out.append(FitBuildBox.fold(2))
	for step in range(1, INTEL_ROWS_MAX + 1):
		var per_page := INTEL_ROWS_MAX + 1 - step
		var pages := ceili(float(groups) / float(per_page))
		if pages >= 2 and pages <= FitBuildBox.FOLD_PAGES - 1:
			out.append(FitBuildBox.fold(pages, step))
	if out.is_empty():
		out.append(0)
	return out


## ART-6 3A: the projection's threats grouped by their entry Site, in entry order (A first):
## [{"letter", "entry", "threats": [content ids]}]. Ties by Site id (deterministic).
static func raid_route_groups(projection: RaidResolver.RaidResult) -> Array[Dictionary]:
	var by_entry := {}
	var stats_by_entry := {}
	var order: Array[StringName] = []
	if projection == null:
		return []
	for e in projection.events:
		if String(e.get("type", "")) != "threat_enters":
			continue
		var site := StringName(String(e.get("site", "")))
		if not by_entry.has(site):
			by_entry[site] = []
			stats_by_entry[site] = {}
			order.append(site)
		var content := StringName(String(e.get("threat_content", "")))
		(by_entry[site] as Array).append(content)
		# RAID-FIX B2: the threat's real numbers at this raid (scaled by strength and Heat).
		(stats_by_entry[site] as Dictionary)[content] = {"hp": int(e.get("integrity", 0)), "damage": int(e.get("damage", 0)), "speed": int(e.get("edges_per_step", 1))}
	var out: Array[Dictionary] = []
	for i in order.size():
		out.append({"letter": RaidRouteMark.letter_of(i), "entry": order[i], "threats": by_entry[order[i]], "stats": stats_by_entry[order[i]]})
	return out


## ART-6 3A: each threat's route in a resolved raid's events (its entry Site, then every Site
## it moves to), deduplicated, in the order the threats enter (the pencil routes: what the
## threats will do, as the forecast is exact).
static func raid_route_paths(events: Array) -> Array[Array]:
	return RaidMapNodes.route_paths(events)  # S-MAPVIEW: shared with the raid map's node filter


## ART-6 3A: claimed node `site_id`'s socket on the raid map (RaidSocket spec): its type's
## glyph, its state (DOWN / the raid's outcome when `res` is a result), its health now and the
## projected outcome as a forecast ring (`forecast`: `res` is the setup's projection).
func raid_socket(site_id: StringName, res: Dictionary, forecast: bool, c: CampaignState) -> Dictionary:
	return RaidMapNodes.socket_spec(site_id, res, forecast, c)  # FIX-REDS-3: shared with the netrun scene
# --- end ART-6 3A setup panels -------------------------------------------------------------------

## The raid forecast in words: what happens if the raid runs now (H22 #9; ANIM-R4 H3: the
## one verdict, RaidVerdict, translated).
static func raid_verdict(projection: RaidResolver.RaidResult) -> String:
	return RaidVerdict.of_projection(projection)


## What a node's raid outcome word means (H23 S5).
static func outcome_tip(outcome: String) -> String:
	if outcome == "holds":
		return TranslationServer.translate("HOLDS: the node survives and keeps fighting.")
	if outcome == OUTCOME_BREACHED:
		return TranslationServer.translate("BREACHED: your home server fell. The campaign is lost.")
	if outcome == "":
		return ""
	return TranslationServer.translate("%s: the node falls; threats go on past it.") % outcome_word(outcome)


## ART-6 3A (§4.8 BREACHED): the outcome a node's raid label shows: the core's `outcome`,
## except the home server brought to 0 (`after`), which reads BREACHED (the core keeps it
## "holds": the campaign is lost, not the node taken), as the map's word and banner do.
static func shown_outcome(outcome: String, home: bool, after: int) -> String:
	return OUTCOME_BREACHED if home and after <= 0 else outcome


## A node's raid outcome as the screen writes it ("HOLDS", "BREACHED"), translated.
static func outcome_word(outcome: String) -> String:
	return TranslationServer.translate(outcome.to_upper()) if outcome != "" else "?"


## The forecast stamp's tooltip: a projection, exact, and how to change it.
func forecast_tip(projection: RaidResolver.RaidResult) -> String:
	var what := tr("your network holds every threat")
	if projection.campaign_lost:
		what = tr("the home server falls and the campaign is lost")
	elif not RaidVerdict.clean_projection(projection):
		# ANIM-R4 H3: the losses, in the verdict's words (a DOWN node with every threat
		# stopped is not "holds every threat").
		what = tr("it costs you %s") % raid_verdict(projection).replace("\n", ", ")
	return tr("Forecast, not a result: if you start the defense now, %s. The playout matches it exactly. The raid has not happened yet: deploy assets or pick other targets to change it.") % what


## ortho (`raid_fit_max`, Appendix C #13).
## ortho (`raid_fit_max`, Appendix C #13), else RAID_MIN_ZOOM.
func raid_min_zoom() -> float:
	return RaidZoomFit.zoom_of(CityView3D.CONFIG.raid_fit_max, size.x)


## ART-3 6w: the raid playout's camera on the 3D city stays in the raid's ortho range: its
## close zoom is `raid_fit_min`'s and a framed fight goes no further out than `raid_fit_max`'s
## (the 2D city's PLAYOUT_ZOOM / PLAYOUT_MIN_ZOOM were ortho ~84 / ~133 on the city, the
## netrun transit's band).
func playout_zoom() -> float:
	if wireframe != null and wireframe.city3d:
		return RaidZoomFit.zoom_of(CityView3D.CONFIG.raid_fit_min, size.x)
	return PLAYOUT_ZOOM


func playout_min_zoom() -> float:
	if wireframe != null and wireframe.city3d:
		return RaidZoomFit.zoom_of(CityView3D.CONFIG.raid_fit_max, size.x)
	return PLAYOUT_MIN_ZOOM


## One claimed node in the raid orders: its target button (name, node type) and its
## projected outcome and assets as badges; the target's row also carries the withdraw and
## move buttons for its assets.
func _node_order_row(site_id: StringName, projection: RaidResolver.RaidResult, claimed: Array[StringName]) -> Control:
	var c := RunManager.campaign
	var n: Dictionary = projection.nodes.get(String(site_id), {})
	var box := VBoxContainer.new()
	box.name = "Order_%s" % site_id
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	box.add_child(row)
	var picked := site_id == selected_site
	# ART-6 3A: the node's socket glyph leads its terminal row (no tag: the type is the glyph).
	var glyph := RaidSocket.GLYPH_CORE if site_id == c.grid.home_site_id else RaidSocket.glyph_of(c.grid.node_type_of(site_id))
	row.add_child(RaidGlyphMark.new(glyph, not c.grid.is_active_node(site_id)))
	var target := _button(("> %s" if picked else "%s") % site_name(site_id), func() -> void: select_target(site_id))
	target.name = "Target_%s" % site_id
	target.custom_minimum_size.x = TARGET_BUTTON_WIDTH
	target.alignment = HORIZONTAL_ALIGNMENT_LEFT
	target.flat = true
	if picked:
		target.add_theme_color_override("font_color", Palette.CELL_ACID)
	target.disabled = not c.grid.is_active_node(site_id)
	_add_tip(row, target, tr("%s (%s): make it the target for the Armory's assets.") % [site_name(site_id), _display(c.grid.node_type_of(site_id))])
	if not n.is_empty():
		# H23 S5: the numbers are the node's integrity (HP); HOLDS / BREACHED said in the tip.
		# ART-6 3A: a status chip in the outcome's colour with its word (round 21 terminal rows).
		var outcome := shown_outcome(String(n.get("outcome", "")), site_id == c.grid.home_site_id, int(n.get("after", 1)))
		var chip := RaidChip.new(tr("HP %s → %s %s") % [n.get("before", "?"), n.get("after", "?"), outcome_word(outcome)], RaidChip.outcome_color(outcome))
		chip.name = "Chip_%s" % site_id
		chip.add_theme_font_override("font", Palette.mono_arrows())
		_add_tip(row, chip, tr("%s's integrity (HP) now and after the raid: %s → %s. %s") % [site_name(site_id), n.get("before", "?"), n.get("after", "?"), outcome_tip(outcome)])

	var assets := c.grid.assets_on(site_id)
	for i in assets.size():
		var badge := Badge.new("", Palette.CELL_PINK, "", _display(assets[i]), assets[i])
		badge.name = "Placed_%s_%d" % [site_id, i]
		row.add_child(badge)
		# ANIM-4: a placed asset drags off its node: onto another node (moves it) or the
		# DEFENSE LOADOUT (back to the Armory), as its buttons below do.
		drops.add_source(badge, _placed_payload(site_id, i, assets[i]))
	if picked:
		var moves := HFlowContainer.new()
		moves.name = "Moves"
		moves.add_theme_constant_override("h_separation", 6)
		box.add_child(moves)
		for i in assets.size():
			var idx := i
			var withdraw := _button(tr("Withdraw %s") % _display(assets[i]), func() -> void: move_asset(site_id, idx, &""))
			_add_tip(moves, withdraw, tr("Back to the Armory."))
			# ANIM-4: the pick-up key on an asset's button carries that asset.
			drops.add_source(withdraw, _placed_payload(site_id, i, assets[i]))
			for other in claimed:
				if other != site_id and c.grid.is_active_node(other):
					var oid := other
					var move := _button("%s > %s" % [_display(assets[i]), site_name(other)], func() -> void: move_asset(site_id, idx, oid))
					_add_tip(moves, move, tr("Move it to %s.") % site_name(other))
					drops.add_source(move, _placed_payload(site_id, i, assets[i]))
	return box


## ANIM-4: the drag payload of asset `index` (id `asset_id`) deployed on `site_id`.
func _placed_payload(site_id: StringName, index: int, asset_id: StringName) -> Dictionary:
	return {"kind": "placed", "site": site_id, "index": index, "asset": asset_id, "prefer": site_id}
## The raid's part of the Grid as an overlay graph: claimed nodes (coloured by `results`
## outcome, with their assets), the Sites on the threat routes, links among them.
## `c` draws another campaign state than the current one (ANIM-5: the playout starts from
## the Grid as it stood before the raid); `include` keeps more Sites on the map (the
## pre-raid network after the raid, so a TAKEN node keeps its stamp).
func raid_graph(results: Variant, markers: Dictionary, c: CampaignState = null, include: Array = []) -> Dictionary:
	if c == null:
		c = RunManager.campaign
	# S-MAPVIEW (designer 2026-10-05): the major (raid) nodes only: the Cell's network and the
	# Sites the raid's threats really take (its projection), not the whole frontier.
	var routes := RaidMapNodes.shown_routes(results, c, RunManager.corporation, RunManager.config(), RunManager.lookup())
	var g := CityLayout.grid_graph(c, RunManager.corporation, routes, selected_site)
	var nodes_res: Dictionary = results.nodes if results is RaidResolver.RaidResult else results
	var network := RaidMapNodes.major_ids(c, routes, nodes_res)
	for id in markers:
		network[id] = true
	for id in include:
		network[id] = true
	var nodes: Array[Dictionary] = []
	for n in g["nodes"]:
		if not network.has(n["id"]):
			continue
		var res: Dictionary = nodes_res.get(String(n["id"]), {})
		if not res.is_empty():
			var outcome := shown_outcome(String(res["outcome"]), n["id"] == c.grid.home_site_id, int(res["after"]))
			n["color"] = Palette.CELL_ACID if outcome == "holds" else Palette.CELL_PINK
			n["result"] = "%s → %s %s" % [res["before"], res["after"], outcome_word(outcome)]
			n["label"] = site_name(n["id"])  # never the raw id (H20)
			# H23 S5: the tag's numbers and word explained on hover.
			n["tip"] = tr("%s: integrity (HP) %s → %s in the raid. %s") % [site_name(n["id"]), res["before"], res["after"], outcome_tip(outcome)]
		n["assets"] = c.grid.assets_on(n["id"])
		n["threat_corp"] = String(c.corporation_id)
		if c.grid.is_claimed(n["id"]):
			n["socket"] = raid_socket(n["id"], res, results is RaidResolver.RaidResult, c)  # ART-6 3A
		nodes.append(n)
	var edges: Array[Dictionary] = []
	for e in g["edges"]:
		if network.has(e["a"]) and network.has(e["b"]):
			if e.get("arrows", false):
				e["pencil"] = true  # ART-6 3A: the threat routes are the pencil's (RaidRouteLayer)
			edges.append(e)
	return {"nodes": nodes, "edges": edges}


## Raid playout (GDD 7.2, 9.3): threat markers animate over the Grid; 1x/2x/4x and skip.
## Instant (straight to the summary) when headless or under reduce-effects.
func show_raid_playout(events: Array[Dictionary], before: CampaignState = null) -> void:
	var c := RunManager.campaign
	# The raid live on the city, the camera zoomed in on the fight and following it; the
	# RAID FEED at the side.
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(spacer)
	# B3 (review section f, round 44 `raid_setup.png`): the key is a strip that folds to its
	# MAP KEY line at big text (opens on hover, the key button), never a big box over the map.
	var legend := MapLegend.pin_key_line(spacer, c.corporation_id)
	raid_legend = legend  # B3: [K] opens the folded key here too
	_fight_area = [spacer, legend]
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 12)
	box.add_child(side)
	# ANIM-5: the setup's forecast rides along and resolves into the real verdict at the end
	# (the same words: the forecast is exact).
	var r := c.last_raid
	# ANIM-R4 H3: the one verdict (RaidVerdict), the same words as the setup's forecast.
	var verdict := RaidVerdict.of_result(r)
	var clean := RaidVerdict.clean(r)
	# RAID-VIS F1 (D26): the verdict stays hidden while the raid plays (the forecast chip, which promises the outcome,
	# lives on the setup page); the stamp reads IN PROGRESS and resolves into the verdict at the end.
	var forecast := ForecastStamp.new(PLAYING_CAPTION, PLAYING_WORD, Palette.TERMINAL_TEXT, &"")
	forecast.name = "PlayoutForecast"
	forecast.custom_minimum_size = Vector2(PROJECTION_STAMP, PROJECTION_STAMP) * (1.0 + (Settings.text_scale - 1.0) * PROJECTION_FOLLOW)
	forecast.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	side.add_child(forecast)
	# ART-6 3A: the live feed is the Cell's terminal (§1.2), the Speed / Skip strip at its foot.
	var feed := RaidTerminal.new(tr("LIVE RAID FEED"), Palette.HARM)
	feed.name = "RaidFeedWindow"
	side.add_child(feed)
	# G2R-8: the Continue verb sticker from the kit (as on loot), not a flat bar.
	var cont := HoloSticker.verb_word(tr("CONTINUE"), VinylSticker.Fill.PINK, minf(Settings.text_scale, ShopItem.OBJECT_MAX_SCALE), RAID_CONTINUE_PX)
	cont.name = "Continue"  # G2R2-4: verb_word keeps the focus fold off the word
	cont.pressed.connect(_after_playout)
	cont.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cont.disabled = true
	# Parity RAID-09: while the raid plays, Continue keeps its room unseen (a grey waiting
	# sticker read as broken); it shows with the verdict.
	cont.modulate.a = 0.0
	if before != null and Motion.animating():
		_creep_band = before.heat_majors_crossed(RunManager.config())
	_set_panel(box, "raid_playout")
	# The map as it stood before the raid (TAKEN nodes still yours until they flip).
	var pre := before if before != null else c
	var kept: Array = pre.grid.claimed_ids()
	var g := raid_graph({}, {}, pre)
	_mount_city_map(g["nodes"], g["edges"], CityMapOverlay.Look.ISOLATE, PLAYOUT_ANCHOR, playout_zoom())
	city_overlay.tag_rule = CityMapOverlay.TagRule.LIT  # B3 (D5): no node or threat tags on the raid map
	_mount_raid_routes(raid_route_paths(events))  # ART-6 3A: the plan stays drawn while it plays
	# ANIM-R6 C10: the playout opens framed on CORE and the Sites the raid enters at (it opened
	# on the middle of the whole network, CORE at the screen's edge, and eased from there).
	_playout_open = playout_frame_points(events)
	if not _playout_open.is_empty():
		_frame_city(playout_zoom(), _centre_of(_playout_open), PLAYOUT_ANCHOR)
		# Parity RAID-08 / S-RAID: once the page is laid out, the opening frame is the fight
		# frame's own fit of CORE and the entries in the map's free part (`frame_points`, which
		# centres on their box), so CORE starts on screen on a spread network.
		get_tree().process_frame.connect(_frame_playout_open, CONNECT_ONE_SHOT)
	# ANIM-R5 P6: the key too (a label and home's banner went under the MAP LEGEND at 1.6).
	city_overlay.avoid_controls([side, legend])
	var overlay := city_overlay
	playout = RaidPlayoutPanel.new(overlay, PLAYOUT_LOG_SIZE)
	feed.body.add_child(playout)
	var fx := playout.attach_fx(r, c.grid.home_site_id, c.grid.home_max_integrity, Palette.corp_color(c.corporation_id))
	if fx != null and raid_routes != null and is_instance_valid(raid_routes):
		fx.entry_letters = raid_routes.letters.duplicate()  # ART-6 3A: marks stack above the letters
	if fx != null:
		# W2R1: a pencil word stays whole in the playout map's free part (never under the top bar,
		# the feed column or the key).
		fx.free_rect = func() -> Rect2: return fight_area(_fight_area)
	# ANIM-R1 M4: each step's fight is framed (the camera eases to it) before it plays, and
	# every hit on home flies its number into the top bar's HOME, which rolls down.
	playout.framer = _frame_fight.bind(overlay)
	playout.event_shown.connect(_on_raid_event_shown)
	# ANIM-R5 P8: the forecast stamp in the side column never hides a node of the raid: it
	# turns see-through while one sits under it (it covered Scrub Records at 1.6).
	_playout_stamp = forecast
	if not wireframe.city.rebuilt.is_connected(_clear_stamp_of_nodes):
		wireframe.city.rebuilt.connect(_clear_stamp_of_nodes)
	if fx != null and Motion.animating():
		hud_home_shown = int(r.get("home_before", c.grid.home_integrity))
		_refresh_status()
		fx.home_hit_shown.connect(_fly_home_number)
	playout.finished.connect(func() -> void:
		cont.disabled = false
		# Plan 1 M8: CONTINUE comes in with the verdict (a fade and a pop), not a pop-in.
		if Motion.live(&"raid_continue_in") and is_instance_valid(cont):
			cont.pivot_offset = cont.size * 0.5
			Motion.fade(cont, 1.0, &"raid_continue_in")
			Motion.pop(cont, &"raid_continue_in")
		else:
			cont.modulate.a = 1.0
		# ANIM-R6 C10: the speed buttons are off now: the focus goes on to Continue.
		if cont.is_inside_tree():
			cont.grab_focus()
		hud_home_shown = -1
		hud_heat_shown = -1
		# ANIM-R6 C11: RAIDS drops with the verdict (the raid is dealt with), its tag pulsing,
		# never mid-feed with the "Raid over" line (read as "I lost a raid").
		var dealt := hud_raids_shown >= 0 and hud_raids_shown > RunManager.campaign.pending_raids.size()
		hud_raids_shown = -1
		_refresh_status()
		if dealt:
			hud.stats.land_pulse(StatIcon.RAIDS)
		forecast.resolve(RESULT_CAPTION, verdict, RaidVerdict.tier_color_result(r, RunManager.config()), RaidVerdict.icon_of(clean))
		Fx.freeze_frames()  # Plan 1 M8: the verdict lands with weight (a hit-stop, none under reduce effects)
		# B8: the page and the top bar read the result from "Raid over" on, not RAID IN PROGRESS.
		hud.set_screen(String(SCREEN_NUMBERS.get("raid_playout", "")), raid_result_title(verdict))
		# ART-6 3A: the plan is done: its pencil routes cloth-wipe off.
		if raid_routes != null and is_instance_valid(raid_routes):
			raid_routes.wipe()
		# ANIM-R5 P2: the raid's Heat band reaches the city's look with its tint.
		_creep_band = -1
		wireframe.corp_creep = RunManager.campaign.heat_majors_crossed(RunManager.config()) / 3.0
		# The result's tint spreads from the nodes that flipped (NeonCity, one bake).
		wireframe.city.release_influence()
		if is_instance_valid(overlay):
			var done := raid_graph(RunManager.campaign.last_raid.get("nodes", {}), overlay.markers, null, kept)
			overlay.set_graph(done["nodes"], done["edges"])
			# ANIM-R5 P7: the verdict is in: the network's packets stop (one kept running to
			# CORE for 10+ s after "Raid over").
			overlay.packets = false)
	# Skip jumps straight to the summary (ANIM-5).
	playout.skipped.connect(_after_playout)
	side.add_child(cont)
	var instant := not Motion.animating()
	if instant:
		playout.play(events, true)
		_after_playout()
		return
	# ANIM-R6 C10: the first step starts on the panel's first frame, once the page is laid out:
	# the camera first fits CORE and the entries into the map's free part (the fight area has
	# no size before), then step 1 frames its fight from there.
	playout.play(events, false, false)
	_peel_start.call_deferred(feed)


## ART-6 3A (§4.8): START DEFENSE peels away off the Speed / Skip strip as the playout starts
## (1B's vinyl peel, `sticker_peel`: one press ends it; gone at once when motion doesn't play).
## The strip stays where it was.
func _peel_start(feed: Control) -> void:
	if not is_instance_valid(feed) or not feed.is_inside_tree() or not Motion.live(VinylSticker.PEEL):
		return
	var strip := feed.find_child("SpeedStrip", true, false) as Control
	if strip == null and not _start_was.has_area():
		return
	var sticker := RaidSticker.new(tr(START_DEFENSE), START_STICKER_STEP, RaidSticker.PINK).stamp_only()
	sticker.name = "StartPeel"
	add_child(sticker)
	# M14 12Q-RAID: it peels under the playout's page (over the city, under the feed and the
	# strip): at 1.6 / 2.0 the LIVE RAID FEED stands where START DEFENSE was, and the peel drew
	# over its first lines.
	move_child(sticker, page_root().get_index())
	sticker.size = sticker.custom_minimum_size
	if _start_was.has_area():
		# Parity fix (RAID-08): it peels off where it was pressed (the strip under the feed is
		# not laid out yet on the playout's first frame: the sticker sat over the MAP LEGEND).
		sticker.global_position = _start_was.get_center() - sticker.size * 0.5
	else:
		var box := strip.get_global_rect()
		sticker.global_position = Vector2(box.end.x - sticker.size.x, box.position.y - sticker.size.y * 0.85)
	sticker.peel()
	sticker.vinyl.motion_finished.connect(func(_kind: StringName) -> void: sticker.queue_free(), CONNECT_ONE_SHOT)

## M14 12Q-RAID: the scene's child that holds the top bar and the page (the peel goes under it).
func page_root() -> Control:
	var n: Node = _panel_host
	while n.get_parent() != self:
		n = n.get_parent()
	return n as Control


## Parity fix (RAID-08): START DEFENSE's rect (global) when it was pressed (empty when none).
var _start_was: Rect2 = Rect2()

## ANIM-R6 C10: what the playout opens on (grid points; emptied once it has opened there).
var _playout_open: PackedVector2Array = PackedVector2Array()


## ANIM-R6 C10: CORE and the Sites the raid's threats enter at, as grid points (the lot
## centres) on the playout's map; empty off the map.
func playout_frame_points(events: Array[Dictionary]) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var c := RunManager.campaign
	if c == null or city_overlay == null or not is_instance_valid(city_overlay):
		return pts
	var ids: Array[StringName] = [c.grid.home_site_id]
	for e in events:
		if String(e.get("type", "")) == "threat_enters":
			var sid := StringName(String(e.get("site", "")))
			if sid != &"" and not ids.has(sid):
				ids.append(sid)
	for id in ids:
		if city_overlay.has_site(id):
			pts.append(Vector2(city_overlay.lot_of(id)) + Vector2(0.5, 0.5))
	return pts


static func _centre_of(pts: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for p in pts:
		c += p
	return c / maxf(1.0, pts.size())


## ANIM-R5 P8: the playout's forecast stamp (null off the playout).
var _playout_stamp: ForecastStamp = null
## Its alpha while a node of the raid sits under it.
const STAMP_OVER_NODE_ALPHA := 0.3


## ANIM-R5 P8: the playout's forecast stamp goes see-through while any node of the raid is
## under it (the camera moved: the city redrew), and back when none is.
func _clear_stamp_of_nodes() -> void:
	if _playout_stamp == null or not is_instance_valid(_playout_stamp) or not _playout_stamp.is_inside_tree() \
			or city_overlay == null or not is_instance_valid(city_overlay):
		return
	_playout_stamp.modulate.a = STAMP_OVER_NODE_ALPHA if stamp_over_node(_playout_stamp, city_overlay) else 1.0


## True when a node icon of `overlay` sits under `stamp` (global px).
static func stamp_over_node(stamp: Control, overlay: CityMapOverlay) -> bool:
	var box := stamp.get_global_rect()
	var xf := overlay.get_global_transform()
	for n: Dictionary in overlay.nodes:
		var p := overlay.icon_at(n["id"])
		if p.x == INF:
			continue
		var r := overlay.icon_radius(n) * xf.get_scale().x
		if box.grow(r).has_point(xf * p):
			return true
	return false


## ANIM-R5 P2: the Heat band the Grid's corporate creep shows while a raid's playout holds
## the pre-raid look (-1: the campaign's).
var _creep_band: int = -1


## ANIM-R1 M2: bakes (ahead, off the main thread) the stretch of city the raid playout's
## camera can show for campaign `c`'s raid map: every node of it as the fight's focus at
## PLAYOUT_ZOOM, under influence `inf` (null: the city's current one).
func _prebake_playout(c: CampaignState, inf: Variant) -> void:
	if c == null or not is_inside_tree() or wireframe == null:
		return
	var nodes: Array = raid_graph({}, {}, c)["nodes"]
	var view := size / PLAYOUT_MIN_ZOOM
	var region := Rect2()
	var first := true
	for n: Dictionary in nodes:
		var at: Vector2 = n["at"]
		var w := NeonCity.world_of(at.x + 0.5, at.y + 0.5)
		var r := Rect2(w - PLAYOUT_ANCHOR * view, view)
		region = r if first else region.merge(r)
		first = false
	if not first:
		# ANIM-R5 P2: the post-raid look carries the raid's Heat band too (the playout holds the old).
		var creep := RunManager.campaign.heat_majors_crossed(RunManager.config()) / 3.0 if inf != null and RunManager.campaign != null else -1.0
		wireframe.city.prebake(region.grow(NeonCity.REGION_MARGIN), inf, false, creep)


## The raid playout's camera: zoom and where its focus sits on screen.
const PLAYOUT_ZOOM := 1.9
## ANIM-R2 R6: the RAID FEED log (it was 330x330, half the window beside the map).
const PLAYOUT_LOG_SIZE := RaidPlayoutPanel.LOG_SIZE
const PLAYOUT_ANCHOR := Vector2(0.36, 0.55)
## ANIM-R1 M4: the furthest out a framed fight goes (its guns and targets must all show).
const PLAYOUT_MIN_ZOOM := 1.2


## The playout's opening frame (S-RAID): CORE and the entries fitted into the fight area.
func _frame_playout_open() -> void:
	if panel_name != "raid_playout" or _playout_open.is_empty() or city_overlay == null or not is_instance_valid(city_overlay):
		return
	wireframe.frame_points(_playout_open, fight_area(_fight_area), playout_zoom(), playout_min_zoom())


## ANIM-R1 M4: frames a raid step's fight (`sites`: the guns firing and their targets, else
## the nodes hit, else where threats move or enter) at PLAYOUT_ZOOM, easing the camera there
## (it never cuts); returns the seconds the ease takes (the step's beats wait for it), 0
## when the frame does not change.
func _frame_fight(sites: Array[StringName], overlay: CityMapOverlay) -> float:
	if not is_instance_valid(overlay) or overlay != city_overlay or sites.is_empty():
		return 0.0
	var pts := PackedVector2Array()
	if not _playout_open.is_empty():
		# ANIM-R6 C10: the first framed step keeps CORE and the entries in its frame with its
		# fight (the raid opened on the far Site with CORE at the screen's edge).
		pts.append_array(_playout_open)
		_playout_open = PackedVector2Array()
	for id in sites:
		pts.append(Vector2(overlay.lot_of(id)) + Vector2(0.5, 0.5))
	return wireframe.frame_points(pts, fight_area(_fight_area), playout_zoom(), playout_min_zoom())


## The playout map's parts the fight frame keeps to: [the map's area, its key].
var _fight_area: Array = []


## ANIM-R1 M4: the free part of a playout map (screen px): its area right of its key's
## column (the key sits at the area's left), less a margin.
static func fight_area(parts: Array) -> Rect2:
	if parts.is_empty() or not is_instance_valid(parts[0]):
		return Rect2()
	var area := (parts[0] as Control).get_global_rect()
	if parts.size() > 1 and is_instance_valid(parts[1]) and (parts[1] as Control).is_visible_in_tree():
		var key := (parts[1] as Control).get_global_rect()
		var right := minf(area.end.x, key.end.x)
		area = Rect2(Vector2(right, area.position.y), Vector2(area.end.x - right, area.size.y))
	return area.grow(-LegendSpot.MARGIN * 2.0)


## ANIM-R1 M4: the top bar's HOME during a raid's playout: the value the hits shown so far
## leave (-1: the campaign's own).
var hud_home_shown: int = -1
## ANIM-R4 H11a: the top bar's HEAT and RAIDS during a raid's playout: what the feed has told
## so far (-1: the campaign's own). They change with the line that changes them: Heat with
## its "Heat +5: Collector reached CORE: 1 → 6." line, RAIDS up with a threshold's line that
## queues a raid; ANIM-R6 C11: RAIDS goes down with the verdict, its tag pulsing (the raid
## dealt with; with the "Raid over" line mid-feed it read as a raid lost).
var hud_heat_shown: int = -1
var hud_raids_shown: int = -1


## ANIM-R4 H11a: a raid event the feed has just told (RaidPlayoutPanel.event_shown).
func _on_raid_event_shown(e: Dictionary) -> void:
	_clear_stamp_of_nodes()
	match String(e.get("type", "")):
		"heat":
			if hud_heat_shown >= 0 and e.has("after"):
				hud_heat_shown = int(e["after"])
		"heat_threshold":
			if hud_raids_shown >= 0 and _threshold_raids(int(e.get("heat", 0))):
				hud_raids_shown += 1
		_:
			return
	_refresh_status()


## Whether the Heat threshold at `at` queues a raid.
static func _threshold_raids(at: int) -> bool:
	for t in RunManager.config().heat_thresholds:
		if t != null and t.heat == at:
			return t.event_raid != null
	return false


## ANIM-R1 M4: a hit on home: its red number flies from the node on the map into the top
## bar's HOME (`home_number_fly`), which then shows the lower value (the tag bumps and rolls).
## ANIM-R6 C2: a FlightFx flight (it was a tween of its own no press completed): it lands on
## HOME when it arrives or when a press completes it (MotionSkip), and HOME drops then.
func _fly_home_number(damage: int, site: StringName) -> void:
	var to := hud.stats.icon_point(StatIcon.HOME)
	if not Motion.live(&"home_number_fly") or city_overlay == null or not is_instance_valid(city_overlay) or to == Vector2.INF:
		_home_number_landed(damage)
		return
	var p := city_overlay.icon_at(site)
	if p.x == INF:
		_home_number_landed(damage)
		return
	# M14 12Q-ACCESS (L82): a hit while a number still flies joins it: one number, the sum (two
	# "-5" flights left the same node on the same frame, stacked on one spot); HOME drops by the
	# sum when it lands.
	if _home_flight != null and is_instance_valid(_home_flight) and not _home_flight.is_queued_for_deletion():
		_home_flight_damage += damage
		_home_flight.text = "-%d" % _home_flight_damage
		return
	var from := city_overlay.get_global_transform() * p
	var num := Label.new()
	num.name = "HomeHitNumber"
	num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	num.text = "-%d" % damage
	num.add_theme_font_override("font", Palette.display())
	num.add_theme_font_size_override("font_size", roundi(HOME_NUMBER_FONT * Settings.text_scale))
	num.add_theme_color_override("font_color", Palette.CELL_PINK)
	num.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	num.add_theme_constant_override("outline_size", 6)
	var sz := num.get_combined_minimum_size()
	# It leaves the node big (`home_number_fly`'s amplitude) and shrinks into HOME.
	num.scale = Vector2.ONE * Motion.amplitude(&"home_number_fly")
	_home_flight = num
	_home_flight_damage = damage
	var flown := FlightFx.fly_node(self, num, Rect2(from - sz * 0.5, sz), to, &"home_number_fly", "", 0.0, Rect2(), _home_flight_landed)
	if flown == null:
		_home_flight_landed()


## M14 12Q-ACCESS (L82): the home-hit number in flight (null: none) and the hits it carries.
var _home_flight: Label = null
var _home_flight_damage: int = 0


## M14 12Q-ACCESS (L82): the flying number has landed: HOME drops by every hit it carried.
func _home_flight_landed() -> void:
	var damage := _home_flight_damage
	_home_flight = null
	_home_flight_damage = 0
	_home_number_landed(damage)


## ANIM-R6 C2: a home-hit number has reached HOME (or a press completed its flight): HOME
## shows the value the hits shown so far leave.
func _home_number_landed(damage: int) -> void:
	if hud_home_shown >= 0:
		hud_home_shown = maxi(0, hud_home_shown - damage)
		_refresh_status()


## The flying home-hit number's lettering at text scale 1.0 (px).
const HOME_NUMBER_FONT := 30


## EV-02 hosts: leaving the raid report. A won raid owes the hub one RAID_WIN event (designer call, Q6):
## it opens on the event page, else the HQ shows.
func _leave_raid_report() -> void:
	if not RunManager.open_due_venue_event():
		show_hq()


func _after_playout() -> void:
	_playout_stamp = null
	hud_home_shown = -1
	hud_heat_shown = -1
	hud_raids_shown = -1
	# ANIM-R6 C2: a home-hit number still flying lands now (FlightFx).
	FlightFx.finish_all(self)
	wireframe.city.release_influence()
	if RunManager.campaign.is_over():
		show_end()
	else:
		show_raid_summary()


## ART-6 3A (ART_BIBLE v2 §4.8 "Raid report"): the raid report is the raiding corp's own
## AFTER-ACTION REPORT (corp paper, CLASSIFIED) with the Cell's pencil on it (circles, RIP,
## ticks) and CELL HOLDS slapped on top when the Cell survived (GDD 7.2); the raid's one
## verdict (RaidVerdict) still lands as its stamp on the table. Heat settles here.
const REPORT_TITLE := "AFTER-ACTION REPORT" # TR
const REPORT_OPERATION := "OPERATION: %s  //  TARGET: CELL NETWORK  //  OUTCOME: %s" # TR
## C9 (W3-RAID): the report's OUTCOME is the stamp's own word (RaidVerdict: CELL HOLDS, BREACHED,
## "1 DOWN, 1 TAKEN"), never the corp's FAILED / SUCCESS beside a CELL HOLDS stamp.
static func report_outcome_words(result: Dictionary) -> String:
	return RaidVerdict.of_result(result).replace(String.chr(10), ", ")
const REPORT_INTACT := "%d / %d INTACT" # TR
const REPORT_DAMAGED := "%d / %d" # TR
const REPORT_SCHEMATICS := "%d SCHEMATICS" # TR
const REPORT_DOWN_COST := "%s (%d SCHEMATICS)" # TR
const REPORT_HEAT := "%d > %d" # TR
const REPORT_NO_CHANGE := "%d > %d NO CHANGE" # TR
const REPORT_BACK := "BACK TO THE GRID" # TR
## The report's paper width (px at 1.0).
const REPORT_WIDTH := 400.0
## R8 (W3-RAID): the gap between the report's lines (px at 1.0).
const REPORT_LINE_SPACE := 3.0
## The Heat and the reward the last raid's feed told ([before, after], Schematics; -1 none).
var _raid_heat: Array[int] = []
var _raid_reward: int = -1


## Notes the Heat change and the reward a raid's events tell (the report prints them).
func _note_raid_outcome(events: Array[Dictionary]) -> void:
	_raid_heat = []
	_raid_reward = -1
	for e in events:
		match String(e.get("type", "")):
			"heat":
				if e.has("before") and e.has("after"):
					if _raid_heat.is_empty():
						_raid_heat = [int(e["before"]), int(e["after"])]
					else:
						_raid_heat[1] = int(e["after"])
			"raid_won":
				_raid_reward = int(e.get("schematics", 0))


func show_raid_summary() -> void:
	var c := RunManager.campaign
	var r := c.last_raid
	var outer := HBoxContainer.new()
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var table := Control.new()
	table.name = "WarTable"
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# ANIM-R4 H3: the report's stamp is the raid's one verdict, as the playout's stamp
	# resolved (it said BREACHED for a raid home never felt, beside HOLDS rows).
	# Parity RAID-12 (round 40): no result disc: the paper carries the numbers, CELL HOLDS the
	# verdict.
	outer.add_child(table)
	raid_legend = MapLegend.pin_key_line(table, c.corporation_id)  # B3: the key strip, folded to MAP KEY ([K] opens it)
	var skin := RaidSkin.of(c.corporation_id)
	var raid_key := StringName(String(r.get("raid_id", "")))
	var raid: RaidData = RunManager.lookup().get_content(raid_key) as RaidData if RunManager.lookup().has(raid_key) else null
	var raid_name := TextDb.t(raid, "display_name").to_upper() if raid != null else String(r.get("raid_id", "")).to_upper()
	var held := not bool(r.get("campaign_lost", false))  # D28: CELL HOLDS whenever Home survives
	var number := skin.order_number(StringName(String(r.get("raid_id", ""))), c.heat)
	var report := RaidPaper.new(c.corporation_id, tr(REPORT_TITLE), RaidPaper.STAMP_CLASSIFIED, number)
	report.name = "RaidReport"
	report.custom_minimum_size.x = REPORT_WIDTH * Settings.text_scale
	report.set_sub(tr(REPORT_OPERATION) % [raid_name, report_outcome_words(r)])
	# RAID-FIX B6: the verdict words on the paper take the raid's severity (the ink variant on paper).
	var report_tier := RaidOutcome.tier_of_dict(r, RunManager.config())
	report.sub_label.add_theme_color_override("font_color", RaidVerdict.ink_of_tier(report_tier, bool(r.get("campaign_lost", false))))
	var side := VBoxContainer.new()
	side.name = "ReportColumn"
	side.add_theme_constant_override("separation", 10)
	side.add_child(report)
	outer.add_child(side)
	var box := report.body
	# The result as the corp wrote it (H20: home, threats, then each node by name).
	var facts := VBoxContainer.new()
	facts.name = "RaidResult"
	facts.add_theme_constant_override("separation", roundi(REPORT_LINE_SPACE * Settings.text_scale))  # R8: more line space
	box.add_theme_constant_override("separation", roundi(REPORT_LINE_SPACE * Settings.text_scale))
	facts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(facts)
	report.body = facts
	var destroyed := int(r.get("threats_destroyed", 0))
	var sent := destroyed + int(r.get("threats_reached_home", 0))
	var units := report.add_row(tr("UNITS DEPLOYED / DESTROYED"), "%d / %d" % [maxi(sent, destroyed), destroyed], Palette.HARM_INK if destroyed > 0 else Palette.INK, "ReportUnits")
	_tip_label(units, tr("Threats your network destroyed."))
	if _raid_reward >= 0:
		report.add_row(tr("EQUIPMENT LOST TO HOSTILES"), tr(REPORT_SCHEMATICS) % _raid_reward, Palette.HARM_INK, "ReportReward")
	# RAID-VIS F3 (GDD 7.2): the consequences the rules left: the DOWN nodes with their repair cost, the TAKEN
	# Sites, and the new raid entry points (a TAKEN Site next to the territory). `RaidOutcome.aftermath`.
	var after := RaidOutcome.aftermath(c, RunManager.corporation.city_grid, RunManager.config(), RunManager.lookup())
	var reclaimed := PackedStringArray()
	for id in after["taken"]:
		reclaimed.append(site_name(id))
	reclaimed = dedupe_labels(reclaimed)
	if not reclaimed.is_empty():
		var rec := report.add_row(tr("SITES TAKEN"), "%d (%s)" % [after["taken"].size(), ", ".join(reclaimed).to_upper()], Palette.HARM_INK, "ReportReclaimed")
		_tip_label(rec, tr("TAKEN: the corporation took the Site back."))
	var down_names := PackedStringArray()
	for d in after["down"]:
		down_names.append(tr(REPORT_DOWN_COST) % [site_name(d["id"]).to_upper(), int(d["cost"])])
	down_names = dedupe_labels(down_names)
	if not down_names.is_empty():
		var dn := report.add_row(tr("NODES DOWN (REPAIR)"), ", ".join(down_names), Palette.HARM_INK, "ReportDown")
		_tip_label(dn, tr("DOWN: repair the node on the Grid. The cost is half its install cost."))
	var entry_names := PackedStringArray()
	for id in after["entries"]:
		entry_names.append(site_name(id).to_upper())
	entry_names = dedupe_labels(entry_names)
	if not entry_names.is_empty():
		var en := report.add_row(tr("NEW RAID ENTRY POINTS"), ", ".join(entry_names), Palette.HARM_INK, "ReportEntries")
		_tip_label(en, tr("A TAKEN Site next to your territory: the next raid can enter from it."))
	var hb := int(r.get("home_before", 0))
	var ha := int(r.get("home_after", 0))
	var home := report.add_row(tr("HOSTILE HOME SERVER"), (tr(REPORT_INTACT) % [ha, c.grid.home_max_integrity]) if ha >= hb else (tr(REPORT_DAMAGED) % [ha, c.grid.home_max_integrity]),
		Palette.HARM_INK if ha < hb else Palette.INK, "ReportHome")
	_tip_label(home, tr("Home server integrity before and after the raid."))
	if not _raid_heat.is_empty():
		var hv := report.add_row(tr("SUSPECT FILE (HEAT)"), (tr(REPORT_NO_CHANGE) if _raid_heat[0] == _raid_heat[1] else tr(REPORT_HEAT)) % [_raid_heat[0], _raid_heat[1]], Palette.INK, "ReportHeat")
		_tip_label(hv, tr("Heat settles here: what the raid changed."))
	report.body = box
	# Each node of the raid, by name: its integrity before and after and its outcome.
	var ids: Array = r.get("nodes", {}).keys()
	IdSort.sort_ids(ids)
	var row_labels := {}
	for id in ids:
		var lbl := site_name(StringName(String(id))).to_upper()
		row_labels[lbl] = int(row_labels.get(lbl, 0)) + 1
	for id in ids:
		var n: Dictionary = r["nodes"][id]
		var outcome := shown_outcome(String(n["outcome"]), StringName(String(id)) == c.grid.home_site_id, int(n["after"]))
		# ANIM-R5 P8: the name and its HP on one row (the name wraps instead).
		var node_row := HBoxContainer.new()
		node_row.name = "ReportRow_%s" % String(id)
		node_row.add_theme_constant_override("separation", 8)
		var node_name := Label.new()
		node_name.text = site_name(StringName(String(id))).to_upper()
		if int(row_labels[node_name.text]) > 1 and node_type_name(StringName(String(id))) != "":
			node_name.text += " (%s)" % node_type_name(StringName(String(id)))
		node_name.add_theme_font_override("font", Palette.paper())
		node_name.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
		node_name.add_theme_color_override("font_color", Palette.INK.lerp(Palette.PAPER, 0.3))
		node_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		node_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UiWrap.whole_words(node_name)
		node_row.add_child(node_name)
		var v := Label.new()
		v.name = "Value"
		v.text = "%d > %d %s" % [int(n["before"]), int(n["after"]), outcome_word(outcome)]
		v.add_theme_font_override("font", Palette.display())
		v.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.BODY))
		v.add_theme_color_override("font_color", Palette.INK if outcome == "holds" else Palette.HARM_INK)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_tip_label(v, tr("Integrity before and after, and whether the node held."))
		node_row.add_child(v)
		box.add_child(node_row)
	var back := RaidSticker.new(tr(REPORT_BACK), START_STICKER_STEP, RaidSticker.PINK)
	back.name = "ReportBack"
	back.pressed.connect(_leave_raid_report)
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	_add_tip(side, back, tr("Back to the HQ."))
	KeyBind.attach(side, back, KEY_B)  # F5 (PB-V2-005 B8): BACK TO THE GRID [B]
	# M14 12Q-RAID: the war table is the page's visible height (below), not the column's: MAP KEY,
	# pinned to its foot and the page's first focus, stays in view (at 2.0 the scroll followed it
	# down the column's foot and put the paper's letterhead under the top bar).
	table.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	outer.sort_children.connect(_report_exit_on_screen.bind(side, back, table))
	_set_panel(outer, "raid_summary")
	var g := raid_graph(r.get("nodes", {}), {})
	_mount_city_map(g["nodes"], g["edges"], CityMapOverlay.Look.ISOLATE, Vector2(0.36, 0.55))
	_mount_node_marks(RaidNodeMarks.of_raid(r.get("nodes", {}), c.grid.home_site_id))
	city_overlay.tag_rule = CityMapOverlay.TagRule.LIT  # B3 (D5): the outcome is on the node and the paper
	city_overlay.avoid_controls([side])
	city_overlay.packets = false  # ANIM-R5 P7: a report, not a live network (no packets loop)
	if held:
		# B3 (review Q7, bible 4.8): the result is CELL HOLDS slapped on the after-action paper
		# (a fixed fact: a sticker), not a banner over the map; it plays the result banner's
		# motion (`raid_result_banner`). ART-R1 3a: a sticker again (R8's pencil word is gone).
		var holds := RaidSticker.new(tr(RaidVerdict.CELL_HOLDS), HOLDS_STICKER_STEP, RaidSticker.YELLOW, -6.0).stamp_only()
		holds.name = "CellHolds"
		# On a pin over the paper (the paper's own child: it follows the paper as the page lays out).
		var pin := Control.new()
		pin.name = "HoldsPin"
		pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		report.add_child(pin)
		pin.add_child(holds)
		if Settings.text_scale < HOLDS_FOLD_SCALE:
			# PT-003 fix 7: the rows end far enough above the footer line for the sticker to stand clear of both.
			report.reserve_foot(holds.custom_minimum_size.y + 2.0 * HOLDS_CLEAR_PX + HOLDS_FOOT_PX * Settings.text_scale)
		pin.resized.connect(_place_holds.bind(holds, pin))
		report.sort_children.connect(_place_holds.bind(holds, pin))  # PT-003 fix 7: the rows settle after the sticker is first placed
		# G2R-5: at big text the page folds (its table rows run below the fold); the verdict then gets its
		# own room under the order line, at the paper's right, and the table rows fold below it.
		if Settings.text_scale >= HOLDS_FOLD_SCALE:
			var room := Control.new()
			room.name = "HoldsRoom"
			room.mouse_filter = Control.MOUSE_FILTER_IGNORE
			room.custom_minimum_size.y = holds.custom_minimum_size.y * HOLDS_ROOM_SHARE
			box.add_child(room)
			box.move_child(room, facts.get_index())
			room.item_rect_changed.connect(_place_holds.bind(holds, pin))
		_slap_holds.call_deferred(holds, pin)


## M14 12Q-RAID: BACK TO THE GRID stays on screen: when the report's page is taller than its
## room (text 2.0: the paper alone is ~640 px for ~600), it goes above the paper, right-aligned
## under the top bar, and the paper's foot scrolls (MORE BELOW); under it the focus on the exit
## scrolled the paper's letterhead under the top bar and still cut the sticker at the bottom.
## The war table (the map's key at its foot) is as tall as the page's room.
func _report_exit_on_screen(side: Control, back: Control, table: Control) -> void:
	if not is_instance_valid(back) or not is_instance_valid(table) or back.get_parent() != side:
		return
	var scroll := _panel_host.get_parent() as Control
	if scroll.size.y <= 1.0:
		return
	var margins := _panel_host.get_combined_minimum_size().y - (side.get_parent() as Control).get_combined_minimum_size().y
	var room := maxf(scroll.size.y - margins, 0.0)
	if not is_equal_approx(table.custom_minimum_size.y, room):
		table.custom_minimum_size.y = room
	# The page's least height (not its size: the host may not have grown yet when the page sorts).
	if back.get_index() != 0 and _panel_host.get_combined_minimum_size().y > scroll.size.y + 0.5:
		side.move_child(back, 0)


## ART-6 3A / B3 (Q7): CELL HOLDS slaps onto the after-action paper, over its lower left (the
## result banner's motion, RaidSticker.slap_result; at rest at once when motion doesn't play).
func _slap_holds(holds: RaidSticker, pin: Control) -> void:
	if not is_instance_valid(holds) or not is_instance_valid(pin):
		return
	_place_holds(holds, pin)
	holds.slap_result()


## B3 (Q7): CELL HOLDS at its spot on the paper's pin (local to the paper).
func _place_holds(holds: Control, pin: Control) -> void:
	if not is_instance_valid(holds) or not is_instance_valid(pin):
		return
	holds.size = holds.custom_minimum_size
	holds.pivot_offset = holds.size * 0.5
	# The whole paper (the pin is its content box, inside the paper's margins).
	var paper := pin.get_parent() as Control
	var whole := Rect2(-pin.position, paper.size) if paper != null else Rect2(Vector2.ZERO, pin.size)
	holds.position = holds_spot_clear(whole, holds.size, _text_rows(paper, pin, holds), _footer_top(paper, pin))
	var room := paper.find_child("HoldsRoom", true, false) as Control if paper != null else null
	if room != null and room.is_inside_tree() and room.size.y > 0.0:
		# The folded page: the verdict stands in its room (the paper's right, vertically centred on it).
		var at := paper.get_global_transform().affine_inverse() * room.get_global_transform().origin - pin.position
		holds.position = Vector2(whole.end.x - holds.size.x - Fx.sticker_margin() * 0.5, at.y + (room.size.y - holds.size.y) * 0.5)


## B3 (Q7): where CELL HOLDS stands on the after-action paper `paper` (any px) for a sticker
## of `size`: its centre at HOLDS_AT of the paper, kept on the paper.
static func holds_spot(paper: Rect2, size: Vector2) -> Vector2:
	var at := paper.position + paper.size * HOLDS_AT - size * 0.5
	return at.clamp(paper.position, (paper.end - size).max(paper.position))


## PT-003 fix 7: the pin-local rects of every shown text row on the paper `paper` (a label with words, outside the sticker `holds`).
func _text_rows(paper: Control, pin: Control, holds: Control) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if paper == null:
		return out
	var to_pin := pin.get_global_transform().affine_inverse()
	for n in paper.find_children("*", "Label", true, false):
		var l := n as Label
		if l.text.strip_edges() == "" or not l.is_visible_in_tree() or holds.is_ancestor_of(l):
			continue
		var g := l.get_global_rect()
		out.append(Rect2(to_pin * g.position, g.size))
	return out


## PT-003 fix 7: the pin-local top of the paper's footer meta line (drawn by the paper, not a Label); INF when none.
func _footer_top(paper: Control, pin: Control) -> float:
	if not paper is RaidPaper:
		return INF
	var g := paper.get_global_rect()
	return (pin.get_global_transform().affine_inverse() * Vector2(g.position.x, g.end.y - HOLDS_FOOT_PX * Settings.text_scale)).y


## PT-003 fix 7: `holds_spot`, moved down the least way that puts the sticker under every text row in `rows` and above the footer
## line at `foot_top` (same space as the paper; HOLDS_CLEAR_PX allows for the tilt). Where the gap is too small, the plain
## `holds_spot`.
static func holds_spot_clear(paper: Rect2, size: Vector2, rows: Array[Rect2], foot_top: float = INF) -> Vector2:
	var want := holds_spot(paper, size)
	var floor_y := paper.position.y
	for r in rows:
		floor_y = maxf(floor_y, r.end.y)
	var y_min := floor_y + HOLDS_CLEAR_PX
	var y_max := minf(paper.end.y - size.y, foot_top - size.y - HOLDS_CLEAR_PX)
	if y_min > y_max:
		return want
	return Vector2(want.x, clampf(want.y, y_min, y_max))


## PT-003 fix 7: the room CELL HOLDS keeps from every text row and the footer line (px; the tilt and the die-cut border).
const HOLDS_CLEAR_PX := 4.0
## The footer meta line's band at the paper's foot (px at 1.0; its redaction dashes above it are not text).
const HOLDS_FOOT_PX := 22.0

## Where CELL HOLDS sits on the report (share of the paper: over its lower left, under the rows and
## beside the CLASSIFIED stamp).
const HOLDS_AT := Vector2(0.27, 0.9)
## The CELL HOLDS sticker's lettering (px at 1.0).
const HOLDS_STICKER_STEP := UiTheme.DISPLAY
## G2R-5: from this text scale the report folds, and CELL HOLDS gets a room of this share of its height
## under the order line (the table rows fold below it).
const HOLDS_FOLD_SCALE := 1.8
## G2R-8: the raid result's Continue sticker lettering (the loot page's size, px at 1.0).
const RAID_CONTINUE_PX := 32
const HOLDS_ROOM_SHARE := 0.9

## ART-11 4D (ART_BIBLE v2 §4.8; refs `docs/art_reference/campaign_end/`): the campaign's end.
## Lost (the home server BREACHED, ruling 6.2): the winning corporation's ransomware lock over
## the city (RansomLock: its house style and verb, every node padlocked, the Cell's stickers
## curling and dropping off, a countdown to the wipe), then its audit dossier on the Cell.
## Won: the same dossier, the corporation's failure (AT LARGE). Headless (tests) goes straight
## to the dossier; reduce effects shows the lock's end state for its reading hold. The views
## only read and emit: NEW CAMPAIGN / MAIN MENU are this scene's calls (Signal Up, Call Down).
## The wireframe city's bake the lock waits for at most (frames) before it plays anyway, and
## the most stickers of the Armory the lock puts on the glass.
const END_LOCK_WAIT_FRAMES := 240
const END_LOCK_CARDS := 5
## The lock's camera on the network: close enough that its padlocks stand round the notice.
const END_LOCK_ZOOM := 1.9
## The prints' crop round the home server and round the network (share of the screen's height
## and the network's bounds' margin, px).
const END_PRINT_HOME_SHARE := 0.36
const END_PRINT_MARGIN := 60.0

## M14 parity END-05: the lock's camera fit: the screen margin the network keeps (px at 1.0)
## and the least zoom (the most is END_LOCK_ZOOM).
const END_LOCK_MARGIN := 40.0
const END_LOCK_ZOOM_MIN := 0.8

## M14 12Q-WORDS (L41): the campaign end's pages and the subtitle lines their band holds.
const END_PAGES: Array[String] = ["end_lock", "end"]
const END_SUBTITLE_LINES := 2

var end_lock: RansomLock = null
var _end_lock_frames: int = 0
var _end_lock_fitted: bool = false
## 12p: the dossier built in the lock's reading hold (held, unseen) until the cut shows it.
var _end_dossier: AuditDossier = null


func show_end() -> void:
	var c := RunManager.campaign
	var won := c.outcome == CampaignState.Outcome.WON
	if subtitle_strip != null and is_instance_valid(subtitle_strip):
		subtitle_strip.set_lines(END_SUBTITLE_LINES)  # before the line is paged for the band
	Dialogue.speak("win" if won else "loss", RC.Voice.DISPATCH, c.corporation_id, &"", c.campaign_seed)
	if c.outcome == CampaignState.Outcome.LOST and RansomLock.plays_now():
		_show_end_lock()
	elif DisplayServer.get_name() != "headless" and RansomLock.plays_now():
		_show_end_shot()
	else:
		show_dossier([] as Array[Dictionary])


## B5 (review Q8): a won or abandoned campaign's prints are shot from the unified city at its final state, as the
## lock's are (the network on the city, the camera fitted to it): EndShot reads the frame, the dossier follows.
func _show_end_shot() -> void:
	var c := RunManager.campaign
	var page := Control.new()
	page.name = "EndShotPage"
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_set_panel(page, "end_lock")
	var g := raid_graph(c.last_raid.get("nodes", {}), {})
	_mount_city_map(g["nodes"], g["edges"], CityMapOverlay.Look.ISOLATE, Vector2(0.5, 0.5), END_LOCK_ZOOM)
	city_overlay.packets = false
	_end_lock_frames = 0
	_end_lock_fitted = false
	var shot := EndShot.new(_end_lock_nodes, _end_shot_ready)
	add_child(shot)
	shot.taken.connect(func(img: Image, pts: Array) -> void:
		shot.queue_free()
		show_dossier(end_photos(img, pts)))


## B5 (Q8): the end shot may be taken once the city has baked and settled (or it waited long enough); no lock
## stands over it, so nothing to keep clear.
func _end_shot_ready() -> bool:
	_end_lock_frames += 1
	var city := wireframe.city
	var settled := city.showing_current_look() and city.camera_settled() and city.bake_fade >= 1.0
	return _end_lock_frames >= END_LOCK_WAIT_FRAMES or settled


## M14 FIX-2: the lock's own canvas layer (over the subtitles').
const END_LOCK_LAYER_NAME := "EndLockLayer"


## M14 FIX-2: `lock` goes, with its own layer.
func _free_end_lock(lock: RansomLock) -> void:
	var layer := lock.get_parent() as CanvasLayer
	if layer != null and layer.name == END_LOCK_LAYER_NAME:
		layer.queue_free()
	else:
		lock.queue_free()


## The lock's page: the city with the Cell's network, the lock over the whole screen.
func _show_end_lock() -> void:
	var c := RunManager.campaign
	var page := Control.new()
	page.name = "EndLockPage"
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_set_panel(page, "end_lock")
	var g := raid_graph(c.last_raid.get("nodes", {}), {})
	_mount_city_map(g["nodes"], g["edges"], CityMapOverlay.Look.ISOLATE, Vector2(0.5, 0.5), END_LOCK_ZOOM)
	city_overlay.packets = false
	if end_lock != null and is_instance_valid(end_lock):
		_free_end_lock(end_lock)
	end_lock = RansomLock.new()
	# M14 FIX-2: the lock takes the whole station, the subtitle band too: it stands on its own
	# layer just over the subtitles' (Dialogue), so DISPATCH's last line is read through the
	# takeover's glass (tinted, under the notice) and never drawn untinted over it.
	var layer := CanvasLayer.new()
	layer.name = END_LOCK_LAYER_NAME
	layer.layer = Dialogue.layer + 1
	add_child(layer)
	layer.add_child(end_lock)
	end_lock.nodes_provider = _end_lock_nodes
	end_lock.ready_check = _end_lock_ready
	end_lock.setup(c.corporation_id, TextDb.t(RunManager.corporation, "display_name"), c.grid.home_integrity, c.grid.home_max_integrity, end_stickers())
	end_lock.finished.connect(_on_end_lock_finished)
	end_lock.holding.connect(_on_end_lock_holding)
	_end_lock_frames = 0
	_end_lock_fitted = false


## Where every node of the Cell's network stands on screen now (global px), home flagged.
func _end_lock_nodes() -> Array:
	var out: Array = []
	if city_overlay == null or not is_instance_valid(city_overlay):
		return out
	var home := RunManager.campaign.grid.home_site_id if RunManager.campaign != null else &""
	var xf := city_overlay.get_global_transform()
	for n in city_overlay.nodes:
		var p := city_overlay.icon_pos(n)
		if p.x != INF:
			out.append({"at": xf * p, "home": n["id"] == home})
	return out


## The lock may play: the city has baked and settled (or it waited long enough). M14 parity
## END-05: once settled, the camera is fitted once so the network spreads over the screen round
## the notice (RansomLock.fit_zoom), then the city settles again.
func _end_lock_ready() -> bool:
	_end_lock_frames += 1
	var city := wireframe.city
	var settled := city.showing_current_look() and city.camera_settled() and city.bake_fade >= 1.0
	if settled and not _end_lock_fitted and _end_lock_frames < END_LOCK_WAIT_FRAMES:
		_end_lock_fitted = true
		var screen := get_global_rect()
		var margin := END_LOCK_MARGIN * Settings.text_scale
		var top := hud.get_global_rect().end.y if hud != null and is_instance_valid(hud) else screen.position.y
		var room := Rect2(screen.position.x, top, screen.size.x, screen.end.y - top).grow(-margin)
		var avoid := end_lock.notice_rect_on(screen).grow(RansomLock.LOCK_R * RansomLock.HOME_LOCK_SCALE * Settings.text_scale)
		var zoom := RansomLock.fit_zoom(_end_lock_nodes(), screen.get_center(), room, avoid, city.scale.x, END_LOCK_ZOOM_MIN, END_LOCK_ZOOM)
		if not is_equal_approx(zoom, city.scale.x):
			_frame_city(zoom, city_overlay.centre(), Vector2(0.5, 0.5))
			return false
	return _end_lock_frames >= END_LOCK_WAIT_FRAMES or settled


## 12p (ART-12 perf): the lock holds still at 00:00.00: the audit dossier is built now, behind
## it, unseen and still (`held`), so the cut shows it without a long frame.
func _on_end_lock_holding() -> void:
	if end_lock == null or not is_instance_valid(end_lock):
		return
	_end_dossier = _build_dossier(end_photos(end_lock.snapshot, end_lock.snapshot_points))
	_end_dossier.hold()
	TextDb.shown_as_given(_end_dossier)
	_panel_host.add_child(_end_dossier)


## The Cell's stickers on the glass when the lock takes it: the screen's title, the Armory's
## defence cards (up to END_LOCK_CARDS, in id order) and the Cell's name.
func end_stickers() -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"text": tr("CELL DEFENSE"), "fill": VinylSticker.Fill.YELLOW, "size": UiTheme.HEADING}]
	var c := RunManager.campaign
	var ids: Array[StringName] = []
	for a in c.armory:
		if not ids.has(a):
			ids.append(a)
	for site in c.grid.claimed_ids():
		for a in c.grid.assets_on(site):
			if not ids.has(a):
				ids.append(a)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for id in ids.slice(0, END_LOCK_CARDS):
		out.append({"asset": id, "text": TextDb.t(RunManager.lookup().get_content(id), "display_name").to_upper()})
	out.append({"text": "REBEL_CELL", "fill": VinylSticker.Fill.PINK, "size": UiTheme.TITLE})
	return out


func _on_end_lock_finished() -> void:
	if _end_dossier != null and is_instance_valid(_end_dossier):
		# 12p: the file built in the lock's hold shows now.
		var d := _end_dossier
		_end_dossier = null
		if end_lock != null and is_instance_valid(end_lock):
			_free_end_lock(end_lock)
		end_lock = null
		_set_panel(d, "end")
		d.release()
		return
	var photos := end_photos(end_lock.snapshot, end_lock.snapshot_points)
	if end_lock != null and is_instance_valid(end_lock):
		_free_end_lock(end_lock)
	end_lock = null
	show_dossier(photos)


## The dossier's prints (translated captions): crops of the screen as the lock took it (the
## home server, the whole network) when there is a picture, else drawn stand-ins; then the
## crew's most troublesome operative. A won campaign's first print is the corporation's boss.
func end_photos(shot: Image, points: Array) -> Array[Dictionary]:
	var c := RunManager.campaign
	var won := c.outcome == CampaignState.Outcome.WON
	var out: Array[Dictionary] = []
	var home_at := Vector2.INF
	var bounds := Rect2()
	for p: Dictionary in points:
		var at: Vector2 = p["at"]
		bounds = Rect2(at, Vector2.ZERO) if bounds.size == Vector2.ZERO and bounds.position == Vector2.ZERO else bounds.expand(at)
		if p.get("home", false):
			home_at = at
	var home_caption := tr("HOME SERVER - %d/%d") % [c.grid.home_integrity, c.grid.home_max_integrity]
	# END-06: the prints are of the city, never of the top bar over it.
	var city_top := hud.get_global_rect().end.y if hud != null and is_instance_valid(hud) else 0.0
	if won:
		var boss := RunManager.corporation.final_boss
		var boss_name := TextDb.t(boss, "display_name")
		out.append({"caption": tr("%s - OFFLINE") % boss_name, "subject": PortraitArt.enemy_subject(boss.id, boss_name, c.corporation_id, true)})
	elif shot != null and home_at != Vector2.INF:
		var side := shot.get_height() * END_PRINT_HOME_SHARE
		out.append({"caption": home_caption, "texture": _crop(shot, _below(Rect2(home_at - Vector2(side, side) * 0.5, Vector2(side, side)), city_top))})
	else:
		out.append({"caption": home_caption})
	if shot != null and not points.is_empty():  # B5 (Q8): a network of one node (the home server) is shot round it
		var r := bounds.grow(END_PRINT_MARGIN)
		var side := maxf(r.size.x, r.size.y)
		out.append({"caption": tr("NODES AT THE END"), "texture": _crop(shot, _below(Rect2(r.get_center() - Vector2(side, side) * 0.5, Vector2(side, side)), city_top))})
	else:
		out.append({"caption": tr("NODES AT THE END")})
	var best: OperativeState = null
	for o in c.roster:
		if best == null or o.runs_completed > best.runs_completed:
			best = o
	if best != null:
		out.append({"caption": "%s - %s" % [best.name, tr("AT LARGE") if best.alive else tr("DECEASED")], "subject": PortraitArt.operative_subject(best.class_id, best.id, best.name)})
	return out


## `r` moved down so its top is at `top` or below (END-06: a print's crop starts under the top bar).
static func _below(r: Rect2, top: float) -> Rect2:
	return Rect2(Vector2(r.position.x, maxf(r.position.y, top)), r.size)


## A square crop of `shot` (clamped to it) as a texture.
static func _crop(shot: Image, r: Rect2) -> Texture2D:
	var full := Rect2i(Vector2i.ZERO, shot.get_size())
	var want := Rect2i(r.position.floor(), r.size.floor()).intersection(full)
	if want.size.x <= 0 or want.size.y <= 0:
		return null
	return ImageTexture.create_from_image(shot.get_region(want))


## The audit dossier (AuditDossier) with `photos` as its prints (drawn stand-ins when empty).
func show_dossier(photos: Array[Dictionary]) -> void:
	_set_panel(_build_dossier(photos), "end")


## The audit dossier on the campaign's end, its buttons connected (not mounted).
func _build_dossier(photos: Array[Dictionary]) -> AuditDossier:
	var c := RunManager.campaign
	if photos.is_empty():
		photos = end_photos(null, [])
	var beats: Array[Dictionary] = []
	for b in CampaignRules.revealed_beats(c, RunManager.corporation):
		beats.append({"title": TextDb.t(b, "title"), "text": TextDb.t(b, "text")})
	var facts := DossierFacts.build(c, RunManager.corporation, RunManager.profile, RunManager.config(), site_name, _class_name,
		beats, RunManager.ice_cap(c.corporation_id))
	var d := AuditDossier.new(facts, photos)
	d.new_campaign_pressed.connect(_on_end_new_campaign)
	d.main_menu_pressed.connect(RunManager.go_to_title)
	return d


func _on_end_new_campaign() -> void:
	# M14 LEAK: the ended campaign's lines (its DISPATCH end line) end with it, not on the new
	# campaign page.
	Dialogue.clear()
	RunManager.campaign = null
	show_start()


## A class's display name (translated).
func _class_name(class_id: StringName) -> String:
	return TextDb.t(RunManager.lookup().get_content(class_id), "display_name")


# --- Helpers ----------------------------------------------------------------------------------

## Frames the ANIM-5 demos wait for the page to settle, and the most they wait for the
## city's bake before playing anyway.
const DEMO_SETTLE_FRAMES := 20
const DEMO_BAKE_FRAMES := 240


## ANIM-5 frame capture (dev shortcut, a demo campaign in its own slot): once the page and
## the city's bake have settled, plays motion `id` and prints the frame it starts on
## ("anim5: <id> starts on frame N") for tools/design_lab/frame_strip.py.
func _demo_anim(id: String) -> void:
	var tune_script: GDScript = load("res://scripts/ui/netrun_scene.gd")
	tune_script.demo_tune(OS.get_cmdline_user_args())
	var c := RunManager.campaign
	if id == "heat_pulse":
		DemoSetup.set_heat(c, DEMO_HEAT_FROM)
		show_hq()
	# ANIM-R6 C16: the waits are one-shot connections to the frame signal (a freed HQ drops
	# them), never an await a freed scene would resume on.
	_demo_wait(DEMO_SETTLE_FRAMES, _demo_settled.bind(id))


func _demo_settled(id: String) -> void:
	_demo_wait(DEMO_BAKE_FRAMES, _demo_play.bind(id), _demo_city_ready)


## The demo's city has baked, eased and faded in.
func _demo_city_ready() -> bool:
	var city := _demo_city()
	return city.showing_current_look() and city.camera_settled() and city.bake_fade >= 1.0


func _demo_city() -> NeonCity:
	return background.city if background.visible else wireframe.city


func _demo_play(id: String) -> void:
	var c := RunManager.campaign
	if id.begins_with("drag_"):
		_demo_drag(id)
		return
	print("anim5: %s starts on frame %d" % [id, Engine.get_frames_drawn()])
	match id:
		"site_select":
			select_site(stepped_site(1))
		"raid_playout":
			fight_raid()
		"asset_drop":
			if not c.armory.is_empty():
				deploy_asset(0, selected_site)
		"heat_pulse":
			DemoSetup.set_heat(c, DEMO_HEAT_TO)
			show_hq()
		"jack_in":
			RunManager.scene_switching_enabled = true
			var sites := RunManager.launchable_sites()
			var living := c.living_operatives()
			if not sites.is_empty() and not living.is_empty():
				launch(sites[0].id, living[0].id)
		"influence_spread":
			# A second Site cleared and claimed (a demo campaign): the tint spreads from it once
			# its new look has baked.
			var corp := RunManager.corporation
			for sd in RunManager.launchable_sites():
				if not c.grid.is_claimed(sd.id):
					CampaignRules.on_run_completed(c, corp, RunManager.config(), _demo_run(sd.id))
					CampaignRules.claim(c, corp, RunManager.config(), RunManager.lookup(), sd.id, &"firewall_relay")
					break
			_demo_city().sync_influence()
			_demo_wait(DEMO_BAKE_FRAMES, _demo_spread_seen, _demo_spreading)


func _demo_spreading() -> bool:
	return _demo_city().spreading()


func _demo_spread_seen() -> void:
	if _demo_spreading():
		print("anim5: influence_spread spreads from frame %d" % Engine.get_frames_drawn())


## ANIM-R6 C16: calls `then` after `frames` process frames, or sooner once `until` (when given)
## holds; by one-shot connections to the tree's frame signal, bound to this scene (a freed
## HQ drops them: an await resumed on a freed HQ logged "class instance is gone").
func _demo_wait(frames: int, then: Callable, until: Callable = Callable()) -> void:
	if not is_inside_tree():
		return
	get_tree().process_frame.connect(_demo_tick.bind(frames, then, until), CONNECT_ONE_SHOT)


func _demo_tick(left: int, then: Callable, until: Callable) -> void:
	if left <= 0 or (until.is_valid() and bool(until.call())):
		then.call()
		return
	_demo_wait(left - 1, then, until)


## ANIM-R6 C16: `--demo-campaign-end=won|lost`: the campaign's end page in context (a demo
## campaign in its own slot, its outcome set): WON / LOST, or -1 for another argument.
static func demo_end_of(arg: String) -> int:
	if not arg.begins_with(DEMO_END_FLAG):
		return -1
	match arg.trim_prefix(DEMO_END_FLAG):
		"won":
			return CampaignState.Outcome.WON
		"lost":
			return CampaignState.Outcome.LOST
	return -1


const DEMO_END_FLAG := "--demo-campaign-end="
## The HQ demos' campaign: its Schematics, the raid demos' Armory, and the Heat poster demo's
## Heat before and after its crossing.
const DEMO_SCHEMATICS := 100
const DEMO_ARMORY: Array[StringName] = [&"turret", &"ice_lock", &"decoy"]
const DEMO_HEAT_FROM := 20
const DEMO_HEAT_TO := 30


## ANIM-R6 C16: shows the campaign's end page on a fresh demo campaign with `outcome`.
func demo_campaign_end(outcome: int) -> void:
	RunManager.save_slot = "demo"
	new_campaign(1)
	DemoSetup.end_campaign(RunManager.campaign, outcome)
	show_end()


## ANIM-4 frame capture: frames a scripted pointer takes from the item to where it lets go,
## the frames it rests there first, the frames a page gets to lay out, and the arc of the
## pointer's path (px up at its middle).
const DEMO_DRAG_FRAMES := 18
const DEMO_DRAG_HOLD := 3
const DEMO_LAYOUT_FRAMES := 12
const DEMO_DRAG_ARC := 40.0
## Where the demo lets go: this far off the target's centre (px), at most this share of
## its size (so it stays inside).
const DEMO_RELEASE_OFFSET := Vector2(18, 12)
const DEMO_RELEASE_SHARE := 0.3


## ANIM-4 frame capture (a demo campaign in its own slot): picks an item up, carries it
## along a scripted pointer path and lets go: on a target that takes it (`drag_asset`,
## `drag_crew`, `drag_loadout`), on one that refuses it (`drag_asset_refuse`,
## `drag_crew_refuse`) or on nothing (`drag_crew_cancel`, `drag_loadout_cancel`). Prints
## "anim4: <id> starts on frame N" at the pick-up.
func _demo_drag(id: String) -> void:
	var c := RunManager.campaign
	var cfg := RunManager.config()
	var lookup := RunManager.lookup()
	if id.begins_with("drag_asset"):
		if id == "drag_asset_refuse":
			# The relay's second slot filled: the last asset has nowhere to go there.
			CampaignRules.deploy_asset(c, cfg, lookup, 0, selected_site)
		show_raid()
	elif id == "drag_crew_refuse":
		show_hq()
	elif id.begins_with("drag_crew"):
		RunManager.scene_switching_enabled = false  # the capture holds on the drop, not the jack
		var sites := RunManager.launchable_sites()
		if not sites.is_empty():
			selected_site = sites[0].id
		show_grid()
	elif id.begins_with("drag_loadout"):
		var op := c.living_operatives()[0]
		DemoSetup.set_rank(op, 3)  # ANIM-R6 B2: dev flag only; views never write state
		open_loadout(op)
	# ANIM-R6 C16: one-shot waits (see _demo_wait).
	_demo_wait(DEMO_LAYOUT_FRAMES, _demo_drag_pick.bind(id))


## The item picked up once the page has laid out (ANIM-4 capture; see _demo_drag).
func _demo_drag_pick(id: String) -> void:
	var c := RunManager.campaign
	var layer := drops
	var src: Control = null
	var target_id := ""
	var end := Vector2.INF
	if id.begins_with("drag_asset"):
		var cards := _panel.find_child("AssetCards", true, false)
		# The row's last card (RAID-FIX B3 added the HandEffect plate after the cards: not a drag source).
		for k in cards.get_children():
			if k is AssetCard:
				src = k as Control
		target_id = "node:%s" % (selected_site if id == "drag_asset_refuse" else c.grid.home_site_id)
	elif id == "drag_crew_refuse":
		src = _panel.find_child("Crew_%s" % c.living_operatives()[0].id, true, false) as Control
		target_id = "station:%s" % c.grid.claimed_ids()[c.grid.claimed_ids().size() - 1]
	elif id.begins_with("drag_crew"):
		# M14 12Q-RAID: the Grid's crew are the hand's polaroids now (the Site card's crew chips,
		# which this took, are gone: the capture carried nothing).
		src = _panel.find_child("Crew_%s" % c.living_operatives()[0].id, true, false) as Control
		target_id = "jack"
		if id == "drag_crew_cancel":
			end = Vector2(size.x * 0.3, size.y * 0.45)
	elif id.begins_with("drag_loadout"):
		var op := c.living_operatives()[0]
		var view := get_node("LoadoutView") as LoadoutView
		layer = view.drops
		var options := CampaignRules.ring_segment_options(op, RunManager.lookup().get_content(op.class_id) as ClassData)
		src = view.find_child("Swap_%s" % options[0], true, false) as Control if not options.is_empty() else null
		target_id = "ring:1"
		if id == "drag_loadout_cancel":
			end = (view._view as SpinnerView).window.get_global_rect().position + Vector2(40, 120)
	if src == null:
		print("anim4: %s has nothing to drag" % id)
		return
	var from := src.get_global_rect().get_center()
	layer.start_carry(src, false)
	layer.point_at(from)
	if end == Vector2.INF:
		# Let go a little off the target's centre (inside it), so the snap onto it shows.
		var r := layer.locate(layer.target(target_id))
		end = r.get_center() + DEMO_RELEASE_OFFSET.min(r.size * DEMO_RELEASE_SHARE)
	print("anim4: %s starts on frame %d" % [id, Engine.get_frames_drawn()])
	_demo_wait(0, _demo_drag_step.bind(id, layer, from, end, 0))


## One frame of the scripted pointer's path (step `i` of DEMO_DRAG_FRAMES), then the rest
## there, then the release.
func _demo_drag_step(id: String, layer: DropLayer, from: Vector2, end: Vector2, i: int) -> void:
	if not is_instance_valid(layer):
		return
	if i < DEMO_DRAG_FRAMES:
		var q := Tween.interpolate_value(0.0, 1.0, float(i + 1) / DEMO_DRAG_FRAMES, 1.0, Tween.TRANS_SINE, Tween.EASE_IN_OUT) as float
		layer.point_at(from.lerp(end, q) - Vector2(0, DEMO_DRAG_ARC * sin(PI * q)))
		_demo_wait(0, _demo_drag_step.bind(id, layer, from, end, i + 1))
		return
	_demo_wait(DEMO_DRAG_HOLD - 1, _demo_drag_release.bind(id, layer, end))


func _demo_drag_release(id: String, layer: DropLayer, end: Vector2) -> void:
	if not is_instance_valid(layer):
		return
	print("anim4: %s lets go on frame %d" % [id, Engine.get_frames_drawn()])
	layer.release_at(end)


func _still_active(projection: RaidResolver.RaidResult) -> int:
	return projection.taken.size()


func _demo_run(site_id: StringName) -> RunState:
	var r := RunState.new()
	r.site_id = site_id
	return r


func _exploit_names(c: CampaignState) -> String:
	var names := PackedStringArray()
	for e in c.exploits:
		names.append(exploit_name(e))
	return ", ".join(names) if not names.is_empty() else tr("none (%d needed for the breach)") % RunManager.config().min_exploits_for_breach


## An Exploit's name as the screens write it ("Intel"), translated.
static func exploit_name(type: int) -> String:
	return TranslationServer.translate(String(RC.ExploitType.keys()[type]).capitalize())


## The Armory's count as the HQ badge and the raid setup both write it ("ARMORY 3/6",
## H24 S14: the same words and meaning on both screens).
func armory_words() -> String:
	return tr("ARMORY %d/%d") % [RunManager.campaign.armory.size(), RunManager.config().armory_capacity]


## What the ARMORY count means (the HQ badge's and the raid setup's tooltip).
func armory_tip() -> String:
	var c := RunManager.campaign
	var cfg := RunManager.config()
	var what := tr("The Armory: defense assets banked from runs, deployed on your nodes in raid setup.") if not c.armory.is_empty() else tr("The Armory is empty: runs bank defense assets from their drops.")
	return tr("%s\nARMORY %d/%d: %d assets waiting in the Armory (not counting those deployed on your nodes) of the %d it holds.") % [what, c.armory.size(), cfg.armory_capacity, c.armory.size(), cfg.armory_capacity]


## The campaign's share code as a line (H24 S11: it read like debug output on the Pirate
## Radio note): the radio's tooltip and the Settings menu show it.
func campaign_code_line() -> String:
	return PauseMenu.code_line()


func _refresh_status() -> void:
	var c := RunManager.campaign
	if c == null:
		_status.text = tr("No campaign.")
		hud.hide_heat()
		return
	var cfg := RunManager.config()
	_status.text = "Heat %d/%d | Schematics %d | Home %d/%d | Exploits %d | Raids pending %d | ICE %d | %s" % [
		c.heat, cfg.heat_max, c.schematics, c.grid.home_integrity, c.grid.home_max_integrity,
		c.exploits.size(), c.pending_raids.size(), c.ice_level, "campaign over" if c.is_over() else "active"]
	if panel_name == "raid":
		# B3 (round 44 `raid_setup.png` / `topbar_by_page.png`): no resource bar on the raid setup:
		# YOUR NETWORK is its terminal for the Cell's state (Heat settles on the raid report).
		hud.hide_heat()
		hud.set_stats([], [])
		hud.loadout_button.visible = false
		hud.set_daemons([] as Array[StringName])
		return
	# HQ-B (Q1): Heat is the gauge in the bar's first slot (the HEAT stat tag gave it its place);
	# at the HQ it opens the Heat terminal (Scrub Heat).
	# The tide raid screen owns the numbers while it plays: the bar shows the same Heat, Schematics and HOME as its HUD at every beat.
	var tide: Dictionary = tide_flow.hud() if panel_name == "raid_tide" and tide_flow != null else {}
	var heat_now: int = int(tide["heat"]) if not tide.is_empty() else (c.heat if hud_heat_shown < 0 else hud_heat_shown)
	var schem_now: int = int(tide["schematics"]) if not tide.is_empty() else c.schematics
	var home_now: int = int(tide["home"]) if not tide.is_empty() else (c.grid.home_integrity if hud_home_shown < 0 else hud_home_shown)
	hud.set_heat(heat_now, cfg.heat_max, HeatRules.band_levels(c, cfg), panel_name in HEAT_BUTTON_PAGES, heat_tip())
	hud.heat_gauge.raid_next = RaidCountdown.describe(c, cfg) if panel_name in HEAT_BUTTON_PAGES else {}  # RAID-FIX C4
	# H24 S3: the tags' names are keys (translated where drawn); the tooltips translated here.
	hud.stats.snap_numbers = not tide.is_empty()  # the tide raid's strip shows these numbers without a roll: the bar must match it at every beat
	hud.set_stats([[TextDb.mark("SCHEMATICS"), str(schem_now), "", tr("Schematics: the campaign's currency. Recruit, claim and upgrade nodes, repair, scrub Heat, buy boosts and Profile unlocks.")],
		[TextDb.mark("HOME"), str(home_now), "/%d" % c.grid.home_max_integrity, tr("Home server integrity. At 0 the campaign is lost; raids that reach it take it down. Patch it at HQ.")],
		[TextDb.mark("EXPLOITS"), str(c.exploits.size()), "/%d" % cfg.min_exploits_for_breach, tr("Exploits found: %s. The breach on the corporation's core needs %d.") % [_exploit_names(c), cfg.min_exploits_for_breach]],
		[TextDb.mark("RAIDS"), str(c.pending_raids.size() if hud_raids_shown < 0 else hud_raids_shown), "", tr("Raids queued against your network. A raid leaves the queue at its aftermath, when it is dealt with. Set up the defense before the next run.")],
		[TextDb.mark("ICE"), str(c.ice_level), "", _ice_description(c.ice_level)],
		[TextDb.mark("CREW"), str(c.living_operatives().size()), "", tr("Living operatives in the Cell.")]],
		# H24 S16: whose numbers these are (a run adds its own group).
		[[0, tr("CAMPAIGN"), tr("The campaign's numbers: they stay between runs.")]])
	var op := selected_op()
	hud.loadout_button.visible = op != null
	hud.set_loadout_words(true)
	if op != null:
		hud.set_daemons(op.daemon_ids)


## HQ-B (Q1): the pages whose HEAT gauge is a button (it opens the Heat terminal with SCRUB
## HEAT); elsewhere in the scene it only shows.
const HEAT_BUTTON_PAGES: Array[String] = ["hq", "raid"]
## HQ-B: the Heat terminal dropped from the gauge (null when closed).
var heat_terminal: HeatTerminal = null


## HQ-B (Q1, `heat_indicator.jpg`): the HEAT gauge pressed (click, A, H or the pad's View):
## the Heat terminal drops from it, or folds back when it is open. SCRUB HEAT buys through
## the rules (`buy_heat_reduction`) and the terminal opens again on the new numbers.
func toggle_heat_terminal() -> void:
	if heat_terminal != null and is_instance_valid(heat_terminal):
		close_heat_terminal()
		return
	if RunManager.campaign == null or not panel_name in HEAT_BUTTON_PAGES:
		return
	heat_terminal = HeatTerminal.new(RunManager.campaign, RunManager.config(), false)
	heat_terminal.scrub_pressed.connect(_scrub_from_terminal)
	heat_terminal.closed.connect(close_heat_terminal)
	add_child(heat_terminal)
	TextDb.shown_as_given(heat_terminal)
	# Under the tag and the subtitles' band (a line spoken over it would cover its header).
	var tag := hud.heat_gauge.get_global_rect()
	tag.end.y = SubtitleStrip.top_below(tag.end.y)
	heat_terminal.drop_under(tag, get_global_rect())
	_heat_tag_foot = tag.end.y
	# 12Q-HQ (L43): the terminal ends over the hand and its tabs: its rows page (MORE) in that room.
	# Its MORE tab stands beside SCRUB HEAT (no row of its own: the rows keep the room).
	var heat_more := _page_tab(HEAT_TAB_NAME, tr("The Heat terminal's next page: the rest of its rows."), turn_heat_page)
	var heat_foot := HBoxContainer.new()
	heat_foot.name = "HeatFoot"
	heat_foot.add_theme_constant_override("separation", roundi(HqLayout.GAP))
	if heat_terminal.scrub != null:
		heat_terminal.body.remove_child(heat_terminal.scrub)
		heat_foot.add_child(heat_terminal.scrub)
	heat_foot.add_child(heat_more)
	heat_terminal.body.add_child(heat_foot)
	heat_page = 0
	_page_heat_terminal()
	if heat_terminal.scrub != null:
		heat_terminal.scrub.grab_focus.call_deferred()


## HQ-B: folds the Heat terminal away; focus goes back to the gauge.
func close_heat_terminal(refocus: bool = true) -> void:
	if heat_terminal != null and is_instance_valid(heat_terminal):
		heat_terminal.queue_free()
		if refocus and hud.heat_gauge.is_visible_in_tree() and hud.heat_gauge.focus_mode != Control.FOCUS_NONE:
			hud.heat_gauge.grab_focus.call_deferred()
	heat_terminal = null


## 12Q-HQ (L43): the Heat terminal's page shown, its page count and its MORE tab's name.
var heat_page: int = 0
var _heat_pages: int = 1
## 12Q-HQ: the foot of the gauge the Heat terminal drops from (global px).
var _heat_tag_foot: float = 0.0
const HEAT_TAB_NAME := "HeatMore"


## 12Q-HQ (L43): pages the Heat terminal's rows (IN FORCE, NEXT, SINKS) into the room between
## its top and the HQ hand's (the polaroids and the tabs stay clear); SCRUB HEAT is on every page.
func _page_heat_terminal() -> void:
	if heat_terminal == null or not is_instance_valid(heat_terminal) or _panel == null or _panel != hq_page:
		return
	var rows := heat_terminal.body.get_node_or_null("HeatRows") as VBoxContainer
	var tab := heat_terminal.body.find_child(HEAT_TAB_NAME, true, false) as MenuChip
	var hand := _panel.get_node_or_null("Hand") as Control
	var tabs := _panel.get_node_or_null("HandTabs") as Control
	if rows == null or tab == null or hand == null or tabs == null:
		return
	var foot := minf(hand.get_global_rect().position.y, tabs.get_global_rect().position.y) - HqLayout.GAP
	# Its top as it drops under the gauge (its own position settles a frame later).
	var room := foot - (_heat_tag_foot + HeatTerminal.GAP)
	var tab_h := 0.0  # beside SCRUB HEAT: no room of its own
	var r := CardPager.apply(heat_terminal, heat_terminal.get_combined_minimum_size().x, room, heat_page, tab, tab_h,
		tr(ORDER_MORE), tr(ORDER_BACK), rows)
	_heat_pages = int(r["pages"])
	heat_page = int(r["page"])


## 12Q-HQ: turns the Heat terminal to its next page; the tab keeps the focus.
func turn_heat_page() -> void:
	heat_page = (heat_page + 1) % maxi(_heat_pages, 1)
	_page_heat_terminal()
	var tab := heat_terminal.body.find_child(HEAT_TAB_NAME, true, false) as Control if heat_terminal != null and is_instance_valid(heat_terminal) else null
	if tab != null:
		tab.grab_focus.call_deferred()


func _scrub_from_terminal() -> void:
	close_heat_terminal()
	buy_heat_reduction()
	toggle_heat_terminal()


## What the Heat number means now: the next threshold and the rules the crossed ones added.
func heat_tip() -> String:
	var c := RunManager.campaign
	var cfg := RunManager.config()
	var next := -1
	var next_text := ""
	for t in cfg.heat_thresholds:
		if t != null and t.heat > c.heat and (next < 0 or t.heat < next):
			next = t.heat
			next_text = TextDb.t(t, "event_text")
	var lines := PackedStringArray()
	lines.append(tr("Heat %d of %d: how hard the corporation hunts the Cell.") % [c.heat, cfg.heat_max])
	if next >= 0:
		# C4 (PB-PT-003b): say what the threshold does, not only where it is.
		lines.append((tr("Next threshold at %d:") % next + "\n" + next_text) if next_text != "" else (tr("Next threshold at %d.") % next))  # the effect on its own line: a 56-column fold left "netrun." alone
	var mods := PackedStringArray()
	for m in HeatRules.active_modifiers(c, cfg):
		mods.append(_modifier_text(m))
	lines.append(tr("In force: %s.") % (", ".join(mods) if not mods.is_empty() else tr("nothing yet")))
	return "\n".join(lines)


## A rule modifier as words ("Raid strength +10%").
static func _modifier_text(m: RuleModifierData) -> String:
	# H24 S2: the sign from TextDb.signed (no "%+" in a translated line). HQ-B: one wording,
	# the Heat terminal's.
	return HeatTerminal.modifier_text(m)


## The operative VIEW LOADOUT and the Daemon tray show: the one picked on a dossier, else
## the first living operative (null when nobody is alive).
func selected_op() -> OperativeState:
	var c := RunManager.campaign
	if c == null:
		return null
	var living := c.living_operatives()
	for op in living:
		if op.id == selected_operative:
			return op
	# v2 port S7: the default runner is a ready operative (not on post, not wounded)
	var ready := CampaignRules.ready_operatives(c)
	if not ready.is_empty():
		return ready[0]
	return living[0] if not living.is_empty() else null


## A Site's name as the Grid shows it (the home server is CORE); never a raw id.
## A-085: `labels` listed once each, in order; a label that repeats reads "LABEL ×2" (two nodes share a name).
static func dedupe_labels(labels: Array) -> PackedStringArray:
	var order: Array[String] = []
	var count := {}
	for l in labels:
		var k := String(l)
		if not count.has(k):
			order.append(k)
		count[k] = int(count.get(k, 0)) + 1
	var out := PackedStringArray()
	for k in order:
		out.append(k if int(count[k]) == 1 else "%s ×%d" % [k, int(count[k])])
	return out


## A-085: the node's own display name (its installed type), "" when it has none or it equals the Site's name.
func node_type_name(site_id: StringName) -> String:
	var c := RunManager.campaign
	if c == null or c.grid == null:
		return ""
	var nd := RunManager.lookup().get_content(c.grid.node_type_of(site_id)) as NetworkNodeData
	var n := TextDb.t(nd, "display_name").to_upper() if nd != null else ""
	return "" if n == site_name(site_id).to_upper() else n


func site_name(site_id: StringName) -> String:
	if site_id == &"":
		return "-"
	var c := RunManager.campaign
	if c != null and c.grid != null and site_id == c.grid.home_site_id:
		return tr(HOME_LABEL)
	var sd := CampaignRules.site_data(RunManager.corporation, site_id) if RunManager.corporation != null else null
	return SiteText.tiered(sd, c.grid.home_site_id if c != null and c.grid != null else &"") if sd != null else String(site_id)


## A content id's display name (node types, assets, boosts) through TextDb (H21 #19), else
## the id.
func _display(id: StringName) -> String:
	var res := RunManager.lookup().get_content(id)
	return TextDb.t(res, "display_name") if res != null and "display_name" in res else String(id)


## Adds `control` to `parent` with a wrapped tooltip; returns it.
func _add_tip(parent: Node, control: Control, tip: String) -> Control:
	control.tooltip_text = UiTip.fold(tip)
	parent.add_child(control)
	return control


## ANIM-R1 M5: a territory change landed on the city: the counter it changes bumps (the
## CELL STATUS SITES badge on the HQ page).
func _on_territory_marked(_marks: Array) -> void:
	# HQ-B (Q1): CELL STATUS went; its SITES bump plays on the HEAT tag (the motion entry kept).
	var badge: Control = hud.heat_gauge if hud != null else null
	if badge != null and badge.is_visible_in_tree():
		Motion.pop(badge, &"sticky_bump")
	refresh_site_card()


## ANIM-R3 B6: the Grid's Site card rebuilt in place for the campaign as it is now (a claim
## seen on the map while the card still offered CLAIM); nothing off the Grid.
func refresh_site_card() -> void:
	if not panel_name in HQ_PAGES or _panel == null or RunManager.campaign == null:
		return
	var old := _panel.find_child("SelectedSite", true, false) as Control
	var site := CampaignRules.site_data(RunManager.corporation, selected_site)
	if old == null or site == null:
		return
	# Only when what the card shows changed (the city marks its territory on redraws too: a
	# rebuild for nothing re-laid the page, which redrew the city, which marked again...).
	var shows := [selected_site, int(RunManager.campaign.grid.status_of(selected_site))]
	if old.get_meta(&"shows", []) == shows:
		return
	var launchable := RunManager.launchable_sites()
	launchable.append_array(RunManager.patrol_sites())
	var card := _site_card(site, launchable, RunManager.campaign.living_operatives(), _node_choices())
	card.size_flags_horizontal = old.size_flags_horizontal
	card.size_flags_vertical = old.size_flags_vertical
	var parent := old.get_parent()
	var at := old.get_index()
	parent.remove_child(old)
	old.queue_free()
	parent.add_child(card)
	parent.move_child(card, at)
	card_page = 0  # 12Q-HQ: the new card opens on its first page
	TextDb.shown_as_given(card)
	# HQ-B: the verb slot follows (a claim seen on the map leaves no CLAIM sticker).
	var old_slot := _panel.get_node_or_null("VerbSlot") as Control
	if old_slot != null and panel_name == "hq":
		var slot := _verb_slot(site, launchable)
		var slot_at := old_slot.get_index()
		_panel.remove_child(old_slot)
		old_slot.queue_free()
		_panel.add_child(slot)
		_panel.move_child(slot, slot_at)
		TextDb.shown_as_given(slot)
		slot.minimum_size_changed.connect(_queue_place_hq)
		_place_hq()
		_link_hq_focus(_panel)


## Refusals, saves and unlocks the player must see (the log strip is optional): a toast.
func notify(text: String, warn: bool = false) -> void:
	ToastNote.show_on(self, text, warn)


func _report(events: Array[Dictionary]) -> void:
	if RunManager.campaign != null:
		CampaignRules.name_pending_raids(RunManager.campaign, RunManager.lookup(), events)
	for e in events:
		if e.has("text"):
			_log.append_text(String(e["text"]) + "\n")
			if String(e.get("type", "")) in TOAST_WARN_EVENTS:
				notify(String(e["text"]), true)
			elif String(e.get("type", "")) in TOAST_NEWS_EVENTS:
				notify(String(e["text"]))


## Jack-in prewarm (art/jackin-prewarm, B-083): while the HQ shows, the city's sea and land are built on worker threads and the
## netrun scene is loaded in the background, so the JACK IN that follows finds both ready. View-only: it reads the campaign's city
## seed and builds cached geometry; no game state, no randomness.
func _prewarm_for_jack_in() -> void:
	if not CityView3D.can_render():
		return
	CityPrewarm.start(CityView3D.CONFIG, CityPlan.current_seed(), CityView3D.OUTER_GROUND_BU)
	ScenePrewarm.request(get_tree(), RunManager.NETRUN_SCENE)


func _build_ui() -> void:
	background = CyberdeckBackground.new()
	background.city.territory_marked.connect(_on_territory_marked)
	add_child(background)
	wireframe = WireframeBackground.new()
	wireframe.city.territory_marked.connect(_on_territory_marked)
	wireframe.visible = false
	add_child(wireframe)
	scrim = UiScrimPools.attach_after(wireframe)
	# LOOK-TOOLBOX 12: wax never glows; the pencil casts its crisp under-shadow, no spill (AUDIT pencil 4)
	scrim.set_map_dim_source(hq_map_dim)  # B4 (D7): the HQ idle's map dim
	wireframe.city.far_lod_source = far_lod_rect  # M14 perf slice: full quality in the network rect
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE  # city map screens take clicks behind
	add_child(root)
	hud = HudBar.new()
	hud.loadout_pressed.connect(open_loadout)
	hud.daemons_pressed.connect(open_daemons)
	hud.heat_pressed.connect(toggle_heat_terminal)
	hud.menu_pressed.connect(open_settings)
	root.add_child(hud)
	UiScrimPools.mark_band(hud, SIDE_TOP)
	UiScrimPools.mark_panel(hud, false)
	_status = hud.label
	# The subtitles' own band under the top bar: no control and no stat tag under it (H21 #11).
	subtitle_strip = SubtitleStrip.new()
	root.add_child(subtitle_strip)
	var scroll := ScrollContainer.new()
	scroll.name = "PageScroll"
	scroll.follow_focus = true  # pad focus scrolls long lists (Grid Sites)
	# Never sideways: rows wrap (HFlowContainer) to the 1280-wide screen instead.
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	_panel_host = PanelContainer.new()
	# B5 (B1c follow-up 2): the kit's CRT glass behind the host (shown on glass pages), not the shared material.
	_panel_host.theme_type_variation = UiTheme.CRT_GLASS_PANEL
	_panel_glass = CrtTerminalPanel.behind(_panel_host)
	_panel_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(_panel_host)
	# B9: the New Campaign page's START, pinned under the page at big text (empty otherwise).
	_start_bar = HBoxContainer.new()
	_start_bar.name = "StartBar"
	_start_bar.alignment = BoxContainer.ALIGNMENT_END
	_start_bar.visible = false
	root.add_child(_start_bar)
	# Pad prompts in a row of their own under the page (H23 S11).
	pad_prompts = PadPrompts.new()
	root.add_child(pad_prompts)
	_log = RichTextLabel.new()
	_log.theme_type_variation = UiTheme.CRT_LOG_TEXT
	CrtTerminalPanel.behind(_log)
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.custom_minimum_size = Vector2(0, 96)
	root.add_child(_log)
	# Shown only when the player turns it on in Options.
	_log.visible = Settings.system_log
	Settings.changed.connect(func() -> void: _log.visible = Settings.system_log)
	# More below (the HQ's BLACK MARKET): a tag at the foot of the page while it scrolls on.
	more_hint = ScrollHint.new(scroll)
	# ANIM-R6 C15: the HQ page never ends in a half-cut row (at 1.6 the crew cards' Loadout
	# buttons were cut under MORE BELOW); worked out afresh for each page (_set_panel).
	add_child(more_hint)
	# ANIM-4: drag and drop over every page (targets pulse, the pad's reticle, flights).
	drops = DropLayer.new()
	_wire_drops(drops)
	add_child(drops)
	# ART-6 3A: the raid setup's drag in grease pencil (parked sticker, arrow, dock circle).
	var pencil := RaidDragPencil.new(drops)
	pencil.active = _raid_page_open
	pencil.forecast = if_placed_lines
	drops.add_child(pencil)


## B1a (review D19, section d): the HQ page's parts on the world: the work order's papers, the
## hand's tabs and cards and the card column's cards are panels (a pool and a drop shadow), the
## ON AIR line lies on a dark band at the foot, and the verb slot's pink sticker spills its pink.
func _mark_scrim(page: Control) -> void:
	for path in ["WorkOrder/WorkOrderPaper/WorkOrderBox", "Hand/HandCards", "CardColumn/CardMargin/CardStack"]:
		var box := page.get_node_or_null(path)
		if box != null:
			for k in box.get_children():
				if k is Control:
					UiScrimPools.mark_panel(k as Control)
	var tabs := page.get_node_or_null("HandTabs") as Control
	if tabs != null:
		UiScrimPools.mark_panel(tabs)
	var ticker := page.get_node_or_null("OnAir") as Control
	if ticker != null:
		UiScrimPools.mark_band(ticker, SIDE_BOTTOM)
	UiSpillShadows.mark_verb_stickers_in(page)


## ANIM-4: a drop layer's questions and intents come to this screen: whether a target
## takes an item (the rules, dry-run), what the item looks like, and the drop itself.
func _wire_drops(layer: DropLayer) -> void:
	layer.check = drop_error
	layer.ghost_maker = drop_ghost
	layer.dropped.connect(_on_dropped)
	layer.refused.connect(_on_refused)
	layer.carry_changed.connect(_on_carry_changed)


## Turns the buttons in `box` into "> ITEM" terminal menu lines.
func _as_menu(box: Control) -> void:
	for b in box.get_children():
		if b is Button:
			b.theme_type_variation = &"MenuItem"
			(b as Button).alignment = HORIZONTAL_ALIGNMENT_LEFT
	# ANIM-6: the highlight slides, the line types in, the caret blinks.
	MenuMotion.attach(box)


## A long line of prose that wraps to the panel width (profile, unlocks, records).
## ART-10 4C (v2 §2.10): a screen's title as a yellow vinyl sticker (never focused, no clicks).
func _title_sticker(word: String, key: String = "") -> VerbSticker:
	var s := VerbSticker.new(word, VerbSticker.Fill.YELLOW, TITLE_STICKER_PX, TITLE_STICKER_TILT, VerbSticker.title_art(key))
	s.pre_translated = true
	s.name = "TitleSticker"
	s.focus_mode = Control.FOCUS_NONE
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return s


func _para(text: String) -> Label:
	var l := _label(text)
	UiWrap.whole_words(l)  # ART-0 F (art pass W9F §4.3.3): whole words, never mid-word
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	return l


func _button(text: String, on_pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	if on_pressed.is_valid():  # BOT1 (2026-11-01): the DOSE row connects its own handlers; a null callable logged an error per build
		b.pressed.connect(on_pressed)
	return b


## Puts StatIcon `kind` before button `b`'s words (H21 #13: menus in words only); returns b.
func _icon(b: Button, kind: StringName) -> Button:
	IconMark.attach(b, kind)
	return b


# --- HQ-B (d): the verb slot -----------------------------------------------------------------

## HQ-B (d) (designer ruling Q11, final): the selected thing's verb for the one sticker slot,
## with its price (the rules' own numbers: the preview is the purchase): {"verb", "price",
## "word" (the sticker's word, a translation key), "tip"}. A node of the Cell's: REPAIR when
## DOWN, else UPGRADE while it can rise; CORE: PATCH while damaged (what the Schematics buy);
## a cleared Site of the Cell's to build on: CLAIM (the picked node type's install); a Site a
## run can start from: JACK IN. "" when the selection has no verb (the card says why).
func site_verb(site: SiteData, runnable: bool) -> Dictionary:
	var c := RunManager.campaign
	var cfg := RunManager.config()
	var lookup := RunManager.lookup()
	if site == null or c == null:
		return {"verb": ""}
	var sid := site.id
	if sid == c.grid.home_site_id:
		var points := patch_points()
		if points > 0:
			return {"verb": VERB_PATCH, "price": CampaignRules.home_repair_price(c, cfg, points), "points": points}
		return {"verb": ""}
	if c.grid.is_claimed(sid):
		if int(c.grid.site(sid).get("condition", 0)) == GridState.Condition.DOWN:
			return {"verb": VERB_REPAIR, "price": CampaignRules.repair_cost(c, cfg, lookup, sid)}
		var up := CampaignRules.upgrade_cost(c, cfg, sid)
		if c.grid.is_active_node(sid) and up >= 0:
			return {"verb": VERB_UPGRADE, "price": up}
	elif c.grid.is_cleared(sid) and site.claimable:
		var node := lookup.get_content(claim_choice()) as NetworkNodeData
		if node != null:
			return {"verb": VERB_CLAIM, "price": node.install_cost, "node": node.id}
	if runnable:
		return {"verb": VERB_JACK_IN, "price": -1}
	return {"verb": ""}


## The verbs (the stickers' words, translation keys).
const VERB_JACK_IN := "JACK IN" # TR
const VERB_CLAIM := "CLAIM" # TR
const VERB_REPAIR := "REPAIR" # TR
const VERB_UPGRADE := "UPGRADE" # TR
const VERB_PATCH := "PATCH" # TR
## The price tag's words (a translation key).
const PRICE_WORDS := "%d SCHEMATICS" # TR
## The node type CLAIM builds (picked on the card's tiles; kept across rebuilds).
var claim_pick: StringName = &""


## The node type CLAIM builds now: the one picked on the card if it can be built, else the
## first that can (id order, as `_node_choices`).
func claim_choice() -> StringName:
	var lookup := RunManager.lookup()
	var first: StringName = &""
	for node in _node_choices():
		if not CampaignRules.node_available(RunManager.profile, lookup, node):
			continue
		if node.id == claim_pick:
			return node.id
		if first == &"":
			first = node.id
	return first


## CORE's patch now: the integrity points the Schematics buy (all missing ones at most), the
## same count CampaignRules.repair_home restores.
func patch_points() -> int:
	var c := RunManager.campaign
	var cfg := RunManager.config()
	var missing := c.grid.home_max_integrity - c.grid.home_integrity
	var per := CampaignRules.home_repair_point_cost(c, cfg)
	return mini(missing, int(floor(c.schematics / maxf(0.0001, per))))


## HQ-B (d): picks node type `node_id` on the CLAIM card (the sticker's price follows).
func pick_claim(node_id: StringName) -> void:
	claim_pick = node_id
	_hq_focus = "NodeTile_%s" % node_id
	if panel_name in HQ_PAGES:
		wireframe.hold_camera()
	show_hq()


## HQ-B (d): presses the verb sticker's verb `v` on Site `sid` (the same calls the old
## buttons made).
func press_verb(v: Dictionary, sid: StringName) -> void:
	match String(v.get("verb", "")):
		VERB_CLAIM:
			claim(sid, StringName(String(v.get("node", ""))))
		VERB_REPAIR:
			repair(sid)
		VERB_UPGRADE:
			upgrade(sid)
		VERB_PATCH:
			repair_home()
		VERB_JACK_IN:
			var op := selected_op()
			if op != null:
				launch(sid, op.id)


# --- HQ-B (f): the story so far --------------------------------------------------------------

## HQ-B (f) (designer ruling Q8): the story beats this campaign's HQ has shown, per campaign
## (view memory, never game state): a beat revealed since (a run's end, a raid) is told as a
## corp-news toast when the HQ shows next; the story so far is the Codex's STORY section.
static var _beats_seen: Dictionary = {}
## The toast's words (a translation key).
const STORY_TOAST := "CORP NEWS // %s. The story so far is in the Codex (pause menu)." # TR


## HQ-B (f): toasts the beats revealed since the HQ last showed (none the first time a
## campaign's HQ shows: its beats so far are the Codex's). Returns the titles told.
func tell_new_beats() -> PackedStringArray:
	var told := PackedStringArray()
	var c := RunManager.campaign
	if c == null or RunManager.corporation == null:
		return told
	var key := "%s|%d" % [c.corporation_id, c.campaign_seed]
	var beats := CampaignRules.revealed_beats(c, RunManager.corporation)
	var seen: int = _beats_seen.get(key, beats.size())
	for i in range(mini(seen, beats.size()), beats.size()):
		var title := TextDb.t(beats[i], "title")
		told.append(title)
		corp_news(tr(STORY_TOAST) % title)
	_beats_seen[key] = beats.size()
	return told


## B4 (review D7, bible 4.13): shows `text` (translated) as the HQ page's corp-news holo toast
## at its foot (CorpNewsToast); off the HQ pages, the note toast as before.
func corp_news(text: String) -> void:
	var t := _panel.get_node_or_null(CorpNewsToast.NODE_NAME) as CorpNewsToast if _panel != null and is_instance_valid(_panel) else null
	if t == null:
		notify(text)
		return
	t.show_news(text)
	_place_corp_news()


## B4: the words the HQ shows for an intercepted raid warning ("INTERCEPTED // MERIDIAN: ...").
const INTERCEPTED := "INTERCEPTED  //  %s" # TR


## B4 (review D7: "move the corp-news ticker off the top"): a pending raid's warning at the HQ
## (the corporation's line, chosen as Dialogue.raid_warning chooses it) is intercepted corp news:
## the holo toast at the foot, not the subtitle band under the top bar. The line still goes to
## Dialogue's history and voice (`log_line`). Returns the words shown ("" with no line).
func intercept_raid_warning(raid_id: StringName) -> String:
	var c := RunManager.campaign
	var salt := c.raids_won + c.raids_lost
	var l := Dialogue.line("raid:%s" % raid_id, -1, c.corporation_id, &"", salt)
	if l == null:
		l = Dialogue.line("raid:any", -1, c.corporation_id, &"", salt)
	if l == null:
		return ""
	var text := Dialogue.voice_text(l)
	Dialogue.log_line(RC.Voice.CORPO, text, c.corporation_id)
	var shown := tr(INTERCEPTED) % text
	corp_news(shown)
	return shown


# --- HQ-B (g): the HQ idle's motion entries, re-pointed onto the new page ---------------------

## The Sites' statuses this campaign's HQ last showed (view memory, never game state).
static var _sites_seen: Dictionary = {}


## HQ-B (g) (ANIM-6 4.13 kept, binding: art restyles motion, never drops an entry): the old
## HQ's idle moves onto the new page's pieces: `hq_crt_hum` hums the selected Site's CRT card
## (the deck monitor went), `radio_type` types JACK IN's system word in on arrival (the radio
## is the ON AIR crawl now), `jack_ring_breathe` breathes the JACK IN sticker, `polaroid_tilt`
## tilts a hovered crew card (CrewHandCard), and `minimap_pulse` rings the Sites whose status
## changed since the HQ last showed on the minimap (the 2D mini-map went). Headless and under
## reduce effects each is its end state.
func _hq_idle() -> void:
	if _panel == null or not is_instance_valid(_panel):
		return
	var card := _panel.find_child("SelectedSite", true, false) as Control
	if card != null:
		CrtHum.attach(card)
	var jack := _panel.find_child("Launch", true, false) as Control
	if jack != null and jack.is_visible_in_tree():
		Motion.loop_pulse(jack, ^"scale", &"jack_ring_breathe")
	var word := _panel.find_child("SystemWord", true, false) as Label
	if word != null and entering:
		Typing.type_in(word, &"radio_type")
	var changed := changed_sites()
	if hq_minimap != null and is_instance_valid(hq_minimap) and not changed.is_empty():
		var points: Array[Vector2] = []
		for id in changed:
			if city_overlay != null and city_overlay.has_site(id):
				points.append(Vector2(city_overlay.lot_of(id)) + Vector2(0.5, 0.5))
		hq_minimap.pulse(points)


## HQ-B (g): the Sites whose status changed since this campaign's HQ last showed (none the
## first time), in the Grid's order; seen now.
func changed_sites() -> Array[StringName]:
	var out: Array[StringName] = []
	var c := RunManager.campaign
	if c == null or RunManager.corporation == null:
		return out
	var key := "%s|%d" % [c.corporation_id, c.campaign_seed]
	var now := {}
	for s in RunManager.corporation.city_grid.sites:
		if s != null:
			now[s.id] = int(c.grid.status_of(s.id))
	if _sites_seen.has(key):
		var was: Dictionary = _sites_seen[key]
		for s in RunManager.corporation.city_grid.sites:
			if s != null and was.has(s.id) and int(was[s.id]) != int(now[s.id]):
				out.append(s.id)
	_sites_seen[key] = now
	return out
