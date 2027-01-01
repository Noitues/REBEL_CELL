# PTF1: hover forecast in grease pen + shield overlay (designer playtest 2026-11-24, CB14 + CB21)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md and screens.md
Record: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md (CB14, CB21). Base: port-campaign-b (sha in the prompt).
Data: the forecast numbers already exist in core (scripts/core/takeover_forecast.gd; preview must equal the real result,
rule 6). This pass is presentation only: read the forecast, draw it in grease pen. Reuse the kit's grease pen strokes.

Owns: the fight view's forecast drawing (scripts/ui/b/b_fight_view.gd + a kit piece if needed), DefaceLook / config knobs,
      flow tests
Not: scripts/core rules (read only; add a read-only accessor if a number is missing), pointers (CB22, later), send-it
     animations (CB20, later), the commit forecast panel (stays removed)

Items
1. Nothing forecast while idle (no hover, nothing carried).
2. Hover a segment: only that segment's forecast, in and out, as grease pen numbers + arrows from each source: red damage,
   green heal, yellow armor / defense, purple everything else (statuses, marks, ...). Nothing else. In white, outside the
   segment's rim: "#N" = its place in this turn's resolution order.
3. Hover SEND IT: white "#N" outside every segment that acts; red final health crossing out each segment's current value
   (the struck value stays readable); red cross-hatch over segments to be lost, green cross-hatch over segments to be gained.
   Nothing else.
4. While carrying a sticker over a valid spot the forecast stays off (PTH1: only the sticker + pen circle).
5. CB21: a shielded segment shows a wedge-wide shield overlay (not only the red bar); readable under the hover marks.
6. Colors, stroke widths, offsets in config (DefaceLook or the fight look resource), no magic numbers.

Checks: QUICK=1 commits + flow tests via run_tests --select (include test_deface_look, test_pth1_sticker_handling); no check.py
pre. One windowed Godot at a time; kill a hung capture by its PID. Before handing back: godot_procs --kill-mine, no run_tests.py left.
Done when: 1-6 hold; flow test: hover a segment -> its marks only, hover SEND IT -> order + strike + hatches, idle -> none;
sheet D:/rc_tmp/port_b/ptf1/ptf1_sheet.png (idle, segment hover with damage + heal + defense sources, SEND IT hover with a loss
and a gain, a shielded segment); commit on port-b/ptf1; DECISIONS entry "PTF1".
Stop when: 2 h -> HANDOFF.
Report: the RESULT block of common.md, <= 15 lines.
