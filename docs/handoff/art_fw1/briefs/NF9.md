# NF9 — wheel status stickers WEAKENED, TOXIN, EXPOSED

Rules: docs/process/agent_rules/common.md (skip if missing). Round tag: nf9. Follows NF8 (wv1 dae44a09c, art-pass ed42f77b).
Designer 2026-12-09 (DECISIONS "NF8 review", 3A): make them now. v22 rule: filled sticker = harms; one colour per family,
each status its own glyph (designer 2026-12-06).

Worktrees in place (no new worktree): D:/rc_art/wv1 (@ dae44a09c), D:/rc_art/art-pass (HEAD).
Owns: wv1 tools/art_pipeline/wheel/ (nf8/nf9 sticker files), art-pass tools/art_pipeline/port_export/** and
docs/handoff/art_fw1/port/refs/vector/wheel/stickers/** + README. Not: cards, icons (use them as they are), other stickers
(byte-equal), CARD_LOCK, DECISIONS, fw1, D:/Godot/rebel_cell. No godot, no suite, no installs.

Items:
1. Stickers in the NF8 / existing wedge_st look (filled, with the stack number; slap = ours, print = corp):
   WEAKENED (glyph from its card N slot, JAM colour), TOXIN (picto_TOXIN, DRAIN colour), EXPOSED (picto_EXPOSED, MARK colour).
   Colours from port_params.json; if a family colour is missing, name the stand-in.
2. Export next to the NF8 stickers (svg, role parts, png 2x, layers.json) with a README note.
3. Sheet D:/rc_tmp/critic/nf9/sheet.png: all harm stickers in a row (VIRUS, JAM, MARK, CORRODE, WEAKENED, TOXIN, EXPOSED),
   slap and print rows, plus the three new ones on a wedge of refs/wheel/idle.

## Done when
Items 1-3, commits (`QUICK=1 git commit`, explicit paths) in wv1 and art-pass. Python only via script files, never with cwd D:/rc_tmp.

## Stop when
60 min, or 20 min without progress -> HANDOFF. Report: RESULT block <= 8 lines: shas, sheet path, colours used.
