# REBEL_CELL — Game Design Document (v2, ARCHIVED)

> **Archived 2026-11-21 (G5c).** This is the Shifting Waves / Infected Tide GDD, kept for history. It no longer
> describes the game. The current rules are `docs/GDD.md` (v3, the Campaign B port). Do not build from this file.

**Genre:** Cyberpunk roguelite deckbuilder: incoming-wave combat on a spinning tower, a city campaign with Heat and
the Infected Tide
**Engine:** Godot 4.7 · **Platform:** PC (mouse + keyboard)
**Status:** v2.0 draft on branch `game-v2`, the vertical slice: Solace, the Breaker, Shifting Waves combat, the Tide.
Main keeps v0.9, the old version.

All numbers are tuning placeholders unless marked **locked**. Numeric tuning lives in `CampaignConfigData`
and content `.tres` files, never in code (see `TECH_SPEC.md`).

### Changes since v0.9 (designer, 2026-10-28; DECISIONS "Game v2")
- **Combat is Shifting Waves** (§2). It replaces the 30-tick pointer wheel, precision tiers, hubs, inner rings,
  satellites and statuses.
- **Trace is cut.** Only the campaign-wide Heat exists.
- **Combat damage is sized per netrun:** HP lost in a fight is the operative's run HP.
- **The raid is the Infected Tide** (§7), as it ships. The Bloom is written into the netrun (§4.3).
- **Scope:** the GDD covers the vertical slice only: Solace and the Breaker. Other corporations and classes are parked
  until the vertical is great.
- **Content comes after the enemy design pass:** the units and cards in §2 and Appendix A are placeholders until then.

---

## 1. Overview

### 1.1 Pitch
REBEL_CELL is a roguelite deckbuilder about seeing what is coming. You lead an unseen rebel cell against a biotech
megacorp that bricks the life-critical implants of anyone who misses a subscription payment. Operatives *jack in* to
corporate systems on netruns, roguelike runs of about 15 minutes. Each fight is the intrusion seen from inside: the
operative's rig, a six-slice tower, is their foothold in the corporate system, and the corporation's security converges on
it in three rings to flush them out. Every wave is printed turns before it lands, and the
skill is making the waves collide before they reach you. Between runs you take ground across a digital city, and the
corporation answers by infecting it: the Infected Tide.

### 1.2 Design Pillars
1. **Foresight is the currency of skill.** Everything incoming in a fight is printed in advance: where each wave lands,
   for how much, and when. (A raid's two sealed lines are the one hidden draw, shown as their candidates.) You win by reading three turns out and sequencing your answer: turn the tower, bend the waves, or
   trigger an outer wave into an inner one.
2. **Escalating, high-stakes campaign.** Difficulty rises with tier and Heat. Death is permanent for the operative and
   pushes the campaign toward defeat through Heat (+10 + tier) and lost tier access.
3. **Three-layer progression.**
   - *Netrun:* power comes from pickups during the run and dies with the operative.
   - *Campaign:* Schematics buy network nodes, recruits, repairs and one-time boosts.
   - *Profile:* permanent unlocks carry across campaigns.
4. **One way of reading.** Combat and the raid both show printed incoming lines, the answers that stop them, and the exact
   result before you commit. The preview equals the real result everywhere (**locked**).

### 1.3 Structure
```
PROFILE (permanent): unlocks, ICE records
 └─ CAMPAIGN (Solace): City Grid, territory, Heat, Schematics, roster, defense deck
     ├─ HQ: recruit, station, spend Schematics, pick a Site and an operative
     ├─ NETRUN (one operative, one Site, ~15 min): street map → fights, events, shops, REST, Server Racks;
     │    the Bloom chases the operative through it
     └─ INFECTED TIDE RAIDS: every 13 Heat gained, or when Heat crosses a level (backstop: 5 netruns), plus story and retaliation raids
 Win: take 3 Exploits, then breach the Genome Core from an owned T3 Site with a Rank 3 operative.
 Loss: home integrity reaches 0 (BREACHED; a failed breach retry queues a Core raid that hits home for 50), or 5+
 INFECTED cards are held when a raid closes (CITY LOST).
```

---

## 2. Combat: Shifting Waves

The reference implementation is `docs/design/v2/waves_e12b/` (E12 rules; `waves_e11/` and E10 are kept as history): `sim.py` holds every number as a `E_*` knob; the prototype `play.py`
and the skill-tier `census.md` are in `waves_e12/`. The adopted Trigger reach is in `waves_tadj/sim.py`, but its tier table
is stale: tiers come from §11.5. Port it to `scripts/core/` with tests (rules 1, 6).

### 2.1 The board
- **The tower** is the operative's rig, at the center: **6 slices**, one per sector. It never turns on its own.
  - Each slice has an ability (§2.6) and **2 HP**, so it is intact, cracked or broken.
  - A broken slice loses its ability for the rest of the fight.
  - Slices reset between fights.
- **Three wave rings** surround it, split into the same 6 sectors: **ring NOW** (lands this turn), **ring +1** and
  **ring +2**.
- **Units** sit in the rings. A unit is 1-6 sectors wide; a 6-wide unit is a **Halo**. A wide unit moves as one block,
  and when it lands, its hit lands on every slice it covers.
- **One shared printed rotation (locked).** At each end turn every ring steps one ring inward and turns by the same
  printed step, drawn from {0, +1, +2}. The next 3 steps are always shown, so where every unit will land can be read
  off the board.
- **The fight shape is fixed.** A fight is a printed lineup of waves ending in a **climax** wave:
  - the lineup strip shows every wave's kinds and widths from the start, plus "Waves remaining";
  - a wave's exact sectors show when it enters ring +2.

  A normal fight is **4 waves**, so it lasts about 5 turns (wave k lands at the end of turn k + 1). Elite and Server
  Rack lineups are in §2.10.

### 2.2 Turn flow
1. **Start of turn:** draw to the hand size (5) and gain **4 RAM**. Unspent RAM does not carry
   over. The draw is the turn's random event and its rewind checkpoint.
2. **Player phase:** play cards. A Trigger resolves at once. Everything else shows its result in the end-turn preview.
   You can rewind freely back to the start of the turn.
3. **End turn:** first you may **set next turn's step** (0, +1 or +2; the printed step is the default, §2.7). Then, in
   this order:
   1. Guns fire, sector 0 to 5.
   2. REPAIR mends.
   3. Ring NOW lands on every slice it covers, plus the Adjuster's lash.
   4. Glitches tick.
   5. The rings step in and turn.
   6. Growth is applied.
   7. Scorch burns.
   8. The next wave enters ring +2.
4. Unplayed cards are discarded. When the draw pile is empty, the discard pile is reshuffled into it.
5. The fight ends at once when the last wave has resolved (a win), the Adjuster dies (a win), or run HP reaches 0 (the
   operative dies, §4.2).

### 2.3 Units
Unit counts are small, and every count is drawn as a pip. These are T1 base values per sector of width:

| Unit | HP | Hit | Defense | Widths | Special |
|---|---|---|---|---|---|
| Packet | 3 | 2 | plain | 1-3 | — |
| Worm | 3 | 2 | plain | 2-3 | Wears 1 extra pip off the slice it hits |
| Glitch | 2 + 1 barrier | 1 | barrier | 1-2 | Glitches the slice it hits: disabled for your next turn and its next landing |
| Payload | 4 | 3 | armor | 2 | — |
| Halo (climax only) | 2 | 2 | plain | 6 | Never a Trigger target; does not grow |

- **Wounds:** a unit's hit per slice is the lower of its printed hit and its HP left. Chevrons never outnumber HP
  segments.
- **Growth:** +1 hit for each ring it travels without being hit, up to 4.
- **Waves:** a normal wave has 2 units with a total width of at most 4.
- **Climax:** in a normal fight, 2 units (a Payload plus one), total width at most 3, never a Halo. In an Elite or a
  Server Rack fight, 3 units, one of them a Payload, up to the full ring; 30 % of the time a single Halo instead.
  About 80 % of a fight's HP loss lands on the climax turn, so climax size is the main per-fight difficulty lever.
- **Opening:** wave 1 is a normal wave. (E10's dense, pre-grown opening doubled a normal fight's cost once HP carried
  over, so it is a knob, not a rule.)

### 2.4 Defense types (one glyph state each)
- **Plain:** HP segments drop by the hit.
- **Barrier:** a separate layer of pips that empties before HP. It does not regrow.
- **Armor:** each incoming hit is 1 less, so a gun shot (1) bounces. Armor is the reason to Trigger a Payload.
- **Order for one hit:** armor and ward first, then barrier pips, then HP.

### 2.5 The Adjuster (the boss)
- **When it appears:** in every Elite and both Server Racks, and in 1 Router in 3 (flagged on the netrun map, so the
  route choice sees it). From Heat 50 it runs 2 Routers in 3 and from Heat 75 every Router (§4.4); ICE 7 moves that one band earlier. A fight without it runs to the end of
  its lineup. **Gentle first fight:** on every Tier 1 netrun the Adjuster never runs a layer-1 Router (R1, designer 2026-10-30).
- **HP and cycle:** it has 10 HP (12 at T3 and T4, M8) and runs a printed 3-turn cycle. It is out of range for 1 turn, then in range for 2.
- **Lash phase:** it is armored and lashes 2, then 3, on a printed sector.
- **Ward:** while it lives, every unit covering its sector takes 1 less from each gun shot and Strike. A Trigger hit,
  a Scorch burn and a Shove bump ignore the ward.
- **Kill:** killing it ends the fight at once, as a win, and earns its star.

### 2.6 Tower slices (the Breaker: BURST, SHIELD, TURRET, SHIELD, BURST, REPAIR)
| Slice | Ability |
|---|---|
| TURRET | Fires 1 shot (1 damage) at the nearest unit in its sector, ring NOW first. The Adjuster comes first when it faces that sector in range. |
| BURST | Fires 2 shots, the same way. |
| SHIELD | Blocks up to 2 of a landing hit (other slices block 1). |
| REPAIR | Mends 1 pip per turn on the most hurt other slice. |
| Reward slices | BULWARK (shield), THORN (shield, deals 1 back), RAILGUN (3 shots), MIRROR, BUFFER. Bought at a WORKSHOP (§4.2). |

**Landing:** every landing hit chips the slice it lands on by 1 pip. The slice's block comes off the rest, and what
remains goes to run HP, unless the slice soaks it (§2.8).

### 2.7 Cards (Breaker starting deck: 13)
| Card | RAM | Effect |
|---|---|---|
| Nudge ×2 | 1 | Turn the tower ±1 |
| Spin2 ×2 | 1 | Turn the tower ±2 |
| Spin3 | 1 | Turn the tower a half turn |
| Strike | 1 | 2 damage to any unit, or to the Adjuster in range |
| Shove | 2 | Move a unit on ring NOW or +1 one sector. Into an occupied cell, both take 1. A Halo can't be shoved. |
| Pull | 0 | Move a unit one ring inward into free cells, or drag the Adjuster into range during its out-of-range turn |
| Twist | 0 | Ring +1 or ring +2, your pick, turns +1 or -1 extra on this end turn's step |
| Scorch | 2 | Mark a sector: the next 2 units that step into it lose 1 per covered sector |
| Trigger ×2 | 1 | Forced early resolution (below) |
| Brace | 1 | The next landing on a chosen slice this turn is blocked entirely |

Costs are RAM only. Pull and Twist stay at 0 RAM: each is a single copy and works once per turn. Measured
(E11): Pull at 1 RAM halves its use with no HP change, and Twist at 1 RAM drops to 1 % of turns (dead).

**Trigger.**
- **Reach:** in a Router fight, Trigger fires a unit on ring +2 only. Once a wave has dropped to ring +1 it can no
  longer be fired, so the player decides two turns ahead whether to spend its hit on whatever stands inside it. **While
  the Adjuster is on the board**, Trigger can also fire ring +1. That covers every Elite and Rack (as before) and any
  Router the Adjuster runs (E12b: without ring +1 at the boss fights okay-player survival falls to about 71 %). This is
  the one Trigger reach rule: M9 found Elite, Rack and breach-Core loss identical to the old Rack exemption (the
  Adjuster dies before the climax in 0-5 % of fights), so the boss climax needs no retune.
- Pick a unit in reach and it resolves now. For each sector it covers, its hit travels straight inward and
  strikes the first unit in that sector.
- If the path is clear, the hit lands on the facing tower slice. The triggered unit is consumed.
- **Kill refund:** when a Trigger hit kills a unit, gain +1 RAM this turn, at most once per turn.

**Set the step.** At END TURN the player may set next turn's wave step to 0, +1 or +2 (the printed step is the
default). The wave on ring +2 lands at its sector plus this turn's step plus the step set. This replaces the third
printed turn as a fixed fact with a choice; Twist still acts on top of it. **Hold is cut** (M9, designer "All five"):
SET 0 does its job, and SET 0 is offered whenever the printed step is not 0. Per-fight loss falls to ×0.79-0.80 at
Router / Elite / Rack, mostly from the thinner deck (Hold swapped for a Nudge gives only ×0.90-0.97).

