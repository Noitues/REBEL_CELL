# FWB18a: four-wedge hand cards enlarge on hover (designer 2026-12-09 ruling 5A)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb18a in NEW worktree D:/rc_tmp/fwb18a/wt.
Ruling (DECISIONS "2026-12-09: Designer rulings on the art morning review" item 5): hand cards stay ~50 px; hovering a
hand card shows it enlarged so the face reads.
Items:
1. In scripts/ui/fw/fw_hand_card.gd / fw_fight_view.gd: on mouse hover, draw the hovered card larger (scale from named
   constants, e.g. ~2.5x, raised above the hand row, drawn on top of neighbours and the wheel, never clipped by the
   screen edge). The row layout does not shift; leaving the card restores it. Click / pick / key play behave as today.
   Use the existing baked face texture (no new bake, no per-frame cost beyond the draw).
2. If a pick-lift already exists, hover and pick must combine sensibly (picked + hovered = enlarged and marked).
3. One flow test (screen rule 6 scope): hover a hand card -> enlarged flag/size set; mouse exit -> restored; pick still works.
4. Capture via tools/run_windowed.py (one window), a fight with a hovered card at hand start, middle and right edge:
   D:/rc_tmp/captures/fwb18a/sheet.png.
5. DECISIONS "2026-12-09 FWB18a" (scale, placement).
Owns: scripts/ui/fw (hand card, fight view), its test, capture script. Not: rules, kit files, content.
Done when: `check.py pre --base <BASE>` green; `run_tests --select fwb` 0 failing; sheet exists.
Stop when: 75 min or 90k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, with the branch head sha and sheet path.
