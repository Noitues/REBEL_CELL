# PA: a panel opens
Sheet: `PA_open.jpg`. PAUSE, HQ and CREW all come this way; P1 ("doors") may give the pause menu's own page more, inside the same time.

## 1. Idea
You ask your own people, and the world holds its breath. In a quarter of a second your photos and stickers lie on the stopped picture, and the thing you asked for lies where you look first.

## 2. From and to
**From:** any mode but the title, anything may be moving. **To:** the same picture, still, blurred and dark; the panel on it, usable; its tab yellow and 6 px lower. **Carries across:** the three tabs. They never dim and never move sideways. **Eye rests:** in a fight on the fighter's photo and cards, in a raid on the four people or on what is left, elsewhere on what we hold.

## 3. Today
Only the pause menu opens everywhere, by a plain fade. The game runs on under it; in a fight it drops the card in hand. A deck cannot be opened in a fight at all.

## 4. Shots
| # | time | what happens | camera | the eye | light and value | effects | marks and UI | quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00 | C, H, Esc or a tab is pressed. The picture stands on this very frame | stands | the tab, top right | unchanged | none | tab drops 6 px and turns yellow | everything else, from now on |
| 2 | 0.00-0.06 | the picture steps back | stands | leaves the wheel or road | first of two hard steps down (to 40 %), blur on | none | the first thing starts 26 px above its place, 5 % larger | tabs |
| 3 | 0.06-0.14 | first beat: the answer lands (photo, people, or what is left) | stands | goes to it, the largest bright thing | second step (to 18 %) | none | short overshoot of 2 px, then still | picture |
| 4 | 0.10-0.22 | second beat: the rest lands, together | stands | free | unchanged | none | the eye sign "only looking" last | all, at 0.22 |

Sound: one slap of vinyl on the first beat. The game's own sounds duck and stand with it.

## 5. Repeats and skips
Up to a hundred times an evening. First time and hundredth are the same: 0.22 s. **Usable from the first frame:** a second key switches at once, the same key closes at once, from wherever the things are. Reduce motion: frame 1, then the end picture.

## 6. Build list
- MUST (camera and timing): the stand-still. A photo of the last frame is laid under the panel, the scene is paused and not drawn; on closing it goes on from that frame.
- MUST (UI): one panel layer above all scenes, with the three tabs; the scenes only tell it their mode.
- MUST (data): one read-only page of facts per panel (`PanelFacts`), filled from the state, tested without a scene.
- MUST (UI): the pages HQ and CREW from the existing kit: `Polaroid`, `ZineCard`, `RaidBoardCard`, `RaidUpgradeSticker`, `LinerPanel`, `PencilWords`, `GlassScrim`.
- NICE (effects): the slap.

## 7. Open rule questions
In `group_panels.md`, section 8.

## 8. Checks
1. Stop the film at the press and at the closing: is the picture behind the same, to the wheel's tick?
2. Within a quarter of a second, is there one thing you look at first, and is it the answer to the key?
3. Do the three tabs stay where they are?
4. Would you know that nothing can be changed here?

## 9. Test entry
Fight: `combat_start` of the review pack, press C at rest and again while the wheels spin. Street: `route`, press H. Raid: fixture `raid_middle.json`, frame 20, press C; and in the middle of a walk, press H.
