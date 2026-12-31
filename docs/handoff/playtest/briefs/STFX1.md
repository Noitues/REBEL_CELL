# STFX1: every sticker peels, lifts, slams and dissolves (art NF43, standing rule)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check (parity).
Base: port-campaign-b @ <BASE> (after NF44P). NEW branch port-b/stfx1 in NEW worktree D:/rc_tmp/stfx1/wt.
Designer standing rule (STANDING_RULES Look, 2026-12-11): "hover to peel back a corner, on select and move to lift, and
then execute drop has it slam down and dissolve into bits", every sticker, everywhere; never an outline on a sticker.
Kit: D:/rc_art/art-pass @ a5318944, refs/sticker_fx/ (sticker_fx.json, sticker_peel.gdshader, sticker_dissolve.gdshader,
golden/ sheet, sheet_2x, preview.gif); README "NF43 sticker interaction" (one recipe for any sticker texture + alpha; the
Python renderer is the contract; the shaders have NOT run in Godot yet). Read with `git -C D:/rc_art/art-pass show`.
Items:
1. A shared kit component (scripts/ui/kit/sticker_fx*.gd + the two shaders) driven only by sticker_fx.json:
   - hover peel: corner latched on enter (cursor right half = top-right, left half = top-left, keyboard focus = top-right,
     never a bottom corner); out 150 ms out-cubic, back 120 ms; multi-piece stickers peel as one body (pieces >= 25 % of
     the largest), small bits ride along or stay;
   - select / drag lift: 110 ms out-back, scale 1.06, tilt -2.2, shadow grows;
   - execute / drop: slam (90 fall + 70 squash + 60 rebound, shake, 9 dust puffs), dissolve from 130 ms into the slam,
     520 ms of triangle shards in one ArrayMesh, hash-driven (no RNG service, no global RNG); ~650 ms total;
   - disabled: no lift, a tiny peel at most.
   All timings register with MotionSkip (a press lands the end state at once) and the motion register / ui_motion rules.
2. Replace every outline / glow / dog-ear site the README lists: sticker_button, b_advance_sticker, choice_sticker,
   shop_item, buy_button, talent_wheel_view, root_doctrine_layer, b_wheel2_pickers, talent_pick_panel, b_reward_sticker,
   shop_c2_dress, fw_hand_card, b_fight_view + sticker_corner, verb / holo / vinyl_sticker HOVER_CURL; plus the stickers
   ported since (FwSendSticker, FwWeaponCard, talent wheel tray / drag, implant stickers, NF44 stickers). Grep for any
   sticker outline / rim left and remove it. The slot-highlight scribble is not a sticker and stays.
3. Behavior unchanged: signals, hit areas, keyboard focus, refusals (a refused drop does not dissolve: it returns).
4. Tests: the state machine per sticker (hover -> peel corner rule, select -> lift, execute -> slam + dissolve, disabled),
   shard layout deterministic per sticker id, MotionSkip lands the end state, no sticker draws an outline.
5. Parity: frames vs golden/sheet (tools/run_windowed.py only, muted); a frame strip or gif of a hand card going hover ->
   lift -> play at D:/rc_tmp/stfx1/hand_card.gif (or frames hand_card_*.png); every file on disk.
6. DECISIONS "2026-12-11 STFX1".
Owns: the kit component, shaders, the listed sticker sites, tests. Not: rules, art content.
Done when: `check.py pre --base <BASE>` green; selected tests 0 failing (including the anim / motion register tests);
captures exist.
Stop when: 3 h or 120k context, or the coordinator says pause -> commit, HANDOFF with the sites left.
Report: the RESULT block of common.md, <= 10 lines, head sha, sites converted / left, parity, capture paths.
