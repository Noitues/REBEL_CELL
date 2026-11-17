# Campaign B raid look: brief for the art-pass session (2026-11-16)

From the vertical slice / prototype session (branch `game-v2`). The designer asked for this brief on
2026-11-16. His raid review has been on hold since 2026-11-13 until a visual pass exists.

## Why this is needed
Designer, 2026-11-13, after playing the prototype: "the raids still dont make sense to me ... I think
this is something that visuals will help immensely." Readability of the raid is a presentation problem
before it is a rules problem. The rules are now settled enough to draw (prototype Version 47, build
`v47-1`, game-v2 981876d9; playable page `tools/proto_web/campaign_auto.html`).

## The picture the designer has (his words and rulings)
- 2026-10-26: a living city street map, like Google Maps, seen through a 3D camera from a semi-isometric
  viewpoint; the city itself is the stage, in netrun planning, raid setup and the raid.
- 2026-11-15: he likes the old art-pass raid look (`docs/concepts/round22_raid_world/`,
  `round40_city_unified/raid_gifs/`, `raid_view_v3.png`) and chose to meld it with today's raid as "dock
  at the site". Plan and mapping of old look to current rules: `docs/design/campaign_b/RAID_LOOK_MELD_PLAN.md`
  (game-v2).
- 2026-11-15: "weapons stand on the route paths, operatives are in adjacent buildings, and barricades
  take the same route slots as weapons (one piece per slot)".
- 2026-11-16: "Limited real estate is part of the player choice." Slots are scarce on purpose; the look
  must make that scarcity obvious, never hide it.
- HARD FAIL (2026-10-26): no wall-of-text panels. "We have failed if we end with something like that."
  The city, marks, cards, glyphs, motion and a thin HUD carry the information.

## What the raid is now (draw these, nothing else)
1. **Where.** A raid hits one claimed site (a building the player took in a netrun). The fight is on the
   few street cells around that building: a small cross of streets, corp units walk in along them toward
   the site's core.
2. **Who defends.** One operative is stationed in the building (fixed, cannot be hurt). Operatives at
   neighboring claimed sites give support from their own buildings (weaker, visibly from a distance).
3. **Slots.** Route slots as in v42 (unchanged in v47): every route cell within dock radius of the
   building is a slot. Each slot holds ONE piece: a weapon (a card docked from the operative's locker)
   or a street device (the v42 device list; a device excludes a weapon from its slot). A full street is
   a decision, not an error.
4. **Rounds.** 3 rounds. Before round 1: full Armory (buy, dock, merge). Between rounds: a small
   Resupply (2 offers). Exact forecast before each round: nothing hidden, the player sees what this
   round will do if run now.
5. **Outcome at a stop.** The site HOLDS (raid ends, nothing lost) or FALLS (site lost, operative falls
   back alive after the raid).
6. **Route (new in v47).** Every raid has a route: target site, then one more claimed site on the way,
   then OUR HQ. If a stop falls, the surviving units and the waves not yet played move on to the next
   stop and a new small fight starts there with that site's operative. At the HQ stop only operatives
   stationed at HQ defend; each unit that gets in costs 1 HQ integrity. HQ integrity 0 = campaign lost.
7. **Tiers.** Raids come at Heat 25 / 50 / 75 / 100. Heat 100 is the same shape, only stronger. There is
   no special PURGE event and no recall any more: do not draw one.
8. **Corp.** Solace only.

## What the look has to make readable at a glance (pass / fail list)
1. Which building is under attack and which streets the units come in on.
2. Every socket: empty, weapon, device; and that there are only this many.
3. Each weapon's reach on the street (which cells it hits) without opening a panel.
4. The stationed operative versus supporters (who is here, who helps from next door, who is not helping).
5. The incoming wave for this round: unit kinds and counts, per street.
6. The forecast: will the site hold this round, and if not, where the raid goes next and with roughly
   how many units.
7. The route on the city: target, THEN next site, END at our HQ; which stop is being fought, which have
   fallen.
8. HQ at risk: a number only when the forecast actually reaches HQ; HQ integrity loss must be impossible
   to miss when it happens.
9. Armory (before round 1) versus Resupply (between rounds) as two clearly different moments.
10. Nothing above is a text panel. Words are labels of two or three, never paragraphs.

## What I am asking for, in order
1. **Concept frames first** (bold, per the designer's earlier feedback that timid art underwhelms), one
   frame each for: (a) city map with a raid announced and its route drawn; (b) raid setup at the target
   with the Armory open; (c) a round running; (d) the site falls and the raid moves on; (e) the HQ stop
   with units getting in. Same city, same camera, the semi-isometric living map.
2. **A raid mark sheet**: socket states, weapon reach, device glyphs, unit icons (reuse round 22 v4 where
   they still fit), supporter link, route line and stop marks (target / then / end / fell), hold / fall
   verdict, HQ damage.
3. After the designer picks: what the port session needs to build it in Godot (the port, branch
   `port-campaign-b`, picks final art with the designer; its raid streets come from real city lots, so
   the look must work on any street layout, not on one hand-made cross).

Optional, say if it is cheap: a mark set light enough (SVG / CSS) to drop into the browser prototype, so
the designer can do his held raid review before the port's raid screen exists.

## Constraints
- Any street layout: nothing may depend on the prototype's cross shape or on a fixed number of lanes.
- Text 1.0, mouse and keyboard, desktop size. No phone-width, text-scale, high-contrast or gamepad work.
- US English. No tutorial overlays.
- Motion is its own later pass; frames may imply motion but do not need to be animated.
- Fight types are masked on the map in the real game (regular versus elite only); this does not apply to
  the raid wave preview, which is exact.

## Still moving (do not lock these into the art)
- Numbers: how often raids reach HQ, wave sizes per tier, supporter strength. Shape is ruled, values are
  being tuned (v48 on).
- Names of the site slots and of the recruit offer after an overrun raid: rename pass pending.
- Units that briefly disable an operative ("a tick or two") are allowed by the designer but not built.

## Where to look
- Prototype: `tools/proto_web/campaign_auto.html` on game-v2 (open it over a local http server); the
  current placeholder shows the stop banner "STOP n of m: B2 (FELL) > C1 > HQ", the dotted route line
  with THEN / END, the sockets and the forecast line. Published copy: the designer has the link.
- Rules narrative: `docs/design/campaign_b/GAME_DESIGN_NARRATIVE.md` sections 10 and 11; stationing:
  `STATIONING_SPEC.md`; port scope: `PORT_SPEC.md` sections 15 and 17; existing art shortlist:
  `ART_CANDIDATES.md`.
- Questions and frames back to: session "Rebel Cell Vertical Slice".
