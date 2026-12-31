# Campaign / UI inventory (Explore pass 2026-11-28, base 7bd64f0f0; facts only)
Everything except the combat fight and raid screens. Paths under scripts/. "-" = no tween (instant rebuild / swap / redraw).

## Global
| id | kind | current visual | where | ms |
|---|---|---|---|---|
| any_press_skips_motion | player | MotionSkip end state | ui/kit/motion_skip.gd:103 | - |
| move_refused | game | static status text | ui/b/b_game.gd:340 | - |
| button_refused_flash | game | HARM outline + no-entry flash | ui/kit/refusal_mark.gd:13 | 450 |
| toast_note | game | shows, holds, goes | ui/kit/toast_note.gd:54 | 3500 hold |
| disabled_reason | game | dimmed control, static | ui/b/b_offer_view.gd:874 | - |
| verb_sticker_hover / press | player | grow 1.05 + gloss / squash | ui/kit/chrome/verb_sticker.gd:6 | 120 / 80 |
| sticker_slap_in / peel_out / dissolve / idle_sweep | movement | slap / peel / dissolve / gloss | ui/kit/materials/vinyl_sticker.gd | 450/300/500/900 |
| plain_button_press_dip | player | scale dip | ui/kit/press_dip.gd:45 | 90 |
| rows_rise_in | movement | staggered fade | ui/kit/press_dip.gd:75 | 240/50 |
| pencil_write_on / wipe / glint | movement | wax writes on / cloth wipe / glint | grease_pencil_mark.gd:45 | 400/400/600 |
| modal_open / close | movement | fade+scale, glass slide + CRT roll | ui/kit/page_transition.gd:371 | 180+220 / 140 |
| glass_panel_enter / paper_panel_enter | movement | slide + CRT roll / drop onto tape | page_transition.gd:56,:98 | 220 |
| hud_heat_value_change | game | number roll | ui/kit/heat_poster.gd:143 | 300 |
| heat_up_band_crossing | game | roll, pop, shake, distortion pulse, banner stamp + hold | heat_poster.gd:333 | 300/400/300/300/200/3600 |
| heat_down_band_crossing | game | band word re-stamp only | heat_poster.gd:345 | 200 |
| hud_credits / hq_integrity / crew / run_hp / unbanked change | game | tag bump + roll | ui/kit/hud_stats.gd:270 | 120/300 |
| hud_price_refusal | game | pulse flash | hud_stats.gd:190 | 600 |
| hud_flight_land_pulse | game | tag pulse | hud_stats.gd:340 | 400 |
| loading_veil | movement | blueprint veil, grid scroll, scan | ui/b/b_loading_veil.gd:51 | 1600 loop |
| loading_done | game | veil cut | b_game.gd:470 | - |
| save_written | game | status text | b_game.gd:357 | - |
| overlay_close_refresh | movement | instant bury | b_game.gd:777 | - |
| kit_drip_* / kit_flight_fx | - | exist, no caller on these screens | drip_button.gd; flight_fx.gd | - |

## Title / menus / end
| id | kind | current visual | where | ms |
|---|---|---|---|---|
| title_open | movement | instant swap | b_game.gd:279 | - |
| title_city_arrive | movement | blurred city fade in | blurred_city_backdrop.gd:18 | 800 |
| title_neon_sign_idle / on_air_ticker | movement | neon stutter loop / crawl | chrome/neon_sign.gd:13 | 3840 loop |
| title_breach / overthrow / seed start/cancel / quit | player | veil or modal | b_title_view.gd | modal |
| title_more_hover | player | highlight slide, type-in, caret | ui/kit/menu_motion.gd:114 | 120 / 20 per char |
| title_options / menu_options / settings_section_switch | player | instant | b_title_view.gd:385 | - |
| ops_pick_toggle / ops_start | player | rebuild, CREW sticker / view swap | b_ops_view.gd:234 | - |
| ingame_menu_toggle | player | instant overlay on glass scrim | b_game.gd:730 | - |
| menu_resume/new/restart/save/load/quit | player | bury / veil / note text / modal | b_menu_screen.gd | - |
| menu_chip_hover | player | caret + edge, static | chrome/menu_chip.gd:6 | - |
| campaign_end_papers | movement | papers drop/tilt, stamps, deface pops | b_end_screen.gd:1062 | 900 won / 500 lost |
| end_new_campaign / main_menu | player | veil / swap | b_end_screen.gd:922 | - |

