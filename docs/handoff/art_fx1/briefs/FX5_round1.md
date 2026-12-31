# Art slices FX5-1/2/3: apply the designer's reel notes, round 1

Rules: docs/process/agent_rules/common.md, then combat.md (slices 1, 2) or screens.md (slice 3).
Base: art/fx4 at the commit adding this brief. Each slice has its own worktree / branch:
  FX5-1 D:/rc_art/fx5_1 (art/fx5-1): combat wheel, stickers, stamps, refusals, pen, presses
  FX5-2 D:/rc_art/fx5_2 (art/fx5-2): code bits, holo glitch, numbers, HUD, peels
  FX5-3 D:/rc_art/fx5_3 (art/fx5-3): notebook page turns
Read first: docs/handoff/art_fx1/FEEDBACK_R1.md (verbatim notes, the rulings drawn from them, the default answers).
Those rulings override VERDICTS.md where they differ. Raid effects are PAUSED: do not touch world_* / place_snap.

## Ownership (one family file has one owner)
- FX5-1 owns: fx_kit events attack + shield (kit core files only where these two need it), impact_punch,
  wheel_ratchet, stamp_thunk, refuse, pen_draw_on, sticker_slap, press_in.
  Notes: #1 #3 #7-#18 #22 #27 #29 #39 #40 #43 #46 #48 #55 #71-#76 #81 #82 #98; and the "no motion lines / no paper
  reaction" ruling across your families. SEND IT (#71) peels from its top-right corner, slaps on the wheel core and
  dissolves into code bits: call FX5-2's code_bits through its public play call, do not copy it.
- FX5-2 owns: code_bits, holo_glitch, number_pop, peel_away.
  Notes: #19 (the flip resolve: ours = owner-colour bits rising from the hub like a water line until the wedge is
  filled; corp = corp-colour bits from the rim inward, with the approved holo glitch, leaving the corp wedge under),
  #30-#37 #57-#70 #85; HUD items (#17 Heat "+1" on the HUD HEAT bar is a sticker_slap event owned by FX5-1, but the
  HUD placement helper is yours: expose it), #65 credits "+12" sticker on the HUD credit display dissolving to bits,
  #67 HUD tags the same way.
- FX5-3 owns: notebook_open. Notes #126-#128: page turn LEFT and RIGHT on the splayed spread (left turn: the RIGHT
  page lifts, bends, travels left and lands, showing the next two pages; right turn mirrored); archive tab change and
  sheet back use the same turns.
- Nobody edits FxKit / FxPlayer / FxFamPrims except FX5-1 for attack and shield; others add helpers in their own
  family file and report any core need.

## For every changed event
- Capture on the screen the effect belongs to (fight wheel, the HUD over the map, notebook spread). If that screen
  cannot be staged, film the closest real piece and say in the clip note which screen it stands in for.
- Write D:/rc_tmp/critic/fx/review/<family>/<event>.webp + .png (animated WebP, 640 px, ~0.3-0.6 MB, Pillow via a
  script file; no ffmpeg) and a line per event in D:/rc_tmp/critic/fx/review/r1_<slice>.json with the same fields as
  index.json plus "note_ids" (the designer's #numbers it answers) and "change" (one line on what changed).
  Removed events: list them with "removed": true.
- Seam changes go into a patch docs/handoff/art_fx1/FX5_<slice>_seams.patch (applies on art/fx4's FX_seams.patch).

Done when: QUICK `python tools/dev/check.py pre --base 7bd64f0f0` green; your family tests updated and green at -j 1;
every note you own is answered in r1_<slice>.json (changed, removed, or "answered: <why no change>"); clips exist and
you looked at them; tree clean; one commit per family.
Godot: windowed captures under D:/rc_tmp/critic/godot_slot3.lock (three slices share it); one headless of yours; -j 1.
Stop when: 3 h, or 30 min without progress -> HANDOFF with the notes left.
Report: RESULT block, 12 lines or fewer.
