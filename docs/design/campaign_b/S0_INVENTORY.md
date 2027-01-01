# S0 inventory: dependency walk for the Campaign B port

Written 2026-11-14 by slice S0a (branch `port-b/s0a`, base `port-campaign-b` e57cc782). Read-only code walk; no rule code
changed. Method: every `class_name` of each group, plus its file paths, grepped over `scripts/`, `scenes/`, `tests/`,
`tools/` (not `tools/proto_web`), `content/`, `project.godot`. Evidence is `file:line` of the first hit. Counts are files.
Classes: KEEP, REPLACE-AT-S10, DELETE-AT-S10, KEEP-BUT-REWORK (stays, but names a replaced class or concept).

## 1. Corrections to PORT_SPEC section 2

1. **Old wheel is NOT free to delete.** The spec says delete `wheel_math`, `scripts/ui/wheel`, `content/rings`,
   `content/slices` "if S0 finds nothing else uses it". S0 finds users:
   - Schemas `WheelData`, `SliceData`, `RingSegmentData`, `WheelSlotData`, `InnerRingData` are fields of kept schemas:
     `scripts/data/class_data.gd:9` (`starting_wheel`), `enemy_data.gd:22` (`wheel`), `boss_phase_data.gd:13`,
     `rank_reward_data.gd:9,13`, `glyph_table_data.gd:90`, `campaign_config_data.gd:64` (`shop_slices`).
   - Content: `content/enemies` (58 files) and `content/classes` (9) reference `wheel_data.gd` / `wheel_slot_data.gd` /
     `content/slices/*`; `content/config/campaign_config.tres:3` references `content/slices/shim_10.tres`.
   - Code: `run_manager.gd:873`, `netrun_session.gd:1460,1479`, `rebel_cell_builder.gd:103-105`, `hq_scene.gd:1008`,
     `ui/kit/{codex:81, loadout_view:14, spinner_mini:225, spinner_view:23,44, slice_icon:5}`, `netrun_scene.gd:2831,4036`.
   - `scripts/ui/wheel/`: `WheelGlyphs` is used by `ui/fx/card_face.gd:303`, `ui/kit/hud_skin.gd:143`, `ui/kit/slice_icon.gd:5`;
     `WheelFace.cap_height` by `ui/kit/send_it_sticker.gd:262`; `RingMods` only in a comment (`palette.gd:686`).
   - Only `WheelMath` is an orphan: referenced by `wheel_data.gd:34,38`, `firmware_data.gd:19` and a comment in
     `campaign_config_data.gd:133`. No test names it.
   Verdict: wheel math, wheel data and the wheel UI go together with ClassData / EnemyData / BossPhaseData /
   RankRewardData / GlyphTableData being reworked or cut. This needs a designer-level scoping call (Q1).
2. **Firmware and daemons are referenced by kept event content.** 9 `content/events/ev_*.tres` load firmware
   (`ev_burner_vendor.tres:6`, `ev_firmware_vendor.tres:5`, ...) and 22 load daemons (`ev_daemon_broker.tres:6`, ...). Also
   kept UI kit: `codex.gd:91-94`, `face_text.gd:31`, `outcome_row.gd:96-98`, `daemon_row.gd:43`, `daemon_sigil.gd:3`,
   `daemon_tray.gd:92`, `node_page.gd`, `moves_netrun.gd`; state: `operative_state.gd`, `run_state.gd`; builder
   `rebel_cell_builder.gd:148`; tools `content_gen/gen_*.py`, `design_lab/daemon_concepts.gd`, `visual_qa/review_pack.gd:1579`.
   Deleting `content/firmware` / `content/daemons` forces an event-content pass (swap rewards to implants / uniques) in S10 or earlier.
