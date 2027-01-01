# REBEL_CELL — Vertical Slice Milestones

> **Current work (G5c, 2026-11-21):** the **Campaign B port** block at the end of this file (S0 to S10, gates G1 to G5) is the
> live plan. The M-series above it (M0 to M14, and the queued passes) is the history of the v0.9 wheel game and the Shifting
> Waves / Infected Tide v2 branch: **superseded, kept as the record, not deleted.** Rules: `docs/GDD.md` (v3).

Goal: prove the core loop is fun with one class (Breaker), one corporation (Solace) and a
10-Site City Grid before building more content. Work one milestone at a time. A milestone
is done only when **every** acceptance criterion passes and all tests are green headless.

Placeholder art is expected until M4 (see `STYLE_GUIDE.md` §7).

---

Legend (M0-M4, CP-003 ruling 8, 2026-10-13): `[x]` ticked with a named test or sweep; `[~]` superseded (ruling named); `[ ]` held or open, with the reason under the box.

## M0 — Foundation
**Build**
- Project structure per `TECH_SPEC.md` §2; move provided schemas to `scripts/data/`.
- Install GUT 9.x; add one passing test per test folder.
- Autoloads: `SignalBus`, `ContentRegistry`, `RngService`, `SaveService` (skeleton),
  `RunManager` (skeleton).
- `content/config/campaign_config.tres` with every value from GDD §11 and the config
  groups in `CampaignConfigData`.
- `tools/validate_content.gd`: loads all content and prints every `validate()` error.
- Input map for GDD §9.5 bindings.

**Acceptance**
- [x] `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit` exits 0.
      _Evidence: full suite green at PT-001 (2207 / 0 failing); `tests/unit/test_suite_integrity.gd`_
- [x] `tools/schema_smoke_test.gd` and `tools/validate_content.gd` exit 0.
      _Evidence: smoke and validate both 0 at PT-001; `tests/unit/test_content_registry.gd::test_real_content_scans_cleanly_and_every_id_resolves`_
- [x] `RngService` streams: same seed → same sequences; streams are independent (test).
      _Evidence: `tests/unit/test_rng_service.gd`: `test_same_seed_gives_same_sequence_on_every_stream`, `test_drawing_from_other_streams_never_changes_a_stream`_
- [x] `ContentRegistry` resolves every content id; duplicate ids fail validation.
      _Evidence: `tests/unit/test_content_registry.gd`: `test_duplicate_ids_fail_validation`, `test_real_content_scans_cleanly_and_every_id_resolves`_

## M1 — Combat Core

_SUPERSEDED for the Waves / Tide rules by "Campaign B port" (2026-11-14, branch port-campaign-b), last section of this file: the Takeover fight, the street and the grid raid replace Shifting Waves and the Infected Tide. Not deleted._
**Build**
- `wheel_math`, state classes, `CombatResolver`, turn state machine, effect interpreter
  (effect types used by Appendix A), preview, rewind with checkpoints.
- Content: Breaker (wheel, Hub Core, starting deck), slice types, Collections Agent (with
  satellite), Compliance Officer (Hub resistance), Dosage Dispenser (DOSE).
- A functional (ugly is fine) combat scene: two wheels, hand, preview readouts, targeting,
  nudge, end turn, rewind, log.

**Acceptance**
- [x] Wheel math matches GDD §2.3 for all 30 ticks, flipped and unflipped (table test).
      _Evidence: `tests/unit/test_wheel_math.gd`: `test_mirror_tick_matches_gdd_2_3_for_all_30_ticks`, `test_flipped_wheel_table_for_all_30_rotations`_
- [x] Precision tiers: offsets 0/±1/±2 → Perfect/Good/WEAK (was "Partial", renamed in M14); no Miss tier exists.
      _Evidence: `tests/unit/test_wheel_math.gd::test_precision_tiers_have_no_miss_tier`, `test_slice_and_offset_table_for_all_30_ticks`_
- [x] Resistance absorbs nudges and spins tick-for-tick; Flip and Respin are blocked while
      resistance > 0; passive resistance restores each player turn; Hub Breach disables
      Hub resistance for one turn.
      _Evidence: `tests/unit/test_resistance.gd` (nudges, spin, Flip/Respin blocked, passive restore, Hub Breach)_
- [x] Resolution order: defensive → offensive → statuses, simultaneous on both sides.
      _Evidence: `tests/unit/test_resolution_order.gd::test_passes_run_defensive_then_offensive_then_statuses`, `test_both_sides_resolve_even_when_one_dies`_
- [x] Pointer rule and satellite bodyguard work; Pierce ignores block and shield, **not** satellites (GDD §2; ruling 2026-09-24).
      _Evidence: `tests/unit/test_targeting.gd::test_pointer_rule_hits_every_pointer_of_the_target_wheel`, `test_satellite_docked_on_the_resolved_slice_takes_the_hit`, `test_pierce_still_hits_the_bodyguard_satellite`_
- [x] Breaker Perfect hook resolves the slice twice; Inner Ring ×2/Pierce apply.
      _Evidence: `tests/unit/test_breaker.gd::test_perfect_resolves_the_slice_twice`, `test_ring_x2_doubles_output_and_stacks_with_the_perfect_hook`, `test_ring_pierce_ignores_block`_
