# WV2 — four-wedge wheel, direction A: fix the three weak spots, then a SEND IT playback strip

OPUS-BECAUSE: continues the Opus WV1 round the designer picked; readability fixes on a dense paint-heavy frame are taste and
composition work.

Rules: docs/process/agent_rules/common.md, then combat.md (in your worktree D:/rc_art/wv1).
Base: worktree D:/rc_art/wv1, branch art/wv1 at 056bdcf11 (WV1). Round tag: wv2. Generator: tools/art_pipeline/wheel/
(build_wv1.py, wv1_lib.js, wv1_pages.js). WV1 sheets: D:/rc_tmp/critic/wv1/ (wv1_A.png is the pick); notes
docs/handoff/art_fw1/WV1_NOTES.md. Rulings: art-pass DECISIONS "2026-12-06 OVERNIGHT defaults" and "2026-12-06 Overnight
review" (direction A, with C's big sprayed type icon). Four-wedge rules (READ-ONLY): D:/Godot/rebel_cell/.claude/worktrees/
four-wedge-proto-abf076/docs/design/v2/FOUR_WEDGE_RULES_FREEZE.md. Owns: tools/art_pipeline/wheel/*, WV1_NOTES.md (add a
WV2 section), D:/rc_tmp/critic/wv2/. Not: card faces (locked), rules, D:/Godot/rebel_cell. No test suite, no godot.

Items (same loaded turn as WV1, 1920x1080):
1. Direction A + C's big sprayed type icon on every wedge.
2. Hub knot: the ~20 reach lines. Try 2-3 fixes side by side (e.g. bundle each wedge's reach into one pen arc with a count;
   show only the needle wedges' reach by default and the rest on hover; route reach along the rim instead of through the
   hub) and pick one. The forecast must stay exact and readable.
3. Pen contrast: forecast numbers, struck health, TAKE / LOSE must read on bright paint: a dark halo / knock-out under pen
   marks, or a calm low-saturation patch of paint where the pen sits. Keep the pen waxy.
4. Corp wedges: clinical plate carries the type icon as large as ours (clean print, mono font), so both sides feel equally
   weighted; keep corp clean (no paint, no pen on the plate itself except the forecast).
5. SEND IT playback strip: 4-6 frames of the same turn resolving in order (your wedges act, corp acts, late, virus, spin),
   showing what changes per beat (numbers ticking, a wedge taken = paint sprayed on, a wedge lost = wiped to plate). Static
   frames only; label each beat.

## Done when
D:/rc_tmp/critic/wv2/: wv2_hub_options.png, wv2_frame.png (+ _off), wv2_crops.png (pen contrast + corp plates 2x),
wv2_playback.png. View every render; one pass of fixes after your own review, then hand back. `QUICK=1 git commit` on
art/wv1. Never run python with cwd D:/rc_tmp; python only via script files.

## Stop when
3 h, or 40 min without progress -> HANDOFF. Report: RESULT block <= 15 lines: paths, picks, weak spots, questions.
