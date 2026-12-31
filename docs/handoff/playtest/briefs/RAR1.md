# RAR1: rarity ring = patterned band on the sticker's own border (art NF50, locked)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check (parity).
Base: port-campaign-b @ <BASE>. NEW branch port-b/rar1 in NEW worktree D:/rc_tmp/rar1/wt.
Designer 2026-12-12 "Yes lock and build into kit" (art-pass DECISIONS "rarity band W1", "stripes on body colour with thin
black outline", "rarity ring locked (NF50 kit)"); earlier: "orange on pink washes out completely". Kit: D:/rc_art/art-pass
@ 7a325138d, docs/handoff/art_fw1/port/refs/rarity_ring/nf50/ (nf50.json: band 9.72 base px = 9.25 % of the body's min
side, inset 2, contour rule offset(-inset) minus offset(-(inset+band)), layer list; tex_ / out_ <tier> masks 1x / 2x (48 /
96 px tiles); 32 goldens); README "NF50 rarity ring (locked)" (layer order, draw rule, what to delete). NF47 / NF48
superseded. Read with `git -C D:/rc_art/art-pass show`; never edit art.
Look: a band on the sticker's own inset border (bursts included; it closes at the spike tips); no ground under it (the body
color shows); on it the tier pattern in the tier color with a 1.0 px black outline on each shape: uncommon sparse diagonal,
rare dense diagonal, epic chevron, unique checker. No inner edge line.
Items:
1. Import the nf50 kit as is.
2. b_reward_sticker: draw the band per the README (clip the tier texture to the contour band; outline baked from the CLIPPED
   shape per the README's bake rule, since the out_ tiles miss the outline on the band's cut edges); delete the STFX3 3 px
   polyline loop, RARITY_RING_PX and RARITY_INSET_PX. The band is part of the sticker body (peels and dissolves with it;
   StickerFx snapshot includes it). Common = no band (check the README).
3. Tests: each tier picks its pattern; band width / inset from the json; the band follows the die-cut contour (bursts
   included); no polyline ring left.
4. Parity vs the kit goldens (tools/run_windowed.py only, muted); sheet D:/rc_tmp/rar1/parity_sheet.png; the reward
   screen with all 4 tiers D:/rc_tmp/rar1/reward_tiers.png; every file on disk.
5. DECISIONS "2026-12-12 RAR1".
Owns: b_reward_sticker and its rarity drawing, imported files, tests. Not: rules (rarity comes from content), art content.
Done when: `check.py pre --base <BASE> --timeout 3000` green; selected tests (stfx tests included) 0 failing; captures exist.
Stop when: 2 h or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, parity numbers, capture paths.
