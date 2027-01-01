# Raid + campaign triage (judge passes 2026-11-28, against the approved philosophy)
Only rows that need work (weak / missing) are listed with tier and idea; "keep" rows and "no" rows are listed by id.
W/B/P/M = whisper/beat/punch/moment. Breaks: holo on paper where the corp / net invades (raid incoming banner, corp
plate, raid screen enter/leave wipe, jack-in pulse, HQ open, net-side modals, loading veil); netrun_exit_camera speeds
past default (pure transit, ~5 s today, compress under 2 s).

## Raid: needs work (yes 56: good 31-ish incl. keeps, weak 44, missing 8 across all rows)
| id | tier | today | idea |
|---|---|---|---|
| map_raid_incoming_banner | B | weak | glass panels slide in, one holo glitch frame |
| jack_raid_interlude_note | W | weak | amber stamp thunks, holds |
| screen_enter_raid / screen_leave_raid | B | missing / weak | 250 ms scan-line wipe on the city (holo) |
| brief_raid_incoming_sticker / brief_hq_stop_sticker | B | weak | slap with back-out, seeded tilt, one after another |
| brief_carried_chip | W | weak | chip peels in 100 ms |
| brief_corp_plate | B | weak | corp colour holo stepped reveal |
| stop_banner | B | weak | fell: grey strike draws on; held: lime stamp |
| brief_path_reveal | B | missing | grease-pen route draws on over the city, holds |
| brief_threat_route | B | weak | dashed corp route draws on, holds |
| stop_marks_rings | W | weak | rings draw on 120 ms |
| work_order_unfold | W | weak | paper unfolds 120 ms |
| brief chips / open_hq_workshop / outcome_continue / upgrade chips / talent pick / equip / mod_fit | W | weak | 80 ms press-in, result slap |
| brief_deploy | B | weak | button sinks, keycap presses, stamp |
| city_raid_grade | W | weak | use the unused 350 ms grade tween |
| plan_legal_cells_grid / plan_lane_paths | W | weak | pencil on around held piece / wax paths draw on once |
| plan_lane_count_chip | W | weak | sticker pops 100 ms back-out |
| roster_polaroids | W | weak | holder outline draws on, polaroid tilt |
| shop_buy_weapon / device | B | weak | tile slaps into tray; refused 2 px shake + pink flash |
| shop_bought_cutout | B | weak | BOUGHT stamp thunks |
| shop_reroll | B | weak | tiles flip off, new ones slap on |
| merge_weapons | B | weak | two tiles collide into one |
| hold_from_tray / roster_tag / pickup_placed_piece | W | weak | piece peels up 80 ms, cut-out tilts |
| hover_valid_cell / hover_invalid_cell | W | missing | acid cell light / pink X draws on with reason |
| hover_placed_reach | W | weak | hatch draws on 100 ms |
| place_refused | W | weak | snap back, 2 px shake, pink X |
| dock_weapon | B | weak | drop 6 px, tether draws on, tape-snap thunk |
| replace_support | B | weak | old peels out, new slaps in, arrow draws on |
| deploy_device_bot | B | weak | bot drops in lit by the city, ring ping |
| place_operative | B | weak | post marker stamps with acid ring |
| lift_piece / drop_held / undo | W | weak | flick back to tray 100 ms ease-in |
| send_it | P | weak | hard press, 50 ms stop, plan marks lock in |
| round_bar_controls | W | weak | cyan tick advance |
| enemy_spawn | B | missing | token drops in at lane mouth, corp-colour flash, within one tick |
| hit_damage | B | weak | ring + number pop 150 ms, 2 px shake, gone by tick 2 |
| unit_kill | P | missing | pen cross draws on, token breaks into ~20 sparks, 50 ms stop; crew death bigger |
| unit_status | W | missing | small icon drawn on token, 100 ms pop |
| chain_callout | B | missing | grease-pen line draws between chained units |
| barricade_damage | W | missing | cracks + 2 px shake per hit, lit |
| barricade_broken | P | weak | debris burst, 60 ms stop, dust ring |
| enemy_snipe | B | missing | thin corp tracer with short wind-up, reads before hit |
| breach_leak | P | missing | pink ring flash at core, count ticks, 4 px shake |
| hq_damage_exec | P | weak | sticker slaps with pink flash, HQ number drops with shake |
| exec_unvisualized_record | W (level up B) | missing | small tags float up: + gain, drawn crew link, dig-in ring |
| outcome_win_held / outcome_loss_stamp | M | weak | lime HELD / pink TARGET ACQUIRED stamp, 120 ms stop, local flash |
| outcome_hq_damage / credits_kept | B | weak | stickers slap in sequence, credits count up 300 ms |
| outcome_board_dim | W | weak | fade to 0.35 over 150 ms |
| crew_result_stickers | B (LEVEL UP P) | weak | stickers slap in a row |
| reward_relic_pick / talent_pick | B | weak | chosen card slaps forward, others drop |
Keep: plan_sonar_ping, trans_brief_to_plan (M, skippable), trans_plan_to_exec, device_event, verdict_beat (+stamp, 120 ms stop), trans_exec_to_after, report_slide_in (+flutter), outcome_stop_stamp_land, shot_tracer, unit_motion.
No: forecast_verdict_chips, stop_node_tags, corp_card, camera seat/pan, plan_city_quiet, static plan marks, shelf_tab_switch, inventory_toggle, held_sticker_follow, exec_camera_frame, exec_view_toggle, tick_autoplay, exec_done, unit_token, static exec marks, feed_hud, feed_picture_grade, report_paper, motion_entries_unused (fold turret_trace / ice_lock_ring / decoy_fire into rows; drop rest).
Raid top 10: unit_kill, hit_damage, enemy_spawn, breach_leak, hq_damage_exec, verdict + win/loss stamps, send_it, dock_weapon + place_operative, exec_unvisualized_record, enemy_snipe.

