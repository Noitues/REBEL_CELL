# WV6 — wheel: drips pool at the die-cut edge, less fling on the spin, ticks only on new buffs

Rules: docs/process/agent_rules/common.md, then combat.md (in your worktree D:/rc_art/wv1).
Base: worktree D:/rc_art/wv1, branch art/wv1 at e98e23908 (WV5). Round tag: wv6. Generator: tools/art_pipeline/wheel/
(wv5.js, build_wv5.py, wv4.js, cdp_frames.mjs). CORP_FX = "wv4". WV5 sheets: D:/rc_tmp/critic/wv5/.
Owns: tools/art_pipeline/wheel/*, WV1_NOTES.md (add WV6), D:/rc_tmp/critic/wv6/. Not: card faces, rules,
D:/Godot/rebel_cell. No test suite, no godot.
Designer, verbatim (2026-12-06): "2. For the drip effect, make sure we use the shader approach developed previously when
in godot. 3. For the spin drip effect, dont fling the paint as far out. Answers: 1. A 2. A 3. B 4. B". Meaning:
1. Gravity drips = WV5 option A everywhere: drips run straight down the screen and stop at the wedge's die-cut edge,
   pooling there. Make it the default in wv5/wv6 (not an option).
2. Drip behaviour must match the Godot per-pixel drip pass from the notebook rounds (read only:
   D:/rc_art/notebook_nb1/scripts/ui/kit/notebook_art/drip_pass.gd, `DripPass`): a drip starts only in a column with
   paint directly above it, from that column's lowest paint pixel, in that pixel's colour. If the clip differs, align it
   and write in WV1_NOTES.md how the Godot port maps onto DripPass (what it needs beyond letters: a wedge mask, the
   die-cut edge as the stop line, the pool).
3. Wet-paint spin: fling outward much less (about a third of WV5); streaks stay near the rim. Spin length unchanged.
4. Spin end: new corp buffs get a pen tick only, no arrows. The THREAT keeps its circle + arrow.

## Done when
D:/rc_tmp/critic/wv6/: wv6_drips.png (WV5 pure | WV6 pooled, full frame + 2x crops), wv6_spin.gif (1x, cropped to the
wheel), wv6_spin_strip.png, wv6_spin_end.png, wv6_turn_1x.gif (full turn). GIFs under 15 MB. View every render, one
pass of fixes, hand back. `QUICK=1 git commit` on art/wv1. Python only via script files, never with cwd D:/rc_tmp.

## Stop when
1.5 h, or 30 min without progress -> HANDOFF. Report: RESULT block <= 10 lines: paths, DripPass match (yes / gaps),
weak spots.
