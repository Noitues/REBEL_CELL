# WS2: weapon card kit corrections (art NF38)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check (parity).
Base: port-campaign-b @ <BASE> (after FWB45). NEW branch port-b/ws2 in NEW worktree D:/rc_tmp/ws2/wt. Pattern: WS1.
No look change from the designer: kit corrections for WS1's three findings. Kit: D:/rc_art/art-pass @ 87e921b7,
docs/handoff/art_fw1/port/refs/workshop/ (46 cards, 24 kinds); README "NF38 changes"; export_nf38.py (export_nf36 goldens
superseded). Read with `git -C D:/rc_art/art-pass show`.
Items:
1. Re-import the kit as is (tag/paper.png now fully opaque; diagrams alpha-composited; kinds.json kinds.K.strip =
   [x, y, angle]; new kinds STRIKE and POD with glyph + diagram for orbit (STRIKE MARKER) and pod (MICRO-MISSILE POD), both
   EXPLOSIVE).
2. FwWeaponCard: place the hazard strip from kinds.K.strip (never over the name banner, number or glyph); drop WS1's
   opaque-cell workaround if the kit now covers it; keep the centered number / banner (the compositor now does the same).
3. orbit and pod draw the sticker card; no weapon id keeps the old panel card (remove that fallback if nothing uses it).
4. Tests: every weapon / device id has a kind (46); the strip rect never intersects the banner / number / glyph rects on any
   card (same check as the kit's layout check); WS1's tests stay green.
5. Parity vs the NF38 goldens (tools/run_windowed.py only, muted); sheet D:/rc_tmp/ws2/parity_sheet.png; the WEAPONS
   screen with at least one can't-afford card at D:/rc_tmp/ws2/weapons_screen.png.
6. DECISIONS "2026-12-11 WS2".
Owns: FwWeaponCard / model, imported files, tests. Not: rules, prices, art content.
Done when: `check.py pre --base <BASE>` green; selected tests 0 failing; captures exist.
Stop when: 90 min or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, parity numbers, capture paths.