3. **`bloom_rules` was not "only the Tide".** `BloomRules` / `BloomState` are the Solace street Bloom: used by
   `netrun_session.gd:85-87` (replaced), `city3d/bloom_look.gd:4` (look only), `ui/street_route_view.gd:208`,
   `ui/hq_run/hq_run_view.gd:174`, `state/run_theme_state.gd:9`; the Tide campaign reads it too
   (`solace_tide_campaign.gd`). Classify KEEP-BUT-REWORK for the look hooks; the rules go with the netrun session. Q2.
4. **`MapGraph` is kept.** Spec lists "old map generators". `MapGenerator` (+ `MapV2`, used only by it and
   `tests/unit/test_rg01_run_graph_v2.gd`) is used only by `netrun_session.gd:85` and `tools/art_pipeline/hq_run/hq_run_lab.gd:131`
   (replaced). But `MapGraph` is the data model of the HQ ladders and run view: `solace_hq_graph.gd:3`, `halcyon_hq_graph.gd:4`,
   `exploit_building_graph.gd:3`, `hq_compound_layout.gd:15`, `city3d/hq_compound_stage.gd:66`, `state/hq_strike_state.gd:14`,
   `state/run_state.gd:24`, `state/netrun_art_export.gd:190`, `ui/hq_run/hq_run_view.gd:87`, `ui/kit/netrun_map_view.gd:16`.
   `MapEditRules` is used via `netrun_session.gd` and `data/map_edit_data.gd:3` (event map edits).
5. **Name collision:** spec 4.1 puts the new raid resolver at `core/raid_resolver.gd`, but that file and `class_name RaidResolver`
   exist (668 lines, the v0.9 node-defense resolver, used by `run_manager.gd:482 project_raid`, `campaign_rules.gd:1232`,
   `ui/hq_scene.gd:1996`, `ui/kit/raid_*` widgets, `netrun_scene.gd:5871`, 28 tests). It is NOT the Tide resolver (that is
   `solace_tide_rules.gd`). Either the new one gets another name (`raid_round_resolver.gd`) or the old one is deleted first. Q3.
   `heat_rules.gd`, `campaign_state.gd`, `operative_state.gd` also exist (spec says "reworked": consistent). All other 4.1
   file names are free.
6. **Omitted from the Replaced list:** `scenes/waves/waves_scene.tscn` (+ `RunManager.WAVES_SCENE`, `run_manager.gd:25`),
   `scripts/data/waves_*` (7 schemas), `scripts/core/netrun_waves.gd`, `scripts/ui/kit/moves_fight.gd`, `moves_tide.gd`,
   `content/classes/breaker_v2.tres`, `content/config/waves_config.tres`, `waves_look.tres`, `tide_look.tres`,
   `scripts/data/tide_look_data.gd`, `scripts/core/solace_raid_rules.gd`, `raid_countdown.gd` (read Tide state:
   `raid_countdown.gd:20,25`), `raid_outcome.gd:28`.
7. **Neither list names the seam files**, which hold most references: `scripts/core/netrun_session.gd` (2786 lines),
   `scripts/ui/netrun_scene.gd` (7194), `scripts/ui/hq_scene.gd` (8287), `scripts/core/campaign_rules.gd` (1302),
   `scripts/data/campaign_config_data.gd`. All KEEP-BUT-REWORK (netrun_session is REPLACE-AT-S10 by `street_session`).
8. **Kept list is right** for `id_sort` (0 refs to replaced), `scripts/netrun_art` (0 of 32 files), `scripts/city3d` (2 of 69 files),
   autoloads (1 of 9), UI kit (21 of 249 files; listed in section 3). Kept tools: `bot` and `playtest` harnesses are NOT clean
   (section 4).

## 2. Per-path classification

