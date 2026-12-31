# FW9: torn edge on the red SEND IT stamp ring (one item) - art-pass locks on this sha

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check; docs/process/PORT_CONTRACT.md
Base: port-b/fw-lab @ 9fda49d08 (FW8). Continue on port-b/fw-lab. Kit: tools/fw_lab/kit (art-pass a852e7c4), bands v3.
Item:
1. The stamp ring (ref filter wvTornP0) draws with a torn edge like the ref, using the same technique the wedges already
   use for their torn edges (kit wvTorn edge mask textures + PAINT_RECIPE parameters). No SVG filter; the biohazard glyph
   inside stays crisp. Every stamp site (r39 and r54). Change nothing else.
Owns / Not: as FW1-FW8. Not: anything but the stamp ring. Card texture gaps go to B3 (designer FW4 item 6).
Done when: `check.py pre --base 9fda49d08` green; sheet D:/rc_tmp/captures/fw9/parity_sheet.png + parity.json; in-band per
still vs FW8; stamp crop pairs ref | godot at 4x (big, big2, small).
Stop when: 45 min or 80k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines.
