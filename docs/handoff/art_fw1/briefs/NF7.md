# NF7 — EXPOSED status glyph C into the kit (EXPOSED clover + WILDFIRE)

Rules: docs/process/agent_rules/common.md (skip if missing). Round tag: nf7. Follows NF6 (fw1 b8827a39a, art-pass 25644365).
Designer 2026-12-09 (DECISIONS "EXPOSED pictogram C"): EXPOSED's own glyph is NF6 candidate C (three arrows in onto a dot), MARK colour.

Worktrees in place (no new worktree): D:/rc_art/fw1 (@ b8827a39a), D:/rc_art/art-pass (HEAD).
Owns: fw1 tools/art_pipeline/fourwedge/ (nf6/nf7 files), art-pass tools/art_pipeline/port_export/** and docs/handoff/art_fw1/port/**.
Not: any other card (byte-equal), CARD_LOCK.md, DECISIONS.md, end stamp files, wv1, D:/Godot/rebel_cell. No godot, no suite, no installs.

Items:
1. EXPOSED clover: N slot glyph = candidate C (replaces the MARK crosshair). Regenerate EXPOSED in the kit.
2. WILDFIRE: EXPOSED shown as C instead of +SWORD. Regenerate WILDFIRE (NF6 tint/overlap kept).
3. refs/icons: add picto_EXPOSED (same looks as the other pictos; the other icons byte-equal).
4. README NF7 note; sheet D:/rc_tmp/critic/nf7/sheet.png: EXPOSED | MARK card side by side, WILDFIRE, picto at 1x/2x, hand size 50 px.

## Done when
Items 1-4, commits (`QUICK=1 git commit`, explicit paths) in fw1 and art-pass. Python only via script files, never with cwd D:/rc_tmp.

## Stop when
45 min, or 20 min without progress -> HANDOFF. Report: RESULT block <= 8 lines: shas, sheet path, files changed.
