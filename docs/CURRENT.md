# What is current

One page that says which version of everything counts today, where it is, and what it replaced.
**Read this before any other document, plate or screen.** When another document disagrees with this page, this page wins and the other one gets fixed.

Last checked: 2027-01-01 with batch 35 (from the designer's words, the browser build J2.13, GitHub, and the log of the art session up to 2026-12-14).

## How it is kept true
1. **The newest word of the designer wins**, whatever file it is in. Then this page, then the browser build (rules only), then the newest approved plate (look only), then everything else.
2. A ruling, a new build or a new plate changes this page **in the same commit** as the work. The old version moves to "Retired".
3. Before using a plate, build or document: find it here. Not listed = ask or check its date, never assume.
4. Every row has a date and a place. "Designer's computer" means it is **not on GitHub**: nobody else can see it.
5. A picture says look OR rules, never both, unless this page says so.

Certainty: **confirmed** = the designer's own words, or read in the build. **log** = found in the art session's log, not seen in the files yet. **open** = not decided yet.

## The game
| Part | Current version | Since | Where | Certainty |
|---|---|---|---|---|
| Rules of the whole game | The RAID and the campaign round it: browser build **J2.13**, "Rebel Cell: joined campaign". Its fight and netrun numbers are NOT taken: there the port's rules decide | 31 Dec | source `tools/proto_web/joined2/` (`claude/recursing-bhabha-971500` at d996593dc; read only); in the game `scripts/core/raid_b/`, equal to the browser after each of 26,246 moves | confirmed; the designer has not yet given a verdict on the raid |
| First corporation | **Solace** (Solace Biosystems). Its HQ is the Genome Core, the double helix | 30 Dec | `storyboards/plates/solace_hq_*.jpg` | confirmed |
| Crew classes | **GUNNER, SAPPER, HACKER, FIXER**. Three given at the start | 29 Dec | `tools/fight_lab/fixtures/crew_facts.json` | confirmed |
| Netrun fight | **Four-wedge**, engine v28: one ring of 12 wedges, 6 ours and 6 theirs at the start (AUTOCLAVE: 4 to 8), four kinds (ATTACK, DEFEND, HEAL, STATUS), three needles, 3 energy, 5 cards, SEND IT | 30 Dec (engine 10 Dec) | `tools/fight_lab/RULES.md`, recorded fights in `tools/fight_lab/fixtures/` | confirmed |
| Raid | **Slow Burn 13**: a column walks real streets in 3 groups, we place roadblocks and spring 5 traps by hand and burn evidence; 5 unit kinds, 6 site kinds | 28 Dec | rules in words: `design/raid_breach/RAID_RULES.md`, in code: `tools/proto_web/joined2/raid_rules.js`; gaps: `handoff/raid_reintegration/ROADMAP.md`; recordings `tools/raid_board_lab/fixtures/` | confirmed |
| Input | **Mouse and keyboard only. No gamepad support**, not later either | 30 Dec | | confirmed |
| Language | **English only.** No translations, no choice of language | 30 Dec | | confirmed |
| Who can be destroyed in a raid | Only by the container, WIPEOUT, BACKFIRE and BUSY HANDS. A truck that rams a wall drives on | 29 Dec | as above | confirmed |
| Campaign | Free city map in 3 tiers, Heat marks at 25 / 50 / 75 / 100, five tier 3 sites that each switch off one boss ability, `/root` wheel of five stickers, corp HQ | 28 Dec | facts in `storyboards/PROGRAM.md` | confirmed |
| Bosses of the HQ | Five, chosen by the number of the campaign: **AUTOCLAVE, THE BLOOM, TRIAGE, INFORMED CONSENT, HELIX**; each has five powers, every tier 3 site we win switches one off for good. The recorded boss fight is AUTOCLAVE (three phases); the city fixture `world_1.json` is a campaign of THE BLOOM | 28 Dec | browser build, `joined.js` / `fw.js`; `tools/fight_lab/fixtures/solace_boss*` | confirmed (read in the build) |

## The look
| Part | Current version | Since | Where | Certainty |
|---|---|---|---|---|
| How we move between modes | **No cuts.** One camera in one real city, from the title to the raid | 30 Dec | `storyboards/PROGRAM.md` (four rulings), `briefs/world.md` | confirmed |
| The one world | `World`: one node, one camera, title to street; every screen moves onto it | 30 Dec | `storyboards/WORLD.md` 5, `scripts/ui/world/` | confirmed |
| Bar for polish | The netrun plates: street, HQ, city night | 30 Dec | `storyboards/plates/street_*`, `solace_hq_*`, `city_night`, `netrun_entry_sheet` | confirmed |
| Fight screen | The spray-painted four-wedge ring | 30 Dec | plates `fight_*.jpg`; built in Godot on `port-campaign-b` (`scenes/fw/fw_fight.tscn`), on GitHub since 30 Dec, being joined | confirmed |
| The one place behind every screen | `World` (`scripts/ui/world/`): the browser's city, one camera from the title to the street. No screen builds a city of its own | 30 Dec | `storyboards/WORLD.md` | in the labs, all of it in one go (`tools/transition_lab/whole_loop.tscn`); in the game the title stands in it, the other screens move over one at a time |
| Their HQ as a building | `GenomeCore`, one double helix for title, city, street and end; five lengths = the boss's five powers | 30 Dec | `scripts/ui/city_view/genome_core.gd` | confirmed |
| Where the fight stands | The ring is the lock on the room's back door: seen from the street, entered by the window, splits open when won | 30 Dec | boards `fight_rest`, `fight_start_won_lost` (branch `claude/helper-fight`) | orchestrator, shown to the designer |
| What a campaign gives | **Raid upgrades**, one of three to take after the first run (that first time only ones a plain sentence can explain; of the stolen goods one is always within reach), for a tier 2 or 3 site and for a very good raid. **Weapons and traits are out** of new campaigns (saves begun earlier keep theirs). Shop, rewards and implants are for the four-wedge deck only (`shop_goods`) | 31 Dec | `scripts/ui/b/raid_gain_sheet.gd`, `docs/storyboards/raid/gains.md` | in the game |
| ROSTER, POSTS | Our people as photos with where they are; every place a ticket: sign, what it does in a raid in a few whole words, who stands there; with nobody there the stub has no colour and the photo is dashed. Who can go nowhere has the one reason on a paper strip at their name, no grey GO at every place. Free rows, grey: the places to take next. Levels to give are counted at the head, the sign on a wheel opens the pick | 1 Jan | `scripts/ui/hq_table/hq_roster_posts.gd`, `hq_post_card.gd` | in the game; new, not yet seen by the designer |
| CREW, HQ, archive panels | **Composition notebook** | 31 Dec | `scripts/ui/panels/panel_roster_page.gd` (CREW: the port's `BRosterBook`, large photos, BENCH / SELL, weapons, talents and traits of each), `panel_archive_page.gd` (HQ: `BDossierScreen`, open at OUR CELL); `storyboards/PORT_PANELS.md`. The raid board and the labs still show our stand-in | in the game |
| LEVEL UP | An open notebook over the page it is asked on: left the three sets, our pen round the chosen one, under them all the words of the talent under the pointer; right the wheel with the set laid in its free places, each new one outlined. CONFIRM right, LATER and DISCARD left at the foot | 1 Jan | `scripts/ui/b/talent_pick_panel.gd` | in the game; new, not yet seen by the designer |
| WAR CHEST | WORKSHOP: every raid upgrade is a patch of cloth with the raid's own sign, a thick stitch for each rank and an empty one of the same shape for those to come, about six words of what it does under it and the whole rule under the mouse, only the newest at full colour; REPAIR and DEFLECT each with a picture of what they change, Heat as strokes on the way to 100 with the next raid's line. ARMORY: a place for every piece one raid may have, what is bought lies in it and is counted (2 OF 2), one press buys or gives back; why something cannot be bought stands once for its sort (TRAPS FULL), its price is grey then | 31 Dec | `scripts/ui/hq_table/hq_chest_workshop.gd`, `upgrade_patch.gd`, `service_card.gd`, `hq_chest_pieces.gd` | in the game; new, not yet seen by the designer |
| ARCHIVE | A class: photo, a RAID print for each trap it brings, a small pale FIGHT print with one strong shape for each kind of deck it may come with. Not met yet: an empty frame, taped in, nobody in it. OUR CELL: the crew as photos with class and level, the places on the BENCH apart; Heat, HQ and credits are not said again, they stand on the tapes | 31 Dec | `scripts/ui/b_hq/b_dossier_screen.gd` | in the game; new, not yet seen by the designer |
| DOCTRINE, open | Free places of the wheel are paper with a dashed pencil line, not black marble (the closed cover keeps the marble there); the hub is paper with DOCTRINE in ink, open and closed: no black disc; those still to be won have their names in grey pen | 31 Dec | `scripts/ui/hq_table/hq_wheel.gd` (`on_paper`) | in the game; new, not yet seen by the designer |
| HQ screen | **A table of notebooks**, opened from the city map: four closed books on old wood, final (31 Dec, user: "table should be wood"; steel and the black boards are gone), with our signs carved in by knife, straight cuts only, and a stroke for each raid held off (`carved`, `carved_shapes`, `tally_*` in `hq_table_look`), `/root`, ROSTER, ARCHIVE, WAR CHEST. The map's MARKET door opens WAR CHEST at its ARMORY. The port's neon HQ and its weapons screen are deleted | 1 Dec, built 31 Dec | `scripts/ui/hq_table/hq_table.gd`, `storyboards/HQ_TABLE.md`, still `storyboards/port_panels/hq_table_still.jpg`; `art-pass` log | confirmed |
| `/root` wheel | DV8: torn paper wedges, spray and stencil on the marbled cover. Newer (designer, 1 Dec, `art-pass` log): `/root` stands in the cover's title box and the hub reads DOCTRINE, on an HQ that is a table of notebooks; still in `storyboards/HQ_TABLE.md` | early Dec | plate `notebook_root_wheel.jpg` | log |
| Talent wheel | NF18 **Look B**, then its spray refined to NF21 C (NF22 kit), one family colour per talent | 10 Dec | plate `notebook_talent_wheel.jpg` (Look B, before the refined spray) | log; empty places in CREW show the next offer in pencil (`TalentPencil`, 31 Dec) |
| Implants | 63 green chip stickers (NF42) | 12 Dec | plate `notebook_implant_stickers.jpg` | log |
| Every sticker, everywhere | Hover: a corner peels. Pick and move: it lifts. Drop: slams down and dissolves into bits. **No acid green or other outline** | 11 Dec | `docs/STANDING_RULES.md` on `art-pass` | log |
| Rarity | Colour of a spray halo behind the sticker, one size: uncommon dark blue, rare ochre, epic maroon, unique ink black. No word tags | 12 Dec | log only | log |
| NULL wedge | Muted grey violet spray, circle and slash (NF23 A) | 10 Dec | plate `fight_null_wedge.jpg` | log |
| Boss panel in a fight | A stolen corporate memo, large; an ability switched off by our sites is a black bar (NF41) | 11 Dec | log only | log |
| Two hands | Ours: spray, stencil, stickers, cream tape, grease pencil. Theirs: clean, printed, cyan lines, documents | 11 Dec | `briefs/fight.md` | confirmed |
| Raid: view | Top-down over the browser's real city, dark while planning; the camera dives only for the first trap of a turn, a named combo, a breaking roadblock, FALSE ALARM the first time in a raid, what decides the raid, the end at the site; never before the player has pressed | 31 Dec | `storyboards/raid/COHESION.md`, `storyboards/raid/PLAYED_BY_HAND.md` | confirmed; never before the press, what decides the raid, and FALSE ALARM: orchestrator |
| Raid: the city's drawing | Real night city with lit windows and neon, gritty; streets in play as cyan blueprint | 30 Dec | `storyboards/LOOK_SHEET.md` | confirmed |
| Raid: enemy symbols | Red, lit, part of the 3D model: TROOPER inverted trapezoid, SCOUT triangle, BIKE sideways 8, TRUCK square, COMMANDER star | 29 Dec | `storyboards/LOOK_SHEET.md` | confirmed |
| Raid: trap hits | No sound | 29 Dec | | confirmed |
| Raid: what a hit leaves | The damage belongs to its material (dent, torn plate with cut cables, foam crown, tight cable) and stands uncovered under the combo's name, which is a printed plate; never a round hole, never dull red on the ground | 1 Jan | `raid_board_torn.gd`, `raid_board_blows.gd`, `scripts/ui/kit/raid_print.gd` | in the game |
| Raid: how it opens and how a round ends | The order is slapped down and stamped, the hand and the crew come with it, their route writes itself, START comes last; 5 s the first time, 3 s later; a click shows all and takes what it is on | 31 Dec | `raid_board_opening.gd`, `raid_board_round.gd`, `raid_shots/clock.tres` | confirmed; hand and crew with the order, and the click: orchestrator |
| Raid: how it ends | At the site's own house, in the street: held, burned, found, HQ holds, HQ falls | 30 Dec | `raid_board_endings.gd`, `raid_board_house.gd` | confirmed |
| Raid: camera after a trap | It stays while the second half of a combo is in reach, both traps in the picture; empty ground, the wheel or another move leaves; after the last event it goes straight to the site | 31 Dec | `raid_board_view.gd`, `raid_shots/hold.tres` | orchestrator |
| Raid: FALSE ORDERS and BLACKOUT | Their loudspeakers say the wrong way; a district's lamps go out house by house, from close before one of them, whose torch then shines in our eyes; on the map block by block, signs with torches, one walks into another | 31 Dec | `raid_board_voice.gd`, `raid_board_dark.gd` | orchestrator, shown to the designer |
| Raid: violet | Only what is ours in FALSE ORDERS: the sign and the arrows it throws on the road. Enemies are red; who walks the wrong way is hollow red. A BLACKOUT without a sign throws no arrows | 31 Dec | `raid_board_props.gd`, `raid_board_glyphs.gd`, `raid_body.gdshader` | orchestrator |
| Title | The city itself, no picture: from there the camera goes down (CONTINUE) or a new campaign begins, without a LOADING page. It is the only menu: three slots with the port's saves, stickers with their plain word in marker, the rest on notebook paper. A new campaign opens SOLACE's file beside its tower: photo, red line, START; a seed only once another campaign is saved | 31 Dec | `b_title_view.gd`, `campaign_file.gd`, `title_city.gd`, `run_bridge.gd`; film lab `tools/transition_lab/b_doors_lab.tscn` | in the game |
| City between runs | One calm height, our ground lit, their towers in beams; the helix counts what is left of the boss from above | 30 Dec | `scripts/ui/city_view/`, `storyboards/transitions/city_built.md` | in the game |
| City: a round of the campaign | Every crew's result is told on the city itself, one after the other, no report page | 30 Dec | `city_round.gd`, `storyboards/transitions/city_campaign.md` | in the game |
| City: the campaign's map | The city between runs IS the map: CONTINUE, a place, a person, JACK IN, home again, quit, all in one camera. Switch `city_view_look.tres`, `on`. NETWORK, the sticker to the old map, is gone (31 Dec): nothing a player needs was left there. Raids of this campaign are played on the raid board, called here (DEFEND) | 30 Dec | `city_campaign.gd`, `city_campaign_map.gd`, `storyboards/transitions/city_campaign.md` | in the game |
| City: ground that is not ours | Not dark: cold teal-white windows, cold side streets, few small signs (`their_life`); all that is warm is ours | 30 Dec | `shaders/city_view/` | orchestrator, from the designer's words |
| Netrun rooms | Real rooms in the houses of the street, their light on the walls and the wet road; a terminal's event stands over the same street with its room live on the CAM | 30 Dec | `scripts/ui/rooms/world_room.gd`, `world_route_view.gd`; `world.on` in `content/config/street_route.tres` | **in the game** (switched on 30 Dec) |
| Netrun: who waits | **One enemy, one picture**: 18 objects by enemy id, the same in the window, in the hall and in the fight; each ordinary one has one moving part, each room a hue of its own; an elite beats in red light and the window says its name | 1 Jan | `scripts/ui/fight_room/room_foe.gd`, `room_story.gd` | in the game |
| Netrun: GRID VIEW | The camera rises from the street to the city view (YOUR RUN, the site, our HQ) and dives back on BACK TO THE STREET, a click or Esc; no page, no cut | 31 Dec | `scripts/ui/world/`, `city_view/` | in the game |
| How a run ends | In the street, up to the city in one flight (D3, D4); the photo comes down on the site (E1, E2) | 31 Dec | `EndWorld`, `city_view` | in the game, won and lost, no cut |
| Raids at their HQ, end of a campaign | Up the helix, one length per power of the boss, **from the foot up: FEED, SHORT, MORE, SHIELD, DEEP**; H1, H3, H6 | 30 Dec | `scripts/ui/hq_edge/`, `scripts/ui/city_view/genome_core.gd`, `scripts/ui/world/` | in the game: H1, the climb, H3, H5, H6 and the way home |
| The end of a campaign: the light, the case file, back to the title (H6, H7) | One camera from where it stands over the whole city; the file comes down; MAIN MENU / NEW CAMPAIGN fly home. The title keeps the light until another campaign is saved. Before it H3 (the boss beaten) or H5 (nobody left) play from the last fight on, or our HQ falls on the raid's board; RESTART CAMPAIGN puts our lights out first (`BCampaignEnd`, `RunBridge.up`) | 31 Dec | `scripts/ui/campaign_end/campaign_end_view.gd`, `scripts/ui/title/title_city.gd` | in the game |
| Words | A site we won is **TAKEN**, a runner lost in a netrun is **DOWN** (designer). A person caught in a raid is CAUGHT, a place we lose is LOST (orchestrator, so that TAKEN is only ever ours) | 30 Dec | | confirmed |
| Pause, HQ, crew | Always within reach, except on the title | 30 Dec | `storyboards/PROGRAM.md` | confirmed |
| PAUSE, HQ and CREW buttons | `WorldPanels`: one row of tabs and one notebook over every place but the title; each place tells it what it is (`WorldPanels.here`). Keys Esc, H, C; the raid's HOLO / CITY switch is V. No screen draws its own | 31 Dec | `scripts/ui/panels/` | in the game: map, street, fight, raid, end |
| What the cell has done | Lime ticket stubs of the places taken, called as on the city, with who took them; one lost again under a black bar (`TakenTicket`); netruns, raids and hacks as pen strokes (`TallyRow`). In ROSTER and PAUSE; those without room are counted ("+3"). `/root` shows the doctrines still to win in pencil | 31 Dec | `scripts/ui/kit/taken_ticket.gd`, `tally_row.gd`, `scripts/ui/hq_table/hq_root_page.gd` |
| The top edge | Heat is filled in by marker on a strip of paper tape, raids are small red stickers on it (`CityHeatLine`: city and end of a run; street, fight and raid show no Heat). PAUSE, HQ and CREW are three small stickers cut to their signs, whole, the key beside; under the pointer a corner peels. The tags at HQ are the same tape (`TornTape`). The old bar no longer stands over the first operative | 31 Dec | `city_view_look.tres`, `panel_look.gd` | built; not yet seen by the designer |
| "Here you may choose" | One sign everywhere, two lime chevrons cut to their own shape, on no disc: `ChoiceMark` | 31 Dec | `scripts/ui/panels/choice_mark.gd` | in the game |
| The whole game in pictures, for blind critics | One command plays the joined game by itself and writes 27 stills at 1920x1080, two contact sheets with numbers only and a list of what they show: `python3 tools/whole_game/whole_game.py --out <dir>` (`--only raid` takes one chapter again) | 31 Dec | `tools/whole_game/` | a tool |
| Who is who: the portraits | One face per person, the notebook's: `PersonFace` picks it from class and name for every place (city photos, end of a run, reports, files, the campaign's end). `test_person_face` keeps it so | 31 Dec | `scripts/ui/kit/person_face.gd` | in the game |
| The first operative | A spread of the notebook: left the three to pick from, each with two prints without words, FIGHT (what their cards do on the wheel) and RAID (what becomes of the corporation's truck); right the shown one large with implant and cards. One word in pen under each print, the one it is met by later (BLAST, FOAM). A press anywhere on somebody shows them; a blue pen ring goes round them, the others wear the choice chevrons, START takes whoever is shown. Only PAUSE has a tab here | 31 Dec | `scripts/ui/b/b_start_pairs.gd`, `scripts/ui/kit/job_print.gd`, `content/config/job_look.tres`, numbers in `b_ops_look.gd` | in the game; new, not yet seen by the designer |
| ROSTER | Everybody with photo, their two jobs as the same prints (FIGHT, RAID; only without traits and weapons, `upgrades_won`), wheel and implants; Said is only what is not normal: another place than HQ, OUT, ON THE BENCH. BENCH and SELL small, only on whoever the pointer was on last. Somebody alone has the page: large prints, what the next level offers; opposite, the latest three places taken and the strokes | 31 Dec | `scripts/ui/b/b_roster_book.gd`, `job_print.gd` | in the game; new, not yet seen by the designer |
| Somebody new after a run | On the list of stolen goods: photo, class, the two prints FIGHT and RAID with their word, "NOBODY OF US DOES THIS" with an arrow to the job the cell lacks, the price in red under TAKE (only with `upgrades_won`) | 31 Dec | `scripts/ui/b/b_netrun_reward_view.gd` (`_jobs_of`) | in the game; new, not yet seen by the designer |
| First night of a campaign | START: the power goes out, our block lights up (US), theirs answers (THEIRS), up to the city; who goes first; then the ways out, START HERE, END THERE | 31 Dec | `scripts/ui/city_view/first_night.gd`, lab `tools/transition_lab/b_first_lab.tscn`, board A3 | in the joined game; words not yet confirmed by the designer |
| The guided first fight | Begins with the health of every other fight (15). In the first house of the first street, before the run's own rooms: in by the window, the ring on the door, out into the same street. NEXT on the note, OURS / THEIRS once, a drawn mouse says that the right button explains a card, wedges where a card changes nothing are dark | 31 Dec | `RunOnStreet.DOOR`, `scripts/ui/b/b_stage.gd` | in the joined game; not yet shown to the designer |
| Practice | A line in MORE on the title: one flight home into our own room, the guided fight at the ring on our wall, and back; nothing is saved | 31 Dec | `scripts/ui/b/b_practice_page.gd`, board A6 | in the joined game; not yet shown to the designer |
| CONTINUE and coming back | The camera goes straight to the street, or through the window into the very room and fight that was left | 30 Dec | `scripts/ui/netrun_scene.gd` | in the game |
| Raid: in the campaign | The new raid is what Heat brings: DEFEND in the city, the camera goes down to the board, back up with the result. One raid is one input of the campaign (`raid_b:` and its moves), a save replays it | 31 Dec | `scripts/ui/b/`, `scripts/core/raid_b/`, `test_raid_from_city.gd` | in the game; our HQ falling in one leads to the end of the campaign |
| Raid: the hand | Traps, roadblocks and posts are placed by hand on the map; the thing lifts, slams down and stays | 30 Dec | `raid_board_placing.gd`, `raid_board_posting.gd` | in the labs |
| Raid: named combos | All twelve have a scene of their own: FLASHOVER, STAMPEDE, BOOMERANG, BLIND PANIC, MUTINY, WIPEOUT, CRUSH, BUSY HANDS, BACKFIRE, SPILL, ROADBLOCK FOR GOOD, MARKET DAY. All others stay silent by the rules | 31 Dec | `raid_board_hold.gd` and the parts beside it | in the labs; approved, but FLASHOVER (7.5, 7.5, 7 of 10) gets a last round: one new fire for the whole raid; then the foam (five of five critics: looks like boulders). BACKFIRE, BUSY HANDS, STAMPEDE, BLIND PANIC mended after two blind critics |
| Our HQ falls | The camera goes to our own house; the quarter steps back, their machines come and stand round it; its floors go out one by one, our sign last; up over the dark city, their file comes down | 31 Dec | `BCampaignEnd` with `CityRound.rise_from_hq` (`HqLost`), then `BEndPage` | in the game |
| Pause menu's look | A page of the notebook, the same book as CREW and HQ; OPTIONS and CODEX are spreads of it, questions a taped note. No blue box | 31 Dec | `PauseMenu`, `content/config/pause_look.tres` | confirmed by the designer, 31 Dec; built |
| City of a campaign | **One fixed city for every campaign**, the drawn one (the browser's seed 1); what differs is who sits where. Solace's HQ stands where its tower is drawn | 31 Dec | orchestrator | the raid's rules follow it |

## Where the code is
| Branch | What | State |
|---|---|---|
| `main` | The Godot game before the browser rules | 26 Oct. **Old rules** |
| `claude/great-hopper-hlkzqz` | This work: raid look, transitions, storyboards | current, PR #1 |
| `claude/helper-*` | Parts of this work, joined one by one | current |
| `port-campaign-b` | Godot with the four-wedge fight, notebook panels, campaign rules | **on GitHub since 30 Dec** (f5b1b990b, nothing half done); takes the old game out and brings its own (`scenes/b/b_game.tscn`); being joined, led by `claude/helper-fight` |
| `port-b/s8f` | Player text, the street staged as one run | on GitHub (b25b7027b); already inside `port-campaign-b` |
| `art-pass` | Art session: art kit, plates, briefs, standing rules, mailbox | on GitHub in full (6f2961bc, 31 Dec); 5.6 GB: **never fetch it whole**, take single files. Fight plates and kits: `docs/handoff/art_fw1/port/refs/` (`wheel/`, `fight_header/`, `fight_ui/`, `boss_doc/`, `sticker_fx/`, `rarity_halo/`, `perks/`, `fight_guide/`, `bench_assist/`). `docs/APPROVED_PLATES.md` has rows still TO CONFIRM |
| `vertical-slice-wip` | Session tools, onboarding, a review of 2 Nov; no game rules | on GitHub (cf3837f6), not joined |
| `art/fw1`, `art/wv1` | Named in the log | not in the clone we asked (31 Dec) |
| `claude/recursing-bhabha-971500` | The browser build: raid rules (Slow Burn 13 as changed by J2.12), joined campaign | on GitHub since 30 Dec (ed8da4f0); the designer has not judged version 13 or the joined campaign yet |

## Retired: do not use as a guide
| Retired | Replaced by | Still shown in |
|---|---|---|
| Raid look "BREACH" (isometric blueprint grid, `docs/concepts/raid_breach_r9/BPC_50_*` on `art-pass`, approved 12 Dec) | The top-down raid board of this branch: "Your new raid view is newer and approved" (designer, 30 Dec) | `docs/APPROVED_PLATES.md` on `art-pass` |
| Two wheels, 30 ticks, enemy wheel and pointer | Four-wedge fight | `CLAUDE.md`, `GDD.md`, `MILESTONES.md`, `TECH_SPEC.md`, `STYLE_GUIDE.md`, `ART_BIBLE.md`, the game on `main` |
| "Deface v3", the 12-wedge takeover plates (15 Nov) | plates `fight_*.jpg` | the art session's log |
| The browser's fight picture as a look | It shows **rules only** | `plates/browser_*.jpg` |
| Classes BREAKER, GHOST, RIGGER, OVERCLOCKER, PHANTOM, WRECKER, BOTNET, HIVEMIND | GUNNER, SAPPER, HACKER, FIXER | `content/classes/`, GDD, milestones |
| The auto-battle raid (GDD 7), the Infected Tide of Solace, raid mocks A to N | Slow Burn 13 | `scripts/core/raid_*`, `scripts/*/solace_tide_*`; taken out only when the new raid is joined |
| "Rebel Cell Campaign", "Campaign B" (10 Dec) as rules | Joined campaign J2.12 | artifacts |
| RAID_R9 (a): every building as blueprint lines (12 Dec) | The real night city, only streets as blueprint | `plates/raid_r9a_2026-12-12.jpg`, the art session's log |
| Weapon and device stickers (NF34 to NF38) | Nothing | the art session's log |
| Dark panels for CREW and HQ (30 Dec, our own first version) | Composition notebook | `claude/helper-panels` |
| JACKED OUT, FLATLINED, SEIZED | TAKEN, DOWN | GDD, style guide |
| Black, fog, wipes or doors that hide a load | One camera, no cut | boards of A1 to H7 drawn before the evening of 30 Dec |
| Gamepad: focus by D-pad, pad glyphs and prompts, `test_pad_reachability` | Mouse and keyboard | GDD's first lines, options page (Controls), `scripts/ui/kit/pad_glyph.gd`, `ui_focus.gd` |
| Translation: `# TR` marks, `tr()` round new words, export to `strings.csv`, the Language tab | Plain English words in the code and content | `CLAUDE.md` briefs, options page, `tools/export_text.gd`, `scripts/ui/kit/text_db.gd` |
| Acid outline on a picked sticker; rarity rims, stripes and corner words | Sticker behaviour and halo above | the log |
| Stickers for enemies, round TROOPER symbol, 0s and 1s for a site that ends | See "Raid" above | early raid boards |

## Documents: how far each can be trusted
| Document | Trust |
|---|---|
| `GDD.md` | **Rules of fight, classes, raid and campaign are out of date.** Pillars and tone still hold |
| `MILESTONES.md` | History up to M14. Not the plan of today: that is `storyboards/PROGRAM.md` |
| `TECH_SPEC.md` | Principles hold (deterministic core, RNG, saves). Descriptions of fight and raid do not |
| `STYLE_GUIDE.md`, `ART_BIBLE.md` | Medium, colour meaning and tone hold. Screens and wheels are of October; newer rules are on the designer's `art-pass` |
| `DECISIONS.md` | A log: read the newest entry on a subject. The designer's own copy is newer from November on |
| `GAP_ANALYSIS.md`, `ART_REINTEGRATION_*`, `handoff/*` except `raid_reintegration/` | History |
| `storyboards/*` | Current. In a conflict the last sections of `PROGRAM.md` win |

## Settled by the designer, 30 December
1. **The raid's city:** "Your new raid view is newer and approved." The real night city stays; RAID_R9 (a) of 12 December is retired.
2. **The pause menu:** "keep pause as is" was only to save work. A notebook page after all (confirmed by the designer, 31 Dec: "ok to start it now").
3. **Weapon and device stickers** (NF34 to NF38): "Ditch the weapon stickers."
4. **Who decides what:** "Only the netrun related areas, UI panels, etc should be approved elsewhere. You have authority otherwise." So the look of the netrun and of the panels comes from the art session's approved work and is not redesigned here; the raid, the city, the transitions and everything else are decided by the orchestrator of this branch.
5. **Input and language:** "no gamepad support and no other language but english support". New work adds neither. What the game has of both is taken out in one go once the designer's branches are joined (list below), so that it does not collide with them.

Nothing is open now.

## Before a release
- A computer without Vulkan falls back to OpenGL. The new city (title, city view, streets, rooms, Core, raid) is drawn there nearly as with Vulkan (`GlLight`; a little less bloom), and the title says so in one line. The old city has no ink lines there. Seen on a software driver only, never on a real card.
- Memory of the graphics card, measured on a software driver with Vulkan, so a guide: World about 420 MB at 1080p and 1.1 GB at 4K, raid about 390 MB and 1.1 GB. **Speed is unknown until it is measured on a real card** (`tools/transition_lab/world_lab.tscn -- --measure`).
- Frame cost on a real graphics card, measured 31 Dec with batch 29 (`tools/card_minute.py`): city, street and fight over 400 pictures a second, the raid 61 (our own code on the processor, not the card). One picture of 5 s in the city and two jerks a second in the street: being looked for.
- The whole test suite once on this branch before anything goes to `main`.
- `test_city_pg2` compares with digests pinned on Windows and is red on Linux, in `port-campaign-b` alone too. The pinned values stay (orchestrator, 31 December). `test_playtest_tools` needs a Windows library.

## When the designer's branches arrive
- [ ] Look at size first; read single files, do not fetch `art-pass` whole (over 2.7 GB).
- [ ] Compare each "log" row with the files; make it confirmed, or correct it.
- [ ] Take over from `art-pass`: `STANDING_RULES.md`, `APPROVED_PLATES.md`, the newer `DECISIONS.md`.
- [ ] Set "Where the code is" to what is really on GitHub.
- [ ] Rewrite the GDD's fight, classes, raid and campaign from the browser build's rules.
- [ ] `CLAUDE.md`: the first lines (30-tick wheels, current milestone) and this page first under "Read before working".
- [ ] Mark `MILESTONES.md`, `GAP_ANALYSIS.md` and the old handoffs as history, at their top.
- [ ] Every session, helper and art session starts from this page and changes it with its work.
- [x] Take out gamepad and translation (31 Dec, `tools/cleanup/`; that folder goes once every open branch has run it): the options page's Language tab and pad glyphs, pad prompts and pad input in the scenes, `pad_glyph.gd`, the export tool, and their tests. Keyboard focus and keyboard prompts stay.
