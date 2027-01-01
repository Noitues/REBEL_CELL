# BOSSUI1: HQ boss without the dev panel, site-to-ability links on the map (alpha audit M6)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/bossui1 in NEW worktree D:/rc_tmp/bossui1/wt.
Audit M6 (docs/handoff/gates/ALPHA_AUDIT.md): the HQ boss screen shows "DEV: SITES HELD (a held site switches its
ability off)" with checkboxes A3-E3 to the player (scripts/ui/b/boss1_panel.gd; s5/shots/0002 under
D:/rc_tmp/alpha_audit). PORT_SPEC 18.1: each tier 3 site the player holds switches one boss ability off; the map should
show which site switches which ability. Rules: scripts/core takeover_boss1.gd (~line 114).
Items:
1. The DEV checkboxes show only in dev mode (the same gate as the other dev panels, F2); the player build never shows them.
   The boss screen shows the switched-off abilities as facts from the campaign (held sites), read-only.
2. Campaign map: each tier 3 site carries a small sticker of the boss ability it switches off (struck through when the
   site is held). Use existing kit stickers / icons; if an ability has no icon, use its short name on a tape label and
   list it in the report (art ask, no new art).
3. Boss screen: each ability line names the site that switches it off and shows OFF when that site is held.
4. Tests: the player path never builds the DEV panel; the map's site->ability pairs equal the rules' table; held state
   matches the campaign.
5. Captures: map with the stickers, boss screen with one ability off: D:/rc_tmp/bossui1/ (tools/run_windowed.py only).
6. DECISIONS "2026-12-10 BOSSUI1".
Owns: boss1_panel.gd, boss screen view, the campaign map site dress, tests. Not: boss rules, art files.
Note: AUTOCLAVE is still the Takeover boss until the four-wedge session exports its four-wedge version; build the map
links from the rules' site->ability table so they survive that swap.
Done when: `check.py pre --base <BASE>` green; the tests it selects 0 failing; the captures exist.
Stop when: 2 h or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, capture paths, any ability without an icon.
