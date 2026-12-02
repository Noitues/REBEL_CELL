# VP1P — missing pictograms: bench assist classes + Autoclave boss panel

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: worktree D:/rc_art/vp1p, branch art/vp1-pictos, from port-campaign-b 667e426b9 (VP1 merge).
Ask: build session (port coordinator), on the designer's ruling "Designer: 3A visual pass on text-heavy panels,
4A one Scrap Swarm icon" (DECISIONS on port-campaign-b): icon + one short line per row.
Grammar to follow: scripts/ui/kit/hq_stickers/talent_pictograms.gd (static draw(ci, key, r, ink, hi, alpha, px_scale),
polygon fills + bold bars, MIN_PX, W_BOLD / W_MID). Wiring: scripts/ui/b/b_icon_row.gd (find where the stand-ins are chosen).
Owns: a new kit file next to talent_pictograms.gd (e.g. scripts/ui/kit/hq_stickers/panel_pictograms.gd, same grammar),
its test, capture code under tools/b_capture/vp1p/, docs/handoff/art_vp1/VP1P_NOTES.md.
Not: b_icon_row.gd or any port view beyond a one-line key map seam (prefer: list the seam in the notes for the port).

Items (10 pictograms, distinct silhouettes, readable at row size 1x and in greyscale):
- Bench assist by class: SAPPER (charge / explosive pack), HACKER (terminal / plug-in jack), GUNNER (crosshair + barrel),
  FIXER (wrench + bolt). Must not read as today's stand-ins BOMBARD, SLOW, DAMAGE, BLOCK.
- Autoclave boss panel: wedges held (wedge slices with a hold mark), barrier (wall / shield bar), quarantine (dashed
  outline box / hazard ring, outline only), sealed (closed lock / sealed hatch), wiped (a sweep crossing the wedge:
  cleanse arc through it), only move END TURN (a turn-end arrow into a stop bar).
- No red, no people (no hands, faces, eyes, skulls), mouse + keyboard words only. Ink / hi colours as the kit uses.

Deliver: sheet D:/rc_tmp/critic/vp1p/vp1p_sheet.png: each new pictogram at 1x row size and 4x, next to its old
stand-in, plus greyscale; the rows as the port draws them (icon + line) if you can render BIconRow in a capture.
Notes: key names, the seam the port must wire (file:line), READY line.

## Done when / Stop when
Sheet exists, new kit file + a test that draws every key without error. Windowed only via tools/run_windowed.py holding
D:/rc_tmp/critic/godot_slot3.lock (noclobber, own tag, remove only if yours). QUICK
`python tools/dev/check.py pre --base 667e426b9` green; `QUICK=1 git commit`. Never run python with cwd D:/rc_tmp.
Stop at 90 min or 40 min without progress -> HANDOFF. Report: RESULT block <= 10 lines.
