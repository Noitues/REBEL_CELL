# What the city answers after a run, on the port's campaign

Read from `port-campaign-b` f5b1b990b beside `claude/helper-city` 9327a34f1 (31 Dec). The adapter `CityAnswer` and its test are in `docs/handoff/answer_port/`;
in a tree of the port 18 of 18 pass (11 of them ours, 7 city's). Not in the game yet, and nothing here has been seen on a screen: only the facts are tested.

## To be ruled

1. **Who gives a level?** In the port a level comes only from the raid: XP for each of its rounds, or trained for credits in its plan. If its raid goes and J2.12's comes, **nobody
   levels up any more**. *Proposal:* J2.12's rule, one level for a won run, with the port's own offer (its roll, its wheel). Then E1 and G1 stand as approved. Rules work, not in the adapter.
2. **When may it be picked?** The port takes `talent:` in the raid and on its aftermath page, not on the map (`/root` it takes on the map). *Proposal:* on the map and the
   briefing too. Until then the chevrons can be seen in the city, but the press must open the page to look only.

## What stands where

| | Ours, approved | In the port | What the adapter does |
|---|---|---|---|
| E1, E2 won | the block turns ours, the photo is locked there | `claim_site`, then the reward page, then the map with "stay or move in" open (`c.adv`). Nobody is locked | the photo lands at the place, `asked` says the question is open |
| E1 lost | the photo goes to the hand, struck out | gone from `c.crew`, only the name is kept. The safety net can save them once | keeps them in the picture for this one answer; saved by the net: nobody dies, nothing is taken |
| E2 raid | the raid is told last, and what opens is told after it | the raid is queued and starts only after "stay or move in" | tells it at once; it goes where the dashes went, whatever is answered (tested) |
| E2 power | a length of the Core goes out | the same: AUTOCLAVE has five abilities, each off while its tier 3 site is ours | `powers` from the boss's own data, compared with what its fight reads (tested) |
| G2 `/root` | sticker or upgrade | a pick of three stickers after a milestone (`doc_offer`, more in `doc_q`), and MENDER repairs (`mend_q`) | all of them are "something waits at our HQ" |
| G3 tier | TIER 2 after two of tier 1 | each chain opens its own next site; tier 2 with the first win | told when the highest open tier rises, so once for each tier |
| G3 their HQ | after three of tier 2 | after three hacks, so three of tier 3 | their HQ opens with the third hack; three of the five lengths are out by then |

Correction for city's README: the five bars on the tower **do** have a meaning in the port (chains A to E, from the foot up).

## Who owns the pages

- **The talent wheel is the port's page** (`TalentPickPanel`, in panels' CREW), as the orchestrator sees it too. Agreed with panels (31 Dec): they give CREW opened at one person with the pick open, where the photo
  stands on it, and signals for picked and closed. Our answer opens it from the photo and closes it back to the photo.
  Our `LevelChoice` keeps the photo's way there and back; its own page, slap and notes go. The port lets the player put the stickers on the wheel, so it is no single press.
- **`/root` is the port's page on its HQ screen** (`doc:pick:N@W`: a sticker, then its wedge). Our `RootChoice` keeps the way from the sign to it and back.
  **Nobody mounts that screen yet:** it is a place opened from the city map, so not one of the panels. Panels would take it if it is given to them.
- **City** owns `CityCampaign`; `CityAnswer.city` only adds to it (tier, powers, choices, waiting raid). City may take those lines in, then ours go.
- **City** asks "stay or move in" at the place just won, as they propose. The answer ends before it.
- **Fight** calls three things from `BStage`, below.

## How it is used

1. `CityAnswer.leaving(gs, places, way, site, op)` **before** `site:ID@OP` is applied. In a resumed run: without site and op.
2. When `ready()` is true (map or briefing, the reward settled): `CityRound.run_over(answer.turn(places, way), end)`.
3. `AnswerView.waiting_pressed(place)`: `CityAnswer.asks(gs, place)` says which page, for whom, and why the rules refuse it now.

## Left for the joined tree (ours)

- No padlock on a photo that is `asked`.
- `Opening.POWERS` still says FEED, SHORT, MORE, SHIELD, DEEP. The port's names are SECOND BARRIER, LONG SEALS, REGROWTH, FAST MENDING, DEFUSING BARRIER (`CityAnswer.abilities`), and
  our five signs beside them mean J2.12's powers. The port draws icons of its own in `FwBossDoc`.
- The chevrons stand at places only. In the port most people are in the hand, so they need their place on a photo there.
- A place that holds two sites of a chain is shown as theirs again when the second one is told, although its first stretch is ours. Better: half and half. City's to say.
- The way to the port's two pages and back, and the films.

Not covered: a lost fight at their HQ (the port then sends a raid) is told like any other loss; a won one is the campaign's end and not ours.
