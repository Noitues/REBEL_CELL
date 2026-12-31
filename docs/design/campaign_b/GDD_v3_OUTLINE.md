# GDD v3 outline (Campaign B port; slice S0a, 2026-11-14)

Headings and stubs only. `docs/GDD.md` is NOT edited yet; it becomes v3 slice by slice (PORT_SPEC section 8) and the old text
moves to `docs/design/v2/GDD_v2_archived.md`. Sources: `ENGINE_ORDER.md` = `tools/proto_web/export/ENGINE_ORDER.md`;
`export/<file>` = `tools/proto_web/export/data/<file>`; rulings cite the DECISIONS / memory date. Words follow `NAME_MAP.md`
once the designer approves it. **Everything about raids is PROVISIONAL: the designer has not approved the raid rules or
screen (PORT_SPEC section 0, open item 1).** Fights were played on a phone on 2026-11-13 ("fine"); no human has played a full
campaign since V15.

## 1. Overview
- 1.1 Pitch: guerrilla war crawl to the corp HQ; netruns take territory, the corp raids to retake it. Source: rulings
  2026-11-05 (war vision), 2026-11-11 (claimed sites).
- 1.2 Design pillars: exact forecast and nothing hidden, no forced health loss, every build viable and countered, data driven.
  Source: PORT_SPEC sections 1 and 9; rulings 2026-11-10, 2026-11-12, 2026-11-14.
- 1.3 Structure: campaign > site > street (netrun) > fight; raid on claimed sites. Source: PORT_SPEC section 0 table.

## 2. Combat: Takeover (fight)
- 2.1 The wheel and segments (12, owner, integrity). Source: ENGINE_ORDER A1; `export/wheels.json`.
- 2.2 Turn flow: play phase, END TURN. Source: ENGINE_ORDER A2, A3.
- 2.3 Cards, energy, hand, innate, ++ rider. Source: ENGINE_ORDER A2; `export/cards.json`, `junk.json`.
- 2.4 Statuses and segment types / protocols. Source: `export/statuses.json`, `protocols.json`.
- 2.5 Corp plans, walls, seals, CRUSH, surge (WAVE). Source: ENGINE_ORDER A3.11; `export/plans.json`.
- 2.6 Escalation and ramp, strength rows (tier only). Source: ENGINE_ORDER A3.3, A3.14; `export/strength_table.json`;
  ruling 2026-11-10, 2026-11-12.
- 2.7 Boss phases and variants. Source: ENGINE_ORDER A2.6; PORT_SPEC section 12.
- 2.8 Win, lose, health loss (the exact rule, no forced loss). Source: ENGINE_ORDER A4, A5; ruling 2026-11-14.
- 2.9 Exact forecast. Source: ruling 2026-11-10; PORT_SPEC 4.1.
- 2.10 Display rules (unusable card red and why; masked fight types). Source: playtest 2026-11-09, 2026-11-13.

### 2 draft: rules text (slice S3b, from ENGINE_ORDER A1 / A2; content lists are generated, not typed here)
**Start of a fight.** The wheel has 12 segments. Segment 0 is yours (a NODE at the start integrity); the other 11 are the
corp's, their types from the wheel's layout (padded with NODE, one shuffle on the fight stream), each at its type's
integrity plus the strength row's bonus. The strength row depends on the site tier and node type only, never on your
build. Implants set their start statuses; the draw pile is shuffled, innate cards are drawn first into the opening hand.
**Playing a card.** A card can be played when the fight is on, it is not unplayable junk, no lock card (HANDSHAKE) in
hand forbids it, you can pay its health cost (uniques) and its energy, its own rule holds, and (if it is aimed) a legal
target exists: an adjacent card needs a corp segment next to one of yours, an ours card one of your segments, a corp
card any corp segment, a corpv card an infected one; a sealed corp segment is never a target. When a card cannot be
played the hand shows it red with the reason. Cost: the printed cost of its tier, less content cuts (first card while
ZERO DAY holds, POWER cuts, TEMPO on the first card), less the build's MARK cut, plus the wheel's kind tax and TOLL;
after the free-card limit a zero-cost card costs 1. X cards spend all your energy. Paying moves the card to the discard
(or exhaust) pile, then the card's operations run in order, then the after-play riders (a replay power, kept marks,
POWER hooks, implant hooks), then the card's kind is counted, the boss phase is checked (owning enough segments moves the
boss to phase 2, which adds integrity to every corp segment, and phase 3), and the fight ends when you own all 12 (won)
or none (lost). Undo takes back cards of this turn only.
**Damage.** A hit on a corp segment is changed by the content's modifiers in a fixed order (statuses such as FOCUS,
STATIC, EXPOSED; implants; POWERs; area bonuses), then by seals, shields, BULWARK and GUARD (on your side), then lands.
A segment broken to 0 integrity changes owner at the flip integrity; taking one in the play phase adds to CHAIN and
gives the chain energy; the take hooks run (implants, POWERs). Carried hits (TETHER, BRITTLE overkill, THORNS) do not
carry again.

