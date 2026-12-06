# WV5 — wheel: spin points at the new THREAT / buffs; gravity drips; wet-paint lazy-susan spin

OPUS-BECAUSE: motion and paint-physics feel on the core-combat wheel (gravity drips across wedges, wet paint smearing on a
spin) is a taste call on a dense paint frame; continues the Opus WV1-WV4 rounds the designer picked.

Rules: docs/process/agent_rules/common.md, then combat.md (in your worktree D:/rc_art/wv1).
Base: worktree D:/rc_art/wv1, branch art/wv1 at 633ef7e7d (WV4). Round tag: wv5. Generator: tools/art_pipeline/wheel/
(wv1_lib.js, wv2.js, wv3.js, wv4.js, build_wv3.py / build_wv4.py, cdp_frames.mjs). Use CORP_FX = "wv4" (ruled).
Ruled since WV4 (art-pass DECISIONS): WV4 corp taken; THREAT scan ring on the THREAT wedge only (not the whole wheel);
accepted as is: busy arches, small "+n", STATUS contrast. Spec: art-pass docs/handoff/art_fw1/SENDIT_TEXT_REVIEW.md.
Owns: tools/art_pipeline/wheel/*, WV1_NOTES.md (add WV5), D:/rc_tmp/critic/wv5/. Not: card faces, rules,
D:/Godot/rebel_cell. No test suite, no godot.

Designer, verbatim (2026-12-06): "4. Ok, do it. [the spin frame points at the new THREAT and buffs] 5. Other: The paint
drips need to downward due to gravity, meaning they will conflict with other wedges and color. Can you show that to me?
Then what I want is a spin effect where the paint drips follow the spin like wet paint on a fast moving lazy susan. The
paint lines and smears this makes can be faded out for the new wedge placement to create its drips"

Items:
1. THREAT ring: on the THREAT wedge only.
2. Spin end: after the wheel turns, point at the new THREAT (pen circle + arrow from its needle) and at each new corp
   buff (the printed tag drops in with a pen tick / arrow), so the player sees what changed.
3. Gravity drips (stills): drips run straight down the SCREEN, whatever the wedge's angle: on the lower half they run
   off the rim, on the sides they run across neighbouring wedges, on the top half they run onto the hub. Show honestly
   where they cross other wedges and colours: full frame + 2x crops of 3 problem spots. If it helps, offer up to 2 ways
   to tame it (e.g. drips stop at the wedge's die-cut edge and pool there; short drips only) next to the pure version.
4. Wet-paint spin (animation): as the wheel turns fast, wet paint behaves like on a spinning lazy susan: drips bend and
   trail backward along the spin and fling slightly outward, leaving curved streaks and smears across the wheel and
   past the rim. When the wheel stops, the streaks fade out (~0.4 s) and each wedge in its new place grows fresh
   downward drips (~0.4 s). Keep the corp plates clean (only our paint is wet; corp may catch a few flecks, which fade).
   Spin length stays as in WV3 / WV4 unless the effect needs more; say if so.

## Done when
D:/rc_tmp/critic/wv5/: wv5_gravity.png (+ wv5_gravity_crops.png, and options if made), wv5_spin.gif (the spin beat,
cropped to the wheel, 1x), wv5_spin_strip.png, wv5_turn_1x.gif (full turn with all of the above), wv5_spin_end.png (the
pointing frame). GIFs under 15 MB. View every render, one pass of fixes, hand back. `QUICK=1 git commit` on art/wv1 (if
the QUICK test step times out on an art-only diff, say so). Python only via script files, never with cwd D:/rc_tmp.

## Stop when
2.5 h, or 40 min without progress -> HANDOFF. Report: RESULT block <= 15 lines: paths, spin length, weak spots,
questions with defaults (<= 5).
