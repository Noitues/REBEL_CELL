# Raid direction mocks (designer 2026-12-12: "A, B but more turns")

Tiny click mocks to judge FEEL in about 5 minutes each: one raid, a fixed crew, no campaign, rough balance (winnable
with thought, losable without). Plain JS, one folder each under `tools/proto_web/`, deterministic, no people in art
(units are markers), US English. The point is readability: the player must always see why damage did or did not
happen. Shared vocabulary: the four types ATTACK / DEFEND / HEAL / STATUS and the counter cycle DEFEND > ATTACK >
HEAL > STATUS > DEFEND (x2 / x0.5), shown with icons. Fixed crew: GUNNER (ATTACK), SAPPER (DEFEND), FIXER (HEAL),
HACKER (STATUS), each with a short readable kit.

## Mock A: road lineups (`tools/proto_web/raid_mock_lineups/`)
- The site sits where 3 approach roads meet (simple top-down sketch on a dark block background). Each wave, the corp
  sends a column down each road, shown as a row of unit cards (type icon, HP, damage) in marching order.
- **Plan**: assign your 4 operatives to roads and set their order (front to back) by clicking or dragging cards. A road
  may get zero, one or several operatives. Each operative card shows HP, damage, type, and its one ability.
- **Watch**: each road resolves as a Guildrun-style lineup fight, step by step: the front unit of each side trades
  hits (big floating numbers, counter multiplier shown as "x2" / "x0.5"); when a front unit falls the next steps up;
  a few abilities hit the back or buff the line (e.g. HACKER marks the enemy front, GUNNER deals +2 to marked units:
  a visible same-road synergy). Play / step / skip.
- **Result**: a road is held if your line survives; each corp unit left at the end of a lost road pulls intel (HQ -1;
  5 pulls = site falls). Operatives knocked out on a road rest for the next wave.
- 3 waves with different road mixes; re-assign between waves. A one-line log per hit; a recap per road.

## Mock B: Into the Breach-lite (`tools/proto_web/raid_mock_tactics/`)
- A small board: the site block and the streets around it, about 10x10 cells, 2-3 intel spots on the block edge.
- **Turns**: 8 turns per raid (designer: more turns). Each turn: (1) corp units show their intent (move arrow and
  attack target, drawn on the board), (2) you act with each operative once (move up to 2 cells, then one action), (3)
  the corp executes its shown intents in a fixed order, (4) new units arrive at shown entries (telegraphed a turn
  ahead).
- **Actions** = the four types, one per operative (plus a weaker basic shot for all):
  GUNNER ATTACK (3 damage in a straight line up to 3 cells), SAPPER DEFEND (drop a barricade on an empty cell: blocks
  moves and absorbs one hit), HACKER STATUS (push a unit 1 cell or stun it so it skips its intent), FIXER HEAL
  (repair a barricade or an operative, or cleanse a stun).
- Pushing a unit into a barricade, another unit or a wall deals 1 damage (classic environment play); a stunned unit's
  intent is crossed out.
- A corp unit ending its move on an intel spot pulls intel (HQ -1, 5 pulls = site falls). Survive 8 turns to hold.
- Show every intent and every hit with a number; undo of your own moves within a turn.

## Mock C: Floor Plan (`tools/proto_web/raid_mock_floorplan/`) (Backpack Battles)
- The site building's floor plan as a grid (an L-shaped 6x5 grid with 3 breach doors on its edge). Pieces: 4 shaped
  operatives (GUNNER 1x2, SAPPER 2x2, FIXER L, HACKER 1x1) and 3 gear pieces (turret 1x1, barricade 1x2, jammer 1x1).
  Drag to place and rotate (R key or a button). Star slots on edges: a touching neighbor gets the buff (drawn).
- Fight (watch): the corp queues at each door as cards; every piece acts on its own cooldown bar (bars fill on
  screen); the front corp card at a door attacks the piece nearest that door; ranged pieces hit the nearest door's
  front card. Counter cycle applies. A corp card that reaches the core room pulls intel. 3 waves, rearrange between.

## Mock D: Street Hold (`tools/proto_web/raid_mock_streethold/`) (Bad North)
- The site block and its streets, top-down, split into about 8 street segments. Vans land at telegraphed street ends
  one beat ahead (icon shows the squad type). 4 squads (one per operative). Click a squad, click a segment: it walks
  there. Squads in a segment fight automatically; a corp squad that reaches the site pulls intel.
- Pacing: "command beats": the game runs a few seconds then pauses at each beat and each van landing for orders.
  Strict counters with big effects. 1 raid of about 6 van landings.

## Mock E: Building Under Siege (`tools/proto_web/raid_mock_siege/`) (FTL)
- A side cross-section: 6 rooms (roof, upper floor, server core, lobby, garage, power room) with doors between them
  and 3 breach points outside (lobby door, garage, roof). Systems: turret (ATTACK, lobby), door locks (DEFEND, every
  door), med bay (HEAL, upper floor), jammer (STATUS, roof). 6 power bars to share; each system shows its bars.
- Crew: drag operatives into rooms to man systems (GUNNER boosts turret, SAPPER repairs doors, FIXER the med bay,
  HACKER the jammer); they fight corp units in their room.
- Watch per wave: corp breaches doors, moves room to room toward the server core; every room shows door HP, units
  inside, system power. Between waves: repair and re-power. 3 waves.

## Mock F: Gauntlet (`tools/proto_web/raid_mock_gauntlet/`) (Loop Hero)
- A fixed marked route of about 24 street tiles from the corp edge to the site, slots beside it. A hand of tiles per
  wave (draw 4, play 3): ambush (ATTACK), barricade (DEFEND, on the path: units stop and break it), safehouse (HEAL,
  repairs touching tiles), jammer field (STATUS: slow / stun). Adjacency combos merge and show (crossfire, kill box,
  blackout). One risk / reward tile (intel cache: +credits, +1 corp squad). 4 operatives station on tiles to empower
  them. Watch: units walk tile by tile, every tile shows its numbers. 3 waves.

## Mock G: Street Network (`tools/proto_web/raid_mock_network/`) (Dorfromantik)
- A 9x9 district of street tiles around the site, corp entries on one edge. Each wave draw 3, place 2 (or replace):
  straight, corner, T, plaza (slow), alley (small units only), dead end (blocks big units), overpass (crossing). The
  corp path is always the shortest legal route, drawn live; a placement that leaves no path is refused. 4 operatives
  on rooftops beside the network hit units within 1 tile. Watch: units walk the path, operatives fire with numbers.
  3 waves; the network carries over between waves (and would between raids).

## Mock H: Street Gauntlet v2 (`tools/proto_web/raid_mock_streetgauntlet/`) (Loop Hero + Dorfromantik, theme fix)
- Rules: IDEAS_OTHER_GAMES.md "Street Gauntlet v2". A fixed district street network around the site (roads, 2-3
  alleys with locked gates, one parking-garage cut-through, locked), corp entries on one edge. The corp path is its
  nav's shortest route given what it believes, drawn live.
- Each wave draw 4 ops cards, play 3: Spoof (nav treats a segment as closed; corp STATUS scouts ignore it; expires
  after the raid), Block (barricade / burning car: physical, units break it), Slow (traffic lights), Open (unlock a
  gate or the garage), Occupy (put a position in a building beside the route: sniper roof ATTACK, rigged storefront
  ATTACK burst, safe apartment HEAL, antenna jammer STATUS). Adjacent positions coordinate (crossfire, kill box,
  blackout). 4 operatives man positions to empower them.
- Watch: units walk the drawn route; positions fire with numbers on themselves; a unit reaching the site pulls
  intel. 3 waves; blocks and positions persist, spoofs are shown as expiring.

## Mock I: Scrub (`tools/proto_web/raid_mock_scrub/`) (mazing tower defense, designer 2026-12-13, sheet 13)
The site always falls. You stall the corp long enough to scrub the evidence that traces back to the cell.
- **Board (F scale):** a 4x4-block district, i.e. a 5x5 grid of intersections joined by street segments (about 40),
  corp entries on one edge, our site on the far edge. Streets never change; you change what is on them.
- **Corp path:** each unit walks its nav's shortest route given what it believes, drawn live per unit (color by unit
  type). A placement that leaves a unit no route at all is refused (red X, as in mock G).
- **Scrub (scoring, sheet 13 Q1 A):** evidence 10 at start; one evidence is scrubbed every N ticks while the corp
  walks. When the FIRST corp unit reaches the site the raid ends and every unscrubbed evidence comes off integrity.
  Shown as a big bar with a "corp ETA" marker so the player always sees the margin. Tune N so that a perfect plan
  still loses at least 1 evidence (top play must be tense), random plans lose most of it.
- **No kills (Q3 B):** our operatives never shoot units dead. Only rare tools take a unit out: CAR BOMB (one-use card,
  removes the unit on its segment, loud). Everything else stalls.
- **Ops cards, draw 4 play 3 at each pause:** SPOOF (false intel: nav treats a segment as closed; SCOUT units ignore
  it; quiet), BLOCK (roadblock / burning car: physical, units stop and break it in K ticks; loud), SLOW (traffic
  lights: segment takes double time; quiet), CAR BOMB (rare, see above). Undo before Run.
- **Operatives (4, on block rooftops, affect the 4 segments around their block):** GUNNER suppressing fire (units
  there move at half speed; loud, never kills), SAPPER (blocks there take +50% to break), HACKER (spoofs there fool
  scouts too), FIXER (rebuilds one broken block there once).
- **Corp units:** PATROL (plain), SCOUT (sees through spoofs), BREACHER (breaks blocks 3x faster). Three squads
  arrive staggered; the raid pauses when each squad appears so you can draw and play.
- **Noise meter (Q4 A):** loud tools (block, car bomb, gunner fire) add noise; at each threshold the corp sends an
  extra fast unit. Quiet tools add none. Loud vs quiet is the trade-off.
- **Wipe button (Q5 A):** press any time: a cascade wipe runs for W ticks, then all remaining evidence is gone and
  the raid ends with no integrity loss, but the site's stash (credits shown on the site) is burned. If the corp
  arrives before the wipe completes, it fails and the normal loss applies. Without a wipe, once evidence is fully
  scrubbed, the scrub moves on to extracting the stash (bonus credits).
- **Later, not in this mock (Q6 A):** spoofed IFF (corp turrets hit their own) and overclock cards.
- Bots for balance: random / greedy / smart; `bal.js` prints evidence lost per bot. Targets: random loses 6+,
  smart loses 1-3, best found loses at least 1. Readability: every stall shows its ticks on the segment.
- **Round 2 fixes (my browser pass of 7026e3c7b):**
  1. Mazing does not bite: the open 5x5 grid has many equal shortest routes, so one spoof changes nothing (ETA t16 ->
     t16) and 3 cards per pause cannot wall anything. Make the district irregular like a real one (some blocks merged
     into big lots, a few dead ends, 2-3 alleys, one river or rail line with 2 crossings) so most single cards move
     some unit's ETA, and raise placements: hand 6, play 4 at each pause. Show the ETA change on hover before placing.
  2. Wipe dominates (smart wipes in 19 of 24 deals, and WIPE_COST mixes stash into evidence). New wipe: from the press,
     the scrub runs 3x faster and the stash is burned (no extraction bonus). Score = evidence at first arrival only;
     stash credits are a separate number. Retune so best still loses at least 1 and wiping is a real choice (some
     deals better without it).
  3. A spoofed / blocked / slowed segment must read at a glance (icon + tint on the segment, not just the log).
- **As built (cced1e6d0 + my click fix):** irregular district (river with 2 bridges, merged lots, dead ends, 2
  alleys); hand 6 play 4; 55% of single placements move some unit's ETA; hover previews the exact ETA change.
  Wipe = 3x scrub from the press, stash burned, no early end. Added lever LOSS_FLOOR 1: the corp arriving always
  costs at least 1 evidence (otherwise an early wipe is a free perfect score). SCRUB_N 10. bal.js: random 7.3, greedy
  3.8, smart 2.1 (wipes 58%), best 1.8 (wipes 50%). Click fix: hovering a street redrew the board between mouse down
  and up, so clicks were lost; board handlers now fire on mouse down and the hover redraw waits 120 ms.

## Mock J: Program Table (`tools/proto_web/raid_mock_program/`) (designer idea 1, sheet 14, 2026-12-13)
Goal as mock I, changed per the designer: the scrub wipes one evidence every N ticks automatically, no wipe button, no
loss floor; when the first corp unit reaches the site, the unscrubbed evidence comes off integrity. No street cards
(sheet 14 Q5 B): operatives are the whole toolkit. Reuse mock I's district, routes, unit types and noise meter.
- **Table:** one row per operative (GUNNER, SAPPER, HACKER, FIXER), columns IF / THEN / ELSE, plus a second IF / THEN
  line checked first. Cells hold icon chips with a short word, never sentences. Each operative has its own chip set
  (its design). Free reprogramming at every pause (3 pauses, one per squad); operatives stand on rooftops and act on
  the 4 streets around their block.
- **Conditions (examples):** a SCOUT / BREACHER / PATROL on my streets; 2+ units on my streets; a block broken on my
  streets; noise high; an ally acted on my streets this tick (the synergy hook); corp ETA under 10.
