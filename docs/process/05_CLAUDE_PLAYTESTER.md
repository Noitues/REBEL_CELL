# 05 — Claude playtesters (black-box, full campaigns, many at once)

> **G5c note (2026-11-21):** the game is now Campaign B (Takeover fights, an 8-node street, grid raids; `docs/GDD.md` v3). Every
> mention below of the Waves fight, the Tide raid, rings, the tower, the Adjuster or `--game v2` is the history of the retired v2
> build and its tester roster (section 14 and the v2 report template). The harness mechanics (screenshots, named controls,
> batches, reports) still apply; point a roster at the current game and its screens before the next batch.

A **Claude playtester** plays REBEL_CELL the way a person does: it looks at screenshots and uses
the mouse and keyboard, from NEW CAMPAIGN to the won / lost end screen. It never reads code,
scenes, content, the GDD or any design doc, and nothing in the game is instrumented for it. Each
tester is rolled with a **skill tier**, a **persona**, a **focus** and **quirks**, so a batch
plays differently and reports from different angles, in the studio feedback format
(`templates/CLAUDE_PLAYTEST_FEEDBACK.md`; motion testers: `templates/CLAUDE_MOTION_FEEDBACK.md`).
A batch rolls up into one page. Testing the v2 build (Waves): `--game v2`, §14.

It complements the Human Playtest gate (doc 04); it does not replace it. Audio, drag-and-drop
feel and "does it look right" stay with the designer and the art-direction session.

There are two ways to run a tester. **Use the harness** (§3) for batches: ~8–11× cheaper than
the agent for the same play. The `playtester` agent (§4) stays for one-off, judgement-heavy
sessions and for comparing.

## 1. The black box

| Piece | Role |
|---|---|
| `tools/playtest/blackbox.py` | eyes and hands: `start`, `shot [--grid]`, `click`, `move`, `scroll`, `key` (chords like `ctrl+z`), `type`, `wait`, `status`, `stop`. Captures the game window's pixels (`PrintWindow`, works off-screen, ~22 ms a frame) and posts mouse/keyboard messages to it. Every action logs to `actions.log`. |
| `tools/run_windowed.py` | launched by `start`: no focus, Dummy audio, window off the screen. Testers never touch the designer's mouse, keyboard or speakers. |
| `start --private-copy` | each tester plays its own copy of the build in `<session>/game` (hard links, so no disk cost; `.godot/` copied; no `saves/`). A run from source saves to `res://saves`, so testers sharing one folder would share one save. The copy is kept for resuming. |
| per-session `APPDATA` | `start` points `%APPDATA%` at `<session>/appdata`: each tester has its own `user://` (settings, profile). |
| `.claude/worktrees/playtest-build` | the build a batch plays (a detached worktree at the batch's sha, imported); testers copy it. |
| `tools/hooks/guard_playtester.py` | for the `playtester` agent: Read only its session folder, report and template; Write only its journal and report; Bash only blackbox calls. |

**Input limit:** Godot's drag-and-drop does not start from posted messages, so testers play cards
by click → target (the game supports both). Keyboard, hover, right-click, scroll and chords work.

**Lost-click limit (PB-SOL-1 I1, 2026-10-21):** a posted `WM_MOUSEMOVE` while the real cursor is
elsewhere makes Windows send `WM_MOUSELEAVE` at once; Godot then drops the hovered control, and a
`Button` presses only on a release it still counts as inside. Testers saw JACK IN, LOOT, CONTINUE,
Quit and the like "ignore" 1-4 clicks, with Enter or a centre click working. Real-input flow tests
(`test_pt_p1_clicks`, `_hq_clicks`, `_loot_clicks`: move, press, release through the viewport, live
motion on, centre and every edge) pass first time on all of them, so the game takes the click.
`click` now re-posts the move right before the press and before the release. A control that still
drops a click after that is a harness artifact until a flow test reproduces it; confirm on a real
mouse before filing a game bug. Remaining known limit: dialogs over a `GlassScrim` can still lose
posted clicks (use Esc, or the keyboard answers the dialog offers).

### Game moves, not input (GA1, designer ruling 2026-11-01)

Ruling: "Remove the click and keyboard altogether from the playtesters. They should just invoke function calls to progress and
take action. Separate the gameplay from the interactibility." Testers judge GAMEPLAY (rules, choices, pacing, feel, readability
of what the screen shows); interactivity (clicks, keys, hit areas, covering, focus) is checked by our own tools only
(`check_all_clicks.py`, `check_keys.py`, the flow tests), never by testers. So:
- `blackbox.py moves` prints every legal game move on the screen: a stable id (from model ids, never a label), the screen's own
  words, each argument's legal values (and its default), the number the screen previews (an END TURN row's next-turn line), or
  "the screen is waiting" (a raid playout, a transition). `blackbox.py act ID [NAME=VALUE ...]` makes the move through the
  screen's own intent (the function its buttons and keys call: Signal Up, Call Down), waits for the screen to settle, and answers
  the screen it led to, REFUSED (the game's reason) or NOTHING CHANGED. Every input command (`actions`, `do`, `click`, `move`,
  `drag`, `scroll`, `key`, `type`) needs `--raw-input`, which only our probes pass.