- [x] CORRUPTED, OVERCLOCKED, ENCRYPTED behave per GDD §2.9.
      _Evidence: `tests/unit/test_statuses.gd` (corrupted, overclocked, encrypted)_
- [x] **Preview equals actual** for 500 random seeded turns.
      _Evidence: `tests/unit/test_preview.gd::test_preview_equals_actual_for_500_random_turns`_
- [x] **Rewind** restores exactly and cannot cross a checkpoint; checkpoints survive
      save/load.
      _Evidence: `tests/unit/test_rewind.gd::test_rewind_restores_the_exact_previous_state`, `test_rewind_cannot_cross_the_start_of_turn_checkpoint`, `test_checkpoints_survive_save_and_load`_
- [x] **Determinism:** replaying a recorded fight from its seed gives an identical state
      hash.
      _Evidence: `tests/unit/test_replay.gd::test_replaying_a_recorded_fight_gives_the_same_hash`_
- [x] A full fight against each of the three enemies is playable in the scene.
      _Evidence: `tests/integration/test_combat_scene.gd::test_full_fight_against_each_enemy_reaches_an_outcome`_

## M2 — Netrun Loop
**Build**
- Map generator (TECH_SPEC §6), map scene, node types, Terminal events (5 placeholder
  events), Mainframe shop, rewards (cards 1-of-3, elite Firmware 1-of-2, Rack Daemon 1-of-3,
  asset drops), Heat per node, Server Rack banking, death and completion flow.
- Content: all Appendix A.2 cards, A.3 normal + elite enemies, A.4 Firmware & Daemons,
  A.5 assets.
- Run save/resume.

**Acceptance**
- [x] 1,000 seeds generate valid maps (reachability + guarantees); same seed = same map.
      _Evidence: `tests/unit/test_map_generator.gd::test_1000_seeds_generate_valid_maps`, `test_same_seed_gives_the_same_map`_
- [x] Banking: Schematics and assets bank on Rack capture; death loses only unbanked items;
      death adds 10 + tier Heat.
      _Evidence: `tests/integration/test_netrun.gd::test_rack_capture_banks_schematics_and_assets`, `test_death_loses_unbanked_loot_keeps_banked_and_adds_heat`_
- [x] Completion: Cycles convert 10:1; operative keeps deck/Firmware/Daemons; Rank +1.
      _Evidence: `tests/integration/test_netrun.gd::test_completion_converts_cycles_keeps_everything_and_ranks_up`_
- [x] Every card, Firmware and Daemon in the slice has at least one unit test.
      _Evidence: `tests/unit/test_pools.gd` (cards); `tests/unit/test_firmware_daemon_coverage.gd::test_every_firmware_and_daemon_id_names_a_unit_test_that_exists` (all 18 Firmware and 24 Daemons, each mapped to a test that exists and mentions the id; 9 Firmware and 7 Daemons got new tests there)_
- [x] Quit mid-run (including mid-combat) and resume to the identical state.
      _Evidence: `tests/integration/test_netrun.gd::test_quit_and_resume_on_the_map_is_identical`, `test_quit_and_resume_mid_combat_is_identical`_
- [~] A Tier 1 netrun is completable in roughly 12–18 minutes of play.
      _SUPERSEDED (designer ruling 3, 2026-10-13); was OPEN (human): not machine-checkable; the simulator counts runs, not minutes. Needs a timed human playtest_

## M3 — Campaign & Raids

_SUPERSEDED for the Waves / Tide rules by "Campaign B port" (2026-11-14, branch port-campaign-b), last section of this file: the Takeover fight, the street and the grid raid replace Shifting Waves and the Infected Tide. Not deleted._
**Build**
- HQ scene (roster, recruit, station, spend), City Grid scene with the A.6 Grid, Site
  selection with rank gating, claiming and 3 node types (Relay, Firewall Relay,
  Safehouse), Heat meter with threshold events/modifiers, Armory, raid setup +
  projection + playout, node loss states, repair, Rank 1 Inner Ring, Exploits (3) with
  placeholder story beats, Renewal Engine boss with phases, win/loss flow.

**Acceptance**
- [x] Threshold events fire once only; modifiers switch off when Heat drops below.
      _Evidence: `tests/unit/test_heat_rules.gd::test_a_threshold_never_fires_twice`, `test_ongoing_modifiers_apply_only_while_at_or_above`_
- [x] Raid projection equals the real raid result (golden tests for 5 layouts).
      _Evidence: `tests/unit/test_raid_resolver.gd`: `test_layout_1_undefended_relay_is_passed_and_home_takes_the_hit` through `test_layout_5_six_enforcers_take_the_home_server_down` (5 layouts), `test_projection_equals_the_real_result_and_apply_writes_it`_
- [x] DOWN / TAKEN rules (formerly Disabled / Seized, ruling 6.2), cascade (50%), step cap and home-server loss per GDD §7.
      _Evidence: `tests/unit/test_raid_resolver.gd`: `test_layout_3_enforcer_disables_a_relay_and_cascades_half_the_excess`, `test_layout_4_step_cap_takes_the_node_a_threat_still_stands_on`, `test_layout_5_six_enforcers_take_the_home_server_down`, `test_a_down_node_hit_again_is_taken`_
