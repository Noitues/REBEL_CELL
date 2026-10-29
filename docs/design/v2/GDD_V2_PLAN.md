# GDD v2 plan: full rewrite on branch `game-v2`

**Designer direction (2026-10-28):**
- The GDD gets a full rewrite on branch `game-v2`. When the branch is ready it becomes main in one swap, and main is
  kept as the old version.
- The old GDD built too much content before the core game was solid. v2 builds the core first and content last.
- **Rulings that v2 starts from:**
  - **Combat** is Shifting Waves E10. The reference is `waves_e10/`: rules.md, sim.py, play.py and census.md, copied
    here from `D:/rc_tmp/combat_concepts/D4_E10`.
  - **HP carries over:** HP lost in a fight is the operative's netrun HP. Damage is sized per netrun, not per enemy turn.
  - **The raid** is the Infected Tide, as shipped on main (`scripts/core/solace_tide_*.gd`; `docs/design/raid_concepts/`
    INTEGRATION_DECISION.md and INTEGRATION_PLAN.md; DECISIONS "tide" entries from 2026-10-19 to 2026-10-26).
  - **One corp:** v2 is written for Solace only. Meridian, Halcyon, Orbital and REBEL_CELL stay parked.
  - **Enemy design:** a full enemy design pass comes later. The E10 opening and units are placeholders until then.
- **Evidence:** the full-game cohesion review `docs/design/_reviews/REVIEW_FULL_GAME_2026-10-28.md` scored the shipped
  wheel 35/60 and Waves 31/60, both with a ceiling of 45. Its swap list and its top 5 changes drive the map below.

## Section map: old GDD v0.9 to v2

| Old § | Topic | v2 | Why |
|---|---|---|---|
| 1.1-1.3 | Pitch, pillars, structure | **Rewrite** | Pillar 1 (precision) and pillar 4 (raids as graph auto-battles) are no longer true. |
| 2 | Combat (the wheel) | **Replace** with Waves | All of it. The E10 rules become §2. |
| 3.1-3.2, 3.4 | Network territory, node types, profile | Keep, with edits | They survive the swap. |
| 3.3 | Node loss states | **Rewrite** | Replace with the Tide's states: HOLDS, TAKEN, SITES LOST, INFECTED. |
| 4.1 | City Grid | Keep | |
| 4.2 | Netrun map | **Rewrite** | Fight count, REST and elites are sized for HP that carries over. Add the Bloom pace. |
| 4.3 | Heat | **Rewrite** | Trace into Heat at a stated rate. Heat should connect every layer. |
| 4.4 | Raid triggers | **Rewrite** | Heat thresholds fire most raids, with a cadence floor (review change 2). |
| 4.5 | Leaving a run | Keep | |
| 5.1, 5.4 | Operative model, stationing | Keep, with edits | Add the raid-to-roster link (review change 3). |
| 5.2 | Classes | **Redesign** | A class can no longer be a wheel, a hub and a Perfect hook. |
| 5.3 | Rank | **Rewrite** | Inner ring and hub upgrades are gone. |
| 6.1-6.3 | Firmware, Daemons, acquisition | **Redesign** | The build layer moves onto Waves hooks: slices, Trigger, soak, Brace, growth, lineup. |
| 6.4 | Inner ring | **Cut** | |
| 7 | Raids | **Replace** with the Tide | The GDD never described the shipped raid. |
| 8.1-8.3, 8.6 | Tone, the cell, Solace, delivery | Keep | Rewrite Solace's combat identity for Waves. |
| 8.4b-8.5 | Other corps | **Park** | One corp at a time. |
| 9.1 | Visual baseline | Keep | Art-pass owns it (ART_BIBLE). |
| 9.2 | Combat readability | **Rewrite** | Spinner only, display A, the hero digits. |
| 9.3-9.4 | Raid UI, Heat feedback | Rewrite and keep | Tide UI as shipped. |
| 9.5-9.6 | Input, accessibility | Keep | Mouse and keyboard at text 1.0; the rest is deferred. |
| 10 | Audio | **Trim** | The ratchet audio belonged to the wheel. |
| 11.1, 11.4 | Resources, Schematics | Keep | |
| 11.2-11.3 | Shop prices, RAM | **Rewrite** | Waves RAM is 4 per turn, not carried over. |
| 11.5 | Heat sources and sinks | **Rewrite** | Add Trace. Burner goes. Replace the clean-defense +5 (review change 2). |
| 11.6 | Scaling | **Rewrite** | Pip counts don't scale by ×1.25 per tier. Fix the drift with config. |
| 11.7 | Exploits | **Rewrite** | The current Exploits act on pointers and CORRUPTED, which Waves doesn't have. |
| 11.8 | Pacing | **Rewrite** | About 5 fights fit in a 15-minute netrun. |
| 11.9 | ICE levels | **Rewrite** | Several entries rely on wheel mechanics. |
| 12 | Technical | Keep | |
| 13 | Open items | Rebuild | |
| App. A | Content | **Replace, last** | Written after the enemy design pass. |

## Order of work (core first)
1. **Core (§2 combat, sized for a netrun).**
   - Waves E10 rules become §2.
   - Sim a full netrun of about 5 fights with HP carried over, to set per-fight damage bands and the REST / heal numbers.
   - Add stars as a hook, with the reward table left as a placeholder.
2. **The run (§4.2, §5, §6).** Netrun map pacing, what a class is, and the build layer on Waves hooks.
3. **The campaign (§3, §4.3-4.4, §7, §11).** Heat as the spine, the Tide written as it ships, and the economy.
4. **The rest (§1, §8-10, §13).** Pillars, fiction, UX and audio are rewritten to match the core.
5. **A fresh full-game critic** on v2, using `docs/design/FULL_GAME_CRITIC_PROMPT.md`.
6. **Content (Appendix A)** after the enemy design pass. Code follows the GDD on this branch. Then the swap.

## Decisions needed (my recommendation first)
1. **Pillar 1.** Precision no longer carries the skill. **Recommend:** "Foresight is the currency of skill: read the
   waves three turns out and make them collide before they reach you."
2. **Damage bands per fight.** The current bands are per enemy turn. A fight has about 6 enemy turns, so they add up to
   16-71 % of HP per fight. **Recommend:**
   - restating them per T1 normal fight, as % of run HP: best 0-3, great 2-6, good 4-10, okay 8-15, bad 12-25;
   - a REST node heals 30 % of HP;
   - the netrun sim then checks that okay play survives about 5 fights more often than not.
3. **What a class is.** **Recommend:**
   - its tower (6 slice abilities, from the E10 slice set: SHIELD, REPAIR, BOOST and so on);
   - plus a starting deck of 10-12 cards with 1-2 exclusive cards;
   - plus one passive on a Waves hook (for example, the first soak each fight is free).
   - Classes keep their names: Breaker, Ghost, Rigger, Botnet.
4. **Build layer.** **Recommend:**
   - **Firmware** is a slice upgrade: one socket per tower slice, so the name and slot carry over.
   - **Daemons** are passives keyed to Trigger, soak, Brace, growth and lineup events.
   - The inner ring is cut.
5. **Trace into Heat.** **Recommend:** a netrun's combat Heat from Trace is capped at one Server Rack's worth, as the
   review suggests.
6. **Raid triggers.** **Recommend:** Heat thresholds fire raids, with a floor of at least one raid every 5 netruns.
7. **Old main.** **Recommend:** main is frozen except for fixes the designer asks for. game-v2 takes main's tide work
   when the swap happens.
