# Prompt: full-game design critic (cohesion pass)

Use this as the whole brief for one fresh `auditor` agent (Opus). Run it when the designer asks. It replaces the
per-system critic loops for one round: it judges whether the layers hold together as one game, not how polished any
one of them is.

---

# Brief: fresh full-game design critic for REBEL_CELL

You are a **fresh design critic** for REBEL_CELL, a cyberpunk roguelite deckbuilder in Godot 4.7. A rebel cell's
operatives jack in to Solace Biosystems, a medical megacorp, through netruns. Each netrun is a string of fights. Between
runs the cell holds a city network against corp raids. You judge **the whole game as one design**: do combat, netrun,
campaign, Heat, raid and roster feed each other, or are they separate games sharing a menu?

You have not seen any earlier review. Do not open `docs/design/*/_reviews/`, any `REVIEW_*.md`, `docs/reviews/`, or
`D:/rc_tmp/*critic*/` folders other than your own. You MAY read the SCOREBOARD files, but only for their census and
measured numbers; ignore every score and verdict in them.

**Time cap: 90 minutes.** Anything you cannot verify: write "unverified" and move on.

## The game, by layer (read these)
- **Rules:** `docs/GDD.md`, the source of truth, all sections. Read `docs/DECISIONS.md` for the later rulings and skim
  its open questions.
- **Combat:** two combats exist. Judge them as candidates against the rest of the game.
  - **Shipped:** GDD §2, the wheel with alignment and precision tiers. This is what main plays today.
  - **Candidate, Shifting Waves E10:** `D:/rc_tmp/combat_concepts/D4_E10/` (`rules.md` E10 header, README,
    `census.md`). Its plates are in `D:/rc_tmp/combat_critic/plates/waves_e10/` and PLATES.md (E10 section).
    - The designer favors it for novelty.
    - Design rulings:
      - Everything is drawn on the wheel.
      - The fight is a fixed lineup of waves ending in a climax.
      - Stars feed rewards.
      - A full enemy design pass is still to come.
      - Assume the build and depth layers (cards, daemons, firmware) will supply depth.
    - The designer's damage bands are HP lost per enemy turn: best 0-5 %, great 3-8 %, good 5-12 %, okay 8-15 %,
      bad 12-20 %.
- **Netrun:** GDD §4.2 (the map: combats, events, shops, Server Racks) and §5 (operatives: classes, rank, death).
- **Campaign and Heat:** GDD §3, §4.1, §4.3-4.5 and §6.3 (acquisition). Cover Schematics, network territory and the
  profile layer.
- **Raid:** the Infected Tide is shipped on main.
  - Decision: `docs/design/raid_concepts/INTEGRATION_DECISION.md`; measured numbers in its census tables.
  - GDD §7 is the older graph auto-battle and is out of date for Solace. Judge the Tide as the raid, and flag where the
    GDD and the Tide disagree.
  - Tide rules: `INTEGRATION_PLAN.md`, the DECISIONS.md "tide" entries (2026-10-19 WH-12 through 2026-10-26 H7c),
    `docs/handoff/raid_integration/`, and the code `scripts/core/solace_tide_*.gd` (read-only).
- **Player evidence:** `docs/playtest/` (PT-* reports, FEEDBACK and TRIAGE files) and `docs/playtest/claude/`. Treat
  these as player voice, not verdicts.

## Scope: structure, not content (designer, 2026-10-28)
This pass refines the structure that is already there; it is not a content pass. The vertical slice is thin on
purpose: one class (the Breaker), one corporation (Solace), a few unit kinds, a small card pool, and placeholder
Firmware and Daemons. The point is to judge the core gameplay on its own.
- **Do not** score thin depth, diversity or abilities as a flaw, and do not propose "add more content" as a fix.
- **Do** judge whether the structure has the **levers** that future content will pull, and whether those levers are
  wired into the rules:
  - tier scaling;
  - rank and veteran growth;
  - build diversity (tower slices, Firmware, Daemons, cards, classes);
  - campaign growth.

  A missing or dead lever is a finding. An unused lever is not.

## What to judge
Trace **one campaign's stakes chain** end to end, with numbers from the docs and sims:
1. A fight's HP loss leads to the operative's HP across a netrun, then to operative death or a retreat, and so to
   roster size.
