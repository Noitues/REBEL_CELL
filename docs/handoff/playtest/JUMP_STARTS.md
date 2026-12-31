# Jump starts (JS1, designer 2026-11-25)

Four commands that open Campaign B straight into a state worth testing. Each plays the CURRENT rules from a fixed seed
(`scripts/dev/b_jump_driver.gd`), so a rules change never leaves a stale save. Run from the integration worktree:

```
cd D:/Godot/rebel_cell/.claude/worktrees/port-campaign-b
godot --path . -- --jump=raid_incoming
godot --path . -- --jump=netrun_boss
godot --path . -- --jump=campaign_boss
godot --path . -- --jump=hq_ready
```

The window opens windowed with the normal UI and skips the title. Building takes a few seconds (the city, then the moves).

| State | What it shows |
|---|---|
| `raid_incoming` | The raid brief on the city map: a corp raid announced, not fought; one site claimed (A1), crew 2, WEAPON ORDER / slots / DEPLOY usable. |
| `netrun_boss` | A tier 3 street's last room (the rack fight) at its start, wheel up, no card played. |
| `campaign_boss` | The Corp HQ street's boss fight at its start (all hacks in, HQ integrity bonuses applied). |
| `hq_ready` | The city map, the needed hacks extracted, the Corp HQ site open to launch, no raid pending. |

How it works
- The pilot is a fixed script of session moves (not a stored list): it picks two classes, launches open sites highest tier first,
  skips rewards, and passes fights with the dev-only move `dev:win`. A queued raid it did not come for is dropped with
  `dev:calm`; `raid_incoming` adds Heat with `dev:heat:N` across the first raid mark. All three are ordinary inputs in the input
  log, so a save holding them replays.
- The dev moves exist only while `BCampaignSession.dev_allowed` is true (a jump start or a test turns it on). A normal run
  refuses them, and refuses a jump save (`dev_save`).
- Each start rewrites its save slot `user://jump_<state>.save` and uses it as the session's save path: the menu's SAVE and
  LOAD work on it and never touch your real campaign save. LOAD works only in a game started with `--jump`.
- Seeds are in `BJumpDriver.SEEDS` (all 2). With the dev strip on (F2) you can type `dev:win`, `dev:heat:20` or `dev:calm` in the line.

Maintained: `tests/unit/test_js1_jump_starts.gd` (fast tier) drives all four, with and without the real city map, and fails when a
change breaks one. Fix the driver in the same commit.

Add a state
1. A constant and a seed in `BJumpDriver` (`STATES`, `SEEDS`), its predicate in `is_state`, and any goal-specific step in
   `_map_move` / `next_move`.
2. Nothing else: the start command, the slot and the test loop over `STATES`. Add a line to the table above.
