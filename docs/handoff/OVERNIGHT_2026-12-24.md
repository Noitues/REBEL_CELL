# Morning report 2026-12-25 (raid design session)

## What to open
- Joined campaign: https://claude.ai/artifact/L9S74BbP2xTHd25q6wZCfD (source `tools/proto_web/joined1/`)
- Raid rules: `docs/design/raid_breach/RAID_RULES.md`
- Raids alone, version 13, unchanged: https://claude.ai/artifact/ChRwWA6eBk2nnsKmqxagg9

## Done / not done
- Done: the raid rules document.
- Done: prices for staying behind. Always staying beats never staying at 4, 3, 2 and 1% (table in `docs/DECISIONS.md`).
- Done: joined campaign, playable from raid 1 to the corp HQ. 14,487 tests pass; every kind of screen checked in the browser.
- Not done, as planned: balance. The bot wins tier 1 streets (11 of 12) and never a tier 2, tier 3 or corp HQ street.

## Defaults taken, designer to confirm
1. Staying behind keeps its 4% burn, with no health price. The price is people missing in the last netrun.
2. A lost netrun loses the runner and their deck for good, and wins nothing. The raid still comes.
3. Cards belong to the runner, implants and credits to the cell. No talents, levels or safety net.
4. The next person can try the corp HQ again from the start; each empty crew place makes every boss segment 3 stronger.

## Recommendation
Play version 13 first: it decides the lock. Then play the joined campaign to see whether tier 2 stops a person too. If it
does, lower the strength of tiers 2, 3 and the corp HQ to what a deck from one street per tier can beat, before
balancing anything else.

---

# Overnight 2026-12-24, the plan, confirmed by the designer: "Yes in that order"

Goal: show whether the Slow Burn raids hold up as part of a whole game, and have the raid rules in one document.
Deliverable in the morning: a first joined campaign (netruns + raids) to click through; `docs/design/raid_breach/RAID_RULES.md`; a table of prices for staying behind.
In scope: 1 the rules document -> 2 prices for staying behind (measured only) -> 3 the joined campaign, rough, not balanced.
Out of scope: the version 13 link, critics, locking the design, new raid mechanics, Godot, pushing.
Stop rules: if 1 or 2 blocks, go on to the next; a step stalled 2 h is reported with what is missing; a limit hit stops that lane.
Resources: one agent at a time; bots at 4 processes; scratch on D:/rc_tmp.
Decisions: simplest option, logged in DECISIONS as "OVERNIGHT default, designer to confirm".

## Heartbeat
- 22:20 plan written.
- 22:50 rules document written and read through; price runs started.
- 23:59 price runs finished and logged (keep 4%); joined campaign still being built by the agent.
- After 00:15 joined campaign handed back, merged, tested, checked in the browser, link created.
