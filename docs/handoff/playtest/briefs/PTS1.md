# PTS1: strip pass (removals, renames, costs in grease pen, health + RAM rings) from the designer playtest 2026-11-24

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Record: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md (ids below; target states there) + DECISIONS "Designer answers to the
playtest sheet". Base: port-campaign-b (sha in the prompt).
Reuse first: scripts/ui/kit (stickers, grease pen, sheet) and the art look pieces already used by these screens; build no
parallel widgets. Buttons are stickers (NR10).

Owns: the fight view, sticker sheet, netrun street HUD, reward screen code + their flow tests and player text (scripts/ui/b/*,
      scripts/ui/kit/* only where a kit piece needs a flag), content text for the PAYLOADS -> STICKERS rename
Not: scripts/core rules, the forecast redesign (CB14), sticker hover/peel/drag (CB10-12), nudge arrows (CB25), Deleted /
     Slap Stack pages (CB7, CB8), the reward notebook layout (RW3-RW12), cinematics, the CITY button (NR9: comes with the
     scroll-out zoom later)

Items
1. Fight: CB1 no text under stickers; CB3 no black circle/cross for not placeable; CB6 remove "LOADED . KEYS 1-5 QUEUE 5
   SPENT 0" (keep the deleted count for CB7 later); CB9 resting stickers do not float; CB13 remove idle helper pen numbers
   outside segments; CB15 remove the commit forecast panel; CB16 remove the "GYRO FIGHT TURN ..." panel and write "Turn #" in
   grease pen above SEND IT; CB17 remove the schedule panel; CB18 UNDO as a sticker, grayed when unavailable; CB26 remove
   the pencil sticker outlines on the sheet paper.
2. CB5: player-facing PAYLOADS -> STICKERS everywhere; the word sits at the center of the sticker page header.
3. CB19 (ruling 3B): remove the operative health / RAM panel; draw health and RAM as twin rings in the wheel hub (health
   outer, RAM inner, readable at a glance at 1920x1080). Tuning in config, no magic numbers.
4. Netrun street: NR7 remove the bottom-left mini-map; NR8 remove the GO button; NR11 remove "The Vault" sticker on the final room.
5. Reward: RW1 remove "PEEL 1 OF 3"; RW2 remove "ROUTER CLEARED".
6. RW13: stickers never change face: no cost printed on any sticker (reward, shop, stash, fight); costs are a circled grease
   pen number beside / over the sticker.
Keep every removed function reachable where a later item needs it (e.g. forecast data stays in core; only its panel goes).

Checks: QUICK=1 commits + the flow tests you touch via run_tests --select; no check.py pre. One windowed Godot at a time.
Before handing back: godot_procs --kill-mine and no run_tests.py of yours left (a windowed capture that hangs: kill it by PID).
Done when: 1-6 hold; before/after sheet D:/rc_tmp/port_b/pts1/pts1_sheet.png (fight, netrun street, reward); flow tests green;
commit on port-b/pts1; DECISIONS entry "PTS1".
Stop when: 2 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
