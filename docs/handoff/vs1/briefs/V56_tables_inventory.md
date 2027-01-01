# V56: balance tables, gap inventory, first tuning (VS1 step 2-3)

Browser prototype task (NOT Godot). Read `docs/handoff/vs1/briefs/COMMON.md` sections "Data", "Rules", "Stop when"
(the "mirror the port, no invention" rule ends with V55: from here the prototype owns the numbers). Page is v55-2; any
page change bumps to `v56-1`. Budget: 100 minutes wall. The doc below must exist and be committed by minute 80 even if
tables are still partial (say which).

Designer targets (rulings 2026-11-12, 2026-11-10): the corp never scales off the player build or roster; tune to the
hand-made reference decks / crews per tier: an OP deck should win, a reference deck loses 10-20 %; every card / tag /
talent / operative needs a winnable build and every build a counter; no forced health loss; raid slots never added;
support must not guarantee a hold. Solace only.

## 1. Tables (all at v55-2 defaults; bench at most --jobs 4; reuse BASELINE.md tables whose inputs are unchanged)
- Combat: `bench.js fights` 20 seeds: won %, health lost, turns per tier (t1, t2, t3a, t3b, boss) x reference deck
  (weak / ok / strong / OP if the bench has it). Flag each cell outside target (reference 80-90 % won, OP ~100 %).
- Raids: `site`, `spread`, `role`, `route` held % per Heat 25/50/75/100 on city grids; flag roles / spreads that
  never hold or always hold; the free-cells table; raid bots curve on city grids (bot_count 0/1/2, 1- and 2-operative
  crews, n = 30).
- Campaign: 40 seeds: won %, netruns to win (min / median / max), operatives lost, HQ damage, wedges cracked, credits
  at end, how often each reward pool / doctrine / wheel talent was taken, first Heat at which a site falls.
- Coverage: for every card, enemy plan, talent (flat + wheel), weapon, implant, relic, raid unit, doctrine: appears in
  bot play? (count over the 40 campaigns + reference decks), and "dead" = never picked or never fires.

## 2. Gap inventory (one table, in the doc)
Columns: area | what is missing or placeholder | where the slot is (data file + field) | size (S/M/L) | proposed
fill (one line). Cover at least: cards per tier and class (tiers that run out of content, T3 uniques), corp fight
plans / enemies per tier, Solace HQ boss (stub), talents incl. ECON / MEND / KIT minors and classes with thin pools,
weapons, implants, relics, raid units / corp doctrines, events, `crew_death` unwired, bench passives, dead cards,
builds with no win, builds with no counter, and the items of `docs/handoff/vs1/GAP_QUEUE.md`. Compare against the
port's content folders (D:/Godot/rebel_cell/.claude/worktrees/port-campaign-b/content, read-only) for anything it
marks placeholder / stub / TODO.

## 3. Tuning (data numbers only, each one a lever with the old value kept; no new content here)
- Raid bots: `bot_level` does nothing today. Decide: make level scale the bot (hp / damage like an operative's
  level) or drop the knob; then set count and strength so bots help a short crew without guaranteeing a hold
  (target: 1-operative crew + bots holds clearly less than a 3-operative crew at every Heat).
- City grids moved the campaign (HQ damage 13 -> 33, held-75 11 -> 6 of 20): find which stops / free-cell counts
  cause it; propose and apply at most 3 number changes (corp side or config, never player-scaled, never more slots)
  that bring reference crews back toward the target band; show before / after.
- Any fight cell far off target: at most 3 number changes, same rules.
Each change: lever name, old -> new, the table rows that moved, and the line "OVERNIGHT default, designer to confirm".
Goldens re-recorded if defaults change; `replay_golden.js` 0 mismatches; `golden_port` still 0 at old lever values.

## Output
`docs/design/v2/VS1_BALANCE.md`: 1) what was tuned (table), 2) combat, raid, campaign tables with the flags,
3) coverage, 4) gap inventory, 5) OVERNIGHT defaults list. Plain words, tables over prose, no internal ids without
saying what they are. `tools/proto_web/balance/BASELINE.md` replaced if defaults changed. Commits: page (if any);
export; balance; docs (you own `docs/design/v2/VS1_BALANCE.md` only).

## Report (under 40 lines)
What was tuned (lever old -> new, effect); the 10 largest gaps by player impact; cells still off target; export
files changed (schema deltas); commits; what is partial.