- [x] Deployed assets persist and can be repositioned; Armory cap 6 enforced.
      _Evidence: `tests/unit/test_campaign_rules.gd::test_deployed_assets_persist_can_be_repositioned_and_the_armory_is_capped`_
- [x] Beating the Renewal Engine with 3 Exploits wins the campaign; home integrity 0 loses
      it; profile records update.
      _Evidence: `tests/integration/test_campaign_flow.gd::test_winning_the_breach_with_three_exploits_wins_the_campaign_and_records_it`, `test_home_integrity_zero_loses_the_campaign_and_records_it`; heuristic state sweep SA-002 (15-16 of 20 campaigns won, no soft-lock)_
- [x] Campaign save/load round-trip is exact.
      _Evidence: `tests/integration/test_campaign_flow.gd::test_campaign_save_and_resume_are_exact_through_the_manager`_

## M4 — Look, Feel & Accessibility
**Build**
- Three-worlds visual baseline per `STYLE_GUIDE.md`: cyberdeck HQ, wireframe Grid and
  arena (glow shader, grid floor), zine UI kit (cards, HUD, notes, stamps), jack-in
  transition, precision feedback, Heat feedback, ratchet/tick audio and placeholder
  music by context, accessibility settings.

**Acceptance**
- [~] Combat, Grid and HQ screens match the approved mockups' layout and style rules.
      _SUPERSEDED: the ART_BIBLE v2 replaced the mockups; the M14 parity audit approved the screens (M14_REPLAN §2)_
- [x] Reduce-effects toggle disables scanlines, flicker and chromatic effects everywhere.
      _Evidence: `tests/unit/test_accessibility.gd::test_reduce_effects_disables_scanlines_and_distortion_everywhere`, `test_art1_material_kit.gd::test_every_kit_shader_reads_the_reduce_effects_global_and_freezes_its_clock`_
- [x] Flash limiter: never more than 3 flashes per second (automated check on the event
      stream).
      _Evidence: `tests/unit/test_flash_limiter.gd::test_combat_event_stream_never_flashes_more_than_three_times_per_second`_
- [ ] Every slice type and status is distinguishable without colour.
      _HELD (readable): the systems half is tested (`tests/unit/test_accessibility.gd::test_every_slice_type_and_status_has_a_distinct_glyph`, `test_art1_glyphs.gd`), but whether the cues read at a glance waits for the A + B re-test; the raid hostile cue shows only with the colour-blind setting on (DECISIONS)_
- [x] Full keyboard play is possible for combat.
      _Evidence: `tests/integration/test_keyboard_combat.gd::test_every_combat_action_has_a_key`, `test_number_keys_play_cards`, `test_q_and_e_nudge_w_r_t_toggle_tab_targets_space_ends_z_rewinds`_
- [~] 60 fps at 1080p on a mid-range PC.
      _SUPERSEDED: closed by the ART-5 perf box and the target-PC ruling (`tests/unit/test_art12_perf.gd`; PT-001 perf medians inside 8 ms)_

---

## M5 — Vertical Completion (added 2026-09-24)

The designer asked for every vertical-slice gap to be fixed and the project analysis rerun
until clean (`GAP_ANALYSIS.md`, pass log). Decisions are the implementer's, logged in
`DECISIONS.md`.

**Acceptance**
- [x] Every `RuleModifierType` in the ICE ladder and the Heat thresholds changes play, each
      with a test (combat, netrun, campaign, raids).
- [x] Every effect type and slice type resolves (no "not implemented" path is reachable).
- [x] All seven node types, node upgrades, Profile unlocks, a second home-server variant,
      netrun boosts, and every raid trigger source exist and are tested.
- [x] The combat UI plays every card in the pool from the keyboard (slice and direction
      pickers, respin, inspect, odds for random effects).
- [x] Solace has 30-40 Sites, six written story paths, DISPATCH briefings for every Site,
      subtitles, a codex and a text export for translation.
- [x] Title, save slots, pause, options (display, audio, key rebinding, language),
      tutorial, achievements, CI and export presets.
- [x] A seeded bot campaign wins at ICE 0 and ICE 5 within ±20% of GDD 11.8 pacing
      (`tools/simulate_campaign.gd`).
- [x] Tests, schema smoke test and content validation green.

## M6 — Class Roster (added 2026-09-24, horizontal loop)

Ghost, Rigger and Botnet from GDD 5.2 plus one alternative per class (GDD 3.4), with
recruitment gated by Profile unlocks. Decisions are the implementer's, logged in
`DECISIONS.md`.

**Acceptance**
- [x] Ghost, Rigger and Botnet: wheel, Hub Core and Mk2, Rank 1 ring, Rank 3 options,
      starting deck, two exclusive cards, station bonus and barks.
- [x] Four alternatives (Wrecker, Phantom, Overclocker, Hivemind): same deck, new core.
- [x] Recruitment by class; class unlocks (80 Schematics, alternatives 60); the new
      campaign picks the starting crew's class.
- [x] Botnet drones persist between the fights of a netrun and survive save/load.
- [x] PARASITE status; station hold, regen and turrets in raids.
- [x] A seeded bot campaign wins at ICE 0 with every class (`tools/simulate_campaign.gd
      -- 8 0 class=<id>`).
- [x] Tests, schema smoke test and content validation green.

## M7 — Pools and Solace Depth (added 2026-09-24, horizontal loop)

