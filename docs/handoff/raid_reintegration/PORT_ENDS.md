# The port's ends, shown our way

Read in `port-campaign-b` f5b1b990b. Adapter and test are in the game: `EndCampaign` (`scripts/ui/hq_edge/`), `BCrewBook`, `test_end_campaign.gd`; mounted by `BCampaignEnd` (H3, H5) and `BEndPage` (H6). Our pictures, playing two real campaigns of the port: `stills/port_ends.jpg`; to play them:
`end_lab.tscn -- --edge=port_up` (`port_up_again`, `port_won`, `port_file_won`, `port_file_lost`).

## Every end, and what shows it

| What happens (`EndCampaign.at`) | Where the port says so | Ours |
|---|---|---|
| Somebody goes to their HQ | `site:HQ@OP`; `street.site_id` is `HQ` | H1: long the first time, short after that |
| The boss is beaten: **WON** | `end_kind` `won` | H3, then H6 won, then H7 |
| Lost to the boss, somebody is left: **THROWN_BACK**, no end | `reward` with `offer.boss` | run's end DOWN in the last room; then the retry raid on our HQ comes at once |
| The same, but the safety net catches them (once) | also `offer.saved`, true after an ordinary run too | nobody falls: DOWN, with the photo pulled back up (`RunEndStage.NET`) |
| The last one falls, on a run or at the boss: **NOBODY_LEFT** | `end_kind` `cell` | DOWN, H5 nobody left, H6 lost |
| Our HQ falls in a raid: **HQ_FELL** | `end_kind` `hq` | `HqLost`, then H6 lost |
| The attack fails and that alone ends it: **REPELLED** | `end_kind` `boss` | only with lever `boss1Camp` 0, so only old saves: H6 lost, nothing before it |
| We stop | RESTART CAMPAIGN in the pause, confirmed there: the only way to a new campaign over a running one | H5 WE STOP on the way up (`RunBridge.up`): our people leave, our lights go out, the new campaign's ground comes on under the same camera. No file, no new button |

## The boss's powers are our five lengths, one to one

The port plays one boss, AUTOCLAVE (a second, THE BLOOM, waits behind a switch and was not looked at). Its table gives each tier-3 site one power. From the lowest length up:

| Length | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Site | A3 | B3 | C3 | D3 | E3 |
| Power | SECOND BARRIER | LONG SEALS | REGROWTH | FAST MENDING | DEFUSING BARRIER |

- **City's README is wrong in one line:** the five bars do have a meaning in the port. City can take them from `EndCampaign.powers(gs)`.
- Their gate opens after three tier-3 hacks, so on the first way up at most two lengths usually burn.
- **Different from J2.12:** there a power is off for good. Here it is on again when they retake the site (`taken`), and off again when we win it back. The pictures read the state each time, so they are right;
  the moment a length lights up again belongs to the raid that lost the site, and is not staged.

## What our pictures read, and where the port keeps it

| Read | Port |
|---|---|
| powers: name, out | four-wedge boss table, `TakeoverBoss1.held_ids` |
| powers: who won it, whether its strike was shown before | **kept nowhere**: new `BCrewBook` |
| crew, who fell and where, their class | `crew`; of the lost only the callsign is kept: `BCrewBook` |
| who goes in / the winner | `street.op`, kept in the book |
| districts that are ours | `CityCampaign` (one place for that rule) |
| faces | class and callsign through `BHqLook.CLASS_BUST`, so they match the port's own pages. `gunner` etc. have no photo of their own |
| file: Heat, marks, sites, raids, HQ, hacks | `heat`, `fired`, `sites`, `raids`, `hq_hp`, `hacks` |
| file: rank, runs, posts | `lv`, `BCrewBook`, `station_of` |
| file: schematics, ICE, earlier campaigns, story | **does not exist** |

`BCrewBook` changes no rule and is not in the digest. It is swept after every move like the port's `BArchiveLog`, so an old save rebuilds it by replaying. Somebody sold is neither lost nor on the last picture,
but stays on the length they put out.

## The paper at the end

**Ruled:** our folder stays the paper (its fall, stamp and last flight are approved), and takes over what `BEndScreen` says better.

| From `BEndScreen` | |
|---|---|
| Cause of the end in one line (`headline`) | **stays**: our STATUS says "home server BREACHED" even when nobody was left |
| Fates: CAPTURED for who was at our HQ when it fell, "last seen" for the others | **stays** |
| Raids one by one, with their Heat | **stays**, on a sheet of its own under the crew's; the report keeps the line with their number |
| Sites by chain and tier | **stays** as "held, taken" |
| After a win: a heart and "for ..." by each of our dead | **stays**, in our marker in the file |
| NEW CAMPAIGN with the next seed, MAIN MENU | **stays**, on our two stickers |
| Desk, HUD bar, crumb, dial, survey photo, carbons, routing slip, THE CITY IS OURS, WE GOT OUT | **goes**: the World, H3 and the stamp show it |

From our own file schematics, "down", ANNEX B (ICE, earlier campaigns) and the note's "flag ICE" are left out when the campaign has no such fact (`DossierFacts.NOT_KEPT`): **built**.
The lines from the port's page are **built** too, but for NEW CAMPAIGN with the next seed, which is the port's own move (slice 5). Somebody caught is not counted in "still at large" (the port counts them).

## Rewards: who holds the camera

`BStage` holds it. No reward page moves it, and none brings a background.

| Port's page | Where it hangs | Camera |
|---|---|---|
| `reward` after a fight, elite, rack | the room just won, its lock open | stands where the fight stood; goes on when the page has sent its last move |
| `reward` at a terminal, `safe`, `event` | that room | the room's own stand |
| `reward`, last rack: SITE CLAIMED | the last room | stands; then TAKEN goes up the house |
| `reward`, lost (`BLossPrintout`) | nowhere | the photo of DOWN takes its place; its facts (deck, credits, Heat) have to go onto that picture |
| `nreward` (goods, people) | over the street, after TAKEN is at rest | TAKEN's last stand; it goes home after `nr:take` or `nr:skip` |
| stay or move in (`advance`) | the city, at the place just won (city's) | city |
| after the boss | there is none, the campaign is over | H3 |

The first four rows are for rooms and runend to confirm.

## Ruled (orchestrator, 31 Dec)

Our folder is the last paper. The safety net at the boss: DOWN with the photo pulled back up. "We stop" plays, short, for NEW CAMPAIGN over a running one. `BCrewBook` goes in with fight's tree.
