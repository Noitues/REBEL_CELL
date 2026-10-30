class_name DroppedWheelDemos
extends RefCounted
## S10: the motion lab demos that drove the wheel fight (tools/design_lab/motion_lab.gd) and were
## removed with it. The tests that walk the motion table skip these ids; they leave the table
## with the wheel content.

const IDS: Array[StringName] = [
	&"card_pickup", &"hit_freeze", &"wheel_spin", &"wheel_spin_blur", &"wheel_nudge", &"precision_perfect",
	&"precision_good_ring", &"precision_weak", &"precision_blink", &"precision_null_static", &"card_hover",
	&"card_play", &"card_effect_lead", &"hp_chip_pulse", &"card_draw", &"card_exhaust", &"send_it_press",
	&"send_it_drips", &"resolve_pass", &"resolve_pulse", &"number_float", &"number_crit", &"hp_lag",
	&"intent_flip", &"rewind_scrub", &"pointer_flicker", &"orbit_trail", &"enemy_break", &"hub_shatter",
	&"drag_ghost_follow", &"drop_zone_pulse", &"aim_line_draw", &"target_snap", &"drag_cancel_return",
	&"card_stamp", &"effect_burst", &"card_discard", &"resolve_beat", &"block_number", &"heal_number",
	&"hp_drain", &"status_stamp", &"last_turn_reveal", &"wheel_respin", &"inner_ring_turn", &"pointer_migrate",
	&"pointer_orbit", &"enemy_turn_spin", &"resolve_sequence", &"hit_line", &"victory_stamp",
	&"combat_end_hold", &"combat_enter", &"backdrop_reveal", &"loot_page_dim", &"reward_page_in", &"wheel_flip",
	&"dead_wheel_fade", &"drag_ghost_tilt", &"card_pile", &"hand_reflow", &"ram_tick", &"ram_pending_blink",
	&"resolve_landing_hold", &"landing_pulse", &"resolve_result_hold", &"result_caption", &"result_stamp",
	&"number_to_hp", &"hit_flash", &"hit_shake", &"enemy_enter", &"victory_flash", &"boss_phase_flash",
	&"ram_refusal", &"ram_refusal_pop", &"send_it_ready", &"send_it_drips_share", &"drag_ghost_tilt_speed",
	&"satellite_refusal", &"hit_absorb", &"ram_spend_float", &"impact_mark", &"forecast_tick", &"forecast_fade",
	&"status_mark", &"hit_line_flight", &"ride_swap", &"ride_shrink", &"ride_perfect", &"break_crack",
	&"resolve_side_gap", &"resolve_attacker_gap", &"ram_refill_float", &"defeat_stamp", &"wheel_burst_perfect",
	&"wheel_burst_phase", &"backdrop_won_lights", &"drone_bloom", &"preview_chevron_chase", &"preview_ghost",
	&"respin_ghost_chase", &"nudge_lock_scribble", &"daemon_rack_scan", &"hit_blocked_wall_lead",
	&"wall_stagger_share", &"wall_travel_share", &"corrupt_apply_stagger", &"corrupt_apply_travel",
	&"corrupt_tick_free_share", &"drone_destroyed_stagger", &"drone_destroyed_travel", &"nudge_resist_stagger",
	&"nudge_resist_travel", &"trigger_lens_share", &"trigger_bits_lead", &"temp_label_stagger",
	&"temp_label_travel", &"defeat_shock_share", &"defeat_bits_stagger", &"defeat_bits_travel",
	&"defeat_word_lead", &"precision_word_hold", &"card_peel", &"card_slap_ring", &"hit_shards",
	&"hit_crit_streaks", &"hit_blocked_wall", &"block_wall", &"shield_hex", &"heal_inflow", &"evade_token",
	&"corrupt_apply", &"corrupt_tick", &"drone_deploy", &"drone_attack", &"drone_destroyed",
	&"enemy_defeated_bits", &"phase_change_bits", &"respin_bits", &"nudge_resist_bits", &"ram_gain_bits",
	&"temp_label", &"daemon_trigger", &"firmware_trigger", &"heat_city_beacon", &"heat_city_sweep",
	&"heat_glitch", &"wheel_screen_loop", &"wheel_telemetry_scroll", &"precision_latch", &"precision_word",
	&"precision_stutter", &"hub_defeat_drain", &"hub_lockdown_drain",
]
