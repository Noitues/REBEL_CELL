# Motion feedback — saltlamp · PB-V2-006 · build a4bcf981b1e8100188293328ecc41bd520eedeac · date not recorded

> Written by a Claude motion tester (docs/process/05_CLAUDE_PLAYTESTER.md §6). It played through
> the screen like any tester; at moments that should animate it captured a burst of frames
> (~15 fps, up to 5 s) and judged them as a contact sheet. It cannot hear sound and sees motion
> only as sampled frames: smoothness below ~15 fps, easing curves and sub-frame flicker are out
> of its reach. Contact sheets are in the session folder's `motion/`.

## 1. Session

- **Tester / persona:** saltlamp / Explorer / completionist (motion tester)
- **Build:** main @ a4bcf981 · **Played:** 40 min · **Moments judged:** 37 (count of verdict entries)
- **Settings:** defaults

Outcome: INCOMPLETE. The 40-minute time limit ran out. I was on run 5 (Solace, Heat 39), in an Elite fight on turn 4 at 6 HP, with input frozen. I quit from the pause menu. Four Breakers were flatlined along the way. I did use Quit to title and Continue, and the save held (HQ restored at Heat 11).

## 2. Verdict per moment type

| Moment type | Seen | Typical duration | Verdict | What reads well | What does not |
|---|---|---|---|---|---|
| Card played onto a wheel | Pull, Trigger, Strike | ~0.7 s | hard to follow / no animation seen | The Trigger yellow arrow on the ring shows where it lands. | Pull showed no clear unit travel. A Trigger burst showed nothing change at all. |
| Nudge / spin | Spin 2, Nudge | ~0.75 s | hard to follow | The preview number shifts when you play one. | The ring change has no visible intermediate rotation, and the red marks have no clear link to the spin. Nudge 2 showed no visible change. |
| SEND IT resolution (needles, damage, block) | End-turn resolution | 2.8–3.4 s | hard to follow | A projectile streak and a pale damage flash show a hit landing. | Too many simultaneous ring changes. Red damage marks come late, and no HP cue lands at impact. Drags on repeat viewing. |
| Perfect / precision hit | not encountered (perfects=0 every fight) | n/a | no animation seen | n/a | n/a |
| Enemy turn / pointer attack | Covered inside end-turn resolution | ~3 s | hard to follow | Arcs recolour gradually, with no strobing. | It is unclear which enemy action caused which change. |
| Fight won / lost | VICTORY and DEFEAT screens, then Continue | 0.9–2.8 s | no animation seen / janky | The Flatlined panel is legible. | The banners are already settled on the first frame. After Continue on a victory there is a ~0.6 s black gap and a black final frame. After a defeat there is a ~0.8 s black gap. |
| Reward reveal and pick | Loot sheet card pick | ~0.65 s | clear and satisfying (once) | The chosen card flies to the deck counter (13 to 14) and a Taken toast confirms it. | Two other bursts showed no pick feedback. The card faces looked blank during one pick. |
| Map move / node entry | Select node and confirm | 0.6–1.3 s | hard to follow | A node glow appears before the fade. | A hard cut to black or to the fight, and a black hold of up to 0.7 s with no loading cue. |
| Screen transitions (title, HQ, city, menus) | Jack-in, Connecting to HQ, Continue | 0.7–1.7 s | clear but flat | The glitch-pixel dissolve fits the theme. The jack-in route trace with terminal text and the JACKING IN banner is a good cause-and-effect beat. | The Connecting to HQ screen is static for ~0.8 s with no progress cue. The Continue transition is a hard cut. Intro-to-route-map pops in on one frame, and the nodes then appear piecemeal. |
| Raid playout | not encountered (a Story Raid chip stayed queued) | n/a | no animation seen | n/a | n/a |
| City Grid recolour / claim | not encountered | n/a | no animation seen | n/a | n/a |

Other moments I judged:
- **Event choice (Wellness Kiosk):** hard to follow. The floating -10 HP and +2 Heat texts stack and overlap, and the Heat sign flips. The HP counter ticks up after the popups vanish.
- **REST heal:** no animation seen. There is no HP tween or number pop.

## 3. Pacing

- Animations I would skip after seeing them twice:
  - End-turn ring resolution (2.8–3.4 s).
  - The Connecting to HQ screen (~1.2–2.8 s including the black gap).
  - The black gap after Continue on a victory (~0.6 s).
  - The flatline result fade (~2.8 s).
