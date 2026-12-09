# NF4 — EXPOSED takes the status clover; bigger icons in the power rings; family-tint preview

Rules: docs/process/agent_rules/common.md (skip if missing). Round tag: nf4. Follows NF1/NF2 (fw1 bd457316d, art-pass c1e243d1).
Designer 2026-12-09 (DECISIONS "morning review ... five rulings", items 1 and 2):
- 1: every power card uses the power-card look. v21 EXPOSED is a buff (status) card, so it takes the NF2 status clover
  (kit EXPOSED_V21); the old power face (CARD_LOCK #29) is retired.
- 2B: larger icons inside the ring on every power card (the rings look alike in the hand at ~50 px).
- 2C "let me see": ring tinted by card family, as a preview sheet only.

Worktrees in place (no new worktree): D:/rc_art/fw1 (art/fw1 @ bd457316d), D:/rc_art/art-pass (@ c1e243d1).
Owns: fw1 tools/art_pipeline/fourwedge/ (power-ring generator code, nf1/nf2 files), art-pass tools/art_pipeline/port_export/**
and docs/handoff/art_fw1/port/** (README included). Not: non-power faces (byte-equal except EXPOSED), CARD_LOCK.md,
DECISIONS.md, port/END_STAMP* and port/refs/end_stamp/ (NF5), wv1, D:/Godot/rebel_cell. No godot, no suite, no installs.
Card data (read-only): D:/rc_tmp/fwmerge/wt/tools/proto_web/export_fourwedge/data/cards.json (v21; KIND_POWER = the 34 power cards).

Items:
1. EXPOSED: the kit id EXPOSED gets the EXPOSED_V21 face (refs/cards, _id mask, vector, layers, layout, bands v2 + v3);
   remove the EXPOSED_V21 proposal entries (kit back to 85). Same for the generator in fw1 (EXPOSED builds the clover).
2. Power rings 2B: enlarge the icon(s) inside the ring on all 34 power cards as far as the ring allows (target: the icon
   reads at 50 px card width); ring, title, cost, NE mark unchanged. Regenerate those 34 in the kit; every other card byte-equal.
3. Preview C (sheet only, not in the kit): the same 34 with the ring tinted by v21 `family` (use the family colours already
   in port_params.json / CARD_LOCK section 8; name any family that has none).
4. Sheet D:/rc_tmp/critic/nf4/sheet.png: (a) EXPOSED old | new; (b) a hand row of 8 power cards at 50 px and at 2x:
   before | 2B | 2B+C; (c) all 34 at 2B. README NF4 note.
5. WILDFIRE shows EXPOSED as +SWORD; if EXPOSED now has its own pictogram, add WILDFIRE with MARK to the sheet as an option only.

## Done when
Items 1-5, commits (`QUICK=1 git commit`, explicit paths) in fw1 and art-pass. Python only via script files, never with cwd D:/rc_tmp.

## Stop when
90 min, or 20 min without progress -> HANDOFF. Report: RESULT block <= 10 lines: shas, sheet path, icon scale used, families without a colour.
