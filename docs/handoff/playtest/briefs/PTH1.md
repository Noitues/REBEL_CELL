# PTH1: sticker handling everywhere (hover, peel, drag, placement, nudge arrows, Deleted + Slap Stack pages)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md (combat.md for the nudge rule)
Record: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md (ids below; target states there). Base: port-campaign-b (sha in the prompt).
Reuse first: scripts/ui/kit (sticker, grease pen, sheet, page flip if one exists), BCostPen from PTS1. One sticker behaviour
shared by every screen that shows stickers (fight, reward, shop, stash): build it once in the kit.

Owns: scripts/ui/kit sticker + page pieces, scripts/ui/b/b_fight_view.gd and the sheet / hand page, b_reward view (RW3 only),
      the nudge input path, flow tests for each
Not: forecast (CB14), shield overlay (CB21), the reward notebook layout (RW4-RW12), cinematics, the rules of NUDGE beyond its
     input (the turn effect stays the same)

Items
1. CB10: hovering a sticker dog-ears its corner (anticipation). CB11: selecting peels it off from that dog-ear, then it
   follows the cursor. Same behaviour on every screen with stickers (RW9).
2. CB12: while carried, valid spots get the grease pen highlight; hovering a valid spot shows only the carried sticker + a
   grease pen circle beneath it: no arrow, no circled number, no result line (remove the long yellow pen line to SEND IT).
3. CB4: a play not aimed at a segment targets the corp center: the grease pen circle goes around the wheel hub.
4. CB25: NUDGE drops on one of two big arrows beside the wheel (left arrow points down = counter-clockwise, right points
   down = clockwise); landing turns the wheel that way. No +/- buttons. Any cards it draws go to the sticker sheet, never the cursor.
5. CB7: the sheet's corner is a dog-ear showing "Deleted #"; clicking flips to a page of all deleted stickers (the page rises
   over the wheel if needed); duplicates = one sticker with "x2"; more than a page = an arrow and a page-flip motion; every such
   page has a "back" dog-ear top-left returning to the fight page.
6. CB8: the fight page's top-left dog-ear "Slap Stack" flips to every sticker in the deck (same paging + back). RW3: the
   reward page's DECK pocket goes; the same "Slap Stack" dog-ear replaces it. Per ruling 4A this page is where a sticker's
   full text is read (no tooltips).

Checks: QUICK=1 commits + your flow tests via run_tests --select; no check.py pre. One windowed Godot at a time; kill a hung
capture by its PID yourself. Before handing back: godot_procs --kill-mine, no run_tests.py of yours left.
Done when: 1-6 hold with a flow test each; sheet D:/rc_tmp/port_b/pth1/pth1_sheet.png (hover dog-ear, peel mid-drag, valid
hover, hub target, nudge arrows, Deleted page, Slap Stack page, reward dog-ear); commit on port-b/pth1; DECISIONS entry "PTH1".
Stop when: 2.5 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