| Path (spec section 2) | Referenced by (outside the group) | Class |
|---|---|---|
| `scripts/core/waves_*` (11) + `netrun_waves.gd` | `netrun_session.gd:32`, `campaign_rules.gd:1055`, `ui/netrun_scene.gd:414`, `ui/kit/{deck_view:15, loadout_view:19, moves_fight:3, moves_netrun:154}`, `data/campaign_config_data.gd:1200`, `state/operative_state.gd:24`; tools: `bot/*` (7), `playtest` (3), `design_lab/{motion_lab:575, waves_lab:28}`, `quiz/capture_quiz_runner.gd:294`, `waves_bot_measure.gd`; 45 tests | DELETE-AT-S10 (after the seam is cut) |
| `scripts/state/waves_*` (4) | `ui/kit/moves_fight.gd:38`; tools `bot/framework/bot_host.gd:341`, `playtest/{moves_walk:270, steps/v2_steps:126}`, `quiz`; 12 tests | DELETE-AT-S10 |
| `scripts/ui/waves/*`, `waves_scene.gd`, `scenes/waves/` | `autoload/run_manager.gd:25`, `data/ui_motion_data.gd:168`, `ui/hq_scene.gd:2458`, `ui/kit/{deck_view:346, game_moves:20, moves_fight:5, moves_netrun:157}`, `netrun_scene.gd:883`; tools `playtest/{click_coverage:10, click_probe:9, steps/v2_steps:15}`, `bot_host.gd:303`, `design_lab`; 20 tests | DELETE-AT-S10 |
| `scripts/data/waves_*` (7), `content/waves` (29 files), `content/config/waves_{config,look}.tres`, `content/classes/breaker_v2.tres` | `core/netrun_session.gd:35`, `state/operative_state.gd:23`, `ui/kit/loadout_view.gd:77`, `netrun_scene.gd:3850`; `tools/schema_smoke_checks.gd:1356`; 13 tests | DELETE-AT-S10 (edit smoke checks) |
| `scripts/core/solace_tide_*` (5), `state/solace_tide_state.gd` | `autoload/run_manager.gd:498`, `core/{campaign_rules:54, heat_rules:8, netrun_session:86, raid_countdown:20,25, raid_outcome:28, solace_raid_rules:4}`, `data/{campaign_config_data:317, corporation_data:24}`, `state/solace_campaign_theme.gd:6`, `ui/hq_scene.gd:265`, `ui/kit/{moves_hq:232, moves_tide:71}`; tools `bot/*` (12), `playtest`, `raid_tide`; 22 + 16 tests | DELETE-AT-S10; `heat_rules`, `campaign_rules`, `corporation_data.raid_model` KEEP-BUT-REWORK |
| Tide raid UI `scripts/ui/raid/*` (6) | `ui/hq_scene.gd:277`, `ui/kit/game_moves.gd:52`, `moves_tide.gd:3`, `netrun_scene.gd:1945`; tools `bot/workers/raid_*` (13), `playtest`, `quiz`, `raid_tide`; 10 tests | DELETE-AT-S10 |
| `bloom_rules`, `bloom_state` | see correction 3; tests `test_bloom_{look,rules,wiring}` | REPLACE-AT-S10 (rules); KEEP-BUT-REWORK (`bloom_look.gd`, `run_theme_state.gd`, route / HQ-run look hooks) |
| `content/firmware` (18), `content/daemons` (24), `firmware_data`, `daemon_data` | correction 2 | REPLACE-AT-S10 after events are reworked |
| `MapGenerator`, `MapV2` | `netrun_session.gd:85`, `hq_run_lab.gd:131`; tests `test_map_generator`, `test_rg0{1-4}_*`, `test_hq_run_city` ... (13) | REPLACE-AT-S10 |
| `MapGraph`, `MapEditRules` | correction 4 | KEEP (MapGraph); KEEP-BUT-REWORK (MapEditRules) |
| `wheel_math`, `ui/wheel`, `content/rings` (4 + segments), `content/slices`, 5 wheel schemas | correction 1 | KEEP-BUT-REWORK until Q1 is ruled; `wheel_math` DELETE-AT-S10 with `wheel_data` |
| `core/raid_resolver.gd` (old node raid) | correction 5 | KEEP-BUT-REWORK (or DELETE-AT-S10) |
| Autoloads `RngService`, `SaveService`, `ContentRegistry`, `RunManager`, `SignalBus` | section 5 | KEEP; `RunManager` KEEP-BUT-REWORK (`WAVES_SCENE:25`, `COMBAT_SCENE:24` points at a scene that does not exist, `fight_tide_raid:~498`, `project_raid:482`) |
| `id_sort` | 61 scripts, 19 tests, 12 tools | KEEP |
| UI kit `scripts/ui/kit` | 21 files touch replaced classes (section 3) | KEEP; those 21 are KEEP-BUT-REWORK |
| `scripts/city3d` | `bloom_look.gd` (Bloom), `hq_compound_stage.gd:66` (MapGraph type) | KEEP; 2 files rework |
| `scripts/netrun_art` | none | KEEP |
| `street_route_*`, `street_room_kit`, `route_rig` | `street_route_view.gd:208` (BloomState look) | KEEP (1 hook) |
| HQ scenes `scenes/hq`, `ui/hq_scene.gd`, `ui/hq_run/*` | `hq_scene.gd`: WavesHand:2458, SolaceTideCampaign:265, TideRaidFlow:277, RingSegmentData:1008; `hq_run_view.gd:174` | KEEP-BUT-REWORK |
| `scenes/netrun_map/netrun_scene.tscn` + `ui/netrun_scene.gd` | most replaced classes (section 1 item 7) | KEEP-BUT-REWORK (the screen host; seam) |
| Test tooling (`run_tests.py`, `precommit.sh`, `run_windowed.py`, playtest harness) | `select_tests.py` names WheelMath; `playtest/*` names Waves / Tide | KEEP; playtest steps KEEP-BUT-REWORK |

