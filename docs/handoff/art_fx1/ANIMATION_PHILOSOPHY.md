# REBEL_CELL animation philosophy (PROPOSAL, for designer approval)

Status: APPROVED by the designer 2026-11-28 (answers 1B 2A-no-boil 3A 4A 5A 6A 7A; all defaults except no boil).
To become STYLE_GUIDE §5.0 (aesthetic defaults). The existing §5 rules
(one motion table, MotionSkip press rules, replay never re-run, SEND IT readability) stay binding; this adds the look.

## Principles
1. **Information first.** Every animation says what happened, to whom and how much. The state is final at once;
   motion replays it. Motion never hides a number or the result, and never makes the player wait to decide.
2. **Zine physics.** Things move like the material they are: stickers slap down and peel up, grease pen draws on,
   spray bursts and drips, ink stamps thunk, paper tears and flutters, tape snaps. Corporate and net things are the
   exception: they move like holograms and wireframe (clean, glitchy, scan-lined). Stickers never go holo.
3. **Snap, don't float.** Short anticipation, hard impact, quick settle. Arrivals ease out fast; departures ease in.
   No slow fades for things that matter.
4. **Weight by importance.** Four tiers (below). The bigger the tier, the more hit-stop, shake and debris it may use,
   and the rarer it is. One focal point at a time.
5. **Colour says who.** An effect takes its owner's colour: the cell / operative side acid, the enemy side its corp
   colour, damage magenta / pink, neutral paper white and ink black. No new red except beacons.
6. **Never slow play.** Effects fit inside the existing budgets (SEND IT step 0.25-0.6 s, overlap 0.45, whole turn
   3.0 s; raid tick 0.5 s / speed). Any press completes motion (MotionSkip). Speed setting scales all of it.
7. **Same seed, same show; different seed, fresh look.** Variation (spray shape, debris, tilt) is seeded from the
   event, so replays match and repeats do not look copy-pasted.
8. **Two spaces.** Paper space (cards, wheels, notebooks, UI) uses the zine media. World space (the 3D city, raids,
   netrun) uses real light: muzzle flashes, sparks, smoke and decals lit by the scene, with zine marks (grease pen,
   stamps) laid on top only as the player's own annotations.

## Tiers (defaults)
| Tier | Used for | Time | Hit-stop | Shake | Debris | Screen-wide |
|---|---|---|---|---|---|---|
| Whisper | hover, focus, small feedback | 80-150 ms | none | none | none | never |
| Beat | normal actions: card play, place, select, gain | 180-300 ms | none | 0-2 px | up to ~12 | never |
| Punch | hits, blocks broken, kills, breaches | 60-90 ms wind-up + impact + 150 ms settle | 50-80 ms | 4-8 px, decays in 150 ms | 20-40 | no (local flash only) |
| Moment | win / loss, boss phase, HQ breached, level up | 600-1200 ms | up to 120 ms | 10-14 px | big burst | yes, once per screen |

## Easing families
- Arrive: fast ease-out (expo). Sticker landing: back-out with a small overshoot. Leave: ease-in. Physical toys
  (dice, chains, flutter): a short spring. Holo / corp: linear with stepped glitch frames.

## Signature: hand-drawn frames
- Drawn things (grease pen, ink, spray, sticker outlines) draw on "on twos": about 12 drawn frames a second while
  the stroke is being laid, with an imperfect, slightly wobbly line. Once drawn, the line holds still: no boil
  (designer 2026-11-28: "When you draw something the something shouldn't move. I like the imperfection of the line
  straightness, but not the line moving after drawn"). Camera, wheels and the 3D world stay smooth at full frame rate.
- Tiers map onto the existing VfxTier (scripts/ui/fx/vfx_tier.gd): Whisper = T1, Beat = T2, Punch = T3,
  Moment = T4. VfxTier stays the one place the caps live; its shake / hit-stop caps are raised to the table above.

## Breaking the defaults
An event may break a default only for a reason written next to it (e.g. "the boss's corp special is holo even on
paper, because it is the corp invading your space"). Breaks are listed in one table in this file.
