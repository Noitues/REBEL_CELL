# PTR1: reward notebook, stash box, implant post-its (designer playtest 2026-11-24)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Record: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md (RW4-RW12, RW13 credit prices, ST1, IM1, IM2) + DECISIONS "Designer
answers to the playtest sheet" (4A: no tooltips; implants get tags). Base: port-campaign-b (sha in the prompt).
Reuse first: scripts/ui/kit (sticker + StickerCorner hover/peel from PTH1, BCostPen from PTS1, grease pen, notebook/page
art, DogEarTab "Slap Stack"). Stickers never change face; costs are circled grease pen (RW13).

Owns: the reward screen (BReward* views), the terminal/stash screen, the shop's price display (credit prices -> pen), the HQ
      screen prices (pen only, layout unchanged), implant chip view + its post-it + tape tags (kit), flow tests, player text
Not: scripts/core rules (read only), the fight page, cinematics (the notebook rising after a win is CB27, later), city/netrun

Items
1. RW4-RW6: the reward notebook is two full pages splayed open. Left page = hacker's log of the fight just won (operative
   integrity lost, challenges achieved, credits stolen, ... from the fight result). Right page = every reward at once, no
   page flips (elite fights too).
2. RW7-RW9: reward stickers at combat size; no text under them (no "#1 COMMON", no title, no "PARTNERS: ..."); same hover
   dog-ear + peel as everywhere (StickerCorner).
3. RW10: REROLL is a colored sticker above the reward row on the left; its credit cost in circled grease pen, not on it.
4. RW11: a SKIP sticker while any reward is left; when every reward is taken, a CONTINUE sticker slaps down over SKIP.
5. RW12 if the pages look empty, in order: shrink the notebook; then all on one page as a half-page view; then drop the
   notebook's bottom off screen. Pick the first that works; show it.
6. RW13: credit prices in circled grease pen on the shop and HQ screens too (no price printed on a sticker anywhere).
7. ST1: TERMINAL becomes STASH (player text). The screen is a cardboard box seen from above: a pile of implant chips (the
   offered choice on top), a torn notebook page holding the upgraded stickers, a medkit. Grease pen over each: the implant's
   name + a short pen description, "UPGRADES!!!", "HEAL UP". Same choices and rules as the terminal today.
8. IM1: every implant chip (reward page, stash box, shop, anywhere) has a post-it tucked slightly under it with its
   description handwritten. IM2: its tags are masking-tape strips on the chip just under its letter, tag word in black ink.
Sizes, offsets, colors in config / look resources; no magic numbers; player text through the text db.

Checks: QUICK=1 commits + flow tests via run_tests --select (include test_sc3_reward_screens, test_sc5e_pick_flown,
test_b_screens_flow, test_b_campaign_mouse, test_b_city_campaign_mouse, test_pth1_sticker_handling); no check.py pre. Replay
tests set TakeoverFightConfig.proto_replay. One windowed Godot at a time; kill a hung capture by PID. Before handing back:
godot_procs --kill-mine, no run_tests.py left.
Done when: 1-8 hold; sheet D:/rc_tmp/port_b/ptr1/ptr1_sheet.png (reward normal + elite, all-taken CONTINUE, stash box, shop
price, an implant chip with post-it + tape tags); commit on port-b/ptr1; DECISIONS entry "PTR1".
Stop when: 2.5 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
