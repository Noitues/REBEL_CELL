# NW5 — netrun wedges, Direction B "Spray stencil": apply the rulings + take / retake panel

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md (screens.md if combat.md is missing)
Base: art/nw4 71e1f3e2e (worktree D:/rc_art/nw5, branch art/nw5). Design: docs/handoff/art_nw4/NW4_DESIGN.md (sec. 2 B,
sec. 3 per type), board tool tools/b_capture/nw4/nw4_board.gd, boards D:/rc_tmp/critic/nw4/nw4_dirA.png / nw4_dirB.png.
Rulings (art-pass DECISIONS 2026-12-02): Direction B; spray stencils allowed on the fight wheel; devices turn with the
wheel; type word on hover only; NODE 1 arc a side ours / 2 corp; FIREWALL thin rail tick on each shielded seam; action
lengths kept. TURRET reads as a face today: replace its two round "eyes" with one horizontal line (slit). No eyes, no faces
on any device.
Owns: tools/b_capture/nw5/* (copy or extend the nw4 board), docs/handoff/art_nw5/*. Not: game code, the per-type action
animations (text review with the designer first), the 3D-in-action look (later round).

Items:
1. Static board B v2: all 8 types, ours (Cell spray stencil on torn paper under acid overspray) and corp (clean printed
   plate), on the real fight wheel at 1x and 2x, devices radial (turning with the disc: show one at 6 o'clock upside down),
   no type word (one hover state shown), NODE arcs 1 / 2, FIREWALL rail ticks, TURRET slit. Fix what reads as noise at 1x.
2. Take / retake panel (the designer's ask: "a spray paint on it, and a wipe away"): key frames, whole fight screen each,
   ~6 frames per beat with anticipation / contact / hold / follow-through / settle:
   a. WE TAKE a corp wedge: a stencil drops onto the corp plate, acid spray bursts through it (overspray mist, the
      stencil lifts away leaving the device sprayed on, a few drips that run toward the rim), the plate under the paint
      dims; integrity number stays readable.
   b. THEY TAKE IT BACK: a corp cleaning wipe (a squeegee / solvent wipe band, clean and mechanical, cold white, no red)
      sweeps across, the paint smears and lifts off as acid flakes and bits, the clean printed plate shows through, a
      final gleam. No hands or people: the tool moves on its own.
   Show each beat as one strip; also as a short GIF or frame sequence (D:/rc_tmp/critic/nw5/frames/) if cheap.
3. Notes: what changed from NW4 B, what is still placeholder, the per-beat timings.

## Done when
Sheets D:/rc_tmp/critic/nw5/nw5_board.png (item 1) and D:/rc_tmp/critic/nw5/nw5_take_retake.png (item 2) drawn in Godot;
notes docs/handoff/art_nw5/NW5_NOTES.md; QUICK `python tools/dev/check.py pre --base 71e1f3e2e` green; `QUICK=1 git commit`.
Windowed only via tools/run_windowed.py holding D:/rc_tmp/critic/godot_slot3.lock (noclobber, own tag; if taken, wait
with tools/dev/wait_for.py; remove only if yours). Never run python with cwd D:/rc_tmp.

## Stop when
2 h, or 45 min without progress → HANDOFF. Report: RESULT block of common.md, ≤ 12 lines, with both sheet paths.
