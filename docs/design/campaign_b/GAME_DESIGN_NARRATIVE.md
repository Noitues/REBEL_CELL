# REBEL_CELL, Campaign B: the game told from the fiction down (draft for the designer, 2026-11-14)

Status: **draft.** It describes the game as built at v36 plus the stationed-cells layer being built as v37
(STATIONING_SPEC.md). Each rule is given as what it is in the world first, then as the mechanic. Section 9
lists where the fiction and the mechanics still disagree: those are the adjustments to rule on.

## 1. The premise in one paragraph

A corporation runs the city through closed neighborhood networks: every block's cameras, locks, payroll and
security hang off a local mesh that cannot be reached from outside the block. You are the handler of a
rebel cell: four operatives and a safehouse. You cannot out-gun the corp, so you take the city one block at
a time: put an operative inside a block with a tap on the mesh, break the next block's server from there,
and move in. Every break-in leaves a trace, and when the trace is good enough the corp sends people down
the street to the address it points at. Hold what you took, find three of the five keys to the corp's own
server, and break it before the corp breaks you.

## 2. Who is who

| In the world | In the game |
|---|---|
| **You, the handler** at the safehouse. You see the whole city and give the orders. | The player. The city map is your board. |
| **The cell's edge: you read the corp's dispatch.** Your first tap was on their scheduling feed. | The exact forecast. Every corp action in a netrun, every raid's road, wave and timing is shown ahead. Nothing hidden. |
| **Operatives.** Each one both jacks in and carries a gun; their class is how they do both. | FIXER, GUNNER, HACKER, SAPPER. Each has their own deck (netruns) and their own weapons, level and talents (raids). |
| **The safehouse.** | Our HQ, with HQ integrity. At 0 the campaign is lost. |
| **A tap.** A rig wired into a block's mesh, with a cot beside it. | A claimed site. |
| **A cell.** An operative living at a tap. | A stationed operative (v37). |
| **The corp's district hubs.** | The 5 chains of tier 1 / 2 / 3 sites. |
| **The corp's own server.** | The corp HQ street and the BLOCK SERVER boss. |

## 3. Taking a block: the netrun

**World.** The operative jacks in at their tap and works outward through the neighborhood: a junction box,
a clinic's records terminal, a fence who sells from behind a firewall, a guarded relay. Then the block's
server itself. They are physically in a chair, three streets away, with the corp's countermeasures running
through their nervous system.

**Game.**
- The run is a **street**: 8 nodes in layers, with branches. The runner picks one node per layer: fights,
  elites, shops, terminals, safehouses. Fight types are masked in the real game (regular or elite only).
- A fight is a **wheel**: the server's 12 segments. The runner starts with one and wins by owning all 12.
  Cards break, hold and convert segments. The corp's plan for the wheel is shown ahead, step by step.
- **Runner health** is the operative's body on the rig. It carries across the whole street with no refill.
  Health is lost only through play: segments the corp takes back, and the few cards that say so.
- No turn limit. A server that is left alone escalates, softly and to a cap.
- **Junk** is corp countermeasure code pushed into the runner's deck during the fight.
- **Implants** are the operative's wetware; **unique cards** are one-off exploits pulled from tier 3
  servers; **card rewards** are what the operative learned from the server they just broke.
- **Winning the last rack** claims the site: it becomes a tap. The runner may move in (v37).
- **Losing** (health 0) means the corp traced the chair. The safety net (a dead-man switch that cuts the
  line) saves the operative once; after that the operative is gone for good, and the rig they ran from goes
  dark.

## 4. Where you can strike from: stations and reach (v37)

**World.** A mesh is only reachable from next door. A cell can hit the blocks beside its own tap. The
safehouse can also drive a run through the whole chain of taps you hold, but a signal that crosses half the
city is easier to follow.

**Game.**
- Every operative is stationed at HQ or at a claimed site (one per site).
- A stationed operative runs against sites adjacent to their station.
- An operative at HQ can run **remote** against any site adjacent to the network, for extra Heat.
- A claimed site with nobody in it is a **dormant tap**: it relays, it holds its defenses, it launches
  nothing.
