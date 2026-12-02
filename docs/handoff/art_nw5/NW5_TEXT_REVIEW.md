# Netrun wedges: text review, round 1 (Direction B "Spray stencil")

Each type: how it looks at rest (2D), how it turns 3D when it acts, and the animation. Reply per type: OK, or what to
change. Visuals come after we agree here.

## The shared rule (all eight)
- **At rest (2D):**
  - **Ours:** a spray stencil of the device on torn paper, acid overspray at its edges, flat and matte.
  - **Corp:** the same device as a clean printed plate (cold steel ink on slate), crisp and flat.
  - The device turns with the wheel. The type word shows on hover only.
- **When it acts (3D):** the flat device **lifts off the wedge and becomes a small 3D model** of itself, about 1.3x its size,
  lit by the scene. It works its mechanism in 3D, then **folds flat back** into the stencil or plate.
  - **Ours:** the model is a paint-coated object, its acid coat showing the overspray texture.
  - **Corp:** the model is machined steel with a slate finish.
- **Rhythm of every action:** pop-up (0.12 s) → wind-up → fire / contact (short freeze) → follow-through → fold flat (0.12 s).
- **What it leaves behind** is 2D marks on the wedges (holes, frost, a lock), so the wheel stays readable while it spins.
- **Lengths** stay 0.5–1.0 s at normal speed, and half that at 2x.

## When a wedge acts (designer ruling 2026-12-02, port DECISIONS 1664f78e8)
- **Every wedge acts every turn, both sides:** each wedge acts once at END TURN.
- **A wedge under a pointer acts twice:** two full activations, not a doubled number. The animation plays twice, with the
  second play a beat quicker.
- This applies to ours (ruled 2026-11-26) and now to the corp's. The old "a pointer arms the corp type" rule is gone. The
  game build still shows it until the prototype change syncs.
- **No action on the flip:** a wedge that just changed hands does nothing until the next END TURN.
- **Your neighbours / corp neighbours:** the wedges on either side of it that belong to that side.

| Type | Integrity | Ours: when it acts | Corp: its protocol |
|---|---|---|---|
| TURRET | 5 | 2 damage to each corp neighbour (3 with a GUNNER) | VOLLEY: 3 damage to each of your neighbours |
| NODE | 4 | 1 damage to each corp neighbour (2 with a GUNNER) | TRACE: 1 damage to each of your wedges within 2 |
| RELAY | 4 | +2 integrity to each of your neighbours | REPAIR: +2 integrity to each corp neighbour |
| CACHE | 2 | you draw 2 payloads | LOCKOUT: you draw 1 fewer payload next turn |
| FIREWALL | 4 | +1 integrity to each of your neighbours | SCRUB: clears all virus from itself and its corp neighbours, +1 to each corp neighbour |
| ICE | 6 | +1 integrity to itself | INFECT: 1 virus on each of your neighbours (ticks 2 a turn) |
| SPAWNER | 5 | +1 energy | REINFORCE: 2 damage to each of your neighbours, then retakes the weaker one if it has 3 or less |
| CORE | 8 | 1 damage to every corp wedge | OVERRIDE: +1 integrity to every corp wedge, 2 damage to each of your neighbours |

FIREWALL also has a **passive** on both sides: a wedge next to a FIREWALL of its own side takes 1 less from every
single-target hit.

## Taking and losing a wedge (the panel being drawn now)
- **We take it:** a stencil drops onto the corp plate. An acid spray bursts through it as overspray mist. The stencil
  peels away, leaving the device sprayed on. Two or three drips run toward the rim.
- **They take it back:** a corp solvent wipe (a squeegee band, cold white, no hands) sweeps across. The paint smears and
  lifts off as acid flakes and bits, the clean plate shows through, and it ends on one gleam.

---

## 1. TURRET: twin sentry gun
- **Action:** ours 2 damage to each corp neighbour (3 with a GUNNER); corp VOLLEY, 3 damage to each of your neighbours.
- **2D:** a dome on a short mount, with two barrels pointing along the rim toward both neighbours. The two round "eyes" are
  gone, replaced by **one horizontal slit**, so it no longer reads as a face.
- **3D:** the dome and barrels become a small swivel gun on a ring mount.
- **Animation (your example):**
  1. The barrels **tilt up**.
  2. The dome does a short **left-right search swivel**, as if it is readying its aim.
  3. It locks on.
  4. It fires: the barrels **compress inward** (recoil) as tracers fly out to both neighbours, 3 a side for the corp and
     2 for us. Muzzle flash, brass casings flick out.
  5. The barrels ease back out, it swivels to centre, and it folds flat.
  6. Bullet holes stay on the hit wedges for the turn.

## 2. NODE: antenna mast
- **Action:** ours 1 damage to each corp neighbour (2 with a GUNNER); corp TRACE, 1 damage to each of your wedges within 2.
- **2D:** a lattice mast with signal arcs, one a side on ours and two a side on the corp's (its reach).
- **3D:** a mast with a small dish at the top.
- **Animation:**
  1. The mast **extends** one section (telescopes up).
  2. The dish **rotates** to face along the rim.
  3. A ping ring runs along the rim, and every wedge it reaches gets a bracket on its number.
  4. Hits tick near first, then far.
  5. The dish spins home, the mast retracts, and it folds flat.

