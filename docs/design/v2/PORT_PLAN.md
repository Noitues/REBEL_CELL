# REBEL_CELL game v2: port plan (design docs and sims to Godot 4.7 / GDScript, branch `game-v2`)

> **SUPERSEDED (G5c, 2026-11-21) by `docs/design/campaign_b/PORT_SPEC.md`.** Its decisions 1 and 2 are kept there; decision 4
> is replaced by PORT_SPEC section 5.1. This plan ported Shifting Waves and the Infected Tide, which Campaign B replaced.

Designer 2026-10-29: port to a playable prototype after M9 and critic round 8. Plan written by a planning agent
(read-only) and saved by the coordinator.

## 0. What is there today, and the decisions the plan rests on
- **No Shifting Waves code exists.** `scripts/` has no Waves classes. About 47 files under scripts/ and 272 under
  scripts/tests/tools use the wheel (`CombatResolver`, `CombatSession`, `CombatState`, `WheelState`).
  `NetrunSession._start_combat` and `_combat_from` (netrun_session.gd:877-951) build a wheel `CombatSession`.
- **The raid code is still v1.**
  - `SolaceTideRules` still has REDEPLOY, DEPLOY, SACRIFICE, JAM_B and DIVERT.
  - The config has no `tide_raid_heat_step`, and still holds REST 35, Cycles 10:1, Elite Heat 1, hand 4, and the
    old Bloom keys.
  - These are the GDD §13.12 port items.
- **Decision 1: build Waves next to the wheel, then swap.** New `waves_*` classes sit beside the wheel, and
  NetrunSession gets one fight seam. The wheel is deleted in its own late slice (S10). This keeps the suite green.
- **Decision 2: one source of numbers.** Every Waves number lives in `WavesConfigData`
  (`content/config/waves_config.tres`). Units, cards and slices are small read-only `.tres` files. Schema changes go
  into DECISIONS and `tools/schema_smoke_checks.gd`.
- **Decision 3: port only the adopted rules.**
  - E12 `trig2,set`.
  - Router climax 2 units, width 3.
  - The M7 Trigger reach: ring +2, plus ring +1 while the Adjuster is on the board.
  - Every other sim knob is left out.
- **Decision 4: parity goldens, because the RNGs differ.**
  - The deterministic part (everything between two draws) is checked against the sim on exported board states.
  - The random part (lineup and draw) is checked by Godot-side replays and distribution bands.
- **Name map, sim → GDD:**

  | Sim name | GDD name |
  |---|---|
  | Jammer | Glitch |
  | jam | glitched |
  | shield (unit) | barrier |
  | Ring | Halo |
  | Firewall | Scorch |
  | Adjuster strike | lash |
  | wheel | tower |
  | node K | layer-4 Rack |
  | node R | final Rack |

- **Parts marked [after M9].** These rules are still changing, and the port keeps them as content or config:
  - the raid home guard;
  - the Elite / Rack card dealt into the next raid hand;
  - SPREAD;
  - the clean threshold;
  - the home-hit and Rack retune;
  - the rank-up choice and wounds;
  - node raid effects;
  - Hold folded into SET;
  - one jack-out point;
  - star reward weights.

## 1. Slices, in dependency order
Sizes are GDScript lines plus tests: S < 300, M 300-800, L 800-1600, XL > 1600.

### S0: sim golden exporter (parallel with S1)
- **What it is:** `docs/design/v2/waves_port/export_goldens.py`, run by path. It imports `waves_e12b/sim.py` with
  the adopted knobs, plus the M7 Adjuster reach. The M7 sim, `E_TADJ`, is in `D:/rc_tmp/combat_concepts/D4_M7/t/`;
  copy it into the repo first.
- **Output:** about 300 fixtures in `tests/fixtures/waves_golden/`. Each holds a pre-state, one action or END TURN
  option, and the post-state with its event log. They cover every card, every step, ward, armor, barrier, Worm wear,
  Glitch, growth, the Halo, the Adjuster, Brace, soak and the refund.
- **Acceptance:** the sim's `--selftest` passes first, and the fixtures are byte-stable. Size S.

### S1: Waves core (the critical path)
- **Data** (`scripts/data/`): `waves_config_data.gd`, `waves_unit_data.gd`, `waves_card_data.gd`,
  `waves_slice_data.gd`.
- **Content:**
  - `content/config/waves_config.tres`;
  - units (packet, worm, glitch, payload, halo, adjuster);
  - the 11 cards;
  - 4 slices;
  - `content/classes/breaker_v2.tres`.
- **State:** `scripts/state/waves_state.gd`, with `duplicate_state`, `to_dict` / `from_dict` and `state_hash`.
- **Core:** `waves_geometry`, `waves_damage` (armor → ward → barrier → HP), `waves_resolver` (`apply` and
  `end_turn` with the 8 §2.2 steps), `waves_lineup`, `waves_forecast`, `waves_session` (draw checkpoint, rewind,
  previews, END TURN options of soak × set, stars), `waves_action`.
