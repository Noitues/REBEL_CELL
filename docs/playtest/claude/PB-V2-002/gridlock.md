# Motion feedback — gridlock · batch not stated in journal · build b09f9b9d54c0732ae2e6c2a92ae3198bbad6e768 · date not recorded

> Written by a Claude motion tester (docs/process/05_CLAUDE_PLAYTESTER.md §6). It played through
> the screen like any tester; at moments that should animate it captured a burst of frames
> (~15 fps, up to 5 s) and judged them as a contact sheet. It cannot hear sound and sees motion
> only as sampled frames: smoothness below ~15 fps, easing curves and sub-frame flicker are out
> of its reach. Contact sheets are in the session folder's `motion/`.

## 1. Session

- **Tester / persona:** gridlock / Explorer / completionist (motion tester)
- **Build:** main @ b09f9b9d54c0732ae2e6c2a92ae3198bbad6e768 · **Played:** 60 min · **Moments judged:** 38 (verdict lines)
- **Settings:** defaults

## 2. Verdict per moment type

| Moment type | Seen | Typical duration | Verdict | What reads well | What does not |
|---|---|---|---|---|---|
| Card played onto a wheel | Yes, many bursts | 0.8-0.9 s | no animation seen / hard to follow | A faint red scribble on the inner ring sometimes appears late | The card never visibly leaves the hand. No hit flash, number pop or ring reaction I could read. |
| Nudge / spin | Yes (Nudge, Spin 2, Spin 3) | ~0.8 s | hard to follow | Subtle ring shift | Too understated to tie to the click. The Shove and Nudge bursts were static. |
| SEND IT resolution (needles, damage, block) | Partly (end turn via Space) | ~0.8 s | no animation seen | Not much | Only a tiny chip highlight changed. No enemy action or damage shown in the window. |
| Perfect / precision hit | Not encountered (perfects=0 in every fight) | n/a | not encountered | n/a | n/a |
| Enemy turn / pointer attack | Not clearly captured | n/a | no animation seen | n/a | No readable enemy-turn motion in the bursts. |
| Fight won / lost | Yes (WON and LOST screens) | ~0.8 s | no animation seen | The result and challenge list are readable | Nothing animates after CONTINUE. A win feels flat. |
| Reward reveal and pick | Yes (3 bursts) | 0.5-0.7 s | clear but flat (one too fast) | Chosen card lifts and flies to the deck counter. Toast confirms the pick. | The deck counter ticks before the card lands. A stale Strike tooltip lingers. One pick hard-cut to the map in 0.15 s. The sheet pop-in then reposition is hard to follow. |
| Map move / node entry | Yes | 0.75-1.85 s | hard to follow / clear but flat | Path marker advances to the chosen room. Enter on a node cuts to the fight. | Clicks give little feedback. The marker vanishes with no travel. Entering a fight is a hard cut. |
| Screen transitions (title, HQ, city, menus) | Yes | 1-5 s | mixed | The jack-in routing text reads as cause and effect. The scanline sweep looks nice. | The blank-to-menu jump looks like a reflow. Dark near-empty screens appear after fight wins. Loading shows only tiny asset text. |
| Raid playout | Yes (3 raids) | ~0.7 s sampled | clear but flat | The beam and HOME number drop were clear in the damaged raid. The forecast matched the result. | The DRAW-click burst showed almost nothing. |
| City Grid recolour / claim | Not encountered | n/a | not encountered | n/a | n/a |

## 3. Pacing

- Animations you would want to skip after seeing them twice: the jack-in routing and city dispatch intro (up to ~5 s, though a Space SKIP exists), and the CONNECTING TO HQ transition.
- Moments that felt instant where motion would explain cause and effect: card plays, Nudge/Spin/Shove, end turn, win/lose banners, event choice results, and node selection.
- Waiting: most of the time went to deciding, not watching. Combat gave so little motion that I read the log instead.

## 4. Problems (each with the contact sheet path)

| # | Moment | Sheet | What happened | Why it is a problem | Severity |
|---|---|---|---|---|---|
| 1 | Card play | motion/0020_combat_mid_turn.png | No visible change over 0.93 s | The player gets no feedback that the card was played | unreadable |
| 2 | Shove/Nudge | motion/0033_combat_mid_turn.png, motion/0032_combat_turn_start.png | Static frames after click | No cause and effect | unreadable |
| 3 | Click vs feedback | motion/0011_combat_mid_turn.png | Faint red mark appears at 0.73 s, about 0.5 s late | Too late and too subtle | unreadable |
| 4 | Fight result | motion/0034_combat_result.png, motion/0022_combat_result.png | Nothing animates on WON or CONTINUE | A win feels flat | polish |
| 5 | Reward pick | motion/0025_reward_choice.png | Cuts to the map in one frame | Abrupt, and the card never visibly reaches the deck | polish |
| 6 | Reward pick | motion/0035_reward_choice.png | Counter shows 14 before the card arrives. Stale Strike tooltip stays. | Breaks causality and looks like a leftover | glitch |
| 7 | Loot sheet open | motion/0023_reward_choice.png | Panel pops in, then jumps left at ~0.5 s | Misclick risk | glitch |
| 8 | Menu appearing | motion/0038_summary_or_end.png | Empty to populated, then a reflow at 0.68-0.78 s | Reads as a glitchy reflow | glitch |
| 9 | Map click | motion/0003_map_choice.png | Marker disappears with no travel. Only a tiny banner confirms. | Hard to follow | unreadable |
| 10 | Event choice | motion/0037_event_choice.png | Only a pink scribble fades. No HP or Heat number shown. | The choice has no visible consequence | polish |
| 11 | Loading | motion/0005_map_choice.png | Near-empty dark screen with tiny text | No transition or indicator | polish |
| 12 | Tutorial panel | motion/0006_dialog_or_tutorial_text.png | Space does nothing visible over 5 s | No input confirmation | polish |
| 13 | Heavy glitch dissolve (HQ transition, shot 0262) | not captured as a sheet | Pixel-block dissolve and chromatic split cover a third of the screen | Deliberate, but it is the one flashy moment and the panel text is unreadable | polish |

## 5. Best and worst

- **Most satisfying motion:** the reward pick, where the card lifts and flies to the deck counter with a toast (motion/0024_reward_choice.png). The jack-in routing text and the raid beam hit are runners-up.
- **Most confusing or annoying motion:** combat card play and end turn, where nothing visibly happens (motion/0020_combat_mid_turn.png, motion/0017_combat_mid_turn.png). I never saw a flash or strobe, only the heavy glitch on the HQ transition, which read as deliberate.
- **One change to the game's motion right now:** give every card play an immediate effect (card travel, target highlight, a damage or number pop on the affected slice) within about 0.1 s of the click.

## 6. Summary (machine-read by tools/playtest/aggregate.py)

```
SUMMARY
handle: gridlock
persona: PB-V2-002
focus: animation_feel
build: b09f9b9d54c0732ae2e6c2a92ae3198bbad6e768
outcome: INCOMPLETE
netruns_completed: 0
operative_deaths: 4
raids_survived: 3
playtime_min: 60
enjoyment: 4
rng_fairness: n/a
netrun_length: not encountered
campaign_length: too long
text_clear: no
op_picks: none
weak_picks: none
bugs: 13
top_frustration: Combat card plays and end turn show almost no motion, so I could not see what my plays did.
top_change: Add immediate, readable feedback on every card play (travel, highlight, damage pop).
```