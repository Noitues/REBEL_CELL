# RU1W: wire the C5 raid unit icon states (art RU1 NEEDS)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b (sha in the launch prompt; includes the art/ru1 merge). Handoff: docs/handoff/art_ru1/RU1_HANDOFF.md.
Owns: scripts/ui/raid (board unit look, RaidLookMarks / RaidVehicle callers), raid view tests. Not: icons, the bake
pipeline, raid_look.tres values, scripts/core rules (read state only).
Items:
1. The raid board picks the icon variant from live unit state each frame it already redraws: walker_shield while the
   unit's shield pool > 0 else walker; rover_hidden while STEALTH hides it else rover; swarm / swarm2 / swarm1 by bodies
   alive (3 / 2 / 1). Read the state the SY23 rules already keep; no new rule state. Levers 0 (no shield / stealth /
   swarm): the base icon.
2. A test per variant through the same function the board calls (shield to 0, reveal, a body dies).
Done when: `check.py pre --base <launch sha>` green; test_raid_look, test_ru1_raid_unit_icons, test_sy23_raid_c5 and
the new tests pass (one --select per name).
Stop when: 90 min or 120k context -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
