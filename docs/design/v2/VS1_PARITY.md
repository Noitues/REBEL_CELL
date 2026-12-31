# VS1 step 0: rules parity, port against the browser prototype (2026-11-29)

Read-only inventory (one Explore agent). Port = branch `port-campaign-b` (the truth). Prototype =
`tools/proto_web/campaign_auto.html` on `game-v2`, build v50-1. The prototype has none of the five headline rules.

| Rule (port) | Port location | Prototype | What the bench mis-measures | Size to add |
|---|---|---|---|---|
| PRP2: every own wedge acts once per END TURN; a pointed wedge acts `pointed_acts` (2) times, two full activations | DECISIONS 17002-17008; `b_pointer_config.tres` | Missing: `firePointers` fires only a pointed segment, once | Every fight number (port bot: 47 -> 53 wins of 63, 18% fewer turns) | S-M |
| CB28: the draw reshuffles the discard in every phase | DECISIONS 16453 | Missing: mid-turn draws never reshuffle | Fights | S |
| RW17: no credits for over-cap segments | DECISIONS 16641 | Still pays them | Campaign economy | S |
| PTU1: no free mainframe move; the stash gives one free UPGRADE | DECISIONS 16719 | Old rule | Campaign | S |
| PNB1: branching street, 3 start rooms, 1-2 non-crossing links | DECISIONS 16803; `street_branch.tres` | Old `streetGen` | Campaign route choice | S-M |
| PRS1: start = pick 1 of 3 class + implant pairs; recruit only via the netrun-complete reward | DECISIONS 16956-16963; `b_start_config.tres` | Missing (two-class start, map recruit) | Campaign start, economy, crew growth | M |
| PRS2: operative always offered; roster 6 / active 4 with a bench; sell = recruit x 50% + 3 per level; raid bots fill empty active places, no traits | DECISIONS 17010-17025; `b_start_config.tres` | Missing (`crewPlaces` 4 only, short-handed crews) | Campaign crew size, credits, loss rate | M |
| Raid bots (ruling 2026-11-24): placeholders `bot_count 2, bot_level 1, bot_class GUNNER, bot_weapons [PISTOL], bot_weapon_star 1` | `b_start_config.tres` | No raid bot | Raid held % with a short crew | S-M |
| PCW1: /root = HQ integrity as wedges; 6 doctrine slots, 6 milestones of 3 picks; six doctrine effects; BENCH talents | DECISIONS 17603-17707; `b_cell_config.tres`, `content/cell_doctrine/` | Missing (`hqHp` is a number; "doctrine" in the page is the corp's) | Campaign HQ damage and repair, boss integrity, bench XP | M-L |
| PTT2a/b: talent sticker wheel (lv 2 signature, lv 3-5 sheets of 1 MAJOR + 2 MINOR, tag boosts, chain +1 damage) | DECISIONS 17836-17902; `b_talent_wheel_config.tres`, `content/talent_wheel/` | Missing (flat 1-of-3 talent list) | Raid power per level (180 reference crews), level-up value | L |
| Raid grids from the real city (RR1, RS1b, RC1, RB2) | DECISIONS 14207, 14485, 15360, 15756 | Own layouts | Free cells per stop (port: median 5, min 1) | L: bench in the port instead |
| Save format 7; real-street netrun | DECISIONS 17889; view only | n/a | none | none |

## Bench tables: still valid for the port?
- **Fights:** no (PRP2, CB28).
- **Raid site / spread / role / route:** valid for the raid rules on the prototype's own layouts; not for the port's
  city grids, the talent wheel's crew power, or the HARDLINE doctrine.
- **Campaign:** no (PRS1, PRS2, PCW1, PTT2, PRP2, RW17, PTU1, PNB1, bots).

## Port headless tools (no bench suite like `bench.js`)
- `tools/b_capture/prp2_bot_turns.gd`: flow bot over the 63 fixture fights, won and turns (`--legacy` = old pointer rule).
- `tools/raid/rb1_free_cells.tscn`: free cells per raid stop over campaign seeds.
- `tests/helpers/b_flow_driver.gd`: no-LLM move policy (fights: best END TURN forecast; rewards: first pick).
- Nothing measures raid held % or campaign win / loss rate in the port.

## Not verified
The `content/talent_wheel/*.tres` files and DESIGNER_PT_2026-11-24.md were read only through DECISIONS quotes; 11-17 to
11-20 entries outside raid / combat were not read; whether `creditsOverCap` and the free mainframe move are levers in the
prototype; the port's own copy of `campaign_auto.html` differs from this one and was not diffed.