- **Tests:**
  - golden parity;
  - turn order;
  - cards;
  - Trigger reach;
  - preview == resolve (60 seeds);
  - rewind never crosses the draw;
  - seeded replay;
  - SET step;
  - lineup;
  - the Adjuster.
- **Acceptance:** parity is 100 % green, there are no literals in core, RNG comes only from parameters, and there are
  no Node dependencies.
- **Size:** XL, split in two:
  - **S1a:** geometry, damage, `end_turn`, lineup, state and data.
  - **S1b:** cards, Trigger, session, forecast and stars, started after S1a's API is frozen. S1b exposes named build
    hook points but ships no chips.

### S2: Waves lab scene, the first playable fight (needs S1)
- **Files:**
  - `tools/design_lab/waves_lab.tscn/.gd`, with seed, node kind, tier, run HP and restart;
  - `scripts/ui/waves/waves_spinner.gd`, which draws everything on the wheel (Display A units, landing arcs, the
    Trigger path, Scorch, the Adjuster);
  - the step strip with the SET dial;
  - the lineup strip;
  - hand, HUD and the fight controller (Signal Up, Call Down).
- **Look:** existing wheel kit and glyph assets, read-only, plus a `waves_look.tres` hook for the art-pass session.
- **Input (§9.5):** Space, Z, number keys, Tab, hover and right-click.
- **Tests:** one flow test.
- **Acceptance:** a full Router, Elite and Rack can be played in the lab. Windowed checks only through
  `run_windowed.py`. Size L.

### S3: Waves bots (needs S1)
- **What it is:** `scripts/core/waves_bot.gd`, ported from `fast.py`: greedy, lookahead-2 with hidden sectors guessed,
  and novice.
- **Tests:** bot replay, and HP-loss bands against GDD §2.10, which checks across RNGs that the port matches the sim.
- **Feeds:** the lab's BEST LINE, and S7 / campaign_simulator. Size M.

### S4: tier content and reward slices (needs S1)
- **Content:**
  - T2-T4 rows from §11.5;
  - Adjuster HP 12 at T3 / T4;
  - the breach wave shape;
  - BULWARK, THORN and RAILGUN;
  - the Bug card.
- **Tests:** tiers, reward slices and the Bug card. Size S-M.

### C1: v2 config numbers (the only slice that writes campaign_config; before S5 and S6)
- **Values:**
  - REST 30;
  - Cycles 40:1;
  - Racks 16/28/47/80;
  - Elite Heat 2;
  - Rack Heat at the final Rack only;
  - COOL −10;
  - the Bloom numbers, with no INFECTED nudge;
  - hand 5;
  - home hit 5/10/13/29/35.
- **New keys:**
  - `tide_raid_heat_step` 13;
  - backstop 5;
  - `major_rearm_drop` 10;
  - `bug_cap` 2;
  - `raid_hand_infected_cap` 2;
  - `jack_out_layers`;
  - the Adjuster share by band;
  - `run_hp` 30.
- **Text:** fix the `ht_50` / `ht_75` texts.
- **Tests:** update the tests that pin old values, and add the keys to schema_smoke. One DECISIONS entry. Size S.

### S5: netrun on Waves (needs S1, S4, C1)
- **Files:**
  - `netrun_session.gd`: the `combat_model` seam, with HP and stars read back;
  - map generation: the Adjuster flag per Router, the final Rack printed with a danger label, and the layer-4 Rack
    using the Elite lineup;
  - `bloom_rules`: the turn pace;
  - run and operative state: run HP 30;
  - `run_manager` routing to `waves_scene.tscn`;
  - the netrun UI: flag, label and jack-out prompt;
  - `save_service`: the checkpoint.
- **Rewards:** Cycles, the 3-card offer, challenges, MEND, the asset drop, and the chip-or-card offer.
- **Shops:** Waves-shaped stock.
- **Tests:**
  - the seam;
  - the HP carry;
  - the Adjuster flag;
  - jack out;
  - Bloom pace;
  - save / resume;
  - Bug cards;
  - one flow test.
- **Acceptance:** a full T1 netrun is playable and reproducible from its seed. Size L.

### S6: campaign and raid rules, the stable subset (needs C1; files separate from S5)
- **Files:** `heat_rules.gd` (raids by Heat gained plus the backstop, MAJOR re-arm, one band table) and
  `solace_tide_rules` / `campaign` / `state`.
- **Rules:**
  - responses HOLD / SHIFT / JAM;
  - the fall rule;
  - clean defense with −5 Heat;
  - the 2-INFECTED hand cap;
  - CITY LOST with DOSE counted as healthy;
  - one DOSE object;
  - the cadence tag;
  - Bugs named after their Sites;
  - death Heat.