## 3. UI kit files that name replaced classes (KEEP-BUT-REWORK)

`codex`, `daemon_row`, `daemon_sigil`, `daemon_tray`, `deck_view`, `face_text`, `game_moves`, `hq_ladder_words`, `hud_skin`,
`loadout_view`, `moves_fight`, `moves_hq`, `moves_netrun`, `moves_tide`, `netrun_map_view`, `outcome_row`, `palette` (comment),
`send_it_sticker`, `slice_icon`, `spinner_mini`, `spinner_view`. Plus `ui/fx/card_face.gd` (WheelGlyphs). `moves_fight` and
`moves_tide` are the GameMoves surface of the replaced fights: replaced by a `moves_takeover` / `moves_raid` pair (S8).

## 4. Tests

`tests/test_manifest.json` lists 362 scripts. **22 scripts are Waves / Tide only; delete at S10** (tier in brackets):
`test_solace_tide_{campaign,parity,rules,tally,v2,v2_parity}` [fast], `test_tide_fx_seam`, `test_tide_raid_flow`,
`test_tide_raid_screen` [fast], `test_v2_netrun_waves` [fast], `test_waves_{bot,cards,core,golden,lab_flow,lethal_all_lose,
rewards,session,tiers,v1b_fight,v1k_set_landings}` [fast], `test_waves_bot_bands` [full]. Also helpers `waves_bot_runner.gd`,
`waves_netrun_driver.gd`, `combat_fixture.gd` (old wheel content).

**44 further scripts reference Waves / Tide classes and need a rework or partial delete at S10** (decide per script then):
campaign_flow, m3_answers, netrun_extras, netrun_scene, abandon_quit, art_w1_tokens, bloom_rules, corp_theme_state,
ev02_event_hosts, event_schema_ev01, exploit_building_run, f1_r12, f2_pb004_screens, f3_fight, f5_fight_keys, ga1_game_moves,
halcyon_hq_eye, hq_ladder_run, hq_ladder_ui, i1_clicks, mo1_fight_motion, mo3_hit_readability, names_pass, p1_package1,
p2_wild_ghost_flow, playtest_bridge, r1_fight_lineups, r1_halcyon_hibernates, r3_elite_guard, ra1_story_raid, rd1_raid_levers,
s7_hq_loop, s7_hq_rules, t2_save_resume, v1c_shell, v1d_bugs, v1e_raid, v1g_midrun_raid, v1h_bugs, v1i_bugs, v1j_r11,
v2_netrun_flow, v2_netrun_replay, w3_route.