- The last operative to run is **pinned** at their station until the next raid is over: their trace is
  fresh and moving them would lead the corp to two addresses. The others may move, paying in Heat (movement
  gets noticed) or in credits (a clean car and a driver).
- So the campaign decision is where your four people live: forward, where they can strike and where the
  raid will come; or back, where they are safe and slow.

## 5. Heat: the trace

**World.** Heat is how close the corp is to an address. Every run adds to it; lying low lets it cool.

**Game.**
- Heat rises with each netrun finished, each elite taken, each lost fight, each lost runner, each remote
  run and each Heat-paid move. It falls when you lie low (bought at a safehouse or HQ), when a raid has been
  fought, and at the Heat-objective site.
- At Heat 25, 50 and 75 the corp raids. At 100 it sends the PURGE, the largest raid.
- From the second raid on, every server in the city is tougher; from the third, raid units are.
- The corp never reads your build and never scales off it. It follows your noise, not your deck.

## 6. When they come: the raid

**World.** A strike team leaves a corp site and walks the streets to your safehouse, by the road that
passes the tap you have used most since their last visit (v37). Whoever lives on that road fights at their
own door, with the turrets and barricades you built there. Whoever lives elsewhere hears about it
afterward. If the team gets through, it hits the safehouse and takes a tap back on the way out.

**Game.**
- The raid is an autobattler on the street grid: corp waves enter in rounds along the road, your
  operatives, their weapons, site slots (TURRET, FIREWALL and the rest), devices and barricades shoot and
  hold.
- Operatives on the road fight at their station; operatives at HQ fight at HQ; the rest sit out (v37).
- Before the raid, a cell on the road may **evacuate**: the tap is given up without a fight and the
  operative falls back to HQ (v37).
- Between rounds you spend credits in the raid shop; weapons pair with operatives by class and merge.
- HQ takes damage only if corp units reach it, a flat amount per raid tier.
- A raid that reaches HQ takes back the last claimed site on its road. Unmanned, undefended sites the
  front passed are contested and can be retaken.
- Operatives earn levels and talents from raids. Raids must work on any street layout.

## 7. The arc of a campaign

1. **Foothold.** Four operatives at the safehouse. The first runs are remote, into the tier 1 blocks. The
   first cells move out.
2. **Spreading.** Each district is a chain: tier 1, then 2, then 3. Tier 3 servers hold a **hack**: a key or
   a weakness of the corp's own server (kill switch, armor strip, overvolt, black market, floor plans).
3. **The first raids** teach the cost of living forward: the road follows your activity.
4. **Three hacks** of five open the corp HQ. Which three you took shapes the last fight.
5. **The BLOCK SERVER.** One operative runs the corp's own street and breaks the boss wheel. Win: the
   campaign is won. A short-handed cell faces a harder server.
   **Core rule (designer 2026-11-30):** each tier 3 site you hold switches off one boss ability, and the map shows
   which. Lose the site to a raid and the ability is back. The benched operatives each give one assist in the fight.
6. **Losing:** HQ integrity 0 or no operative left. A lost BLOCK SERVER run costs the operative and starts an
   immediate, extra-tough Heat 100 raid: survive it for another attempt, fail it and the campaign is lost.

## 8. Why the two halves need each other

- Netruns are how you gain ground, cards, implants and hacks. They make Heat.
- Heat brings raids. Raids are how you keep ground, and how operatives level.
- Stations tie them together: the operative who is strong on the wheel is the one standing in the doorway
  when the strike team arrives, with whatever you gave them to hold it.
- Permanent loss cuts both ways: a runner lost on the wheel is a gun missing at the next raid, and a tap
  gone dark.

## 9. Where fiction and mechanics still disagree (to rule on)

1. **Raid weapons.** If a cell lives at a tap, its guns live there too. Check what a raid keeps today: the
   engine notes say weapons are not carried between raids unless a relic says so. Fiction wants a locker per
   operative that persists. (Related ruling 11-08: weapon inventory, manual merges.)
2. **The raid shop between rounds.** Buying during a firefight has no story. Options: call it a fixer's
   drop (cheap, cosmetic), or move most buying to before the raid at stations and keep only a small
   mid-raid resupply.