- **Goldens:** re-export them from `campaign_m8` / `campaign_m7` raid.py.
- **Tests:**
  - updated tide golden and forecast == play;
  - raid cadence;
  - re-arm;
  - responses;
  - fall rule;
  - DOSE.
- Size L.

### S7: HQ loop v2 (needs S5, S6)
- **Scope:** HQ and raid flow glue, and a v2 Solace new-campaign path (2 Breakers, 20 Schematics, home 50).
- **HQ step:** repair, CLEAN, COOL, recruit, install, station.
- **Tests:** a seeded HQ → netrun → raid → HQ ×2 integration test with bot fights, plus one HQ flow test. Size M.

### S8: playtest tooling for v2 (needs S2, S5)
- **What it is:** a v2 route and steps in `tools/playtest/`, a checklist, persona notes, and the brief vocabulary in
  `docs/process/05`. Size S.

### Milestone V1: the playable vertical (S1-S8 merged)
- **The loop:**
  1. Title → New campaign (Solace, Breaker) → HQ.
  2. One T1 netrun: 7 layers, Waves fights, Adjuster flags, REST, Mainframe, final Rack, jack out.
  3. Close.
  4. One Tide raid.
  5. HQ step → next launch.
- **First raid for testers:** it needs a trigger. Open question: a story raid after netrun 1 from config, or a lab
  "queue raid" switch.
- **Gate:**
  - the full suite once;
  - smoke and validate;
  - windowed checks through `run_windowed.py`;
  - a human playtest list;
  - a Claude playtester batch;
  - a critic pass.
- **Acceptance:**
  - seed-reproducible;
  - preview == result everywhere;
  - no wheel screen reachable;
  - a Claude playtester completes the loop black-box in at least 1 of 3 personas.

### S9: [after M9] raid, rank and node rules
- **Raid:**
  - home guard and ROUTE type print;
  - Elite / Rack card into the next raid;
  - SPREAD;
  - the clean / home-hit / Rack retune.
- **Rank:**
  - the rank-up choice;
  - wounds.
- **Nodes:**
  - raid effects;
  - node upgrades.
- **Combat:**
  - Hold → SET;
  - the jack-out point;
  - star weights.
- **Files:** the S6 files plus `rank_reward_data.gd`, operative state, network node data, content and config.
- **Tests:** goldens from M9's sim. Size M-L.

### S10: retire the wheel (after V1 is accepted; runs alone)
- **Scope:** delete the wheel resolver, session, state, effects, bot, UI and content, plus their tests and manifest
  entries. Rewire `campaign_simulator` and `demo_setup`.
- **Tests:** suite integrity, and the full suite once. Size L.

### Parked until the enemy design pass
- Firmware chips and Daemons on Waves hooks.
- MIRROR / BUFFER.
- The Genome Core breach ladder (needs S9).
- The Virus 9-layer run.
- Other classes and corporations.

## 2. What can run in parallel
| Wave | Slices | Why there are no conflicts |
|---|---|---|
| A | S0 ∥ S1a | exporter and fixtures vs core |
| B | S1b ∥ C1 | Waves core vs campaign_config |
| C | S2 ∥ S3 ∥ S4 ∥ S6 | ui/waves vs bot vs content/waves vs tide and heat |
| D | S5 ∥ S8 | netrun, map and save vs tools/playtest |
| E | S7, then the V1 gate | HQ glue |
| F | S9 (when M9 lands), then S10 | S9 touches the S6 files; S10 runs alone |

Hotspots:
- Only C1 writes campaign_config (S9 later).
- Only S5 writes `netrun_session.gd`.
- `tests/test_manifest.json` is merged one branch at a time.

## 3. Rules every slice brief repeats
- **Core:** RefCounted classes under `scripts/core/`, with RNG passed in from the `combat` / `map` / `raids`
  streams. Loaded Resources are never modified, and there are no literals in core.
- **Ties:** broken by content id, then node id.
- **Tests:** preview == resolve, rewind never crosses the draw, and seeded replays match.
- **Python:** a `.py` file run by path, never reading stdin.
- **Godot:** windowed only through `run_windowed.py`.
- **Temp files:** under D:/rc_tmp.
- **Art:** placeholders plus theme hooks for the art-pass session.

## Critical files
- `docs/design/v2/waves_e12b/sim.py`: the Waves reference (`apply`, `end_turn`, `do_trigger`, `start_turn`,
  `gen_lineup`; Trigger reach near line 547).
- `scripts/core/netrun_session.gd`: the fight seam, lines 877-1107.
- `scripts/core/solace_tide_rules.gd`: the raid rules.
- `content/config/campaign_config.tres` and `scripts/data/campaign_config_data.gd`.
- `docs/design/v2/campaign_m8/campaign.py` and `campaign_m7/raid.py`: goldens for S6 and S9.
