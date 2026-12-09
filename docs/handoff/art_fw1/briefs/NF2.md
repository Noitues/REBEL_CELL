# NF2 — EXPOSED v21 clover as a proposal next to the locked face; POWERS + TOXIN in refs/icons

Rules: docs/process/agent_rules/common.md (skip if missing). Round tag: nf2. Follows NF1 (briefs/NF1.md; fw1 be9cd1c93, art-pass d6723054).
v21 EXPOSED (D:/rc_tmp/fwb14/wt/tools/proto_web/export_fourwedge/data/cards.json) is a status card (family MARK, kind BUFF); the kit's
EXPOSED face is the locked old power face (CARD_LOCK #29). A locked face is never replaced without the designer: the clover is a
proposal under a separate id, and the locked EXPOSED entry stays byte-equal.

Worktrees in place (no new worktree): D:/rc_art/fw1 (art/fw1 @ be9cd1c93), D:/rc_art/art-pass (@ b3dd4f77). Owns: nf1/nf2 generator
files in fw1 tools/art_pipeline/fourwedge/, tools/art_pipeline/port_export/** and docs/handoff/art_fw1/port/** in art-pass. Not: the
65 locked faces, CARD_LOCK.md, DECISIONS.md, wv1, D:/Godot/rebel_cell. No godot, no test suite, no installs.

Items:
1. EXPOSED as a status clover in the NF1 WEAKENED / TOXIN layout, from its v21 face text, using CARD_LOCK pictograms (a new one
   only if none fits). Kit id `EXPOSED_V21` (refs/cards, _id mask, refs/vector/cards, cards_layers.json + cards_layout.json entries
   merged by hand, bands v2 + v3), with `"proposal_for": "EXPOSED"` in its layout entry. The locked EXPOSED entries stay byte-equal.
2. POWERS and TOXIN pictograms into refs/icons (icons.json, svg/, png1x, png2x) in the same looks as the other pictos there
   (export_vectors.py --only icons if it can take them without rewriting the other icons; otherwise add the two entries by hand).
   The other 133 icons stay byte-equal.
3. If WILDFIRE uses +SWORD for EXPOSED and the new clover gives EXPOSED its own pictogram, note it in choices; do not redraw WILDFIRE.
4. README NF2 note; sheet D:/rc_tmp/critic/nf2/sheet.png: locked EXPOSED | EXPOSED_V21 at 1x and 2x, plus the two new icons.

## Done when
Items 1-4, commits (`QUICK=1 git commit`, explicit paths) in fw1 and art-pass. Python only via script files, never with cwd D:/rc_tmp.

## Stop when
60 min, or 20 min without progress -> HANDOFF. Report: RESULT block <= 8 lines: shas, sheet path, pictograms used.
