# JAM
Drawn: `trap_jam.jpg`. Facts: `raid_orders.json` frames 5-7 (nobody on the corner), `raid_dark.json` 3-6 (three held, one block off). Metres = picture width.

## 0. As built from close (31 Dec 2026)
It is about **one** of those it holds (`RaidBoardPinch.subject`): a trooper if one stands about as near as the nearest. It stands in the middle of its corner; the camera looks across its street, 24 degrees into its face.
1. Green. It sees the headlights come and throws an arm up.
2. The car **behind** takes its legs from under it, at the first touch; it goes down on the hood of the car **before** it, that stops at its knees 0.16 s later. Sparks at both bumpers, the lamp is red. Its dark legs are clear of the car before it, and that one is pale (`PINCH_PALE`).
3. Nothing hides the contact: no dust, and its legs keep their ink in the light. The picture holds for 0.7 s.
4. Behind each of the two cars the next ones close up, bumper to bumper, and the camera **draws back to that queue**: traffic, locked round this one machine. It beats on the hood until the camera leaves.

4.1 s the first time in a raid, 3.3 s later. These cars are its own; the rest is the traffic of `RaidBoardJam`, which makes room for them. With nobody caught, or on the map: as below.

## 1. Idea
The city's own traffic closes like a fist. Every light goes green at once, everyone drives, and the crossing locks with the unit in the middle. The player enjoys that they only touched a lamp.

## 2. From and to
**From:** map; the JAM sticker is pressed with a unit on its corner, or on its way there. **To:** map, cars and lamp on the corner, beads under those held, STEP ready. **Carries across:** the amber glow of headlights on that corner.

## 3. Today
`orders.avi` 1.7-3.8 s, `dark.avi` 5.7-7.3 s; `RaidBoardProps.pile`. Good: bumper to bumper cars, headlight pools, the old traffic light.
- **No victim.** The view leaves people out of a jam (`_event_area`: "there the traffic is what happens"). In both films the picture is cars round nothing; in `dark.avi` three held units stand 370 m away, unseen.
- Cars slide in from all sides at one speed and simply stop. No cause, no last inch, no blow.
- 1.5 s of still picture follows.

## 4. Shots: first trap of a turn, 3.0 s
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.6 | Press; sticker flat on the crossing, unit on it | Map to 260 m | Unit on the yellow sticker | Lamps, wet road | none | Sticker flat; blueprint out; roof over it cut away as today | Cars at rest at the edges |
| 2 | 0.6-0.8 | The traffic light at the kerb turns green on all its faces | Still | The green dot, beside the unit | One green point | none | Sticker peels | All else |
| 3 | 0.8-1.25 | Cars come in from every street, fast, straight at the middle | Still | Four lines closing on the unit | Headlights sweep the road, city -40 % | none | none | Unit has no time to turn |
| 4 | 1.25-1.5 | First two touch; the unit is boxed between bumpers and pitches forward; the lamp jumps to red | Knock 7 px, first touch only | The gap that closes | 2 frames of light on the unit | Sparks, one hub cap | Beads as a bumper touches that unit | Queue |
| 5 | 1.5-2.4 | The queue closes up with two short jerks; then all hazards blink, twice, in one beat | Still | From the unit back along the queue | Amber, twice | Exhaust | Beads | Cars from 1.9 |
| 6 | 2.4-3.0 | Out | To map, 0.6 s | The amber knot | City back | Cars stay | STEP back | The rest |

**With nobody on the corner** (it only shuts it): the same cues in 2.4 s, no beads, shot 5 cut. The frame widens to at most 340 m so that the unit whose next corner this is stands at the edge it comes from. Nobody within 260 m: the crossing alone.

## Second or third trap of the turn: on the map, 0.8 s
Sticker pressed (0.1); cars shoot in along each street and stop dead (0.1-0.45); the symbol on the corner jolts, beads (0.45-0.8).
**After that:** a unit waiting outside gets the bar tick (see `trap_fire`). When the jam ends the lamp goes green and the front cars pull off first.

## 5. Repeats and skips
About one a raid; a GUNNER brings two. 3.0 s, later in a raid 2.2 s. A press ends it. Reduce motion: cars and beads at once.
A bike lies on its side between the bumpers: it is held twice as long.

## 6. Build list
**MUST**
1. Camera: frame unit and crossing together (held first, else the next one within 260 m). Replaces the people-less jam frame.
2. Effects: a speed curve per car (fast, brakes over the last length, one jerk) instead of one front; the innermost four arrive within 0.1 s of each other.
3. Marks: beads on contact.
4. Light: the lamp has a state (dark, green, red).

**NICE** effects: brake lights on the queue. **NICE** acting: the bike on its side.
**Reused:** `pile`, `_gridlock`, `sign_jam`, headlights, roof cut-away.

## 7. Open rule questions
- JAM with BLACKOUT holds everyone in the dark within 2 blocks and has no name (PINNED). Default: plain JAM, framed on those held; the rest get their beads back on the map.
- REVOLVING DOOR: JAM turns units back and holds nobody. Default: the same film, but in shot 4 one lane stays open and the unit is turned as in `trap_orders`.

## 8. Checks
1. "Why did the cars come?" - "The light."
2. Is a red symbol in the picture from 0.6 to 2.4 s?
3. Stopped at 1.5 s: can they say who is stuck?
4. Empty version: do they say "nobody gets in" rather than "it missed"?

## 9. Test entry
Empty: `raid_orders.json` 5 to 6. **Missing:** a unit held on the jam's own corner; `export_fixtures.js` needs one. `raid_dark.json` 3 to 4 is PINNED: held 370 m away. On the map: `raid_extras.json` 7 to 8 with the close look already used.