- The harness's tester decision has only `act` (id + args) and `wait`, plus `zoom`; each step's message carries a "Moves now"
  block. The motion tester's burst keys off `act_now` (the answer comes on the next frame, the burst starts with the motion).
- Game side: `GameMoves` (`scripts/ui/kit/game_moves.gd`) finds the screen (an open confirm, the pause menu, the tide raid, the
  fight, the netrun page, the HQ, the title) and its provider (`moves_*.gd`) lists the moves from the model (WavesSession,
  NetrunSession, CampaignRules, TideRaidFlow). PlaytestBridge ops: `moves`, `act`, `act_now` (testers), `scan`, `do` (probes).
- A listed move that did nothing is now a real gameplay bug, reproducible by replaying the session's `act` lines (`actions.log`);
  the findings template has no unconfirmed-input class. The v2 roster drops the keyboard-first persona and every quirk, bio or
  focus about input or controls (readability of what is shown stays).
- Coverage without an LLM: `python tools/playtest/check_moves.py` walks the title through a whole netrun with game moves only
  (MovesWalk, seeded) and prints screen -> moves -> acted -> changed -> dead (exit 1 on a dead screen or a move that changed
  nothing); `tests/unit/test_ga1_game_moves.gd` is the same walk plus an event, the queued tide raid and preview == result.

### Action mode (A1, designer 2026-10-30; testers' path until GA1, now our probes' only)

Haiku testers' aim errors (scaled screenshots, tiny chips) drowned real findings (PB-V2-003); I1 measured that the controls and
the harness are fine. So a tester reads the board from screenshots and presses controls by name: `blackbox.py actions` prints what
can be pressed on this screen (`id  kind  the words printed on it`, plus `[cannot press: <the reason the game printed>]`) and
`blackbox.py do ID` runs the control's own activation path (a Button's `pressed`, a custom control's click handler: the SET chips,
the route rooms, the Tide cards, the HQ map nodes) exactly as a click would, then reports whether the screen visibly reacted.
`click`, `move` and `drag` are refused unless `--raw-input` is given; keys, `type`, `scroll` and `shot` are unchanged. The harness
(`harness.py`) is in action mode by default: each step's message carries a "Pressable now" block, the decision schema has a `do`
action instead of the pointer actions, and `--raw-input` brings the old mouse schema back. The game side is
`scripts/ui/kit/playtest_bridge.gd`: it exists only when `REBEL_PLAYTEST_ACTIONS` is set (`blackbox.py start` sets it to
`<session>/bridge`; a normal run never has it), talks through three files in that folder (`command.json`, `result.json`,
`actions.json`) and no network. Ids are the printed words plus an occurrence number, and hold still while a screen stays the same.
A control covered by a modal is listed as not pressable ("covered by ..."). Actions replace many failed clicks, so sessions should
get shorter. Black-box rule unchanged: the words are what is ON SCREEN; testers still never read code or docs.

### Click coverage (`tools/playtest/check_all_clicks.py`): the mouse path, tested without an LLM

```bash
python tools/playtest/check_all_clicks.py [--only title,hq,fight] [--list] [--keep <dir>]   # about 20 minutes, all screens
```
For each main screen (title, setup, HQ with its three tabs, the route window, the Waves fight plain / with a card armed / with a SET
picked, loot, the Mainframe shop, the raid PLAN / FORECAST / RESPONSE, run end, pause) `tools/playtest/click_coverage.tscn` mounts the
screen, the bridge lists its controls, and the script REAL-clicks each enabled control's centre through `blackbox.py` (the posted
messages a tester's `click` sends), then asks the bridge whether the screen reacted (text, a button state, a custom control's own
state, or the list of controls changed). No reaction twice (the second after a pause, so a motion that eats a press is not blamed)
is DEAD. It prints controls / clicked / reacted / dead / disabled per screen and exits 1 on a dead enabled control. A control that
reacts by quitting the game is reported as EXIT, not dead. Run it from a worktree, never the main checkout; it needs an imported project.

