# Campaign B: stationed cells (proposal, designer 2026-11-14)

Status: **proposal for a prototype comparison. Not a ruling, not in the port scope.** Nothing here is built.
The port (PORT_SPEC.md) carries the game as it is at v36 until the designer rules on this.

## 1. The fiction

- Corp systems are closed local meshes. They cannot be reached from across the city, only through a physical
  tap within a block or two.
- A claimed site is a safehouse with a tap. The operative stationed there **is the cell**: they live there,
  run the rig and jack in from it. (Ruled 2026-11-14: the stationed operative is the one jacking in.)
- A netrun is that operative working hop by hop through the neighborhood mesh to the target: the 8-node
  street. Winning turns the target into a new tap. Territory grows block by block.
- Every run leaves a trace. Heat is the corp narrowing down where the signal comes from. A raid is the corp
  arriving at that address, so whoever is stationed on its road fights where they stand.
- Nobody runs around the city. To attack somewhere new, a cell moves there first.

Already explained by this, with no rule change: own deck per operative, a lost netrun costs the operative
(traced and burned at the rig), claimed sites are where raid defenses go, raids come at Heat thresholds.

## 2. Today (v36), for reference

Crew of 3 (`CREW`, `crewPlaces`). 5 chains of T1 / T2 / T3 sites (`cityChains`), 3 T3 hacks open the corp HQ
(`hacksNeeded`). Any operative may run any open site. A raid takes the cheapest road from the corp HQ to our
HQ (`routeCostOwn`), the whole crew fights it, claimed sites on the road hold slots (TURRET, FIREWALL, ...),
and a raid that reaches HQ takes back the last claimed site on its road (`raidTakeBack`). Raids at Heat 25 /
50 / 75 / 100.

## 3. Core rules (the same in every variant)

1. **Stations.** Every operative is at exactly one station: our HQ or a claimed site. Lever `stationCap`
   (operatives per site, default 1; HQ has no cap). A new campaign starts with everyone at HQ. A recruit
   arrives at HQ.
2. **Reach.** A netrun is launched by one operative against a site **adjacent to their station** (next along
   the street graph; HQ is adjacent to the T1 sites it touches today). A claimed site with nobody in it is a
   dormant tap: it still holds its slots, it launches nothing. Lever `reach` (default 1).
3. **Advance on a win.** The winner chooses: stay, or move the cell forward into the site just taken. Free.
   This is the normal way cells move, so pushing a chain needs no extra clicks.
4. **Raid roster.** Operatives stationed **on the raid's road** fight, each deployed at their own site.
   Operatives at HQ fight at HQ. Operatives off the road sit the raid out. Lever `reinforce` (default 1):
   an off-road operative within this many streets of the road joins at the nearest road site.
5. **Empty sites.** A claimed site on the road with nobody in it is held by its slots only. Retaking follows
   today's rules, so an unmanned frontier is what the corp takes back.
6. **Exact forecast.** The map always shows the next raid's road, who will fight and where, who will sit
   out, and every pin with its reason. Nothing hidden.
7. **No dead ends.** HQ is always a tap and always legal to return to at a raid's end, so a legal netrun
   always exists while one operative lives.
8. **A burned rig.** When an operative is lost in a netrun, the site they ran from goes dormant (it stays
   claimed). No added penalty: losing the operative and the reach is the cost.

## 4. The pin: three variants to compare (lever `pinRule`)

A pin holds an operative at their station. Every pin clears when the next raid has resolved.

| | Rule | Plays like | Risk |
|---|---|---|---|
| **A: locked cells** | An operative moves only by advancing on a win (rule 3) or in the regroup right after a raid (everyone may restation freely once). No other movement. | Where you push is where you stand when the raid comes. Hardest commitment, least clicking. | With a crew of 3 a bad raid road cannot be answered at all: reads as unfair if the road is far from where the last wins happened. |
| **B: paid restation** | Anyone may move between stations at any time for a cost. Cost options, pick one: `restationHeat` (default 4; moving a cell is noticed) or `restationCost` credits rising by `restationStep` per move since the last raid (a repeatable action, so it rises). | Always an answer, at a price. Gives credits or Heat a real use. | Busywork if cheap; identical to A if dear. Needs one clear price on the button. |
| **C: last runner fixed** | Only the operative who ran the most recent netrun is pinned. Everyone else restations freely. | Lightest. The question each turn is "who do I leave exposed here?" | Close to today's free-for-all with a crew of 3: two of three always move for free, so the raid roster is nearly always full. |

Recommended starting point for the comparison build: **C's pin with B's price on everyone else**, at a Heat
price (`pinRule` 3). The last runner cannot leave, the others can come to help but each move brings the next
raid closer. A, B and C stay selectable so all are played before a ruling.

## 5. Other ideas (each its own lever, all off by default)

1. **The trace picks the road** (`raidToTrace`). The raid's road is the cheapest road home that passes the
   site with the most runs launched since the last raid. The corp follows activity, never the build, so it
   stays inside the "corp never aims at the build" ruling. Makes "where did I make noise" a decision.
2. **Dug in** (`dugInPct`). An operative who has not moved since the last raid fights with a small bonus at
   their site (they know the block). Rewards holding ground; the counterweight to advancing every win.
3. **Relay link** (`relayLink`). Two stations adjacent to each other may send one card or one weapon across
   before a raid. Gives clustered cells a use beyond the roster.
4. **Shared rig** (`stationCap` 2). Two operatives in one site: one runs, the other covers. The cover adds a
   small pre-fight benefit shown in the forecast (for example one extra card in the opening hand). Strong
   stack, thin map.
