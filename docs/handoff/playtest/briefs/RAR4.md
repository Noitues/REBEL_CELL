# RAR4: rarity = a spray halo on the page (art NF52), replacing the NF50 rim band

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check (parity).
Base: port-campaign-b @ <BASE>. NEW branch port-b/rar4 in NEW worktree D:/rc_tmp/rar4/wt.
Designer 2026-12-12: the rim ring rejected ("Oof the rarity looks super rough and bad ..."), then "C3 for sure", "I dont
think it needs to grow in size, just be a color", "P2" (art-pass DECISIONS "rarity = C3 spray halo", "rarity halo palette
= P2"). Kit: D:/rc_art/art-pass @ e17d60529, docs/handoff/art_fw1/port/refs/rarity_halo/ (nf52.json: recipe, tier_rgb = P2,
P1 kept as alt; tier textures with a shared alpha; 32 goldens); README "NF52 rarity halo"; compositor + check
tools/art_pipeline/port_export/export_nf52.py. Read with `git -C D:/rc_art/art-pass show`; never edit art.
Look: a spray halo painted on the PAGE behind the sticker / loot face: one size (an ellipse 1.28 x the sticker box; loot faces
sized by the silhouette bbox), speckled wobbling edge, 2 drips, 8 stray dots; 3 variants + mirror picked by crc32(card id),
never by tier; the tier is the color only (uncommon 45,60,150; rare 135,95,10; epic 140,25,50; unique 22,20,30). Reward row:
slot cap A (each halo fades to 0 at the 112 px slot midline over 16 px; free up / down and on the end slots).
Motion: page paint, so it stays when the sticker lifts; on slam it puffs 1.08 at alpha 0.7 for 3 frames; on dissolve it fades
with the sticker. Common: no halo (check the README).
Items:
1. Remove the NF50 band from both paths (RAR1 sticker path in b_reward_sticker / RarityBand, RAR2 loot faces in FwCardView)
   and its imported kit + tests (keep nothing unused).
2. Import the NF52 kit as is; draw the halo behind the sticker / loot face on the page layer, every value from nf52.json
   (tier_rgb = P2). Deterministic variant by crc32(card id).
3. Slot cap A on the reward row; motion as above, wired into the StickerFx states (lift: halo stays; slam: puff; dissolve:
   fade together); MotionSkip lands it.
4. Tests: variant from crc32 and never from tier; color per tier; one size; the slot-cap fade at the midline; halo stays
   on lift; no band left anywhere.
5. Parity vs the 32 goldens (tools/run_windowed.py only, muted); sheet D:/rc_tmp/rar4/parity_sheet.png; the reward screen at
   all 4 tiers D:/rc_tmp/rar4/reward_tiers.png and one loot offer D:/rc_tmp/rar4/loot_offer.png; every file on disk.
6. DECISIONS "2026-12-12 RAR4".
Done when: `check.py pre --base <BASE> --timeout 3000` green; selected tests (stfx, rar) 0 failing; captures exist.
Stop when: 2 h or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, parity numbers, capture paths.
