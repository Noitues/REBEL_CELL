# Motion feedback — blue_hour · motion batch · build 3517f50cb203c23d76a1d66d570a761c83a9bc36 · date not recorded

> Written by a Claude motion tester (docs/process/05_CLAUDE_PLAYTESTER.md §6). It played through
> the screen like any tester; at moments that should animate it captured a burst of frames
> (~15 fps, up to 5 s) and judged them as a contact sheet. It cannot hear sound and sees motion
> only as sampled frames: smoothness below ~15 fps, easing curves and sub-frame flicker are out
> of its reach. Contact sheets are in the session folder's `motion/`.

## 1. Session

- **Tester / persona:** blue_hour / Explorer / completionist
- **Build:** main @ 3517f50cb203c23d76a1d66d570a761c83a9bc36 · **Played:** 45 min · **Moments judged:** 37
- **Settings:** defaults

## 2. Verdict per moment type

| Moment type | Seen | Typical duration | Verdict | What reads well | What does not |
|---|---|---|---|---|---|
| Card played onto a wheel | Yes (Strike, Spin, Nudge) | ~0.8 s | no animation seen / hard to follow | Counters and text update | No hit effect, damage number or travel; the Strike looks like an instant swap |
| Nudge / spin | Yes | ~0.7 s | hard to follow | Outer arcs visibly shift, and one nudge showed a red burst | Which unit moved and by how much is unclear; the first ~0.15 s shows no response |
| SEND IT resolution (needles, damage, block) | Not encountered | n/a | n/a | n/a | n/a |
| Perfect / precision hit | Not encountered (perfects=0 every fight) | n/a | n/a | n/a | n/a |
| Enemy turn / pointer attack | Yes (End Turn) | 1.1–2.6 s | hard to follow | The rings visibly sweep and rotate | Tiny numbers and red marks have no focal point; damage impact is weak; the outer arc jumps |
| Fight won / lost | Yes | ~0.9–2.7 s | janky (win), clear but flat (loss) | The "OURS NOW" text types in; the flatline panel is legible | The win layout reflows and rescales mid-transition after a black frame; no emphasis on the win or the loss |
| Reward reveal and pick | Yes | ~0.3–0.8 s | clear but flat | A toast and the deck counter ticking 13→14 | Mostly no card lift or fly-to-deck; the reward slots stay blank grey; the pick is easy to miss |
| Map move / node entry | Yes | ~0.5–5 s | no animation seen / janky | The fight entry does swap screens | The click on a node shows no pulse or path; entering a fight pops in from black, then the wheel rescales |
| Screen transitions (title, HQ, city, menus) | Yes | 0.7–4.4 s | clear but flat / too slow | The connect → city fly-over → skyline sequence is coherent and skippable | JACK IN shows no press feedback; a near-empty single frame reads as a glitch; about 1 s at the end is dead; the loading screen has no arrival |
| Raid playout | Not encountered | n/a | n/a | n/a | n/a |
| City Grid recolour / claim | Not encountered | n/a | n/a | n/a | n/a |

## 3. Pacing

- Animations I would skip after seeing them twice: the HQ → city fly-over intro (~3–4 s, already has Space: SKIP), the Connecting to HQ screen (~0.8 s, static), and the End Turn ring resolution (up to 2.6 s every turn).
- Moments that felt instant where motion would explain cause and effect: JACK IN, map node picks, card plays (Strike, Nudge, Spin), reward picks, Space on the tutorial panel, and Continue on the flatlined screen.
- Waiting: I could not tell exactly. The watching was mostly the End Turn playout and the intro flythroughs. Much of the session was spent in quit/title loops, which do not count as animation time.

## 4. Problems