### 2 draft: END TURN (slice S4, from ENGINE_ORDER A3 / A5)
**END TURN.** The corp's turn resolves in a fixed order: last turn's corp seals drop and the start-of-END-TURN effects run
(OVERWATCH, OVERSEER, TEMPO ENGINE, LEDGER, AUTODOC, spreading marks); then ownership is noted (it is what health is
counted against); unspent energy and junk in hand act (OVERCHARGE, LEAK), marks tick (TRACKER); virus ticks on corp
segments, CORRODE ticks, virus ticks on yours, and the wheel's own clears run (QUARANTINE, scrubbers, PURGE); a boss
DEFUSE step removes time bombs, then your charges count down and go off; the corp's walls of last turn fall; the wheel
spins (JAM stops it, REVERSE and NUDGE change it) and each pointer fires your segment under it or arms the corp type
under it, escalation arms more types, and every corp segment of each armed type runs its protocol unless the type is
disarmed (a wheel that spins back does it a second time); SPAWNERs brood; the plan step of the turn runs (JAM stops it):
strikes, statuses, junk shuffled into your draw pile, shields, retakes, WALLs and SEALs for your next turn, a CRUSH or
WAVE locked last turn lands; the boss CORE fires in phase 3 and LOCK ON segments fire; every unsealed corp segment next
to one of yours counterattacks it; the boss phase and the escalation step (+integrity on every corp segment) apply;
your seals and walls end, statuses tick down, the turn counter rises. Then health is lost (below), the fight is won when
you own all 12, the hand is discarded, the next turn's energy is set and you draw back to your hand size.
**Health.** You lose 1 health for each segment you owned when END TURN began that the corp owns at its end (a segment
lost and taken back inside the same END TURN costs nothing), plus each BURN card in hand; TRACED doubles that and
clears; a CRUSH or WAVE that takes a segment adds its penalty; SHROUD absorbs what it can. Holding no segment at the end
throws you out: 8 more health, and you re-enter on segment 0. At 0 health the fight is lost. There is no turn limit.
**Forecast.** Before you end the turn the screen shows exactly what END TURN will do (it is END TURN itself, run on a copy
of the fight): what each pointer, protocol, plan step, tick and status does to each segment, in order, and the health,
owned and thrown-out totals.

## 3. Campaign
- 3.1 Sites and tiers (3 of 5 tier 3, then HQ). Source: ENGINE_ORDER D5; `export/campaign.json`.
- 3.2 Claim, contested, retake, take-back. Source: ENGINE_ORDER C4; ruling 2026-11-11.
- 3.3 Heat and raid marks (25 / 50 / 75, PURGE 100). Source: ENGINE_ORDER C1; `export/campaign.json`.
- 3.4 HQ integrity, win and lose. Source: ENGINE_ORDER C4b, D6; ruling 2026-11-08.
- 3.5 Profile, session log, saves, restart. Source: playtest 2026-11-11; PORT_SPEC 4.1.

### 3.x Campaign section draft (slice S7, 2026-11-15; raids PROVISIONAL, the port's rules as the page plays them)
- **Start.** A seed builds the city: 5 chains of 3 tiers of sites (tier 1 open), Heat objectives, the Corp HQ east; the
  player picks 2 of the rolled operatives (class, traits, starter weapons); recruits join from the map (free while the
  cell is short of `crewPlaces`, else `recruitCost`).
- **Netruns.** An operative launches from its station (HQ or a claimed site) at a site next to it; from HQ it may also
  run remote next to any claimed site for `remoteHeat`. A won street claims the site (assets from the banked fights,
  the next tier opens, a tier 3 site gives its hack) and the runner may advance into it. Heat rises with clears,
  hacks and elites; restation costs Heat or rising credits unless the pin rule frees it.
- **Raids.** Crossing Heat 25 / 50 / 75 queues a raid that starts when the street ends. It is a site raid on the claimed
  site with the most launches since the last raid (else the latest claim, else our HQ): the operative stationed there
  fights at the site, neighbors support, the rest sit out; the briefing sets each defense slot's kind (off its own kind
  costs after `slotFree`), may evacuate the target (the site is lost, no fight) and brings credits. Heat 100 is the
  PURGE: everyone is recalled to HQ for a road raid. A lost site raid takes the site back (never HQ damage); a road raid
  that reaches HQ costs flat HQ integrity per tier, capped at `hqRaidCapPct` of the max. A held raid vents Heat, pays
  `creditsClean` and offers relics. Operatives keep level, XP, talents, their starter weapons' stars and their best
  merged drafted weapons (one more with PACK RAT).
