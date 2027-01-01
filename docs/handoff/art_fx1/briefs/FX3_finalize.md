# Art slices FX3-<B>: finalize the winning option per family and apply it to every event

Rules: docs/process/agent_rules/common.md, then the area file for your batch (combat.md; city.md for D; screens.md for E).
Worktree: your batch's FX2 worktree D:/rc_art/fx2_<b> (branch art/fx2-<b>), continuing from its head. Round tag: FX3-<B>.
Read: VERDICTS.md (your families: the final option and the fixes to apply), FAMILIES.md (the events of each family),
triage/*.md (the per-event ideas, tiers, breaks), ANIMATION_PHILOSOPHY.md, designer notes in DECISIONS "FX1b" and
the card-play note.
Owns / Not: as FX2_options.md (your families' files, configs, lab, tests). No edits to FxKit core, screens or views:
wiring goes into one seam patch per batch for build.

## Items
- FX3.1 Winner: make the final option the default, apply every listed fix, remove the losing variants' code (keep
  the file small; note their ids in the family notes for history). One commit per family.
- FX3.2 Every event: for each event in your families (FAMILIES.md, triage rows with want=yes), an event entry in the
  family config: tier, colours by owner, timing inside its budget, any break the triage names, seeded. Events whose
  triage says "keep" or "good" are left as they are (list them).
- FX3.3 GIF per event: capture each event on the real piece where you can (fight wheel, raid city, notebook, HUD),
  else the lab, at real speed, <= 3 s: D:/rc_tmp/critic/fx/fx3/<family>/<event>.gif plus a manifest line in
  D:/rc_tmp/critic/fx/fx3/manifest_<batch>.tsv: family, event, tier, ms, gif path, "real" or "lab", one-line
  description. Look at a sample of each family.
- FX3.4 Seam patch docs/handoff/art_fx1/FX3_<batch>_seams.patch: the view-side calls for every event (applied in a
  throwaway state for the real-piece captures, then reverted); list any event that needs a resolver hook that does
  not exist (FX0 "missing hooks").
- FX3.5 DECISIONS line.

Done when: QUICK `python tools/dev/check.py pre --base 7bd64f0f0` green; family tests (default = winner, per-event
budget held, deterministic) green at -j 1; schema smoke + validate_content green; every event has a GIF and a
manifest line; tree clean.
Godot: windowed captures under D:/rc_tmp/critic/godot_slot3.lock, held only while capturing; one headless Godot of yours.
Stop when: 3 h, or 30 min without progress -> HANDOFF with the events still missing.
Report: RESULT block, 12 lines or fewer, with the manifest path and event count.
