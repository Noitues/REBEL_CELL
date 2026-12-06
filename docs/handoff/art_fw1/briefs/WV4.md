# WV4 — SEND IT animation: a flashier corp (variant, side by side with WV3)

OPUS-BECAUSE: motion-feel pass on the WV3 animation the designer just reviewed; "flashy but still clinical" is a taste
call on top of a dense paint frame, and the WV1-WV3 Opus rounds carried this look.

Rules: docs/process/agent_rules/common.md, then combat.md (in your worktree D:/rc_art/wv1).
Base: worktree D:/rc_art/wv1, branch art/wv1 at d3ce36ec9 (WV3). Round tag: wv4. Generator: tools/art_pipeline/wheel/
(wv3.js, build_wv3.py, cdp_frames.mjs). WV3 clips: D:/rc_tmp/critic/wv3/. Spec (read-only): art-pass
docs/handoff/art_fw1/SENDIT_TEXT_REVIEW.md. Notes: WV1_NOTES.md (add a WV4 section).
Designer, verbatim (2026-12-06): "The corp effects are not very flashy. Can we see a version with a little more flash?"
Also ruled: long turns OK; faint arches 30 %; beat caption top-left.

Keep: the corp stays clinical (ruled): never paint, spray, drips or pen on the corp's own gestures. Ours unchanged.
Timing unchanged (0.5 s per action, ripple 0.15 s). "A little more" = a clear step up, not a different style.
Flash ideas (pick what works; cold white + the type colour, additive light):
- ATTACK: the thin line becomes a bright laser beam with a white-hot core and a type-colour glow, a muzzle flare at the
  plate, a hard white impact flash + small spark burst and a quick chromatic shake on our wedge.
- DEFEND / HEAL: the hex plate / scan bar prints with a bright light sweep, a glint running along the edge, a soft bloom.
- STATUS: the printed tag lands with a flash ring and a scanline glitch.
- THREAT: brighter: a cold white rim pulse with bloom, a scan ring across the wheel before it acts, a hard stamp flash.
- Our wedge lost: the squeegee gets a bright leading edge of light; the clean plate ends on a strong gleam.
Make an option switch (e.g. CORP_FX = "wv3" | "wv4") so both render from the same code.

## Done when
D:/rc_tmp/critic/wv4/: wv4_corp_types.gif (corp row only, WV3 left | WV4 right, looping), wv4_threat_loss.gif (THREAT
and a wedge lost, WV3 | WV4), wv4_turn_1x.gif (full turn with WV4 corp), plus a *_strip.png for each. GIFs under 15 MB.
Watch every strip, one pass of fixes, hand back. `QUICK=1 git commit` on art/wv1 (if the QUICK test step times out on
the art-only diff, say so; do not chase it). Python only via script files, never with cwd D:/rc_tmp.

## Stop when
2 h, or 40 min without progress -> HANDOFF. Report: RESULT block <= 15 lines: paths, what changed per corp gesture,
weak spots, questions (with defaults).