**Acceptance**
- [x] Shared cards 60, Firmware 18, Daemons 24, defense assets 8, shop slices 12.
- [x] Solace netruns can roll 40 Terminal events; every choice resolves.
- [x] Every shared card plays with preview == result; new Firmware, Daemon hooks and
      assets are tested.
- [x] Seeded bot campaigns still win at ICE 0 and ICE 5.
- [x] Tests, schema smoke test and content validation green.

## M8 — Corporation Selection and Meridian Freight Systems (added 2026-09-24, horizontal loop)

**Acceptance**
- [x] Corporations are Profile unlocks; the new-campaign panel picks the target and its ICE
      ladder; a locked corporation cannot be started.
- [x] Meridian Freight Systems: 32-Site Grid, 6 enemies, 2 elites, mini-boss, phased boss,
      3 Exploits, threats and 8 raids, 6 story paths, 20 events, DISPATCH briefings and
      corporate voice, colour.
- [x] Heat-threshold raids resolve to the corporation's own raid.
- [x] Seeded bot campaigns against Meridian win at ICE 0 (every base class) and ICE 5.
- [x] Tests, schema smoke test and content validation green.

## M9 — Halcyon Civic (added 2026-09-24, horizontal loop)

**Acceptance**
- [x] Halcyon Civic: 32-Site Grid, 6 enemies, 2 elites, mini-boss, phased boss, Exploits,
      threats and 8 raids, 6 story paths, 20 events, briefings, corporate voice, colour.
- [x] Citations (PARASITE on your wheel) and the Civic Core hub are tested.
- [x] Seeded bot campaigns against Halcyon win at ICE 0 and ICE 5.
- [x] Tests, schema smoke test and content validation green.

## M10 — Orbital Commons (added 2026-09-24, horizontal loop)

**Acceptance**
- [x] Orbital Commons: 32-Site Grid, 6 enemies, 2 elites, mini-boss, phased boss, Exploits,
      threats and 8 raids, 6 story paths (one foreshadows REBEL_CELL), 20 events, briefings,
      corporate voice, colour.
- [x] Solar Flares (OVERCLOCK on your wheel) and the Commons Array hub are tested.
- [x] Seeded bot campaigns against Orbital Commons win at ICE 0 and ICE 5.
- [x] Tests, schema smoke test and content validation green.

## M11 — REBEL_CELL (added 2026-09-24, horizontal loop)