## 3. RELAY: knife switch on a junction box
- **Action:** ours +2 integrity to each of your neighbours; corp REPAIR, +2 to each corp neighbour.
- **2D:** a box with a raised lever and a cable leaving each side.
- **3D:** a box with depth and a real hinged lever.
- **Animation:**
  1. The lever **swings up** past open; the box leans back slightly.
  2. It **slams shut** with a spark at the contacts.
  3. Current pulses run down both cables to the neighbours, which relight with a green +2.
  4. The lever bounces once, and it folds flat.

## 4. CACHE: padlocked strongbox
- **Action:** ours you draw 2 payloads; corp LOCKOUT, you draw 1 fewer payload next turn.
- **2D:** a flat strongbox with a padlock on the front. Nothing points sideways (it doesn't touch its neighbours).
- **3D:** a box with a hinged lid and a hanging padlock.
- **Animation:**
  - **Corp (LOCKOUT):** the box shudders and the lid kicks. The padlock **snaps off and is thrown in an arc off the wheel**
    onto your draw pile, where it clicks shut and hangs until your next draw.
  - **Ours (draw 2):** the shackle pops by itself, the lid swings open past upright, and two payload stickers spring out
    and fly to your hand. The lid drops, and it folds flat.

## 5. FIREWALL: roll-down shutter
- **Action:** ours +1 integrity to each of your neighbours; corp SCRUB, clears all virus from itself and its corp neighbours and +1 to each corp neighbour. Passive (both sides): its own-side neighbours take 1 less from each single-target hit.
- **2D:** a corrugated shutter, fully down, between two side rails. A thin rail tick marks each seam it shields.
- **3D:** a shutter with depth: a housing on top and slats that roll.
- **Animation:**
  1. The shutter **rolls up** a third.
  2. It **slams down** (fast in, heavy).
  3. A wiper band sweeps out along the rim to both sides. Viruses on its own neighbours tear off as violet bits, and
     the neighbours get +1.
  4. It bounces once and folds flat.
- **Block beat** (when it soaks a hit on a neighbour): one slat drops in front of the hit, and the hit sparks off it.

## 6. ICE: block of ice
- **Action:** ours +1 integrity to itself; corp INFECT, 1 virus on each of your neighbours (it ticks 2 a turn).
- **2D:** a squat three-faced ice block with a frost crystal on it.
- **3D:** a clear faceted block that catches the light.
- **Animation:**
  - **Corp (INFECT):** the block **creaks and swells**. Frost **grows** across both seams into your neighbours, branch by
    branch. At the tips a violet virus mark blooms with its count. The rime stays on the seams.
  - **Ours (+1 to itself):** a crack runs across the block, frost re-seals it from the edges in, and +1 shows. It folds flat.

## 7. SPAWNER: drone dock
- **Action:** ours +1 energy; corp REINFORCE, 2 damage to each of your neighbours, then retakes the weaker one if it has 3 or less left.
- **2D:** a dock with doors and a four-rotor drone on top.
- **3D:** a dock with opening doors and a drone with spinning rotors. It is the most 3D of the set, since things fly.
- **Animation:**
  - **Corp (REINFORCE + retake):**
    1. The doors part, the rotors spin up, and two drones lift.
    2. They **bank** out to each neighbour and each drops a charge (-2).
    3. The drone over the weaker wedge **lands on it**. That wedge goes corp (the wipe-away beat), and the drone stays
       parked on it.
  - **Ours (+1 energy):** one drone picks up an energy cell from the dock and flies it to your energy meter.

## 8. CORE: server rack under the diamond
- **Action:** ours 1 damage to every corp wedge; corp OVERRIDE, +1 integrity to every corp wedge and 2 damage to each of your neighbours.
- **2D:** the tallest device, a rack of blades with LED dots under the CORE diamond.
- **3D:** a rack with depth, with blades that slide.
- **Animation:**
  1. The LEDs cascade top to bottom.
  2. The blades **slide out a notch and back** (it spins up), and the whole wheel **dims** (brown-out).
  - **Corp:** two surges arc into your neighbours (-2), and pulses run all the way round the rim, ticking +1 on every
    corp wedge they pass. They meet opposite the core in one flash.
  - **Ours:** an acid pulse runs round the rim, ticking -1 on each corp wedge.
  3. The rack folds flat.

---

## Questions
1. **3D model coat:** ours as a paint-coated object, so the spray look carries into 3D, or ours in plain metal with only
   the 2D rest being spray? [Paint-coated]
2. **Pop-up size:** the 3D model grows to about 1.3x while acting. It may overlap the neighbours' edges briefly. OK? [Yes]
3. **Leave-behind marks** (bullet holes, frost, brackets, the lock on the pile): stay drawn in the spray language on our
   side and print on theirs? [Yes]
4. **Retake wipe tool:** a squeegee band, or a solvent spray-and-wipe? [Squeegee]
