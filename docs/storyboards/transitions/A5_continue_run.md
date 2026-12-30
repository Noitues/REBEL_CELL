# A5 Continue into a run: STILL IN THERE
> **Changed by ruling 4 (no cut anywhere): the shots, the cover and the load of this board are replaced by `doors_takes.md`.** The rest stands.

Sheet: `A5_continue_run.jpg`.

## 1. Idea
One of us has been standing in the street since we quit. We come down **past** the city view, straight to the pavement beside them. The same move as A4, but the *person* is what crosses.

## 2. From and to
- **From:** title, BREACH focused; its chip shows the runner's photo and where they are.
- **To:** street at eye level (or the room or fight they were in, see P3), next choice focused.
- **Carries across:** the photo, from the chip to its place on the run's screen.

## 3. Today
The old wireframe jack with CONNECTING, then the whole street dive from the sky, although nobody jacks in: about 9 s before the first choice. The art bible has thrown out the wireframe. It also spends the game's signature move on a menu click.

## 4. Shots (1.5 s and the load)
| # | Time | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.12 | BREACH pressed; the photo comes off the chip | title pose, begins to fall | the photo | sign out | none | panels off left | city |
| 2 | 0.12-0.55 | Down, faster and steeper than A4; photo stands still in the middle | tilt 9 to 34, `fall`, ends 2 times as fast as in A4 | photo; the city rushes behind it | haze closes | haze in three steps, streaks of window light | none | |
| 3 | load | Haze and the photo. Nothing moves | none | the face | photo is the only light thing | none | after 1.2 s: the place's name, typed | everything |
| 4 | 0.00-0.60 | The haze tears open at street height: lamps, then fronts | eye level, 6 % forward, `land` | lamps lead down the street to the next stickers | lamp pools first | haze opens from the middle outwards | photo flies to its place, lands 0.45 | rain is on |
| 5 | 0.60-0.90 | Next rooms light up, focus on the first | still | from photo to choice | next stickers lit | none | HUD in, Heat line first | street |

**The full dive belongs to B3 alone.** Here: no terminal, no collapse, no hub, no letters raining.

## 5. Repeats and skips
Perhaps ten times a campaign. Presses as in A4. Reduce motion: short fade. Headless: at once.

## 6. Build list
- **Camera:** MUST 1: A4's path with its own end; the street scene supplies its pose (`street_route`).
- **UI:** MUST 2: the photo as `person` carry. MUST 3: photo and place on BREACH's chip when a run is open.
- **Data:** MUST 4: `slot_summary` also gives who is in and where, read only. MUST 5: `load_slot` no longer goes through `go_to_netrun` (jack sound, `street_entry`, CONNECTING); B3 keeps that path untouched.
- NICE: window streaks.

## 7. Open questions
1. A run that waits at a raid interlude (old rules, RAID INCOMING on the cover): dies with the old raid. **Default: until then the note stays, on the haze.**

## 8. Checks
1. "Did they just jack in, or were they already there?" Already there.
2. Nobody names a tunnel, a wire city or falling letters.
3. The face at 0.0 s is the face at 1.5 s, and never off the screen.
4. Beside a film of B3 the two are told apart in half a second.

## 9. Test entry
`doors_lab.tscn -- --edge=A5`: slot `gut_doors`, seed 7, `start_run()`, saved at the street.