## 2. Tiers, personas, focuses, quirks (`tools/playtest/personas.json`)

**The skill tier is the main axis**: random, blind play does not get far, so how well a tester
plays, and how much it already knows, is what changes what it can reach and report.

| Tier | Acts with | Decision screens go to | Playbook | Combat coaching (designer, 2026-10-12) | Wheel close-ups | What it is for |
|---|---|---|---|---|---|---|
| novice | Haiku | — | nothing | none | none | onboarding, confusion, the first hour |
| intermediate | Haiku | Sonnet | rules observed by 2+ sessions | own wheel: needle on the centre of a high-value slice (a Perfect), read the shown result before SEND IT, UNDO to retry, clear statuses, damage Firmware | own | the mid-campaign loop, economy, raids |
| expert | Sonnet | Opus | everything, unconfirmed rules marked | both wheels: also push the enemy needle off centre onto a low or block slice | own + enemy | reaching the end, balance, dominant strategies |

Coaching lives in `personas.json` (`tiers.<tier>.coaching`); close-ups are full-resolution crops
of the wheel areas (`WHEEL_REGIONS` in harness.py) added to the stronger model's view on combat
decisions. Testers log every fight as `FIGHT won|lost turns=N hp_lost=N` (PF1, 2026-11-01: game v2 has no Perfect; a
`perfects=N` suffix from older notes is accepted and ignored), and `_BATCH.md` gets a combat-skill table (fights, won,
turns, HP lost) from those lines. A designer who plays the offered best line (the `WavesBot` greedy line) takes little
damage, so deaths and "too hard" from testers that end the turn early or skip the preview's best line are
**tester skill-limited**, and the findings synthesis labels them so. Perfect, the wheel-precision tier, is v1 only
(`perfect_quiz.py`, `parity.py`, `audit_summary.py`, the `--probe-perfect` mode, now removed, were its tools).

"Decision screens" = rewards, shops, map and Site choices, events, raid setup, HQ; the harness
escalates them itself from the actor's `kind` label, plus any screen the actor flags, plus any
screen the watchdog or the stuck-step guard says it is stuck on. **Combat turn starts are not
escalated by default** (since 2026-10-12): the replay audit measures combat skill exactly for $0,
and vision cannot tell the centre of a slice from +-1 tick anyway. `harness.py --combat-escalation`
(or `gate.py --combat-escalation`, `run_batch.py --combat-escalation`) turns it back on for a
targeted probe; the tiers' wheel close-ups then apply again.

**The playbook** (`docs/playtest/claude/playbook.json`) is what testers learned by playing, never
from code or docs: after each batch, the journals are distilled into lessons and merged (§6), each
rule with how many sessions confirmed or contradicted it and the builds it was seen on. It is how
an "experienced" tester exists without breaking the black box. Novices never get it, so fresh eyes
keep testing onboarding. A wrong belief can spread; the confirmation counts and novices are the check.

Personas (10, each with a tier) add the flavour that changes the feedback: reading habits, risk,
pace, tutorial or not, voice. Focuses (11 + the motion focus, which is dealt only on request) set
what the tester watches, with three focus questions and any settings to apply first. Quirks (1–2
of 18) push play off the beaten path (big deck vs lean, hoard vs spend, UNDO-heavy vs never...).

```bash
python tools/playtest/roll_testers.py --batch PB-010 --mix novice=6,intermediate=3,expert=1 --seed 7 --build main
python tools/playtest/roll_testers.py --batch PB-011 --count 2 --persona strategist --focus raids
```
Rolls are reproducible from `--batch` + `--seed`; within a batch, personas and focuses are dealt
without repeats before any repeat. Briefs land in `.playtest_sessions/<batch>/<handle>/brief.md`.

## 3. The harness (default)

```bash
python tools/playtest/harness.py --brief .playtest_sessions/PB-010/<handle>/brief.md --minutes 240 --max-usd 15 --defer
```
A Python loop with no conversation history. Each step sends the cached system prompt (rules,
the brief, the playbook for the tier), the tester's own notes (NOW block, the last 15 log lines,
the last 8 actions and whether the screen changed), and **one** 960×540 screenshot. The model
answers with one JSON decision: up to 6 actions, a journal note, an optional zoom (a crop sent
enlarged), `kind`, `watch`, `done`. Frames are taken only once the screen is still, so no steps
are spent waiting for animations. Every call's usage goes to `usage.jsonl` / `cost.json`.

