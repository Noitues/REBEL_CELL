# PK1 — port kit data for the four-wedge cards + wheel (contract items 2-5)

Rules: docs/process/agent_rules/common.md, then combat.md. Read first: docs/handoff/art_fw1/PORT_HANDOFF.md and
docs/process/PORT_CONTRACT.md (in D:/rc_art/art-pass).
Base: art-pass branch at the commit that adds this brief. Round tag: pk1. Sources (READ-ONLY, other branches):
D:/rc_art/fw1 (art/fw1 @ eaae46e47, tools/art_pipeline/fourwedge/, chained libs up to fw22_lib.js),
D:/rc_art/wv1 (art/wv1, tools/art_pipeline/wheel/ wv1_lib.js .. wv6.js, WV1_NOTES.md),
D:/rc_art/notebook_nb1/scripts/ui/kit/notebook_art/drip_pass.gd.
Owns: D:/rc_art/art-pass/docs/handoff/art_fw1/port/** and tools/art_pipeline/port_export/** (in art-pass). Not: the
fw1 / wv1 / notebook worktrees, CARD_LOCK.md, DECISIONS.md, D:/Godot/rebel_cell. No test suite, no godot.

Items (values exported by a script from the JS sources, never hand-copied; the exporter lives in
tools/art_pipeline/port_export/ and is rerunnable):
1. port/port_params.json: palette (hex + name), type colours, family title colours, card size / slots / die-cut 5 px /
   sticker border, fonts (name, weight, sizes), wheel geometry (radii, wedge angles, needle positions, hub), SEND IT
   timings (0.5 s action, 0.15 s ripple, push-in ~3%, chromatic shake 7 px, arches 30%), spin (length, streak fade 0.4 s,
   drip grow 0.4 s, fling px), drip knobs (lengths, widths, pool size). Each value: source file + line.
2. port/cards_layout.json: all 65 cards — id, family, title, title colour, cost, numbers, marks, each icon / pictogram
   with slot, position, size, rotation, colour. Golden data for a Godot card test (tolerances stated).
3. port/sendit_motion.json: one sample turn, per action: start / end time, per-tween values at fixed 1/60 s ticks
   (alpha, scale, offset, push-in). Tolerances stated.
4. port/refs/: one PNG per card (final FW22 look, card size 1x), the 65 pictograms as separate PNGs (transparent), wheel
   stills (idle, mid-SEND IT, spin end) at 1x with a region mask (_id.png: wedges, hub, needles, tags, drips) and
   proposed per-region bands (mean / p99) in port/refs/bands.json.
5. port/UNREACHABLE.md: what the HTML/Canvas look uses that a Godot 2D port may not reach at frame budget (CSS
   filters, blend modes, halftone, torn-paper edges, spray blobs, chromatic shake...), each with a proposed technique
   (shader, baked texture, DripPass) for the designer to rule. Also list anything you could not export.

## Done when
port/ holds the five items; port/README.md (<= 40 lines) says how to rerun the exporter and what each file is.
Spot-check: 3 cards' JSON against their PNG. Commit in art-pass: `QUICK=1 git commit` with explicit paths. Python only
via script files, never with cwd D:/rc_tmp.

## Stop when
2 h, or 40 min without progress -> HANDOFF. Report: RESULT block <= 12 lines: paths, counts, what could not be
exported.
