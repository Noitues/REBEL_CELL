# WS1: workshop weapon cards as die-cut silhouette stickers (art NF34-NF36, audit S4)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check (parity).
Base: port-campaign-b @ <BASE>. NEW branch port-b/ws1 in NEW worktree D:/rc_tmp/ws1/wt. Pattern: FWB39 / FWB42.
Designer 2026-12-11 "Send it now" (art-pass DECISIONS "weapon cards = NF33 silhouette stickers, refine then kit (NF34)",
"gun poses and device identity (NF35)", "bomb redo, gate / lure one piece (NF36)", "shaped charge = dynamite", "gate =
lifted arm + joining base"). Kit: D:/rc_art/art-pass @ ded343f8, docs/handoff/art_fw1/port/refs/workshop/ (kinds/ 22 kinds
+ anchors, glyphs/ one per weapon, families.json, weapon_cards.json: 44 ids = 33 weapons + 11 devices -> kind, family,
numbers, diagram spec; paper tag, tape, hazard strip, states; golden/); README "NF34 workshop weapon cards" + "NF35
changes" + "NF36 changes"; compositor + check tools/art_pipeline/port_export/export_nf36.py. frame/backdrop.png is a
mock (do not ship). Read with `git -C D:/rc_art/art-pass show`; never edit art.
Look: each weapon / device card is a die-cut sticker shaped like its kind (no rectangle panel), family color + halftone
(EXPLOSIVE #ffd21f), big DMG number, SHOTS / REACH as picto badges, a tilted name banner, the grid diagram on a taped
paper tag, "?" for the full text on hover. States: hover = lifted; selected = acid rim; can't afford = grey body + yellow
hazard strip "NEED n CREDITS".
Items:
1. Import the kit as is into assets/fw/kit/workshop/ (FwKit.load_png / res:// that ship).
2. Workshop WEAPONS tab (and wherever the same weapon card is reused: armory buy, raid tray if it uses this card) draws the
   sticker card from weapon_cards.json. Numbers: DMG / SHOTS / REACH and the diagram come from the GAME's weapon content
   (the kit's numbers are art references; if they differ from content, content wins and the mismatch is listed). Price =
   the market price from the rules, never the kit's $ (content cost only). Every id in the game's weapon / device content
   maps to a kit entry, or is listed.
3. States wired to the rules: selected, affordability (NEED n CREDITS uses the rules' shortfall), hover lift.
4. Tests: every weapon / device id resolves to a kind + glyph; the price shown equals the market price; can't-afford
   state iff the rules say so; no Label text cut ("..." / wrap).
5. Parity: captures vs golden/ (tools/run_windowed.py only, muted); sheet D:/rc_tmp/ws1/parity_sheet.png; plus the real
   WEAPONS screen at D:/rc_tmp/ws1/weapons_screen.png.
6. DECISIONS "2026-12-11 WS1".
Owns: the workshop weapon card view and its reuses, imported files, tests, strings rows. Not: rules, prices, art content.
Done when: `check.py pre --base <BASE>` green; selected tests 0 failing (incl. test_b_city_campaign_mouse, test_import_b);
parity sheet + screen capture exist.
Stop when: 2.5 h or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, ids without kit art, number mismatches, capture paths.
