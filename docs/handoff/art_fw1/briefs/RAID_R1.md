# RAID_R1 — raid (Breach) look: idea round 1 (overnight, critic-moderated)

Rules: docs/process/agent_rules/common.md (skip if missing). Round tag: raid_r1. Start ONLY after the raid design session
(local_ba493e29) reports a favorable fun critic (positive, >= 7/10). Designer 2026-12-11 overnight (port-campaign-b
docs/handoff/OVERNIGHT_2026-12-11.md): "start some art idea rounds (moderated by critic rounds) for how to best
visually represent the raid aspect in our game style."
Spec: Breach spec on branch claude/recursing-bhabha-971500 (or newer), docs/design/raid_breach/BREACH_SPEC.md, read via
`git -C D:/Godot/rebel_cell show <ref>:docs/design/raid_breach/BREACH_SPEC.md`; the raid session's prototype screenshots
it names. Standing rules: docs/STANDING_RULES.md (one real 3D city, hide obstacles, no people models, stickers for static
things never holo, no sticker outlines, grease pen for paths and marks, no walls of text). Theme rule (DECISIONS
"Orchestrator decisions on the kit-vs-game audit"): cell side = hand-made zine (spray, stencil, stickers, tape, grease
pen); corp side = clean printed (crisp vector, cyan lines, hazard print, stamps, the NF41 boss document).

What must read at a glance (from the spec): the one central block and its roads on the real city; perches (roof cells
beside roads); intel spots; the corp's set-and-shown routes per wave (entry road -> intel spot); alleys vs roads; our
stacks by type (ATTACK / DEFEND / HEAL / STATUS, the wheel's family colours and icons); corp units by type and blends;
statuses (the wheel's own icons); reroute pieces (e.g. Burning Car) and the rerouted path preview; 3 waves; the boss
breach at Heat 100. Planning view and the watch-it-resolve view.

Items:
1. 4 concepts, each a plate at 1920x1080 of the planning view on a city block (use existing city / raid captures or
   renders in D:/rc_tmp and the repo's concept plates as the base; Blender headless only via tools/dev/blender_run.py if
   a base must be rendered), plus one resolve-moment frame. Concepts should differ in the core idea, e.g.:
   A grease-pen war-room: the real block seen top-down, our marks in pen and spray, corp routes as clean printed arrows;
   B the corp's stolen blueprint laid over the block (printed plan, redacted), the cell's stickers and pen on top;
   C spray-stencil street art painted onto the actual roofs and roads (in-world), corp holo-free crisp road decals;
   D a zine collage panel beside the 3D block (cut-out photos of the roofs, tape, stickers) linked by pen lines.
2. Per concept: one paragraph of how each must-read element is shown, and what Godot would need.
3. Sheet D:/rc_tmp/critic/raid_r1/sheet.png (4 plates + resolve frames, labelled).

Owns: fw1 tools/art_pipeline/raid/raid_r1_* (new), art-pass docs/handoff/art_fw1/RAID_IDEAS.md (new, R1 section). Not:
kit refs, DECISIONS, STANDING_RULES, CARD_LOCK, wv1, D:/Godot/rebel_cell (read only). No Godot window, no suite, no
installs, no paid image tools. Existing worktrees only; commit explicit paths.

## Done when
Items 1-3, commits (`QUICK=1 git commit`, explicit paths). Python only via script files, never with cwd D:/rc_tmp.

## Stop when
120 min, or 20 min without progress -> HANDOFF. Report: RESULT block <= 10 lines: shas, sheet path, one line per concept.