## Campaign: needs work (121 rows: ~52 good, ~62 weak, 1 missing; counts ±5)
| id | tier | today | idea |
|---|---|---|---|
| move_refused | W | weak | pen X on target, ink underline on status |
| toast_note / hq_result_toast | W | weak | paper slip slaps, holds, peels; tape snaps |
| disabled_reason | W | weak | on press, reason scribbles in pencil |
| rows_rise_in | W | weak | rows drop on twos, 1 px overshoot |
| heat_down_band_crossing | B | weak | cooler stamp, old word peels, relief puff |
| loading_done | W | weak | veil scan-wipes out 150 ms |
| save_written | W | weak | SAVED ink stamp |
| overlay_close_refresh | W | weak | overlay peels down 120 ms |
| title_open | B | weak | logo slaps, neon warms, chips peel on |
| title / menu verbs (breach, overthrow, start, quit...) | B | weak | BREACH stamp then veil; consistent chip + modal rules |
| ops_pick_toggle / ops_start | B | weak | CREW sticker slap; start tears sheet to veil |
| ingame_menu_toggle | W | weak | scrim fade 120 ms, paper drops on tape |
| menu_chip_hover | W | weak | caret ticks in 80 ms |
| end_new_campaign / main_menu | B | weak | page tear then veil |
| map_open | B | weak | beacons pop on one by one |
| map_camera_fit | B | weak | use the unused 500 ms expo ease |
| map_site_click_launch | B | weak | beacon flash + pen ring, then jack-in |
| map_site_right_click_restation | B | weak | crew token peels from old site, slaps on new |
| map_crew_card_select | W | weak | lime frame draws on |
| map_door_* | B | weak | paper drops on tape |
| map_heat_rail | W | weak | marker slides on spring, tint eases |
| map_raid_incoming / raid_route | P | weak | route draws on in grease pen, INCOMING stamp on target |
| map_site_state_change | B | weak | sticker slaps on beacon / old mark wiped |
| netrun_close_toggle / minimap_fold | W | weak | 100 ms fold |
| netrun_route_state | W | weak | live route draws on, dead route struck |
| netrun_room_screen_show | W | weak | 100 ms scan-in |
| netrun_room_won / lost | P | weak | won: acid pulse + CLEARED stamp 50 ms stop; lost: magenta glitch, wall slams |
| netrun_exit_camera | B | weak | compress ~5 s to under 2 s, overlap, skippable |
| netrun_mainframe_sign / shop_facade_sign | W | weak | neon warm-up flicker |
| roster_hover | W | weak | 100 ms lift |
| roster_open | B | missing | composition book cover swings open, page curl, 250 ms |
| roster page actions (photo, back, tip, bench, sell, deck) | W | weak | photo lifts, post-it slaps, sell tears photo out |
| sell_confirm_answer | B | weak | stamp + tear / post-it peels |
| stack_sheet_back / dog_ear_hover | W | weak | dog-ear springs; back closes like the cover |
| archive_door / tab / page_turn / entry_hover | B | weak | page_flip curl for tabs and turns |
| reward_sticker_hover | W | weak | 2 px lift + gloss |
| reward_reroll / skip_rest / back | B | weak | deal-flip / peel away |
| reward_nothing_picked | W | weak | pocket shakes, refusal mark |
| reward / shop slap stack open/close | B | weak | reuse notebook open/close |
| reward_ink_final | B | weak | ink draws over pencil, stamp |
| reward_heat_pending | W | weak | heat tag slaps, magenta pulse |
| site_claimed | P | weak | SITE CLAIMED slap, 50 ms stop, local flash |
| shop_issue | B | weak | SOLD slap, item flies to pocket, credits ink bump |
| shop upgrade / arm / apply / remove | B | weak | pen ring arms; tape strip applies; peel removes |
| hq_open | B | weak | panels holo scan in, staggered 50 ms |
| hq_service_row_hover | W | weak | 80 ms lift |
| hq actions (repair, deflect heat, partition, buy, order, pick, slot, talent, bench, restation) | B | weak | own beat each: weld sparks refill, heat drains, wall slaps up, SOLD slap |
| hq_door / esc / workshop tab, door, esc | W | weak | short slide |
| hq_closed_between_raids | B | weak | CLOSED stamp, shutter rolls down |
| recruit_offer_pick / hire | B | weak | CREW sticker slaps on card |
| weapons_* | B | weak | SOLD slap; merge collide; slot snap |
| talents_* | B | weak | pen circle draws on; TAKEN slap |
| level_up_pick_waiting | M | weak | LEVEL UP burst stamp, gentle idle pulse while waiting |
Keep: button_refused_flash (+wobble), verb sticker hover/press, sticker slap/peel/dissolve/sweep (master sticker motion), press dip, pencil write-on/wipe, modals, panel enters, HUD rolls/bumps, heat_up_band_crossing (M, skippable), loading_veil, title city/neon/ticker/more hover, campaign_end_papers (M), map build/ambient/site hover/advance/jack-in/jack-out, all netrun camera + plate beats, stack page flip, reward rise/close/pick/continue/bank/heal, terminal_choice, shop implant hover/select/leave, hq ambient/panel hover, hq_integrity_damage (+60 ms stop).
No: any_press_skips_motion, map_grade, shop_offer_hover, settings/options.
Campaign top 10: roster_open, heat_up_band_crossing, map_raid_incoming/route, purchases (shop_issue + hq), netrun_room_won/lost, campaign_end_papers, reward loop, site_claimed, netrun_exit_camera, level_up_pick_waiting.
