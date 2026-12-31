# V58d: raid and campaign targets, round 2 (designer R1, R3-R6, K1; 2026-11-30)

Browser prototype task (NOT Godot). Page v58-2 -> `v58-3`. Read `docs/design/v2/VS1_BALANCE.md` section "V58b" (what
moved, what is off target and why), the designer's words in `docs/DECISIONS.md` (R1, R3, R4, R5, R6, K1) and
`docs/handoff/vs1/briefs/COMMON.md`. Budget: 90 minutes wall; commit after each item. V58b showed that corp health and
wave size cannot reach the targets; this round changes the three rules that block them, each behind a lever whose old
value returns v58-2 exactly. Everything here is a "coordinator default, designer to confirm" (asked 2026-11-30).

## Targets (hold % at Heat 25 / 50 / 75 / 100, 30 seeds per cell)
| Defense | target |
|---|---|
| Site assets only | 50 / 25 / 0 / 0 |
| One operative alone | <= 30 at every Heat, 0 at 75 and 100 |
| One operative + 2-3 bots | 90 / 60 / 30 / 0 |
| Reference crew of 3, mixed roles | 95 / 85 / 50 / 15 |
| Crew of 3, one role only; crew of 3, two roles | clearly below the mixed crew at Heat 50+ (report the gap) |
Heat 100: clean defenses (0 HQ integrity lost) under 5 % for the reference crew; report mean HQ integrity lost.
Campaign: default bot wins 10-20 % of 40 seeds.

## Item 1: what gets through hits the HQ (levers)
- `hqRaidCapPct` 20 -> 100 (no cap per raid). `routeHqDmg` (integrity per unit that reaches the HQ core): measure 1
  and 2; pick the value that puts mean Heat 100 loss for the reference crew at 4-8 of 20.
- No forced loss: a raid fully stopped at a site or at the HQ stop still costs nothing.

## Item 2: one operative cannot cover a raid (corp unit mix, existing unit ids only)
Designer R3 / R4: "No single type should be able to succeed, and a roster with only 2 role types should also expect to
lose"; "Early raids are generally weak and unvaried in type. Later waves start to increase in numbers per wave, number
of waves, and enemy type diversity".
- Per-Heat unit mix table as data (`export/data` raid waves): Heat 25 one unit type; Heat 50 two types whose counters
  are different roles; Heat 75 three; Heat 100 four plus the existing unique units. Use the counters the page already
  has (armor vs SHRED, speed vs SLOW, swarm vs BOMBARD, snipers vs BLOCK / DECOY, suppression vs DUG IN, and so on):
  list the unit -> countering role map in the doc as a table; it is the first draft of the designer's
  rock-paper-scissors chart.
- If the lone operative still holds above target after the mix: one lever `soloReach` or equivalent on the corp side
  (for example units that split across two approach lanes at Heat 50+); do NOT nerf operatives or change the dock slot
  rule; say what you chose and why.
- Bots: must add value over the lone operative (the bots row must sit above the alone row at every Heat); if they do
  not, report why (placement policy or strength) and fix the bench placement policy first, numbers second.
- Bench bot raid policy: place more than BARRICADE (open since V57 item 6); bench only.

## Item 3: campaign (K1) 10-20 % for the default bot
After items 1-2, 40 seeds. Then at most 3 tuning rounds with raid cadence (`heatRaid1..3`), `routeMaxStops` and the
item 1 values. Report won %, where campaigns end, median netruns, HQ integrity lost, sites lost and retaken.

## Checks and output
Goldens: raids re-recorded; main campaign goldens re-recorded under the new defaults at `siteShield` 1 (the header
pins from V58b / V58c go away for the main set; `campaigns_layout` and `campaigns_gap0` may stay pinned, say so);
`replay_golden.js` 0 mismatches on all sets; `golden_port` 0 at old values (README env line extended); fuzz 10 x 300
clean; `lever_fingerprint.js` with every V58 lever at its old value equals f30973ea (run it to the end this time).
`VS1_BALANCE.md` section "V58d" with the tables and the unit -> role chart; `BASELINE.md` raid and campaign tables
replaced, and the site / spread / role tables re-run at v58-3 (they are labelled "carried" since v56).
Commits: page; export; balance; docs. If the commit hook fails on Godot tests in your worktree, do not debug it and
do not bypass it: leave the work uncommitted, write `git diff HEAD --binary > D:/rc_tmp/v58d/full.patch` and hand back.

## Report (under 40 lines)
Levers old -> new; the target table measured; the unit -> role chart; campaign table; cells still off and the rule
that blocks each; export schema deltas; goldens changed; commits or patch path; not done.
