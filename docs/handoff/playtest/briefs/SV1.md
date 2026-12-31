# SV1: G2 on screen (doctrines, implant carriers, prices, SUPPLY LINES, EARLY WARNING) + PTT2 leftovers

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b after the SY29 merge (sha in the launch prompt). Rules record: DECISIONS "2026-12-01 SY29".
Reuse first: scripts/ui/kit (stickers, chips, TextDb), the existing doctrine pick page, implant chips, HQ screen pills,
the netrun reward page (as the template for SUPPLY LINES), BWheel2Pickers. No new art (doctrine stickers come later
from art DV1: use the existing doctrine sticker look). Red stays reserved. No walls of text: one short line each.
Owns: scripts/ui (HQ screen, doctrine page, implant chip / tooltip, shop / offer views, a SUPPLY LINES page, raid
incoming list, b_raid_place_model content ids), TextDb + strings.csv, view flow tests, captures. Not: scripts/core
rules (read only), art assets.

Items (view NEEDS from SY29):
1. Prices = what is paid: implants through PriceRules.implant_price; the HQ / shop pills that read K.lv("buyInv" /
   "repairCost" / "buyDepot" / "buyVault" / "buyDevStar" / "shopHqCost") or gs.ws_order_cost(st) directly
   (b_hq_screen.gd around lines 1371, 1422-1429, 1627, 1841-1874, 2125) use gs.ws_cost(w), gs.shop_hq_cost(),
   gs.ws_order_cost(st, true). A test: each shown price == the price the move charges.
2. Doctrine page: 12 stickers via cell.text_field(d); LEAK's early form from leak_route()["early"] / ["mark"].
3. Implant carrier: c.carrier_of(k) on implant chips and tooltips ("active when <op> runs the street").
4. SUPPLY LINES page from c.offer.supply: "SUPPLY LINES: <op> takes one payload before the netrun starts"; moves
   card:K / card:skip / reroll.
5. EARLY WARNING: the raid incoming list reads RaidSetup.peek_last_round(s, k, gs.raid.wave_pre()).
6. scripts/ui/raid/b_raid_place_model.gd: read SENTRY / BEACON / LURE / MAST / DRONE from content, then drop the
   whitelist NOTE in test_import_b's no-content-id-in-scripts test.
7. PTT2 leftovers: the SECOND HOLSTER / MENDER panel must not overlap crew slots at 1280x720; the raid talent panels sit
   at the top of the raid info (as the brief read); the w2 sticker texts get strings.csv rows (w2.<id>.name / netrun /
   raid) through the text export.
8. Flow tests per screen touched; capture pack (tools/run_windowed.py, one windowed Godot): doctrine page, an implant
   tooltip with its carrier, the SUPPLY LINES page, HQ pills, the raid incoming list with EARLY WARNING, the HQ picker
   panel.
Done when: `check.py pre --base <launch sha>` green; test_sy29_g2, test_import_b, test_ptt2_wheel2_view, test_pcw1_cell_doctrine
and the new tests pass (one --select per name); capture sheet at D:/rc_tmp/captures/sv1/.
Stop when: 2.5 h or 150k context -> commit, HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines, with the capture sheet path.