- **End.** HQ integrity 0 loses; losing every operative loses; extracting `hacksNeeded` hacks opens the Corp HQ street,
  whose boss decides the campaign.
- **Saves.** Any move can be saved and loaded; old or foreign saves are refused with the reason; a fight or a raid can
  restart from its start (same seed).

## 4. City and netruns (the street)
- 4.1 City (3D city, claimed / contested / corp markers). Source: ART_CANDIDATES 3.1; DECISIONS 2026-11-14.
- 4.2 The 8-node branching street, node kinds, run health. Source: ENGINE_ORDER D1-D3; `export/street_gen.json`;
  ruling 2026-11-10.
- 4.3 Rewards, shop, removal, upgrade, transform, rising prices. Source: `export/campaign.json` prices; ruling 2026-11-12.
- 4.4 Uniques and implants (roll 33 / 66 / 100). Source: `export/uniques.json`, `implants.json`.
- 4.5 Events (Terminal). Source: existing event content (reworked at S10).

### 4 draft: the street (slice S5, from ENGINE_ORDER D / E5 / E6; numbers are levers, named here by lever)
- **Shape.** A site visit is one street: `streetDepth` layers (`hqDepth` at the Corp HQ, `reclaimDepth` for a
  reclaim) of `streetMin`..`streetMax` nodes, each linked forward to one to three nodes of the next layer; every node of
  a layer is reachable. The last node is a SERVER RACK (the BLOCK SERVER boss at the HQ); layer `rackMid` holds a mid
  RACK. Elites appear on layers `eliteFrom`..`eliteTo` (`elitePct`, more at the first raid mark), one MAINFRAME on
  layers `mfFrom`..`mfTo`, more MAINFRAMEs (`mfExtraPct`) and TERMINALs (`terminalPct`) in layers with two or more
  fights. Each fight node has a corp wheel (tier 1: the three basic wheels; tier 2+: every wheel, at most `archMax`
  of each); from tier 2 a layer may hold a counter wheel (`counterPct`), never the only way through. The strength row
  of a node is `stTier<site tier><a|b|c>` by layer band.
- **Masking.** With `maskTypes` on, the street map shows only regular versus elite; the wheel shows when the fight
  opens (default ruled at G3).
- **Run health.** The runner starts at `runHp<class> + runHpPerLv x (level - 1)` (less the max-health cost of a
  unique in the deck) and carries it over the whole street: no refill. It heals at a MAINFRAME (patch: `patchHeal` for
  `patchCost`, `patchStep` more each time), a TERMINAL (`termHeal`) and the mid RACK (`rackHeal`).
