# Art slice FX1a: combat effects language + four key events

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md
Worktree: D:/rc_art/fx1 (branch art/fx1, base 7bd64f0f0 = port-campaign-b). Round tag: FX1a
Request (build ART-FX1, designer 2026-11-28 verbatim): "i need higher quality animations and effects designed and built
for all the combat interactions and raid phases (incoming, placement, execution, etc)". Plan: art-pass MAILBOX A-226.
Today: scripts/ui/b/b_fight_play.gd (SEND IT steps), shaders/fight_wheel_unfold*, scripts/ui/kit/combat_fx_layer.gd,
motion.gd / motion_values.gd, DECISIONS "PSA1" (the current SEND IT set), sheet D:/rc_tmp/port_b/psa1/psa1_sheet.png.
Look rules: mixed-media zine: stickers for static things (stickers never go holo), grease pen for paths and marks, spray,
ink stamps, bits; no people; no new red except beacons (danger = magenta / orange); readable, deterministic (no global
RNG: seed from the event). Mouse and keyboard only.
Owns: new files under scripts/ui/kit/fx/, shaders/kit/fx_*, content/config/fx/*.tres (timing / curve / shake config),
tools/art_pipeline/fx_lab/, tests for the kit. Not: b_fight_play.gd, b_fight_*, screens, scripts/core, scripts/state:
seams go out as patches under docs/handoff/art_fx1/ (FxKit.play(event_id, ctx) style; existing combat_fx_layer /
motion may be extended only through new files or a patch).

## Items (one commit each)
- FX1a.1 Language + kit: FxKit with one entry per event, a config tres of timings (anticipation / impact / settle ms),
  easing curves, hit-stop (ms), screen shake (amplitude, frequency, decay), and a small effect set: spray burst, grease-pen
  slash / scribble, sticker slap + peel, bits shatter, ink stamp, paper-tear, glow pop. Each effect deterministic from a
  seed. Respect a per-step time budget: total visual time per SEND IT step <= the current step time (read it from
  b_fight_play / motion_values; report the number) and skippable (MotionSkip).
- FX1a.2 Four key events at final quality: attack, hit, shield + shatter, card play / slap. Anticipation, impact
  (hit-stop, shake, spray / bits), settle. Driven in a lab (tools/art_pipeline/fx_lab/fx_lab.tscn) on the real fight
  wheel / card nodes where possible.
- FX1a.3 Review captures: for each event, a short clip (Movie Maker via tools/run_windowed.py, under godot_slot3.lock)
  converted to an animated GIF or MP4 <= 4 s, plus a frame strip PNG (8-10 frames) with "today | FX1a" side by side.
  To D:/rc_tmp/critic/fx/fx1a/. One index sheet fx1a_index.png.
- FX1a.4 Seam patch draft for the four events (docs/handoff/art_fx1/FX1a_seams.patch) applied in a throwaway state for
  the in-game capture, then reverted. DECISIONS line.

Done when: QUICK `python tools/dev/check.py pre --base 7bd64f0f0` green; new tests (deterministic per seed, time budget
held, skip works) green via run_tests -j 2 --select; schema smoke + validate_content green; clips + strips exist and you
have looked at the strips; tree clean.
Stop when: 3 h, or 30 min without progress -> HANDOFF. One windowed Godot under godot_slot3.lock, at most 2 headless.
Report: RESULT block, 12 lines or fewer, with capture paths, the step time budget, and the FxKit API.
