# Campaign B: melding the raid rules with the round 22 / round 40 raid look (plan, 2026-11-15)

Status: **option 2 built as v40 and ruled in by the designer 2026-11-15 ("I like the design, but the data needs tuning"); in the port scope (PORT_SPEC section 15); balance in progress.**

Sources reviewed (art-pass, `D:/rc_art/art-pass/docs/concepts/`): `round40_city_unified/raid_gifs/index.md`
(31 locked raid interactions), `round40_city_unified/raid_view_v3.png`, `round40_city_unified/NOTES.md`,
`round22_raid_world/` (station beacons, station bonuses, unit icons v4, slow / repair fields).

## 1. What the old design is

- **The board is the network.** CORE (home) and the claimed sites are nodes, joined by links that follow the
  streets. Corp vehicles enter at entry sockets and drive pencil-drawn routes A / B / C to a target.
- **Defenses are cards docked on nodes.** A hand of sticker cards (TURRET, RAILGUN, FLAK ARRAY, DECOY, TAR
  PIT, ICE LOCK) is dragged onto node sockets; the model stands up on the node. One setup phase, then START
  DEFENSE, then 30 steps of playback.
- **Operatives support a node.** A stationed operative is a class beacon on the safehouse roof. They give
  that node a station bonus (damage aura, slow field, field repair, sniper, drones); levelled, the bonus
  runs down the links to the neighboring nodes.
- **Everything is forecast.** A dashed ring and an "IF IT RAN NOW" terminal re-project the result on every
  drag. Routes are drawn before placing.
- **Losses are on the node.** Node health drains, the node is disabled, then TAKEN; a threat reaching CORE
  drains HOME.

## 2. What already matches (more than expected)

Since v37 / v38 the prototype has moved toward this design without aiming at it:

| Old look | v39 rule | Fit |
|---|---|---|
| A stationed operative is a beacon on a safehouse | One operative per claimed site (`stationCap` 1) | Same thing |
| Levelled bonus runs down the links to neighbors | Adjacent stationed operatives join a site raid (`siteRaidSupport`) | Same thing |
| Raid framed on a few nodes around a target | Site raid: a small fight on the streets around the traced site | Same thing |
| CORE (home), HOME drains when reached | PURGE at HQ; HQ damage only when reached, flat | Same thing |
| Heat spotlight circles the EXPOSED node | The traced site is marked on the map ahead of the raid | Same thing |
| Routes drawn before placing, "IF IT RAN NOW" | Exact forecast, nothing hidden | Same thing |
| Node TAKEN, burnt socket | Site taken back, reclaimable one tier easier | Same thing |
| DECOY re-routes, TAR PIT holds, ICE LOCK freezes | Devices: DECOY, LURE, GATE, TAR, SHOCK, BARRICADE, SENTRY, MINE | Same family |
| TURRET / FIREWALL RELAY / VAULT node kinds | Site slots: TURRET, FIREWALL, RELAY, NODE, SPAWNER, CACHE | Same family |
| Unit icons: FAST / HEAVY / SPECIAL / FLYING | Corp units: Bike, Drone and the rest, with speed, smash, armor, air | Remap |
| Wave cleared, packets flow home | Round end, credits, raid shop | Needs a look |

## 3. The one real difference

In the old look **the defense is the piece and the operative is the buff**. In v39 **the operative is the
piece and the weapon is the buff**: the operative stands on a street cell and fires the weapon they carry.

Proposed meld: **an operative's weapons are the defenses, and the operative is the one running them.**

- The operative is the beacon on their site. They do not stand in the street.
- Each weapon they own is a card. In setup it is dragged from the hand and docked on a socket near their
  site; the weapon's model stands up there and fires from there with its own reach.
- The operative's level, traits and talents apply to every weapon docked at their site, exactly as they
  apply to a carried weapon today. Class pairing stays: a weapon of the operative's class type gets the
  pairing bonus (shown as the class color on the card rim). Merged weapons show the "upgraded" double rim.
- Class signature shows as the old station bonus decal on the ground (aura, slow rings, repair column).
- A supporter next door docks their weapons on their own side, along the link between the two sites.
- Devices and barricades stay street pieces (tar, decoy, gate, mine on the links). Site slots stay the
  node's own kind.
- A dormant site is a node with no beacon: slots only, no hand.

Fiction: the cell lives at the tap, so its guns are bolted to that block. The operative is on the roof with
the rig, running them. This also answers narrative mismatch 1 (where raid weapons live between raids).

## 4. How deep to go: three options

| | What changes | Cost | Risk |
|---|---|---|---|
| **1. Skin only** | No rule changes. The operative's cell is drawn as beacon + weapon model; devices as street decals. | Art only; goldens unchanged. | Operatives are still placed on street cells, so the beacon is not on the roof and the "dock a card" gestures have nothing to dock. |
| **2. Dock at the site (recommended)** | The operative is fixed on their site. Weapons are placed separately on sockets within a radius of that site (lever). Stats math unchanged. | One prototype round (lever `dockRule`, 0 = v39), re-size the site raid tables, new goldens, one port handler. | Placement gets one more piece per weapon; with merges the hand could be busy. Operative targeting / being hit in a raid needs a rule if it exists today. |
| **3. Old rules whole** | Node health, cascade, routes that pick the weakest node, 30 steps, one setup phase. | Throws away the tuned autobattler, rounds, shop, merges, role synergies. | Loses what the designer has approved since 11-08. Not recommended. |

Recommendation: **2**, with these borrowed from the old rules because they cost little and carry the look:
- sockets are **street intersections** around the site (the designer asked for a grid with intersections on
  11-11), so placement is "which corner does this gun cover";
- every range is drawn while a card is held (gif 02), and the forecast ring re-projects (gif 07);
- the raid shop between rounds becomes the old "wave cleared" beat: packets flow home, new cards land in
  the hand.

## 5. Old-look items with no rule today (keep or drop, designer's call)

1. Node health as a number that drains (today a site is lost by position: the front passing it).
2. Disabled node and cascade along links.
3. Frozen link (nothing routes or shoots across it).
4. Operative station bonus as its own thing, separate from weapons (today class shows through traits).
5. Eight classes in the art (Breaker, Ghost, Rigger, Botnet, Wrecker, Hivemind, Phantom, Overclocker)
   against four today (FIXER, GUNNER, HACKER, SAPPER): the beacons need a mapping or new emblems.
6. 30 steps in one playback against rounds with a shop between.

Default if not ruled: drop 1 to 3, fold 4 into class traits, map four beacons (5), keep rounds (6).

## 6. Steps

1. Designer rules on section 4 (and section 5 if he wants any of it).
2. Prototype v40 behind `dockRule`: operative fixed on the site, weapons docked on intersection sockets,
   ranges drawn on pick-up, PURGE as the full network with the four beacons at HQ. One agent.
3. Re-run the v38 sizing tables (alone / +1 / +2 / dormant at Heat 25 / 50 / 75; PURGE with 4 / 3 / 2).
4. Designer plays v40. His feel is the gate.
5. If kept: regenerate the export, tell the port session (a rules delta in the raid handler plus goldens),
   and send art-pass one brief: re-fit the round 40 compat layer from the round 19 six-node layout to the
   site-raid cross and the PURGE road; card stickers and socket models for the 25 weapons and 11 devices
   (five models exist); four class beacons; unit icons v4 for today's corp units.

## 7. Not checked

- Whether operatives can be hit or blocked as pieces in today's raid engine (matters for option 2).
- How many weapons an operative can field at once, so how full the hand gets.
- The gifs were read from the index sheet and the notes, not frame by frame.