5. **Site kind matters to the runner.** The slot kind already on a claimed site gives the operative stationed
   there a matching edge on runs launched from it (RELAY: one free reroll at the first reward, CACHE: credits
   on a win). Makes "which site do I run from" more than adjacency.
6. **Evacuate** (`evacuate`). Before a raid, a pinned operative may abandon the site: it is lost without a
   fight, the operative walks to HQ. A way out of a fight that cannot be won, paid in territory. Fits
   "runner loss permanent" by giving a choice instead of a forced loss.
7. **Crew size.** Stationing only bites if there are more fronts than cells and more than one cell to place.
   Test `crewPlaces` 4 beside 3; with 3 the choice space is small.

## 6. What it touches

- **Campaign rules:** station per operative, reach check on netrun launch, advance on a win, pin state,
  raid roster from stations. New levers above; all default to today's behavior when `stationing` is 0.
- **Raid:** roster and deployment come from stations instead of the placement phase. Short-handed raids
  become normal, so raid strength must be checked against a road with one or two defenders plus slots. The
  hand-made reference crews (`ref_crews.json`) need a "stationed" version per tier.
- **Map view:** operative markers on sites, reach highlight for the selected operative, pin badge, the raid
  road with the roster on it.
- **Economy:** restation price (B), recruit arrival at HQ. `recruitCost` and `recruitFreeShort` stay.
- **Rulings check:** no forced health loss (none added); nothing hidden (rule 6); corp does not read the
  build (idea 1 reads locations only); runner loss permanent (unchanged); raids work on any street layout
  (stations are graph nodes, nothing assumes a grid); no wall of text (pins and roster are markers on the
  map).
- **Port:** if ruled in, it is a campaign-rules slice after G2 with its own golden campaigns; the prototype
  export gains `stations` in campaign state and the new levers.

## 8. Rulings and overnight calls (designer 2026-11-14, evening)

Designer rulings on section 7:
1. Reach from HQ: **any site adjacent to our network** (any claimed site), not only the T1 sites beside HQ.
2. Off-road operatives **sit out** (`reinforce` default 0).
3. Restation price: **both**: the player pays Heat or credits, their choice on each move.
4. Crew of **4** (`CREW` 4, `crewPlaces` 4).
5. Extras in: 1 (the trace picks the road), 6 (evacuate), 7 (crew 4). Extras 2 to 5 are **out**.
6. Build it now in the prototype (v37).

Calls made by the coordinator overnight (designer asleep; each is a lever, all open to overrule):
- A stationed operative reaches sites adjacent to **their own station**. An operative at HQ runs **remote**
  through the network to any site adjacent to it, and a remote run adds `remoteHeat` (default 4) on launch: a
  longer signal path is easier to trace. Without a difference between remote and local runs the best play
  is everyone at HQ, and stationing means nothing outside raids.
- Default `pinRule` 3: the last runner is pinned, everyone else may restation at the price. A, B, C
  selectable in the dev menu.
- `stationing` 1 by default in v37; 0 restores v36 exactly.
- Prices: `restationHeat` 4, or `restationCost` 10 credits rising by `restationStep` 5 for each paid move
  since the last raid.
- Runs launched from HQ do not count toward the trace that picks the road (every road ends at HQ anyway).

## 7. Open questions for the designer (answered in section 8)

1. Does an operative at HQ reach only the T1 sites next to HQ (proposed), or any site next to any claimed
   site (HQ as a long-range rig, weaker runs)?
2. Do off-road operatives sit out entirely (proposed, with `reinforce` 1), or always join at HQ?
3. Restation price in B: Heat (proposed) or credits?
4. Crew of 3 or 4 for the comparison?
5. Which of the section 5 ideas go into the first comparison build? Proposed: 1 (trace picks the road) and 6
   (evacuate); the rest wait.

## 9. Site raids (designer 2026-11-15: "try your second idea"; two operatives per site ruled OUT)

Problem measured in v37: raids were built for a full crew with role synergies, and stationing spreads the
crew one per site, so the Heat 75 / 100 road raids mostly fail short-handed.

Change (lever `siteRaid`, default 1 in v38; 0 = v37 road raids):
1. The raids at Heat 25 / 50 / 75 hit **one address**: the traced site (the claimed site with the most
   netruns launched from it since the last raid; ties by site id; no launches: the most recently claimed
   site; no claimed site at all: a small raid on HQ). Shown on the map ahead.
2. It is a **small fight** on the streets around that site: short lanes in from the neighboring sites the
   corp still holds, fewer rounds, waves sized for one defender with the site's slots (`siteRaid*` levers,
   never read from the build).
3. Defenders: the operative stationed at the target. Coordinator call, lever `siteRaidSupport` 1: operatives
   stationed at sites **adjacent** to the target join from their side (they are next door). Everyone else
   sits out. 0 = the target's operative alone.
4. Held: the site stays, Heat vents as today. Lost: the site is taken back, its operative falls back to HQ
   (not lost), no HQ damage (the raid never reached HQ). A dormant target is defended by its slots only.
   Evacuate still gives the site up without a fight.
5. **The PURGE at Heat 100 is the full-crew fight at HQ**: the corp has found the safehouse, every operative
   is recalled and fights there on the full road, placed freely as in v36. HQ damage as today.

## 10. No raids inside a street (designer 2026-11-15, v39)

Designer, to the port session: "I think we will stop the mid netrun raids, as i dont want the conflict."
Built as lever `raidWaitStreet` (default 1): a raid never starts inside a street; one whose Heat threshold is
crossed during a netrun waits and fires when the street ends (won, lost or left), after the claim and the
advance choice. 0 = v38 (fought as an interlude between two street nodes, the runner sits out). This closes
the open question about the runner sitting out of a site raid.