2. Fight rewards and stars feed the build (cards, daemons, firmware), which feeds power in later fights.
3. Netrun results feed Heat and raid triggers. A raid outcome means Sites lost, which means INFECTED cards, which
   come back into netruns.
4. Schematics and profile unlocks act across campaigns.

For each link: is it **felt** (the player sees the cause when the effect lands), **chosen** (a decision in one layer
trades against another), and **sized** (one link is not so small that it is noise, or so large that the rest is
noise)? Mark any link that is missing, one-way or double-counted.

Then answer these cohesion questions:
- **One verb or many?** The pillars say precision and alignment are the skill. Do combat (either candidate), raid
  planning and the campaign map ask for the same kind of thinking, or for unrelated ones? Is that a strength (variety)
  or a cost (re-learning)?
- **Damage bands across a run.** At the designer's bands, how many fights can a good player survive per netrun, and
  does that fit ~15-minute netruns and the GDD's death rules? Check whether "okay" play loses operatives at a pace the
  roster and recruit economy can carry.
- **Heat as the spine.** Does Heat connect every layer, or only some? Can a player ignore it?
- **Raid versus netrun time.** Is the share of play time and attention right? Does the raid feel like a consequence
  of netruns, or an interruption?
- **Combat swap risk.** If Shifting Waves replaces the shipped wheel, what in the GDD, campaign, rewards, firmware,
  daemons, classes and Heat would break or need redesign? List concretely, by GDD section.
- **Fiction fit.** Do the operative, the cell, Solace's implant-bricking and the city tide tell one story through
  mechanics, not only through text?
- **Onboarding load.** Count the concepts a new player must hold, per layer and in total. Name the ones that could be
  merged or cut.

## Rubric (1-10; 7 = "a good shipped game does this about this well")
| Letter | Meaning |
|---|---|
| **L** | Loop clarity: the player knows why each layer exists and what it feeds. |
| **K** | Stakes chain: links are felt, chosen and sized. |
| **T** | Tension curve: across a campaign, pressure builds without a death spiral or a solved state. |
| **V** | Variety without re-learning: the layers ask for different, related skills. |
| **F** | Fiction and mechanics fit. |
| **A** | Agency across layers: real cross-layer trade-offs, such as risking an operative for a reward that protects the network. |

/60 = L+K+T+V+F+A.

Anchors for the whole game, not combat alone: Slay the Spire ~44, Into the Breach ~46 (squad, island and pilot
chain), XCOM 2 ~45 (strategy and tactics coupling), Monster Train ~38, Hades ~47 (run, hub and story).

Score twice: **(a)** with the shipped wheel and **(b)** with Shifting Waves E10. Also give a **ceiling** per letter:
what caps each one, and whether the cap is in rules, content or presentation.

## Order
1. Read the GDD cold. Write a one-page **cold map** of the loop as you understand it, before anything else.
2. Read the rest of the inputs. Trace the stakes chain with numbers. Check at least five numbers against their sources
   (sim, census, decision tables) and mark each pass or fail.
3. Answer the cohesion questions.
4. Score.

## Output: `D:/rc_tmp/full_game_critic/REVIEW_FULL_GAME.md`
1. `VERDICT:` one sentence.
2. Score table, (a) and (b), each with its ceiling.
3. The cold map.
4. The stakes chain, as a table with one row per link: felt, chosen, sized, evidence.
5. Answers to the cohesion questions.
6. **Combat swap list:** what the move to Shifting Waves would break, by GDD section.
7. **The 5 changes that would most raise cohesion,** each tagged with the layer it touches. None may add a new layer
   or a new currency.
8. The `unverified` list.

## Machine rules (strict)
- **NEVER type `python -` in any form, not even as a no-op filler** (`python - --version`, `python - <<EOF`). It
  hangs. Write a .py file and run it.
- Scratch only under `D:/rc_tmp/full_game_critic/`. C: is full: set TEMP=TMP=D:/rc_tmp/tmp. Everything else is
  read-only.
- **Sims:** you may run them headless only, for example `python sim.py --selftest` or a census script. Run any `play.py`
  only with `--selftest` or `--shot`.
- **Godot:** no Godot, unless the designer adds it to this brief. If it is added, use only
  `python tools/run_windowed.py --log <file> -- <args>` from a worktree. Never pipe Godot output.
- No git writes, no downloads, US English.
