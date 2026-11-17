# Campaign B name map (APPROVED 2026-11-14; drafted in slice S0a)

## Approved 2026-11-14 (designer: "All defaults")
The `?` rows below are settled by these rulings (also in `docs/DECISIONS.md`):
1. Fight plan step WAVE is renamed **SURGE** (code `plan_surge`); "wave" is the raid wave only.
2. Player text: "netrun" = the run on one site; "street" = its 8-node map (code `street`).
3. Our base = **HQ**, the corp's = **Corp HQ**; the raid's `core` / `coreMax` = HQ integrity.
4. One currency, **credits** (the old Cycles / Schematics are not mapped onto it).
5. The raid "operator" is the **operative** (one word everywhere).
6. **Retake** (corp retakes a contested site) and **take-back** (the last claimed site on the route falls when a raid
   reaches the HQ) stay two words.
7. **Star** = a weapon upgrade only; the Waves star rating retires.
8. Wheels, plans, doctrines and units are **generic** content; Solace identity comes through art (corp color + material).
9. Every other row as drafted; corp units use the export's own names (`units.json` field `n`: Bike, Drone, EMP Drone ...).
10. Old wheel types (`WheelData`, `SliceData`, `RingSegmentData`, `WheelSlotData`, `InnerRingData`, glyph tables) are deleted
    with the old enemy / class / boss / rank-reward content at S10.
11. The Solace Bloom stays as a street LOOK (art-pass owns it); its rules (`bloom_rules`) retire at S10.
12. The new raid resolver is `scripts/core/raid_round_resolver.gd` (`RaidRoundResolver`); the v0.9 `raid_resolver.gd` is
    deleted at S10.
13. The `test_proto_*` scripts are deleted at S10 with the prototype code they test.


