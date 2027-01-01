# EV1: C8 on screen (data event page, card rarity frames) + one capture sheet

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b after the SY32 merge (sha in the launch prompt). Record: DECISIONS "2026-12-02 SY32" (numbers are the
prototype's overnight defaults, not ruled; EPIC stays empty until epicRetag is ruled).
Reuse first: the existing event page (stash) and reward page, scripts/ui/kit (stickers, chips, glass chips, pips), the
VP1 BIconRow, TextDb. No new art: rarity reads as an existing frame / sticker tint from config (red stays reserved).
No walls of text: one short line per option, the full effect on hover.
Owns: scripts/ui (event page, reward page, briefing line), TextDb + strings.csv, view tests, captures. Not: rules (read
only: EventRules, RewardRules), art assets.

Items:
1. Event page for a data event (offer.ev_new): each option from EventRules.preview (label, price, typed effects) as an
   icon row; why-not from EventRules.why (dimmed + reason); a card list for `choose` options via EventRules.legal_ids;
   an UNKNOWN row (EV_CRATE) shows only the price. Moves ev:OPTION[:CARDID] and ev:leave. Preview = result (test).
2. Reward page: each card's rarity (common, uncommon, rare, unique; epic when it exists) as a frame / corner mark from
   config. At rarity5Rule 1 the briefing's unique-roll line says the final tier 3 rack's offer can show one (page
   uqChanceTx wording, player words).
3. Flow tests (the view's driver picks an event option and a rarity card).
4. Capture sheet (tools/run_windowed.py, one windowed Godot): a data event page with a price, a why-not and a choose
   list; a reward page with mixed rarities; the briefing line. Labelled in plain words.
Done when: `check.py pre --base <launch sha>` green; test_sy32_c8, test_sc3_reward_screens and the new tests pass (one
--select per name); sheet at D:/rc_tmp/captures/ev1/sheet.png.
Stop when: 2 h or 150k context -> commit, HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines, with the sheet path.