Guards learned from the benchmarks: a tester stuck for 6 steps with no visible change is told
to note the bug and leave through the pause menu; `won` / `lost` must be claimed twice (an
operative's death is not the campaign's end); `done=time` before the time box is ignored.

The API key comes from the environment or the user environment (registry); the base URL is
pinned to the public API, never a proxy inherited from a Claude Code session.

Run several harnesses at once as background processes (≤ 4 on this PC to start). Without
`--defer` the harness writes its report itself at the end; with `--defer` it only plays and the
judging runs in a batch (§6).

## 4. The `playtester` agent (one-off, judgement-heavy)

Spawn one `playtester` agent per brief with the prompt `Brief: <path>` (all in one message, in
the background). It drives blackbox.py through Bash, keeps `journal.md`, and writes its report.
Pinned to Sonnet medium. It keeps every screenshot it has seen in its context, which is why it
costs ~10× the harness for the same play.

## 5. Motion tester (`harness.py --motion`, focus `animation_feel`)

When the actor marks an action `watch` (a card played, a spin, SEND IT, a reward reveal, a map
move, a transition, a raid playout), the harness grabs frames at ~15 fps until the screen has
been still for 0.6 s (max 5 s) and builds a time-labelled contact sheet (12 frames, 4 per row).
At most 3 sheets per (screen kind, action type) and 40 per session. A Sonnet critic judges each
sheet: cause and effect, timing, impact, glitches, flash risk (verdicts: clear and satisfying,
clear but flat, too slow, too fast, hard to follow, janky, flash risk, no animation). It cannot
see smoothness between frames or hear sound. Live, a judgement costs ~$0.007; with `--defer`
the sheets queue in `motion/pending.jsonl` and are judged in the batch at half that.

## 6. Judging in batch (`tools/playtest/judge_batch.py`, Message Batches API, 50 %)

