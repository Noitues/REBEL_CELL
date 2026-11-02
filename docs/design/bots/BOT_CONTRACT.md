# Bot playtesters: layers and contract (designer 2026-11-01)

Designer: playtesting is layered bots, not LLM agents: workers that each play one screen, managers that compose them, a
campaign bot on top, so "manager bots stay the same and we just change out worker bots when a screen has a small design
change or balance update". LLMs only answer readability quizzes (Batch API, cents).

## Where things live
- Bots run in-engine (GDScript, headless) under `tools/bot/`: fast, they use the real rules, no rules copy to drift.
  Tool code: no unit tests beyond one flow test per layer (CLAUDE.md rule 6 scope).
- Python under `tools/bot/` orchestrates seed sweeps (parallel processes), reports, and the Batch API quiz lane.
- Bots act ONLY through the game-move API (`GameMoves.read(root)` listing, the listed move's `run`), the testers' path.
  They may READ state (RunManager, the fight session, the raid state) to decide, and fork core state for search
  (`WavesSession` forks, raid-state copies), never write it.

## Layers
| Layer | Files | Job |
|---|---|---|
| framework | `tools/bot/framework/bot_worker.gd`, `bot_context.gd`, `bot_registry.gd`, `bot_log.gd` | the contract below, per-seed log |
| fight workers | `tools/bot/workers/fight_novice.gd`, `fight_greedy.gd`, `fight_lookahead.gd` | one fight turn (cards + END TURN) via `WavesBot` |
| screen workers | `tools/bot/workers/route_*.gd`, `loot_*.gd`, `event_*.gd`, `rest_*.gd`, `hq_*.gd`, `transition.gd` | one decision on that screen |
| raid workers | `tools/bot/workers/raid_plan_*.gd`, `raid_response_*.gd` (+ `raid_search.gd`) | one raid decision; search over raid-state copies |
| managers | `tools/bot/managers/netrun_manager.gd`, `raid_manager.gd`, `campaign_manager.gd` | sequence screens, call workers, stop on caps |
| entry points | `tools/bot/run_fight.gd`, `run_netrun.gd`, `run_raid.gd`, `run_campaign.gd` | headless `-s` scripts, `--seeds A-B --profile P --out F.json` |
| reports | `tools/bot/sweep.py`, `tools/bot/bot_report.py` | parallel seeds (max 3 Godot procs), markdown report |

## Worker contract
```gdscript
class_name BotWorker extends RefCounted
## Screen kinds this worker answers (the `screen` field of GameMoves.read).
func screens() -> PackedStringArray
## One move for this screen: {"id": String, "args": Dictionary}, chosen ONLY among `listing.moves`.
## Return {} to defer to the manager (it then picks its fallback and logs a "worker deferred" note).
func choose(listing: Dictionary, ctx: BotContext) -> Dictionary
```
- `BotContext`: the seed's `RandomNumberGenerator` stream (the bot's own, from RngService-style seeding; never global
  rand), the profile name, read-only handles (root node, RunManager), and `note(kind, data)` for findings.
- A **profile** (`novice`, `greedy`, `lookahead`, ...) maps each screen kind to a worker in `bot_registry.gd`. Managers
  never name a worker; they ask the registry. Swapping a worker = one registry line.
- Every knob is a named constant at the top of its worker (tool knobs, not game tuning).
- Deterministic: same seed + profile = same move log. The log records every listing signature, chosen move, result.

## Findings every layer records
dead end (no moves, no waiting state), listed move refused or changed nothing, preview != result, screen loop, script
error, cap hit (with last screen + last 20 moves). Each with seed + move index to replay.

## Metrics
fight: win rate by node type / tier / profile, HP lost (mean, p90), turns. netrun: completion, death room. raid: outcome
by profile, PLAN choice spread, how much the plan matters (best vs worst plan). campaign: outcome, netruns, raids, Heat
curve, cause of end. Skill spread: novice vs greedy vs lookahead per layer.

## BOT2 layout (2026-11-01)
- `framework/`: `bot_worker.gd`, `bot_context.gd`, `bot_log.gd` (RB1), `bot_registry.gd` (profile -> screen -> ordered workers; the raid
  workers come from `RaidProfiles.workers`, the first-option raid worker is last in line), `bot_host.gd` (mounts scenes, reads
  `GameMoves.read`, acts through `PlaytestBridge.act`, records fights / netruns / raids / Heat / findings, per-process save folder),
  `bot_cli.gd` (the arguments the three entry points share).
- `managers/`: `bot_manager.gd` (asks the registry's workers in order, takes the first legal choice, else a logged fallback),
  `netrun_manager.gd`, `campaign_manager.gd` (owns the netrun cap), `fight_manager.gd` (standalone sessions), `raid_manager.gd` (RB1).
- Entry points: `run_fight.gd`, `run_netrun.gd`, `run_campaign.gd` (`campaign_bot.gd` is an alias); `sweep.py` runs a layer over a seed
  range on at most 3 processes; `bot_report.py` turns the JSON into tables.
- Speed (tool side only): a short settle after each move instead of the bridge's, `MotionSkip.complete_all` while a screen waits.

## BOT3 layout (2026-11-02)
- Profile `strong` (`bot_registry.gd`): RB1's `search` raid workers, `fight_strong.gd` (greedy on routers, `WavesBot` LOOKAHEAD with a
  node budget on elites, racks and the Genome Core; `WavesBot.look_node_budget`, default 0 = unbudgeted, a count of outcome states and
  never a clock) and `hq_strong.gd` (plans toward the breach: repair first, claim only the win-path Sites, best runner, JACK IN by the
  win plan). `HqDefault` stays behind it as the fallback. Every heuristic is a named constant at the top of its worker.
- `framework/bot_timeline.gd` + the host: `rec.timeline` holds a snapshot at each JACK IN, raid start and the end (Heat, Schematics, HOME,
  Exploits, Sites by condition, crew ranks, breach readiness), each raid carries `result` (tier, HOME before / after, what was lost),
  and `end.why` names the last raid.
- `bot_cli.gd --set "key=value;..."`: config what-if for this process only (as RD1's raid bot); recorded in the output as `config_sets`.
- `bot3_queue.py` (a job list on at most 3 Godot processes), `bot3_report.py` (win rate, Exploit pace, ends, best-seed timeline).