| # | Moment | Sheet | What happened | Why it is a problem | Severity |
|---|---|---|---|---|---|
| 1 | Fight won reward screen | motion/0015_combat_result.png | Black for ~0.4 s, then everything pops in; the layout rescales and moves between 0.8 s and 1.2 s | Reads as a layout glitch and undercuts the win | glitch |
| 2 | Fight entry | motion/0018_map_choice.png | Black cuts to the combat screen at 0.12 s, then the wheel rescales until ~0.46 s | A pop with no fade; the resize is not a deliberate entrance | glitch |
| 3 | Terminal event option (Wellness Kiosk) | motion/0027_map_choice.png | Floating "-10 HP" / "+2 Heat" text appears with a pink smear, while the HP counter climbs 18→28 | The text contradicts the counter and looks glitchy | unreadable |
| 4 | End Turn playout | motion/0035_combat_mid_turn.png | A 2.6 s sweep with tiny numbers and red marks; the outer arc jumps between 1.40 s and 1.68 s | Cause and effect are hard to read, and it is long when repeated every turn | unreadable |
| 5 | Nudge / spin / Brace | motion/0010_combat_mid_turn.png, 0011, 0012, 0013, 0037 | Ring motion is subtle with no highlight; a red burst appears in one case | I cannot tell what moved or what the card did | unreadable |
| 6 | Strike played | motion/0019_combat_turn_start.png, 0020 | No projectile, hit effect or damage number; only text changes | The action has no impact | polish |
| 7 | JACK IN | motion/0003_hq_or_city.png, 0023, 0030 | No press state or transition within 0.77 s | The player gets no sign the action registered | unreadable |
| 8 | Reward pick | motion/0016_reward_choice.png, 0026 | No card lift, no dimming of the others, blank slots | The pick has no weight | polish |
| 9 | HQ → city flythrough | motion/0039_hq_or_city.png | A near-empty dark frame at 0.78 s, pop-in blocks at the edges, and the last frames are static | Reads as a glitch and is slow | glitch |
| 10 | Tutorial panel / Space | motion/0006_dialog_or_tutorial_text.png, 0040 | The panel does not react to Space; only the SAVED tag fades | No feedback for the keypress | polish |
| 11 | Flatline Continue | motion/0021_combat_result.png, 0038 | The panel is static and only the background fades in after ~0.6 s | The loss gets no impact and the input is not acknowledged | polish |

## 5. Best and worst

- **Most satisfying motion:** the city flythrough after Continue (motion/0036_menu.png). It follows a coherent connect → fly-in → arrive path, and the typed "OURS NOW" reward text (motion/0015_combat_result.png) is a nice touch.
- **Most confusing or annoying motion:** the Wellness Kiosk option text, where "-10 HP" floats while HP climbs (motion/0027_map_choice.png), and the End Turn ring playout (motion/0035_combat_mid_turn.png).
- **One change to the game's motion right now:** add a clear impact cue to every action: a press flash on JACK IN and nodes, a highlight on the moved unit, and a damage number on the affected slice within ~0.1–0.2 s.

Focus questions:
1. After two viewings I would skip the HQ/city flythrough and the End Turn playout.
2. Motion failed to show cause and effect on card plays, nudges and spins, JACK IN, node picks, reward picks and the Space presses.
3. Nothing strobed. Possible glitches were a single dark frame in the flythrough, the pop-in and rescale on fight entry and on the win screen, and a pink smear on the kiosk event.

## 6. Summary

```
SUMMARY
handle: blue_hour
persona: explorer_completionist
focus: animation_feel
build: 3517f50cb203c23d76a1d66d570a761c83a9bc36
outcome: INCOMPLETE
netruns_completed: 0
operative_deaths: 5
raids_survived: 0
playtime_min: 45
enjoyment: 4
rng_fairness: n/a
netrun_length: too short
campaign_length: too long
text_clear: no
op_picks: none
weak_picks: none
bugs: 11
top_frustration: Card plays, nudges, spins and node or JACK IN presses show almost no visible cause and effect
top_change: Add clear impact and highlight feedback on every action
```