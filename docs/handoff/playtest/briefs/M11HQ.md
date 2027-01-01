# M11HQ: finish HQ8 / HQ9 in the workshop (alpha audit M11)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/m11hq in NEW worktree D:/rc_tmp/m11hq/wt.
Audit M11 (docs/handoff/gates/ALPHA_AUDIT.md): the workshop still has a TALENTS tab whose DOSSIER is a wall of ~40 talents
in tiny type; RECRUIT is still an HQ tab showing "NO OFFER / every class is in the cell" at crew 1/6.
Rulings already made (DECISIONS): HQ8 (the TALENTS door is DOSSIER, BDossierScreen with tabs operatives / talents /
weapons / stickers); HQ9 + PRS1 (recruiting is a netrun-complete reward only, "Always include operative even if roster
full. User can sell operatives for credits to make room."). Read those entries first; build to them, add no new design.
Items:
1. RECRUIT: remove the HQ RECRUIT tab and any path that shows an empty recruit offer; recruiting reaches the player only
   through the netrun-complete reward (nreward). The crew dock keeps sell / bench.
2. DOSSIER talents: no wall of tiny type. Show the talents as the talent wheel's own look (FWB39, the NF19 kit:
   family color spray + stencil picto / graffiti tag; talents without kit art keep their sticker + icon), grouped by
   family, at a readable size; the full rule text on hover only (kit hover card). Text 1.0; nothing cut with "...".
3. Remove duplicate doors: the workshop and the HQ dock lead to one DOSSIER, not two copies.
4. Tests: no RECRUIT tab or empty-offer state reachable from HQ; the dossier talents page lists every talent once with
   its family; no label in the dossier is clipped (the visual lint the repo already has).
5. Capture: D:/rc_tmp/m11hq/hq.png, dossier_talents.png, nreward_recruit.png (tools/run_windowed.py only).
6. DECISIONS "2026-12-10 M11HQ".
Owns: HQ / workshop screens, BDossierScreen, their tests, strings.csv rows. Not: rules (recruit rules exist), art, the
talent wheel view itself (reuse it).
Done when: `check.py pre --base <BASE>` green; selected tests 0 failing; captures exist.
Stop when: 2 h or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, capture paths.
