# Raid upgrades in the place of weapons: what would change

Read at hub `814cab38e` (batch 26), 2026-12-31. **Decided by the designer and built since (batch 30, `raid/gains.md` shows every page); what follows is the plan as it was.** The new raid (GDD 7) reads no weapon, device, mod or trait. The proposal: the raid's own 15 UPGRADES (RAID_RULES 9: four at most, ranks I to III) take the weapons' place.

**In short:** what the upgrades do is ported and judged; what is missing is getting them. All of it can stand behind one switch, `raidUpgrades`. With it off nothing changes, so no golden is touched.

## Getting an upgrade: ported, and missing
| | In the port |
|---|---|
| what each one does in a raid, ranks, the extra traps | yes (`RaidBState.has_upgrade`, `rank`) |
| kept from raid to raid; the newest rank lost after a bad HARD raid | yes (`RaidBStand.upgrades`, `RaidBAfter`) |
| three to choose from, only what this crew can use; a fifth takes the place of one (`offerPicks`, `useful`, `gain`, `pick`) | **no**: one new class, with its own dice from the campaign's seed and its own recordings |
| what pays one: a site of tier 2 or 3 (`growth.js` UPGRADES); a raid with everything burned, or a HARD one with nearly everything | the raid counts its own (`RaidBResult.up`), nobody pays them out |
| the sheet to pick from | drawn (`raid/spoils_gain.md`), not in the campaign |

## Every place with a weapon
| Place | Today | With the switch on |
|---|---|---|
| New campaign: `pick_starters`, `BStartPairs` | each operative starts with weapons | not shown. **Still drawn**, or every later draw of the `operatives` stream moves |
| Netrun won: `_nr_entry` "wpn", `BNetrunRewardView` | RAID WEAPON among the goods | gone, or an upgrade (question 1) |
| Netrun won: `_nr_entry` "upg" | weapon slot, inventory, depot, vault, repair | only repair |
| Site of tier 2 or 3 won | nothing of its own | pick 1 of 3 upgrades |
| ARMORY: `BCampaignArmory`, `HqChestArmory`, `BWeaponsScreen` | weapons and devices, at every station | upgrades, or the pieces for one raid (question 1) |
| ORDER: `ws:order`, `HqChestOrder` | a weapon for the next raid | the leaf goes |
| WORKSHOP: `HqChestWorkshop`, `BHqScreen` | device stars, inventory, depot, vault, repair | only repair; the rest works on the old raid alone |
| Slots and merging: `ws:slot`, `BCampaignMerge` | a slot more; three make a star | both go; a rank takes the star's place |
| Somebody lost or sold: `StreetSession.stash_locker` | their weapons stay with the cell | nothing to do: upgrades are the cell's |
| ROSTER, dossier, `BOpsView`, `BTalentsScreen` | a person's weapons | the traps they bring |
| ARCHIVE: `BArchiveLog` "weapons", `ArchiveLookup` | the file WEAPONS | the file UPGRADES |
| Map: door MARKET (`BMapView`, `BCityPage`) | opens the weapons | opens what the Armory then sells |
| Relics ARMORER, QUARTERMASTER | cheaper merges, weapons carried over | nothing to do: only the end of an old raid offers relics; the new raid offers none, of any kind |
| Traits (DEMO, MASTER, TWO-GUN, WIRED ...) | work on weapons in the old raid | **do nothing in the new raid**, already now (question 3) |
| Talents (VETERAN HANDS, STAR POWER, SWARM TACTICS ...) | HQ and ROSTER say what they did with weapons | they have a rule in the new raid, and the campaign's pages say it (`TalentW2Text.raid`) |
| The old raid (`raid_*.gd`, `ui/raid/`) | all of it | stays for the goldens, untouched |

## Old saves
A save is the seed and the moves. It would say `raidUpgrades`, as it says `assist2` (format 15). A save of format 14 or less replays with the switch off: its weapons, its Armory and its credits stay as they were, and it never gets an upgrade. Changing it halfway is not possible, for its moves name weapons.

## Goldens
None changes: they are recorded without the switch and pin it to 0. These would notice a mistake: `b_campaign/armory`, `merge`, `raid_plan`, `campaign_raids`, `b_campaign_v51`, `b_campaign_layout`, all of `b_raid`. New ones are needed for the offers and picks, against `raid_rules.js`, and for a campaign with the switch on. Screen tests to change with it: `test_sc1_hq_screens`, `test_hq_table`, `test_ws1_weapon_cards`, `test_b_city_campaign_mouse`, `test_prs1_start_reward_bots`, `test_phb1_archive_books`.