Prototype word (from `ENGINE_ORDER.md` and the export data) -> proposed GDD word -> the GDD v2 word it replaces -> code
identifier stem -> Solace or generic -> note. Rules used: GDD words win where the concept is the same (grep of `docs/GDD.md`);
US English; no new mechanic. "Solace or generic" follows ART_CANDIDATES 3.9 (one corp at a time, Solace first; the
prototype's content names carry no corp identity): G = generic content that every corp can use, S = could take a Solace
skin later, G/S? = the designer must say. Rows marked `?` are unsure (reason in the note). This changes no code. Approved
by the designer 2026-11-14 (PORT_SPEC S0 acceptance).

## A. Fight (the Takeover netrun node)

| Prototype word | Proposed GDD word | GDD v2 word replaced | Code stem | G / S | Note |
|---|---|---|---|---|---|
| Takeover (TK) | Takeover | Shifting Waves (GDD 2) | `takeover` | G | PORT_SPEC already uses it. `?` the page also calls it "netrun node"; GDD says "fight". Keep GDD "fight" in text, Takeover as the mode name. |
| fight / netrun node | fight | fight | `fight` | G | Same concept as GDD 2. |
| wheel (12-segment) | wheel | the tower / the ring | `wheel` | G | `?` GDD v2 "wheel" meant the 30-tick player wheel (v0.9) in older text; in v2 the tower. Risk of old-wheel confusion until S10 deletes it: code stem `takeover_wheel`. |
| segment | segment | tower slice / ring slot | `segment` | G | Old `slice` stays the retired wheel word. Never say "slice" for a Takeover segment. |
| owner `us` / `corp` | runner / corp | player / enemy | `owner` (`US`, `CORP`) | G | `?` prototype `us`; GDD has "operative". Code enum `Owner.RUNNER / CORP`; text "yours" / "the corp's". |
| segment 0 / start segment | start segment | (none) | `start_segment` | G | |
| pointer | pointer | Trigger pointer? | `pointer` | G | `?` GDD v2 uses "Trigger" for a card; "pointer" is also a v2 word for the tower tip. Keep "pointer"; confirm no clash in GDD 2.12. |
| plan / SEQS / plan step | plan, plan step | wave lineup (GDD 2.10) | `plan`, `plan_step` | G | Corp plan strip. |
| wall / WALL / PWALL | wall | defense type "Block" | `wall` | G | Walls last one turn. |
| seal / SEALED | seal (sealed segment) | (none) | `seal` | G | Immune to everything. |
| CRUSH, LOCK CRUSH | crush | (none) | `crush` | G | Plan step names stay uppercase in UI. |
| WAVE, LOCK WAVE | SURGE | wave (GDD 2: unit wave) | `surge` | G | `?` Rename: "wave" in GDD v2 means an enemy wave in Shifting Waves; keeping WAVE would collide in text. Proposed `surge`; code `plan_surge`. |
| escalation | escalation | (none) | `escalation` | G | Soft, capped (ruling 2026-11-10). |
| ramp | ramp | (none) | `ramp` | G | |
| strength row / TIER (`TK.TIER`) | strength row | tier table (GDD 11.8 ICE levels) | `strength_row` | G | Tier-only; never reads the build. `?` GDD 11.8 "ICE difficulty" is a different knob; kept separate. |
| street | netrun (the run on one site) | Netrun map (GDD 4.2) | `street` | G | GDD "netrun" = the whole run; "street" = its 8-node map. Proposal: text says netrun, code says `street`. `?` designer may prefer "street" in text (city streets link raids and netruns, ruling 2026-11-10). |
| node kinds: fight / ROUTER | Router | Router | `node_router` | G | Prototype `node_labels` already equal GDD. |
| elite | Elite Router | Elite Router | `node_elite` | G | |
| rack / SERVER RACK | Server Rack | Server Rack | `node_rack` | G | |
| shop / MAINFRAME | Mainframe | Mainframe | `node_mainframe` | G | |
| event / TERMINAL | Terminal | Terminal | `node_terminal` | G | |
| boss / BLOCK SERVER | Block Server | Block Server (named in `node_labels`; 0 hits in GDD) | `node_block_server` | S | `?` Not in the GDD text; a Solace-flavored word. |
| cache | CACHE | CACHE | `node_cache` | G | `?` also an emplacement and a segment type (CACHE): three uses. Keep CACHE for the node; segment type becomes `CACHE` too (see D). |
| terminal (street healing) | Terminal | Terminal | `node_terminal` | G | Same as event. |
| run health | run health (HP) | run HP | `run_health` | G | Carries across a street; no refill. |
| card | card | card | `card` | G | |
| junk | junk | (none) | `junk` | G | Six kinds: BURN, DEADCODE, GLITCH, HANDSHAKE, LEAK, TOLL. |
| unique | unique | (none; closest: Daemon) | `unique` | G | Replaces Daemon's role per spec 8. |
| implant | implant | Firmware | `implant` | G | Replaces Firmware (GDD 6.1). One word, no "chip". |
| firmware | (retired) | Firmware | -- | -- | Removed at S10. |
| daemon | (retired) | Daemon | -- | -- | Removed at S10; unique takes its card-like role. |
| tower slice | (retired) | tower slice | -- | -- | Waves word. |
| protocol / segment type (CACHE CORE FIREWALL ICE NODE RELAY SPAWNER TURRET) | segment type, protocol | ICE (GDD 2.4 defense types) | `segment_type`, `protocol` | G | `?` The same eight words are the raid emplacement kinds (section C): same word, two meanings; GDD should state the link. |
| status (25: ADAPT ... WEAKENED) | status | status (GDD 2.x) | `status` | G | |
| class (FIXER GUNNER HACKER SAPPER) | class | class (Breaker only in v2) | `operative_class` | G | 4 classes replace "Breaker only"; per-operative class decks. |
| talent | talent | Rank reward (GDD 5.3) | `talent` | G | `?` v2 Rank gives upgrades; talents are raid XP picks. May fold into "rank reward" in text. |
| trait | trait | (none) | `trait` | G | Rolled at recruit. |
| build (12) / build tag | build | build (GDD 6) | `build` | G | Reference decks per build. |
| unique roll (33 / 66 / 100 %) | unique roll | (none) | `unique_roll` | G | |
| star / star rider | star | Stars (GDD 2.11) | `star` | G | `?` v2 Stars are a fight rating; in the prototype stars are weapon upgrades and fight-challenge rewards. Possible clash. |
| strength row `maskTypes` | masked fight types | (none) | `mask_types` | G | Real game shows only regular vs elite. |

## B. Campaign

| Prototype word | Proposed GDD word | GDD v2 word replaced | Code stem | G / S | Note |
|---|---|---|---|---|---|
| site | site | Site / Exploit Site (GDD 3.1) | `site` | G | |
| tier / site tier | tier | tier | `tier` | G | 3 of 5 tier 3 sites, then HQ. |
| claim / claimed site | claim / claimed | claim (GDD 3.3) | `claim` | G | Same concept. |
| contested | contested | (none) | `contested` | G | |
| retake | retake | (GDD 3.3 "reclaim") | `retake` | G | `?` v2 says "reclaim". Prototype also has take-back (below). |
| take-back (HQ reached) | take-back | (none) | `take_back` | G | `?` retake vs take-back is subtle; designer may want one word. |
| Heat | Heat | Heat | `heat` | G | Same. |
| Heat thresholds 25 / 50 / 75 | raid mark | Heat level, "every 13 Heat" (GDD 7.1) | `raid_mark` | G | Rule changed: marks 25 / 50 / 75 / 100. |
| PURGE (Heat 100) | PURGE | purge raid (GDD 7.1) | `purge` | G | |
| HQ integrity | HQ integrity | Home Server integrity (GDD 3.2) | `hq_integrity` | G | `?` v2 "Home Server" = our base. Proposed: our base = "HQ" (the corp's is "Corp HQ"). 0 = campaign lost. |
| corp HQ | Corp HQ | Block Server / HQ | `corp_hq` | S | |
| Cover | (none) | -- | -- | -- | Not in GDD; prototype never used it after 11-08. |
| credits | credits | Cycles, Schematics | `credits` | G | `?` Prototype has one currency "credits" and a raid cash. Needs a ruling: map to Cycles (street) and Schematics (HQ)? |
| relic | relic | (none) | `relic` | G | Raid reward. |
| operative | operative | operative | `operative` | G | Own deck each. |
| recruit | recruit | recruit | `recruit` | G | |
| operator (raid) | operative | (none) | `operative` | G | `?` Prototype "operator" = the runner in a raid; GDD "operative" is the same person (ruling 2026-11-07). One word. |
| roster | roster | roster | `roster` | G | |
| station / stationed cell (v37) | **station** (the operative's tap: HQ or a claimed site) | (none) | `station` | G | Added at SY1 (STATIONING_SPEC, designer 2026-11-14). `?` text: "stationed at", "cell" for the operative at a site; a claimed site nobody is stationed at is a **dormant tap**. Proposed, not yet approved. |
| reach / run remote (v37) | **reach** / **remote run** | (none) | `reach`, `remote_run` | G | A netrun launches from the station at a site next to it; an operative at HQ may run **remote** (Heat +`remoteHeat`). Proposed. |
| pin / regroup (v37) | **pinned** / **regroup** | (none) | `pin`, `regroup` | G | Pinned = held at the station until the next raid has resolved; regroup = the free restation after a raid (pin rule A). Proposed. |
| restation (v37) | **restation** | (none) | `restation` | G | Move a cell to another station, paying Heat or credits. Proposed. |
| advance (v37) | **advance** | (none) | `advance` | G | After a won netrun the winner moves into the site just taken, free. Proposed. |
| trace / trace road (v37) | **trace** / **trace road** | (none) | `trace`, `trace_road` | G | `?` "trace" already names the Heat story word and the TRACED status; the raid road that passes the site with the most launches. Proposed; check the clash before it reaches text. |
| evacuate (v37) | **evacuate** | (none) | `evacuate` | G | Before a raid an operative on its road gives the site up without a fight and fights at HQ. Proposed. |
| site raid (v38) | **site raid** | (none) | `site_raid` | G | Added at SY2 (STATIONING_SPEC 9, designer 2026-11-15). The Heat 25 / 50 / 75 raid on one claimed site (the traced one) as a small fight on the streets around it. No clash. Proposed. |
| supporter (v38) | **backup** (player text) | (none) | `support` (code, as the page) | G | An operative at a claimed site next to the target joins the site raid from their side. `?` "support" is the raid role SUPPORT and the chain SUPPORT + REACH (19 texts): player text **backup**. Proposed. |
| PURGE recall (v38) | **recall** ("the crew is recalled to HQ") | (none) | `purge_recall` | G | The Heat 100 PURGE recalls every living operative to HQ for the full-crew fight. No clash ("recall" is in no export name or text). Proposed. |
| claim order (v38) | (no player text) | (none) | `claimed_at` | -- | The latest claimed site is the fallback site-raid target; never shown as a number. |
| dock / undock (v40) | **dock** / **undock** | (none) | `dock`, `undock` | G | Added at SY3 (RAID_LOOK_MELD_PLAN 4, designer 2026-11-15). Put a weapon on a socket near its operative / take it off (an undocked weapon does not fire). `?` "loading dock" is a street place name (4 street_gen texts): a noun there, a verb here; no rule clash. Proposed. |
| socket (v40) | **socket** | (none) | `sock` (state), `socket` (code) | G | A street intersection near the operative where one weapon docks (`dockPerSocket`). No clash (0 export texts). Proposed. |
| beacon (v40: the operative fixed on its site) | **pinned** (player text: "pinned at B2"; designer 2026-11-16: "I liked pinned instead of post"; replaces "post" in every player text) | (none) | `beacon` (code, as the page: `dockBeacons`, `o.bcn`) | G | `?` "beacon" is the BEACON device (a reach aura) and is in 50 export names and texts (devices, chains, workshop devices): the player word is **pinned** (ruled 2026-11-16; "post" retired). |
| covering / cover limit (v41: a supporter's docked guns) | **covering at N%**, **keeps its own guns**, **cover limit** (as the page) | (none) | `supPct` (act), `dock_sup_*` (levers), `kept_by_supporter`, `cover_limit` (codes) | G | Added at SY4a (prototype v41, designer 2026-11-15): a backup operative's docked guns deal `dockSupPct` percent of each hit, its own guns stay with it (`dockSupKeep`), at most `dockSupMax` dock into the fight. `?` "cover" is already the talent tag COVER FIRE and the raid's cover readout (`coverOf`, `coverTx`): the page words are kept; a ruling may pick another verb (e.g. "backing at 15%"). Proposed. |
| route slot (v42: where a weapon or a street device goes) | **street slot** (as the page: "a street slot holds one piece, a weapon or a device") | (none) | `slot_rule`, `slot_share` (levers), `slot_piece` (code) | G | Added at SY4b (prototype v42, designer 2026-11-15: "Barricades take those same route slots as weapons would"). Every street cell within the dock radius of an operative's site; one piece per slot. `?` "slot" already names a weapon slot (`no_free_slot`, slot2Lv), the claimed-site defense slot (row above) and the site slots whose names wait (PORT_SPEC 16): keep the qualifier "street slot" in player text; with slotRule 1 the v40 word "socket" is the same place (a street slot), so the screens may say "slot" for both. Proposed. |
| deflect heat (v42: the shop's Heat-down buy) | **Deflect heat** (shop button; the safehouse free action stays **Lie low**) | (none) | `shop:heat` (move, unchanged), `shopHeat*` (levers) | G | Added at SY4b (prototype v42 text only, ids unchanged). No clash (0 export texts besides the shop). The port's shop buttons are in `scripts/ui/` (S8c): "LIE LOW (Heat -N)" on the map and the HQ workshop read "DEFLECT HEAT". |
| weapon locker (v43: the drafted raid weapons an operative keeps between raids) | **locker** / **weapon locker** (as the page: "Locker: ...", "locker spare"; the cell's pooled weapons are the **shared inventory**) | (none) | `lockerRule`, `lockerPackSpare` (levers), `keep` entries `{k, st, mod, lk, eq}`, raid weapon fields `lk` (owner) / `cy` (from the shared inventory), `C.carry` (the shared inventory) | G | Added at SY4c (prototype v43, designer 2026-11-15, PORT_SPEC 16 "raid weapons persist per operative"). Clash check over the v43 export (every name and text) and `assets/text/strings.csv`: "locker" appears only in the v43 texts themselves (PACK RAT, Quartermaster, the raid50-locker scenario, the lever descriptions); the only other hit is the substring of "Overclocker" (a retired class name). "spare" names a locker weapon kept unequipped (eq 0); "kept" stays the v42 word under lockerRule 0 (the HQ screen still reads "(kept)"). Proposed. |
| raid round-1 full shop (v44) | **FIELD SUPPLY** (raid screen panel "FIELD SUPPLY", brief button "TO FIELD SUPPLY", refusal "only the round 1 Field Supply rerolls"; was the page's "ARMORY (round 1 setup, the only full shop)") | (none) | `armoryRule` (campaign and raid lever; code ids unchanged) | G | SC2, designer 2026-11-16 ("round-1 raid shop = FIELD SUPPLY"). APPROVED. Added at SY4d (prototype v44, designer 2026-11-15). **Clash:** "Armory" is already the mainline (wheel-era) asset store ("ARMORY %d/%d", "Back to the Armory.", 19 strings.csv rows) and the raid lever `ARMORY` (inventory size, not player text). Campaign B shows no mainline Armory text, so the page word is kept; Q designer. Proposed. |
| raid shop from round 2 (v44) | **Resupply** ("RESUPPLY (round N)") | (none) | `resupplyOffers`, `resupplyReroll`, `resupplyAuction` | G | Added at SY4d. Clash check over the v44 export and strings.csv: no other use. Proposed. |
| station shop between raids (v44) | **armory** at a station / **city armory** ("ARMORY at B2") | (none) | `armoryCityOffers`, `armoryCityDevices`, `lockerMax`, moves `arm:w:` / `arm:d:`, `C.armSold` | G | Added at SY4d; same clash as Armory above (the station's armory vs the round-1 Armory share one word on the page). Proposed. |
| devices bought for a station (v44) | **stock** / **site stock** ("stock TAR, DECOY (2/3)") | (none) | `siteStockMax`, `C.siteStock`, raid device `src: "stock"` | G | Added at SY4d. Clash check: "Shop Stock" / " SHOP STOCK " (mainline shop heading) and flavor text ("Solace stock"); no Campaign B use. Proposed. |
| the HQ station's shop between raids (v44 city armory at HQ) | **STASH** (Weapons screen chip "STASH", "STASH devices: ... (n/m)"; the other stations keep "ARMORY <site>") | (none) | station id `HQ` in `armoryCityOffers` / `C.siteStock["HQ"]`, moves `arm:w:HQ:` / `arm:d:HQ:` (unchanged) | G | SC1, designer 2026-11-16 ("Raid shop and HQ stock need new names": round-1 raid shop = FIELD SUPPLY, raid screens slice; HQ stock = STASH). Read as the HQ station's whole shop (its weapon offers and its device stock). APPROVED. |
| XP / level | Rank | Rank (GDD 5.3) | `rank` | G | `?` check numbers differ. |
| session log | session log | (none) | `session_log` | G | |
| operative loss (permanent) | operative lost | operative death | `operative_lost` | G | Same rule as GDD 1.2. |
| safety net (once per campaign) | safety net | (none) | `safety_net` | G | |

**SY2 clash check (2026-11-15, v38 export, every name and text of the content files).** station / stationed, restation, advance, evacuate, remote, regroup, dormant, site raid, recall: no clash. **pin**: the raid chain PIN + SNIPE and the weapon tag `pin` (9 texts, raid screen: a pinned unit stops moving): `?` keep "pinned" on the map only, or player text **holding** for the station pin. **reach**: 87 texts (raid reach in cells, talent / mod REACH, chain SUPPORT + REACH, device SHARED REACH): `?` player text **next door** / **in range of your station** for the station reach; code stem `reach` stays. **trace**: plan steps TRACE / TRACE AND STRIKE and the status TRACED (40 texts): `?` player text **trail** ("the corp follows the trail") for the trace road and the traced site. **support**: role SUPPORT (above). **tap** (dormant tap): DOUBLE TAP card name only, reads fine. All proposed, for the designer.

## C. Raid (PROVISIONAL, not approved by the designer)

| Prototype word | Proposed GDD word | GDD v2 word replaced | Code stem | G / S | Note |
|---|---|---|---|---|---|
| AM / autobattler raid | raid | Infected Tide raid | `raid` | G | GDD 7 "Infected Tide" retired. |
| INCOMING, CREW + SHOP, PLACE, WATCH | the four steps | PLAN / RESPONSE / PLAYOUT | `raid_step` | G | |
| layout / grid | layout | (none) | `raid_layout` | G | Street-shaped; any layout. |
| path / lane | path | spoke | `path` | G | `?` GDD 7 uses "spoke"; prototype lanes number 1-3. |
| slot (defense slot) | slot | asset slot | `slot` | G | Defenses sit on claimed sites. |
| front | front | (Tide "front") | `front` | G | Same word as the Bloom front; Bloom retires with the Tide. |
| core (raid HQ hit points) | HQ integrity | Home Server | `hq_integrity` | G | `?` prototype `core` and `coreMax`; unify with HQ integrity. |
| weapon | weapon | (none) | `weapon` | G | 25 weapons. |
| mod | mod | (none) | `mod` | G | |
| device | device | (none) | `device` | G | 11 devices (BARRICADE ... TAR). |
| emplacement | emplacement | asset / node | `emplacement` | G | `?` v2 "asset" means a defense asset on a node. |
| turret | turret | (none) | `turret` | G | Emplacement kind and segment type: same word. |
| unit letters (B D E F H M R S T W) | corp unit | enemy unit (Tide types) | `unit` | S | `?` Letters are a prototype shorthand; need names for text. Solace skin possible. |
| doctrine (8) | doctrine | (none) | `doctrine` | G/S? | Corp raid behavior; could be Solace-flavored. |
| chain (7) | chain | (none) | `chain` | G | |
| role (10) | role | (none) | `role` | G | Role colors per the readability checklist. |
| rbuild | raid build | (none) | `raid_build` | G | |
| wave (raid wave) | wave | wave | `raid_wave` | G | `?` Also "WAVE" plan step in fights (renamed surge above). |
| aftermath | aftermath | outcome (GDD 7.3) | `aftermath` | G | Facts, no grade. |
| leak / held | leaked / held | BREACHED / holds | `leak` | G | |
| star (raid) | star | (none) | `star` | G | See fight section. |
| merge (raid setup; v46 also on the city map: `lmerge`, "MERGE", buy-and-merge "+MERGE") | **merge** | (none) | `merge` | G | SY6. Checked strings.csv: "merge" appears only for the raid merge itself (ARMORER, PACK RAT, VET HANDS, the TALL build), the same rule. The city merge is the same rule, so the same word. |
| raid route stop (v47 `C.rctx.stops`, "STOP n of m", "HQ STOP", "(FELL)", "carried over") | **stop** | (none) | `stop` | G | SY6b. The page words its banner "STOP n of m: B2 (FELL) > C1 > HQ"; the port keeps "stop" and "fell" (BWords.route_banner). No mainline word clashes ("stop" is not a game term elsewhere in strings.csv). |
| supporter override (v50 `supOverride`; page socket label "replace support" while a defender weapon is held) | **replace support** | (none) | `sup_override` (lever), `dock_disp` (code) | G | SY6d. The port draws the words as a badge on the hovered slot (BWords.replace_support); "support" / "supporter" are the page's and the port's existing words for an operative covering from a neighbor site. |

## D. Naming overlaps to settle before S1

1. CACHE: street node, segment type, emplacement. TURRET / NODE / RELAY / FIREWALL / SPAWNER: segment type, emplacement,
   and old GDD node types (Relay, Firewall Relay). Code stems must carry a prefix (`seg_`, `emp_`, `node_`).
2. WAVE: GDD v2 enemy wave, prototype raid wave, prototype fight plan step (proposed `surge`).
3. "slice": retired wheel word; never reuse for segments.
4. Heat marks vs GDD 7.1 cadence (every 13 Heat): rule change, noted in DECISIONS.
5. `Solace or generic`: wheels (29), plans, doctrines and units have no corp identity. Proposal: generic content now, Solace
   skin through art (corp color + material), corp-specific wheels only if the designer asks.

Rows marked `?`: 23 (plus the doctrine row, G/S?) = 24 unsure rows.

## E. Player-text netrunning words (2026-11-15, delegated by the designer)
Fight screen and string tables only; code stems above are unchanged. Checked against all export names and texts.

| Mechanic | Player text (fight screen) | Was proposed (A-118) | Why |
|---|---|---|---|
| card | **program** (`breach.exe` style chip) | program | no clash |
| hand | **LOADED** (loaded programs) | loaded programs | no clash |
| energy | **RAM** ("needs 4 RAM") | RAM | no clash (RAMPAGE is a card name, reads fine) |
| draw pile | **QUEUE** | STACK | "stack" is the status-stack word in 41 texts |
| discard pile | **SPENT** | SPENT | no clash |
| exhaust pile | **DELETED** | PURGED | PURGE is the Heat 100 raid and a plan step |
| END TURN | **COMMIT** (sub-label "END TURN [SPACE]") | EXECUTE | EXECUTE is a card name |
| undo | **ROLLBACK [Z]** | ROLLBACK | no clash |
| corp plan | **SCHEDULE** (NOW / T+1 / T+2) | SCHEDULE | no clash |
| fight plan parts (v45, SY5; page "opening i/n", "loop", "ENRAGE") | **SCHEDULE: opening 2/3**, **SCHEDULE: loop**, **SCHEDULE: loop, escalation next turn**, **SCHEDULE: escalation** | (page words) | ENRAGE is a wheel status (statuses.json), so the page's enrage part is the screen's existing word ESCALATION; "opening" and "loop" clash with no export name or text. Proposed. |
| pointers | **pointer** (unchanged) | trace heads | TRACED is a status |
| run health | **health** (unchanged, runner name + HP) | NEURAL LINK | NEURAL is a card / implant name |