### 2.8 Brace and soak
- **Brace** blocks one landing completely: no HP lost, no chip, no wear, no jam.
- **Soak** is chosen at end turn: mark the slices that soak. Each pip that gets past a marked slice's block chips that
  slice instead of costing run HP, until the slice breaks.
- Soak trades the run (HP) against this fight (slice abilities).
- A Trigger's tower hits never soak.

### 2.9 Preview, rewind, forecast (locked)
- Combat is deterministic between draws. Each unit's print already includes your own guns, REPAIR, the ward and
  Scorch, assuming you play nothing more. It reads "shot dead" or "lands T+k for N".
- The end-turn preview, the Trigger preview and the refund are the exact code that resolves them.
- **Rewind:** unlimited within a turn, back to the turn's draw. Checkpoints are saved, so quitting and reloading
  cannot reroll the draw.
- The prototype's **BEST LINE** label always shows a line that loses the least HP. It is a lab aid, not a game
  feature.

### 2.10 Damage sizing (designer bands, 2026-10-28)
These are HP lost per T1 normal fight, as a share of run HP (measured with the 14-card deck that still had Hold; the
Hold cut, §2.7, lowers per-fight loss to about ×0.8, M9):

| Tier | Share of run HP |
|---|---|
| Best | 0-3 % |
| Great | 2-6 % |
| Good | 4-10 % |
| Okay | 8-15 % |
| Bad | 12-25 % |

- **Run HP: 30 pips.** Run HP is the implant's integrity: at 0 the implant bricks and the operative dies (the
  pitch's implant bricking, played). A REST heals 30 % (9 pips).
- **Lineups:** a normal fight is 4 waves (§2.3 climax). An **Elite** is the normal lineup with the Elite climax. A
  **Server Rack** is the Elite plus one extra wave (5 waves, about 6 turns). The Adjuster appears as in §2.5.
- **Netruns are measured on generated maps** (the §4.2 shape; N1 census, 1000 netruns per cell): 4.6-6.8 fights per run.

Measured at T1 under E12 (one source: M1, `docs/design/v2/netrun_m1/`; fight pools on 1000 generated maps per cell,
the §2.5 Adjuster rule, REST 9, planners that cannot see unrevealed sectors; % of run HP per fight):

| Tier (policy) | Router (mean; no / with Adjuster) | Elite | Final Rack | Band (Router) | Survival / clear, no jack out | With jack out (HP below 9, §4.2) |
|---|---|---|---|---|---|---|
| Best (lookahead-3) | beats lookahead-2 by 2.5 points at Routers (E12b) | — | — | 0-3 % miss | not run | not run |
| Good (lookahead-2) | 8.5 % (7.2 / 11.2) | 11.1 % | 18.4 % | 4-10 % ok | 82.5 / 82.5 % | 88.4 / 74.8 % |
| Okay (greedy) | 9.7 % (7.9 / 13.2) | 16.4 % | 25.8 % | 8-15 % ok | 84.0 / 84.0 % | 87.0 / 80.4 % |
| Bad (novice) | 23.4 % (20.9 / 28.3) | 34.6 % | 52.0 % | 12-25 % ok | 9.8 / 9.8 % | 33.1 / 8.0 % |

- Fights last 4.8 turns (normal) and 6 (Rack). Trigger is played on about 31 % of turns; every card on at least 10 %.
- Pool sizes: good 46-80 per node (the final Rack is the weakest cell, se 3 points), okay and novice 120.
- Most good and okay deaths are at the final Rack (good 62 of 116, okay 93 of 130 per 1000 runs). Jack out lifts good
  and okay survival 3-5 points for 4-8 points of clears; leavers would have cleared about 55 % of the time.
- Chance to die at the final Rack by HP on arrival (good / okay / novice): 9 HP 22 / 36 / 78 %; 15 HP 13 / 22 / 50 %;
  24 HP 2 / 3 / 22 %.
- **Trigger reach keyed to the Adjuster (M7):** Router-with-Adjuster fights get cheaper (okay 3.96 → 3.03 pips at T1;
  T4 4.97 → 2.85); Elite, Rack and no-Adjuster fights are unchanged seed for seed. Netrun survival / clear with jack
  out: good 88 / 79, okay 88 / 82, novice 37 / 9 %.
- **Skill ceiling:** lookahead-3 beats lookahead-2 at Routers by +2.5 points (se 1.05, n 70); under E11 the gap was 0.
  Under E12 good and okay lose about the same in Routers without the Adjuster (7.2 vs 7.9 %), so skill shows mostly
  where the Adjuster is. The best tier still does not reach 0-3 % (§13.5).

### 2.11 Stars
- The win is its own star and pays the standard fight reward (§4.2).
- Each fight also draws 3 challenges, each worth +1 star, from the four below (a fight without the Adjuster has
  exactly 3 eligible, so it gets all three).
- **The four challenges (M7, okay / good met rates, unchased):** at most 2 slices broken (37 / 44 %), take at most 1
  pip (28 / 35 %), 4+ Trigger hits on units (43 / 45 %), 5+ damage to the Adjuster or kill it (39 / 38 %; Adjuster
  fights only). All sit in the 20-50 % band.
- **Rewards:** each drawn challenge names its reward type, drawn DOSE / defense card / other at 2 : 2 : 4 so fight
  skill feeds the raid (M9; the port applies the weights to every challenge, logged as an open question). "Other" is
  Cycles, a card, Firmware, a Daemon or **MEND** (+2 run HP at once, at most one MEND per fight). M3: MEND barely
  moves survival (+0.1-0.4 points), so it is not the survival lever.

### 2.12 Display (designer rulings)
- **Spinner only.** Everything is drawn on the wheel, and nothing restates it as a grid.
- **Display A for units:** cream HP segments, red hit chevrons, a cyan barrier bracket and a steel armor cap.
  H's thin slice bars show slice HP.
