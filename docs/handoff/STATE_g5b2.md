# STATE G5B2 (HANDOFF, branch port-b/g5b2, base a6bb28fa2). WIP, NOT green.

Done in the tree (uncommitted-or-WIP, unverified, last import not yet re-run after the final edits):
- git rm: content/{cards,enemies,events,nodes,threats,hub_cores,unlocks,classes,rings,slices,firmware,daemons,raids,assets}, content/config/{netrun_boosts,boost_field_kit,boost_overclocked_deck}.tres, scripts/data/netrun_boost_data.gd, scripts/core/rebel_cell_builder.gd.
- content/corporations/*.tres stripped to id/name/letterhead/description/city_grid (+ SiteData subs); CorporationData slimmed to those fields (script D:/rc_tmp/port_b/g5b2_stripcorp.py). Live reason: CityPlan / CityModel / KeyLots / CityLayoutRuler read corp.city_grid site uvs (city hash pin).
- content_registry.validate() reduced to res.validate() (no EnemyData/ClassData/StoryPathData/EffectData refs).
- campaign_config.tres: dropped refs to deleted content (shop_slices, netrun_boosts, event_raid, station_deploy_asset, defense_card_choice_assets, boost cost range); campaign_config_data.gd: dropped netrun_boost fields; test_campaign_config line dropped.

Findings (dependency walk):
- Live holds on the old stack: (1) CampaignConfigData (loaded by b_game, city A2 gen, heat_poster, import_b) names EnemyData/ClassData/SliceData/DefenseAssetData/HeatThresholdData.event_raid(RaidData)/IceLevelData/RuleModifierData; it is a 1300-line god class: slim it to the members read by live code (member usage list: D:/rc_tmp/port_b/g5b2_ccmem.txt, made by g5b2_members.py). city_a2_* / bloom_* / b_dev_strip / heat_thresholds(heat only) / assist_* / save_dir_* stay.
  (2) Codex (scripts/ui/kit/codex.gd, used by b_title_view, moves_pause, codex_book) and zine_card / flight_fx / wheel_face / send_it_sticker / daemon_row name EnemyData / DaemonData / FirmwareData / SliceData: cut those parts or delete the old pieces (b_fight_view -> send_it_sticker -> wheel_face chain via ui_motion.tres and b_game).
  (3) tools/schema_smoke_checks.gd, tests/unit/{test_amount_modes_content,test_art_w1_tokens,test_band_lint,test_slice_riders_data}.gd and scripts/ui/kit/palette.gd name deleted content paths.
- Class-graph tooling: D:/rc_tmp/port_b/g5b2_uses3.py (users per class), g5b2_reach2.py (reachability; needs the ContentRegistry/Codex cuts above before it yields a non-empty unreached list).
- Not started: items 2 (schemas/wheel stack deletion), 5 (b_live_schemas smoke check), 6 (gate_* ids), DECISIONS entry G5B2, check_import / pins.

Next: finish the cuts above, `python tools/dev/check.py import` until zero "not declared", delete schemas the graph then frees (card/class/enemy/daemon/firmware/slice/ring/wheel*/event*/threat/hub_core/raid*), their tests + manifest lines, add b_live_schemas, drop gate_*, append DECISIONS, run `check.py pre --base a6bb28fa2`.

## Slice (a) DONE (G5B2a): deletion green and committed
check.py pre = 0, check_import PASS, pins green. Left for (b): delete the schemas the class graph frees (card/class/enemy/daemon/firmware/slice/ring/wheel*/event*/threat/hub_core/raid*, SatelliteSpawnData, BossPhaseData ...) with their tests, tools/content_gen, HpBandLint and manifest lines; Codex.entries/describe, zine_card, flight_fx, send_it_sticker, wheel_face (scripts/ui/wheel) and the remaining smoke checks (_batch1/_batch2/_batch4 etc. that construct old schemas) must be cut at the same time. For (c): CampaignConfigData members (1300-line god class; member usage list D:/rc_tmp/port_b/g5b2_ccmem.txt), b_live_schemas smoke check, the 3 gate_* ids in ui_motion.tres + REQUIRED_IDS, and the Palette.CLASS_ACCENTS entries for deleted classes.

## Slice (b) DONE (G5B2b): see DECISIONS "G5B2b". For (c): the unreferenced list is there; also delete the old-type tests (test_enemy_hp_bands etc.), the stubs left in enemy_data / class_data / listener_data, fix test_art2_cards_fx and test_art9_portraits_dialogue (stale before this slice), then the b_live_schemas smoke check and the gate_* ids.
