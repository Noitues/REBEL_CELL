# STFX5: art-pass's STFX4 review (flips + minimum fold)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/stfx5 in NEW worktree D:/rc_tmp/stfx5/wt.
Art-pass review of DECISIONS "2026-12-12 STFX4" against the designer's "every sticker" rule. Keep (b) ZineCard / ShopItem,
(c) BuyButton / TerminalChip, (e) notebook cover, (g) guide note. Do:
1. (a) Slapped BLOCK / PATCH stickers (FwSenditStickerArt / fw_sendit_player): not hoverable, so no peel, but they arrive
   with the NF43 slam and leave with the dissolve instead of popping in and fading. Deterministic per step (hash, no RNG);
   MotionSkip lands the end state; playback timing unchanged. Move them from NOT_STICKER to converted in the test.
2. (d) netrun_b4_marks: if street rooms are hoverable / clickable (check), the sticker texture inside peels on hover and
   lifts on select; the state rings are marks and stay put. If rooms are not interactive, keep and say so.
3. (f) Title: only title words that are clickable menu items peel on hover and slam on click; purely decorative baked words
   stay baked.
4. Minimum fold: content/config/sticker_fx.json gains min_fold_px = 18 (at 1x) with the rule fold = max(recipe fold,
   min(min_fold_px, 0.30 x the sticker's shorter side)), so small stickers (SKIP GUIDE, implant chips) read. Art-pass mirrors
   the key in the kit.
5. Update the test lists; DECISIONS "2026-12-12 STFX5".
Done when: `check.py pre --base <BASE> --timeout 3000` green; selected tests 0 failing; frames at D:/rc_tmp/stfx5/ of the
SKIP GUIDE and an implant chip hover (visible fold), a BLOCK slam + dissolve, a title menu word hover (tools/run_windowed.py
only, muted), every file on disk.
Stop when: 2 h or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, what flipped, capture paths.
