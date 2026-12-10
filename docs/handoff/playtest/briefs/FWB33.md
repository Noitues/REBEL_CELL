# FWB33: implant trigger tags off the chip die (art-pass review of FWB31)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb33 in NEW worktree D:/rc_tmp/fwb33/wt. Pattern: FWB31.
Art-pass on D:/rc_tmp/fwb31_sheets/perks.png: on the five live implants (DEADMAN, FILTER, PLATED, ETCHING, SNAPNUDGE)
the old trigger tags (FIRE / SPIKE / BLOCK / DELAY / POINTER) are drawn over the NF13 chip die and cover its icon.
Items:
1. In NotebookChip (and wherever implant chips with trigger tags draw: stash, reward, offer, class pick), move the trigger
   tags off the die: under it, or beside it on the post-it, so the die's icon is fully clear. Same rule for every
   implant that draws a die (letter die implants keep today's look unless the tag also covers their letter).
2. Talent die size: ONLY if the coordinator has relayed the designer's answer by the time you start (art default:
   keep the dark segments, scale the talent die up to fill the icon square); otherwise skip and say so.
3. Crop: the notebook strip with the five live implants before / after: D:/rc_tmp/fwb33/tags.png (+ the talent
   wheel if item 2 ran).
4. DECISIONS "2026-12-09 FWB33".
Owns: NotebookChip / notebook_pieces drawing, talent_wheel_view icon size (item 2 only), screens tests, capture.
Not: rules, content, kit files.
Done when: `check.py pre --base <BASE>` green; the crop exists.
Stop when: 60 min or 100k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, crop path.