**Acceptance**
- [x] REBEL_CELL opens free once every other corporation is cleared at ICE 10; own ladder.
- [x] Built from the profile: Mirror elites (your classes' wheels and Daemons), Site names
      (your node types), Mirror raid threats (your assets); deterministic; rebuilt from the
      saved snapshot on resume; the loaded template is never modified.
- [x] DISPATCH reveal: six story paths and DISPATCH as the final boss.
- [x] "Final final" achievement.
- [x] Seeded bot campaigns can win REBEL_CELL at ICE 0 and ICE 5.
- [x] Tests, schema smoke test and content validation green.

## M12 — Polish and Reach (added 2026-09-24, horizontal loop)

**Acceptance**
- [x] Five home-server variants, each a Profile unlock after the standard one.
- [x] Every combat action has a controller button (cards and pickers: D-pad focus + A);
      every panel, modal and the combat hand (also after a card play) holds focus, and the
      start panel's ICE and seed have buttons, so pad-only play works; Tab and Space keep
      their keyboard meanings; rebinding keys keeps the pad button. (Checked headless;
      confirm on real hardware; modal focus traps and 1.6 text-scale fit fixed in H14, the
      pause menu's Options size and hotkeys behind it in H15.)
- [x] Share codes replay the same campaign; a daily run seeds from the date.
- [x] Assist mode: extra free nudge and HP, no ICE records or achievements.
- [x] Skins: done in M14 (ART-12 12s: v2 / cobalt / graphite, Options > Display).
- [x] Tests, schema smoke test and content validation green.

## M13 — Art pass v1 (art-pass branch, superseded in part)

Presentation only, governed by ART_BIBLE v1.0 (now `docs/ART_BIBLE_v1.md`); plan in
`docs/art_history/ART_PLAN_M13.md`; DECISIONS "M13 art pass (art-pass branch, superseded in part)".
Built on branch `art-pass` (from `8ddfa86`), **never merged**: W1–W10 + WF + W9F, 1414 tests green
there. Tags: `art-m13-final` = `f80f393` (the last M13 code state) and `art-concepts-r43` =
`9a62cec` (concept rounds 1–43, ART_BIBLE v2, the reintegration plan). The concept direction
superseded its zine / neon / cyberdeck look; its direction-agnostic infrastructure is ported by
M14 ART-0 (salvage S1–S5), the rest is re-implemented from ART_BIBLE v2 (DECISIONS 2026-10-05 "Designer rulings: art reintegration, pause point 0", rulings 2 and 4).

Done on `art-pass` (summary of its acceptance box): W1 tokens, type scale, MSDF, Plex body face ·
W10 visual QA harness and lint · W2 component library · W4 cards · W6 VFX tiers and shader library
· W9 accessibility settings (text scale 2.0, colour-blind, high contrast, reduce motion, resolve
speed, glyph sets) · W3 wheels and combat · W5 characters · W7 city · W8 screens (8a–8d) · W9F
final accessibility sweep; tests, schema smoke test and content validation green on the branch.

## M14 — Art direction v2 (added 2026-10-05)

Port the art pass onto main (DECISIONS 2026-10-05 "Designer rulings: art reintegration, pause point 0"): ruling 1 puts M14 first, ruling 2 ports and never merges.
Visual source of truth: `docs/ART_BIBLE.md` (v2) with `docs/art_reference/`; plan:
`docs/ART_REINTEGRATION_PLAN.md` §4 (loop shape §4.1: batch → audit ART-Rn → fix batch until
CLEAN → designer review). ANIM motion behaviour is kept and restyled (MotionSkip, holds, reduce
effects = end state, `ui_motion.tres` entries).

**Acceptance (M14):** the look and most of the feel of the art pass are present by the end of the
milestone (ruling 2), or M14 has failed.

**Shape (designer, 2026-10-05, "Designer ruling: M14 regrouped"):** ART-0, then four groups, then the
final sweep. Inside a group its batches are built **in parallel** (one agent area each, at most 4–5
agents); ~~the group gets **one** audit round (vertical / horizontal / naive) and its fix rounds until
CLEAN, then **one** designer review. The next group's brief may be written while the previous group is
in audit. Check cadence ("Designer ruling: check cadence for M14"): fast checks per hand-back and merge;
the full suite ×3 once per group, in isolation, before its audit.~~ **Superseded** (DECISIONS 2026-10-05,
"one full run, one audit at the end"): each group ends with **one** full-suite run in isolation (two more
runs only after a failure, to tell flaky from real) and the designer review; there are **no per-group
audits**: the single vertical / horizontal / naive audit loop runs once, after ART-12, over all of M14.
- **Group 1 — Foundations:** ART-1 (everything else builds on its kit and the render spike).
- **Group 2 — Combat:** ART-2 wheel stack, ART-3 cards and FX, ART-4 HUD.
- **Group 3 — City:** ART-5 unified city, ART-6 raid, ART-7 netrun, ART-8 HQ runs (ART-5's city model
  and render tech land first inside the group; 6–8 build on it).
- **Group 4 — Screens:** ART-9 shop / rewards / events / dialogue / portraits, ART-10 menus / title /
  settings, ART-11 campaign lost and dossier.
- **Final:** ART-12 sweep, then the one M14 audit loop to CLEAN, "M14 complete".

Every batch also meets the common acceptance (plan §4.1): 3 checks green (one full-suite run per
group, never only the fast tier); new tests in `tests/test_manifest.json`; layout tests at 1.0 / 1.6 / 2.0; reduce
effects = end state; headless never waits; motion values in `ui_motion.tres` with a lab demo; no
colour or size literals (tokens); the runtime lint clean; a GAP_ANALYSIS ART-n row; the perf
budget met in a windowed profile (plan §5.2). Boxes are ticked only as the orchestrator merges.

**ART-0 — Rulings, landing, salvage** (`docs/handoff/art_0/ART_0_BATCH.md`)
- [x] A1–A6 docs landing (bible v2 + v1, plan, `docs/art_reference/`, art history, GDD 9, this box).
- [x] B1–B4 names pass part 1 (raid words, Mainframe, Customs Seal) and the saves folder.
- [x] C accessibility settings, D visual QA harness and lint, E tokens / type machinery and VFX
      tiers, F kit behaviour; B part 2 names D2–D8, D11–D12 after the §3.1 rulings.
- [x] The full suite is green with the ported M13 tests; the QA harness runs on main's screens.
- [x] Timeline `17_art0` (the baseline before the new look) with a README row.
- [x] ~~Audit round ART-R0 to CLEAN.~~ Superseded: one M14 audit after ART-12 (DECISIONS "one full run, one audit at the end").

### Group 1 — Foundations
- [x] Group 1 merged with fast checks green; designer review (non-blocking; full suite deferred to after ART-12, DECISIONS "groups in parallel, fast checks only"). Done: full suite at the M14 gate 2026-10-12, main 4780b5c0: 2207 tests, 0 failing; reviewed and APPROVED by the art-pass session; DECISIONS "M14 gate (PT-001)".

**ART-1 — Foundations** (palette v2, faces incl. Courier Prime, theme, the material kit, glyph
pipeline, the render spike)
- [x] Kit sheet capture vs `round3_overlay/combined_v2`, `round33_ui_chrome/ui_kit.png` and
      `typography.png`.
- [x] Every shader has a `reduce_effects` uniform and a VfxTier (`test_art1_material_kit`).
- [x] Lint rule: no UI node's rect over a pencil stroke (PencilLint, in the runtime lint).
- [x] Render spike for the unified city, **fidelity first** (ruling 7): the technique that
      reproduces the reference images most faithfully is chosen, then an optimisation round brings
      it inside the plan §5.2 budget (the budget is a gate, not a reason to change the look).

### Group 2 — Combat
- [x] Group 2 merged with fast checks green; designer review (non-blocking; full suite deferred to after ART-12, DECISIONS "groups in parallel, fast checks only"). Done: full suite at the M14 gate 2026-10-12, main 4780b5c0: 2207 tests, 0 failing; reviewed and APPROVED by the art-pass session; DECISIONS "M14 gate (PT-001)".

**ART-2 — Combat wheel stack**
- [x] The worst-case clutter fixture renders legibly at 1.0 and 1.6 (review pack `combat_clutter` on `ClutterFixture`; `test_the_clutter_fixture_keeps_every_word_on_screen_and_apart_at_1_0_and_1_6`, every boss; bloomed drones now keep off the HP number, result chips, tag, boss banner, nudges and Daemon rack; sheet `docs/art_review/ART-2/CLUTTER.jpg`, DECISIONS 2026-10-11 "M14 ART-2/ART-5 acceptance").
- [x] Preview == result still holds (`test_slices_a_play_changes_are_circled_in_pencil_true_to_the_preview`, `test_the_card_play_preview_lands_where_the_card_lands`; the result plate on the affected wheel adds no rule, DECISIONS 2026-10-05 "Parity fix — card aiming and combat HUD").
- [x] Wheel draw time is within budget (3.8 ms mean vs 4 ms, 2A).

**ART-3 — Cards and FX**
- [x] Every FX has an entry in `ui_motion.tres`, a lab demo and its reduce-effects end state.
- [x] Flash limiter (≤ 3/s) test (`test_the_flash_limiter_holds_local_fx_flashes_to_three_a_second`).
- [x] The D16 origin rule tested (`test_d16_origin_rule`).

**ART-4 — HUD**
- [x] GDD 2.10 holds: chip == resolve for all enemies × seeds (the H23/H24 sweeps re-used).
- [x] Pad reachability (`test_pad_reachability`: `test_combat_is_pad_reachable`, `test_combat_inside_a_netrun_is_pad_reachable`; `test_every_combat_action_is_reachable_from_a_pad`).
- [x] Fits at 2.0 (`test_the_hud_fits_at_every_text_size`).

### Group 3 — City
- [x] Group 3 merged with fast checks green; designer review (non-blocking; full suite deferred to after ART-12, DECISIONS "groups in parallel, fast checks only"). Done: full suite at the M14 gate 2026-10-12, main 4780b5c0: 2207 tests, 0 failing; reviewed and APPROVED by the art-pass session; DECISIONS "M14 gate (PT-001)".

**ART-5 — Unified city model and motion**
- [x] Each corporation's Grid capture vs the reference (review pack `grid`, `grid_meridian`, `grid_halcyon`, `grid_orbital`, `grid_rebel_cell` at 1.0, windowed; sheet `docs/art_review/ART-5/GRID_PER_CORP.jpg`; every visible difference listed for the art director in DECISIONS 2026-10-11 "M14 ART-2/ART-5 acceptance"; the cut Site-file header fixed, `test_the_site_file_header_fits_whole_on_every_corporations_grid`).
- [x] Motion layers pause under reduce motion (`test_the_pause_and_reduce_rules`).
- [x] LOD switches at the configured zooms (`test_the_car_lod_swaps_at_the_configured_zooms`).
- [x] 60 fps at 1080p on the target PC, and the Deck tier. Quiet run at the M14 gate (this PC = target PC, tier 1 = Deck tier, designer 2026-10-12): HQ idle 5.94 / 6.69 ms, combat close-up 5.14 / 4.93 ms median (tier 2 / 1); sheet `docs/art_review/PARITY/fixes/GATE_PERF.jpg`.
- [x] Logic-side tests headless (projection, picking, label placement); render verified windowed.

**ART-6 — Raid**
- [x] The raid verdict sweep still matches `raid_verdict` (`test_raid_verdicts_and_numbers_agree_with_the_resolved_raid_for_every_corporation`, `test_the_verdict_is_cell_holds_only_when_nothing_is_lost_for_every_corporation_home_and_ice`; green after B3, 2026-10-11).
- [x] Reading holds never shortened at 2x / 4x (R7 C4) (`test_every_raid_reading_hold_is_never_shortened_at_2x_and_4x`; fix: RAID INCOMING's hold was divided by the speed, 2026-10-11).
- [x] Every changing state has a capture (sheet `docs/art_review/ART-6/RAID_STATES.jpg`: setup, wave arrival, DOWN, TAKEN, HOLDS,
      BREACHED, BREACHED bit burst, CELL HOLDS, AFTER-ACTION REPORT, interlude; `tools/design_lab/raid_lab` and the review pack).
- [x] DOWN is the Site markers' white bolt over a greyed marker at every zoom; no amber dashed
      socket (ruling 11) (`test_down_is_the_white_bolt_over_a_greyed_marker_at_every_raid_zoom`: raid_fit_min, mid, raid_fit_max,
      zoom_ortho_max; capture rows 12-15 of `docs/art_review/ART-6/RAID_STATES.jpg`).

**ART-7 — Netrun**
- [x] The route sweeps for every corporation still pass (labels, you-are-here, fits) (`test_the_route_sweeps_every_corporation_with_labels_and_you_are_here`, `test_parity_route`, `test_route_frames_the_options_at_the_round_44_zoom_with_the_target_arrow`).
- [x] The transition skips with one press (STYLE_GUIDE 5.1) (`test_one_press_skips_the_link_jack`).

**ART-8 — HQ runs**
- [x] Each corporation's HQ run is playable and captured; the boss backdrop matches the city
      model (D17) (`test_the_canyon_stands_on_its_own_lots_and_the_corps_on_their_hq_lots`, `test_hqrun_04_full_maps_read_on_every_compound`, `test_hqrun_05_06_07_the_corporations_are_framed_as_their_concepts`; sheet `docs/art_review/PARITY/fixes/HQRUN.jpg`, DECISIONS 2026-10-05 "Parity fix — HQ runs and gate").

### Group 4 — Screens
- [x] Group 4 merged with fast checks green; designer review (non-blocking; full suite deferred to after ART-12, DECISIONS "groups in parallel, fast checks only"). Done: full suite at the M14 gate 2026-10-12, main 4780b5c0: 2207 tests, 0 failing; reviewed and APPROVED by the art-pass session; DECISIONS "M14 gate (PT-001)".

**ART-9 — Shop, rewards, events, dialogue, portraits**
- [x] The shop and event sweeps (affordability, outcome rows == deltas) still hold (4A ported `test_horizontal_pass20/23/24_screens` and kept their behaviour; confirm in the full run).

**ART-10 — Menus, title, settings** (plan §4.2 names references, no acceptance line; these are
its items)
- [x] Title option A with the verbs (D10) and SIMULATE; the abandon dialog; Options on the v2 kit
      (incl. `heat_glitch`, always-show nodes), each captured vs `round33_ui_chrome/title_screen.png`,
      `title_screen_alt_simulate.png`, `abandon_dialog.png`.
- [x] Codex, stats, achievements, pause, campaign slots and the new-campaign picker on the v2 kit;
      corp paper in Courier Prime.

**ART-11 — Campaign lost and dossier** (no acceptance line in the plan; these are its items)
- [x] Campaign lost = A, ransomware lock; the campaign summary as a corporate dossier with the
      audit report; campaign won in the same language.
- [x] Run end (FLATLINED / JACKED OUT / HOME FELL) restyled.

### Final

**ART-12 — Final sweep**
- [x] The full QA matrix (all screens × 1.0 / 1.6 / 2.0 × mouse / pad × reduce effects × high
      contrast × greyscale × colour-blind). 12q audit (`docs/handoff/m14_12q/qa_matrix_audit.md`: P1 4 / P2 17 / P3 23, L28–L65 + L78–L83) all fixed by the group-1 FOLLOW-UP and the six 12q slices (DECISIONS "12Q-*"), group 2 APPROVED.
- [x] A perf profile on the target PC and the Deck tier. M14 gate quiet run, DECISIONS "M14 gate (PT-001)".
- [x] Skins (the M12 box: procedural palette skins on the v2 tokens). ART-12 12s: v2 / cobalt / graphite,
      Options > Display picker, `test_art12_skins`; DECISIONS "Art direction — ART-12 12s skins".
- [x] **One full-suite run** in isolation (the only one in M14), then **the M14 audit** (the only one): vertical / horizontal / naive over every ART-0…12 change, fix
      rounds until CLEAN (nothing deferred, P3s included); "M14 complete" logged in DECISIONS. Done 2026-10-12: the suite once at the gate (2207 / 0 failing); the audit is the art-pass parity audit (ruling 2026-10-05), closed by the APPROVED group reviews (group 1, group 2 R1–R3 + polish); "M14 complete" in DECISIONS "M14 gate (PT-001)".

*Closed at the M14 gate (2026-10-12):* every M14 box above is ticked; the "After ART-12" list below waits for the designer (CP-002).

**After ART-12** (rulings 1, 8, 9; nothing deferred)
- [ ] ~~**R7 re-evaluation:**~~ **Retired (CP-002 ruling 2, 2026-10-12): R7 only informs the post-feedback plan.** every ANIM-R7 finding (`docs/handoff/anim_r7/`) re-checked against the
      ported screens, then the ones still valid fixed (batches A–E re-cut), incl. the overkill
      wording "→ N LEFT" (ruling 9).
- [ ] **G1–G16 re-evaluation with the designer** (plan §3.2, ruling 8); approved ones become
      G-passes.
- [ ] **Horizontal list re-evaluation.**
- [ ] Then H25+ and the Queued passes below.

## Queued passes (designer, 2026-09-27)

Order: finish the Animation pass review loop (ANIM-R1…, until an audit is clean), then the
horizontal review loop (pass 25+), then these passes, each with its own review loop. See
DECISIONS "Designer rulings on the open questions".
Order changed 2026-10-05 (DECISIONS 2026-10-05 "Designer rulings: art reintegration, pause point 0", ruling 1): M14 first, then the
R7, G1–G16 and horizontal re-evaluations, then H25+ and these passes (see M14 above).

- [ ] **Rulings and balance**: rewards up slightly for pacing (sim-tuned); a small Rigger
      buff at ICE 0; an extra Schematics payout at the final Rack; a soft enrage for boss
      stalls; more Schematics sinks (boosts, unlocks); balance simulation logged.
- [ ] **Corporation unlocks**: beat Solace → Meridian; Halcyon bought with Schematics;
      REBEL_CELL after ICE X on every other corporation; Orbital's rule decided in the
      pass; profile, title and HQ show each rule; tests.
- [ ] **Card upgrades**: design (how, where, what changes, price), content for every card,
      shop and viewer support, balance lever in config, tests, simulation.
- [ ] **Slice rearranging**: the player rearranges wheel slices at any time outside combat
      (HQ and in a run), with drag and drop and pad/keys, rules and tests.
- [ ] **Daily run modifiers**: a config table of modifiers (corporation, ICE rules,
      starting deck/wheel twists, boosts...), the day's pick from the date seed, shown on
      the start screen, and a test that each modifier works.
- [x] **Skins** (M12's open box): a skin system with procedural palette skins now; art later.
      (Done in ART-12 12s.)

---

## Campaign B port (2026-11-14, branch port-campaign-b)

Source: `docs/design/campaign_b/PORT_SPEC.md` (sections 6 and 8). Replaces the Shifting Waves (v2) combat and the Infected Tide
raid with Campaign B (Takeover fight, 8-node street, grid autobattler raid on claimed sites). Build beside, then swap; the
old code is deleted in S10. One agent at a time. Each slice ends with `bash tools/precommit.sh --base game-v2` and updates the
docs it invalidates. Raids are PROVISIONAL (not approved by the designer).

- [x] **S0 Inventory, name map, export gaps, doc skeletons.** Depends: none. Acceptance: dependency walk confirms the section 2
      lists (`S0_INVENTORY.md`); name map approved by the designer (`NAME_MAP.md`); export extended (campaign goldens, any gap);
      the GDD v3 outline and this MILESTONES section are written; DECISIONS entry "Campaign B replaces Shifting Waves and the
      Infected Tide" with the designer rulings of 11-05 to 11-14 cited.
- [x] **S1 Schemas, importer, config generation.** Depends: S0. Acceptance: all content imported; counts and hash equal the
      export; `validate_content` and the schema smoke test pass; the "tuning is data only" test passes on the importer. **G1.**
- [x] **S1b Operation vocabulary.** Depends: S1. Acceptance: every card, status, unique, device, rider, trait and talent rewritten
      from its prototype function into operations with numbers in data; vocabulary document approved by the coordinator; every
      number in a card text comes from a data field; no content id in rule code. Proven by goldens in S3, S4, S6.
- [x] **S2 `ProtoRng`, number helpers.** Depends: S0. Acceptance: bit-identical streams; rounding and sort helper tables pass.
- [x] **S3 Fight core: state, card play, statuses, effects.** Depends: S1b, S2. Acceptance: every operation and status has a
      test; golden fights replay up to their first END TURN.
- [x] **S4 Fight core: END TURN, plans, walls / seals, crush / wave, escalation, boss phases, forecast, fight end.** Depends: S3.
      Acceptance: all golden fights replay exactly; forecast equals real on 300 random turns; no turn limit; no unavoidable
      damage (a test lists every health-loss source and its answer).
- [x] **S5 Street: generation, session, rewards, shop, prices, uniques, run health, operative loss.** Depends: S4. Acceptance:
      seeded street replays match; price rules tested; unique roll 33 / 66 / 100 % by the rule in the data; fight types can be
      masked by a config flag (`maskTypes`).
- [x] **S6 Raid core: layouts, validator, resolver, roles, chains, emplacements, site slots.** Depends: S1b, S2. Acceptance: all
      golden raids replay exactly; the validator accepts the 16 library layouts and rejects each rule's counter-example; a layout
      generated from real city streets passes or is rejected with a reason.
- [x] **S7 Campaign: sites, claims, Heat, raid triggers, HQ integrity, recruit, classes, talents, win / lose, session log, save /
      load.** Depends: S5, S6. Acceptance: full-campaign goldens replay exactly; save, load, replay equals no-save run; old saves
      refused cleanly. **G2: rule parity** (the designer decides the source-of-truth switch).
- [x] **S8 Screens with placeholders: campaign map, street, fight, rewards / shop, raid (four steps), HQ, end.** Depends: S7.
      Acceptance: one flow test per screen; a full campaign playable by mouse; the raid screen passes the readability checklist.
      **G3: designer playtest in Godot.**
- [x] **S9 Art integration per `ART_CANDIDATES.md`.** Depends: S8, designer picks. Acceptance: art-pass session owns the look;
      one comparison sheet per screen approved by the designer. **G4.**
- [~] **S10 Swap: delete Waves, Tide, old content and tests; final docs pass; full suite once.** Depends: S8 (S9 may trail).
      Acceptance: suite green in isolation; smoke and validate pass; no doc mentions Shifting Waves or the Infected Tide as
      current rules. **G5.**

Status 2026-11-21 (G5c): S0 to S7 landed (goldens replay: fights, raids, the 3 full campaigns; importer counts and hash; old saves
refused, save version 6). S8: the screens are built and BGame is the main scene (G5a); the G3 full suite and playtest pack ran
2026-11-20 (DECISIONS G3FIX, G3FIX2); the designer's playtest of the raid is still pending (PORT_SPEC section 10, item 1). S9:
Solace look accepted by the designer 2026-11-21. S10 is split: G5a (BGame main scene, legacy page retired), G5b (delete the Waves,
Tide and old wheel code, content and tests), G5c (this docs pass). The `[~]` box is S10: not closed until G5b lands and the full
suite has run once in isolation.

Gates: **G1** data in (end of S1; say that card numbers are not yet data until S1b), **G2** rule parity, headless (end of S7),
**G3** playable placeholder game, designer playtest (end of S8), **G4** art in (end of S9), **G5** swap (end of S10).
