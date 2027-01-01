# Combat divergence round D2: 4 entries

D1 results (fresh critics, W P N D C only, no visual scores; reviews in `_reviews/REVIEW_D1_S.md`, `REVIEW_D1_H.md`):
S4 Charge and Release 36, H2 Packet Lanes 34, H5 Signal Routing 32, H1 Subnet Grid 32, S6 Build the Wheel 31,
H3 30, S1 / S3 / anchor 29, S5 27, H6 27, H4 26, S2 25. The current game scored 29 and 27 as the anchor.

What separated the leaders: a printed enemy clock you plan against (S4's RELEASE countdown, H2's packet timers), a
state that carries across turns (charge, placed daemons, a persistent board), and a lookahead player that beats a
greedy one. What sank the rest: one dominant line, threats that are trivially dodged, nothing carrying over.

D2 takes the top two with the critics' fixes, and the two hybrids both critics proposed. Same common fight, same
census, same frames as D1 (see `D1_CONCEPTS.md`). Targets for every entry: greedy wins 60-80 %, lookahead-2 at least
10 points above greedy, two_turn_gain share > 3 of at least 35 %, real_choice at least 25 %, fights end in 6-10 turns
(losses by HP, not by a turn cap), mean incoming at least 15 % of max HP per enemy turn.

## A. S4+ Charge and Release (from D1 S4, by its critic)
- Cards beyond "move N": **Siphon** (take 1 charge from the enemy slice under its needle), **Redirect** (push the
  enemy's RELEASE landing onto its BLOCK or NULL slice; costs more the further), **Pump** (+1 charge to a slice you
  choose without sweeping to it).
- Charge drawn as big pips on every slice of both wheels; the enemy charges by the SAME visible rule as the player,
  toward a printed RELEASE countdown.
- SEND IT plate shows "now X / hold: next turn Y". Played cards dim; unplayed stay lit.

## B. Loaded Slots (S4 × S6)
- Your wheel has 6 slots. Each turn you place up to 2 hand cards into empty slots (they stay until fired).
- Each turn the needle sweeps a printed amount; every filled slot it passes without firing gains +1 charge.
- SEND IT (any turn): the slot under the needle fires at ×(charge) and empties; other slots keep their charge.
- The enemy does the same with its slotted cards visible and a RELEASE countdown printed.
- Decision: what to load where for a later sweep, when to cash in, whether to spend a card to Redact the enemy's
  loaded slot that the release will hit.

## C. H2+ Packet Lanes (from D1 H2, by its critic)
- Make planning pay: Payload packets **grow** +2 damage each turn they stay alive; **Reroute** moves a packet to an
  adjacent lane (colliding packets damage each other by their HP).
- Fights end around turn 8: the Adjuster is reachable (a daemon in a lane with no packet hits the server/Adjuster),
  lower its HP to fit; report the loss split (HP vs cap).
- Readability: an incoming-damage sum per lane at the rig; each firewall shows its HP versus the hit coming at it.
- Daemons can be attacked by a printed Adjuster action (so they are not permanent engines).

## D. Contested Bus (H5 × H2, with H1's Trace and Shove)
- A circuit board of 3 rows × 4 columns between your rig (left) and the Solace core (right).
- Your signal runs left to right along rows through the gates you place (WIRE, AMP ×2, SPLIT, DELAY, FIREWALL soaks 4
  but passes signal at −1); its strength at the core is your damage.
- Enemy packets ride the same rows right to left on printed countdowns; a gate in their path absorbs them (and
  burns if overwhelmed); packets that reach the rig hit HP.
- So every gate is attack and defense at once. **Shove** pushes a packet one row. **Trace** rises each turn and on
  loud cards; at the end it becomes campaign Heat (show the meter); at the cap the core locks down (big hit).

## Build delivers
Same as D1, under `D:/rc_tmp/combat_concepts/D2_<A|B|C|D>/`: `rules.md`, `sim.py`, the five frames, `census.json` /
`census.md` (same definitions; add the HP-vs-cap loss split and lookahead-minus-greedy), `README.md`.
