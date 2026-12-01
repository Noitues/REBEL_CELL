# DV4 — every doctrine concept as a projected hologram (art-pass, capture-only mock-ups)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: 432a0c8f9 (origin/port-campaign-b). Worktree D:/rc_art/dv4, branch art/dv4.
Designer 2026-12-01, verbatim: "what about a projected hologram for doctrine wedges? Can you try each of our concepts
over the several passes as the hologram effect?" Ruled the same day: doctrines are an exception to the art bible's "holo
is stolen corp intel, never what the Cell owns" (docs/ART_BIBLE.md "Decrypted holo" row; read it and the holo grammar
around it). Leave out the corp-only parts (corp seal, DECRYPTED stamp, red fracture). No red.

## Concepts to convert (read-only sources; frames are 1280x720 captures)
| id | look | raw frames |
|---|---|---|
| C2 zine clipping | D:/rc_art/dv1c/tools/b_capture/dv1/c/ | D:/rc_tmp/critic/dv2/c2/raw/ |
| B2 jacket patch | D:/rc_art/dv1b/tools/b_capture/dv1/b/ | D:/rc_tmp/critic/dv2/b2/frames/ (dv2b2_*) |
| E rose window | D:/rc_art/dv2e/tools/b_capture/dv2/e/ | D:/rc_tmp/critic/dv2/e/raw/ |
| D2 writ & seal v2 | D:/rc_art/dv2d/tools/b_capture/dv2/d/ | D:/rc_tmp/critic/dv3/d2/raw/ |
| F war banner | D:/rc_art/dv3f/tools/b_capture/dv3/f/ | D:/rc_tmp/critic/dv3/f/raw/ |
| G creed card | D:/rc_art/dv3g/tools/b_capture/dv3/g/ | D:/rc_tmp/critic/dv3/g/raw/ |
| H tattoo flash | D:/rc_art/dv3h/tools/b_capture/dv3/h/ | D:/rc_tmp/critic/dv3/h/raw/ |
Clean base backdrops (HQ screen with an empty wheel): D:/rc_tmp/dv2/d/base/ (or the concept's own base dir).

## How
1. ONE shared holo projection treatment in Godot (a canvas_item shader + a small scene under tools/b_capture/dv4/):
   light-additive glow, thin scanlines, slow bands, slight edge RGB split, faint flicker, a projector source (a beam
   cone rising from the /root hub or from below the wheel) and light spill on the wheel rim. Same parameters for all
   seven, so the concepts are compared fairly; the concept keeps its own shapes, motif and colours (tinted toward light).
2. Feed each concept's doctrine layer into it. Preferred: port each sketch's draw code into a SubViewport (copy, do not
   edit the source worktrees). Allowed shortcut when a sketch will not run here: key the doctrine layer out of its raw
   frame by differencing against the clean base backdrop, then project that texture. Say which you used per concept.
3. The lost sub-wedge: whatever each concept does (removed piece / dotted slot), plus the projection glitching on that
   doctrine (dropout and a dimmer, desaturated projection).

## Deliver
- Per concept: wheel healthy, wheel with one doctrine lost a part (lower-right), reward page pick 1 of 3, all as holo
  1280x720 frames in D:/rc_tmp/critic/dv4/<id>/.
- Comparison sheet D:/rc_tmp/critic/dv4/dv4_compare.png: 7 columns (concepts); rows = wheel lost-part (1x crop
  470,70-810,370 shown 2x), wheel healthy (same crop), reward page. One animated GIF of 2 s of flicker for three concepts
  (D2, F, E): D:/rc_tmp/critic/dv4/dv4_flicker.gif.
- Notes docs/handoff/art_dv4/DV4_NOTES.md: shader parameters, which concepts survive the holo treatment at 1x, NEEDS.

## Done when
Sheet + GIF + frames exist; windowed only via tools/run_windowed.py holding D:/rc_tmp/critic/godot_slot3.lock
(noclobber + your own tag; remove only if it holds your tag). QUICK `python tools/dev/check.py pre --base 432a0c8f9`
green; `QUICK=1 git commit`.

## Stop when
2 h, or 1 h without progress → HANDOFF with what is done. Report: RESULT block, ≤ 12 lines, with paths.