- **No raw numbers,** except on hover and the hero "lands → through" digits.
- The landing preview is a bezel arc spanning the unit's landing sectors, with red diamonds for the HP that gets
  through.
- In combat, pink is for unit screens only, with the unit bodies darkened so the red chevrons stand out (ART_BIBLE
  §3.22). The Cell's hot pink (§9.1) belongs to the city and HQ screens.
- **Fight guard rails (V1j, critic R11):** an armed card's target list takes the soak rows' place (the two never overlap);
  an END TURN whose preview leaves run HP at 0 or less shows "This END TURN loses the fight" and asks twice; hovering any
  ring unit names it (display name and lineup code).

---

## 3. Campaign, Network Territory & Profile

### 3.1 Network territory
- **The network:** your **home server** plus **claimed Sites** with nodes installed, joined by Grid links.
- **Claiming:** clearing a Site with a netrun makes it claimable. Installing a node costs Schematics and needs a
  neighbor that is a Relay, Firewall Relay, Proxy Relay or the home server.
- **Raids** run along paths from the Genome Core to home, through any links, locked links included (§7).

### 3.2 Node types
| Node | Effect | Install |
|---|---|---|
| Home Server | Integrity 50 (variants: bunker 70, fortress 100, ghost 50 with 3 ghost kit charges instead of 2, relay nest 50 with a third sentry each raid). Reaching 0 loses the campaign. | — |
| Relay | Extends claim reach | 20 |
| Firewall Relay | Extends reach. A won reclaim installs one for free. **Raid:** blocks the first beam of its spoke's type on its own Site (types by spoke: D, N, E, D, N, E …); not a home gate. | 30 |
| Safehouse | One station slot. **Raid:** its stationed operative's card is always dealt into the hand and is wild: the player names its type when placing it as a sentry, and it then answers lines of that type (M11). | 20 |
| Compiler Rack | Netruns launched next to it start with a bonus card offer (profile unlock) | 25 |
| Vault Terminal | +3 Schematics per completed netrun, +2 next to a Firewall Relay (profile unlock) | 25 |
| Proxy Relay | -1 Heat per completed netrun (profile unlock). | 25 |

- Repair costs 0.5 × install.
- Against the Tide, a node matters as OK, DOWN or TAKEN, and an OK Firewall Relay or Safehouse adds its one raid
  effect (above). M10: the wild Safehouse card is what puts careful play below okay (the M9 "always dealt" version
  was inert); the Proxy Relay's raid line was inert and is cut. Integrity and asset slots have no raid effect.
- **Upgrades** (30, then 60) raise a node's own effect one step each: Relay reach +1, Safehouse +1 station slot,
  Compiler Rack +1 card in the offer, Vault Terminal +2 Schematics, Proxy Relay −1 Heat more. They have no raid effect.

### 3.3 Site states
- **OK:** the node works.
- **DOWN:** hit once by a raid line. The node loses its effects until repaired at HQ. **One fall rule:** a DOWN Site
  that is still DOWN when the next raid starts becomes TAKEN, so repairing it at HQ between raids saves it. A DOWN
  Site hit again in a raid falls at once.
- **TAKEN:** hit while DOWN, or fallen (above).
  - The node, its assets and its stationed operative's post are lost, and the Site returns to the corporation.
  - The Site adds an **INFECTED** card to the defense deck.
  - A TAKEN Site can be **reclaimed** in one fight (§4.2). A win reclaims it at once with a free Firewall Relay, but its
    INFECTED card stays.
- **Stationed operatives:** an operative whose post Site is left DOWN and falls (the fall rule above) is **wounded**:
  they return to the reserves and sit out the next netrun (§5.4). (M9: under the fall rule nothing goes TAKEN inside a
  raid, so the old "goes TAKEN" wound fired 0.01 times per campaign; this version fires 0.05-0.09, because HQ usually
  repairs first. The wound is a repair stake, not a frequent event.)
- **Home:** the home server is repaired at HQ for 1 Schematic per point. (Patrols are cut: Rank comes from netruns and
  clean defenses on post.)

### 3.4 Profile
- **Permanent unlocks** are paid from the current campaign's Schematics: classes (80), home variants (40-80), nodes
  (30) and corporations.
- **ICE records:** the highest ICE cleared, overall and per corporation.
- In the vertical, only the Breaker and Solace are live.

---

## 4. City Grid, Netruns, the Bloom & Heat

### 4.1 City Grid (Solace)
- **32 Sites:**
  - home, linked to 10 T1 Sites;
  - 8 chains T1 → T2 → T3, with every T3 linking to the boss, the **Genome Core** (T4);
  - 4 Heat-objective Sites: −5, −5, −8 and −8 Heat, each once.
- **Exploit Sites:** `t2_intel`, `t2_breach` and `t2_virus`, one Exploit each.
- **Two T1 Sites** (`t1_i`, `t1_j`) open Heat-objective Sites instead of a T2.
- **Locked cross-links** open all at once when the Intel Exploit is taken.
- **Launching a netrun:** any corporate Site that touches your territory, any TAKEN Site (a reclaim), or a claimed
  Exploit Site whose Exploit you no longer hold (a re-take run).
