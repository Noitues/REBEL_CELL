# Raid inventory (Explore pass 2026-11-28, base 7bd64f0f0; facts only)
Shipped config: RaidLook noir_on, noir_mode holo, holo_city_live, holo_board_on=false (board_off, RV5 pencil planning on the live city, RaidFeedLayer in execution), live_feed_grade=false. "legacy" = not active in shipped config.
Paths: view = scripts/ui/raid/b_raid_view.gd, moments = scripts/ui/raid/b_raid_moments.gd, feed = scripts/ui/raid/noir/raid_feed_layer.gd, board = scripts/ui/raid/b_raid_board.gd, shelf = scripts/ui/raid/b_raid_shelf.gd.

| id | phase | kind | current visual | where | ms |
|---|---|---|---|---|---|
| map_raid_incoming_banner | incoming | game | static RAID INCOMING + CORP ORDER glass panels | b_map_view.gd:487 | - |
| jack_raid_interlude_note | incoming | game | amber stamp under CONNECTING (campaign A) | fx.gd:66 | hold |
| screen_enter_raid | incoming | movement | instant view swap, no transition | b_game.gd:792 | 0 |
| brief_raid_incoming_sticker | incoming | game | static tilted sticker | moments:257 | - |
| brief_hq_stop_sticker | incoming | game | static pink sticker | moments:271 | - |
| brief_carried_chip | incoming | game | static amber chip | moments:264 | - |
| brief_corp_plate | incoming | game | static plate | view:1891 | - |
| stop_banner | all | game | static chips; fell grey strike, held lime | moments:124 | - |
| forecast_verdict_chips | incoming/placement | game | dev-only static chips | moments:212 | - |
| brief_path_reveal | incoming | game | shader reveal on Leg_ meshes; none visible in shipped board_off | raid_noir_stage.gd:294 | - |
| brief_threat_route | incoming | game | static dashed hostile route | raid_noir_tags.gd:85 | - |
| stop_marks_rings | incoming/placement | game | static rings, chips, legs | raid_stop_marks_layer.gd:127 | - |
| stop_node_tags | all | game | static glass tags | raid_noir_tags.gd:64 | - |
| corp_card | all | game | static paper card | b_raid_corp_card.gd:77 | - |
| work_order_unfold | incoming/placement | player | Tab: instant toggle | view:465 | 0 |
| brief_slot_kind / field_bench / evacuate / bring_credits | incoming | player | glass chips / stepper, no motion | view:2884-2908 | - |
| brief_deploy | incoming | player | vinyl button + SPACE keycap, no press motion noted | view:2676 | - |
| open_hq_workshop | incoming/outcome | player | glass chip | view:2667 | - |
| camera_brief_seat | incoming | movement | static seat | view:1106 | 0 |
| camera_pan_drag / camera_pan_keys | all | player | camera follows | view:445,:1600 | cont. |
| city_raid_grade | incoming/placement | movement | instant (350 ms tween unused) | view:1174 | 0 |
| plan_city_quiet | placement | game | static switch | view:1078 | 0 |
| trans_brief_to_plan | placement | movement | smoothstep camera city -> overhead | view:1512 | 1500 |
| rv5_board_fade_in | placement | movement | shader cross-fade | city_post.gdshader:86 | 1500 |
| plan_sonar_ping | placement | game | looping ring 6 lots/s | city_post.gdshader:473 | 6000 loop |
| plan_legal_cells_grid | placement | game | static grid | raid_holo_draw.gd:100 | - |
| plan_lane_paths | placement | game | static wax paths | view:1757 | - |
| plan_lane_count_chip | placement | game | sticker on hover, instant | view:2239 | 0 |
| plan_stop_outlines / route_legs_pins / core_marker / free_cells / crew_post_marks | placement | game | static wax/glass | view:2143-2272 | - |
| roster_polaroids | placement/execution | game | static cards, holder outline | b_raid_roster.gd:60 | - |
| shop_buy_weapon / shop_buy_device | placement | player | shelf tile; refused dimmed | shelf:418,:425 | - |
| shop_bought_cutout | placement | game | static BOUGHT stamp cut-out | shelf:450 | - |
| shop_reroll | placement | player | button, no motion | shelf:260 | - |
| shelf_tab_switch | placement | player | instant | shelf:215 | 0 |
| shop_upgrade_chips / plan_talent_pick / inventory_equip_sell / merge_weapons / mod_fit | placement | player | glass buttons, no motion | view:2951-3137 | - |
| inventory_toggle | placement | player | instant | view:2775 | 0 |
| hold_from_tray / hold_from_roster_tag / pickup_placed_piece | placement | player | IN HAND cut-out, instant | shelf:307; view:2511 | 0 |
| held_sticker_follow | placement | movement | small chip follows pointer | view:813 | frame |
| hover_valid_cell / hover_invalid_cell | placement | game | RV5: none (legacy had tint, reach, reason) | board:702,:729 | - |
| hover_placed_reach | placement | game | translucent reach hatch | board:737 | - |
| place_refused | placement | game | message label text only | view:2505 | - |
| dock_weapon | placement | player | rebuild, glyph appears + tether; no snap animation | view:2507 | 0 |
| replace_support | placement | game | static amber cells + arrow | board:559 | - |
| deploy_device_bot | placement | player | glyph appears, no animation | view:2507 | 0 |
| place_operative | placement | player | post marker after rebuild | b_raid_place_model.gd:157 | 0 |
| lift_piece / drop_held | placement | player | rebuild back to tray, instant | view:2498,:2491 | 0 |
| undo | placement | player | glass chip, Z | view:2693 | - |
| send_it | placement | player | pink vinyl button + SPACE | view:2686 | - |
| trans_plan_to_exec | execution | movement | camera cut; board share 1 -> 0 | view:1497 | 0 / 1500 |
| exec_camera_frame | execution | movement | static | view:1427 | 0 |
| exec_view_toggle | execution | player | V: camera ease | view:294 | 1500 |
| tick_autoplay | execution | movement | frame swap per tick | view:431 | 500 / speed |
| round_bar_controls | execution | player | glass toggles, cyan tick bar | moments:430 | 0 |
| exec_done | execution | player | cut | view:2719 | 0 |
| unit_motion | execution | movement | lerp cell to cell per tick | feed:122 | 500 / step |
| unit_token | execution | game | disc + ring + letter, group box, HP bar | feed:289 | - |
| enemy_spawn | execution | game | token just appears; no spawn effect | raid_round_resolver.gd:319 | 0 |
| lane_mouth_chevrons / zone_ring_core_exec / crew_shields_exec / device_armed | execution | game | static | feed:79-718 | - |
| shot_tracer | execution | game | 3-layer tracer + end flare, one tick | feed:484 | ~500 |
| hit_damage | execution | game | HARM ring + "-n" chip fading over 4 ticks | feed:515 | ~2000 |
| unit_kill | execution | game | feed: none (token gone); pencil cross from skin | raid_look_skin.gd:1031 | 1 tick |
| unit_status | execution | game | feed: none (legacy rings) | raid_board_look.gd:127 | - |
| chain_callout | execution | game | feed: none (legacy pill) | raid_board_look.gd:134 | - |
| device_event | execution | game | 3 pulsing rings, reticle, EVENT pop box | feed:580 | 900 |
| barricade_damage | execution | game | feed: none until broken | board:989 | - |
| barricade_broken | execution | game | event pop | feed:618 | 1 tick |
| enemy_snipe | execution | game | feed: none (legacy dashed line) | board:1013 | - |
| breach_leak | execution | game | no per-event visual; count in verdict only | view:2366 | - |
| hq_damage_exec | execution | game | static "-1" stickers + HQ -n | moments:278 | - |
| feed_hud | execution | game | off in shipped | feed:229 | - |
| feed_picture_grade | execution | game | raid_feed shader flicker/scan | raid_feed.gdshader:66 | cont. |
| verdict_beat | execution | game | HELD/LOST slab slams 1.8 -> 1, white flash, hides 2.1 s | view:2345; feed:739 | 160/300/2100 |
| exec_unvisualized_record | execution | game | none: fired acts, crew links, dig-in, cred/xp/level up, suppression, benched/overrun, contested, procs | raid_round_resolver.gd:128 | - |
| trans_exec_to_after | outcome | movement | smoothstep camera back | view:1512 | 1500 |
| outcome_win_held | outcome | game | static chip + HELD sticker | moments:316 | - |
| outcome_loss_stamp | outcome | game | static TARGET ACQUIRED stamp | moments:325 | - |
| outcome_stop_stamp_land | outcome | movement | poster stamp from 1.3 | raid_stop_marks_layer.gd:103 | 200 |
| outcome_hq_damage / credits_kept | outcome | game | static stickers | moments:373 | - |
| outcome_board_dim | outcome | game | overlay 0.35, instant | board:192 | 0 |
| report_slide_in | outcome | movement | slide in 420 px | view:3273 | 1000+350 |
| report_paper | outcome | game | static paper, pencil marks | raid_facts_look.gd:41 | - |
| crew_result_stickers | outcome | game | static chips, LEVEL UP chip | raid_crew_look.gd:153 | - |
| reward_relic_pick / reward_talent_pick | outcome | player | glass buttons | view:3236 | - |
| outcome_continue | outcome | player | white vinyl button | view:2720 | - |
| screen_leave_raid | outcome | movement | instant | b_game.gd:792 | 0 |
| motion_entries_unused | execution/outcome | game | defined, unread: turret_trace, raid_flip, ice_lock_ring, decoy_fire, raid_hit_effect, raid_continue_in | ui_motion.tres:536+ | - |
