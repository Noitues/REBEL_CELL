# Motion feedback — halfmoon · PB-V2-005 · build 50288b46de20fd589b71020e581bcc2efdafb91a · date not recorded

> Written by a Claude motion tester (docs/process/05_CLAUDE_PLAYTESTER.md §6). It played through
> the screen like any tester; at moments that should animate it captured a burst of frames
> (~15 fps, up to 5 s) and judged them as a contact sheet. It cannot hear sound and sees motion
> only as sampled frames: smoothness below ~15 fps, easing curves and sub-frame flicker are out
> of its reach. Contact sheets are in the session folder's `motion/`.

## 1. Session

- **Tester / persona:** halfmoon / Explorer / completionist, motion focus
- **Build:** main @ 50288b46 · **Played:** 40 min · **Moments judged:** 40
- **Settings:** defaults

Outcome: INCOMPLETE. The time box ran out in run 7 (Solace, Breaker 7 at 10/30 HP, Heat 72). I used the in-game Quit to the title screen. I used Continue once after quitting to the title, and the save held (HQ restored with Breaker 2, Heat 11).

## 2. Verdict per moment type

| Moment type | Seen | Typical duration | Verdict | What reads well | What does not |
|---|---|---|---|---|---|
| Card played onto a wheel | Yes (Strike, Brace, Trigger, Pull) | ~0.75s | no animation seen / hard to follow | Pull's tooltip and ring arc sweep, then red marks on the inner ring | Strike, Brace and Trigger showed almost no change in the frames, and Brace never visibly blocked anything |
| Nudge / spin | Yes (Nudge, Spin 2, Spin 3) | ~0.8s | hard to follow | The tower rotates | No clear anchor for what moved or why |
| SEND IT resolution (needles, damage, block) | Yes (end turn) | 0.8–2.3s | hard to follow | Orange orbs fly out and a -1 floats up at ~0.2–0.45s | Several tiny numbers pop at once and are not tied to a target |
| Perfect / precision hit | Not encountered (perfects=0 every fight) | n/a | n/a | n/a | n/a |
| Enemy turn / pointer attack | Yes | ~0.86s | hard to follow | Orbs travel from the top toward the centre | The hit is only a small red wedge with no flash or number |
| Fight won / lost | Yes | static banner, then fade | no animation seen | The VICTORY and DEFEAT banners are clear | The banners are already settled in the first frame, with no entrance or weight. Continue leads to ~0.85s of pure black |
| Reward reveal and pick | Yes | ~0.65s | clear and satisfying (one pick), hard to follow (another) | The card flies to the deck counter, the counter ticks 13 to 14, and a toast confirms | One pick showed no selection feedback. The sheet is left as empty grey slots afterwards |
| Map move / node entry | Yes | 0.77–1.28s | clear but flat / too slow | The node marker and fade read as a transition | Up to ~0.7s of dead black, then a hard cut into combat |
| Screen transitions (title, HQ, city, menus) | Yes | ~1.2s | clear but flat | The jack-in typed command and the glitch dissolve to CONNECTING TO HQ fit the theme | A static wait follows with no progress cue. The route line and banner have little payoff |
| Raid playout | Not encountered (story raid queued but never reached) | n/a | n/a | n/a | n/a |
| City Grid recolour / claim | Not encountered | n/a | n/a | n/a | n/a |

## 3. Pacing

- Animations I would skip after seeing them twice:
  - The netrun intro cityscape (the Space skip works).
  - The black gap after Continue on the result screen (~0.85s).
  - The fade to black when confirming a fight (~0.7s).
  - The end-turn resolution (up to ~2.3s).
  - The Flatlined dissolve and CONNECTING TO HQ wait (~1.2s).
  - The victory flash, which I would skip the second time.
- Moments that felt instant where motion would explain cause and effect:
  - Brace and Strike showed no block or hit visual.
  - Trigger never showed which unit died.
  - The no-soak and soak row presses gave no visible reaction.
- Waiting: I can't give a clean ratio. I spent most of the session deciding. The most frequent long animations were the netrun intro cityscape and the black transitions.

## 4. Problems

| # | Moment | Sheet | What happened | Why it is a problem | Severity |
|---|---|---|---|---|---|
| 1 | End-turn resolution | motion/0009_combat_mid_turn.png | Ring flare, rotation, number popups and red marks all fire at once, over ~2.3s | I can't tell what hit what | unreadable |
| 2 | Brace played | motion/0014_combat_turn_start.png | Almost nothing visible changes | No shield or block feedback, and the preview never changed either | unreadable |
| 3 | Strike and Trigger | motion/0010_combat_turn_start.png, motion/0011_combat_mid_turn.png, motion/0024_combat_turn_start.png | No hit flash or damage number | The action feels flat | unreadable |
| 4 | Wellness Kiosk event | motion/0029_event_choice.png | The popup reads "-10 HP / +2 Heat" and then "-2 Heat", while the HP counter rises 7 to 17 | The signs contradict the actual result | glitch |
| 5 | Continue after victory | motion/0018_combat_result.png | ~0.85s of pure black with nothing fading in | It looks like a hang | slow |
| 6 | Confirm fight | motion/0006_map_choice.png | ~0.7s of black after the fade | Dead time that adds up on repeat | slow |
| 7 | Defeat to Flatlined | motion/0025_combat_result.png | The panel pops in, the backdrop keeps changing, and coloured edge noise appears | It is glitchy, and the defeat has no weight | polish |
| 8 | Victory at end of resolution | motion/0040_combat_mid_turn.png | The board empties, then a dim VICTORY fades in at ~1.6s | The win feels small | polish |
| 9 | Loot pick | motion/0020_reward_choice.png | There is no selection feedback | I can't tell which card was picked | unreadable |

## 5. Best and worst

- **Most satisfying motion:** The reward pick, where the card flies to the deck counter, the counter ticks up and a toast confirms (motion/0021_reward_choice.png).
- **Most confusing or annoying motion:** The end-turn ring resolution, with many tiny simultaneous numbers (motion/0009_combat_mid_turn.png). I never saw a flash or strobe. The only glitchy-looking moment was the single-frame flatline dissolve.
- **One change to the game's motion right now:** Give every card play and hit a clear impact cue on its target (flash plus a held damage number). Sequence the end-turn resolution one hit at a time.

## 6. Summary (machine-read by tools/playtest/aggregate.py)

```
SUMMARY
handle: halfmoon
persona: PB-V2-005
focus: animation_feel
build: 50288b46de20fd589b71020e581bcc2efdafb91a
outcome: INCOMPLETE
netruns_completed: 0
operative_deaths: 6
raids_survived: 0
playtime_min: 40
enjoyment: 4
rng_fairness: n/a
netrun_length: just right
campaign_length: too long
text_clear: no
op_picks: none
weak_picks: none
bugs: 9
top_frustration: Hits, Brace and Trigger give no visible cause and effect, and the previews and soak rows contradicted themselves.
top_change: Add clear per-hit impact feedback and sequence the end-turn resolution.
```