# IMP1: implant stickers for all 63 implants (art NF42)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE> (after KVG1-6). NEW branch port-b/imp1 in NEW worktree D:/rc_tmp/imp1/wt. Pattern: FWB31 (PerkArt).
Designer "Start all" (art-pass kit-vs-game audit item 6, "art first, then port"). Kit: D:/rc_art/art-pass @ 67e3bed4: 49 new
stickers in the NF13 recipe, so all 63 b_implant_* have refs/perks perk_I_<PROTO>.png (svg, png 1x, png 2x); layers.json
rows carry game_id; the map is perks_nf42.json; README "NF42 changes"; export_nf42.py checks 0 missing. Read with
`git -C D:/rc_art/art-pass show`; never edit art.
Items:
1. Import the new stickers + perks_nf42.json as is into the shipped kit path PerkArt already reads.
2. PerkArt resolves every b_implant_* through perks_nf42.json (game_id), and the letter-chip fallback goes
   (scripts/ui/.../perk_art.gd:9, notebook_pieces.gd:301) once no implant needs it.
3. Stickers: no outline or rim in any state (standing rule 2026-12-11); hover / select = lift + shadow until NF43.
4. Tests: all 63 implant ids resolve to a sticker; no letter chip reachable.
5. Captures (tools/run_windowed.py only, muted): the notebook implant chip and the archive dossier implants page,
   D:/rc_tmp/imp1/notebook.png and dossier.png (every reported file on disk).
6. DECISIONS "2026-12-11 IMP1".
Owns: PerkArt, notebook implant chip, archive implants page, imported files, tests. Not: rules, art content.
Done when: `check.py pre --base <BASE>` green; selected tests 0 failing; captures exist.
Stop when: 90 min or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, capture paths.