- **Actions, never kills:** GUNNER suppress (half speed, loud) / pin (stop 2 ticks, louder); SAPPER drop a roadblock
  (charges) / reinforce; HACKER spoof a street (nav closes it, scouts ignore) / jam a unit (stops, quiet) / patch a
  hacked cell; FIXER rebuild a broken block / cool noise / patch.
- **Synergy:** ally-triggered conditions chain operatives (HACKER jams, so GUNNER pins the jammed unit), and named
  combos show when two actions hit one unit (pinned + spoofed = it reroutes the long way).
- **Corp counter-hacks (the cyberspace raid):** at each pause the corp decker telegraphs its hacks for the next run
  (random, then known): FREEZE a cell (cannot be edited this pause), SWAP a cell's action for a bad one, INVERT a
  condition. HACKER and FIXER patches can undo them at a cost.
- **Readability (fixes "I don't know what each operative is doing"):** during playback the cell that fired lights
  up, and the effect shows on the street with its ticks; the log names the row and cell.
- Builds (to show, not to build): more chips unlocked per operative, stronger chip ranks.
- Bots: random / greedy / smart programs; targets: random loses 6+, smart 1-3, a good program can reach 0.

## Mock K: Operative Wheels (`tools/proto_web/raid_mock_wheels/`) (designer idea 2, sheet 15 "A", 2026-12-13)
Goal and district as mock J (auto scrub over the ticks, no wipe, no floor, no street cards, never kills).
- **The deck is the wheel:** each operative's raid wheel is its netrun deck, one wedge per card, drawn as a pie with
  card names. The family sets the effect; the class sets the wedge type and color (GUNNER ATTACK, SAPPER DEFEND,
  HACKER STATUS, FIXER HEAL); rarity sets strength (common 1, uncommon 2, rare 3). Use the real family names from
  `tools/proto_web/export_fourwedge/data/families.json` (three per class). Starter decks of 6 cards each.
- **Raid effects per family (stalls only):** GUNNER: FOLLOW-UP pin a unit, then the next one too; HOT suppress that
  grows each tick on the same street; AIM suppress the chosen unit type within 2 streets. SAPPER: VIRUS slow that
  spreads to the units behind; DELAY a trap roadblock that drops when a unit arrives; BLAST rubble closes 2 adjacent
  streets for a while (loud). HACKER: MARK all allies' effects on the marked unit doubled; JAM stop a unit N ticks;
  HAYWIRE units on my streets turn on each other (the rare version can take a unit out: friendly fire). FIXER: REFLECT
  roadblocks repair as they are hit; DRAIN cool noise per tick of stall dealt; REWIRE respin one ally's wheel.
- **Each pause (3, one per squad):** all four wheels spin and land (seeded, shown before you act: random, then known);
  then move operatives between rooftops (each acts on the 4 streets around its block) and Run.
- **Synergy:** operatives covering the same street combine their landed wedges into named combos shown on the street
  (MARK + anything doubled, JAM + FOLLOW-UP chain pin, VIRUS + HOT, DELAY + BLAST, ...).
- **Deckbuilding layer (to show it):** after the raid, a draft: take 1 of 3 cards into an operative's deck or remove
  one card, then "Raid again" on the same seed to feel the changed wheel. Thinning makes good wedges land more often.
- Readability: the landed wedge's effect named on the operative and on its streets with its ticks; the log names the
  card. Bots random / greedy / smart; targets: random loses 6+, smart 1-3, best reaches 0 in some deals.

### Mock K round 2 (designer 2026-12-13: "better track"; "reliance on things you removed. There is no roadblock or
barricade to enhance. Dont understand what on my street means, the synergies between operatives is low"; "less
information... we dont see what happens with placements in relation to evidence saved"; "add the corp hacks on our
wheels to do a variety of effects")
1. **Effects stand on their own.** SAPPER is the barricade maker: every SAPPER wedge raises a barricade on the busiest
   street of its zone, and its family adds the twist (VIRUS: units that break it leave slowed; DELAY: the nav cannot
   see it; BLAST: two adjacent streets, loud). Every other effect acts on units, on SAPPER barricades or on allies.
   No effect may depend on a tool that no longer exists.
2. **Zones you can see.** An operative's zone = the 4 streets around its rooftop, drawn in its color whenever it is
   placed; hovering an empty rooftop outlines the zone it would get (no numbers). Text says "zone", never "my
   streets".
3. **Synergy you can see and plan.** One combo per class pair (6), firing on a street in both zones when both act
   there: GUNNER+SAPPER KILL BOX (units held at a barricade take double suppression), GUNNER+HACKER CHAIN PIN (a
   jammed unit gets pinned on release), SAPPER+HACKER GHOST WALL (a spoofed barricade: the nav walks into it),
   SAPPER+FIXER REGROW (the barricade rebuilds once), GUNNER+FIXER SILENCER (gunfire adds no noise), HACKER+FIXER
   FIREWALL (corp hacks on either wheel are blocked). A legend lists the 6; overlapping zones show a combo badge
   while planning (which combo, no numbers); the street flashes the combo name when it fires.
4. **Less information.** Remove the corp ETA marker, the evidence-lost projection and every placement preview.
   Routes show the corp's plan as of the pause start and do not redraw live while you place. After each run, a
   recap per operative (ticks stalled, combos fired): information after, not before. The scrub bar shows progress
   only.
5. **Corp hacks on our wheels** (telegraphed one pause ahead, 1 at pause 1 rising to 3): CORRUPT (one wedge becomes
   GLITCH, a dead wedge, for this raid), INJECT (adds a GLITCH wedge to a wheel), FORCE (the wheel lands on its
   weakest wedge), LOCK (that operative cannot move this pause), SCRAMBLE (that wheel respins when you press Run, so
   you place blind), FREEZE (the wheel does not spin: it keeps last pause's wedge). FIREWALL blocks them; each hack
   shows as an icon on the wheel.
6. Retune to the same targets; check.js covers each hack, each combo, zone drawing, and that no evidence or ETA
   number is shown during planning.

### Mock K round 3 (designer 2026-12-13, after round 2 lands)
1. **Respin token:** one per operative per raid; spend it at a pause to respin that wheel (not allowed on a LOCKed
   or FROZEN wheel; it does respin a FORCEd or CORRUPTed result).
2. **Corp units by type (the counter cycle DEFEND > ATTACK > HEAL > STATUS > DEFEND):** each corp unit carries a type
   icon; a wedge of the type that beats it works double on it, a wedge of the type it beats works half. E.g. an
   armored DEFEND unit shrugs off GUNNER (ATTACK) suppression and falls to HACKER (STATUS) jams. Shown on the unit
   and in the recap.
3. **Corp briefing:** before the raid, a card lists which unit types are coming per squad (not routes). In the real
   game it is known during the netrun that precedes the raid, so the player drafts for it; the mock shows it on the
   draft screen too.

### Mock K round 4: scale variants (designer 2026-12-13: "I dont understand noise and its function"; "Overall does
feel light, and maybe the size/scale needs to be more. Can you self-iterate a few subdesigns for larger area,
different number of simultaneous raid paths, etc")
- **Noise is cut** (my default; it was the only system the designer could not read). Loud / quiet labels go too.
- **A variant picker** on the page (and a `--variant` flag in bal.js), all on the same rules:
  - V1 Base: today's 4x4-block district, 3 entries, 3 pauses, 4 operatives.
  - V2 Big district: 6x6 blocks with a river and 2 bridges, 4 entries, 4 pauses, 6 operatives (the full crew: two
    more classes' worth, e.g. a second GUNNER and SAPPER with their own decks).
  - V3 Two fronts: two corp entry sides at once (north and east), squads arrive on both together, 6 operatives.
  - V4 Two caches: the evidence is split between the site and a safehouse on another corner, each with its own scrub;
    the corp splits its squads between them; first arrival at a cache loses that cache's remaining evidence.
  - V5 Long raid: V2's map with 6 pauses and more, smaller squads (a steady stream rather than three waves).
- **Self-iterate:** for each variant, tune its levers with the bots, then report per variant: random / greedy /
  smart / best evidence lost, the smart-minus-random gap (decision depth), distinct winning layouts found (how many
  good answers), combos fired per raid, extra loss per corp hack, briefing gain. Each variant should reach: random 6+,
  smart 1-3, best 0 in some deals, and a smart-minus-random gap at least as wide as V1's.

## Mock M: Concentric Wheels (`tools/proto_web/raid_mock_rings/`) (designer concept, sheets 16 + 17 all defaults, 2026-12-13)
Start from `raid_mock_wheels` variant V2 (big district, 4 entries, typed corp units with the counter cycle, the
briefing, auto scrub, no noise, no planning previews, mousedown handlers, hover that never rebuilds the SVG, zone bands).
- **The wheel:** a corp core wheel in the center and four rings around it, one per active operative (crew of 4),
  each ring = that operative's deck laid on 12 slots in deck order, repeating (a 6-card deck fills each card twice:
  thin decks repeat their best cards). Real family names from `export_fourwedge/data/families.json`; rarity = strength.
- **Rings sit on installation types:** each ring currently covers one of ATTACK / DEFEND / STATUS / HEAL (class no
  longer fixes the type). Drawn as labeled rings around the core; a fixed needle line reads one wedge per ring + the core.
- **Each pause (4 pauses):** the rings spin at different speeds and swap which type they sit on (seeded, then shown:
  random, then known). Then NUDGES: 2 per pause, +1 for each AIM-family wedge on the needle line; a nudge turns ALL
  rings one slot together (either way), so you choose which radial line to read. The needle readout shows big: the
  four type effects and the corp gain.
- **What a card does (Q1 A):** its family's single raid effect (reuse mock K's 12 family effects; SAPPER families still
  raise barricades), carried by every installation of the type its ring sits on. Rarity sets strength; the counter
  cycle vs the unit's type gives x2 / x0.5.
- **Corp core ring:** 12 wedges of corp gains for the round the needle reads: REINFORCE (an extra unit), ARMOR (next
  squad takes half), HACK (one installation type is offline this round), RUSH (faster this round), SIGHT (sees
  through hidden barricades and spoofs), and a few quiet wedges. Choosing a line = our four effects vs this gain.
- **Installations, no operative placement:** before pause 1, place N installations (N = sum of operative levels,
  levels start at 2 each, so 8) on rooftops; each acts on the 4 streets around it (its zone band) with its type's
  effect. One type change per pause (convert one installation).
- **Three ways to win (sheet 16 Q2 A):** HOLD (the scrub finishes before the first arrival; zero loss), ROUT (a corp
  will meter drops with every tick of stall dealt; at 0 the squads pull back), BURN THE UPLINK (a corp command van
  parks on the map; installations whose zone touches it hit it each tick, HACKER families x2; destroyed = raid
  called off). Otherwise the first arrival loses the unscrubbed evidence. Show all three meters.
- **Combos:** mock K's six pair combos, firing where two installations of different types share a street and the
  families they carry form that class pair.
- **Draft after the raid** (keep from K): take 1 of 3 or remove a card for any operative, raid again on the same seed.
- Bots: random / greedy / smart (smart searches nudges, placement and type changes). Report win rate by path. Targets:
  random wins under 15%; smart wins 50-80%; each of the three paths is smart's win path in at least 15% of its wins
  (many ways to succeed); best-nudge vs worst-nudge choice changes the result in most pauses (the choice matters).

## Mock N: Hold and Nudge (`tools/proto_web/raid_mock_reels/`) (sheet 18, all A, 2026-12-14)
Start from `raid_mock_rings` (mock M): same district, decks, families, installation types, typed corp units, three
win paths, briefing, draft, mousedown handlers, hover that never rebuilds the SVG.
1. **Reels:** the four operative rings and the corp core shown as five vertical reels, 3 rows visible (the needle
   row in the middle, one above, one below), big icon + word per cell; the operative and the installation type it
   sits on head each reel. Rings still spin and swap types at each pause (seeded, then shown).
2. **Hold and nudge:** each pause, hold up to 2 operative reels (click the reel head), then nudge (2 per pause, +1 per
   AIM wedge on the needle row): each nudge moves every unheld reel one step up or down. The corp reel can never be
   held and always moves.