3. **Shops inside a netrun.** A "fence behind a firewall" works for cards and implants; removing and
   upgrading cards mid-run reads better as a terminal where the runner rewrites their own tools. Naming
   only.
4. **Lie low** is bought with credits. In the fiction it is a cell going dark. Idea, not built: an
   operative may lie low instead of acting, cooling Heat; it costs tempo instead of money.
5. **The safety net** has no name in the world yet: "dead-man switch" is proposed above.
6. **Recruits** cost credits and appear after raids. Fiction: someone on the block saw you hold it. Fits a
   held raid better than an overrun one; today an overrun can also offer one (lever `recruitAfterOverrun`).
   Naming or rule, designer's call.
7. **Remote runs.** The premise says a mesh is reachable only from next door; the ruling lets HQ reach the
   whole frontier. The relay story (the signal rides your own taps, and is easier to trace) covers it, but
   only if remote runs carry a cost. Today's call is `remoteHeat` 4. If that is set to 0 the stations stop
   mattering outside raids.
8. **A raid can interrupt a street.** Fits now (the runner pulls the jack and picks up the gun), and the
   pinned runner is exactly who is at that door.
9. **Site slots** (RELAY, NODE, CACHE, SPAWNER) are named for network things but act in the street fight.
   Naming pass when the raid look is done.
10. **Who the corp is.** Five corps exist in data (Halcyon, Meridian, Solace, Vantor, Orbis). The premise
    above works for any of them; what differs per corp (doctrine, wheels, look) should be stated in the GDD.

## 10. Rulings on section 9 and the open list (designer 2026-11-15, evening)

1. Raid weapons **persist per operative** (a locker at their site). Mismatch 1 closed.
2. The raid shop: **most buying moves to before the raid at stations; a small mid-raid resupply stays.**
3. Corp ranged fire against the operative at a site: not ruled. He does not want a separate "beacon" piece:
   the operative influences nearby things, and that is an operative ability. Clarification asked.
4. Sockets: he read them as item slots and proposed one per operative level. Clarification asked (sockets
   are street positions; weapon slots are a separate count).
5. Remote runs: measure (a) a higher Heat price and (c) HQ reaches only the sites next to HQ. His preference
   is (c).
6. Pin rule: **settle on the default** (last runner pinned, the rest pay). The other variants are dropped.
7. Recruits: **keep the offer after held and overrun raids**; rename the overrun one.
8. Losing a site to a retake: **leave as is.**
9. **Every enemy has a set sequence** so players can learn it and tuning runs are easier; altered sequences
   come later as harder difficulty levels. **A sequence must not open with a killing blow**: opening damage
   is allowed, under a threshold. The opening segment must survive turn 1 with nothing played.
10. Lie low: he needs a reason for it and a precise "when" before keeping it. Answer owed.
11. WARDEN with TOLL: coordinator's call (soften, at the netrun tuning pass).
12. Boss variants stay **off**: one boss, one vertical game, before spreading out.
13. Fight types masked by default from the port's **third gate**.
14. Economy check: **go** (after the raid balance).
15. Netrun tuning gaps: **after the port lands.**
16. Names approved: "dead-man switch" (safety net); a terminal for mid-run card removal and upgrade, a fence
    for cards and implants; site slots renamed in one pass when the raid look is settled.
17. **Solace only.** Every other corp's design and narrative is hibernated. The core loop's story is the
    same for any corp.

## 11. Rulings 2026-11-16 (morning, after v42 to v44)

1. Remote runs: **option (c)**. A cell at HQ runs only the sites next to HQ (`remoteReach` 1 becomes the
   default; in practice no remote runs).
2. Supporter strength: coordinator decides (no designer opinion).
3. Site-raid street: **limited real estate is part of the player's choice.** No extra slots, no longer
   street.
4. **A fight has little to no randomness on the corp side.** Setup and sequence are fixed for the whole
   fight: an **opening sequence** of turns, then a **loop** that repeats for the rest of the fight, and an
   **enrage sequence** once a turn threshold is reached. The only randomness is which enemy is faced. This
   replaces seeded spin sequences and the v42 runtime opening guard: the opening rule (no killing blow,
   start segment survives turn 1) is checked against the authored data.
