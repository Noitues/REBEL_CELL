# PK1: fixed talent stickers (T2) + aimed /root repair with sticker shutdown (K4 C)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-campaign-b 2bf2bf65c. Branch port-b/pk1.
Record: DECISIONS "2026-11-30 Designer playtest (HQ boss) + VS1 balance sheet answers" (T2, K4), "PTT2a", "PCW1", "SY12".
Owns: scripts/core, scripts/state, the HQ / talent wheel view lines that offer the moves, tests. Not: generated content
(levers come from the export; add a port config value only if the export has none, and log it), art.

Designer words:
- T2: "make stickers fixed, and you live with your placement. You can replace a sticker, but not move." (supersedes
  PTT2 answer 6A)
- K4 C: "This was the design ... Corrupted wedge disables the sticker on it, so player will want to choose what sticker
  is reactivated on the repair."

Items (defaults where the words leave a gap; log each as "default, designer to confirm"):
1. T2: remove the HQ move tal:OPID@A@B (refused, rule `sticker_fixed`; the view drops the drag-to-move). Replace = when
   placing a new sheet at a level-up, a sticker may go on an occupied segment; the old sticker is discarded (no refund, no
   cost). Saves with moved stickers load as they are.
2. K4: a cracked (corrupted) /root wedge disables the doctrine sticker on it: its effect is off until the wedge is
   repaired, and the view greys the sticker (existing disabled look; no new art). Aimed repair returns: ws:repair:W and
   shop:hq:W are offered again (aimRepair 1 at the default; plain repair still mends the lowest cracked wedge). The bot
   aims at the cracked wedge whose sticker it values most (simple fixed order is fine).
3. Preview = result, saves round-trip, legacy goldens on their old levers stay green (test_campaign_golden,
   test_raid_golden, test_pv1_golden_parity, test_b_campaign_save, test_raid_route).
4. DECISIONS "2026-11-30 PK1" with the exact rules, plus a short block "for the prototype to mirror" (replace rule, what a
   cracked wedge disables, which wedges repair may aim at, lever names / values).
Done when: tests for 1-3; `check.py pre --base 2bf2bf65c` green.
Stop when: 2 h or 150k context -> HANDOFF.
Report: the RESULT block of common.md, <= 15 lines.