3. **Jackpot lines:** when two families on the needle row form a class pair, that combo fires for the round with a big
   bonus (mock K's six combos, bigger); show the combo name across the row. Some rows are jackpots, some duds.
4. **What lands, stays:** at Run, each landed wedge installs as a lasting upgrade on its installation type for the rest
   of the raid, stacking to 3 per type (shown as pips on the type's card and on the map icons). The corp's landed
   gains stack too (show a corp buff tray). 5 pauses so engines can build.
5. **Placement pressure:** corp entries change each pause, telegraphed one pause ahead; DEFEND-family barricades
   reroute units (the nav paths around them), so placement shapes paths; one corp core wedge, EMP, knocks out the
   densest 2x2 cluster of installations for a round.
6. **Wins as moments:** when HOLD, ROUT or UPLINK completes, the raid stops with a big banner naming it; meters pulse
   when within 20% of done.
- Bots: random / greedy / smart; report win rate by path, holds used, share of jackpot rows chosen, how spread the
  smart bot's installations are (it should not always cluster). Targets: random wins under 15%, smart 50-90%, each
  path at least 15% of smart wins, smart's best line differs from "least bad corp wedge" in most pauses.

## Mock O (queued after N): Raid Roguelike (designer idea 2026-12-14)
"Make each raid like a mini-roguelike run where you slowly get offered upgrades that persist for the raid, and you try
to quickly build a synergy to out-pace the corporate buffs they are also gaining." Same map and win paths as N, no
reels: at each pause pick 1 of 3 upgrade offers drawn from the operatives' decks (family + rarity), installed on an
installation type, stacking; the corp gains a visible buff each pause. Built after N so the two can be compared ("I
don't know if the slot machine effects AND the roguelike builds need to coexist").


### Mock O build brief (2026-12-14, after mock N landed)
Folder tools/proto_web/raid_mock_rogue/. Copy mock N's five files (rogue_sim.js, index.html, check.js, bal.js,
README.md) and keep the SAME map, squads, entries one pause ahead, barricades rerouting, EMP on the densest 2x2, win
paths (HOLD / ROUT / UPLINK), counter cycle, six combos with blurbs, win banners, "Last run" report and the no-preview
rule. Change only:
1. No reels, hold or nudge. Each pause shows 3 upgrade offers; pick 1. An offer = one family from an operative's deck
   (GUNNER FOLLOW-UP/HOT/AIM, SAPPER VIRUS/DELAY/BLAST, HACKER MARK/JAM/HAYWIRE, FIXER REFLECT/DRAIN/REWIRE) with a
   rarity C/U/R (R rarer, stronger), shown on the installation type it goes to (N's operative-to-type mapping).
   Seeded RNG, ties by id.
2. Picks persist for the raid and stack (cap 3 per family per type). A combo fires when both signature families are
   owned on types whose installations cover a shared street. The point: build a synergy over 4-5 picks.
3. One reroll per raid; or skip a pick for +1 installation type change.
4. The corp gains one visible buff per pause from N's corp pool, announced one pause ahead; buffs stack.
5. A build panel: owned upgrades per type with stacks; combos live or one piece away.
Targets (bal.js, 24 deals, random / greedy / smart): random under 15%, smart 50-90%, each win path at least 15% of
smart's wins, smart's pick differs from the highest-rarity offer in most pauses, installation spread reported; a
documented bot-only lapse if an oracle wins 100%. check.js: same result twice from fixed inputs, stub-DOM smoke click
of every handler, deterministic offers per seed, stack cap, combos only on a shared street, reroll single-use;
onmousedown board handlers, hover never rebuilds the SVG. Wide screens: map and offer/build panel side by side.


## Mock P: Class Installations (designer feedback on N and O, 2026-12-14)
Base: mock O (tools/proto_web/raid_mock_rogue/). Folder tools/proto_web/raid_mock_class/ (class_sim.js, index.html,
check.js, bal.js, README.md). Reels are dropped for good. Keep O's map, squads, win paths, counter cycle, combos,
corp buffs announced a pause ahead, win banners, "Last run" report. Change:
1. **Installations are operative classes.** Setup places GUNNER, SAPPER, HACKER and FIXER installations (count per
   class = that operative's level; total about 8). Each class has a fixed job that always works, before upgrades:
   - SAPPER: drops a barricade on one street it covers; units stop there until they break it (barricade HP). The
     reliable hard stop the designer asked for.
   - GUNNER: pins units on covered streets (short stop per hit, cooldown).
   - HACKER: jams one unit at a time (long stop) or spoofs the route at a junction (unit takes the other branch).
   - FIXER: speeds the scrub (HOLD) while no unit is within its zone; repairs adjacent barricades.
   ATTACK / DEFEND / HEAL / STATUS types are gone from the player's side; the counter cycle stays on corp units (each
   class beats one unit type x2, is weak x0.5 against another; show it on the briefing).
2. **See the corp path first.** At setup every known squad's route is drawn (grease-pen line per squad, numbered),
   plus entries. Routes are deterministic from entry + current barricades, so placing a barricade redraws routes
   live during setup and at pauses. No ETA or outcome preview (the route is the information, not the result).
3. **Moves.** At each pause move up to 2 installations to any free rooftop (click to pick up, click to drop;
   undo). Upgrades stay on the installation's class, not its rooftop.
4. **Roguelike picks** as in O: 1 of 3 offers per pause, each a family from that class's deck with rarity, stacking
   to 3, one reroll per raid. Combos fire when installations of the two classes share a street.
5. **Difficulty.** Gentler corp: target a new player holds squads 1 and 2; losses come from squads 4-5 and corp buffs.
   A unit should never be past the backline before the first pause ends unless the player left its route bare.
Targets (bal.js, 24 deals, random / greedy / smart): random under 15%, greedy 30-60%, smart 70-95%, each win path
at least 15% of smart's wins, smart uses moves in most pauses, smart's pick differs from the highest-rarity offer in
most pauses. check.js: same result twice from fixed inputs, stub-DOM smoke click of every handler, routes redraw
when a barricade is placed or moved, move limit and undo hold, onmousedown board handlers, hover never rebuilds the
SVG. Wide screens: map and side panel side by side.


### Mock P round 2: readable units and hits (designer 2026-12-14)
Same folder (tools/proto_web/raid_mock_class/). The designer won and understood the flow, but could not tell what
happens to corp units or how installations fight them; the counter build "didn't really result in something I could
tell". Change:
1. **Unit will.** Every corp unit has a will bar (its own number, shown as a ring or bar on the token). Our effects
   drain it: each stall tick (walled, pinned, jammed, slowed) drains will; a counter hit drains x2, a resisted one
   x0.5. At 0 will the unit BREAKS: it turns and walks back out (no kills, sheet 13), shown with a "BROKE" tag. The
   corp will meter (ROUT) is the sum of the remaining unit will of all squads; breaking units is how ROUT happens.
   Retune WILL levers so the screen-only bot band holds (greedy 40-70%).
2. **Bigger tokens.** Unit tokens large enough to read: type shape and color, will ring, a status badge with a
   countdown (WALLED 4, PINNED 2, JAMMED 6, SPOOFED, SLOWED), and a small "weak to GUNNER" pip in that class's color.
3. **Every hit is drawn.** When an installation acts, a short grease-pen line from it to the unit and a floating
   number ("-3 will"); counter hits show a gold "x2", resisted hits a grey "x0.5". Barricade HP shows as a bar on the
   wall; a breaking wall cracks.
4. **Counter you can see.** Hover a unit: its type, what beats it (x2) and what it resists (x0.5). Hover an
   installation: units in its zone glow gold if it beats them, grey if they resist. The briefing lists each squad
   with type pips colored by the class that beats them.
5. **After the run.** "Last run" gives per class: will drained, of which from x2 counters, units broken, ticks stalled.
6. Default speed Normal and a little slower than now, so the hits can be read.
Targets: bal.js bands as before (greedy 40-70%, smart 70-95%, random under 15%), and a counter-built greedy variant
(placement weighted toward the classes that beat the briefed squads) must win more than greedy does. check.js adds:
will drains and x2 / x0.5 on the right pairs, a 0-will unit retreats and never reaches the site, the ROUT meter
equals the sum of unit will, hit events exist for the view to draw.

### Mock P round 3: free placement, commanders, layouts, bonus zones (designer 2026-12-15)
Same folder (tools/proto_web/raid_mock_class/). Rulings in DECISIONS 2026-12-15. Change:
1. **Free placement.** At setup and at every pause the player may move any installation to any free rooftop, as
   many times as they like (click to pick up, click to drop; undo). Remove MOVES, SKIP_MOVE, movesLeft and the SKIP
   button; a pick is taken each pause, reroll stays. Routes redraw live as before.
2. **No BURN THE UPLINK.** Remove the van, UPLINK_HP, HACK_X and the uplink win path everywhere (sim, view, report,
   bal, README). Wins: HOLD and ROUT.
3. **ROUT rule.** ROUT only once the last squad has spawned AND the drained share of the corp's total will is at
   least ROUT_DRAIN[waves] (lever table {3: 0.70, 4: 0.80, 5: 0.85}). The will meter shows that line, and a "last
   wave not in yet" lock until then. All units out (broken or gone) after the last spawn is still a ROUT.
4. **Corp commanders replace corp buffs.** Remove the random buff pool. Each raid has one commander (seeded,
   overridable by a picker at setup), shown on the briefing with a sticker icon, a name and its one rule, and drawn
   on the map. Each rule is fixed and announced at the pause before it applies:
   - LOCKDOWN: each pause names one installation class that is offline for the next wave (a different class each
     pause, seeded rotation, shown greyed with a lock badge).
   - DECOY: each pause draws one extra squad route that is false (same grease pen, unmarked); the false one is
     revealed (crossed out) once the wave spawns.
   - OVERWATCH: a helicopter watches a 2x2-block area; corp units inside take half will drain. Drawn as a dashed
     square with a rotor sticker; it moves to a new seeded spot each pause (announced at the pause).
   - SIEGE: corp units break barricades twice as fast; a wall shows "SIEGE x2" on its HP bar.
   Levers per commander at the top of class_sim.js. Commanders never read the player's build (ruling 2026-11-12).
5. **Three map layouts** (picker at setup, seeded default): RIVER (the current map, 5 waves), GRID (downtown blocks,
   no river, 4 waves), PLAZA (a ring road round a square, 3 waves). Each layout sets its squad count and times, so
   the ROUT table applies. Same tile look and route rules.
6. **Bonus rooftops.** 2-3 seeded bonus rooftops per layout, drawn with a sticker: AMP (+BONUS_AMP will drained) and
   OVERCLOCK (acts BONUS_SPEED faster: cooldowns and stall timers shorter). Levers BONUS_AMP 0.2, BONUS_SPEED 0.2.
   Hover shows the bonus; the per-class report adds "from bonus".
Targets (bal.js, 24 deals per layout x commander, so 12 cells): random under 15%; greedy (screen-only, it may not see
which DECOY route is false) 30-70% in each cell; smart 70-95% overall; HOLD and ROUT each at least 20% of greedy's and
smart's wins overall; print the 12-cell table. check.js adds: unlimited moves at setup and pauses, no uplink
anywhere, ROUT refused before the last spawn and at the right share per wave count, each commander's rule (a
LOCKDOWN class does not act, a DECOY route is never walked, OVERWATCH halves drain inside its square only, SIEGE
doubles wall damage), bonus rooftops change the numbers, layouts load and route. README: How to win tips per
commander.

### Mock P round 4: one win (burn the evidence), burn upgrades, power table (designer 2026-12-15)
Same folder (tools/proto_web/raid_mock_class/). Rulings in DECISIONS 2026-12-15 ("delaying till we burn all our
evidence is the only win con. It should land without buffs with last wave sometime. Then buffs and such can speed it
up."). Change:
1. **One win.** The raid is won when the burn (scrub) of all evidence finishes before any corp unit reaches the site;
   the first arrival before that is the loss (unburned evidence comes off integrity, as now). Remove ROUT everywhere
   (ROUT_DRAIN, the rout meter, banners, report, bal, README). Will and breaking stay: a broken unit walks out, so it
   never arrives; that is delay.
2. **Burn clock lands in the last wave.** With no upgrades, no FIXER bonus and no bonus rooftops, the burn finishes
   at the last wave's tick + SCRUB_LAND x (the average gap between waves) (lever SCRUB_LAND 0.5). Derive each
   layout's burn rate from that, not by hand.
3. **Every class can speed the burn.** Each class gets at least one upgrade family that pulls the burn earlier, tied
   to its job (e.g. GUNNER: burn bonus while a unit is pinned; SAPPER: each standing wall adds burn; HACKER: burn per
   jammed tick; FIXER: keeps its scrub, and DRAIN). Same card structure (rarity C/U/R = strength 1/2/3, stacks to 6),
   added to the starter decks so they show up in offers. So an upgrade either buys time or shortens the clock.
4. **Show the race.** The burn bar shows the projected finish tick at the current burn rate (the burn clock only,
   never a prediction of the corp), with tick marks for every wave. It moves when an upgrade lands.
5. **Power table in bal.js** (24 deals per layout x commander cell, printed): greedy and smart win% for: starting
   installations only (no picks); picks; picks without combos; bonus rooftops off; operative levels all 1 / 2 / 3
   (4 / 8 / 12 installations); starter decks vs a full 12-card deck per operative. Also the median burn finish tick
   against the last wave's tick for no picks and for all picks.
Targets: with picks, greedy 35-65% per cell overall band, smart 75-95%, random under 10%; no picks clearly below picks
(greedy at most 25%); level 3 clearly above level 2. check.js adds: no ROUT anywhere, a win only by burn, the no-upgrade
burn lands between the last wave's tick and the end of the raid, each class's burn family speeds the burn, the
projected finish tick equals the real finish when nothing changes. README: the race explained, How to win tips.

### Mock P round 5: no predictions, four offers, steeper stacks, faster corp (designer 2026-12-15)
Same folder (tools/proto_web/raid_mock_class/). Rulings in DECISIONS 2026-12-15 (critic sheet CRITICS_P4.md). Change:
1. **No predictive indicators of our side.** Remove the projected-finish mark, its text, and anything that shows an
   upgrade's effect on the result. The burn bar shows evidence burned and the current burn rate's stats only, with
   wave marks. Offers and upgrades show their stats (e.g. "THERMITE R: +0.3 burn per standing wall per tick").
   Remove the barricade "N ticks to break" text everywhere (the HP bar stays). Update the check.js no-preview test.
2. **Corp side of the race.** Mark the lead live unit's unhindered arrival tick on the timeline (where it would
   arrive if nothing stopped it from now) and outline that unit; every live unit carries a "N streets to site" tag.
3. **Offers.** 4 offers per pause, one per class (GUNNER, SAPPER, HACKER, FIXER), each a random family from that
   operative's deck with random rarity. Reroll stays (rerolls all four). Offers mix in layout and commander.
4. **Picks matter by stacking.** Same-family stacks grow steeply (lever STACK_CURVE, default x1, x2.5, x4.5 for picks
   1 / 2 / 3 of a family on a class); combos much stronger (lever COMBO_X, default about 2x their round 4 effect).
5. **Corp power curve.** Later squads are clearly stronger (levers per wave: will x, count, speed), growing faster than
   round 4, so a player who does not build upgrades loses the last waves. Fixed per layout, never reading the build.
6. **Climax at the end.** Lever FIRST_ARRIVAL_MIN: no unit can reach the site before the second pause. The last squad is
   a FINAL PUSH from the near entries (marked), timed so its unhindered arrival meets the no-upgrade burn.
7. **Aimed spoof.** The HACKER aims its spoof at a junction branch round its zone (like the SAPPER aims a wall);
   units reaching that junction take that branch. Automatic spoof removed.
8. **Fixes.** DECOY's false route starts from a marked entry; the log gives numbers for every burn gain (SMOKE, WIPE,
   DRAIN, MEND, THERMITE, SCORCH) and says where a spoof sent a unit; FIXER gets a small base slow on its streets
   (lever FIX_SLOW) so its counter is real; the legend explains PATROL / SCOUT / BREACHER.
Targets (bal.js, 24 deals x 12 cells): greedy 35-60% overall, smart 75-95%, random under 10%; no-picks greedy under
10% (the corp curve outgrows a bare board); at least one loss in three comes in the last wave for greedy; combos live
in at least a quarter of greedy's pauses; picking the same family twice beats spreading for greedy. check.js: no
projection anywhere, 4 offers one per class, stack curve, aimed spoof, first arrival after pause 2, final push.

### Mock P round 6: build axes, morale, priced pieces (designer 2026-12-16)
Same folder (tools/proto_web/raid_mock_class/). Rulings in DECISIONS 2026-12-16 (sheet CRITICS_P5.md and
BUILD_DIMENSIONS.md, whose rulings block overrides its body). Goal: several builds can win, and burning faster is
not required. Change:
1. **Six axes.** Every family / upgrade belongs to one axis: MISDIRECT (longer road), SLOW, BLOCK, STOP, BREAK
   (morale) or BURN. Class leanings: GUNNER STOP + BREAK; SAPPER BLOCK + SLOW; HACKER MISDIRECT + STOP (+ a direct
   walk-back); FIXER SLOW + support (rate, area, vulnerability). Each class keeps one BURN family.
2. **Morale (BREAK).** Every corp unit has morale (later waves more, plus morale armor). Morale damage comes from
   GUNNER fire and BREAK upgrades. At 0 morale a unit **routs**: it walks back toward its entry until it rallies
   (lever: rally ticks, rally morale), then turns and comes again. It is never removed. The same walk-back is the
   REVERSE piece that a HACKER upgrade can trigger directly for N ticks.
3. **One small shared stat set** used on every axis (keep it small: the raid is half the game): power, rate
   (cooldown), area (streets radius 0/1/2), duration / linger, crit (chance to double; over 100% raises the
   multiplier), over-time (e.g. PANIC morale loss per tick), chain, count / capacity, vulnerability (MARK), ramp (HOT).
   Upgrades are built from these pieces, not one-off code paths where avoidable.
4. **Hidden pricing.** A lever table of unit costs per piece (e.g. REVERSE per tick, SLOW per 10% per tick, WALL per
   HP, STOP per tick, MORALE per point, BURN per 0.01/tick, SIGN per placed sign). Every upgrade's internal cost =
   sum of piece x amount, printed by a new `price.js` (table per upgrade per rarity / stack level). `bal.js --price`
   re-measures the unit costs as "ticks bought" on 3 reference boards (ticks of arrival delay, or ticks of burn
   saved, per unit of the piece) and prints the measured vs lever costs, flagging any piece more than 15% off. Never
   shown to the player.
5. **Spoof becomes a maze piece.** During a pause the HACKER places false signs on junctions within its reach; each
   points one exit, and every unit reaching that junction takes it. Capacity (signs) and reach are stats. The
   run-time aimed spoof is removed. New corp type **NAV** ignores signs and hidden (DELAY) walls, and its squad
   follows it.
6. **Corp counters and wave rules.** Types: NAV (MISDIRECT), SPRINTER (50% slow resistance), BREACHER (walls 3x faster),
   HARDENED (stop immunity for N ticks after a stop), DISCIPLINED (morale armor, fast rally; also cannot be walked back
   directly), FORENSICS (burn 20% slower while it is on the map). Fold or rename the old types. Squads are built by
   **wave construction rules** (levers: heat, difficulty, minimum types per squad from squad 2 = 2, counter share,
   majority rotation), never reading the player's build.
7. **Round 5 sheet rulings.** Final push launches at its tick or at 75% burned, whichever first (a static 75% mark on
   the bar). Combos stay as today but go live when the two zones share a junction. A family's 3rd pick is a capstone
   that changes the class's base action (one per family, listed in README). Wall damage carries over between pauses;
   only FIXERs repair. DECOY reworked: at each pause it shows extra **credible threats** (ghost squads with routes,
   drawn exactly like real ones) beside the real squad; the player cannot tell which is real until a ghost reaches its
   first junction and vanishes. It is meant to be one of the most punishing commanders.
8. **Fixes.** Reroutes around walls are drawn on the map (route redraw), no log line; trim MEND log noise. LEAD and the
   tags rank by walking distance ("2 streets, 18 long"). The pause summary lists every live unit by distance (stats
   only). A locked SAPPER's walls drop. No predictive indicators of our side (round 5 rule stays).
Targets (bal.js, 24 deals x 12 cells): one archetype bot per axis-led build (Labyrinth, Glacier, Fortress, Stasis,
Terror, Pyre) plus greedy, smart and random. Each archetype bot 30-60% overall and within ±7 points of the others on
neutral wave rules; each loses at least 20 points when its counter is the squad majority; random under 10%; no-picks
greedy under 10%; smart 75-95%; the BURN-led bot is not the best archetype. check.js covers: morale rout walk-back and
rally, signs + NAV, counters, wave rules (mixed squads), 75% push, carry-over walls, DECOY ghosts vanish, price.js
sums pieces, no projection anywhere.

### Mock P round 7: critic round 6b fixes (designer 2026-12-16)
Same folder (tools/proto_web/raid_mock_class/). Rulings in DECISIONS 2026-12-16 (sheet CRITICS_P6.md). Change:
1. **Final push mark at 85% burned** (lever PUSH_AT 0.85), still "its tick or the mark, whichever first".
2. **Signs.** Each HACKER keeps 1 base sign; no sign may stand on a junction within 1 street of the site; SIGNAL adds
   at most +2 signs per HACKER (cap lever); NAV shields only itself and units on its street (not its whole squad), and
   the shield is drawn.
3. **Slow weaker, stacks lengthen it.** Slow is weaker overall; low-rarity / first picks weaker, the top level (R and
   3rd pick) stronger. Stacking slow (same family or several sources) mostly adds duration / linger, not depth:
   strongest slow counts in full, other sources add little depth. Raise SLOW_FLOOR (about 0.25+). Re-price SLOW and
   LINGER with the bench.
4. **Deepen offer.** Of the 4 offers, one is always a random family you already hold (seeded; it may be any class);
   the other 3 stay one per class from the remaining classes. Before your first pick, all 4 are one per class.
5. **LOCKDOWN stays hidden**, but a locked SAPPER's already built walls stay standing (revert the round 5 drop).
6. **Counters from squad 1** in the neutral wave rules (lever counterFrom 1); **2 offer rerolls per raid** (lever).
7. **Burn up:** raise the burn pieces until one burn pick is worth about one pause of burning (measure with the bench;
   Pyre must not become the best archetype).
8. **Fixes.**
   - Blind spots: a unit on a junction counts as on every street that meets there; a unit crossing a street in one tick
     can still be hit (sub-steps or a pass-through check).
   - Every integer piece is at least 1 at strength 1 (SIGNAL C must do something).
   - Trap families (HOT, HAYWIRE, SMOKE, SCORCH, REWIRE, MARK) move up to price parity via the price bench.
   - Wrong text: "slow 145%"; barricade hp above its max; a tie logs the evidence left.
   - Legend says installations shoot the unit nearest the site; a unit whose stop budget on a street is spent shows
     "STOP SPENT"; DECOY ghosts read "unconfirmed" in the unit list.
Targets (bal.js 24 deals x 12 cells, designer targets): smart mean integrity lost per raid under 1.0; archetypes
within 20 points; each archetype drops more than 20 points against its counter majority; random and no-picks greedy
under 10%; Pyre not the best. Also report: share of losses by squad (the final squad should cause a real share), a
signs-off control (signs alone should be worth well under the 20-25 points they gave in 6b), and capstone reach rate
for each archetype bot. check.js covers each numbered item.

### Mock P round 8: many short waves, outposts, odds levers (designer 2026-12-16)
Same folder (tools/proto_web/raid_mock_class/). Direction in DECISIONS 2026-12-16 ("Raid direction: more, shorter
waves"). Round 7 rules stay. Change:
1. **7-10 short waves per raid** (per layout: RIVER 10, GRID 8, PLAZA 7; levers), each a small squad, with a pause and
   an offer after every wave: "you watch short bursts then adjust". Evidence and the clock are rescaled so a no-upgrade
   board burns out around the last wave. The corp curve (count, morale, speed, counter share) and the player's power
   (stack curve, rarity, capstones) are stretched across the waves, so a good run hits several pinnacle effects
   (capstones) by the end. Keep the deepen offer and 2 rerolls (reroll count may scale with wave count; lever).
2. **Tension rises to the end.** Losses must spread toward late waves: the last third of the waves should cause at
   least half the losses for greedy. The final push (85% mark or its tick) is the strongest squad and spawns close
   enough to matter. Early waves are light enough that a sensible setup holds them.
3. **Outposts (lever OUTPOSTS on / off, default on).** 2-3 marked outposts per layout between the entries and the site.
   A corp unit that reaches an outpost takes it (the unit keeps walking); from the next wave, the wave rules may spawn
   some units at a taken outpost (closer to the site). The player can defend an outpost (installations near it, walls,
   signs). Drawn and in the legend. Fixed per layout; never reads the build.
4. **Offer odds levers.** RARITY_TILT and DUP_TILT (both 0 = today's odds): tilt offers toward higher rarity and toward
   families already held. Default 0; bal.js reports results at a small tilt too.
5. **Balance to the designer targets** on `node bal.js 24`: smart mean integrity lost per raid under 1.0; archetypes
   within 20 points; every archetype drops more than 20 points against its counter majority (Glacier and Fortress
   counters were too weak in round 7: 14 and 4); random and no-picks greedy under 10% (both 18% in round 7); Pyre not
   the best. Round 7's power rise came from the junction rule (base shots stronger), the burn rise and the deepen
   offer (capstone reach 84-89%); retune with that in mind. Report losses by wave (thirds), capstone reach, signs-off
   control, outposts on vs off.
6. **Prices.** Re-calibrate the hidden PRICE unit levers for the new structure; fix the probes that saturate (measure
   per-wave ticks bought rather than whole-raid margins if needed). Flag pieces more than 15% off.
check.js covers each item (wave count per layout, pause after every wave, outpost capture and spawn, tilt levers at 0
= old odds, replay determinism).

### Mock P round 9: simple effects, traps not walls, scary outposts, outcome tiers (designer 2026-12-17)
Same folder (tools/proto_web/raid_mock_class/). Rulings in DECISIONS 2026-12-17 (sheet CRITICS_P8.md + principles).
Principles that govern every change: every effect only **adds to a number, multiplies a number, or adds an effect**
(no formulas a player needs a calculator for); raids are never won, you only leave clean; one raid of about 4 per
campaign, harder with heat; caps are enforced and shown.
1. **Simplify every effect.** Burn is a flat rate per tick; burn upgrades add to or multiply that rate. Remove every
   per-unit / per-wall / per-condition formula (SMOKE per pinned unit, THERMITE per wall, DRAIN per stall, scrub only
   when quiet, etc.). Audit all families against the principle; README lists each family's effect in one line of the
   form "+N x", "xN y" or "adds: z".
2. **Walls are gone; the SAPPER is the trapper.** It lays traps on streets: the first unit to cross is frozen for a
   set time, then the trap re-arms after a cooldown. Upgrades add traps, freeze time, or a slow field. Nothing ever
   stops a unit permanently: every stop is a freeze for a set duration or a slow; the site can never be sealed.
   BREACHER becomes **SWEEPER** (sets traps off without being frozen). The Fortress archetype becomes **Trapper**.
3. **Signs are the maze.** Signs force reroutes; they may stand next to the site except on the final push's spawn
   streets (revises the 1-street gap). **NAV: only the NAV itself ignores signs** (no shield on other units). Moving a
   HACKER removes its signs (said in the log). Free moves stay.
4. **Scary outposts.** Remove WAVE_ADVANCE (late waves no longer enter nearer the site). Every outpost is closer to the
   site than any entry. Only entries and taken outposts spawn; a larger share of each later squad comes out of taken
   outposts (lever). Target: with outposts on, at least a third of greedy's losses come from outpost-spawned units, and
   outposts on vs off is a clear difference.
5. **Depth beats breadth unless countered.** Later picks of a family are worth more than the first (stack curve with
   rising steps); caps raised and enforced, and stat text shows the capped value. Counters hit deep stacks hardest.
   **Doctrines** (breadth capstone): holding a family in all 4 classes unlocks one cross-class doctrine (a simple
   add / multiply / effect, weaker than a depth capstone). Never offer a family already at its cap.
6. **Outcome tiers (no "won").** When the first corp unit reaches the site, the unburned share sets the tier; penalties
   stack downward: 0 unburned = CLEAN EXIT; under 25% = integrity loss; 25%+ = + next netrun has more elites; 50%+ =
   + next netrun starts at 75% health; 75%+ = + an operative is lost. Integrity loss = unburned evidence at every tier.
   The burn bar shows the 25 / 50 / 75 marks (thresholds, not predictions); the end screen names the tier and its
   penalties. Replace "WON" wording everywhere.
7. **Heat lever.** HEAT 1-4 scales the corp curve (one raid per heat step in a campaign). Bench reference is HEAT 2;
   also report HEAT 1 and 4.
8. **Fixes.** node_api capstone flag uses CAP_AT; no stack-result display on offers (players learn it).
Targets (`node bal.js 24`, HEAT 2): smart mean integrity lost under 1.0; archetypes (Labyrinth, Glacier, Trapper,
Stasis, Terror, Pyre) within 20 points of clean-exit rate; each drops more than 20 against its counter majority;
random and no-picks greedy under 10% clean exits; a deepen bot beats a spread bot by at least 10 points on neutral
waves, and loses to it under its counter majority; at least half of greedy's losses in the last third; outposts as in
item 4. Report the tier distribution per bot. Re-price the hidden PRICE levers. check.js covers each item.

### Mock P round 10: waves play out, offer pool, hunters (designer 2026-12-17)
Same folder (tools/proto_web/raid_mock_class/). Rulings in DECISIONS 2026-12-17 ("Mock P round 9 sheet: designer
answers"). Round 9 principles stay (add / multiply / add an effect; never "won"; caps enforced).
1. **Each wave plays out fully.** A wave runs until every one of its units has either routed home (morale 0: it walks
   back to its entry and leaves the map for good; no rally) or reached an outpost (takes it, then leaves) or the site
   (the raid ends; the unburned share sets the tier). Waves never overlap; the next wave starts only after the pause.
   7-10 waves, so 6-9 pauses, each with an offer. Units no longer carry over between waves.
2. **Ladder pacing.** The tier comes from the unburned share at the arrival, as now (100% unburned = every penalty).
   Pace the burn so a no-upgrade board keeps the unburned share at 75% or more through wave 1 on every layout, and on
   8+ wave layouts for several waves (about 3). Levers, checked by check.js.
3. **Signs only from SIGNAL.** No base signs (SIGN_N 0); SIGNAL picks give them.
4. **Offer pool.** Each class has a pool of options (every family's first step). An offer is a random draw from the
   pools; taking an option removes it and adds that family's next step (stronger, up to its capstone) to the pool.
   Remove the always-on deepen offer. Levers for a guaranteed capstone at the halfway pause and the last pause (default
   OFF); bal.js reports capstone reach with them off and on.
5. **Tower hunters.** New corp kind HUNTER in the wave rules' pool: it walks toward the nearest installation instead of
   the site; on reaching its rooftop street it switches that installation off for 2 waves, then leaves. Drawn, in the
   legend, never reads the build.
6. **Fixes from CRITICS_P9.md:** offer text shows what this pick adds; never offer a pick whose stat is capped; HARDENED
   immunity counts from the start of the first stop; SIEGE note text and the trap log after SIEGE; repair the R7.7
   check; balance pass (raise Trapper and Terror, trim Glacier and Stasis, keep Pyre's counter drop above 20).
Targets (`node bal.js 24`, HEAT 2): smart mean integrity lost under 1.0; archetypes within 20 points; each drops more
than 20 vs its counter majority; random and no-picks under 10% clean; at least half of greedy's losses in the last third;
committed builds beat a rarity-only drafter; report tier spread (the higher tiers should now occur for weak play and
early losses), capstone reach (pool only, and with the guarantee), hunters' share of switched-off installations.
check.js covers each item.

### Mock P round 10b: burn = 1/N per wave, burn target (designer 2026-12-17)
Same folder. Rulings in DECISIONS 2026-12-17 ("Mock P round 10 questions: designer answers").
1. **Flat per-wave burn.** Remove the per-wave `burnX` ramp and the per-layout bare `clock`. At base, each wave burns
   exactly `BURN_TARGET / N` of the evidence (N = the layout's wave count): it accrues over the wave as it runs (the bar
   fills while units move) and is topped up to the exact share when the wave ends, so a held wave always adds 1/N at
   base. Burn-rate upgrades add to or multiply that rate in plain terms (offer text says "+X% burn per wave" or
   "burn x1.2"); FORENSICS still cuts only the upgrade part. The raid ends clean the moment the burned total reaches
   `BURN_TARGET` (it can happen mid-wave).
2. **`BURN_TARGET` lever,** default 1.0 (100%). The tier ladder reads the unburned share of the target. bal.js runs
   the full table at 1.0 and also reports clean-exit rates at 1.2 and 1.5, so the designer can see whether 1.0 is too
   easy. At 1.0 a no-upgrade board that holds every wave exits clean when the last wave ends.
3. **Ladder check.** With 1/N per wave: on PLAZA (7) wave 1 leaves 86% unburned; on 8+ wave layouts a loss in waves 1-2
   still costs an operative. check.js asserts the exact per-wave share at base and the target ending.
4. **Rebalance** to the round 10 targets with this burn (archetypes within 20 points, each counter drop over 20, every
   archetype beats rarity-only, random and no-picks under 10% clean, most greedy losses in the last third). The
   under-10%-integrity target is judged on the archetype bots (designer: answer 3 A); smart is reported only.
   Corp strength is the lever to retune, not the burn share.
Page: the burn bar shows the per-wave marks (1/N ticks) and the target; legend text updated; README round 10b section.

### Mock P round 10c: deterrence replaces the burn (designer 2026-12-17; supersedes 10b items 1-3)
Ruling in DECISIONS 2026-12-17 ("Raid: the burn becomes deterrence").
1. **No time burn.** Remove the tick burn, `burnX`, the layout `clock` and 10b's 1/N share. The meter ("DETER") rises
   only when a corp unit routes: each unit adds 1 / (total corp units in the raid). Totals are known at raid start from
   the fixed wave rules (hunters included).
2. **Target.** Base `DETER_TARGET` 1.0 = every unit. The former burn family's picks lower the share needed (each says
   "-X% needed"; floor lever `DETER_MIN`); THERMITE-style capstone in the same terms. FORENSICS cuts the reduction 10%
   per unit on the map (floor 0.2), as before.
3. **Endings.** Clean exit the moment deterred >= needed. A unit reaching the site, or the last wave ending short, ends
   the raid with a tier from the share still needed ((needed - deterred) / needed) on the same ladder. Outpost takers
   leave undeterred.
4. **Rebalance** to the round 10 targets (archetype bots judge integrity; smart reported only). bal.js also reports how
   often the clean exit comes before the last wave and the mean deterred share by layout.
Page: the burn bar becomes the DETER bar with the needed mark and tier marks; legend and README updated.

### Mock P round 11: burn on depth, commander mixes, outposts feed the push (designer 2026-12-17)
Same folder. Rulings in DECISIONS 2026-12-17 ("Mock P round 10d sheet (CRITICS_P10): designer answers").
1. **Burn on depth.** Remove the SMOKE / THERMITE / WIPE / SCORCH families. Every remaining family's step 2 adds "-8%
   burn needed" and its capstone "-12%" (levers), on top of its own effect. The base cut (85% needed) stays; FORENSICS
   still trims only upgrade cuts, so it now counters any deep build. The Pyre archetype retires (or becomes "go deep in
   one family"); say which in the README.
2. **Hunters count only when routed.** One that finishes its hunt escapes uncounted, like an outpost taker.
3. **Outpost takers rejoin the last wave.** Each unit that takes an outpost leaves and comes back in the final wave
   (drawn there, counted in the raid's units). The page shows the final push growing.
4. **Commander mixes.** Each of the 4 commanders has a favored counter mix (two counter types, levers) that its waves
   lean on; shown with the commander at setup and in the legend, so the player can guess which builds should work.
   The corp still never reads the build.
5. **Held units lose a little morale.** A unit slowed or stopped loses a very small morale per tick held (lever, low):
   time builds still want an attacker partner.
6. Free moves stay. Fixes: `state().pause` matches the log's PAUSE n; offers disappear once picked.
Targets (`node bal.js 24`, HEAT 2): as round 10e (archetypes within 20 points, each counter drop over 20, every
archetype beats rarity-only, random and no-picks under 10%, most greedy losses in the last third, archetype integrity
under 1.0 where possible) plus: a build x commander table where each commander's favored mix visibly hurts the builds it
counters (and others do better); report the outpost-push size and how often a clean exit comes before the last wave.

### Mock P round 12: synergy capstones, committed placement, rout cascade (designer 2026-12-18)
Same folder. Rulings in DECISIONS 2026-12-18 ("Mock P round 11b sheet (CRITICS_P11): designer answers").
1. **Synergy capstones.** The gunner's big capstones (AIM, HOT; check others that are pure damage) give their bonus only on
   units another class is holding (slowed, frozen, stopped, or on a sign this wave). Offer text says so.
2. **Committed placement.** Setup: place freely. Each pause: up to `MOVES_PER_PAUSE` 2 relocations (a lever; the page
   counts them down; new installations from picks are placed free). Bots and the smart bot obey it.
3. **Offer tilt.** Each class's offer is drawn with extra weight (lever `OWN_TILT`) for families you already own; the
   bench archetype bots draft from this real pool (no archetype-only decks), and the README says the numbers changed basis.
4. **Escaped hunters leave the unit total** (they neither burn nor raise the bar).
5. **Early waves.** Waves 1-3 bring more, weaker units (low morale, levers) so early routs build the burn and the first
   pauses matter; the ladder pacing still holds (a wave 1 loss sets every penalty).
6. **Persistent signs.** Signs stay between pauses and build up (each SIGNAL pick adds signs to place; a cap lever); a
   NAV strips the signs it passes.
7. **Rout cascade (idea a).** A routed unit walking home takes `CASCADE_MORALE` morale (lever) from each corp unit it
   passes on its street; DISCIPLINED immune. Logged and drawn.
8. Fix: offer text shows capstone effects (AIM step 3 hid "always crit").
Targets (`node bal.js 24`, HEAT 2, real-pool archetypes): archetypes within 20 points and roughly 55-75% clean; each drops
more than 20 vs its counter; every archetype beats rarity-only; random and no-picks under 10%; most greedy losses in the
last third; archetype integrity under about 1.0; commander mixes still hurt their builds. Also report: the gunner's share
of routs per build (should fall well below round 11b's 56-88%), cascade routs per raid, sign-follows per raid (round 11b:
3.5), a "frozen board" control vs normal (how much the 2 moves matter), and early-wave routs.

### Mock P round 13: the corp answers, stay for a prize, offers with riders (designer 2026-12-18, CRITICS_P12)
Same folder. Rulings in DECISIONS 2026-12-18 ("Mock P round 12b sheet (CRITICS_P12)").
1. **Burned streets.** Each street where a corp unit routs counts as longer (`BURNED_LEN`, critic tested +14; stacks to a
   cap; may fade, levers) for the corp's routing from the next wave. Routes drift off a fixed kill zone. Drawn on the
   map with its added length; the drawn routes already use it. It reads where routs happened, never the build.
2. **The exit and the prize.** Reaching the needed burn no longer ends the raid by itself: the wave finishes, then the
   pause offers **LEAVE CLEAN** or **HOLD ONE MORE WAVE** for the named prize shown (a small fixed list by wave, e.g.
   salvage, intel, a card pick; values are levers; each held wave's prize is better). Holding puts the full risk back:
   a unit at the site during a held wave sets a tier from a shown, fixed "held" share (lever; say it plainly on the
   button) and forfeits the prizes banked this raid. Holding to the end of the final push banks everything and leaves
   clean. A pick alone can never finish the raid: the bar must be met by routs in a wave.
3. **Riders on strong offers.** Offers at step 2 or the capstone (and rare ones) may carry a visible rider that adds a
   named unit to a named later wave ("+1 SPRINTER in wave 7"), drawn from the seed and the commander's favored mix,
   never from the build. About half of the strong offers carry one (lever); rider units join the unit total. Steps
   without a rider stay available so "clean but weaker" against "strong but dirty" is a real choice.
4. **LOCKDOWN** shows the locked class for the next two waves.
5. **AIM** crit chance on a unit nobody holds tops out at 50% (lever); on held units it is uncapped.
6. **Loopholes:** Undo never refunds a Reroll; DECOY ghosts are marked nowhere in node state.
7. **Bench speed:** bal.js gets `--jobs N` (default 4) that splits cells across child processes (`child_process.fork` of
   the same file) with results identical to a single process; check.js proves one small table equal both ways.
Bots: a drafter that weighs riders; a leave / hold policy (greedy leaves at once; smart holds when its last wave was
safe); report prizes banked and the loss rate on held waves.
Targets (`node bal.js 24`): as round 12b (archetypes within 20 points, about 55-75% clean, each counter drop over 20,
every archetype beats spread by 5+, random and no-picks under 10%, early-leak operative loss under 1%), plus: "deepen
anything" no longer beats the best named build for that commander; a fixed, never-moved good board loses at least 10
points to the same board with relocations; "gunners on the entrances" falls at least 10 points below greedy; holding is
sometimes right and sometimes wrong (held-wave loss rate between 10% and 40% for smart).

### Mock P round 14: the exit ladder, fair gunners, priced riders (loop round 2, 2026-12-18, CRITICS_P13)
Same folder. Calls and reasons in docs/design/raid_breach/CRITICS_P13.md; loop limits in LOOP.md.
1. **Exit ladder.** From the halfway pause on (`EXIT_FROM`, half the waves, rounded up) every pause offers LEAVE or HOLD.
   - LEAVE ends the raid at the tier the unburned share gives right now (bar met = CLEAN EXIT) and keeps banked prizes.
   - HOLD plays the next wave: surviving it banks that wave's named prize, and its routs improve the tier.
   - A unit reaching the site from then on costs **one tier worse** than LEAVE would have at the last pause, and the banked
     prizes are lost. Before the halfway pause an arrival works as now (a wave 1 loss sets every penalty).
   - Finishing the last wave ends the raid at the tier of the share still needed (or clean) with every prize kept.
   - The buttons state both outcomes in one line each ("LEAVE: WOUNDED, keep SALVAGE" / "HOLD wave 6: play for INTEL; a
     unit at the site = OPERATIVE LOST, prizes lost"). This states the rules' outcome of each button, not a forecast.
   - Four prizes, better each held wave, so the middle ones are really offered.
2. **AIM.** Reach +1 at steps 1-2 (capstone as now), morale slope about 25% lower, and the AIM / HOT bonus counts a unit as
   held only by a class with at least one upgrade step (`HELD_NEEDS_STEP`).
3. **LOCKDOWN.** At a pause, one relocation can be spent to SHIELD one installation of the locked class for the next wave
   (`SHIELD_COST` 1, at most one). No hunter in a wave that locks GUNNERs. Still the hardest commander: gunner-led builds
   about 50-65% there.
4. **Riders.** The rider is the counter kind of the offer's own axis (a table by axis: it reads the offer, never the
   board or the owned families). Rider units are extra: outside the unit total, and their routs burn nothing.
5. **Draft.** `OWN_TILT` 4 -> about 1.5. Each family's capstone offers a choice of two effects (the current one and a second
   built only from stats the sim already has: an add, a multiply or an existing effect); both carry the 9% cut. Step 1 of
   every family changes something a player can see (at least about a 10% change to a base number).
6. **Outposts.** A unit spawned at a taken outpost has `OUTPOST_MORALE` x1.2.
7. **README split.** README.md keeps only how to play, the current rules and the levers; every "Round N" history and bench
   section moves to a new HISTORY.md (the critics read README.md and must not see results).
Bots: an exit policy (leave when the next wave looks worse than the gain, judged from what the screen shows); capstone
choice by archetype; shield use. Report how often each pause's LEAVE and HOLD is taken, by burn share.
Targets (`node bal.js 24`): archetypes within 20 points clean, about 50-75%; counter drops over 20; every archetype beats
spread by 5+; random and no-picks under 10% clean; AIM-first beats the best plan without AIM by under 8 points; LOCKDOWN
at least 45% for every archetype; avoiding riders that counter your build beats ignoring them by 5+; held waves are lost
15-40% of the time; the best of three fixed exit policies (always leave at halfway, always hold, judge) is "judge", by
mean value (integrity, tier and prizes; write the value table down as levers).

### Mock P round 15: wrecks, held-first gunners, a rising climax (loop round 3, 2026-12-18, CRITICS_P14)
Same folder. Calls and reasons in docs/design/raid_breach/CRITICS_P14.md; loop limits in LOOP.md.
1. **Wrecks.** A street that reaches the burned cap becomes a WRECK (it stays one). At a pause, one relocation BLOCKS a wreck
   (a large add to its length for corp routes, `WRECK_BLOCK`) or CLEARS it (its burned length drops to 0, which invites the
   corp back). Never a seal: if every route crosses it, they cross it. Cap reachable in about 2 waves on a street you fight
   on. Map, hover text, `state()` and `legal()` show wrecks and both moves, and the drawn routes update at once.
2. **Gunners shoot held units first** (then nearest the site, ties by id). Move part of AIM's flat morale into a bonus on
   held units, keeping the total about level for AIM paired with one upgraded holder and lower for AIM alone.
3. **Exit ladder.** It opens for the last three pauses (`EXIT_LAST` 3) on every map. Late waves rise in danger and the final
   push is the hardest. An arrival in a wave held after LEAVE was clean costs ELITES. HOLD offers two prizes, pick one.
4. **Opening.** Waves 2 and 3 march on an outpost (the one drawn), not the site, with enough morale that an unguarded
   outpost falls. Losing one has its current costs. Wave 1 is unchanged (a wave 1 loss still sets every penalty).
5. **Keep one offer.** After picking, KEEP one untaken offer: it appears as a fifth offer at the next pause only. A rider on
   it stays; a kept offer cannot be kept again.
6. **Families.** Step 1 brings the family's verb at a weak size (the effect a player can see), steps 2-3 scale it. About half
   of step 3's numbers move into the capstone effects, and each pair asks for a different board: one WIDE (reach, more
   units, more streets), one TALL (one street or one unit, much harder). HAYWIRE deals morale from step 1. Effects stay adds,
   multiplies or existing effects; both capstones keep the 9% cut.
7. **Fully burned ends it.** When every unit of the raid's total has been routed the raid ends CLEAN at once with its prizes,
   riders or not. An arrival's text says "one tier worse than leaving", never a made-up share.
8. **Comments.** Remove round notes, bench numbers and designer quotes from comments in class_sim.js, node_api.js and
   index.html (keep what explains the code); HISTORY.md keeps the history. No "round N" in the page's title or text.
Tune on deals 1-24, then judge every target on deals 25-48 (`--from 25`, add it if missing); report both.
Targets: archetypes within 20 points clean, about 50-75%; counter drops over 20; every archetype 5+ over spread; random and
no-picks under 10%; LOCKDOWN at least 45% for every archetype; AIM-first leads by under 8; loss by arrival rises over the
last four waves (about 8 / 14 / 20 / 28%) for the archetypes; leaving is the better choice (paired replay from the same
pause) at 25-45% of open pauses, and the judging bot beats always-hold clearly; the held bonus lands on 25%+ of shots for
AIM with an upgraded holder; swapping a capstone effect changes the ending's worth in 30%+ of paired raids for every family;
blocking or clearing wrecks is worth 5+ points to greedy; keeping an offer is worth something; waves 2-3 take an outpost
from a no-picks board at least 40% of the time.
If targets conflict, put the rising climax, the live exit choice and the capstone difference first, and report the rest.

### Mock P round 16: choose your wave, fusions, the barricade (loop round 4, 2026-12-18, CRITICS_P15)
Same folder. Calls and reasons in docs/design/raid_breach/CRITICS_P15.md; loop limits in LOOP.md.
1. **Choose the wave you hold.** At each exit pause HOLD shows two real waves in place of the two prizes: each with its
   squads, unit types, entries, drawn routes and prize. Same number of units in the raid's total either way. One is the
   HARD wave (more morale or a nastier mix, a second entry) with the better prize, the other plainer. Both come from the
   seed, the map and the commander, never from the build. The final push is a choice too. No odds are shown.
2. **Fusions.** Six pairs (the current combos, re-paired so that each archetype's own pair is one). When both families of a
   pair reach step 2, its FUSION joins the pool and is offered within the next two pauses (a slot of its own, beside the
   four). A raid can take up to two. A fusion is a pick that adds one new effect using both classes (an add, a multiply or
   an existing effect in a new place), strongest where their streets meet; it replaces today's automatic combo. Nothing on
   the page says what a pair becomes before it is offered. Fusions carry no bar cut. A fusion may carry a rider.
3. **Barricade.** One BARRICADE is placed at setup on any street: it adds `BARRICADE` length to it for corp routes. Moving it
   costs a relocation. It never seals. The drawn routes update at once, and hovering a street while placing it, or a wreck
   move, shows each route's length now and with it (this is the map's rule, not a forecast of the fight).
4. **Final push.** Two beats: the squads, then the outpost veterans entering mid-wave from the approach with the fewest
   routs. On every map it has at least the morale per unit of the wave before it and lasts at least as long.
5. **TALL.** Flat hits drop to about 10-14 morale, and each TALL has its own verb (for example: the overkill spills to the
   next unit on the street; the next unit follows the first down the sign; the pinned unit blocks the street behind it).
   WIDE and TALL within 8 points of each other in clean rate for every family.
6. **Outposts.** A standing outpost pays at each pause after wave 3 (the simplest payment that matters: an extra reroll, or a
   rarity step on one offer). Units that stop at a fallen outpost stay in the raid's total. Wave 1 does not take outposts.
7. **Leaks.** The burn bar and its text count routs in units ("16 of 18 needed"), so equal numbers always mean clean. A kept
   offer's family is not dealt again beside it. A rider is only offered for a wave every raid plays (before the exit opens)
   or for the next wave. GRID gets a third approach so that no street carries over 60% of the routes to the site.
Keep comments free of round notes and bench numbers; no "round N" on the page.
Tune on deals 1-24, then judge every target on deals 25-48 and do not retune on those; report both.
Targets: archetypes within 20 points clean, about 50-75%, and within 12 points of "deepen"; counter drops over 20; every
archetype 5+ over spread; random and no-picks under 10%; LOCKDOWN at least 45% for every archetype; AIM-first leads by under
8; loss by arrival still rises over the last four waves; each of LEAVE, the plain wave and the HARD wave is the best choice
(paired replay from the same pause) at 20%+ of exit pauses, and the judging bot beats always-hold clearly; a fusion is
reached in 50%+ of archetype raids and is worth 8+ points; the pick changes the ending at 45%+ of late pauses; the
barricade is worth 5+ points to greedy; defending outposts is worth 8+ points; fewer than 1 in 4 clean raids sweep the final
push in under 20 ticks.
If targets conflict, put the exit choice, the fusions and the final push first, and report the rest.

### Mock P round 17: a fight with a middle, a build from setup (loop round 5, 2026-12-19, CRITICS_P16)
Same folder. Calls and reasons in docs/design/raid_breach/CRITICS_P16.md; loop limits in LOOP.md. This round removes as much
as it adds: the rules part of the README should end shorter than it started.
1. **Two-stage fights.**
   - SHAKEN: when a unit's morale falls to half or less it is shaken. It goes to ground at the next junction (it stops there,
     out of the fight: no effect touches it) for `GROUND` ticks or until another shaken unit joins it, then comes on with
     what morale it has. Once per unit. Units that regroup walk on together.
   - One hit never takes more than half of a unit's full morale (`HIT_CAP` 0.5); what is left over spills to the next unit on
     the street. Damage per tick is not a hit.
   - So a board wants an OPENER street and a FINISHER street. Effects that work on shaken units or on groups may replace
     existing capstone or fusion effects where that gives a family a clear role; do not add new numbers on top.
   - The map marks shaken units and the junctions where they went to ground. Nothing predicts where they will.
   - The held-unit and cascade rules stay. Rebalance morale down where fights get too long: more middle, not more length.
2. **The build starts at setup.** Before wave 1, pick 1 of 4 families shown (one per class, from the seed): its step 1 is
   installed. Fusions: a pair unlocks at step 2 + step 1 at half strength, and reaches full strength when both are at step 2
   or more (no second pick).
3. **Riders pay.** Every rider unit routed burns 1 unit as a bonus on top of the raid's total, so a beaten rider moves you
   ahead. The rider still names its units and wave on the offer.
4. **Exit.** LEAVE while short costs one tier less than you stand at (ELITES becomes INTEGRITY LOSS; INTEGRITY LOSS keeps its
   tier at half the integrity). A HARD wave's routs burn 1.5. An arrival costs one tier more than where you stood, as now.
5. **Cut** the barricade and the kept offer with their levers, page parts, node moves, bots and checks. Cut any bench report
   or lever nothing uses any more.
6. **Curve.** Wave 4 (RIVER 4-5) is a real fight; late speed and morale rise in even steps, with no jump just before the exit.
7. **Weak first picks.** HAYWIRE and TERROR: a unit another class holds loses half of DISCIPLINED's resistance, and HAYWIRE
   walks DISCIPLINED back at half length. DELAY, REWIRE, MARK and HAYWIRE step 1 each do something worth about the same as
   CHILL's or AIM's step 1.
8. **Offer text.** One line of present board facts where it matters ("FIXER is locked next wave", "SIEGE halves freezes"), and
   each effect that takes morale says how that compares with the next wave's units ("a PATROL has 12").
Keep comments free of round notes and bench numbers; no "round N" on the page.
Bench time: probe on deals 1-12 with a few bots; run the full tables once on deals 1-24 and once on 25-48 at the end, in the
background, and do not retune after the second.
Targets: 40%+ of waves from wave 4 on reach the inner half of the map without an arrival; under 15% of waves last 12 ticks or
less; finishing needs two streets: boards with every attacker on one street do 15+ points worse than spread ones;
archetypes within 20 points clean, about 50-75%, and within 8 points of the best-offer drafter; counter drops over 20;
every archetype 5+ over spread; random and no-picks under 10%; LOCKDOWN at least 45% for every archetype; no static board
(never relocating) over 50% clean on any map; a fusion live by 50% of the raid in half of archetype raids; weighing riders
beats both refusing all and taking all; each of LEAVE, PLAIN and HARD best at 20%+ of exit pauses, and LEAVE while short
right at 10%+; INTEGRITY LOSS at 15%+ of endings for archetypes.
If targets conflict, put the two-stage fight, the early build and the exit first, and report the rest.

### Mock P round 18: own the streets, act two of the draft (loop round 6, 2026-12-19, CRITICS_P17)
Same folder. Calls and reasons in docs/design/raid_breach/CRITICS_P17.md; loop limits in LOOP.md. Add no system beyond these;
the rules part of the README should not grow.
1. **Street work replaces wreck moves.** At setup and at each pause the player does one street work, outside the 2 relocations:
   BLOCK a street (long for the corp's routes) or BAIT one (short for them: they prefer it). At most 2 works stand at once;
   a third removes the oldest. Nothing ever seals. Burned streets still count longer, but a BAITED street ignores its burned
   length, so a kill street can be kept. Wrecks as a separate thing go. Drawn routes redraw at once, with each route's length
   now and after while placing. The corp's answer is visible: HUNTERs and the HARD wave's entries go for the street that
   routed the most units in the last wave (it reads the fight, never the build).
2. **DUG IN.** An installation that has not moved gains +8% to all its numbers per pause, up to +24% (`DUG`), shown on it.
   Moving resets it. SHIELD and street work do not.
3. **Act two of the draft.** After the first capstone: a family you do not own is offered at step 2 (both steps in one pick),
   and one of the four slots always extends something you own (a next step, a fusion, or a partner family of one you own).
   A fusion also counts as one step of its weaker family, and a fusion's effect changes what happens on the board (who stops,
   turns, joins or follows) rather than only adding morale.
4. **Holding matters.** On a unit another class is holding, one hit may take up to 75% of its full morale (`HELD_CAP`) instead
   of 50%, and a unit shaken while held goes to ground for half as long. This is every class's base hold, upgraded or not.
5. **Fair arrivals.** A shaken unit never runs onto an outpost or the site: it runs back. The drawn routes mark the first
   standing outpost a wave will take on its way. An arrival is judged from the burn at that moment: if the burn needed was
   met earlier in the same wave, the raid ends at INTEGRITY LOSS and the banked prizes are lost.
6. **Surplus burn.** Every 3 units burned past the need raise the next banked prize one rank (INTEL < SALVAGE < CARD PICK <
   BIG SALVAGE < REPAIR < RARE CARD, or the order the VALUE table gives).
7. **Maps and text.** GRID easier and RIVER harder so that no archetype differs by more than 25 points between maps. The rider's
   morale on an offer equals what arrives, HARD included.
Keep comments free of round notes and bench numbers; no "round N" on the page.
Bench time: as in round 17.
Targets: 55%+ of drawn streets repeat from pause to pause for a bot that uses street work; street work is worth 10+ points and
BAIT and BLOCK are each used in a third of raids; a board with no relocations but with street work stays under 50% clean;
removing both installations of any one class costs every plan 10+ points; archetypes within 20 points clean, about 50-75%, and
level with or above "deepen" (within 5); a late pick is worth 8+ points over a random one; counter drops over 20; random and
no-picks under 10%; LOCKDOWN at least 45% for every archetype; LEAVE, PLAIN and HARD each best at 20%+ of exit pauses.
If targets conflict, put street work, the second act and holding first, and report the rest.

## Mock Q: Strike and Fade (`tools/proto_web/raid_mock_strikefade/`) (designer idea 5a, 2026-12-19)
Replaces Mock P as the live direction. Designer: P is "set, forget, pick best option, watch it run". The theme is a cell that must stay
anonymous. This is a small mock to judge feel: about 10 minutes, turn-based, deterministic, no upgrades or draft, no critic loop.
**One sentence:** your maze buys about half the time the evidence needs to burn; hit-and-run tactics must buy the rest, and every loud
move leaves more evidence to burn.
1. **One currency: time.** Evidence starts at 100 and burns at a fixed 4 a turn, never faster. At 0 you vanish clean. The raid ends when
   the first corp squad reaches the site; what is left sets the penalty (the tiers of Mock P). There is no leaving early, no prize, no win.
2. **Map.** An irregular district like Mock I's (river with 2 bridges, merged lots, dead ends, alleys), about 35 junctions. Corp
   squads keep to streets; your cells also use alleys. 3 maps.
3. **Plan: the maze.** Place 6 quiet tricks (a false closure, a jammed traffic light, a false address) before the raid. They redirect
   or slow; nothing seals. They leave no evidence. A straight walk is about 7 turns, a good maze 12-13 of the 25 needed.
4. **Raid: turns.** The corp's next step for every squad is drawn. Then each of your 4 cells takes one order: MOVE (2 streets), STRIKE
   (then fade 1 street), or LIE LOW. Then the corp moves. 5-6 squads, arriving in staggered groups. Undo within a turn.
5. **Strike, then be hunted.** A cell that strikes is HOT for 3 turns. A squad that sees a hot cell (in line along a street, up to 3
   streets) leaves its route and chases. Being chased buys time, so leading squads away is a tactic. Out of sight, the squad
   rejoins by its shortest route from there. A squad that catches a cell IDENTIFIES it: the cell is out, evidence +15.
6. **Strikes, quiet or loud.** Loud does about twice as much and leaves about three times the evidence; the button shows how much.
   GUNNER pins a squad in place. SAPPER sets a car fire that closes a street for some turns. HACKER blacks out the
   streets round a junction: squads there stop and lose sight. FIXER calls one squad away to a junction of your choice. A squad falls
   for the same trick once in full, then at half. No demolition: nothing on the scale of a building.
7. **Squads.** PATROL: plain. TRACER: follows the trail of the last cell that struck near it. DRONE: sees into alleys. RIOT TRUCK:
   drives through false closures and car fires. ANALYST: each strike scene it walks over adds evidence. Two kinds besides
   patrols a raid.
8. **Complications.** Each raid has 2 city events, announced 2 turns ahead (a bridge closes, a second column enters elsewhere, a curfew
   empties the streets and sight doubles).
9. **Three plays.** Before the raid pick 3 of 8 one-use plays (for example: swap two cells, a decoy hot cell, freeze every light for a
   turn, wipe one strike scene). This stands in for campaign growth.
No forecast of the player's side: no "you will make it". The corp's shown intent, turn count and the evidence an order leaves are facts.
**Feel checks (bots, 60 deals):** the maze alone burns 45-55% of the evidence; a one-step greedy player about 70%; a 2-3 turn
look-ahead player ends clean in 50-70% of raids; random orders do worse than lying low; quiet only and loud only are both worse than
mixing by 10+ points; every cell, leading a chase, and both quiet and loud are used in half of good raids; in half of all turns the
best two order sets are close in value but different in kind.

### Mock Q round 2: short, hunted, files (designer 2026-12-19: "Agreed. your option A"; CRITICS_Q1)
Same folder. One more round; **dropped if being hunted is still no danger** (check 1 below). Add no system beyond these.
1. **12-16 turns.** Less evidence, squads on the board from turn 1 and closer, groups arriving by about turn 5. No more than 2 turns in a row with
   nothing to decide for a good player.
2. **A place works once.** The junction or courtyard a cell strikes from is burned: the nearest free squad comes and searches it (a turn
   lost for that squad), and no cell can strike from or hide in it again this raid. So every strike means moving on, and the order in which
   you use your places is the plan.
3. **Being hunted is dangerous.** A courtyard protects only a cell nobody saw enter; a squad that saw it goes in after it the next turn. Lying low
   does not cool a cell inside a squad's sight or beside one. Only breaking the line of sight, a blackout or a Gunner pin shakes a
   hunter. Leading squads away still buys time, as a risk: two hunters can cut a cell off. A bunch of 3 or more sends only half after it.
4. **Evidence is 5 named files,** shown as a row. You choose which one burns; change it any turn. What is left when the corp arrives decides
   the penalty, file by file: ROSTER (an operative is lost), SAFEHOUSES (next netrun at 75% health), SUPPLIERS (more elites), ACCESS KEYS
   (HQ integrity), PLANS (a smaller loss, named on the file). Any file not fully burned counts. A strike's evidence goes into the file now
   burning; a caught cell's goes into ROSTER. The corp shows which file it wants: the first one it finds costs extra, and it changes once a raid.
5. **Four jobs.** GUNNER breaks a hunt (pins hunters). HACKER hides cells (a dark spot cells can cross or cool in). SAPPER changes routes (closes a
   street). FIXER moves squads (calls them away, at most 2 streets and 3 squads). None is a plain "buy a turn".
6. **A trick a squad has seen does nothing to it** the second time, shown on the target. Quiet strikes do not make a squad wary. No loop holds a
   raid for ever.
7. **The maze in two parts.** 4 tricks in planning, 2 held back and placed during the raid, one a turn. A closure also blocks your own cells.
8. **Honest numbers.** Turns to the site include a chase and a call in progress; each target prints what the strike does to it; a call that a
   chase would cancel is marked.
**Checks (60 deals, then 60 deals not tuned on):** (1) switching the hunt off raises the look-ahead bot's clean rate by 15+ points, and it still leads
squads away in half of raids; (2) raids take 12-16 turns, under 20% of turns have no strike, chase, move or trick; (3) maze alone burns 45-55%, look-ahead
clean in 50-70%, greedy 20+ points behind; (4) removing any one cell costs 10+ points, none more than 35; (5) the best file order differs between
deals, and choosing it beats a fixed order; (6) held-back tricks are worth 8+ points over placing all 6 at the start; (7) two best turns close in value
but different in kind on 60%+ of turns.

## Mock R: Wrong Address (`tools/proto_web/raid_mock_wrongaddress/`) (designer picked idea 5b-1, 2026-12-19)
Hidden movement and deduction turned round: the corp is the detective, the player is the one it looks for. A small mock to judge feel,
played side by side with Mock Q: about 10 minutes, turn-based, deterministic, no upgrades or draft, no critic loop.
**One sentence:** the corp knows the district but not the building; you feed it a cover story, and the story must hold together
longer than the evidence takes to burn.
1. **Clock.** Evidence 100 burns 5 a turn, never faster. At 0 you vanish clean. The raid ends when a team searches your building; what is
   left sets the penalty (Mock P's tiers). No leaving early, no prize, no win.
2. **Board.** A top-down district of about 24 buildings on streets. One is yours. Each shows 6 traits as icons, 3 values each at most:
   river bank, height, power draw, roof, use, lit at night. Traits are dealt by seed so several buildings always resemble yours.
3. **Leads.** Each turn the corp follows one lead and shows the next 2: one trait it is about to learn about your hideout. You choose
   what it hears: the TRUTH (free), or a LIE (any other value; leaves evidence). Each choice shows which buildings would
   stay suspects. The suspect list is always drawn on the board: the corp has no hidden knowledge.
4. **The cover story.** Suspects are the buildings that fit every lead heard. While one fits that is not yours, the corp believes you.
5. **Teams.** Two teams drive the streets. With few enough suspects (about 6) each goes to its nearest and searches it for 2 turns. An empty
   building is crossed off. So distance is time: the best wrong address is far away, and your own building can stay listed for a while.
6. **The lie comes apart.** When no suspect is left, the corp knows a lead is false. It throws out the one lead whose removal brings back
   the most suspects (ties: the newest). If that was your lie, the source is burned: it now gives the truth and cannot be faked
   again. If it was a truth, it gets asked again and you answer again. The rule is shown, so good players build lies that make
   the corp doubt a true lead.
7. **One crew move a turn,** on top of the answer. Quiet ones leave little evidence, loud ones more: jam a light (a team loses a turn), an
   anonymous tip (a team goes to a suspect of your choice), dress a building (change one trait of one building, so a new suspect
   appears), move the source (swap the order of the next leads). Loud versions do about twice as much for three times the evidence.
8. **Who gets hit.** Two buildings belong to a RIVAL corp: if a team searches one while at least 3 leads point at it, the corps feud and
   both teams lose several turns (in the campaign the rival takes heat for you). Two are FRIENDS (a clinic, a noodle bar):
   searched, they cost evidence and the campaign their help. The cheapest lie often points at a friend.
9. **Complications.** Two a raid from: an informant (one true lead that cannot be faked, announced 2 turns ahead), an auditor (rechecks the
   oldest lead), a third team, a blackout (one trait unreadable for 4 turns).
10. No forecast of the player's side ("you will make it"). The corp's rules, its list, its routes and each order's evidence are facts and shown.
**Feel checks (bots, 60 deals):** telling only the truth burns 30-40%; one-step greedy about 70%; a look-ahead player ends clean in 50-70% of
raids; random lies do no better than the truth; a fixed habit (always lie, always lie on the first lead, always point at the
farthest building) does worse than look-ahead by 15+ points; truth, lie and every crew move are used in half of good raids; in 60%+ of
turns the best two choices are close in value but different in kind; no run of more than 3 turns where nothing needs deciding; a
raid takes 12-22 turns.

### Mock R round 2: the frame (designer 2026-12-19: "Yes, build it", option A; CRITICS_R1)
Same folder. One more round; **dropped if keeping a story still loses to changing it freely** (check 1). Overrides the rules above where they differ.
**One sentence:** pick the building that takes the fall, and build a case against it that holds together before the corp finds yours.
1. **The frame.** Before turn 1 you pick the building to frame. Every lead the corp believes that fits it adds to its CASE, shown as a meter
   on that building and on the six cards. You may move the frame once, at a cost; leads that also fit the new one carry over.
2. **Two ways out, both clean:** all evidence burned, or the case complete: every trait backed, the corp sure of the frame. Then every team
   storms the wrong address and you are gone. The site is still lost, as always; no other prize, except that a framed rival corp keeps the heat in
   the campaign. A friend can be framed too: easier, because friends look like you, and it costs the campaign their help.
3. **Support.** A lead starts with 1 support. The same answer again adds 1 and is free. Dressing or planting at the frame adds 1. A lead with
   enough support is backed: never doubted again. So an early lie you keep feeding gets stronger than the truth.
4. **The corp remembers.** A different answer about a trait it already heard is a contradiction: evidence, the lead falls back to 0 support, and
   that trait is marked. A second contradiction on it burns the source (it tells the truth from then on).
5. **Doubt.** When nothing fits, the lead with the least support goes (ties: newest), one a turn at most. The next two to fall are always shown, with
   announced events counted in. A thrown-out truth is no free wait: the nearest team searches a building beside yours next.
6. **Searching the frame too early breaks the case:** the teams lose turns in proportion to how many leads fitted it, the leads behind it fall to 1
   support, and the building is crossed off. So keep other suspects alive to draw the teams while the case grows. A near-miss building costs the
   corp little time, a good fit a lot.
7. **Better questions.** The corp picks, from the three shown, the one that best splits its present list. The rule is on the page; you can steer it.
8. **Four crew moves with different jobs:** DRESS (change a trait of a building), PLANT (add support to one lead at the frame), JAM (stop a team), HOLD BACK
   (change which question comes next). No tip. Quiet and loud as before; no move is a plain repeat of another.
9. **12-16 turns.** Faster burn or less evidence at the start, each trait asked about 2-3 times, the end is the case closing or the teams closing in;
   no stretch where only jams are left.
10. The penalty tiers keep their order, worded by size: at the mildest "HQ loses a little integrity". The word "lost" only for an operative.
**Checks (60 deals, then 60 deals not tuned on):** (1) same search depth, a player that keeps its story beats one that flips freely and ignores the case by
15+ clean points, and a bot that never adapts its frame or story does worse than both look-ahead bots; (2) both exits are used: 30-70% of clean raids
each; (3) 12-16 turns, under 15% of turns with nothing to decide; (4) look-ahead clean in 50-70%, greedy 20+ points behind, truth only and random
0-5%; (5) the best frame is not always the nearest look-alike, the farthest building or a rival: no fixed pick comes within 10 points of choosing;
(6) removing any one crew move costs 5+ points, none more than 35; (7) 45%+ of turns have two close best choices of different kinds.

## Done when (each mock)
A full raid plays start to end by mouse with no console errors; a node check script plays it with fixed inputs and
gets the same result twice; a README says how to play in 5 lines.

## Mock S: Slow Burn (`tools/proto_web/raid_mock_slowburn/`) (designer idea, 2026-12-19; replaces Q and R)
Designer: a several-stage Royal Revolt 2 on the real city streets: shape the enemy's path, line it with traps, slow it down, fall back, three times.
It always gets through; the question is how long it takes. "Build it" (2026-12-19) with step-by-step movement, loot, evidence from hacking, and the sacrifice.
**One sentence (shown on screen, and the test of every rule):** they are coming and you can't stop them; bend their route and spring traps, so every
block costs them time while the evidence burns.
1. **One currency: steps.** One step = every unit moves one block = 1 evidence burned. Nothing has health. The raid ends when evidence is 0 (you
   vanish) or the first unit reaches the last exit (what is left hits your HQ). Raids are never won and the site is always lost.
2. **Three stages, three maps, one column.** River, then tunnel and overpass, then alleys and plaza; the last exit is the site. A stage ends when the
   first unit reaches its exit. The column carries on as it is: a unit out of action stays out. The force is 5 units in stage 1 (a scout, four
   troopers), a ram truck joins in stage 2, a commander in stage 3; the joiners are shown from the start.
3. **Plan.** Place up to 4 roadblocks and 4 traps by clicking streets. The force takes the shortest way left and its route redraws at once, with its
   length in steps. A roadblock that would seal the map is refused, with the reason. Foot and truck routes are drawn apart when they differ.
4. **Run, one step at a time.** STEP moves everyone one block; RUN plays on until a unit is in or beside something you can fire. Between steps you may
   fire any number of traps or street features by clicking them. Each unit's next block is drawn. Undo within the planning; none after a step.
5. **The heart: a trap buys only as much time as the first unit it misses.** Units share blocks and pass held ones. So bunch them, then spring.
   Firing when only the scout is there wastes it; waiting too long lets the front walk out.
6. **Five traps.** JAM: one block, nobody enters or leaves for 2 steps (bunches the column). FOAM: its block and the blocks beside it, hold 3 steps.
   FALSE ORDERS: everyone on the block walks back 3 blocks. CAR FIRE: closes a street for 4 steps, they go round. BLACKOUT: 2 blocks round,
   scouts find nothing and everyone moves every second step, for 4 steps.
7. **Street features,** free, on the map, once each: BRIDGE raise (shut 5 steps), OVERPASS drop a container (the street below is shut for the stage;
   a unit right under it is out for good). Passive: TUNNEL: a trap inside covers all of it. PLAZA: a trap covers only its own block. ALLEY: foot only.
8. **Enemies, one trick each.** SCOUT: walks one or two blocks ahead; a trap it ends a step on is found, and gone at the end of the next step unless you fire it.
   RAM TRUCK: smashes a roadblock (2 steps), and the way is then open to all; no alleys. COMMANDER: units within 2 blocks shake off a hold 1 step sooner.
   TROOPER: plain.
9. **The last stretch: burn or loot.** When the front unit is within 5 blocks of the exit, the crew can switch between BURN and LOOT each step. Two prizes
   lie there (3 and 5 steps); an unfinished one is lost with the stage. Prizes help the next stage or are kept for the campaign.
10. **Fall back.** What is left behind is lost, except one unfired trap of your choice.
11. **The corp learns.** The trap type you fired most holds half as long (rounded up) in the next stage. Shown before you plan.
12. **Loans.** Before each stage take one of three bonuses, or none. Each prints its evidence price and how many stages it lasts (six in all).
13. **Sacrifice.** Once a stage, destroy one of three cards drawn from your deck for one huge effect. The card is gone for the campaign; the end screen says so.
14. **Evidence comes from your hacking.** Before the raid pick how the last netruns went: quiet (less evidence), or loud (more evidence, one more prize in hand).
**Show on the map, not in text:** every decision is made on the streets and changes what they look like. A rule is explained the first time it matters,
in one short line. No forecast of the player's result. No people; tokens for units. No killing with traps, nothing on the scale of a building.
**Checks (bots, 60 deals; light, this is a feel test):** empty street about 10-12 steps a stage; roadblocks alone burn 45-55%; a one-step greedy player
70-80%; a look-ahead player ends clean in 50-70%; holding fire to bunch beats firing at first contact by 10+ points; no trap type and no bonus
in over 60% of good raids; a raid is 45-65 steps, with something to decide on at least half of the stops RUN makes.
**Order:** the designer plays it before any critic. One sentence that explains it, or it goes.

## Mock S, version 2 (2026-12-20)
Everything in "Mock S: Slow Burn" stays unless changed here. The sentence and the heart rule are the same. After each change ask: is the goal still plain at a glance?
**Cut:** the corp learning your most used trap; the plaza exception; the HIDDEN TRAPS loan; a card every stage (now one a raid, any stage).
1. **New streets each raid.** From the seed: the order of the three windows, entry and exit of each (any good pair), and 1-3 streets closed for works (drawn as such). A drawn stage is
   kept only if the shortest way is 9-13 blocks, at least two really different ways exist, and at least one street feature can matter. The map may be mirrored or turned on screen.
2. **Less walking.** The column starts 2-4 blocks in. RUN goes on until one of these, and says which, at the spot: a unit comes into a trap's reach (again when the number caught goes up);
   the leader stands next to something a car fire, jam, bridge or container could shut; last chance before a unit leaves a trap's reach or the scout cuts it; the last stretch begins.
   It never stops twice for the same thing. STEP stays.
3. **Enemies, each changes one decision.** Own shape, own drawn way when it differs, one line of rule, and small marks on the traps that do nothing or extra to it. No hidden exceptions.
   - SCOUT (a clock): as now.
   - RAM TRUCK (changes where you block): smashes a roadblock in 2 steps and opens it for all; no alleys. Too heavy for FALSE ORDERS. FOAM holds it twice as long.
   - BIKE (changes what you save): comes last, moves 2 blocks a step and passes everyone. JAM and FOAM throw it: held twice as long.
   - COMMANDER (changes the order you spring in): while it is free, units within 2 blocks shake off any hold after 1 step and cannot be sent back. Hold the commander and nobody hears it.
   - TROOPER: plain.
   Raid 1 has the truck or the bike, from stage 2. Raid 2 both. Raid 3 adds the commander. Raid 4 doubles one of them. Which and when comes from the seed, and is shown before you plan.
4. **Power: what you bring.** Three kinds, all from the campaign; every one is visible on the map when it acts.
   - **Trap ranks** (weapons), II for each trap, a change in what it does: JAM also covers the corners beside it; FOAM stays: the next unit to walk in is held too; FALSE ORDERS sends them 5
     back; CAR FIRE also sends the one at its edge 2 back; BLACKOUT hides for the whole stage and slows 2 steps longer.
   - **Crew** (operatives), one skill each: one more roadblock; move one roadblock during the raid, once a stage; one sprung trap is ready again, once a stage; packs loot twice as fast.
   - **Gear** (implants), links between traps, this is where builds come from: a trap that catches 4 or more holds 2 longer; a trap that catches exactly one holds twice as long; a trap
     sprung within 2 steps of the last works 1 longer; every unit sent back through a shut or burning corner's edge loses 1 more; 3 extra evidence burns when a trap catches 3 or more.
   Numbers and wording are the builder's; cut any that cannot be said in one line. Broken combinations are welcome.
   After each raid pick 1 of 3, plus one more pick for every PRIZE packed (that is what a prize is). Between stages the loans stay, offered with the dealt traps in view.
5. **Four raids in a row.** More evidence and more enemies by raid number only; never by the player's build. The burn gear keeps raids from growing long. Evidence left hurts the HQ: shown as one
   HQ bar over the four raids, no game over. Start menu: "New campaign", or "Jump to raid 3" with the picks you would have had, chosen in a row. The end shows your kit and each raid's result.
**Checks (bots, 60 deals a raid number):** no copied plan is possible (200 seeds, count different openings); steps a raid 45-70 in every raid; RUN stops 12-20, under a quarter with nothing worth doing;
strong player clean 50-70% in raid 1 and in raid 4 with sensible picks; raid 4 with no picks under 15%; at least three different builds (one per kind of gear) 50%+ in raid 4; a player who treats
truck, bike or commander as a trooper burns 8+ points less; no trap, pick or loan in over 60% of clean raids; springing at the right moment 10+ points over first contact.
**Order:** the designer plays it before any critic.
