# Combat inventory (Explore pass 2026-11-28, base 7bd64f0f0; facts only)
Paths: b_fight_play.gd = scripts/ui/b/b_fight_play.gd, b_fight_view.gd, b_fight_cine.gd in scripts/ui/b/. Durations from content/config/ui_motion.tres.

| id | kind | description | current visual | where | ms |
|---|---|---|---|---|---|
| attack | game | trace damage, source wedge not target | wedge turns 6 deg, lunges up to 34 px, dark socket, bounce, 14 binary-bit sparks at impact | b_fight_play.gd:616 | 550 |
| block | game | GUARD stops a hit | BLOCK sticker lifts x1.5, runs to impact, red bits in, sparks, rebounds | b_fight_play.gd:780 | 600 |
| block_break | game | guard reaches 0 | sticker tears in two, halves part/turn/fall, sparks | b_fight_play.gd:810 | 600 |
| charge_tick | game | TIME BOMB / LOCK countdown | none | b_fight_play.gd:387 | - |
| corp_special_flash | game | purge, p3, crush_pen, thrown | white flash disc over wheel | b_fight_play.gd:202,:578 | 250 |
| corp_special_other | game | escalation, BROOD, FAILOVER, LOCK ON, SCRAMBLE, DISARM, JAM/STALL/BLACKOUT/REVERSE, counterattack | none | - | - |
| defense_hold_no_event | game | seal/BULWARK stop, FIREWALL cut | none (no resolver event) | - | - |
| discard_played | game | played sticker leaves hand | slot left bare, no motion | b_fight_view.gd:330 | - |
| double_activation | game | pointer makes wedge act twice | static xN tag; replay only its trace beats | b_fight_view.gd:1449 | - |
| draw_hand | game | new hand at turn start | page flip curl | b_fight_view.gd:166; page_flip.gd:59 | 550 |
| forecast_acting_outline | game | wedges firing this round | static pink outline | b_fight_view.gd:1432 | - |
| gain_ram | game | bonus RAM up | bits fly into hub, ring pulse | b_fight_play.gd:189,:733 | 400 |
| gain_runner_status | game | runner status up | bits into hub, ring pulse | b_fight_play.gd:182 | 400 |
| guard_gain | game | BLOCK increases | purple bits, BLOCK sticker stamps from x2.2 | b_fight_play.gd:176,:754 | 500 |
| heal | game | trace heal | green bits to number, number rises, ring pulse | b_fight_play.gd:717 | 500 |
| health_change | game | runner HP +/- | bits into hub red/green, ring pulse | b_fight_play.gd:733 | 450 |
| hit | game | damage with no source wedge | binary-bit sparks on target | b_fight_play.gd:561 | 300 |
| hub_step_readout | game | step title in hub during replay | text swap, no motion | b_fight_view.gd:1471 | - |
| intent_reveal | game | corp upcoming action | static red tick; _schedule_plate unused | b_fight_view.gd:769,:1451 | - |
| loss | game | fight lost | static stamp, FIGHT LOST card, CONTINUE; no cinematic | b_fight_view.gd:1995 | - |
| mark_gain | game | MARK added | purple bits, sticker stamps x2.2 | b_fight_play.gd:171 | 500 |
| replay_pointer_color | game | pointers during replay | pencil yellow, instant | b_fight_view.gd:1464 | - |
| replay_step_pencil | game | current trace step | numbered grease-pencil circle writes on | b_fight_view.gd:1914 | 400 |
| reshuffle | game | discard to draw pile | none | - | - |
| retaken_label | game | wedge flips to corp | RETAKEN word sticker holds then disappears | deface_replay.gd:66 | 850+500 |
| shatter_plank | game | our wall plank removed | 22 tiny white bits drift/fall | b_fight_play.gd:131,:851 | 400 |
| shatter_seal | game | corp seal removed | 22 tiny white bits | b_fight_play.gd:128 | 400 |
| shatter_wall | game | corp wall removed | tiny white bits on edge | b_fight_play.gd:135 | 400 |
| shield_plank | game | our plank added | blue-white edge flash | b_fight_play.gd:196,:832 | 450 |
| shield_seal | game | seal added | blue-white shimmer band sweep | b_fight_play.gd:194,:838 | 450 |
| shield_wall | game | corp wall added | blue-white edge flash | b_fight_play.gd:199 | 450 |
| status_clear_virus | game | virus removed | purple bits outward | b_fight_play.gd:757 | 500 |
| status_decrease_expiry | game | status/mark/guard down or expire | none | b_fight_play.gd:379 | - |
| status_gain | game | status up | purple bits, sticker stamps x2.2 | b_fight_play.gd:159 | 500 |
| status_virus | game | virus + | purple bits, VIRUS sticker stamps | b_fight_play.gd:273 | 500 |
| take_corp | game | flip to corp | instant flip, our vinyl breaks to cell bits | b_fight_play.gd:679 | 500 |
| take_us | game | flip to us | our cells fill hub-out, white bits | b_fight_play.gd:666 | 500 |
| turn_number | game | turn counter | static | b_fight_view.gd:1483 | - |
| wheel_turn | game | spin / spin2 | see wheel_spin_send_it | b_fight_play.gd:145 | 450 |
| win_taken | game | fight won | TAKEN stamp slaps from x2.6, wheel shakes, pause | b_fight_cine.gd:314 | 220+300+250 |
| carry_ghost_follow | movement | carried sticker follows cursor | DragGhost trails, tilts up to 8 deg | drag_ghost.gd:40 | 80/120 |
| enter_bits_fly | movement | room sticker to bits to wheel | BRoomFx fly | b_room_fx.gd:131 | 800 |
| enter_camera_move | movement | camera into the room | street camera zoom, glass scrim | b_game.gd:868 | 1200 |
| enter_cascade | movement | bits fill owned segments | 5 falling bits per segment | b_fight_cine.gd:226 | 700 |
| enter_notebook_flip | movement | notebook opens | still then page flip | b_fight_cine.gd:262 | 550 |
| enter_notebook_rise | movement | notebook rises | cubic ease-out | b_fight_cine.gd:233 | 450 |
| enter_rim_run | movement | bits run the rim | 30 glyphs staggered | b_fight_cine.gd:400 | 450 |
| enter_send_slap | movement | SEND IT slaps down | x2.2 to 1 back-out | b_fight_cine.gd:215 | 250 |
| enter_wheel_unfold | movement | wheel un-dissolves | shader cells, cyan burning edge | fight_wheel_unfold.gdshader | 500 |
| nudge_shown_rot | movement | NUDGE turns shown wheel | instant redraw | b_fight_view.gd:1325 | - |
| pencil_wipe | movement | pencil marks removed | cloth-wipe smear | b_fight_view.gd:1619 | 400 |
| pencil_write_on | movement | new pencil mark | writes on in order | b_fight_view.gd:1614 | 400 |
| playback_schedule | movement | SEND IT pacing | overlap 0.45, budget 3000 | b_fight_play.gd:289 | 3000 |
| sheet_page_turn | movement | sticker sheet next page | page flip | sticker_sheet.gd:68 | 550 |
| sticker_dissolve_drop | movement | played sticker into target | fade + scale 0.4 | b_fight_view.gd:536 | 500 |
| sticker_peel_carry | movement | lifted sticker peels | dog-ear curl opens | b_fight_view.gd:283 | 220 |
| transition_out_loss | movement | exit to loss page | wheel to bits into room, camera, page rises, types | b_game.gd:889 | 350+1350+400+600 |
| transition_out_won | movement | exit to reward | wheel to bits, camera, reward notebook rises | b_game.gd:889 | 350+500 |
| wheel_spin2 | movement | second spin | same as spin | b_fight_play.gd:219 | 450 |
| wheel_spin_send_it | movement | END TURN spin | cubic in-out, pencil hidden | b_fight_play.gd:466 | 450 |
| win_pause | movement | pause after TAKEN | hold | b_fight_cine.gd:149 | 250 |
| win_shake | movement | shake after TAKEN | 7 px decaying | b_fight_cine.gd:321 | 300 |
| card_click | player | click a sticker | toggle pressed; aim pencil loops | b_fight_view.gd:857 | 400 |
| card_drag_peel | player | drag 8 px | peels into ghost | b_fight_view.gd:459 | - |
| card_drop_off_target | player | release off target | instant back on page, no return motion | b_fight_view.gd:515 | - |
| card_drop_on_wedge | player | release on legal wedge | sticker dissolve | b_fight_view.gd:509 | 500 |
| card_drop_on_wheel | player | release untargeted on wheel | sticker dissolve | b_fight_view.gd:526 | 500 |
| card_hover | player | hover sticker | instant lift, dog-ear, RAM cost pencil | b_fight_view.gd:859 | - |
| card_hover_refused | player | hover unusable | greyed + pencil reason | b_fight_view.gd:883 | - |
| card_number_key | player | keys 1-9 | as card_click | b_fight_view.gd:1248 | - |
| carry_over_drop_zone | player | carried over wheel | grease-pen circle round hub | b_fight_view.gd:647 | 400 |
| continue_click | player | CONTINUE | DripButton squash | b_fight_view.gd:1118 | 120 |
| dogear_tab_click | player | Slap Stack / Deleted tab | opens sheet, instant | b_fight_view.gd:350 | - |
| dogear_tab_hover | player | hover tab | fold grows, instant | dog_ear_tab.gd:30 | - |
| end_turn_space | player | Space = SEND IT | no press squash from key | b_fight_view.gd:1250 | - |
| enter_key_play | player | Enter plays held | as wedge_click | b_fight_view.gd:1262 | - |
| esc_key | player | ESC | instant rebuild / menu | b_fight_view.gd:1255 | - |
| menu_open | player | menu from fight | overlay, no animation | b_game.gd:737 | - |
| nudge_arrow_click | player | +1/-1 arrow | dissolve at arrow, wheel instant | b_fight_view.gd:520 | 500 |
| nudge_arrow_hover | player | hover arrow | ink full, width x1.4, instant | nudge_arrow.gd:42 | - |
| send_it_click | player | SEND IT | squash 0.9, drips; playback | drip_button.gd:135 | 120+250 |
| send_it_hover | player | hover SEND IT | lift, gloss, whole-turn pencil forecast | send_it_sticker.gd:352 | 120+400 |
| sheet_back | player | sheet back | instant | b_fight_view.gd:573 | - |
| sheet_next_page | player | sheet next page | page flip | sticker_sheet.gd:79 | 550 |
| skip_cine | player | press in cinematic | end state | b_fight_cine.gd:371 | - |
| skip_playback | player | press in playback | end state | b_fight_play.gd:506 | - |
| skip_sticker_dissolve | player | press in dissolve | freed at once | b_fight_view.gd:259 | - |
| tab_cycle_hover | player | Tab cycles wedges | as wedge_hover | b_fight_view.gd:1273 | - |
| undo | player | UNDO / Z | instant rebuild | b_fight_view.gd:764 | - |
| wedge_click | player | click wedge with held sticker | plays; refused nothing extra | b_fight_view.gd:1236 | - |
| wedge_hover | player | hover wedge | lighten, pencil order + arrows | b_fight_view.gd:1229 | 400 |
| wedge_right_click | player | right-click put back | instant | b_fight_view.gd:1234 | - |
| combat_fx_layer_unwired | movement | CombatFxLayer helpers (number, impact, travel_number, hit_line, shards, heal_inflow, wall, corrupt, ram_gain, nudge_resist, defeat_fx, enemy_break, glass, vhs, play/discard/return card, embers, aim_reticle) | exist but not called from b_fight_*; class not instanced | combat_fx_layer.gd:299-1874 | - |