## Map (City Grid)
| id | kind | current visual | where | ms |
|---|---|---|---|---|
| map_open | movement | instant | b_game.gd:799 | - |
| map_city_staged_build | movement | chunk pop-in | b_map_view.gd:139 | - |
| map_city_ambient | movement | traffic, sky loops | b_map_view.gd:145 | loop |
| map_camera_fit | movement | static cut; map_camera_ease 500 unused; no player pan/zoom | b_map_view.gd:1020 | - |
| map_grade | game | static shader | b_map_view.gd:1185 | - |
| map_site_hover / unhover | player | beacon hot, wash, card, Jack-in pen loop / wipe | b_map_view.gd:1358 | 400 |
| map_site_click_launch / space_launch | player | starts jack-in | b_map_view.gd:1366 | - |
| map_site_right_click_restation | player | refresh, credits bump | b_map_view.gd:1368 | - |
| map_crew_card_select | player | rebuild, lime frame | b_map_view.gd:373 | - |
| map_door_crew / market / defense | player | instant overlay | b_map_view.gd:326 | - |
| map_heat_rail | game | static redraw | b_map_view.gd:261 | - |
| map_raid_incoming / raid_route | game | static panels / static route (land_in stamp not called) | b_map_view.gd:487,:1215 | - |
| map_site_state_change | game | beacon changes on refresh, static | b_map_view.gd:1093 | - |
| map_advance_choice / go / stay | game/player | stickers static, arrow+ring write on / refresh | b_map_view.gd:715 | 400 |
| advance_sticker_hover | player | lift + acid glow | b_advance_sticker.gd:8 | - |
| jack_in_map_wipe / pulse / switch / pulse_fade | movement | fade / HQ-to-node pulse / cut / fade | b_jack_run.gd:52-67 | 350/375/-/250 |
| jack_out_select_hold / map_slap | movement | hold / frozen frame fade + GO/STAY slap | b_jack_run.gd:74 | 300 / 600 |

## Netrun
| id | kind | current visual | where | ms |
|---|---|---|---|---|
| netrun_dive | movement | camera dive city -> street | b_street_view.gd:1472 | 1500 |
| netrun_entry_reveal / mark / zoom | movement | fronts to bits / rings stagger / camera | b_street_view.gd:1521; city_zoom_motion.gd:96 | 1820 / 900 / 750 |
| netrun_plate_arrive | movement | dissolve, wax routes trace, stickers slap | b_street_cine.gd:81 | 700/900/1800/450 |
| netrun_room_hover | player | pen loop + word, edge/beam, hover card | b_street_view.gd:1722 | 400 |
| netrun_room_click / enter_key | player | T2 camera into room | b_street_view.gd:1727 | - |
| netrun_wheel_zoom_out / in / node_zoom | player/movement | camera | b_street_view.gd:1716,:2041 | 900 / 500 |
| netrun_close_toggle / minimap_fold | player | instant | b_street_view.gd:1844; b_street_hud.gd:329 | - |
| netrun_route_state | game | static wax + rings | b_street_view.gd:1352 | - |
| netrun_t2_into_room | movement | camera in, chrome out, walls shut | b_game.gd:866 | 1200 |
| netrun_room_sticker_bits | movement | bits stream to wheel | b_room_fx.gd:131 | 800 |
| netrun_room_screen_show | movement | visible switch | b_game.gd:855 | - |
| netrun_wheel_out | movement | wheel to bits into room | b_room_fx.gd:111 | 350 |
| netrun_room_won / lost | game | recolour / flicker | b_game.gd:890 | 450 / 1150 |
| netrun_t4_back / t4_lost | movement | camera back, chrome in / + wall up | b_game.gd:912,:973 | 800 / 1550 |
| netrun_plate_depart | movement | wipe, walls seal, plate breaks to 3D | b_street_cine.gd:86 | 600/800/800 |
| netrun_exit_camera | movement | zoom out, mark back, reveal back, dive back | b_game.gd:959 | ~5000 |
| netrun_mainframe_sign | game | lit sign | b_street_view.gd:25 | - |

## Notebooks (ROSTER / ARCHIVE / Slap Stack)
| id | kind | current visual | where | ms |
|---|---|---|---|---|
| roster_hover | player | lift 4 px, no tween | closed_notebook.gd:47 | - |
| roster_open | player | instant, no open motion | closed_notebook.gd:92 | - |
| roster_photo_click / back / tip_hover / bench_field / sell / deck_request | player | instant swaps, post-its | b_roster_book.gd | - |
| sell_confirm_answer | player | post-it removed | b_sell_confirm.gd:46 | - |
| stack_sheet_page_next | player | page flip curl | page_flip.gd:57 | 550 |
| stack_sheet_back / dog_ear_hover | player | instant / fold redraw | sticker_sheet.gd:146 | - |
| archive_door / kind_tab / page_turn / entry_hover | player | instant overlay / rebuild (no flip) / post-it | b_dossier_screen.gd | - |

