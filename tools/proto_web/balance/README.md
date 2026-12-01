# Balance bench for `campaign_auto.html`

One command per table, the same tables every balance pass. Node only (no browser, no Godot, no solvers).
The page under test is `tools/proto_web/campaign_auto.html` (env `HTML=<path>` points the bench at another copy,
for example an old build for a before / after).

```
node tools/proto_web/balance/bench.js <table> [--seeds N] [--jobs N] [--lever k=v ...] [--out dir] [--tag name]
node tools/proto_web/balance/bench.js compare <dirA> <dirB>
```

| table | what it runs | `--seeds` means |
|---|---|---|
| `site` | site raid, crew OK: alone / +1 / +2 / dormant x Heat 25 / 50 / 75 (and 100 unless `--lever routeRule=0`), all 5 role lines pooled; "held" is the verdict of STOP 1 of the route (v47) | seeds per role line (default 10; 50 raids per cell) |
| `spread` | the same grid for crew WEAK, OK and STRONG | same |
| `role` | per role line (BOMBARD, SNIPE, SHRED, REDIRECT, SUPPORT), alone and +1, x Heat 25 / 50 / 75 | same |
| `route` | v47 raid routes: crew OK, target B2 alone / +1 / +2 supporters x Heat 25 / 50 / 75 / 100 x route [site, HQ] (B2, HQ) and [site, site, HQ] (B2, C1, HQ) x HQ empty / one OK operative at HQ: % stopped at stop 1 (held), stopped later (fell, nobody reached HQ), reached HQ (a unit got through), mean HQ damage per raid and per raid that reached it, sites lost per raid | seeds per role line (default 10; 50 raids per cell) |
| `purge` | the PURGE (v46 and `--lever routeRule=0` only: Heat 100, everyone recalled): 4 / 3 / 2 recalled, held % and HQ damage; not in `all` | same |
| `campaign` | the campaign bot, `pinRule` 3 (the lever default), campaign seeds 1..N | campaigns (default 20) |
| `fights` | the netrun reference decks (OK band, BLOCK / CHAIN / VIRUS) vs a set of wheels per strength cell, played by the fight search: won %, run health lost, turns (`--lever planRule=0` = the v44 seeded fights; env `FC=t3b FW=bunker` limits cells / wheels) | seeds per wheel and build (default 20) |
| `all` | site, spread, role, route, campaign in that order (not fights, not purge) | |

`--lever k=v` overrides any campaign lever (`CL`) or raid lever (`AM.LVDEF`) for the whole run; several levers
as `--lever a=1,b=2` or repeated. A curve is a loop of calls. Output per run: `<out>/<table><tag>.json` (all
metrics) and `<out>/<table><tag>.md` (the table); `all` also writes `all<tag>.md`. Default `--out` is
`D:/rc_tmp/bench/<build id>/`; with levers the tag is `_<lever><value>...` unless `--tag` is given.
`compare dirA dirB` prints every metric of both runs with the delta.

Each table prints its wall time. Seeds are fixed (raids `800 + 37 k`, campaigns `1..N`), so a run is
reproducible and two builds are comparable.

## Columns

* **held %** (site, spread, role): the site was not taken back by the corp (`grade` not `overrun`, site not lost).
  `alone` = the defender only; `+1` / `+2` = defender plus 1 or 2 supporters from next-door sites;
  `dormant` = the site has no operative (its emplacement alone). `Heat 25 / 50 / 75` = the raid tier.
* **role**: `held/n (%)` for one role line's weapons and operative.
* **PURGE**: held % and mean HQ damage per raid.
* **campaign**: `won` of N; `held 25/50/75` = site raids held / raids by tier; `PURGE held`; `HQ damage` total;
  `sites taken back` (v48: every fallen stop of every routed raid, plus a PURGE under `routeRule` 0); `operatives lost` total, median per campaign, max (and its seed);
  `launches` = netruns launched; `remote launches` = launches from HQ at a site next to the network, not
  next to HQ (they cost Heat); `restation moves` = paid or free moves of a cell; `no-legal-move states` =
  map states with no legal move (must be 0); `mean Heat at raid` per tier.
* `err` / `mism` in a cell = raids that threw / raids where the forecast differed from the real round (must be 0).

## Current targets (designer 2026-11-15)

* site, held %: alone 85 / 65 / 40, +1 95 / 85 / 65, +2 100 / 92 / 80 (Heat 25 / 50 / 75);
  dormant <= 50 / <= 10 / 0.
* PURGE held %: 85 / 65 / 40 for 4 / 3 / 2 recalled.
* No role line below 2 of 10 alone at Heat 50.
* Crew strength: WEAK < OK < STRONG in every cell.
* Campaign: 0 no-legal-move states; the bot must not loop (launches per seed, seeds 7, 11, 14 are the old loopers).

## Machine rules

* Never more than 4 node processes at once (`--jobs` is capped at 4; do not start two benches together).
* `campaign` is slow (minutes per seed): run it in the background with a capped wait.
* No python, no Godot, no solvers. Temp and output on `D:/rc_tmp`.
* The bench never writes into the repo except this folder's `BASELINE.md`, written by hand from an `all` run.

## Campaign crew strength (v43)
The `campaign` table also prints, per raid tier, the bot's mean fighting operatives, weapons and stars held at the end of the raid, weapons per operative and raid credits brought, next to the OK reference crew (one operative alone: weapons / stars / raid credits), and one line with the credits available before each raid (min / median / mean). Raid records carry `cBefore`, `wHeld`, `wStars` for this.

