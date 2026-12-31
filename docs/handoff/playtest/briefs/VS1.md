# VS1: balance pass + gap inventory with design options (designer 2026-11-29)

Designer (words kept): "Can you engage the vertical slice (or whatever makes sense) to balance pass combat, raids, campaigns and
design options for all missing or placeholder items, gaps in cards, enemies, abilities, weapons, etc?"

Owner: the prototype (rules) session, local_67f81938-029b-4fb8-89ac-f37befffb9d1 (owns tools/proto_web, balance).
Port base: D:/Godot/rebel_cell/.claude/worktrees/port-campaign-b, branch port-campaign-b @ 16ec1ecab (read-only for you).
Scope: Solace only. Corp never scales off the player build (2026-11-12). Every build viable, every build countered (2026-11-10).
Designer feel over metrics: numbers inform, the designer's playtest decides.

## Hard rule for this pass
"Don't add things that weren't approved ... Stop inventing new things" (designer, repeated 2026-11-29).
So: NEW content, mechanics or enemies are OPTIONS on a sheet, never built before the designer picks. Number tuning of existing
content is fine (log every change). Nothing touches Godot views.

## Step 0: rules parity (do first, report it)
The port now carries rules the browser prototype may not have. The PORT is the truth. List which of these the prototype bench
lacks, then either port them into the prototype or bench those parts with headless Godot bots on port-campaign-b
(one process at a time; solvers only via tools/run_solver.py):
- PRP2: every own wedge acts each turn, a pointed wedge acts twice (DECISIONS "PRP2").
- PRS2: roster 6 / active 4 bench, sell price, operative always offered, bots without traits ("PRS2").
- PCW1: doctrine on /root, per-wedge /root damage, BENCH-tag talents ("PCW1"). Doctrine: all 6 slots open, milestones offer picks.
- PTT2: talent sticker wheel (lv2 signature core, lv3-5 sheets of 1 MAJOR + 2 MINOR, tag synergies, chain +1 dmg)
  ("PTT2a", "PTT2b"; content/talent_wheel, content/config/b_talent_wheel_config.tres; port-authored, not in the export).
- Save format 7; real-street netrun (view only, no rule change).

## Step 1: balance tables (the bench, kept per "balance bench maintained")
Combat (per corp fight / tier, reference decks), raids (per role / spread), campaign (runs to win, loss rate per reference
build; target: OP decks win, 10-20% loss for reference decks per tier, 2026-11-12). Before / after per change.

## Step 2: gap inventory (one table)
Every missing, stubbed or placeholder item across cards, enemies / corp fight plans, abilities / talents, weapons, implants,
relics, raid units, bosses, events. Known from the port side:
- Corp HQ boss fights and designs: stubbed (ruling 2026-11-18; Solace first).
- Talent wheel: chain synergy is a generic +1 dmg; no ECON / MEND / KIT enhancer MINORs; 8 MINORs only.
- Bench passive powers: hook only (2026-11-26, later design).
- Raid bot operatives: strength + count knobs await you (ruling 2026-11-24).
- crew_death unwired (raid paused).
Add what the bench finds: dead cards, builds with no win, builds with no counter, tiers that run out of content (2026-11-11).

## Step 3: design option sheet(s) for the designer
Skill rc-designer-questions: plain words, where the player meets it, options A/B/C + your default, at most 7 per sheet, one area
per sheet (combat / raid / campaign / talents). Publish as artifact links.

## Deliverable
docs/design/v2/VS1_BALANCE.md (tables + gap inventory + what you tuned) and the sheets. Tuned numbers reach the port by export
-> tools/import_b (never hand-edit generated .tres). Port-authored content (talent wheel, doctrine) changes go back to the port
coordinator as a list of values; the port builds them.
Stop when: parity + tables + inventory + sheets are out, or 3 h without progress -> report what is left.
Report to the port coordinator: local_675ea8e1-d5ac-4cb6-9cf5-5c7e3f1632fd (via the orchestrator rules: one-line ping + path).
