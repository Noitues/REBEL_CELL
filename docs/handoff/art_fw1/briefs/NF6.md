# NF6 — power rings: family tint + icons overlapping the ring; EXPOSED pictogram candidates

Rules: docs/process/agent_rules/common.md (skip if missing). Round tag: nf6. Follows NF4 (fw1 119357d55, art-pass 465db7be).
Designer 2026-12-09 (DECISIONS "NF4 card sheet + end stamp review"): 1A ring tinted by v21 family goes into the kit;
2B icons may overlap the ring; 3 the crosshair is MARK's pictogram, and EXPOSED (a different status: takes +1 from everything,
fades by 1 each turn) must not borrow it.

Worktrees in place (no new worktree): D:/rc_art/fw1 (@ 119357d55), D:/rc_art/art-pass (HEAD after 1572d2ab).
Owns: fw1 tools/art_pipeline/fourwedge/ (nf4/nf6 files), art-pass tools/art_pipeline/port_export/** and docs/handoff/art_fw1/port/**.
Not: non-power faces (byte-equal), CARD_LOCK.md, DECISIONS.md, port/END_STAMP* and refs/end_stamp/, wv1, D:/Godot/rebel_cell.
No godot, no suite, no installs. Card data (read-only): D:/rc_tmp/fwmerge/wt/tools/proto_web/export_fourwedge/data/.

Items:
1. Tint (1A) in the kit: the 34 power rings take the NF4 preview C colours (same stand-ins for CLASS, DRAIN, FOLLOW-UP, POOL,
   REFLECT, REWIRE); family -> colour table in port_params.json and README.
2. Overlap (2B): grow the ring icons past the inner circle so each reads at ~50 px card width; icons keep the 5 px cream die-cut +
   ink keyline so they sit on top of the ring cleanly; nothing covers the cost, title or ring gap at the top. Regenerate the 34.
3. EXPOSED pictogram candidates (sheet only, not in the kit): 3-4 new pictos in the CARD_LOCK picto style that read
   "takes +1 from everything", e.g. cracked shield, open target with +1, bare/stripped wedge; none may reuse crosshair (MARK),
   needle target (AIM AT), bullseye (TARGETS) or the reticle (HAYWIRE). Show each in the EXPOSED clover N slot and in WILDFIRE.
4. Sheet D:/rc_tmp/critic/nf6/sheet.png: (a) hand row of 8 at 50 px and 2x: NF4 | NF6; (b) all 34 at NF6; (c) EXPOSED candidates
   next to MARK crosshair, AIM AT, TARGETS, HAYWIRE pictos, plus the current EXPOSED clover and the MARK card side by side.

## Done when
Items 1-4, commits (`QUICK=1 git commit`, explicit paths) in fw1 and art-pass. Python only via script files, never with cwd D:/rc_tmp.

## Stop when
90 min, or 20 min without progress -> HANDOFF. Report: RESULT block <= 10 lines: shas, sheet path, icon scales, candidate names.