- **Minimum winning path: 8 runs (a floor, designer 2026-10-29; M7: no policy wins in under 8, a careful rush wins in
  exactly 8 about half the time, Heat 43 at the end; the M9 sim's fastest win is 10):** no route may win faster, so speed runners cannot
  cheese the campaign. It is not a pacing target. **Average campaign: about 15 runs.**

### 4.2 Netrun map
- **7 layers**, 2-4 nodes each, and a single final node. Each node has 1-2 forward edges.

| Node | Content | Heat |
|---|---|---|
| Router | Fight | 0 |
| Elite Router | Elite fight; every Elite you defeat also adds one GUARD card to your raid defense deck (§7.2); its reward always offers a choice: one Firmware chip (§6.1) or one typed defense card (D GUARD, N JAM or E SHIFT) added to the defense deck for the campaign, so a hungry route can protect the network | +2 |
| Server Rack (one optional node in layer 4, every map has a path around it; the final Rack in layer 7) | Elite-strength fight plus capture: banks Schematics 16 / 26 / 42 / 74 by tier and banks assets. The layer-4 Rack always offers the same chip-or-defense-card choice and also offers a Daemon. The final Rack holds the Site's objective. | final Rack only: 2 / 3 / 5 / 8 (the layer-4 Rack adds none) |
| Terminal | Event | varies |
| Mainframe (one, layers 3-5) | Shop: cards, Firmware, Daemons, tower slices, card removal (no DOSEs: a DOSE is one object, from the defense deck) | 0 |
| REST (one in layers 4-5, sometimes a second) | PATCH: heal 30 % of run HP (9 of 30, §2.10). Or REWIRE: swap the Firmware on two tower slices. | 0 |
| WORKSHOP (T2+) | Buy 1 of 3 tower slices to replace one of yours | 0 |
| CACHE | Cycles and a card offer | 0 |

- **Guarantees:** layer 1 is all Routers. Layers 3-6 have about one Elite each, and Terminals fill about 25 % of the
  rest.
- **Pacing:** about 5 fights plus events, about 15 minutes in all.
- **Rewards:**
  - A won fight pays Cycles: 15-25, or 30-40 for an elite, × 1.7^(tier−1).
  - It also offers a choice of 3 cards, plus any star rewards (§2.11). An offer skips the card kinds the deck already holds
    twice (config `card_offer_max_copies`); it fills from them only when fewer than 3 kinds are left (V1j).
  - 40 % of fights drop an asset, which is unbanked until a Rack capture or the end of the run.
- **The final Rack's lineup is printed on the map from launch** (it is fixed), with a danger label: low, mid or high.
- **Jack out:** two points (R2, designer 2026-10-30, M11 `PK_j12_Y`): after ANY node of layer 4 (a REST heals first)
  with run HP below 12, and after the layer-6 node (the last before the final Rack; a REST heals first) with run HP
  below 9. The operative may end the run. (M9 had cut the layer-4 point: it carried a third of the novice lift, novice
  survival 33.8 → 25.6 %, okay 87.9 → 87.1 %; it is back, with the home hit re-tuned, §7.) They keep their build and
  everything banked; the Site is not cleared, Rank does not rise, and no death Heat is added. Measured: a sensible
  threshold is below 9 HP; under E12 the two-point version lifted novice survival from 10 % to 33 % (25.6 % with the single layer-6 point, M9) and costs good and okay
  players 4-8 points of clears (M1, §2.10). A player who counts on jacking out and routes into extra Elites does worse (N1b "credit"
  planner), so the exit is a fallback, not a plan.
- **Death** is reaching 0 run HP, being CAUGHT by the Bloom, or abandoning the run anywhere else.
  - The operative is lost for good, with everything unbanked: Cycles, cards, Firmware, Daemons and assets.
  - The campaign gains 10 + tier Heat.
- **Completion:**
  - The operative returns to full HP and keeps their deck, Firmware and Daemons.
  - Cycles convert to Schematics at 40:1 (Racks are the Schematics source; Cycles are for the run's shops).
  - Rank +1 if the clear counts for Rank (§5.3: the operative's highest open tier).
- **Reclaim:** reclaiming a TAKEN Site is a single fight with tiny rewards and no Rank check. It counts toward the raid
  cadence.
- **The Virus Site** plays a 9-layer culture-garden run: 4 layers outside, 5 inside. The target is the Exploit Rack.
- **The breach** of the Genome Core is an HQ ladder:
  - a Clinic Gate plus 9 rungs of two rooms, WARD and BILLING;
  - moving across to the other tower costs Bloom pace;
  - rung 9 holds mini-bosses;
  - ward rests on rungs 5 and 8 push the Bloom back and heal 30 % of run HP (9), like a REST;
  - **budget:** 7 fights (6 Routers with the Adjuster and 1 Elite), then a mini-boss Rack and the Genome Core. A T4
    veteran (okay) survives 60 / 38 / 22 % at 0 / 1 / 2 INFECTED (M8: the breach's waves are T4 at the full ring, 3
    units, and the Adjuster has 12 HP; with the 2026-10-29 Trigger rule the old ladder gave 96 %). CLEAN before the
    breach is a real decision.

### 4.3 The Bloom (Solace's virus front)
- The Bloom is a front that chases the operative through the netrun. It is measured in thousandths of a layer, and the
  gap is layer minus front.
  - **Start gap by tier:** 5000 / 4750 / 4500 / 3750 (the HQ ladder: 3000, to be re-run). The Bloom's share of tier
    difficulty comes from the start gap alone (combat tiers are §11.5).
  - **Movement (one pace):** a flat 400 on every node entry, plus 210 per fight turn when a fight ends. It never moves
    inside a fight.
  - **Heat:** each band speeds it: × 100 / 105 / 110 / 120 / 130 %.
- **Bands:**
  - CREEPING;
  - CLOSE: a gap of 2000 or less;
  - CATCHING: 1000 or less;
  - CAUGHT: 0 or less. The operative dies (§4.2).
- **INFECTED cards no longer move the Bloom** (designer 2026-10-29, Q2): they reach the netrun as Bug cards instead
  (§7.4), which every tier feels.
- **Measured** (Bloom retune N1, 4000 generated paths, Waves fight lengths; the 2 / 4 INFECTED columns predate Q2;
  since Q2 INFECTED no longer moves the front, so only the 0 column applies): mean DOSEs needed at 0 / 2 / 4 INFECTED:
  T1 COOL 0 / 0 / 0 (the front closes about half the start gap); T2 FLAGGED 0.04 / 0.14 / 0.14; T3 HUNTED
  0.44 / 0.84 / 0.84; T4 HUNTED 1.08 / 1.59 / 1.59. PURGE at T3-T4 needs 1.3-2.5.
- **DOSE (one object, a stolen antidote sample, §7.4):** a DOSE spent in a netrun pushes the front back 1000, up to a
  maximum gap of 5000. The operative carries DOSEs taken from the defense deck at launch (up to 2). Unspent DOSEs return to the deck when the run
  ends; a death loses them.
- **Exploit keys:**
  - Virus: all pace × 75 %;
  - Intel: fight-turn pace × 50 %, and it shows the exact gap at every node;
  - Breach: a one-time setback of 1000 on the first entry, and the cross toll in the HQ ladder is free.
- **Source:** `docs/design/v2/bloom_n1/` (model and tables). Virus and Intel multiply the same paces.

### 4.4 Heat
- **The meter:** one campaign-wide meter, 0-100. Netruns, raids and HQ purchases add to it. There is no in-fight
  meter.
- **Bands:** COOL 0-24, NOTICED 25-49, FLAGGED 50-74, HUNTED 75-99, PURGE 100 (ICE 17: 90).
- **MAJOR levels** 25 / 50 / 75 and PURGE 100 each flag a Tide raid, queued when the netrun closes (§7.1). A level
  re-arms once Heat falls 10 below it, so it can fire again. Only Heat crossed during a netrun or at HQ flags a
  level; Heat gained inside a raid never queues one. The first raid after PURGE hits home for 44.
- **One band table** (the only place band effects live; §4.3 and §7 point here):

| Band | Netrun | Bloom pace | Raid: known beams / home hit / clean Schematics |
|---|---|---|---|
| COOL 0-24 | — | ×100 % | 1 / 12 / 8 |
| NOTICED 25-49 | one extra Elite on each netrun map; the Mainframe has one item fewer | ×105 % | 1 / 20 / 8 |
| FLAGGED 50-74 | the Adjuster runs 2 Routers in 3 (§2.5; greedy +11-18 % HP per normal fight) | ×110 % | 1 / 26 / 12 |
| HUNTED 75-99 | the Adjuster runs every Router | ×120 % | 2 / 44 / 18 |
| PURGE 100 | as HUNTED | ×130 % | 3 / 48 / 25 |

  ICE 7 moves the Adjuster rule one band earlier. The raid hand does not grow with Heat (§7.2).

---

## 5. Operatives

### 5.1 Model
- An operative has a class, a tower (6 slices), a starting deck, run HP and 4 RAM per turn.
- Permadeath. HP carries between fights within a netrun; survivors heal fully at HQ.

### 5.2 Classes (vertical: the Breaker only)
| Class | Tower | Deck | Station card (Tide) |
|---|---|---|---|
| **Breaker** | BURST, SHIELD, TURRET, SHIELD, BURST, REPAIR | §2.7 | D GUARD |

- **What a class is:** a tower, a starting deck with 1-2 exclusive cards, and a station card. A class passive on a
  Waves hook comes later.
- **Parked:** Ghost, Rigger, Botnet and the alternates are parked until the vertical is great. Their v0.9 wheel
  designs stay on main.

### 5.3 Rank
- Rank = netruns completed at the operative's highest open tier (a lower-tier clear or a jack out does not count),
  plus clean defenses on post (§5.4). **Rank-up reward (vertical):** at Rank 2 and at Rank 3 the player picks one of:
  an extra Firmware socket (capacity only: a second chip on a slice); a slice refit (SHIELD → BULWARK, +1 block); or an
  upgraded station card (a GUARD that shields its Site for 2 beams). M9 (role policy: rank up on post → station card,
  by running → refit): only the refit moves outcomes (about −1.5 points of loss, ×0.89 later-fight HP per refit); the
  socket and the 2-beam card measure as inert, so the choice is real in structure and thin in content (content pass). Ranks 0 / 1 / 2 / 3 give access to tiers T1 / T2 / T3 / T4. The breach needs Rank 3.
- Veterans keep everything they earned (deck, Firmware, Daemons). Tiers do not scale to the operative: a netrun's
  tier is its Site's tier, and the build is what lets a veteran survive it (§11.5). Measured: under E11 a typical
  veteran (shot chips plus FREE SOAK) played T2-T4 at T1's cost (B1); under E12, with the retuned T3 / T4, it sits at ×1.21-1.31 of T1
  (M1, §11.5).
- The v0.9 rank rewards (inner ring, hub upgrade, segment swap) are cut with the wheel.
- **Rank levers (future content).** Each rank-up can grant one reward from a class's rank table. These levers exist
  in the structure; their content comes later:
  - an extra live Firmware socket;
  - a tower slice refit, such as SHIELD to BULWARK;
  - an upgraded class passive;
  - an upgraded station card, such as a GUARD that shields its Site for 2 beams.
- **Stake:** a veteran's death loses tier access as well as the build. That is the roster stake.

### 5.4 Stationing & roster
- **Stationing:** between netruns, a surviving operative can be stationed on a Safehouse instead of running. While
  stationed, they add their class card to the raid's defense deck (§7.2).
  - **On post until the next raid:** a stationed operative cannot run netruns, and can be recalled only after the next
    raid closes.
  - **Clean defense:** if that raid is a clean defense (§7.3), each operative on post gains +1 Rank.
  - **Wounded:** if their post Site is left DOWN and falls, they sit out the next netrun (§3.3).
  - So stationing trades a netrun (Cycles, build, Rank by running) for raid safety and slower, safer Rank.
- **Start:** 2 Breaker rookies, 20 Schematics and the standard home server.
- **Recruits:** 15 Schematics at HQ, or free when no one is alive.

---

## 6. The Build: Firmware & Daemons

**Rule:** Firmware changes what one tower slice does. Daemons are run-wide rules on Waves hooks: Trigger, the kill
refund, soak, Brace, growth, the lineup, stars. Rule-breaking Daemons are expected.

### 6.1 Firmware (one socket per tower slice)
- Firmware chips are slice upgrades: more pips, an extra shot, a block bonus, or a rider on landing or on a Trigger
  passing through.
- REST REWIRE swaps the Firmware on two slices.
- The list is written after the enemy design pass, with the reward slices of §2.6 as the first set.
- **Sizing rule (B1 under E11, placeholder chips):** one +1 gun shot chip is worth about ×0.83 of a normal fight's HP loss at
  T3 and ×0.64 at T4; a +1 block chip is weaker (a veteran built on block chips is still ×1.26-1.31 above T1). The
  chip list must be written against this: about one shot-chip-equivalent per tier step keeps a veteran level.

### 6.2 Daemons
- **Scrubber** carries over: capturing a Server Rack removes 1 Heat instead of adding it.
- New Daemons key on Waves events (B1 placeholder FREE SOAK, the first soaked landing each fight costs no chip:
  ×0.88 at T3): the first soak of each fight is free, a kill refund also draws a card, a Brace also
  chips the unit, a Twist on a Trigger turn costs nothing, and so on.
- The list is written after the enemy design pass.

### 6.3 Acquisition
- **Fights:** card offers, star rewards and some Firmware.
- **Terminals:** events.
- **Mainframes:** everything, for Cycles.
- **WORKSHOPs:** tower slices.
- **Server Racks:** a Daemon offer and Schematics.

### 6.4 Build diversity levers (future content)
The vertical ships a thin build on purpose. These are the axes that content will widen:

| Lever | What varies | Where it is gained |
|---|---|---|
| Tower layout | Slice kinds (gun, shield, utility) and their order around the tower | Class (start), WORKSHOP, rank refits |
| Slice kinds | New abilities, such as RAILGUN, THORN, MIRROR, BUFFER and future slices | WORKSHOP, Mainframe |
| Firmware | One socket per slice: pips, shots, block, landing or Trigger riders | Fights, Mainframe, Racks |
| Daemons | Run-wide rules on Waves hooks: Trigger, refund, soak, Brace, growth, lineup, stars | Racks, Mainframe, events |
| Cards | Two families: **tower cards** (turn the tower, Brace) and **wave cards** (bend the waves: Shove, Pull, Twist, Scorch, Trigger), plus damage. New cards go into a family. | Fight offers, Mainframe; removal at the Mainframe |
| Class | Tower, starting deck, 1-2 exclusive cards, a passive on a Waves hook, a station card | Profile unlocks |
| Star rewards | Each challenge names its reward type, so a player picks which build axis to fight for | Fights |

A build is meant to lean toward one plan, such as turning the tower, bending the waves, Trigger chains or soaking.
Rewards offer choices along these axes, not flat stat increases.

---

## 7. The Infected Tide (raids)

Solace's raid. It is a card-planned defense of your Sites against lines from the Genome Core, and every outcome is
exact before you commit (**locked**: preview = result). The rules live in `scripts/core/solace_tide_*.gd` and the
tide keys in `campaign_config.tres`. This section describes the v2 rules; the code still has some old ones (§13.12 port list). The raid design pass owns raid
frequency and difficulty.

### 7.1 When raids fire
- After every netrun closes, completed or not, a raid is queued if a MAJOR Heat level was crossed since the last check,
  or if **R Heat has been gained since the last raid** (R = 13, config `tide_raid_heat_step`; gains only, so sinks and
  clean defenses don't delay it), or, as a backstop, if **5 netruns** have passed since the last raid. At most one raid
  is pending. So raids follow what the player did: Elites, Racks and deaths bring the next raid closer.
- **Story** beats can queue a raid, as can **retaliation**: taking an Exploit at Heat 50 or more.
- Claiming Sites and building nodes never queue a raid.
- **The first raid waits for a live Site** (V1j, critic R11): while no claimed Site stands OK the first raid (story or
  otherwise, not the Core raid) is not queued, because PLAN places sentries on live owned Sites and a raid with none is a
  flat hit with no decision. The cadence keeps counting, so the story raid queues at the first netrun close after a Site is
  claimed.
- A raid never interrupts a netrun: it is queued (when the netrun closes, or at a map return mid-run) and the netrun only says
  a raid is waiting. The player meets it by zooming out to the city (GRID VIEW), where the same tide screen plays it; zooming back
  in resumes the run where it was. A raid never opened mid-run plays at HQ. Each raid draws from a stream
  seeded by the campaign and the raid index, so a reload resumes the same raid.

### 7.2 The raid
- **Lines:** every line starts at the Genome Core and has a type: D, N or E.
  - A **ROUTE** ends at home and can hit it, once per raid.
  - A **STREET** stays on one spoke.
- **Order:**
  1. **SPREAD** (every raid after the first, §7.4).
  2. **Draw the lines:**
     - **Known beams:** 1 plus one more at Heat 75 and another at 100. In the first 4 raids they are ROUTEs; after
       that, STREETs aimed at your most-owned paths.
     - **Sealed A and B:** two of 3 candidate ROUTEs, drawn from the paths through the most owned Sites. B is the
       corporation's pick of the remaining two.
     - **A hunter:** a STREET.
  3. **HAND:** 5 cards from the defense deck at every Heat (Heat scales the attack, never the defender's answers). A
     Safehouse's station card is always dealt (§3.2). (M10: dealing Elite / Rack cards first was inert and is cut.)
  4. **PLAN:** the 3 candidate ROUTEs' types are printed. Place up to 2 hand cards as sentries on live owned Sites on
     this raid's lines. **Home gate:** a sentry on the last owned Site before home on any of this raid's ROUTEs also
     guards home against every ROUTE of its type (M9; a literal one-line gate measured inert). You may also place the
     ghost on home, which uses a kit charge (2 to start) and adds +5 Heat.
  5. **RESPONSE:** once the known beams show, pick one response, each +2 Heat except HOLD:
     - HOLD;
     - SHIFT (with a SHIFT card: move a sentry, or bend a known beam; was REDEPLOY and DIVERT);
     - JAM (with a JAM card: cancels the hunter).
     (DEPLOY and JAM_B are cut: three responses, HOLD / SHIFT / JAM.)
     The Heat a RESPONSE row shows is the raid's net Heat, not the card's +2 alone: the card response +2, a clean
     defense −5 (§7.3, a DAMAGED raid can be clean) and the ghost +5 are summed (V1j, critic R11: HOLD −5, JAM −3,
     SHIFT −3 on a clean raid is HOLD 0 + clean −5, or +2 − 5). The row's tooltip names the three causes.
  6. **Resolve:** the known beams, then sealed A, sealed B and the hunter. For each line:
     - A sentry of the same type blocks the line and shields its Site from the next beam.
     - Otherwise each live, unshielded Site on the line is hit: OK becomes DOWN, and DOWN becomes TAKEN.
     - A ROUTE that reaches home hits it.
  7. **Close:** apply the fall rule (§3.3), record the outcome, then the HQ step.
- **The ghost is the one home shield** (SACRIFICE is cut: two home shields were one too many).
- **Defense deck:**
  - It starts with 8 cards: D GUARD ×2, N GUARD ×2, E GUARD, D SHIFT, E SHIFT and N JAM.
  - Banked assets each add a typed card: Turret D GUARD, ICE Lock N JAM, Decoy E SHIFT.
  - **Each Elite you defeat adds one GUARD card to your raid defense deck (its type drawn at random from the types of GUARD cards already in the deck), up to 8 per campaign; the card is dealt by the normal draw** (R3, M12 payoff 3; the post-fight reward sheet names it).
  - Each stationed operative adds their class card.
  - INFECTED and DOSE cards are dead draws; at most 2 INFECTED cards are dealt into a raid hand (the rest stay in the
    deck and still count for CITY LOST), so a losing city cannot spiral through its own hand. DOSEs do not shield the city from CITY LOST; they are spent at SPREAD or carried into a netrun.
- **Automatic defense:** with no plan, the least-damage outcome under HOLD is played.

### 7.3 Outcomes
- **Tiers:**
  - BREACHED: home reaches 0, and the campaign is lost;
  - DAMAGED: home is lower;
  - SITES LOST: 2 or more Sites newly DOWN, or 1 or more newly TAKEN;
  - otherwise HOLDS.
  The tier names the worst thing that happened; "clean" (below) is a separate test, so a DAMAGED raid can still be
  clean (home hits are structural, M8).
- **Home damage per hit** by Heat band at launch: 13 / 20 / 26 / 44, and 48 for the PURGE raid (monotone; R3 raised the first band 12 -> 13 with the Elite GUARD card; R2 re-tune
  with the layer-4 jack-out (§4.2), M11 `PK_j12_Y`; M9 was 8 / 15 / 20 / 36 / 44 and M8 5 / 10 / 13 / 29 / 35 with home
  hit in 80 % of raids). A story raid hits for at least the band-2 value (26). A home hit costs integrity only: INFECTED
  cards come only from lost Sites, so every Bug
  names a Site the player chose not to guard or repair.
- **Clean defense** (no Site TAKEN and at most 1 Site newly DOWN; a home hit still counts as clean; M8. M9: clean is
  24 % of raids under the re-tune; ≤ 2 DOWN would give about 36 % but eases loss about 4 points, so it is kept at ≤ 1):
  - +8 / 8 / 12 / 18 / 25 Schematics by band;
  - −5 Heat (a clean defense cools the Cell's trail);
  - a raid-win event.

  Anything else pays nothing, though ghost and response Heat still apply.
- **CITY LOST:** checked when a raid closes: 5 or more INFECTED cards in the defense deck lose the campaign (M10: 3-4 %
  of campaigns; ≥ 4 gave 5-7 %). The HQ step warns at 3 and 4, and CLEAN is the answer.

### 7.4 INFECTED, DOSE, SPREAD
- **SPREAD** runs at the start of every raid after the first (DOWN Sites still DOWN at this raid's start fall first, §3.3):
  up to 2 DOSE cards are spent, each removing an INFECTED card. SPREAD adds no INFECTED of its own (M9: a lost Site was
  counted twice; cutting it alone drops CITY LOST from 2.1 to 0.2 %; with the whole M9 package it is 0.0 %).
- **DOSE** is one object everywhere: a card in the defense deck. DOSEs are added after every 4th closed netrun and
  from stars. They are never sold. Each one is spent once: at SPREAD (above), or carried into a netrun to
  push the Bloom back (§4.3). Keeping DOSEs home protects the city; carrying them protects the operative.
- **CLEAN** at HQ removes one INFECTED card for 10 Schematics.
- **INFECTED cards ride into every netrun as Bug cards:** at launch the operative's combat deck gains one Bug per
  INFECTED card in the defense deck, counting at most 2, each named after its INFECTED Site. A Bug (the ICE 11 card) costs 0, takes its draw with no
  replacement, drains 1 RAM that turn and exhausts. They also add +25 % Genome Core HP each at the breach, counting at
  most 2.
- **Measured (M2, E12, jack out on):** okay play at T1 loses ×1.29 / ×1.32 per normal fight with 1 / 2 Bugs (12.4-12.7 %
  of run HP, still in the 8-15 % band); survival 86.5 → 82.6 / 85.8 %, clear 79.6 → 73.4 / 73.5 %. At the retuned
  T3 (M7) each Bug costs 1-4 points (survival 88 → 87 → 84 %). Novice T1: 33 → 27 → 22 %. So a lost Site costs the next netrun about a
  quarter of a tier step, felt at every tier. CLEAN or a DOSE at SPREAD removes it before it rides out; left alone,
  INFECTED adds about +0.7 deaths and +1 Heat per average campaign (raid count unchanged).

### 7.5 HQ step after a raid
Repair home (1 Schematic per point), repair DOWN Sites (0.5 × install), or CLEAN (10). (COOL is cut, M10: buying
Heat down was inert at campaign scale; Heat falls through clean defenses and Heat-objective Sites.)

---

## 8. World & Narrative

### 8.1 Tone map
| Tone | Where | Voice |
|---|---|---|
| Tech-Noir | City, Cell, operatives, narration | Street Merc (operatives) |
| Anarchic Punk | Combat, Terminal events, deals gone wrong | — |
| Transhumanist Dread | The overarching story, implants, the AI twist | AI Observer |
| — | Corporate messages, raid warnings, data dumps | Corpo |

Original slang lexicon (living list):
- *leash*: a subscription implant;
- *subbie*: the corp word for a customer, and a street insult;
- *bricked*: an implant shut off for non-payment;
- *ghosting*: running without leaving traces.

Do not borrow slang from existing cyberpunk IP.

### 8.2 The Cell & DISPATCH
- The player is the Cell's unseen leader. Orders come through **DISPATCH**, an encrypted handler everyone assumes is
  human.
- DISPATCH is a rogue AI using the Cell to destroy its competitors.
- Hidden clues across campaigns: replies before messages are sent, impossible timestamps, stolen data mentioning a
  buyer who profits from every collapse, and a voice that slowly shifts from human to machine.
- DISPATCH text is always a clean CRT terminal feed (red accent, ART_BIBLE v2 §1.2), never a sticker or pencil.

### 8.3 Solace Biosystems (the vertical's corporation)
- **The corporation:** Solace sells software for life-critical implants as the **Continuum** subscription. Prices just
  rose, and missed payments get implants bricked. Its answer to the Cell is to infect the city and sell the antidote.
- **In the rules:**
  - The Bloom chases operatives inside its systems.
  - Lost districts become INFECTED cards in your own deck.
  - Doses are stolen antidote samples.
  - The Genome Core grows stronger the more the city is infected.
- **In a fight:** the operative is jacked in, and Solace's medical security software answers in waves of security programs against
  the rig: Packets, Worms, Glitches, Payloads, the Claims Adjuster. A Solace identity for its units (self-healing,
  dosage) comes with the enemy design pass.
- **Exploits:** Intel (pricing memos), Breach (disable the kill switch), Virus (an open-source patch that frees
  implants).
- **Final server:** **The Genome Core** (id `renewal_engine`).

### 8.4 Story beat paths (locked structure)
- Each corporation has 5-6 hidden story paths, and one is chosen at random at campaign start.
- Beats reveal in the order Exploits are collected. Extra Exploits unlock bonus beats, and the final boss delivers the
  finale.
- Solace paths: Recall Notice, Clinical Trial, Terms of Service, The Cure, Ghost Patient (foreshadows DISPATCH),
  Hostile Takeover (foreshadows the next corporation).
- A beat may trigger a story raid.

### 8.5 Other corporations (parked)
Meridian Freight Systems, Halcyon Civic, Orbital Commons and the REBEL_CELL finale are parked until the vertical is
great. Their v0.9 designs, built on the wheel, stay on main for reference. **Halcyon hibernates** (R1, 2026-10-30): its Eye rules (including rule 16, Heat alert for a fight won inside the Eye), content and tests stay in the tree, not ported to Waves and unreachable from a Solace campaign, until the Halcyon design.

### 8.6 Delivery
Exploit beats and the finale are fully voiced. There are also Terminal events, DISPATCH briefings, operative barks,
and an optional pirate-radio DJ at HQ.

---

## 9. UX & Visual Direction

### 9.1 Visual baseline (locked)
The art-pass owns the look; the source of truth is ART_BIBLE v2 (`docs/ART_BIBLE.md`).

| Medium | Job | Look |
|---|---|---|
| **Cel-shaded low-poly city** | The world: one city model for the City Grid, raids and netrun transit | Gritty triangulated low-poly, three hard toon bands, wobbly **ink lines**; rain and haze at night |
| **CRT screens** | The Cell's own systems: the tower, menus, resources, tooltips, forecasts, the dialogue feed | Navy glass with a cyan edge, scanlines, terminal type |
| **Vinyl stickers** | **Everything that never changes:** cards, buttons and verbs (SEND IT), titles, name plates, result stamps | Die-cut vinyl with an ink keyline |
| **Grease pencil** | **Plans** and annotations that are true to the rules | **Yellow = our routes and plans**, **red = threats**; solid = will happen, dashed = what-if |
| **Light spill** | Glowing things light the city | Signs, screens and lights spill onto walls and streets |

Values that change never sit on a sticker. The Cell's color is **hot pink**, and lime marks what the Cell owns.

### 9.2 Combat readability
- Display rules are in §2.12.
- Every unit shows its fate: shot dead, or lands T+k for N.
- Card hover shows the end-turn result.
- A Trigger shows its full path before you commit.
- Card effects start where the card lands on the board, never from the hand.
- A boss fight's backdrop is the corporation's HQ; a regular fight's is the Site under attack.

### 9.3 Raids & Grid
- Raid lines are drawn in red grease pencil, and the Cell's plans in yellow.
- Every Site shows its exact projected outcome during PLAN and RESPONSE.
- DOWN is a white bolt over a greyed marker, at every zoom.
- The tide look (`tide_fx.gd`, `tide_look.tres`) is owned by art-pass.

### 9.4 Heat feedback
- Heat shows in the world, never as a HUD tint: alarm beacons, then searchlights, then police lights as the bands rise.
- Distortion pulses when Heat crosses a level.
- A full-screen glitch is an Options extra, off by default.

### 9.5 Input (PC)
- Hover for previews and right-click to inspect.
- Keyboard: Space ends the turn, Z or Ctrl+Z rewinds, number keys pick cards, Tab cycles targets.

### 9.6 Accessibility
- A reduce-effects toggle.
- A flash limiter (3 per second), on by default.
- Never color alone: every slice and unit has a glyph.
- Subtitles with speaker names.
- Text scaling, high contrast and gamepad are deferred until gameplay is final.

---

## 10. Audio
- **Combat:**
  - a click for each tower turn step;
  - a rising tone as a wave steps inward;
  - a heavy hit on landing;
  - a sharp crack for a Trigger collision;
  - a coin-like blip for the kill refund.
- **Music by context:**
  - HQ and Grid: lo-fi;
  - netrun traversal: dark ambient or synthwave;
  - combat: synthwave, with layers added at Heat levels;
  - raids: industrial, with Solace raids as corporate hold music.
- **Voice:** full voice acting. DISPATCH is a human actor with processing that increases across campaigns.

---

## 11. Economy & Balancing

### 11.1 Resources
| Resource | Scope | Earned | Spent |
|---|---|---|---|
| Cycles | Netrun | Fights, CACHE, events | In-run purchases |
| RAM | Combat turn | 4 per turn, +1 per kill refund | Cards |
| Schematics | Campaign | Server Racks, clean raid defenses, Cycles (40:1), Vault Terminals | Nodes, repairs, recruits, boosts, CLEAN, profile unlocks |
| Heat | Campaign | §11.4 | Sinks |

### 11.2 Shop prices (Cycles)
- Mainframe: card 50-75, Firmware 75-150, Daemon 150-250, card removal 50 (+25 each time) (no DOSE: DOSEs come only from the defense deck).
- WORKSHOP: a tower slice for 60.
- ICE 1-4 raise prices +10 % (§11.8).

### 11.3 Schematics
- **Server Rack:** 16 / 26 / 42 / 74 by tier (M6, with Cycles at 40:1; M9 re-tune ×0.92 from 16 / 28 / 47 / 80).
- **Clean raid defense:** 8 / 8 / 12 / 18 / 25 by Heat band.
- **Costs:**
  - rookie 15;
  - Relay 20;
  - node upgrade 30, then 60;
  - repair 0.5 × install;
  - netrun boost 10-20;
  - CLEAN 10;
  - class unlocks 80.

### 11.4 Heat sources & sinks
| Source | Heat |
|---|---|
| Final Server Rack capture (the layer-4 Rack adds none) | T1 +2, T2 +3, T3 +5, T4 +8 |
| Exploit extracted (or re-taken) | +5 |
| Elite node | +2 |
| Operative death (incl. CAUGHT, failed breach) | +10 + tier |
| Clean raid defense | −5 |
| Raid: ghost / each card response | +5 / +2 |

- **Sinks:** Heat-objective Sites (−5, −5, −8, −8), Proxy Relay (−1 per run), clean defenses (−5), Scrubber, and events.
- **Targets:** the fastest path (the 8-run floor, §4.1) crosses 50 before the boss, and an average ICE 5 campaign peaks around 85-90.
  **Measured with the adopted rules (M2 Heat model, okay play, 3000 campaigns; clean defense −5, final-Rack-only Rack
  Heat, MAJOR re-arm, raids at R = 13 Heat gained):** the fast path ends at about 51 and reaches 50 in about 60 % of
  campaigns (near the boss); the average campaign ends at about 88 (p10-p90 about 70-100), reaches 75 at about run 21,
  and reaches 100 in about 39 % of campaigns, late (about run 23). Raids (M2 Heat model, superseded: M9 measures 6.7 per average campaign, §11.7): fast 3.5, average 9.35 (about 3.2
  MAJOR, 0.3 retaliation, 5.8 by Heat gained, 0.1 backstop). Before the change (M1): 100 at run 14 in every campaign.
- **Agency (M5 campaign sim):** raids per campaign careful 6.9 / okay 9.3 / hungry 9.4; losses careful < okay < hungry.
  Elite chips per campaign: careful 4.8, okay 14.0, hungry 14.9, so the Elite chip pays careful-to-okay, not okay-to-hungry.
- Heat-model assumptions (M2; superseded by the M3 / M4 campaign sim, which measures clean defenses at 25-36 %): every
  netrun drawn from the T1 okay bank, 60 % of raids clean, half use a response; no COOL, Scrubber or events.

### 11.5 Scaling and growth levers
(The tables below were measured with the 14-card deck that still had Hold; the Hold cut, §2.7, lowers per-fight loss
to about ×0.8, M9.)

Enemy strength rises per tier through the levers below, not by multiplying pips, because counts stay small enough to
draw as pips. The enemy design pass sets a table per tier. ICE and Heat pull the same levers, so all difficulty speaks
one language.

| Lever | How it scales | Already used by |
|---|---|---|
| Lineup length | More waves before the climax | Breach Exploit (−1), ICE 18 (+1) |
| Wave density | Units per wave and the total width cap (T1: wave 2 / 4; Router climax 2 / 3; boss climax 3 / 6) | Opening wave, T3 / T4 |
| Unit mix | Kind weights; new kinds per tier (each with one defense glyph) | — |
| Pre-grown waves | Units enter with +N hit (measured inert at +1; kept as a lever for later kinds) | — |
| Defenses | Barrier pips, armor, ward; more units carrying them | Glitch, Payload, Adjuster |
| Boss | Adjuster HP, lash values, ward, and how often it appears; the Genome Core's lineup | Elites, Racks, 1 Router in 3, Heat 50, ICE 7 |
| Rotation schedule | The step mix ({0, +1, +2}, with harsher mixes at higher tiers) | — |
| Player pressure | Hand size, RAM, Bug cards | ICE 11-12 |
| Netrun shape | Elite count, Rack strength, REST count, Bloom start gap and pace | Tier tables, Heat bands |

**Combat tier table** (M2, under E12, adopted 2026-10-29; greedy, generated maps, REST 9; veteran = B1 typical build,
run HP 31 / 32 / 33 from the retired +1 HP rank reward (v2 run HP is 30, so veteran rows read about 1 HP generous); pools 60 per node; read ratios at ±0.2):

| Tier | Levers | Starting deck: pips per normal fight (vs T1) | Survival (start) | Typical veteran | Veteran vs T1 | Veteran survival (with jack out: survival / clear) |
|---|---|---|---|---|---|---|
| T1 | E12 (Router climax 2 units, width 3) | 2.89 | 83 % | — | — | — |
| T2 | Normal climax 3 units, width 6, no Halo | 4.90 (×1.69) | 73 % | 3.80 | ×1.31 | 81 % (87 / 73 %) |
| T3 | Every wave 2 units, width 5 (plus T2) | 5.53 (×1.91) | 64 % | 3.73 | ×1.29 | 80 % (86 / 71 %) |
| T4 | Every wave 3 units, width 5 (plus T2) | 8.44 (×2.92) | 43 % | 3.49 | ×1.21 | 87 % (93 / 78 %) |

- **Q6 target met:** a typical veteran pays ×1.2-1.4 of T1 at every tier with okay survival of 80 % or more, while a
  starting deck is clearly harder at each tier (×1.69 → ×1.91 → ×2.92). So a tier is felt, and the build is what
  makes it survivable.
- T4 sits at the band's low edge (×1.21); the next step up is 3 units, width 6 with a climax width 5 (measured in the
  screen, `docs/design/v2/heat_m2/task3_screen.json`).
- Under E11 the steps were ×1.31 / ×1.41 / ×1.36 and the B1 veteran sat at ×1.00 (history).
- Inert levers (measured): the step mix, +1 hit on Packets or Payloads, climax width 5, a 4-unit climax. Unit HP is
  untested.

Rewards are base × 1.7^(tier−1).

**Campaign growth levers** (structure in place, content later):
- **Territory:** node types and node upgrades (§3.2: each upgrade raises the node's own effect a step).
- **Sites:** Site objectives and Exploit kinds.
- **Raid:** the Tide's defense deck, grown by assets, station cards and star DOSEs.
- **Profile:** unlocks (classes, home variants, nodes).
- **Difficulty:** the ICE ladder.

### 11.6 Exploits & the breach
- **The breach:** it needs 3 Exploits, a Rank 3 operative, and it launches from an owned T3 Site (every T3 links to
  the Genome Core), so T3 is on the win path. After one failed breach you can retry. If the retry fails
  too, every held Exploit is spent, the Exploit Sites become re-take runs, and the Genome Core answers: a **Core raid**
  is queued at once with a home hit of 50 (M10: it supplies 39-52 % of campaign losses, so the climax can lose).
- **Genome Core HP:** +25 % per INFECTED card at the breach, counting at most 2 (+50 %).

| Exploit | Effect |
|---|---|
| Intel | Opens every locked Grid link, halves the Bloom's fight-turn pace, shows the Bloom gap at every node, and reveals the Genome Core's lineup at the breach |
| Breach | Bloom setback 1000, a free cross in the HQ ladder, and the Genome Core fight has one wave fewer |
| Virus | Bloom pace × 75 %, and the Genome Core's waves enter wounded −1 HP |

The Genome Core's effects are placeholders until the enemy design pass.

### 11.7 Pacing targets
- Netrun about 15 minutes (about 5 fights of 4-5 turns); raid about 5 minutes.
- Fastest possible campaign: 8 runs (a floor). Average: about 15 runs, about 4 h.
- About 3-4 raids on the old 8-run fast path and about 6.7 on average (M9; 7.6 in M8): raids come every 13 Heat gained (§7.1); a MAJOR
  crossing queues the raid early and resets the count (one pending raid at most; Heat crossed inside a raid fires at
  the next netrun's close).
- **Campaign loss and length, current (M11 bots on M10 `Q5w_B`, chip-free as the build ships; 1000 campaigns per
  mode):** careful loses 10.2 %, okay 16.0 %, hungry 23.6 %, good 7.4 %; about 15.7 runs. The four M11 bots are the
  measuring standard from here: careful skips Elites and claims little, hungry takes every Elite and claims wide, good
  plays lookahead fights and spends the ghost on the raids it would otherwise lose. Most of the good-vs-okay raid gap
  is ghost use. The wild Safehouse card names its type at placement (§3.2); resolved as any-type instead, okay loses
  17.9 % and good 11.1 % (a smaller skill gap), so the named rule is kept.
- **Still open (M11):** no hungry payoff measured met its target: each Elite's +2 Heat brings raids that cost more
  than the rewards tried.
- **R2 adopted (M11 `PK_j12_Y`, designer 2026-10-30):** the layer-4 jack-out below 12 HP is back (§4.2; it cuts novice
  deaths by 22 points against the M11 base) and the home hit is 12 / 20 / 26 / 44 / 48 (§7). Campaign loss: careful
  11.0 %, okay 15.6 %, hungry 22.5 %, good 8.3 %; about 17.4 runs per campaign.
- **R3 adopted (M12 `T1_P3c8`, designer 2026-10-30):** each Elite win adds one typed GUARD card to the raid defense deck (up to 8 per
  campaign, §7.2) and the first home-hit band is 13 (table 13 / 20 / 26 / 44 / 48). Campaign loss: careful 8.9 %, okay 14.4 %,
  hungry 17.5 %, good 6.6 %; runs per campaign 18.1 / 17.5 / 18.9 / 16.8; raids 6.7 / 7.9 / 8.9 / 7.8. The risk ladder is held
  (hungry loses about 3 points more than okay). **Still open:** hungry wins in more runs than okay in every M12 variant (18.9 vs
  17.5): no defense-side payoff shortens hungry's campaign, because it dies more and every payoff is spent after the fact; fewer
  runs would need a netrun-side payoff (Rank, Schematics), which M11 showed fails on the raid axis.
- **M10 (bots before M11, for reference):** okay 16.0 % (19.8 % with Godot-measured fight costs), careful 11.7,
  hungry 18.1, good 13.5; home hit in 37 % of raids, clean 37 %; CITY LOST 3.4 %; the Core raid gives 52 % of okay
  losses. Without Firmware chips the M9 rules lose 28.8 % (okay), so the package is also the chip-free difficulty
  fix.
- **History (M9 campaign sim with every 2026-10-29 rule and round 7's five changes, chips on; 1000 campaigns
  per mode, 50 % spend, home hit 8 / 15 / 20 / 36 / 44, Racks 16 / 26 / 42 / 74):** okay play loses 10.0 % and wins in
  about 13.6 runs; careful 11.8 %, hungry 11.7 %, good (lookahead-2 fights) 9.9 %. Home is hit in 47 % of raids, clean
  24 %. The fastest win is 10 runs (the 8-run floor holds). Before the re-tune the five changes together dropped okay
  loss from 12.7 to 1.6 % (biggest easers: Hold → SET, Firewall Relays on T1 Sites, SPREAD). M8 for reference: okay
  12.7 %, careful 11.1 < okay < hungry 14.5, good 7.8. Deaths are about 0.9 per campaign, failed breaches included (M9; 1.7 in M8). Every M9 loss is BREACHED in a raid:
  CITY LOST is 0.0 % in every mode, and a failed breach cannot lose the campaign.
- **Breach survival** (T4 veteran, okay, 7-fight ladder): 60 / 38 / 22 % at 0 / 1 / 2 INFECTED (M8).
- **Still weak (§13.16):** with the five changes the raid is the only lever left that sets loss, and its re-tune
  erases the careful < okay < hungry order (careful ≈ hungry > okay) and the fight-skill gap (good ≈ okay); hungry
  routing wins nothing measurable; Rank 3 binds the breach mildly (players wait about 1.7 attempts per campaign for it, M9). M10 fixes careful < okay and gives the breach and CITY LOST teeth (above).
- **Home is hit in about half the raids** (M9 home gate: a typed sentry before home now answers a ROUTE type; 2
  sentries cover 2 of the 3 candidate types). Making sealed B a STREET would cut it to 34 % but is an extra rule.

### 11.8 ICE difficulty (20 cumulative levels; ICE 5 = the average-player tuning target)
| ICE | Adds |
|---|---|
| 1-4 | Heat gain +10 %, one Heat-objective Site fewer, more elites, prices +10 % |
| 6-9 | Heat sinks −15 %, the Adjuster in 2 Routers in 3 (as Heat 50; stacks to every Router if both), death Heat +5, Genome Core +25 % HP |
| 11-13 | A starting Bug card (0 RAM, drains 1 RAM, exhaust; a Mainframe can remove it), opening hand −1, repairs +25 % |
| 16-18 | Exploits +5 Heat, PURGE at 90, the Genome Core gets one wave more |
| 5, 10, 14, 15, 19, 20 | Reserved for Tide-side entries, set by the raid design pass |

---

## 12. Technical Architecture (summary)
- Godot 4.7, GDScript.
- A deterministic pure-logic core (RefCounted classes under `scripts/core/`) wrapped by Nodes that follow **Signal Up,
  Call Down**.
- Content as `Resource` `.tres` files; runtime state in separate state objects; seeded RNG streams; JSON saves.
- On `game-v2`, the Waves core is ported from `docs/design/v2/waves_e12b/sim.py` (knobs `E_E12=trig2,set`,
  `E_T2EX=E,K,R`) with tests: preview == resolve, seeded
  replays, rewind never crosses the draw.
- Full detail: `TECH_SPEC.md`.

## 13. Open Items
1. **Netrun pacing:** the E11 census set run HP, lineups, card prices and the REST (§2.10). The Bloom is retuned
   to Waves fights (§4.3); still open: the HQ ladder's Bloom re-run.
2. **Enemy design pass:** Solace units with a corporation identity, the Adjuster and Genome Core as a Waves boss,
   tier scaling and Appendix A.
3. **Build layer content:** Firmware chips and Daemons (§6).
4. **Stars:** the challenge set and its reward table (§2.11).
5. **Skill ceiling (E12 adopted 2026-10-29, overnight call):** Router Trigger reach is ring +2 only, the player sets
   next turn's step, and Router climaxes are at most 3 wide (§2.3, §2.7). E12b: lookahead-3 beats lookahead-2 by
   +2.5 points (se 1.05, n 70; seed blocks range -0.3 to +6.7, so the gap is real but thin). Ring +1 reach holds
   while the Adjuster is on the board (§2.7), which covers every Elite and Rack. Still open: good-player survival (§2.10: 82.5 % without jack out, 88.4 % with; target near 100), novice 10 % (25.6 % with the M9 single jack-out point; 33 % with the old two points; target 15-40), and the okay-to-good gap at Routers shrinks (+1.5 points, was +4.0).
   E12's earlier +2.7 gap was mostly a planner that could see unrevealed sectors; the fixed planner is in waves_e12b.
6. **Tide:** Heat 75 "raid strength" and ICE 5 / 14 / 19 are inert for the Tide (raid design pass). Asset cards stay in
   the deck after the asset is deployed.
7. **More classes** after the vertical, starting with a class passive on a Waves hook.
8. **Story path scripts,** voice casting, localization.
9. **Raid rules changed on the GDD side (designer 2026-10-29, Q1 / Q3 / Q5):** one fall rule, SHIFT, SACRIFICE cut,
   clean defense −5 Heat, raids by Heat gained. The raid code still has the old rules (port list, item 12); the
   INTEGRATION_DECISION oracle numbers predate home 50 and damage 5-43 and need the Phase 1 re-measure.
10. **Port notes:** `rank_reward_data.gd` is wheel-shaped; the port adds the §5.3 lever fields (Firmware socket, slice
    refit, passive, station card; the HP pip reward is retired, §13.12). The Waves sim has no Firmware or Daemon hook points yet, so build growth is
    unmeasured (§6).
11. **Implant bricking** is now the death rule: run HP is implant integrity (§2.10).
12. **v2 rules ahead of the code** (port list, round-2 critic): REST 30 % (config 35); the §4.3 Bloom numbers and the
    INFECTED cap; the Heat 50 Adjuster rule (config `ht_50` text still says "+1 resistance"); `ht_75` text promises an
    inert "raids 25 % stronger"; stationing on post, clean-defense Rank and wounds (§5.4); the single DOSE object
    (code keeps `BloomState.doses_held` apart from Tide DOSE cards); the cadence raid's source tag
    `TERRITORY_CLAIM`. INTEGRATION_DECISION's DOSE and early-ROUTE numbers are superseded by §7 and config.
    2026-10-29 additions: the Q5 renames (Halo, Scorch, lash, Glitch, barrier); INFECTED as Bug cards at launch and
    no Bloom nudge; raids by Heat gained (R 13) with a 5-netrun backstop; clean defense −5; final-Rack-only Rack Heat;
    MAJOR re-arm; one fall rule; SHIFT; SACRIFICE cut.
    Round-5 additions: config `solace_tide_hand_base` / `hand_heat` (hand 4 growing with Heat) → fixed 5; config PURGE
    home hit 43 → 35 and HUNTED 29 (unchanged); clean = no Site newly TAKEN; responses HOLD / SHIFT / JAM; patrols cut.
    Round-6 additions: config Cycles 10:1 → 40:1; Rack Schematics 10/17/29/50 → 16/28/47/80; Adjuster HP 12 at T3 / T4; breach waves T4 full ring; `elite_heat` 1 → 2;
    COOL cut (M10); the M6 fall rule and clean rule; the T3 launch; the run HP rank reward is retired
    (the §11.5 veteran rows still carry 31 / 32 / 33 from B1); the waves_e12 prototype still draws Jammer / Ring / shield.
13. **Tier feel for veterans (designer 2026-10-29, Q6):** done (§11.5): veterans at ×1.21-1.31 of T1 with 80-87 %
    survival; starting decks ×1.69-2.92. Re-check when the real chip list replaces the B1 placeholders.
14. **Heat (designer 2026-10-29, Q1 / Q3 / Q4):** adopted and measured (M2, §11.4): the average campaign ends near
    88 and 39 % touch 100 late; raids fast 3.5 / average 9.35 at R = 13. Still open: Bug-card deaths are not yet fed
    into the Heat model.
15. **Campaign pacing and the economy:** set (M4, §11.7). Still a model: Cycles spent do not strengthen the deck in the
    sim, so the 75 %-spend loss is overstated; the intended path is a player plan, not a rule.
16. **Weak campaign links (M6, M9):** clean defense 24 % of raids (M9, clean ≤ 1 DOWN); the M9 re-tune flattens
    careful / okay / hungry and good / okay (§11.7); still open: a hungry-only reward (the Elite and layer-4
    chips buff every route), Rank as a gate (it is a reward ladder in practice), and the sim's Rank has no cap.

---

## Appendix A — Vertical Slice Content (placeholder until the enemy design pass)

### A.1 Breaker
- **Tower:** BURST, SHIELD, TURRET, SHIELD, BURST, REPAIR. Each slice has 2 HP.
- **Starting deck (13):** Nudge ×2, Spin2 ×2, Spin3, Strike, Shove, Pull, Twist, Scorch, Trigger ×2, Brace.
- **Run HP:** 30 pips (§2.10).
- **Station card:** D GUARD.

### A.2 Solace units (T1)
The units are the five in §2.3, plus the Claims Adjuster as the optional boss (§2.5).
- Normal waves draw Packets 55, Worms 20, Glitches 25 and Payloads 15 (weights).
- The climax is a Payload plus 1 unit (normal fights), or a Payload plus 2 units or a single Halo 30 % of the time (Elite and Rack, §2.3).

### A.3 Defense deck (Tide)
- **Start (8):** D GUARD ×2, N GUARD ×2, E GUARD, D SHIFT, E SHIFT, N JAM.
- **Asset cards:** Turret D GUARD, ICE Lock N JAM, Decoy E SHIFT.
