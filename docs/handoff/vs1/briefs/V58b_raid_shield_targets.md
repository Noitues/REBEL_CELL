# V58b: sites are a shield + raid and campaign targets (designer R1, R4, R5, R6, K1; 2026-11-30)

Browser prototype task (NOT Godot). Page v57-1 -> `v58-1`. Read the designer's words in `docs/DECISIONS.md` (last
section: R1, R4, R5, R6, K1), `docs/design/v2/VS1_BALANCE.md` sections 2c, 2d and "V57", and
`docs/handoff/vs1/briefs/COMMON.md` ("Data", "Each build", "Rules"). Budget: 90 minutes wall; commit after each item.

## Item 1: a lost site lets the raid through (rule, lever `siteShield` 1; 0 = v57)
Designer: "Think of the sites as a shield, and anything not blocked by it hits the HQ. Player may need to consider
adding defenses after a site to concede the site but protect the HQ."
- Every raid on a claimed site, at any Heat: if the site falls, the corp units still alive continue along the route to
  the HQ and fight the HQ stop with what is deployed there; whatever gets through costs HQ integrity by the existing
  HQ damage rule. Reuse the Heat 100 routed-raid code path; do not write a second one.
- A raid whose route has more than one claimed site passes them in route order (each one a shield).
- Planning shows, in one line, what follows the site ("If this site falls: N units go on to HQ").
- No forced health loss: a site that holds costs the HQ nothing. Raid slots are never added.
- Export: the rule and its lever in `export/data` (campaign config), ENGINE_ORDER.md new section, raid goldens
  re-recorded; `golden_port` still 0 mismatches at old values (`siteShield:0` added to the README env line).

## Item 2: raid targets (corp-side numbers only, each a lever with the old value; at most 8 changes)
"Reference" = the bench bots, which should play worse than a person. Hold % by Heat, 30 seeds per cell:
| Defense | Heat 0 | 25 | 50 | 75 | 100 |
|---|---|---|---|---|---|
| Site assets only (no operative) | 75 | 50 | 25 | 0 | 0 |
| One operative alone (no bots) | - | <= 30 | <= 30 | 0 | 0 |
| One operative + 2-3 bots | - | 90 | 60 | 30 | 0 |
| Reference crew of 3, mixed roles (OVERNIGHT default, not from the designer) | - | 95 | 85 | 50 | 15 |
- Heat 100 is measured in HQ integrity lost, not "reached": report mean / median / share of clean defenses per row.
  Target: a clean Heat 100 defense under 5 % for the reference crew ("incredibly rare").
- Early raids weak and of one unit type; later raids more units per wave, more waves, more unit types, unique units at
  the big raids: get the curve from the existing wave table (per-Heat wave count, wave size, unit mix); no new unit ids
  in this brief.
- If a row cannot be reached with corp-side numbers, stop tuning it and say which rule blocks it.
- The row labels in R4 are ambiguous (the designer listed "asset only, single operative, 2-3 bots" against one target
  line); this table is the reading in use. Mark it "reading to confirm" in the doc.

## Item 3: campaign target (K1): bots win 10-20 % of campaigns
40 seeds, default bot. With item 1 on, measure first; then tune with raid cadence and the raid numbers above before
touching fights. Report won %, where campaigns end (HQ integrity 0 / no operatives / boss), median netruns, HQ
integrity lost per campaign, sites lost. If it lands outside 5-30 % after 3 tuning rounds, stop and report the table.

## Not in this brief
Fight targets (C1-C6), role identity (R3), SCORCHED rework, talents, implants, rarity, events: later briefs. Do not
touch `tal` moves or aimed repair (the port owns T2 / K4).

## Checks and output
`replay_golden.js` 0 mismatches on the main set and `campaigns_layout`; `golden_port` 0 at old values; fuzz 10 x 300
clean; `lever_fingerprint.js` at old values unchanged. `docs/design/v2/VS1_BALANCE.md`: new section "V58b" (each lever
old -> new, the tables above measured, cells off target), marked "designer targets 2026-11-30". `balance/BASELINE.md`
raid and campaign tables replaced at v58-1. Commits: page; export; balance; docs.

## Report (under 40 lines)
The rule as built (one paragraph), levers old -> new, the three tables measured, cells off target and why, export
schema deltas, goldens changed, commits, what was not done.