```bash
python tools/playtest/judge_batch.py run --batch PB-010 [--audit-model opus] [--audit-max 40]
```
- **Stage A:** the queued motion sheets; a **screen audit** of the distinct screens each tester
  saw (near-duplicates dropped, at most `--audit-max`; **only screens that changed**: a screen
  matching one the `--compare` batch's testers saw is skipped, `--audit-all` audits everything and
  also passes audit-only rows to the findings; by default audit rows reach `_FINDINGS.md` only
  through the testers' reports): clipped or overlapping text,
  placeholder strings, contrast, colour-only information, glitches, and what a newcomer would
  try next (`audit.jsonl`, `audit.md`); and **lessons** distilled from each journal.
- **Stage B:** every report (journal + motion judgements + audit findings) and the **playbook
  merge**.
Both stages are batches (usually minutes, at most 24 h); the command waits and is resumable
(state in `.playtest_sessions/<batch>/judge/`).

## 7. After a batch

```bash
python tools/playtest/aggregate.py --batch PB-010
```
writes `docs/playtest/claude/PB-010/_BATCH.md`: one row per tester, averages, outcomes, the cards
most often called overpowered or weak, and every tester's top frustration and change. Reports,
the batch page and the playbook are committed; session folders stay local.

Read `_BATCH.md`, then the reports it points to. A bug that two testers hit, or one tester hit
with steps that reproduce (the report quotes `actions.log` times, the screenshots are in the
session folder), becomes a finding with a slice item (nothing deferred). Treat input-related
bugs (a click that "does nothing") as **unconfirmed until a human or a second method repeats
them**: posted input is not a real mouse. Balance and feel opinions are evidence for the designer,
not findings: they go to the next checkpoint as a summary, never straight into tuning.

**Resuming:** run the harness again with the same brief; it reads `journal.md` and `cost.json`, and
the tester's private copy still holds its save (Continue on the title).

## 8. Benchmarks (2026-10-12, build 19ad76a3, same persona and focus)

| Run | Model use | Minutes | Inputs | Cost | $/input | $/minute | Got to |
|---|---|---|---|---|---|---|---|
| `playtester` agent (PB-000) | Sonnet, full history | 23 | 158 (+97 waits) | $5.66 | $0.036 | $0.25 | tutorial, campaign set-up, HQ, first netrun started |
| harness v1 (PB-001) | Haiku only | 7.5 | 107 | $0.085 | $0.0008 | $0.011 | tutorial won, then declared itself stuck (no escalation, no escape) |
| harness v2 (PB-002) | Haiku + Sonnet on decision screens | 23.7 | 223 | $0.75 | $0.0034 | $0.032 | first netrun, fight won, Firmware pick |
| motion (PB-003) | v2 + 23 live motion judgements | 17.5 | 192 | $0.66 | — | $0.038 | 4 fights, operative died at a Server Rack |

v2 against the agent: **~10.6× cheaper per input, ~7.8× per minute**, with similar progress and
similar findings (5 bugs and 5 confusion entries vs 3 and 3). Agent cost is the API-equivalent
of its transcript (`tools/playtest/bench_transcript.py`).

Batch judging (`judge_batch.py`, 50 %):

| Batch | Play | Judge | Judged |
|---|---|---|---|
| PB-002 (v2 session) | $0.75 live | $0.25 | 23 screens audited, lessons, report, playbook merge |
| PB-003 (motion, judged live) | $0.66 live | $0.24 | 21 screens, lessons, report, merge |
| PB-004 (motion, `--defer`, 15 min) | $0.33 | $0.33 | 29 motion sheets ($0.0033 each vs $0.0066 live), 18 screens, lessons, report, merge |

The screen audit is thorough but loud (~8 issues per screen, ~20 % blocker/major; the same menu
issue repeats on near-identical screens): read `audit.md` top-down and stop at the polish rows.

## 9. Streamlining: spend the budget on decisions (designer ruling 2026-10-12)

PB-010 lost roughly 40–50 % of play to menus, setup, the Site hunt and stuck screens (one expert
spent $14 on the New Campaign page). Testers now skip what they are not there to test:

| Piece | What it does |
|---|---|
| **Checked routes** (`tools/playtest/routes.py`, `routes/<build8>/*.json`) | Recorded inputs with a checkpoint frame per step, compared by pixels (no model call), optionally on a static region (`--region`) where the background animates. A mismatch stops the route and hands the tester the screen with "the route broke here" (a sign the UI changed). Recorded per build: `new_campaign` (title → HQ, city seed 1), `to_netrun` (→ the first netrun map), `continue` (title → CONTINUE). Record: `rec-start`, `rec <action>`, `rec-fix --region`, `rec-end`; check: `test`. |
| **Save library** (`tools/playtest/streamline.py`, `.playtest_saves/<build8>/`) | Saves collected from testers' private copies on every HQ arrival and the first raid setup (and `saves harvest --batch` from finished sessions). `--start-save heat>=25` installs one and the `continue` route loads it. The picker skips dying campaigns (home under half, crew wiped) and prefers the Heat closest to the floor. |
| **Watchdog** | Levels: a hint after 5 min on navigation screens or 15 min without a fight / reward / map move; a forced stronger look 3–5 min later; then a restart + Continue (or the start route), twice at most, then the session ends "blocked: …". A setup cap (10 min to the first fight) applies to testers that start on a route. |
| **Shared blockers** (`<batch>/blockers.jsonl`) | Every watchdog obstacle, and how a tester got past it, is shown to the other testers of the batch: they note "seen" and move on. |
| **Coverage plan** (`run_batch.py`) | Novices and the opening focuses (onboarding, UI flow, readability, story) play from the title; raids / economy / campaign focuses start from a Heat ≥ 25 save; everyone else starts at the first netrun. Someone always plays the opening. |
| **Escalation throttle** | A non-combat decision screen goes to the stronger model when it is new (or every 4 steps), not on every browsing step. Combat turn starts no longer do by default (`--combat-escalation` restores it, with the alignment plan required in the answer). |
| **Batch-wide audit dedupe** | A screen already audited for one tester of the batch is not audited again; at most 25 per tester. |

PB-012 (3 testers, 30 min): the route tester reached the netrun map in 0.6 min (PB-010: 10–25 min,
one never), the save tester loaded a Heat 70 campaign in 0.3 min. Screen testers still report
**0 Perfects** in every fight, coached or not, while the state tester (§10) picks PERFECT landings
from its menu: the screen may not make a Perfect legible (see §11).

## 10. State tester: decisions from exact menus (designer ruling 2026-10-12)

For balance and difficulty, not for clarity: `tools/agent/agent_bridge.gd` runs a campaign headless
(`AgentSimulator` = `CampaignSimulator` with its decisions handed out through request/response files),
and `tools/playtest/state_agent.py` answers with an LLM in a persona's style, with a one-line reason
per pick. Menus: whole-turn combat plans from a beam search over the preview (cards and nudges within
RAM, each with damage dealt / taken, kills, RAM and where every pointer lands: PERFECT / GOOD / WEAK),
map nodes with Heat, rewards (Firmware per empty slot), events with costs, launches, raid placements
with their exact projected outcome. Option 0 is always the built-in policy, so `--builtin all` is the
free baseline (greedy `CombatBot`). Shops and HQ upkeep are decisions too (kinds `shop` and `hq`, the v2 sinks).

```bash
python tools/playtest/state_agent.py --name SA-001 --seeds 1000-1004 --tier intermediate --persona strategist --budget 10
python tools/playtest/state_agent.py --name SA-000 --seeds 1000-1004 --builtin all          # free baseline
```
Tiers: novice = Haiku everywhere; intermediate = Haiku in combat, nodes and events, Sonnet on rewards,
launches and raids; expert = Sonnet everywhere. First runs: 2 netruns, ~70 decisions, $0.09; a full
campaign is ~$2–3 at intermediate. Baseline SA-000 (greedy bot, ICE 0, 60-run cap, seeds 1000-1004): no
seed won; 17-19 deaths each, Heat peak 100 on every seed. Output: `.playtest_sessions/state/<name>/<seed>/` (report,
decisions with reasons) and `docs/playtest/claude/state/<name>.md`.

## 10b. Boss save (V4)

A save at the Genome Core breach, for a human (or a tester) who wants the boss without 25 runs of
set-up. `tools/agent/make_boss_save.gd` plays a campaign with the HeuristicStrategist (same as
`state_agent.py --strategist heuristic`) and stops at the first moment it would launch the breach
(3 Exploits, crew ready), then writes that campaign through `SaveService.save_dict` (the layout
`RunManager.autosave()` uses, so the title's CONTINUE / slot list loads it) as `campaign_<slot>.json`
plus a `profile.json` (which also lists the slot), and prints one summary line (seed, run, Heat, crew
with Rank and HP, deck, Firmware, Daemons, Schematics). Exit 1 if no breach within 60 runs.

```bash
godot --headless --path . -s tools/agent/make_boss_save.gd -- seed=1002 out=<abs dir> [slot=1]
python tools/agent/make_boss_saves.py --seeds 1002,1017,1018      # into .playtest_saves/boss/<seed>/ + meta.json (label boss)
python tools/playtest/streamline.py saves list --build boss       # the library
```
Play one: copy a seed's `campaign_1.json` and `profile.json` into the game's `saves/` folder (back up
the old ones), then CONTINUE. Test: `tests/unit/test_boss_save_writer.gd` (round trip on a one-run
fixture; the 60-run play is not in the suite).

## 11. Next: decision parity, visual vs headless (designer idea 2026-10-12)

Once both testers perform well: rebuild a screen tester's fights from its combat replays
(`saves/replays`, seed + actions) headless, ask the state tester what it would do at the same turn,
and turn every disagreement into a single-turn visual probe ("what on screen would have led you to
the other plan?"). The output is a list of visual changes that would let a player make the decision
the numbers support: developer-facing findings with the exact turn and screenshot.

## 12. At every User-Ready Gate (designer rulings 2026-10-12; cost review PLAYTEST_COST_REVIEW.md)

```bash
python tools/playtest/gate.py --gate PT-014 --profile combat --compare <previous screen batch>
python tools/playtest/gate.py --gate PT-014 --profile city --dry-run      # the plan and the $ caps; no API calls
```
`--profile` picks the tester mix, start points, caps and skips by **wave type**. No profile = `milestone`.
Defaults: no expert at an ordinary gate (the state sweep and the replay audit measure expert play exactly);
no motion tester in any profile (motion is held until the animation pass resumes); screen testers do not
escalate on combat; every tester starts from a route or save at the changed area (`--at route:to_netrun`
by default; `--at title`, `--at save:heat>=25`) except novices on onboarding / city clarity, who start at
the title; the screen audit judges only changed screens.

| Profile | Testers (box, cap) | Start | State sweep | Also | Typical $ | Worst case $ |
|---|---|---|---|---|---|---|
| `flow` | 2 novice (40 min, $1), 1 intermediate (60, $2) | `--at` | sweep, free with the heuristic | | 2.8 (`--llm-sweep`: +9.4) | 5.8 (llm: +12) |
| `combat` | 2 novice, 1 intermediate, 1 `keyboard_only` | `--at` | none | decision parity on the first intermediate session (skipped when 0 turns pair); the Perfect quiz is a separate on-demand probe | 4.4 | 10.2 |
| `access` | 1 novice + 1 `keyboard_only`, both focus readability (text 2.0, reduce effects, high contrast) | `--at` | none | | 2.3 | 4.4 |
| `city` | 3 novice (title), 1 intermediate `explorer` | novices title, explorer `--at` | none | | 3.3 | 7.2 |
| `balance` | 1 expert (30 min, $3) | save `heat>=25` | 20 seeds, 2-turn lookahead once the strategist supports it | | 3.2 heuristic (llm: +9.4) | 4.0 (llm: +12) |
| `milestone` | 2 novice (title), 2 intermediate, 1 expert (120 min, $8) | expert save `heat>=25` | the free heuristic sweep (20 seeds); LLM calibration sweep (5 seeds, $12 cap) only with `--llm-sweep` | | 10.5 (`--llm-sweep`: +9.4) | 16.6 (llm: +12) |

The state sweep is the free heuristic strategist (`state_agent.py --strategist heuristic`, $0, any number of
seeds) in every profile that has one. The LLM sweep is **opt-in in every profile, the milestone included**:
add `--llm-sweep` (designer ruling 4, 2026-10-13); it is always the 5-seed calibration (about $9.4, $12 cap) and
runs in addition to the heuristic sweep. `gate.py --dry-run --profile X [--llm-sweep]` prints the exact table
for a profile with its current options.
for a profile with its current options.

1. **Build and routes:** the build copy is pointed at main and every recorded route is replayed on a
   fresh copy. A broken route means that screen changed: re-record it (§9) and note it in the gate
   report; until then testers start from the title.
2. **State sweep** (profiles that have one): win rate, deaths, Heat, raids and the reasons behind picks.
3. **Screen batch:** the profile's mix with `caps + judge reserve` as its budget, judged in batch,
   `_FINDINGS.md` compared with the previous batch. Combat skill comes from the **replay audit** (every
   fight rebuilt from the game's combat replays: was a Perfect reachable, did the tester land it, damage vs
   the best plan), not from the testers' own counts.
4. **Decision parity** (`combat` profile): pairs the screen tester's turns with the replays' turns by
   order, replay end time and the on-screen TURN header, and exits without spending when 0 turns pair.
Output: `docs/playtest/claude/gates/<gate>.md`. The findings feed doc 04 section 3 (bugs and clarity ->
slice items, balance and design -> checkpoint questions); the next gate's batch shows what landed.

Cost accounting: `run_batch.py` counts the judge's cost once (the testers' spend excludes `judge/cost.json`,
the judge's is added once at the end); the budget check no longer includes it a second time.

First audit (PB-010, 574 turns): a Perfect was reachable on 93–100 % of turns; testers landed one on
~20 %, the same as taking no action; the best plan takes ~0.8 damage per turn vs the testers' ~3.5.

## 13. Scripted steps (batch-judged)

For a playtest plan's step table (PT-003 first) a script, not a tester, drives the game, and the Batch API judges the pictures:
1. `python tools/run_windowed.py --log <file> -- res://tools/playtest/steps/pt003_steps.tscn -- --out=<abs>/.playtest_sessions/PT003-steps`
   (one windowed run; `--only=2,3` re-runs steps and merges them into `steps.json`). Per step: screenshots or frame strips,
   the action, the adjusted PASS sentence and machine facts read from the game. Steps it cannot drive are marked SKIP, never faked.
2. `python tools/playtest/steps_judge.py run` (`estimate` prints the cost first; hard cap `--max-usd 2`). One batch request per step
   (haiku vision), JSON verdict PASS / FAIL / PARTIAL, then `docs/playtest/claude/steps/PT-003_steps.md` with the PT feedback block.
   `report` re-ingests the stored results without an API call.
The judge's verdict is evidence; motion steps need the designer's eyes. No unit tests (tools, rule 6).

## 14. Game v2 (Shifting Waves, Tide raids): `--game v2` (port slice S8)

The tooling targets two games. **`main` is the default and unchanged**; `--game v2` (on `roll_testers.py`, `run_batch.py`,
`harness.py`) switches one batch to the v2 build. `tools/playtest/games.py` holds the profile; the batch's game is written to
`batch.json`, so `run_batch.py --resume` and the harness follow it. Nothing else changes: same black-box rule (testers never read
code or docs), same tiers, escalation, budget and judging.

**Launch a v2 batch** (the build is the `game-v2` branch; the title starts a v2 campaign only once S7's campaign path is in):

```
python tools/playtest/run_batch.py --batch PB-V2-001 --game v2 --build game-v2 --mix novice=2,intermediate=2 --budget 20
python tools/playtest/run_batch.py --batch PB-V2-001 --resume          # follows the game in batch.json
python tools/playtest/roll_testers.py --batch PB-V2-001 --game v2 --build game-v2 --count 2    # the agent path (§4)
```

What `--game v2` changes:

| Part | v2 |
|---|---|
| Roster (`personas.json` `games.v2`) | tier coaching rewritten (read the rings and the printed steps, SET, Trigger, rewind with Z; no wheels) and no wheel close-ups; focus `wheel_combat` is replaced by `waves_combat`; `raids` and `campaign_layer` are reworded (Tide raid, HQ step); the UNDO quirks say Z / rewind |
| Brief | build line `game-v2 @ sha`; one line naming what the screen shows (Waves, tower, slice, ring, Trigger, SET, Adjuster, RAM, Heat, Tide raid, sentry, HOLD, SHIFT, JAM, DOSE, INFECTED, Bug card, Mainframe, Server Rack, REST, jack out): names only, no rules |
| Report template | `templates/CLAUDE_PLAYTEST_FEEDBACK_V2.md` (the checklist below; the SUMMARY keys are unchanged, so `aggregate.py` reads both) |
| Harness rules | no SEND IT wording; the fight keys are given (below); the shared playbook is not loaded (it was learned on the wheel game; v2 fills its own later); fight lines read `FIGHT won|lost turns=N hp_lost=N` (no Perfects, PF1) |
| Routes | `v2_` names, build-independent keyboard routes in `routes/_keys/` (below) |
| Replay audit, state tester | wheel only (the Perfect probe is removed, PF1); not run for v2 (the v2 bot netrun is `WavesBot` in the GUT suite) |

**Fight keys (GDD 9.5):** 1-9 pick a card, Tab and Shift+Tab cycle targets, Enter plays, Space ends the turn, Z undoes one play,
Shift+Z or Backspace rewinds the turn, Esc disarms. **No key yet:** the SET step buttons and tapping a slice to soak (mouse only);
dialogs take Tab or the arrows, Enter and Esc. A `keyboard_only` tester lists every action without a key.

**Routes** (`tools/playtest/routes/_keys/`, found by name for any build, no checkpoint frames, so the art never breaks them):
`v2_new_campaign` (title, new v2 Solace campaign, HQ), `v2_to_netrun` (adds the jack-in: the route window), `v2_continue`.
Their coordinates are the main build's title / setup / HQ positions and are **provisional until S7 lands the v2 campaign path**;
re-check with `python tools/playtest/routes.py test --name v2_to_netrun` and fix the JSON by hand. From the route window on a tester
plays: route window (Adjuster flags, final Rack danger label), Waves fights, REST, Mainframe, final Rack, jack out, the story raid
after netrun 1 (PLAN: place sentries; RESPONSE: HOLD / SHIFT / JAM; resolve), the HQ step (repair, CLEAN, COOL, recruit, install,
station), the next launch. The raid and HQ steps wait for S7.

**Scripted steps:** `tools/playtest/steps/v2_steps.tscn` (same shape as §13; headless it writes facts only, windowed it adds shots):
`godot --headless --path . res://tools/playtest/steps/v2_steps.tscn -- --out=<abs dir>` runs N1 route window, N2 first Waves fight,
N3 a card by keys (1, Tab, Enter), N4 rewind and end turn, N5 the fight out with the bot. H1 (HQ), R1 (raid) and H2 (HQ step) are
SKIP until S7 (then set `WAIT_FOR_S7` false and fill them in).

**v2 checklist (what the report template asks):** Waves fights (board readable, preview equals result, rewind and SET feel safe,
brace and soak, the Adjuster's lash, stars and the lineup strip); Tide raids (PLAN, RESPONSE HOLD / SHIFT / JAM, resolve, outcome
tier HOLDS / SITES LOST / DAMAGED / BREACHED, why a Site went DOWN or TAKEN); INFECTED, DOSE and Bug cards (where one came from,
what a DOSE does, what a Bug cost); the HQ step; Heat; actions with no key.

**Persona notes for v2:** `optimizer` checks the end-turn preview against what landed; `keyboard_only` lists SET, soak and raid
placement if they have no key; `story_fan` and the `story_world` focus read the Solace and Tide text; `casual_evening` and
`genre_newcomer` report which of the names above they never understood. Novices get no coaching and no playbook.