## Rewards
| id | kind | current visual | where | ms |
|---|---|---|---|---|
| reward_page_rise / loss_page_rise | movement | rise as bits / + typewriter | b_room_fx.gd:137,:151 | 500 / 2350 |
| reward_page_close | movement | shrink into room + bit streams | b_room_fx.gd:126 | 250/350 |
| reward_pick_card / implant / unique | player | pencil loop, peel toward pocket, ticks | b_reward_screen.gd:1249 | 400/220 |
| reward_sticker_hover | player | hot redraw | b_reward_sticker.gd:44 | - |
| reward_reroll / skip_rest / back | player | rebuild | b_reward_screen.gd | - |
| reward_continue | player | peel, fly into pocket, pocket pulse, page closes | b_reward_screen.gd:724 | 220/550/400 |
| reward_nothing_picked | game | refusal text | b_reward_screen.gd:401 | - |
| reward_slap_stack_open/close | player | instant | b_reward_screen.gd:910 | - |
| terminal_choice | player | pen loop + words | b_reward_screen.gd:1388 | 400 |
| reward_ink_final | game | pencil to ink restyle | b_reward_screen.gd:1037 | - |
| reward_heat_pending | game | static note | b_reward_screen.gd:655 | - |
| reward_bank / heal | game | bits to purse + HUD bump / HUD bump | b_reward_screen.gd:984 | 350 / 120 |
| site_claimed | game | SITE CLAIMED sticker | b_reward_screen.gd:9 | - |
| netrun_reward_take / skip / sell | player | rebuild / close / post-it | b_netrun_reward_view.gd | - |

## Shop (in-run offer)
| id | kind | current visual | where | ms |
|---|---|---|---|---|
| shop_offer_hover | player | instant clerk panel swap | b_offer_view.gd:402 | - |
| shop_issue | player | rebuild, credits bump | b_offer_view.gd:278 | - |
| shop_implant_box_hover | player | pen loop | b_offer_view.gd:321 | 400 |
| shop_implant_upgrade / upgrade_arm / armed_upgrade_apply / remove_transform | player | rebuild, dims | b_offer_view.gd | - |
| shop_slap_stack_open/close / filter_tab | player | instant | b_offer_view.gd:644 | - |
| shop_sticker_select | player | pencil loop, action strip | b_offer_view.gd:757 | 400 |
| shop_leave | player | T4 back to street | b_offer_view.gd:867 | 800 |
| shop_facade_sign | game | settled lit, no warm-up | b_offer_view.gd:158 | - |

## HQ / workshop
| id | kind | current visual | where | ms |
|---|---|---|---|---|
| hq_open | movement | instant mount | b_game.gd:680 | - |
| hq_ambient_wires / motes / platter_glitch | movement | loops | hq_circuit_wires.gd:10 | loop |
| hq_panel_hover | player | hologram fade, halo | hq_tilt_frame.gd:546 | 180 |
| hq_service_row_hover | player | slab lift style swap | b_hq_screen.gd:2084 | - |
| hq_repair / repair_hq / deflect_heat / safety_net / build_partition / device_buy / order* / crew_pick / slot_buy / talent_pick / bench_sell / restation | player | refresh, toast, HUD bump; no own motion | b_hq_screen.gd | - |
| hq_door / esc | player | instant swap / bury | b_hq_screen.gd:2320 | - |
| hq_result_toast | game | static toast | b_hq_screen.gd:1255 | - |
| hq_closed_between_raids | game | static fade + CLOSED stamp | b_hq_screen.gd:430 | - |
| hq_integrity_damage | game | dead wedges + glitch | b_hq_screen.gd:1550 | - |
| workshop_tab / door / esc | player | instant | b_workshop_screen.gd | - |
| recruit_offer_pick / hire | player | refresh, lime ring, HUD bump | b_recruit_screen.gd:132 | - |
| weapons_* (station, filter, pick, hover needs, buyer, buy, merge, slot) | player | refresh, SOLD slip | b_weapons_screen.gd | - |
| talents_crew_chip / card_pick / take | player | refresh, circled | b_talents_screen.gd | - |
| level_up_pick_waiting | game | static text | b_talents_screen.gd:5 | - |
