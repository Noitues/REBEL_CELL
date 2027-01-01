# BV1: Autoclave boss on the fight screen + a playable dev entry

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md (and combat.md if present)
Base: port-campaign-b after SY26 (sha in the launch prompt). Rules record: DECISIONS "2026-12-01 SY26"; spec
tools/proto_web/export/ENGINE_ORDER.md W / W2. Reference look: the prototype page's boss fight screen (tools/proto_web,
dev scenario group "HQ boss: AUTOCLAVE"); the designer played it there.
Reuse first: scripts/ui/kit (stickers, grease pen marks, chips, TextDb), the existing takeover fight screen and its
forecast layer. No new art: barriers and outlines are grease pen; seals reuse the existing SEALED wedge look; a distinct
mark for the player's own sealed wedge from existing kit pieces. Red stays reserved (do not use it).
Owns: scripts/ui (takeover fight view, a dev boss panel), scripts/dev/b_boss1_scenarios.gd + a scenario builder,
TextDb keys / strings.csv rows, view flow tests. Not: scripts/core rules (read only), art assets, other screens.

Items (view NEEDS from SY26):
1. Draw: barriers (TakeoverBoss1.barriers: a fixed bar between slot b and b+1), the coming outline s.b1["out"] with
   look-ahead TakeoverBoss1.look (may include your wedges), sealed wedges with seal life, your own sealed wedge distinct,
   the phase (s.bp vs phase_at), last END TURN crossings (last_end.b1x / b1 rows) and the forecast (fc.ev.b1x,
   fc.state.sealed, fc.state.b1["out"]). Target refusal TW_SEALED explained; when every corp wedge is sealed, END TURN
   is shown as the only move.
2. Dev boss panel: the five site toggles (C.boss1_abilities, abilities_on, set_held between END TURNs), ability names
   via new TextDb keys (US English, player words, no lever names).
3. Playable entry: a scenario builder that starts a fight from a BBoss1Scenarios spec (deck, implants, heat -> fight
   request) and a dev menu entry (where dev scenarios already start) listing the boss1 group at bossProto 1. The
   campaign HQ fight stays the stub.
4. One flow test (open a boss1 scenario, END TURN, a seal appears, a toggle changes abilities_on) and a capture pack
   (tools/run_windowed.py, one windowed Godot): phase 1, an outline incl. your wedge, phase 3 with 3 barriers.
Done when: `check.py pre --base <launch sha>` green; test_sy26_autoclave, test_takeover_golden_fights,
test_pv1_golden_parity and the new flow test pass (one --select per name); capture sheet at D:/rc_tmp/captures/bv1/.
Stop when: 2 h or 150k context -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines, with the capture sheet path and how to open the boss in the build.