## To decide
1. **Does the Armory sell upgrades?** In the browser they are only won; credits buy repairs, recruits and pieces for one raid. J2.13 is balanced on that: sold upgrades make raids easier the richer we are. My advice: won only, and the MARKET sells the pieces of `RaidBShop`. If sold after all, then at a steeply rising price, and measured with bots first.
2. **"Lockers give one".** No locker on the street gives a weapon today; the word means a person's own store. An upgrade from the street would be a new source, with the same question of balance.
3. **Traits and the two relics:** a rule for the new raid each, or out of the offer?

## Order of work
1. Offers and picks as rules, with recordings: done, off (`RaidBUpgrades`, `RaidBWins`; the switch is `upgrades_won` in `raid_b_after.tres`). 2. The switch, the save's format, what sites and raids pay (raidend with runend). 3. The sheet to pick from after a netrun and a raid (runend). 4. MARKET, ROSTER, ARCHIVE.

## The 18 traits today
**Every one of them does nothing: not in a fight, not on a netrun, not in the new raid.** Only the old raid (`raid_*.gd`) reads them. What is left of a trait in the campaign: each person is dealt one from their class's list, and with a chance of 45% a second of any kind; it decides which starter weapon can be drawn for them, itself of use only in the old raid; and the page where the first crew is chosen, ROSTER and ARCHIVE show it with the words below, which promise something that never happens.

| Trait | What the page says it does (old raid only) |
|---|---|
| BRAWLER | +1 damage on units within 1 cell of its cell. |
| COOL HAND | Its first shot each round goes to the toughest unit in reach, ×2. |
| CROSSFIRE | +1 damage a hit while it stands within 1 cell of a crossing or chokepoint. |
| DEMO | Barricades from its weapons +3 hp; splash and blasts +1 damage. |
| GHOST | May set up inside the no-go zone. |
| INVESTOR | Raid interest cap +1 for each INVESTOR in the crew. |
| LONER | +1 damage and +1 reach while no other operator stands within 2 cells (alone on its stretch of road). |
| MASTER | A weapon it holds ALONE counts one star higher (a second weapon takes that away). |
| OPPORTUNIST | +1 damage to a unit that is jammed, slowed (TAR, LURE, Slick) or held at a barricade. |
| OVERCLOCK | Acts twice on tick 1. |
| POINT MAN | +2 damage on hits on the lead unit (the corp unit farthest down the track). |
| SCAVENGER | +1 credit for each kill it lands. |
| SPOTTER | Operators on the spots next to it get +1 reach. |
| STEADY | +1 reach. |
| STOIC | +1 armor against suppression (Snipers, Mortars, EMP Drones, Flankers cost it fewer shots). |
| TINKER | Devices within 2 cells of its cell work harder: MINE +3, SHOCK FENCE +2, TAR +1 skipped move, SENTRY +1 damage, a DECOY takes no damage from the first shot each round. |
| TWO-GUN | Holds 2 weapons; both fire. |
| WIRED | Jams +1; every unit its other weapons hit is jammed too. |

## "Out" is prepared behind the same switch (off)
`upgrades_won` in `raid_b_after.tres`, read once by a new campaign as `BCampaignSession.old_raid_out`. On:
- The start page, ROSTER and ARCHIVE show no traits and no raid weapons; OUR CELL has no line ARMORY. The dice still draw both for everybody, so no draw of the campaign moves.
- FAST LEARNER and TRAINER are not offered and have no page in the ARCHIVE. They are the only two talents that do nothing at all: experience no longer gives a level, and TRAINER doubled the bench's help only in the old fight.
- These have no rule in the new raid and stay, for they work on a netrun: CHAIN RUNNER, HEADHUNTER, SECOND HOLSTER, LONG SHOT and WARM BARREL in fights; the twelve cross-trained ones each put a card in the deck; BANKER and MENDER pay from the bench.

Not done: the traps a person brings in place of their weapons (ROSTER has the room), the file UPGRADES, and the places that give weapons (table above). Before the switch goes on, the save has to say it (format 15), for it changes what is offered.
