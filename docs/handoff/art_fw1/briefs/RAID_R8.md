# RAID_R8 — blueprint x real city at ~50 %: dark blue and white plan

Rules: docs/process/agent_rules/common.md (skip if missing). Round tag: raid_r8. Follows RAID_R7 (fw1 951a56901
raid_r7_base / looks / sheet.py; art-pass 416c72aac RAID_IDEAS R7; sheet D:/rc_tmp/critic/raid_r7/sheet.png; captures
D:/rc_tmp/raidcity/). Designer 2026-12-12 (DECISIONS "... (NF48, RAID_R8)"): "For the raid look, show me the BP1 with about
half the real city color and detail blended in. Same but with the white plan as well".

Items:
1. BP1-50: BP1's dark-blue blueprint with the real night render (colour + detail: windows, signs, neon) at about 50 %.
2. BP2-50: BP2's white printed plan with the real render at about 50 % (keep it readable: the real colours may need to
   sit under a light wash so the white plan still reads as a plan).
3. Each: planning + execution + the action close-up (action_a), with R7's grid, focus (site block lit, rest dimmed) and
   big effects unchanged. Optional: a 35 % / 65 % pair for the one you think works best, to bracket "about half".
4. Sheet D:/rc_tmp/critic/raid_r8/sheet.png (rows BP1-50 / BP2-50: planning | execution | action, R7 BP1 for
   reference); RAID_IDEAS.md R8 section.
Also fix R7's open point if cheap: roads 1 cell wide as in the spec (say if the lot squares make that impossible).

Owns: fw1 tools/art_pipeline/raid/raid_r8_* (new, may import raid_r7_*), art-pass RAID_IDEAS.md (R8 section). Not: kit
refs, DECISIONS, STANDING_RULES, CARD_LOCK, wv1, D:/Godot/rebel_cell (read only). No Godot window, no suite, no installs.
Existing worktrees only; explicit paths; NF48 runs at the same time.

## Done when
Items 1-4, commits (`QUICK=1 git commit`, explicit paths). Python only via script files, never cwd D:/rc_tmp.

## Stop when
90 min, or 20 min without progress -> HANDOFF. Report: RESULT block <= 8 lines: shas, sheet path, blend values, road width.