- Moments that felt instant where motion would explain cause and effect:
  - Victory and defeat banners.
  - Card pick, in two of three bursts.
  - Rest heal.
  - The Pull and Trigger hits.
- Waiting: I could not measure the split. Late in the session, controls froze for dozens of steps, which dwarfed any animation time.

## 4. Problems (each with the contact sheet path)

| # | Moment | Sheet | What happened | Why it is a problem | Severity (glitch / unreadable / slow / polish) |
|---|---|---|---|---|---|
| 1 | Continue on VICTORY | motion/0022_combat_result.png | The screen faded to black for ~0.6 s and the final frame was still black. | It looks like a hang, with no loading cue. | glitch |
| 2 | Confirm route | motion/0005_map_choice.png | Fade to black, then a ~0.7 s black hold with only a SAVED tag. | It reads as a stall. | slow |
| 3 | End-turn resolution | motion/0008_combat_mid_turn.png, motion/0009_combat_mid_turn.png | A 3.4 s sequence of arcs, contraction and red marks with late damage cues. | Cause and effect is muddy, and it drags on repeat. | unreadable |
| 4 | Pull | motion/0006_combat_turn_start.png, motion/0007_combat_mid_turn.png | The moved units are not identifiable, and the red mark appears late. | Impact is low. | unreadable |
| 5 | Spin | motion/0036_combat_mid_turn.png | The ring has no readable rotation, and the red arcs are unexplained. | The link between the spin and its result is unclear. | unreadable |
| 6 | Trigger | motion/0010_combat_turn_start.png | No visible change across the burst. | The action has no feedback. | unreadable |
| 7 | Loot pick | motion/0023_reward_choice.png, motion/0030_reward_choice.png | There was no visible pick feedback. | The player cannot tell the pick registered. | unreadable |
| 8 | Wellness Kiosk | motion/0026_event_choice.png | The popups overlap, the Heat sign flips, and the HP tick comes late. | The numbers are confusing. | unreadable |
| 9 | Fight won / lost | motion/0013_combat_result.png, motion/0031_summary_or_end.png, motion/0037_combat_result.png, motion/0038_combat_result.png | The banners are static from frame 1. | Results have no weight. | polish |
| 10 | Rest PATCH | motion/0039_event_choice.png | The heal has no tween or popup. | It is unrewarding. | polish |
| 11 | Intro to route map | motion/0020_other.png, motion/0029_dialog_or_tutorial_text.png | Everything pops in at once, then the nodes fill in and a red marker appears with no cue. | The player has no focal point. | polish |
| 12 | Elite fight, turn 2–4 (not a motion capture) | none | Input stopped responding for many steps, then partly recovered. Soak rows were covered by another button, and the same freeze returned on turn 4. | It blocked play and ended the session. | glitch |

## 5. Best and worst

- **Most satisfying motion:** the loot card flying to the deck counter, with the others dropping away and the counter ticking 13 to 14 (motion/0024_reward_choice.png). The jack-in route trace with terminal text (motion/0001_hq_or_city.png) is a close second.
- **Most confusing or annoying motion:** the 3 s end-turn ring resolution (motion/0008_combat_mid_turn.png). It is long, has many simultaneous changes, and the damage cue arrives late. The black gaps after Continue and after route confirm come next.
- **One change to the game's motion right now:** make the end-turn resolution shorter and sequential, with a hit flash and an HP number pop at the moment of impact. Then cross-fade the transitions so no black dead frames remain.

Focus questions:
1. **Skip after twice:** the end-turn ring resolution and the Connecting to HQ screen.
2. **Cause and effect failed:** Pull, Trigger and Spin, the result banners, the loot pick (in two bursts), the Rest heal and the kiosk popups.
3. **Flash, strobe or glitch:** nothing strobed. The glitch-dissolve cut and the black dead frames are abrupt but single-step, so there is a low comfort risk.

## 6. Summary (machine-read by tools/playtest/aggregate.py)

```
SUMMARY
handle: saltlamp
persona: PB-V2-006
focus: animation_feel
build: a4bcf981b1e8100188293328ecc41bd520eedeac
outcome: INCOMPLETE
netruns_completed: 0
operative_deaths: 4
raids_survived: 0
playtime_min: 40
enjoyment: 4
rng_fairness: 2
netrun_length: too long
campaign_length: too long
text_clear: no
op_picks: none
weak_picks: none
bugs: 12
top_frustration: Forced Elite rooms at low HP and controls that froze or ignored presses, with no readable motion to show why.
top_change: Shorten and sequence the end-turn resolution with a clear damage cue, and remove the black dead frames in transitions.
```