# PTK1: combat forecast v2, hub gauges, nudge arcs, Integrity (designer review 2026-11-25, build step A)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md and screens.md
Record: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md section "Designer review 2026-11-25" (CB29, CB30, CB31, GL1, PN2, MF3).
Base: port-campaign-b (sha in the prompt). Builds on PTF1 (forecast marks), PTH1 (nudge arrows), PTS1 (hub). Reuse the kit's grease pen.

Owns: the fight view (b_fight_view.gd and its forecast / hub / nudge pieces), DefaceLook + fight look knobs, player text (Integrity),
      flow tests
Not: scripts/core rules (read only; NUDGE's rule is unchanged); SEND IT animations (CB20 and CB30.7 block run-in: later step);
     pointers (CB22); the reward / shop / HQ layouts (except the HP -> Integrity word)

Items
1. CB29: NUDGE arrows are a plain arc + arrowhead (not sickle shaped). NUDGE is immediate: when it lands, the wheel turns that way
   at once (the END TURN spin then runs as before, so the final position equals today's; the forecast follows the turned wheel).
2. CB30 forecast (hover marks from PTF1):
   - damage: pen arrow from the SOURCE wedge's icon to the TARGET wedge's number; "-2" written beside the number, as large as the
     wedge's value;
   - remove the yellow words (whatever they are now);
   - statuses: arrow from source icon to target icon, the status name + "x1" (amount) written bigger than now;
   - block / defend / shield: a BLUE line from the source icon to the target wedge's name + blue "BLOCK x3";
   - SEND IT hover: a lost wedge gets a big red X (no hatch); a gained wedge a big green circle around it (no hatch);
   - remove PTF1's shield shimmer overlay (CB21) entirely (the block run-in animation comes with SEND IT animations later).
3. CB31 hub: green integrity ring wider, its right-most 3 units replaced by "25/27" (current/max integrity); RAM ring wider with
   clearer gaps between segments, its right-middle reserved for "2/3" (current/max RAM); remove CORP SPIN from the center; the center
   number is the TURN number (number only, a bit smaller); remove the pen TURN + value above SEND IT.
4. GL1: operative HP is "Integrity" in every player text (fight, HUD bar "RUN HP", reward log, stash, HQ, shop). Text db only.
5. PN2: Slap Stack page "x2" counts stay black (check it holds after any pen color change).
6. MF3 "no black circles, pretty much ever": the sticker cost circle + number is NOT removed (PN1 recolors it once the designer picks
   a color; leave it as is). Find every other black circle drawn on combat, reward, stash, shop and HQ screens; remove the
   decorative / pen ones; list the rest (e.g. sticker cost badges) with a crop each in the report for the designer to rule on.
Colors, widths, sizes, offsets in config / look resources; no magic numbers.

Checks: QUICK=1 commits + flow tests via run_tests --select (include test_ptf1_forecast, test_pth1_sticker_handling, test_deface_look,
test_pts1_sticker_word, test_ptb1_fight_input, test_hud1_one_bar, test_b_screens_flow, test_b_campaign_mouse); replay tests set
TakeoverFightConfig.proto_replay; no check.py pre. One windowed Godot at a time; kill a hung capture by PID. Before handing back:
godot_procs --kill-mine AND no run_tests.py / precommit.sh of yours left (Get-CimInstance); if you cannot stop one, say so with its PID.
Done when: 1-6 hold with a flow test each; sheet D:/rc_tmp/port_b/ptk1/ptk1_sheet.png (nudge arcs, a damage + status + block hover,
SEND IT hover with a red X and a green circle, the hub with 25/27 + 2/3 + turn number, Integrity word, black-circle crops);
commit on port-b/ptk1; DECISIONS entry "PTK1".
Stop when: 2.5 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
