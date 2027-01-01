# Brief: city view and netrun choice
For its own design agent. Sketches: `city_directions.jpg`. Frame of the whole game: `flow.md` section 3.

## Problem
Between runs the player makes one decision: **who goes where, and is it worth the Heat?** Today no screen shows that as one thing.

| Screen | What is wrong |
|---|---|
| Godot HQ page | The old city and rules. The map is a purple mass; sites are small coins that look alike. Two banner strips, work order, TARGET, map key, ticker and toast compete. JACK IN shares its spot with UPGRADE and CLAIM. After a run almost nothing in it changes |
| Browser map | The right rules and shapes. But the map fills about a quarter of the screen; the choice is read in a list beside it; WHO GOES is a second page of text; Heat, raid, reward and boss loss are each written up to three times. No city to be seen |

The designer says we have no good handle on it yet. The chosen HQ concept of an earlier round (`docs/art_review/HQ_REDESIGN/direction_B.png`: crew as a hand, a pencil arrow, one file, one big verb) read well; what was built on it filled up again.

## What the player decides
1. **Where:** usually 2 to 5 sites. They differ in tier, what they give, how much ground, and which place it makes ours.
2. **Who:** whoever is free. A winner is locked at the site until the next raid is over; a loser is gone for good.
3. **Now, or first something else:** level, repair, recruit, move a sticker, pull somebody out (costs Heat).

The tension to be felt: *more ground is more to defend; the run that crosses a raid line brings the raid, and those who won are standing at their sites when it comes.*

## Information in order of worth
| Rank | What | When | How it might show |
|---|---|---|---|
| 1 | Sites we can take now | always | they stand out in the city itself |
| 2 | What is ours, where our HQ is | always | lit ground |
| 3 | Heat, and the next raid line | always | one line, fixed place on screen |
| 4 | Who is free, who is locked where | always | photos: in the hand, or at the site |
| 5 | Heat this run adds; whether it crosses a line | site picked | hatching on that same line |
| 6 | What the site gives: level, upgrade, what the boss loses, the place's own power | site picked | two or three signs, words on hover |
| 7 | The raid it draws: from where, to which site | site picked, line crossed | red pencil |
| 8 | HQ health | always, small | on the HQ itself |
| 9 | Tiers still shut; where the corp HQ is | always, quiet | dark ground; its tower |
| 10 | Blocks gained, credits, decks, implants, talents, stickers | on demand | crew and market views |
| 11 | Who waits in there (sticker LEAK only) | on demand | the site's file |

If all of ranks 1 to 4 cannot be named after three seconds, the design has failed.

## Constraints
- **The browser build's city**, seen as our 3D city: night, lit by itself, gritty low-poly, ink. Raid board and city view are the same model.
- Camera on the slant (135, 40). The raid looks straight down; the two must not look alike.
- One loud thing at a time. City = what is. Yellow pencil = our plan. Red pencil = their route. Sticker = a name or a verb. Paper = theirs. A hacked site's file is the green holo.
- Marks only for facts. No advice, no "best", no outcome text. Not allowed = red slash, no words.
- Tier must not rest on hue alone, and must not use enemy red.
- Mouse and keyboard, text size 1.0. 1280x720 must read.
- From arriving to JACK IN: **two choices, one confirm**, no second page.
- It must take what comes in: a site just taken, Heat risen, someone lost, an HQ hit, a new tier, an order paper. Leave room for that and show the same screen in those states.
- The picked site is where the dive starts and where the raid's tilt starts: agree both camera poses with the groups "The city answers" and "City and raid".
- Not here: ticker, news toast, map key, share codes, daily run. Put them elsewhere or drop them, and say which.

## Three directions
### A. LIT GROUND
```
 HEAT [=====//|------|------|------]
        dark    .  | light
     __ours, lit__ (G) PISTON GARAGE
   (H) [HQ] (R)     dark
   [photo][photo][PHOTO]     JACK IN
```
The city is the map, full screen. Ours has its windows and neon on, theirs is dark, what we can take stands in a light. Picking leans the camera in. Winning a site turns its lights on: the reward *is* the city.
**Asks:** is light alone enough for ours, theirs, free and shut at 720p? **Risk:** the night city is already full of light; ground must win in greyscale.

### B. TWO LINES
```
        (H)<~~red~~~ they start here
  [HQ]----yellow---->(G)
  [HEX at R]   [DRIFT at R]
  order paper             JACK IN
```
The decision drawn as a plan: yellow from the HQ to the site. If the run crosses a raid line, red comes in too, to the place they will hit, with the crew standing where they are locked. One picture for "our move and theirs"; it is also the start picture of the raid.
**Asks:** may the red line show before the run (`flow.md`, question 2)? **Risk:** a tangle late in the campaign; only the picked run may be drawn.

### C. SEND SOMEBODY
```
        PISTON GARAGE
          [ROOK] <- held photo
  [DRIFT  ][HEX   ][ empty ]
   locked   locked
```
Take a photo from the hand, drop it on a site. Who and where are one gesture. While held, free sites light up. Locked crew are out of the hand and stand on their sites. Dropping it is the choice; JACK IN confirms.
**Asks:** a click-click path and keys must work as well as the drag. **Risk:** hides the comparison of sites until somebody is held.

**My guess:** A as the ground, C as the gesture, B only for a run that crosses a line. Try all three alone first; mixing too early is how the last one filled up.

## Deliver
1. Each direction as one still at 1280x720 over a real render of the browser city, state "second run, two crew locked".
2. The best one in six states: campaign start; site picked; picked and crossing a raid line; everybody locked but one; just after a raid with the HQ hit; corp HQ open, late, crowded.
3. The three second test on each: ranks 1 to 4, asked of a fresh reader.
4. What was left out, and where it went.
