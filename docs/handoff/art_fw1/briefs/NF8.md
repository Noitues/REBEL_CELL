# NF8 — v22 cards CORRODE + THORNS, and the CORRODE / THORNS / CHARGED wheel status stickers

Rules: docs/process/agent_rules/common.md (skip if missing). Round tag: nf8. Follows NF7 (fw1 6d8231ef6, art-pass 7838a46c), NF5 (wv1 efbe36255).
Designer 2026-12-09 (DECISIONS "make the v22 CORRODE / THORNS faces ..."): yes, make them.
v22 source (read-only): D:/Godot/rebel_cell/.claude/worktrees/four-wedge-proto-abf076 @ 9366cefb2, docs/handoff/fourwedge/CARD_FACE_TEXT.md
(lines 17-19 rules; table columns ATTACK | DEFEND | HEAL | STATUS) and tools/proto_web/export_fourwedge/data/{cards,statuses}.json.
- CORRODE: status card, family VIRUS; lobes +1 / IMMUNE / CLEANSE / x2 like VIRUS; the wedge it is on gains no block; fades by 1 a turn.
- THORNS: buff, DEFEND lobe only "THORNS 1"; played on one of your DEFEND wedges; allies it guards get THORNS 1 (a wedge that hits them takes 1).
- CHARGED: TIME BOMB's waiting wedge (both sides). Stickers: filled = harms (CORRODE), hollow = helps (THORNS, CHARGED).

Worktrees in place (no new worktree): D:/rc_art/fw1, D:/rc_art/wv1, D:/rc_art/art-pass.
Owns: fw1 tools/art_pipeline/fourwedge/ (new nf8 files), wv1 tools/art_pipeline/wheel/ (new nf8 files; existing wheel files only by
chaining, outputs of other stickers byte-equal), art-pass tools/art_pipeline/port_export/** and docs/handoff/art_fw1/port/**.
Not: other cards (byte-equal), CARD_LOCK.md, DECISIONS.md, end stamp, D:/Godot/rebel_cell (read only). No godot, no suite, no installs.

Items:
1. Pictograms CORRODE, THORNS, CHARGED in the CARD_LOCK picto style (white stencil on category colour); none may look like an
   existing picto (key in CARD_LOCK section 9). CORRODE in the VIRUS colour. Into refs/icons (svg, png1x, png2x, icons.json).
2. Card CORRODE: clover, WEAKENED / TOXIN / EXPOSED layout, N slot = CORRODE glyph. Card THORNS: COUNTERMEASURE layout, DEFEND lobe
   with THORNS 1. Both into the kit (refs/cards, _id, vector, layers, layout, bands v2 + v3); kit 87 cards.
3. Wheel status stickers in the existing wedge_st look: CORRODE filled, THORNS and CHARGED hollow, with the stack number; layers
   + vector into port refs (next to the existing status stickers) with a README note on how Godot places them.
   If WEAKENED / TOXIN / EXPOSED have no wheel sticker yet, list them in the report (do not draw).
4. Sheet D:/rc_tmp/critic/nf8/sheet.png: the two cards at 288 and 50 px next to VIRUS, WEAKENED and COUNTERMEASURE; the three
   pictos; the three stickers on a wedge of refs/wheel/idle beside an existing status sticker.

## Done when
Items 1-4, commits (`QUICK=1 git commit`, explicit paths) in fw1, wv1 and art-pass. Python only via script files, never with cwd D:/rc_tmp.

## Stop when
120 min, or 20 min without progress -> HANDOFF. Report: RESULT block <= 10 lines: shas, sheet path, picto descriptions, missing stickers.
