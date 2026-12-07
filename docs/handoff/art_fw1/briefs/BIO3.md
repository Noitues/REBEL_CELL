# BIO3 — PAYLOAD card art: the real biohazard (same shape as BIO1)

Rules: docs/process/agent_rules/common.md (skip if missing). Round tag: bio3.
Designer 2026-12-07: "reference a real biohazard symbol, currently it looks a little off". BIO1 (art-pass 1218c3a4)
swapped the VIRUS pictogram; the PAYLOAD card's big purple art is a separate home-made biohazard (fw1
tools/art_pipeline/fourwedge/fw12_lib.js bio12, used by PAYLOAD at line ~100) and still has the old off shape.

Worktrees in place (no new worktree): D:/rc_art/fw1 (art/fw1 @ 822c023c7), D:/rc_art/art-pass. Owns: bio12 / PAYLOAD
art in fw1, docs/handoff/art_fw1/port/** and tools/art_pipeline/port_export/** in art-pass. Not: DECISIONS.md,
CARD_LOCK.md, wv1, other cards' art, D:/Godot/rebel_cell. No godot, no test suite, no installs.

Items:
1. PAYLOAD art draws the BIO1 body path (port/refs/icons/biohazard.json body_d) at the current art size / position,
   keeping the purple halftone sticker treatment, the white die-cut border and the ink outline. No masks or clip paths.
   The small VIRUS pictogram and the chevron on top stay where they are and stay readable.
2. Re-export the PAYLOAD card: export_cards.py (refs/cards, cards_layout.json) and export_vectors.py --only cards for
   PAYLOAD only, merging just that entry into cards_layers.json (a partial run truncates it); then export_bands_v3.py.
3. Sheet D:/rc_tmp/critic/bio3/sheet.png: PAYLOAD old | new at 2x.

## Done when
Items 1-3, commits (`QUICK=1 git commit`, explicit paths) in fw1 and art-pass. Python only via script files, never
with cwd D:/rc_tmp.

## Stop when
45 min, or 20 min without progress -> HANDOFF. Report: RESULT block <= 8 lines: shas, sheet path.