## Raid routes (v47)
The raid is played stop by stop (`deploy:0` at every later stop, the bot plays each). `site` / `spread` / `role` report the verdict of stop 1 (the v46 site raid, unchanged). `campaign` adds a line with HQ damage per raid tier, raids that reached HQ, HQ stops fought (and how many had nobody at HQ) and sites lost on a route; `held 100 (routed)` is the Heat 100 raid. The route levers (`routeRule`, `routeMaxStops`, `routeCarryPct`, `routeNextWavePct`, `routeLeakCarry`, `routeMinRounds`, `routeHqPerUnit`, `routeHqDmg`, `routeSupOnce`, `routeFallbackFight`) and the tier 100 levers (`siteRaidWavePct100`, `siteRaidHp100`, `siteRaidRounds100`) can all be set with `--lever`.

## Response curves (v48)
`node tools/proto_web/balance/reach.js` runs the route table's reading cell (target B2 alone, route [B2, HQ], one OK operative at HQ) for one lever setting: env `LEV='{"routeLeakCarry":0}'` (campaign levers) or `AMLEV` (raid levers), `SEEDS=6` = 30 raids per Heat, `HEATS`, `TWO=1` for [B2, C1, HQ], `CFG=alone|+1|+2`, `HQOP=0|1`. A curve is a loop of calls; BASELINE.md has the routeLeakCarry and hqRaidCapPct curves.

`node tools/proto_web/balance/doc_runs.js --seeds 1-4 --cfg name=<json levers> [--cfg ...] [--jobs 4] [--out file.json]` (V57) plays several campaign configs (forced-first doctrine, bot policy variants) over seeds with at most 4 workers and prints one line per config: wins, mean HQ left, operatives lost, SCORCHED EARTH banked, benched runs, sticker coverage, aimed repairs, raids held %; raw rows go to `--out`.

## shield (v58)
`node tools/proto_web/balance/bench.js shield [--seeds 30] [--jobs N] [--lever k=v]`: site raid on B2 at Heat 25 / 50 / 75 / 100 for four defenses (assets only, one operative alone, operative + 2-3 bots, reference crew of 3), the role line cycling through the five lines. Prints site hold % (stop 1) per cell with the designer targets, and HQ integrity lost per raid (mean / median / clean share / share that reached the HQ stop). Heat 0 is not run (the game has no raid below Heat 25).

## boss1 (v61, BOSS1)
`node tools/proto_web/balance/boss1.js [--seeds 30] [--jobs 4] [--bands OK,STRONG] [--held 0,3,5] [--builds BLOCK,...] [--lever boss1Q1=3,...] [--out f.md] [--json f.json]`: every reference build's deck (OK and STRONG) against the AUTOCLAVE HQ boss prototype at 0, 3 (A3 B3 C3) and 5 tier 3 sites held, played by the fight search (seeds 3001..3000+N, Heat 10). Prints win % per build and held, turns and run health lost at 3 held, and the all-builds row. About 15 minutes for 2160 fights on 4 workers. Not part of `all`.

## C1 + C3 (page v62-1)
`CELLFX=<ids>` puts those cell doctrine stickers on /root for `fights` (a scenario cell layer; `CELLSCORCH` = integrity taken by lost sites, set it to 0 to isolate a sticker from the boss integrity bonus) and for `shield` (new: the sticker is placed after the raid scenario is built, so `wsLv` adds its raid levers). `--lever gapC1=0|1` (and `c1Net=0` / `c1Raid=0`, the face-group switches) compares a sticker before and after. Results of the C1 + C3 pass: `docs/design/v2/VS1_BALANCE.md`, section "C1 + C3".

## C2 (v63-1)
`TALS=FORT,AP,DMG node tools/proto_web/balance/bench.js fights --lever talentBoth=1` gives the runner those talents in every fight (their fight-opening bonuses, `cfg.talOpen`); without `TALS` a reference deck has no talent and `talentBoth` 0 / 1 give identical fights. `--lever talentBoth=1,c2Net=0` / `c2Raid=0` are the campaign ablations. Results: `docs/design/v2/VS1_BALANCE.md` section C2.

## C4 (v64-1)
`SHIMP=line node tools/proto_web/balance/bench.js shield` (with `implantRaid` 1) gives each fielded operative of a shield row the raid-half implant of its role line (BOMBARD SHAPED, SNIPE MARKSMAN, SHRED ACIDTIP, SUPPORT NEURAL; REDIRECT has none; a line already carried by an earlier operative of the row is skipped); nothing at `implantRaid` 0 or without `SHIMP`. `--lever implantRaid=0` is the v63-1 column, `--lever c4Price=0` keeps today's implant prices with the halves on. The campaign bot picks and buys implants as before (valuation `c4Val` for a raid-half implant).

`ALONE=<unit id> node tools/proto_web/balance/bench.js shield` (v65, C5) sets `behaviorRule` 1 and makes EVERY site raid set of every Heat tier that one unit (A Aegis Walker, Z Shade Rover, K Crawler, N Scrap Swarm), then runs the six defense rows against it and adds a "killed" table: the share of its bodies killed and (raids with a kill / raids) per cell. A cell with 0 raids with a kill is a defense that cannot kill the unit at all. For N, `killed` counts bodies and `units` counts wave entries (3 bodies each): divide the percentage by 3.

C6 (v66-1): `node tools/proto_web/balance/c6_kill_table.js [--md]` prints the weapon x unit kill table of the eight new weapons (each alone, star 1, ten entries of one unit, eight ticks; the Scrap Swarm is 30 bodies). It is a sanity table, not a bench: no win-rate table (`shield`, `campaign`, `fights`) was run for C6 (designer 2026-12-01, B6: not until the content is in place), so `BASELINE.md` keeps the C5 header. No new bench table inputs changed for lever 0.
