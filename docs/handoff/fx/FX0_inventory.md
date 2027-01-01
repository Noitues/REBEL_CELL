# FX0: every visual event in combat and raids today (port-campaign-b 7bd64f0f0, 2026-11-28)

Designer 2026-11-28: "i need higher quality animations and effects designed and built for all the combat interactions and raid phases
(incoming, placement, execution, etc)". Target list for ART-FX1 (FX1a language, FX1b combat breadth, FX2 raid).
Timing ids are entries in content/config/ui_motion.tres (id = seconds; "amp" is the entry's amplitude).

Fight view: scripts/ui/b/b_fight_view.gd (layers Wheel, StickerLayer, PencilLayer, FxLayer). SEND IT playback: BFightPlay
(scripts/ui/b/b_fight_play.gd): one beat per resolver trace entry; MOTION and LAND tables (l.36-42) give each beat's seconds and the share at
which the board change lands; psa1_overlap 0.45 overlaps steps on other wedges; the whole turn is scaled to psa1_budget 3.0 s when longer.
BFightPlay._draw (l.552) switches on the beat kind; play_landed() (fight_view l.694) runs as each beat lands. BFightPlay uses no shader;
the only fight shader is shaders/fight_wheel_unfold.gdshader (entry cinematic). DECISIONS: PSA1 (l.16885), PCN2 (l.16875), PRP2 (l.17002).
Time budget per SEND IT step: its psa1_* entry (0.25-0.6 s); effects never lengthen a turn beyond psa1_budget 3.0 s.

## A. Combat
| Event | Phase | Trigger | Draw code | Drawn today | Code hook today | Time budget |
|---|---|---|---|---|---|---|
| Room bits fly to the wheel | entry (PCN2) | room picked | BRoomFx (b_room_fx.gd); camera BStreetView._lay_room_cam | room bits fly to the wheel center; picture zooms and pans | yes: BRoomFx fly | pcn2_bits_fly 0.8; plate zoom 0.4 / pan 0.72 (amp) |
| Wheel un-dissolve | entry | BFightCine.play(ENTER), fight_view:1932 | fight_cine:185 _apply_enter + fight_wheel_unfold.gdshader | wheel appears cell by cell from the center out (9 px cells) | yes: Phase.UNFOLD | pcn2_unfold 0.5 |
| Bits run the rim | entry | Phase.RIM | fight_cine:400 _draw_rim | 30 mono 0/1 glyphs, TERMINAL_TEXT, 15 px, run to the top | yes | pcn2_rim_run 0.45 |
| Owned wedges fill | entry | Phase.CASCADE | fight_cine:416 _draw_fall + set_enter_hold | 5 bits fall down each owned wedge, which turns our color | yes | pcn2_cascade 0.7 |
| Notebook rises and opens | entry | Phase.RISE / FLIP | fight_cine:249 _start_book, :262 _flip, page_flip.gd | closed notebook slides up, page flip opens it | yes | pcn2_nb_rise 0.45 + page_flip 0.55 |
| SEND IT slaps in | entry | Phase.SLAP | fight_cine:205-215 | button scales from 2.2x (BACK ease), fades in; rig and corp panel pop on | yes | pcn2_send_slap 0.25 |
| Sticker hover | plan | _card_hot | fight_view:874 _draw_face, :880 | corner dog-ears; refused sticker shows a pencil word at its foot (:882) | yes: _set_card_hot :864 | card_peel 0.12 |
| Sticker peel / drag | plan | drag past 8 px, begin_carry :478 | fight_view:430 _build_carry, :283; kit drag_ghost.gd | ghost trails the cursor, tilts with speed; dog-ear opens; teal readout box | yes | drag_ghost_follow 0.08, drag_ghost_tilt 0.12 / 8 deg |
| Aim marks | plan | held >= 0 | fight_view:1888 _lay_aim, :1876 _lay_hub | yellow pencil loops on legal wedges, pick circles, hub circle; refusal = loops dimmed | yes: PencilSet | pencil_write_on 0.4, pencil_wipe 0.4 |
| Nudge arrows | plan | direction sticker held | fight_view:609 _build_nudge, kit nudge_arrow.gd | two yellow arrows beside the rim, glow when hot | yes | none |
| Sticker dropped (drag) | play | finish_carry :497 -> _spawn_dissolve :536 | fight_view:536 | sticker copy fades and shrinks to 0.4 | yes | sticker_dissolve 0.5 |
| Sticker played by click / key | play | press_card :1169, click_wedge :1201 | none | NOTHING; board rebuilds | no: needs one at the intent.emit in press_card / click_wedge | card_play 0.22, card_slap_ring 0.3 (unused) |
| Nudge played | play | nudge() :626 | :631 dissolve at the arrow | dissolve only; wheel turns later in the SEND IT spin | yes (dissolve) | psa1_spin; wheel_nudge 0.16 unused |
| Hover forecast | plan | hover | fight_view:1707 _lay_hover_forecast, deface_marks.gd | pencil order #N, values, arrows, step ladders (:1851) | yes: PencilSet keys | pencil_write_on / pencil_wipe 0.4 |
| SEND IT forecast | plan | _send_hot :1841 | fight_view:1788 _lay_send_forecast | #N per acting wedge, -2 by the number, red X lost, green oval gained | yes | same; forecast_* unused |
| Acting wedges | plan | fc ev.fired | fight_view:1433 | static pink outline | yes | none |
| Attack | SEND IT | trace damage, source != target | fight_play:616 | wedge turns 6 deg, lunges (max 34 px); socket dark; bounce; 14 bit sparks at impact | yes: K_ATTACK | psa1_attack 0.55, lands 0.4 |
| Hit (no source) | SEND IT | trace damage, no source | fight_play:561 + :650 | bit sparks on the target | yes | psa1_hit 0.3 |
| Take (ours) | SEND IT | trace flip to us | fight_play:666 | our-color cells fill hub to rim (9x6), white bits at the front | yes | psa1_take 0.5, lands 1.0 |
| Take (corp) | SEND IT | trace flip to corp | fight_play:679 | our cells break into bits drifting 40 px out | yes | psa1_take 0.5, lands 0 |
| Heal | SEND IT | trace heal | fight_play:717 | 14 green bits fly to the number, green ring | yes | psa1_heal 0.5 |
| Status / mark / guard up | SEND IT | trace virus or end-board increase | fight_play:754 | violet bits, sticker stamps from 2.2x; cleared: bits leave | yes | psa1_status 0.5 |
| Health / gain | SEND IT | trace health; rs / RAM up | fight_play:733 | bits into the hub (red lost, green gained), ring | yes | psa1_health 0.45, psa1_gain 0.4 |
| Block | SEND IT | ev.gb | fight_play:780 | BLOCK sticker runs into red bits, sparks; rebounds or tears in two | yes (ev.gb not in trace order) | psa1_block 0.6 |
| Shield up | SEND IT | seal / wall / plank added | fight_play:830 | blue-white shimmer sweeps the wedge | yes | psa1_shield 0.45 |
| Shield down | SEND IT | seal / wall / plank removed | fight_play:851 | 22 white 3 px squares scatter and fall | yes | psa1_shatter 0.4 |
| Spin | SEND IT | ev.spin / spin2 (incl. nudge) | fight_play:465 + set_spin_off fight_view:704 | wheel rotates, CUBIC ease, pencil hidden | yes | psa1_spin 0.45 |
| Pointed x2 | SEND IT | PRP2 double activation | as the action's beat, twice | second beat right after the first; no own effect | yes (beat) | per action |
| Corp special | SEND IT | purge, p3, crush_pen, thrown | fight_play:578 | white disc flash, alpha 0.35 | yes (placeholder) | psa1_flash 0.25 |
| RETAKEN label | SEND IT | replay.temp_label() | fight_view:1982 _draw_fx | PUNK word sticker, holds then fades | yes | temp_label 0.5 + hold 0.85 |
| New hand | turn start | _page_still / _start_flip :368 / :390 | page_flip.gd | old page peels over the new | yes | page_flip 0.55 |
| Win (TAKEN) | outcome | _rebuild :213 -> _play_win :1947 | fight_cine:314, fight_view:1970, stamp :1995 | TAKEN stamp drops from 2.6x; wheel shakes 7 px | yes | pcn2_taken_slap 0.22, taken_shake 0.3, win_pause 0.25 |
| Reward page | after win | CONTINUE | BRoomFx rise | page rises from the bottom | yes | pcn2_win_rise 0.5 |
| Loss | outcome | s.outcome == "lost" :211 | fight_view:1995 + _build_outcome :1118 | STATIC loss stamp | no: needs one beside _play_win :213 | none |

## B. Raid
Phases are string constants in b_raid_view.gd:23-26 (STEP_BRIEF, STEP_PLAN, STEP_PLAYBACK, STEP_AFTER), read via step() :497, copied in
b_raid_moments.gd:14-19. Playback: _process (:433) calls set_tick (:2517) every raid_move 0.5 s / play_speed; units glide by tick_u (:1615).
Default path: noir "holo" mode on the live city (holo_board_on = false, raid_noir_stage_look.gd:445); playback marks from RaidFeedLayer
(noir/raid_feed_layer.gd); BRaidBoard's playback marks are the old fallback; the board still draws snipe marks.
| Event | Phase | Trigger | Draw code | Drawn today | Code hook today | Time budget |
|---|---|---|---|---|---|---|
| RAID INCOMING on map | pending | raid called | b_map_view.gd:485-495 | static banner | yes | none |
| RAID INCOMING loading stamp | entering | Fx note | autoload/fx.gd:991, :1079 | amber stamp tilted -4 deg under CONNECTING | yes | raid_incoming_hold 1.2 |
| INCOMING bits transition | entering | RaidIncoming.play() | kit/raid_incoming.gd:87 | plate + INCOMING + 18 bits per side; NEVER CALLED (dev jump only) | yes, unused: call from the first STEP_BRIEF build | raid_incoming 0.6 |
| Briefing sticker | brief | moments build | b_raid_moments.gd:252 | static RAID INCOMING / <site> FELL sticker, x N chip, HQ STOP; billing plate (raid_view:1888) | yes | none |
| Noir / live blend, holo camera | brief to plan | _start_blend :1365, _holo_process :1563 | b_raid_view.gd:1386 _blend_apply | camera and grade cross-blend | yes | RaidNoirStageLook values |
| Pick a piece | plan | hold() :2478 | raid_view:744 _build_held_sticker, :813 _follow_held | held sticker rides the cursor | yes | none (raid_drag_arrow 0.4 unused) |
| Lit slots / reach / ghost | plan | board.held | b_raid_board.gd:206 _draw_slots (noir :331, RaidHoloDraw.cells), :751 _ghost, :950 _reach, :907 | amber hatch on legal slots, ghost on a tether, reach hatch | yes | raid_dock_circle 0.4 unused |
| Refused slot | plan | model.why -> refused, click_cell :2504 | board:699 _draw_hover | red struck circle + short word | yes | none |
| Placed / lifted | plan | click_cell :2488 intent.emit | none | NOTHING; board rebuilds | no: needs one at click_cell's emit | none |
| Start playback | plan to playback | SEND IT | none | cut; feed turns on | no: needs one in _rebuild on the step change | raid_approach 1.5 (unused) |
| Unit move | playback | set_tick + tick_u | feed:289 _units | discs and boxes with HP segments glide | yes | raid_move 0.5 per tick |
| Shot / hit | playback | frame.pops with from | feed:484 _tracers (board :968 fallback) | 3-layer tracer + end dot, HARM ring, -n chip over 3 ticks | yes | one tick; raid_hit_effect 0.2, raid_shot_stagger unused |
| Snipe on a post | playback | ev.snipes | board:1013 _draw_snipes | dashed red line, ring, -n badge (not in feed) | yes (board only) | one tick |
| Kill | playback | ev.kills | raid_look_skin.gd:1027 (pencil cross), board:973 | pencil X; in the feed the unit just vanishes | yes: kills_at (raid_look_marks:192) | none |
| Device fires | playback | pops with no source at a device | feed:580 _events, :630 _pop | 3 pulse rings (0.9 s wall clock), EVENT T+tt pop | yes | raid_bits_burst / slow_field / ice_grow / repair_rise unused |
| Barricade hit / broken | playback | frame.walls hp | board:989, feed:619 | hp bar; broken = struck grey bar + BROKEN pop | yes | none |
| Chain callout | playback | frame.calls | board:981 | NAME xN acid badge | yes | none |
| Breach / leak into core | playback | leaked units, core hp | feed:649 _zone_core | only the core bar changes | no: needs a per-unit event in feed _events from the frame diff | raid_breached_write 1.2 (unused) |
| HQ damage | end, after | HQ stop at last tick; a.hqDmg | moments:278, :373; raid_strip_look.gd:93 | static -1 stickers (max 3) or HQ -n | yes | none |
| Verdict HELD / LOST | last tick | _holo_verdict raid_view:2345 | feed:739 _verdict | slab slams from 1.8x with a white flash, ~2.1 s | yes | verdict_slam_s 0.16, verdict_flash_s 0.3 (look, not ui_motion) |
| Result | after | moments _build_result :311 | b_raid_moments.gd:311 | route called off pencil or TARGET ACQUIRED stamp | yes | raid_result_banner 0.3 unused here |
| Report | after | _place_report :3257 | raid_view:3273 Motion.slide_in | report page slides in 420 px | yes | raid_report_in 0.35, delay 1.0 |
| Kill tally | playback, after | tally() raid_look_skin:1046 | roster pencil | numbers per callsign | yes | none |
| Raid bots | all | PRS1 b_campaign_raid.gd:862 | as crew | no visual of their own | no | none |

## Events with no effect today
1. Combat: playing a sticker by click or number key (only a drag drop dissolves).
2. Combat: fight lost: static stamp, no cinematic.
3. Combat: corp specials (PURGE, boss phase 3, CRUSH/WAVE, thrown turn, FAILOVER, LOCK ON, SCRAMBLE, DISARM, JAM/STALL/BLACKOUT/REVERSE,
   counterattack): one shared white flash.
4. Combat: hit stopped by a seal or BULWARK, FIREWALL damage cut, TIME BOMB / LOCK countdowns, status decay or expiry: no resolver event
   (rules work needed for a hook).
5. Combat: nudge has no immediate effect; wheel_nudge / wheel_spin unused in campaign B.
6. Raid: INCOMING transition built but never called.
7. Raid: placing / lifting a piece and starting playback.
8. Raid: kills in the feed (unit vanishes), breaches / leaks into the core (only the bar changes).
9. Raid: ui_motion entries with no caller: raid_flip, raid_hit_effect, raid_step_gap, raid_step_beat, raid_phase_gap, raid_approach,
   raid_settle, raid_outcome_stagger, raid_shot_stagger, raid_threat_withdraw, raid_mark_write/hold/wipe, raid_breached_write,
   raid_bits_burst, raid_slow_field, raid_ice_grow, raid_repair_rise, raid_dock_circle, raid_drag_arrow, raid_continue_in.
10. Raid: used only outside the raid view: raid_route_write/wipe, raid_beacon_idle, raid_result_banner.
11. Raid timing split: verdict and device-pulse timings live in RaidNoirStageLook or the wall clock, not ui_motion.

Build will add the missing hooks (rows marked "no") as part of wiring each group.
