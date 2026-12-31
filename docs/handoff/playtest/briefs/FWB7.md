# FWB7 (B3b): a playable four-wedge fight scene - hand, input, live forecast, no playback yet

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check; docs/process/PORT_CONTRACT.md
Base: port-fw @ 37deb1ca7 (FWB6: FwWheelModel + FwWheelSvg generate the wheel from a fight state). Continue on port-fw.
Target look: the 5 kit stills (tools/fw_lab/kit/refs/wheel/*.png at 1920x1080: enemy panel top left, forecast legend top
right, operative panel bottom left, HAND + energy + cards bottom centre, SEND IT bottom right). Locked 2026-12-07.
Generator source (read-only): D:/rc_art/wv1 tools/art_pipeline/wheel (wv1_lib .. wv6) + fourwedge/fw13_lib.js.
Items:
1. Live wheel layers FWB6 left out: forecast pen (port the generator's pen output from the forecast, replacing kit
   pen.json; parity on the 5 stills like FWB6), wedge_paint / wedge_under and drips driven by state (bake on change only).
2. Scene scenes/fw/fw_fight.tscn (+ scripts/ui/fw/*): FwFight from a seed + enemy id; the wheel; the enemy panel, the
   operative panel (health, free losses), the legend, HAND with energy pips and the cards (tools/fw_lab card view; promote
   what the scene needs out of tools/ into scripts/ui/fw). Cards with no kit art yet (the phase-1 cards, e.g. WEAKENED,
   TOXIN, EXPOSED, EXPLOIT, SIDE EFFECT): a plain placeholder face, listed in the report for art-pass.
3. Input (mouse + keyboard; Signal Up, Call Down: the view emits, a controller calls FwPlay / FwResolver): pick a card,
   legal wedges get the dashed outline, click a wedge plays it; illegal = no-op with the reason shown; energy spent;
   number key plays at the mouse; SEND IT (button + Enter) resolves the turn and snaps to the result (playback is B3c);
   the forecast redraws after every play. Win / loss ends on a plain panel.
4. Flow test (one per screen): play golden fight 01's moves through the controller's function calls and reach the same
   end state as test_fwb1_golden. Plus a dev launcher (DevLauncher or a --fw-fight arg) with seed + enemy.
Owns: scenes/fw, scripts/ui/fw, tools/fw_lab, their tests. Not: scripts/core/four_wedge rules (read only), the kit,
takeover / b_fight_view, street_session (B4).
Done when: `check.py pre --base 37deb1ca7` green; flow test passes; capture sheet D:/rc_tmp/captures/fwb7/sheet.png: the
live scene at turn 1, after two plays (forecast visible), after SEND IT, and the end panel; pen parity on the 5 stills.
Stop when: 2.5 h or 150k context -> commit, HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
OPUS-BECAUSE: second half of the generator port (pen + paint) at text parity plus the scene's controller seam; continuity
with FWB6's model and generator design.