Other tests tied to replaced content: `test_bloom_{look,rules,wiring}`, `test_map_generator`, `test_rg01..04_*`, `test_ring_segments`,
`test_slice_riders_data`, `test_amount_modes_content`, `test_content_registry`, `test_art1_glyphs`, `test_rg03_workshop`. The
`test_proto_{slice,lanewheel,hybrid}_*` scripts test `tools/proto_*` prototypes, not the game: not in the spec; Q4.

Tools naming Waves / Tide (rework or delete with them): `tools/bot` (22 files: framework, managers, `fight_*`, `raid_*` workers),
`tools/playtest` (`click_coverage`, `click_probe`, `moves_walk`, `steps/v2_steps`), `tools/design_lab` (`waves_lab`, `motion_lab`,
`daemon_concepts`), `tools/quiz/capture_quiz_runner.gd`, `tools/raid_tide/tide_ui_capture.gd`, `tools/waves_bot_measure.gd`,
`tools/schema_smoke_checks.gd` (Waves, Tide look, Firmware, Daemon checks), `tools/content_gen` (4 scripts).

## 5. Autoload API the new core needs (current state)

| Autoload | API in use today | Gap for the port |
|---|---|---|
| `RngService` | `seed_campaign`, `get_stream(name)`, `get/set_stream_state`, `to_dict/from_dict`, static `derive_seed`, `make_stream`; wraps `RngStreams` (Godot `RandomNumberGenerator`, streams `map, combat, rewards, events, raids`) | Godot PCG, not mulberry32: `ProtoRng` is new (S2). `STREAM_NAMES` must gain the prototype's ten streams (`rng.json`); state saved. Spec 5.1. |
| `SaveService` | `SAVE_VERSION = 5`, `save_dict`, `load_dict` (migrates, returns `{}` + `last_error`), `register_migration`, `migrate`, `campaign_path`, `list_campaign_slots`, `delete_save` | Bump to 6 with no migration (old campaigns refused). `RunManager.OLD_SAVE_ERROR` (run_manager) already holds an old-save message to reuse. |
| `ContentRegistry` | `scan_directory` (recurses all of `res://content`), `register`, `get_content`, `has_content`, `all_ids`, `validate`, `config` (`campaign_config.tres`) | New `content/b/` is scanned automatically: ids must not collide with the 71 old cards, 58 enemies etc. (duplicate-id error). Generated config resources must be reachable. |
| `RunManager` | `new_campaign`, `start_run`, `go_to_waves_fight`, `leave_waves_fight`, `fight_raid`, `fight_tide_raid`, `project_raid`, `pending_raid`, `recruit`, signals `campaign_changed`, `run_changed`, `campaign_ended` | Entry points for Takeover fight, street and raid replace the `waves` / `tide` ones. |
| `SignalBus` | `heat_changed`, `heat_threshold_crossed`, `content_loaded`, `run_started/ended`, `combat_started/ended`, `scene_change_requested`, `save_completed/failed` | Fits as is; `combat_*` payloads defined for the takeover fight. |

Autoloads in `project.godot`: SignalBus, ContentRegistry, RngService, SaveService, RunManager, Settings, AudioDirector, Fx, Dialogue.

## 6. Questions for the designer (no design call made here)

- Q1: old wheel schemas (`WheelData` ...) are fields of `ClassData` / `EnemyData` / `BossPhaseData` / `RankRewardData`; cut those
  too (S10 scope grows by about 170 content files), or keep the wheel schemas as dormant content until later?
- Q2: does the Solace Bloom survive as a street look, or leave with the old netrun?
- Q3: name of the new raid resolver (old `raid_resolver.gd` exists).
- Q4: delete the `test_proto_*` scripts (browser-prototype ports)?
