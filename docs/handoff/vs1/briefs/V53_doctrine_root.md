# V53: /root wedges, cell doctrine, BENCH talents (port PCW1)

Read `docs/handoff/vs1/briefs/COMMON.md` first; it applies in full. Build id -> `v53-1`. Base: the head V52 left.
Port: DECISIONS headings "PCW1" (about lines 17603-17640), "PHB2" and the follow-ups near 17687 and 17707;
`content/config/b_cell_config.tres`, `content/cell_doctrine/*.tres`, `scripts/core/b_cell_doctrine.gd` and every call
site of it in scripts/core (fight, raid, campaign).

## Items (master lever `cellRule` 1; 0 = v52)
1. /root: HQ integrity is `hq_max` wedges; a hit cracks a whole wedge (per-wedge /root damage as the port counts it);
   repair picks the wedge. Mirror the port for what "HQ damage N" from a raid now means.
2. Doctrine: 6 slots open from the start, 6 milestones each offering 3 picks (the port's milestone triggers and offer
   roll, on its RNG stream order). Effects exactly as the port: GHOST PROTOCOL, SCORCHED EARTH, CELL DISCIPLINE, OPEN
   SOURCE, HARDLINE, LEAK and any combo rule. This is the player's doctrine; the page's existing "doctrine" is the
   corp's raid doctrine: do not mix them up, name the new state `cell`.
3. BENCH-tag talents (FAST LEARNER, BANKER, MENDER and any other the port tags): active only while the operative is
   benched (V52 bench), values from the port.

## Data
`export/data/cell_config.json` (b_cell_config.tres fields) and `export/data/cell_doctrine.json` (one row per doctrine
.tres: id, fields). From this build on the prototype owns these values; the port imports them.

## Bench
`campaign` 20 seeds before / after; `fights` (SCORCHED EARTH and any fight-side effect on, as a reference crew would
have it at the boss); `site` 10 seeds with HARDLINE on / off. Report per doctrine: how often the bot picked it and the
campaign result with it forced first (6 short runs of 10 seeds): this feeds the "every pick viable" table.