- **Fights.** The fight's strength comes from the node tier and type only, never from the build; Heat at the second
  raid mark and the HQ boss add corp integrity. A won fight pays credits for segments held over the per-type cap
  (`creditsPerSeg`, at most `creditsOverCap`), an elite or mid RACK adds `heatElite` Heat. The reward: 3 cards
  (`rewardClass` of them from the runner's class pool, rarer when rich: elites and racks), 2 implants after an elite or
  rack, a POWER pick on the last tier 3 RACK (`bossPrep`), and the unique roll there.
- **Unique roll.** Every tier 3 RACK visit counts; the chance is `uniquePct1` / `2` / `3` (33 / 66 / 100 %), one per
  campaign (`uniquePerCampaign`); the offer (`uniqueOffer` uniques) leads with the build that dominates the deck.
  Taking a unique pays its cost (junk cards, max health, ...).
- **Banking and loss.** Credits and fights are unbanked until a RACK banks them (and the deck as it stands). A lost
  fight loses the unbanked loot and adds `heatDeath` + tier Heat; the safety net (once per campaign) restores the deck
  of the last bank, else the operative is lost for good.
- **MAINFRAME.** Three cards to buy (flat `priceCard<rarity>`), one implant for sale (its own price), upgrades (+ then
  ++, rising per operative use), removals (rising, never below 6 cards), transforms, implant upgrades (rising per
  implant upgraded), patches; the first visit of a tier 1 site gives one free card action. A TERMINAL offers an implant,
  a heal, or two free upgrades.

## 5. Operatives
- 5.1 Model: own deck per operative, class, traits, permanent loss. Source: `export/classes.json`, `traits.json`; rulings
  2026-11-10, 2026-11-12.
- 5.2 Classes (4) and talents. Source: `export/classes.json`, `talents.json`.
- 5.3 Recruit, roster, rank. Source: ENGINE_ORDER D; `export/campaign.json` recruit.

## 6. The build: cards, implants, uniques
- 6.1 Builds and tags (12). Source: `export/builds.json`; ruling 2026-11-10 (every build viable, every build countered).
- 6.2 Reference decks per tier (tuning target). Source: `export/ref_decks.json`; ruling 2026-11-12.
- 6.3 Build diversity levers. Source: `export/levers.json`.

## 7. Raids (PROVISIONAL, not designer-approved)
- 7.1 When raids fire (Heat marks, interlude in a street). Source: ENGINE_ORDER C1-C3.
- 7.2 The four steps: INCOMING, CREW + SHOP, PLACE, WATCH. Source: PORT_SPEC section 0; ruling 2026-11-07.
- 7.3 Layouts on real city streets, validator. Source: `export/layouts.json`; ruling 2026-11-11; PORT_SPEC section 7.
- 7.4 Operatives, weapons, mods, devices, emplacements on claimed sites. Source: `export/weapons.json`, `mods.json`,
  `devices.json`, `emplacements.json`.
- 7.5 Corp units, doctrines, scaling by Heat. Source: `export/units.json`, `doctrines.json`, `raid_levels.json`.
- 7.6 Round resolution (8 ticks). Source: ENGINE_ORDER B.
- 7.7 Roles and chains. Source: `export/roles.json`, `chains.json`.
- 7.8 Aftermath: HQ damage only if the front reached the HQ, retake, take-back. Source: ENGINE_ORDER C4; ruling 2026-11-08.
- 7.9 Readability checklist (binding for the screen). Source: PORT_SPEC section 7.3; ruling 2026-11-13.

### 7 draft: the raid round (slice S6, from ENGINE_ORDER B; PROVISIONAL, numbers are levers)
- A raid runs on a grid layout: corp paths from entries to our HQ (or to a site in a site raid), operatives and beside-
  the-road devices next to the road, road devices on it more than `gap` cells past the front; the entrance camp and the
  no-go zone beside lost road are closed. A layout is legal only if the validator accepts it (every refusal is a reason).
- Each round plays 8 ticks: ranged shots, operative acts (from weapons, mods, traits, talents, synergies and chains),
  unit moves, walls and devices. A unit reaching the HQ is a breach and costs flat HQ integrity; nothing else damages it.
- Round end: the front per path moves, kills pay credits and XP, devices overrun by the front are lost, then income,
  interest and the next shop. The result is facts: units, killed, leaked, front kept, HQ integrity, rounds.

## 8. World and narrative
- 8.1 Tone, the Cell, Solace (first corp; the rest hibernated). Source: existing GDD 8 (kept); ruling 2026-10-19 (one corp at a time).
- 8.2 Corp content generic vs Solace. Source: ART_CANDIDATES 3.9; `NAME_MAP.md`.

## 9. UX and visual direction
- 9.1 Visual baseline per ART_CANDIDATES picks (STYLE_GUIDE / ART_BIBLE updated only from approved picks, S9). Source:
  ART_CANDIDATES.
- 9.2 Fight readability, raid readability (see 7.9), Heat feedback, input (mouse and keyboard at text 1.0). Source:
  CLAUDE.md scope; playtest notes.

## 10. Audio
- Kept from GDD v2 section 10 unless the designer rules otherwise.

## 11. Economy and balancing
- 11.1 Resources (credits vs Cycles / Schematics: open, NAME_MAP). Source: `export/campaign.json`.
- 11.2 Prices and rising-price rules. Source: ruling 2026-11-12.
- 11.3 Tuning method: reference decks, tier-only strength, 10-20 % loss for OK decks. Source: ruling 2026-11-12; PORT_SPEC 10.
- 11.4 Pacing targets (a campaign of several hours). Source: ruling 2026-11-10 (converge on mainline structure).

## 12. Technical architecture (summary)
- Data driven, three layers; ProtoRng; golden parity; importer. Source: PORT_SPEC sections 1, 4, 5. Full text in TECH_SPEC.

## 13. Open items
- PORT_SPEC section 10 (items 1-8, 10) and the name map questions. Source: DECISIONS "Open questions for the designer".

## Appendix: generated content lists
- A.1 Cards (per class and rarity), A.2 implants, A.3 uniques, A.4 junk, A.5 statuses, A.6 wheels and plans, A.7 strength rows,
  A.8 weapons, mods, devices, emplacements, A.9 units, doctrines, chains, roles, A.10 layouts. Generated from the data by a tool,
  not typed. Source: `export/data/*.json` through the importer output (S1).
