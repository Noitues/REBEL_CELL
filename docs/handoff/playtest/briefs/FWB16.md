# FWB16: elite four-wedge fights, per-enemy loot tables, no repeat talent offers (designer G1 direction + OVERNIGHT defaults)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-campaign-b @ ddee02eec. NEW branch port-b/fwb16 in NEW worktree D:/rc_tmp/fwb16/wt.
Read DECISIONS "2026-12-08: Designer answers ..." (G1, G6 designer words) and "2026-12-08 night: OVERNIGHT defaults"
(G1 A, G1b A, G1c odds, G6 C), plus "FWB9" (the wheel -> enemy table, elites -> warden) and "FWB14".
Items:
1. Elites (G1 A): elite and rack nodes draw from the same wheel -> enemy table as normal nodes (WARDEN loses its special
   place). Elite strength = fw_seam_config levers passed through the fight's existing inputs/cfg only (e.g. corp
   integrity bonus, enrage one turn earlier). If the four-wedge engine has no input for a lever, do not touch
   scripts/core/four_wedge: use what it takes and list the missing lever in DECISIONS for the four-wedge session.
2. Loot (G1b A, G1c): every four-wedge street fight pays its card reward from its enemy's loot table: new content config
   (one row per enemy: card ids + weights; default = the offerable four-wedge card pool, weight 1, so tuning is data
   only), rarity rolled first from the breakdown (normal common / uncommon / rare 60 / 30 / 10, elite 30 / 45 / 25,
   levers), then a weighted card of that rarity (fall back to the next lower rarity when empty; ties by id), on a seeded
   RngService stream. Elites also give one implant through the existing implant offer / grant path. Takeover fights
   (switch off, HQ, bosses) keep today's rewards. GLITCH and rarity Q / J never come from a loot table (uniques keep the
   existing unique offer).
3. G6 C: a talent the operative already holds is never offered again (talent wheel / level-up offers); a no-dupe pool
   that empties falls back as the existing code does (say how).
4. U_DEAD and U_KEY (FWB14 finding: build "CLASS" ranks them 2 where class mates rank 3, so they are never offered):
   OVERNIGHT default = rank them with their class mates (3). Smallest change; say where.
5. Tests: seeded loot rolls (odds within the stream, fallback, elite implant), elite enemy from the normal table, elite
   levers reach the fight input, no repeat talent offer, U_DEAD / U_KEY reach an offer; switch-OFF campaign / street /
   takeover tests unchanged (test_takeover_end_turn already fails on base: leave it, say so).
6. DECISIONS "2026-12-08 FWB16" (each default marked "OVERNIGHT default, designer to confirm").
Owns: fw_street_adapter.gd, street_session seam, fw_seam_config, the new loot config + schema (schema_smoke check),
the talent offer code, the unique roll rank, tests. Not: scripts/core/four_wedge, generated content, Takeover internals.
Done when: `check.py pre --base ddee02eec` green; `run_tests --select fwb` 0 failing; campaign / street pass.
Stop when: 2.5 h or 140k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 15 lines, with the branch head sha.
