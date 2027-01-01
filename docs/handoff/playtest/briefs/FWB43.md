# FWB43: talent wheel kit NF30 (all 73 talents)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check (parity).
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb43 in NEW worktree D:/rc_tmp/fwb43/wt. Pattern: FWB41.
Designer 2026-12-11 "3A" = families as proposed (art-pass DECISIONS "fight header C, weapon cards A restyled, ...
(NF28-NF31)"). Kit: D:/rc_art/art-pass @ 49728a7f, docs/handoff/art_fw1/port/refs/perks/talent_wheel/
(talent_wheel_look.json version "nf30"); README "NF30 changes"; export_nf30.py. Read with `git -C D:/rc_art/art-pass show`.
Changes: 58 new rows in talents / pictos / names + drips_rule.clash.rank; the 15 old entries and every existing png
unchanged. 12 cross-trained copies have cross_of set: player text shows the signature name, never "XT"; the copy mark is a
half-disc badge baked into the picto and before the name. golden gains nine_new.
Items:
1. Re-import the kit as is (entries + new pngs) into assets/fw/kit/talent_wheel/.
2. talent_wheel_look.gd reads the new rows with no code per talent; cross_of copies show the signature's name (no "XT" in
   any player text, the wheel or the archive DOSSIER, M11HQ) with the baked badge.
3. With every talent now covered, remove the old sticker + icon fallback path on the wheel only if nothing else uses it
   (the archive page keeps whatever it needs); the "talents without kit art" lists in tests go.
4. Tests: every talent in the content has a kit entry (family + picto or name); no "XT" in player text; cross_of copies
   show the signature name.
5. Parity: golden nine_new + the two existing goldens vs captures (tools/run_windowed.py only, muted); sheet
   D:/rc_tmp/fwb43/parity_sheet.png and the nine_new capture at D:/rc_tmp/fwb43/nine_new.png.
6. DECISIONS "2026-12-11 FWB43".
Owns: talent_wheel_look.gd, imported files, the DOSSIER talent name lookup, tests. Not: rules, art content, tray / drag /
highlight (still in design).
Done when: `check.py pre --base <BASE>` green; selected tests 0 failing; parity sheet inside the kit's bands or misses
listed with crops.
Stop when: 90 min or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, parity numbers, sheet + nine_new paths.
