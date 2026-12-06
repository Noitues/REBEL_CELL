# WV3 — SEND IT animation concept (four-wedge wheel, direction A): per-type loops, take / loss, one full turn

OPUS-BECAUSE: first motion pass of the core-combat screen, judged on feel and timing over a dense paint-heavy frame;
continues the Opus WV1/WV2 rounds the designer picked, and Sonnet rounds of this series were rejected as flat.

Rules: docs/process/agent_rules/common.md, then combat.md (in your worktree D:/rc_art/wv1).
Base: worktree D:/rc_art/wv1, branch art/wv1 at a49a3f6d9 (WV2). Round tag: wv3. Generator: tools/art_pipeline/wheel/
(wv2.js, build_wv2.py, wv1_lib.js). WV2 sheets: D:/rc_tmp/critic/wv2/ (wv2_frame.png, wv2_playback.png = the static
version of this). Notes: docs/handoff/art_fw1/WV1_NOTES.md (add a WV3 section).
THE SPEC (ruled, all defaults, 2026-12-06): art-pass docs/handoff/art_fw1/SENDIT_TEXT_REVIEW.md (read it from
D:/rc_art/art-pass; read-only). Follow it exactly: flat paint, ink-in of each forecast arch then crossed off, 0.5 s per
action at 1x, same-type ripple 0.15 s apart clockwise from the top needle, a take / loss pauses the ripple, pen beat
captions YOURS / CORP / LATE / VIRUS / SPIN, ~3% push-in on take / loss / THREAT, corp gestures clinical (never paint).
Four-wedge rules (READ-ONLY): D:/Godot/rebel_cell/.claude/worktrees/four-wedge-proto-abf076/docs/design/v2/
FOUR_WEDGE_RULES_FREEZE.md §1. Owns: tools/art_pipeline/wheel/*, WV1_NOTES.md, D:/rc_tmp/critic/wv3/.
Not: card faces (locked), rules, the spec doc, D:/Godot/rebel_cell. No test suite, no godot.

Make (same loaded turn as WV2, 1920x1080, 30 fps; animate in the browser page, capture frames with the existing
Playwright setup; encode with what is on the machine: Playwright video (webm/mp4) or Pillow GIF; no new installs):
1. wv3_types: the four types, ours and corp's (8 short clips on one 2x4 grid, or one clip each), looping, at 1x,
   cropped to the acting wedge + its targets. Include block soak, JAM skip and MARK +2 once each.
2. wv3_take_loss: a wedge taken and a wedge lost (~1 s each), the THREAT, and the virus tick + spin.
3. wv3_turn: the whole demo turn, full frame, at 1x and at 2x (two files); end board must equal the forecast.
4. For each clip a contact strip PNG (8-12 frames, labeled with time) so it can be judged as a still.
5. Every clip also as a GIF under ~15 MB (the designer watches on a phone over Remote Control).

## Done when
D:/rc_tmp/critic/wv3/: wv3_types.*, wv3_take_loss.*, wv3_turn_1x.*, wv3_turn_2x.* (video + GIF), wv3_*_strip.png.
Watch every render (strips) and fix one pass after your own look, then hand back. Measure the turn length (spec: 6-10 s
at 1x). `QUICK=1 git commit` on art/wv1. Never run python with cwd D:/rc_tmp; python only via script files.

## Stop when
3 h, or 40 min without progress -> HANDOFF. If no encoder works, deliver frame strips only and say so. Report: RESULT
block <= 15 lines: paths, turn length 1x / 2x, spec items not met, weak spots, questions.
