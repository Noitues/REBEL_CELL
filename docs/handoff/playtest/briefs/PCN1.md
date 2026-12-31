# PCN1: jack-in and end-of-netrun cinematics (CY5, NR14; designer playtest 2026-11-24, build step 7)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md and screens.md
Record: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md rows CY5 (12 beats, in order) and NR14 (RULING). Designer 2026-11-26:
"Start them". The new beats REPLACE the old jack's map side (terminal line, binary rain, collapse: BJackRun / JackSequence) for the
Campaign B jack; keep JackSequence for any other caller. Kit first: grease pen strokes + wipes (scripts/ui/kit, PTN1 map pen), the
sticker slap kit, the binary-bits overlay (BRoomFx), CityZoomToRun / CityZoomTo + the zoom rules (LOD bands, occluders, underground
reveal), BStreetMotion, MotionSkip. Base: port-campaign-b (sha in the prompt).

Owns: scripts/ui/b/b_jack_run.gd, scripts/city3d/city_zoom_to_run.gd, scripts/ui/b/b_street_motion.gd, the jack calls in
      scripts/ui/b/b_game.gd (_jack_in / jack-out), the ui_motion entries they read (content), captures, the tests they move.
Not:  rules (scripts/core, scripts/state), room -> combat and combat win (PCN2), city look / generation, raid.

Items
1. CY5 jack-in, the 12 beats in order: select; all grease pen wipes and the other raid nodes vanish; an electric pulse runs fast from
   our HQ along the raid paths to the node as the camera starts zooming, landing by 1/4 of the zoom; the camera also rotates about the
   node toward the netrun view angle so zoom and angle land together; LOD rises (signs, holos), occluders between camera and street hide,
   the ground fades to show the underground; land on the netrun camera; facades + dirt / pipes only, no rooms; facades dissolve into
   binary bits; grease pen traces every room and path start to end; stickers slap onto the rooms open now; interaction on.
2. NR14 end of netrun (win or lost): wipe the grease pen; room walls seal with rising bits; zoom-out = zoom-in reversed (zoom + angle
   land together at the city camera, LOD steps down); then grease pen + GO / STAY stickers slap down.
3. One press skips to the end state (MotionSkip); headless / reduce effects: end state at once. Durations in ui_motion (no magic numbers).
4. The city stays alive (traffic, signs) during both; no frame where the street or map is missing (no black frames).
Values in config / motion resources; DECISIONS entry "PCN1".

Checks: QUICK=1 commits + run_tests --select (repeat the flag) over every test you touch plus test_js1_jump_starts, test_ptn1_map_pen,
test_b_street_run_side, test_b_campaign_mouse, test_b_city_campaign_mouse, test_b_screens_flow, test_visual_lint_static and any
test_*jack* / test_*zoom_to_run* / test_anim_* that cover these; no check.py pre, no full suite. Captures via tools/run_windowed.py,
one windowed Godot at a time (Movie Maker frames). Before handing back: godot_procs --kill-mine AND no run_tests.py of yours left.
Done when: 1-4 hold; sheets D:/rc_tmp/port_b/pcn1/pcn1_jackin_sheet.png (one frame per CY5 beat, labeled 1-12) and
pcn1_end_sheet.png (NR14 beats), plus the mp4/avi of each if Movie Maker gives one; commit(s) on port-b/pcn1.
Stop when: 3 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
