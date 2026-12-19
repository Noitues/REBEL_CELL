// Mock P round 14 (loop round 2, 2026-12-18, CRITICS_P13): THE EXIT LADDER (from the halfway pause on every pause offers LEAVE at the tier you stand at, or HOLD the next wave for its prize; a unit at the site then costs one tier worse than leaving would have, and the prizes); fairer gunners (AIM reach +1, flatter slope, a hold counts only from a class with an upgrade); SHIELD (a relocation keeps one installation of the locked class on); riders by the offer's own axis, outside the unit total; a choice of two effects at every capstone; visible first steps; tougher outpost spawns.
// Mock P round 13 (designer 2026-12-18, CRITICS_P12 answers 1-5 A): BURNED STREETS (a street where a corp unit routs counts as longer for the corp's routing from the next wave); THE EXIT AND THE PRIZE (the needed burn opens the exit at the next pause: LEAVE CLEAN, or HOLD ONE MORE WAVE for a named prize with a fixed tier at risk; a pick alone never finishes a raid); RIDERS (about half of the strong offers add a named corp unit to a named later wave); LOCKDOWN shows its next locks; AIM's crit chance on a unit nobody holds tops out at AIM_FREE_CRIT; Undo never refunds a Reroll.
// Mock P round 11 (designer 2026-12-17, CRITICS_P10 answers): BURN ON DEPTH (the four burn families and Pyre are gone; every family's step 2 cuts the burn needed by DEPTH_CUT.step2 and its capstone by DEPTH_CUT.cap more; FORENSICS trims them); a hunter counts only when routed; outpost takers rejoin the final push at their outpost; COMMANDER MIXES (each commander's waves lean on two counter kinds, fixed per commander); held units lose a little morale (HELD_MORALE).
// Mock P round 10e (designer 2026-12-17: "Raids should be punishing, but I guess forcing a choice is not a choice."): every board has a base cut (BURN_BASE_CUT 0.15: no burn picks = 85% needed; FORENSICS trims only the upgrade cuts); burn family steps flatter (a small first step, bigger later steps).
// Mock P round 10c (designer 2026-12-17): "maybe we alter burn to be based on enemy morale. 100 percent is deter all enemies. Upgrades help to reduce the number needed to repel." No time burn: the BURN meter rises only when a corp unit routs (1 / every unit of the raid, known at raid start); BURN_TARGET (1.0 = every unit) minus the burn cuts ("-X% burn needed", FORENSICS trims them) is the share needed; a CLEAN EXIT the moment it is reached; an arrival or the last wave ending short sets the tier from the share still needed.
// Mock P round 10 (designer 2026-12-17): "We should just let each wave fully play out (either return to base due to morale loss or reach the target/outpost), and only pause between." A wave runs until every unit of it has routed home (it walks back to its entry and leaves for good; no rally), taken an outpost (then leaves) or reached the site (the raid ends; the unburned share sets the tier); the next wave starts after the pause. No base signs (SIGNAL gives them). The OFFER POOL replaces the deepen offer. TOWER HUNTERS join the wave rules.
// Mock P round 9 (designer 2026-12-17): every effect only adds to a number, multiplies a number or adds an effect; walls are gone (the SAPPER lays TRAPS that freeze the first unit to cross, then re-arm); signs are the maze (only the NAV itself ignores them); outposts are nearer the site than any entry and spawn a growing share of later squads; depth beats breadth (rising stack steps, raised caps, DOCTRINES for breadth); OUTCOME TIERS replace winning (raids are never won: you leave clean or pay); HEAT 1-4 scales the corp.
// Mock P round 6: build axes, morale, priced pieces. Built on round 5 (Class Installations): four operative CLASSES (GUNNER, SAPPER, HACKER, FIXER) placed freely on rooftops; corp squads walk a seeded district to the site; ONE win: the BURN of all the evidence finishes before any corp unit reaches the site.
// Round 6: every upgrade family belongs to one of six AXES (MISDIRECT, SLOW, BLOCK, STOP, BREAK, BURN; FIXER also has SUPPORT families). Corp units have MORALE: at 0 a unit ROUTS (walks back toward its entry until it rallies, then comes again; never removed); the HACKER's HAYWIRE triggers the same walk-back directly.
// Every effect is built from one small shared set of PIECES (STOP, CHAIN, MORALE, OVER, CRIT, REVERSE, SLOW, LINGER, AREA, FREEZE, COUNT, SIGN, VULN, RATE, BURN); each piece has a hidden unit price (LEVERS.PRICE) and an upgrade's internal price is the sum of its pieces (price.js; bal.js --price re-measures them in ticks bought).
// The HACKER's spoof is now a maze piece: false SIGNS placed on junctions during a pause. Corp counters (NAV, SPRINTER, SWEEPER, HARDENED, DISCIPLINED, FORENSICS) fill squads by seeded WAVE CONSTRUCTION RULES, never by reading the build.
// Pure deterministic sim (no DOM, no Math.random; a seeded hash for every draw; ties by id). UMD: node (require) and the page (global RG). Every tuning number is in LEVERS.
(function (root) {
  'use strict';
  var LEVERS = {
    EVIDENCE: 10,        // integrity scale: integrity lost = the share still needed x EVIDENCE (rounded up)
    // round 10c EVIDENCE BURN by routs (designer 2026-12-17: "maybe we alter burn to be based on enemy morale. 100 percent is deter all enemies. Upgrades help to reduce the number needed to repel."): no time burn. The BURN meter rises only when a corp unit routs (morale 0): each adds 1 / (every real unit of the raid, known at raid start from the wave rules). A CLEAN EXIT the moment the deterred share reaches the share needed.
    BURN_TARGET: 1.0,   // the share of the raid's units to rout at base (1.0 = every unit). Round 11: the base cut and the depth cuts (DEPTH_CUT: every family's step 2 and capstone) lower it ("-X% burn needed")
    BURN_BASE_CUT: 0.1, /* round 14: 0.04 -> 0.1 (tougher counters, flatter waves) */ /* round 12: 0.08 -> 0.04 (the early waves' easy routs and the real-pool archetypes: at 0.08 random ran 10% and 51-63% of clean exits came before the last wave) */ /* round 11b: 0.15 -> 0.08 (with BURN_MIN 0.5 and the 6 / 9% depth cuts archetypes ran 81-86% clean, 51-61% of it before the last wave; 0.08 = 92% with no picks, two capped families 62%) */ // round 10e (designer 2026-12-17 "forcing a choice isn't a choice"): every board starts with this cut to the share needed (a board with no burn picks needs BURN_TARGET - the cut); FORENSICS never trims it (it trims only the upgrade cuts)
    BURN_MIN: 0.5,      // the share needed never drops under this (round 10d: 0.4 -> 0.5; round 11: 0.5 -> 0.65: with the burn on depth an archetype holds four cuts (-40%); at 0.5 archetypes ran 76-94% clean, most of it before the last wave, and the counters barely bit; round 11b designer 1A: 0.65 -> 0.5 with smaller depth cuts so two deep families both count)
    RATE: 6.5,           // street length a unit walks per tick at speed 1
    LAYOUTS: { // round 10: each wave plays out fully (no wave ticks: the next wave starts after the pause). Waves per layout = the curves' length (RIVER 10, GRID 8, PLAZA 7). Per wave: units per squad (n), morale multiplier (morale), flat morale armor per hit (armor), speed multiplier (speed). Fixed per layout, never reads the build.
      // round 14: flatter from the halfway pause on (the risk of a held wave climbs wave by wave instead of sitting in the final push, so every rung of the exit ladder is a real question)
      RIVER: { n: [1, 1, 2, 2, 2, 4, 5, 5, 4, 4], morale: [0.3, 0.34, 0.38, 0.43, 0.55, 1.1, 1.02, 1.08, 1.25, 1.3], armor: [0, 0, 0, 0, 0.1, 0.25, 0.3, 0.35, 0.4, 0.45], speed: [0.45, 0.5, 0.52, 0.55, 0.6, 0.86, 0.86, 0.87, 0.88, 0.9] },
      GRID: { n: [1, 1, 2, 2, 4, 5, 4, 4], morale: [0.3, 0.35, 0.4, 0.5, 1.0, 0.97, 1.12, 1.2], armor: [0, 0, 0, 0.1, 0.25, 0.3, 0.35, 0.45], speed: [0.45, 0.5, 0.53, 0.6, 0.82, 0.84, 0.86, 0.88] },
      PLAZA: { n: [1, 1, 2, 2, 4, 5, 3], morale: [0.3, 0.36, 0.43, 0.55, 0.9, 0.92, 1.05], armor: [0, 0, 0.1, 0.2, 0.3, 0.35, 0.45], speed: [0.45, 0.5, 0.56, 0.64, 0.8, 0.82, 0.86] }
    },
    ROUT_SPEED: 1.5,     // round 10: a routed unit walks home to its entry at this multiple of its speed (slows do not hold it), then leaves the map for good (no rally)
    // round 10 TOWER HUNTERS (the wave rules' pool; never read the build): from squad `from` (0-based), every `every` squads, n units of the squad (never its majority) are HUNTERs: a hunter walks toward the nearest working installation instead of the site; on reaching a junction of its rooftop it switches that installation off for the rest of the wave and `waves` more waves, then leaves
    HUNTER: { from: 2, every: 2, n: 1, waves: 2 },
    // round 10: the guaranteed capstone (default off): at the halfway pause and / or the last pause one offer is the CAPSTONE of the held family nearest it (taking it fills the family to CAP_AT picks)
    CAP_GUARANTEE: { half: false, last: false },
    // ---- round 8: OUTPOSTS (on / off). Fixed junctions per layout between the entries and the site; a real corp unit walking toward the site that reaches one TAKES it (and keeps walking). From the next wave, share of each squad (rounded; none in a squad under minN) spawns at a taken outpost (taken outposts in turn, node order). Never reads the build.
    // round 9: every outpost is nearer the site than any entry (check.js); only the entries and TAKEN outposts spawn; wave i (0-based) sends round(n x min(shareMax, share + shareStep x i)) of a squad of minN or more out of the taken outposts (a larger share of each later squad)
    OUTPOST: { on: true, nodes: { RIVER: [16, 23, 28], GRID: [10, 17, 25], PLAZA: [16, 19] }, share: 0.2, shareStep: 0.06, shareMax: 0.6, minN: 2 },
    // round 9: HEAT 1-4 (one raid per heat step in a campaign) scales the corp curve: squad size, morale, speed (multipliers by heat - 1). The bench reference is HEAT 2.
    HEAT: 2, HEAT_X: { n: [0.75, 1, 1.25, 1.5], morale: [0.85, 1, 1.15, 1.3], speed: [0.95, 1, 1.05, 1.1] },
    // round 9: OUTCOME TIERS (raids are never won). When the first corp unit reaches the site, the share still needed (round 10c) sets the tier; penalties stack downward. 0 = CLEAN EXIT. Integrity loss = the unburned evidence at every tier.
    TIERS: [{ at: 0.75, key: 'OPERATIVE', text: 'an operative is lost' }, { at: 0.5, key: 'HEALTH', text: 'the next netrun starts at 75% health' }, { at: 0.25, key: 'ELITES', text: 'the next netrun has more elites' }, { at: 0, key: 'INTEGRITY', text: 'HQ integrity loss' }],
    // ---- wave construction rules (never read the build): heat and difficulty scale the counter share and the morale; from squad FROM_SQUAD on every squad mixes at least MIN_TYPES kinds; one counter kind is the squad's majority, rotating by a seeded order (MAJORITY forces one: the bench only)
    WAVE: { heat: 1, difficulty: 0.255, /* round 14: 0.38 -> 0.255 (the flatter waves, the tougher counters) */ /* round 13: 0.45 -> 0.38 (burned streets and playing the bar's wave out cost every build ~10 points) */ /* round 10d: 0.5 -> 0.45 */ /* round 10c: 0.6 -> 0.5 (a clean exit now needs the whole raid held) */ /* round 10: 1.45 -> 0.6 (waves play out; the curve is in LAYOUTS) */ minTypes: 2, fromSquad: 2, counterFrom: 1, majShare: 0.4, otherShare: 0.1, majority: null, forcedShare: 0.6 }, // forcedShare: the majority share when MAJORITY is forced (the bench's "counter is the squad majority")
    UNIT: { PATROL: 10, NAV: 28, /* round 14: 18 -> 28, SPRINTER 15.5 -> 24, SWEEPER 13 -> 21, HARDENED 12.5 -> 18.5: each counter bites its build by 20+ again (the archetypes carry two classes of holds) */ /* round 12b: NAV 15 -> 18, SPRINTER 11 -> 14, DISCIPLINED 10 -> 11 (designer 2 A / 3 A: SPRINTER and DISCIPLINED bite Glacier and Terror by more than 20; NAV keeps Labyrinth's drop over 20 once DELAY lays more detour traps) */ /* round 12: 13 -> 15, SWEEPER 12 -> 13, SPRINTER 9 -> 11, DISCIPLINED 11 -> 10 (with DISC_ARMOR 0.8): the real-pool archetypes are less pure, so each counter has to bite harder */ /* round 11b: 10 -> 13 (Labyrinth vs NAV dropped only 2 with the lower bar: misdirection buys time, the routs come from its traps and gunners, so the NAV also has to take longer to rout) */ SPRINTER: 24, /* round 13: 14 -> 15.5 with the slow fields' OVER 0.08 -> 0.1 */ SWEEPER: 21, HARDENED: 18.5, /* round 13: 11 -> 12.5 (Stasis vs HARDENED dropped 16) */ DISCIPLINED: 12, /* round 13: 11 -> 12 */ FORENSICS: 9, HUNTER: 8 }, // base morale per unit kind (times the layout's and commander's morale multipliers)
    SPRINT_RES: 0.05,    /* round 12: 0.15 -> 0.05 */    // SPRINTER: slows (and, round 10c, the morale CHILL / VIRUS take with them) bite this share as hard
    HARD_IMMUNE: 24,     // HARDENED: immune to stops for this many ticks counted from the START of its first stop (round 10 fix: a long stop no longer covers the whole window), and again from each later stop it takes
    DISC_ARMOR: 0.8, /* round 12: 0.7 -> 0.8 (base morale 11 -> 10) */ /* round 10c: 0.5 -> 0.6; round 10d: 0.75; round 11: 0.7 (LOCKDOWN leans on DISCIPLINED: greedy 31% under it at 0.75) */     // DISCIPLINED: share of morale damage it ignores (round 10: 0.9 -> 0.6, now that a rout is the way a unit leaves the map); it cannot be walked back directly (HAYWIRE)
    FORENSICS_CUT: 0.6, /* round 10e: 0.2 -> 0.6 (the base cut is never trimmed: 0.2 left Pyre unhurt, -4 vs FORENSICS; with the flatter burn steps 0.5 measured an 18-point drop, 0.6 with FORENSICS_MIN 0.1 a 32-point drop) */ /* round 10c: 0.3 -> 0.2 per unit; it counts every FORENSICS not routed (0.1 measured a 6-point counter drop) */  // FORENSICS: each one not routed (on the map, or gone unrouted) cuts the burn cuts (the -X% burn needed) by this share: x (1 - 0.2 per FORENSICS) (designer 2026-12-17; round 10c)
    FORENSICS_MIN: 0.1,  // round 10e: 0.2 -> 0.1. The FORENSICS cut never takes the burn cuts below this share
    REV_MAX: 9,          // a walk-back (HAYWIRE) never lasts more than this many ticks
    REV_GRACE: 3,        // after a direct walk-back (HAYWIRE) ends the unit walks this many ticks before it can be walked back again
    SLOW_FLOOR: 0.2,     // slows never take a unit under this share of its speed (round 9: 0.3 -> 0.2, caps raised)
    SLOW_STACK: 0.15,    // slows do not multiply: the strongest slow on a unit counts in full, every other source adds this share of its depth (stacking lengthens a slow through LINGER, it barely deepens it)
    STOP_MAX: 16,        // stop ticks on one unit never pile above this (round 9: 12 -> 16, caps raised and enforced; stat text shows the capped value)
    STOP_GRACE: 0,       // every unit walks this many ticks after a stop ends before it can be stopped again (HARDENED: HARD_IMMUNE)
    STOP_STREET: 12,     // > 0: no unit takes more than this many stop ticks on one street (the budget resets on its next street): the no-endless-stop-lock rule. 0 = off
    ENTRIES_PER: 2,
    STACK_CURVE: [0.3, 1.8, 7, 12.5, 18.5], /* round 14: [.., 1.6, 6] -> [.., 1.8, 7] (depth beats a scatter by 5+ with the flatter waves) */ /* round 12b: the capstone step 5 -> 6 (entries 4-5 are past FAM_CAP 3 and unused; raised to keep the steps growing) (deep builds +4-7 points over spread; every archetype beats spread by 5+, lower integrity loss) */ /* round 10d: [0.4, 1.6, 4, 8] -> [0.3, 1.6, 5, 9] (depth over breadth; FAM_CAP 3 reads the first three) */ // same-family stack on one class: effective strength = the picks' average strength x this for 1..5 picks. Round 9: rising steps (+1.2, +2.4, +4, +6): a later pick of a family is worth more than the first, so depth beats breadth
    STR_MAX: 45, FAM_CAP: 3, CAP_AT: 3, // effective strength cap; picks of one family on one class (FAM_CAP, never offered past it), the CAP_AT-th is the CAPSTONE. Round 10: the offer pool runs a family "up to its capstone" (FAM_CAP 5 -> 3 = CAP_AT)
    DOCTRINE: { STOP: 0.5, BREAK: 0.75, SLOW: 0.5, /* round 14: halved (a scatter holds one in every raid) */ /* round 11: no BURN doctrine (no burn families) */ TRAP: 1, MISDIRECT: 1, SUPPORT: 0.1 }, // round 9 (breadth capstone): holding a family in all 4 classes unlocks the DOCTRINE of the axis with the most picks (ties by AXES order): STOP +1 tick on every stop, BREAK +1.5 morale on every hit, SLOW +10% on every slow, BURN -4% burn needed (round 10c), TRAP +1 trap per SAPPER, MISDIRECT +1 sign per HACKER, SUPPORT allies act x1.1 as fast
    STR: { C: 1, U: 2, R: 3 },
    // ---- the classes' base actions (pieces before any upgrade)
    GUN_PIN: 1, GUN_MORALE: 3, GUN_CD: 3, // round 10: pin 2 -> 1 (waves play out: shorter stalls, shorter waves)  // GUNNER: every GUN_CD ticks it fires at the unit nearest the site on its streets: a pin of GUN_PIN ticks and GUN_MORALE morale
    TRAP_N: 2, /* round 14: 1 -> 2 (Trapper trailed) */ TRAP_FREEZE: 3, TRAP_CD: 6, TRAP_AT: 0.5, FREEZE_MAX: 16, // round 9 SAPPER: TRAP_N traps on streets round its rooftop (aimed, else the busiest); the first real unit to cross the middle (TRAP_AT) of a trapped street is FROZEN TRAP_FREEZE ticks, then the trap re-arms after TRAP_CD ticks. Traps re-arm at every pause. A freeze never passes FREEZE_MAX; the street stop budget still holds (nothing stops a unit for good)
    TRAP_MORALE: 2, HACK_MORALE: 1.5, // round 10: a trap freeze and a base jam also hit morale (+N morale damage): every class can rout, since a wave plays out until its units rout home
    SWEEP: true,                            // round 9 SWEEPER (the TRAP counter): it sets traps off without being frozen
    HACK_JAM: 3, HACK_CD: 6, /* round 10: jam 5 every 4 -> 3 every 6 */ SIGN_N: 0, /* round 10 (designer 2B): no base signs; SIGNAL picks give them */ SIGN_REACH: 1, SIGN_ADD_MAX: 8, SIGN_SITE_GAP: 0, // HACKER: jams the unit nearest the site on its streets for HACK_JAM ticks every HACK_CD; places SIGN_N false signs on junctions within SIGN_REACH streets of its rooftop; SIGNAL adds at most SIGN_ADD_MAX signs per HACKER. Round 9: signs may stand next to the site (SIGN_SITE_GAP 0), never on the final push's spawn junctions (its entries and the outposts)
    FIX_SLOW: 0.2, // FIXER: slows units on its streets by FIX_SLOW (round 10d: no FIXER base cut; only upgrades lower the burn needed)
    // ---- upgrade families as pieces: amount at effective strength x = a + b * x (+ c * x * x when a third number is given) (integer pieces CHAIN, COUNT, SIGN, AREA are floored, and at least 1 from strength 1); cd = cooldown in ticks.
    // Round 9: every piece only ADDS to a number or MULTIPLIES one (no per-unit, per-wall or per-condition formulas). Units: STOP / FREEZE / REVERSE / LINGER ticks, MORALE points, OVER morale per tick, CRIT chance in 10%, SLOW / VULN / RATE in 10%, COUNT traps, SIGN signs, BURN -1% burn needed (round 10c burn: a cut to the share of the raid's units that must rout)
    FAM: { // round 9: small first-pick intercepts, steeper slopes: with the rising STACK_CURVE a later pick of a family is worth more than the first
      'FOLLOW-UP': { STOP: [0.5, 0.15], CHAIN: [0, 0.35], MORALE: [0.35, 0.17], cd: 2 }, // round 11: MORALE [0.4, 0.2] -> [0.35, 0.17] (Stasis led once held units lose morale); round 10e: MORALE [0.3, 0.14] -> [0.4, 0.2] (Stasis was the weakest build with the forced burn pick gone); round 10c: MORALE = morale each of its stops also takes (a stalled unit loses heart: the burn needs routs)
      HOT: { OVER: [0.3, 0.13] /* round 14: [0, 0.12] -> [0.3, 0.13]: a first pick shows (the base shot is 1 a tick) */ },
      AIM: { MORALE: [0.35, 0.36], /* round 14: [0.5, 0.85] -> [0.35, 0.36] (the spec asked for a slope about 25% lower; AIM-first still led by over 8 there) and reach 2 -> 1 (+CAP.AIM_AREA at the capstone) */ /* round 13: slope 1.0 -> 0.85 (Terror led by 19; critic c1: AIM pairs with everything) */ CRIT: [0, 0.8], AREA: [1, 0], cd: 2 },
      DELAY: { COUNT: [2, 1.4] /* round 14: 0.5 -> 1.4 */ }, /* round 12b: [1, 0.3] -> [2, 0.5] (Labyrinth: signs are capped and fixed, so its detour traps carry the build; +3 points) */ // round 10d: [1, 0.4] -> [1, 0.3] (the MISDIRECT build leans on its signs, so NAV counters it)
      BLAST: { FREEZE: [0, 2.5], COUNT: [0, 1.1], MORALE: [0, 1] /* round 14: 0.3 -> 1 */ }, // round 11: MORALE [0, 0.4] -> [0, 0.3] (Trapper led at 76%); round 10d: MORALE = morale each trap freeze also takes (traps rout too: only routs burn)
      VIRUS: { SLOW: [0.7, 1.15, 0.03] /* round 14: 0.2 -> 0.7: a first pick shows */, LINGER: [0, 2.2], AREA: [1, 0.3], OVER: [0, 0.125] }, /* round 13: 0.08 -> 0.1 (Glacier trailed, near spread) */ /* round 12b: OVER 0.065 -> 0.08 (Glacier: the slow fields' morale, which a SPRINTER takes at SPRINT_RES) */ // round 10e: OVER 0.075 -> 0.065 (Glacier led the archetypes with the base cut); round 10c: OVER = morale per tick on the units its field slows
      SIGNAL: { SIGN: [2, 0.5], /* round 12: SIGN is per pick (signs build up), [1, 0.25] -> [2, 0.5]: C 2, U 3, R 3 */ AREA: [1, 0.3], STOP: [1, 1], MORALE: [4, 1.3] /* round 14: [2.5, 1.2] (Labyrinth trailed) */ }, /* round 10d MORALE [1.2, 0.7] -> [2, 1]; round 11 [2.5, 1.2] (Labyrinth was the weakest build, 4 over rarity-only) */ // STOP = jam ticks on a unit that takes one of its signs (lost signal); round 10c: MORALE = morale it loses there (the burn needs routs)
      JAM: { STOP: [0.5, 0.15], CHAIN: [0, 0.35], MORALE: [0.35, 0.17], cd: 2 }, // round 11: [0.35, 0.17] (Stasis); round 10e: MORALE [0.3, 0.14] -> [0.4, 0.2] (Stasis); round 10c: MORALE per jam
      HAYWIRE: { REVERSE: [0.9, 0.6], /* round 14: [0, 0.5]: a first pick walked nobody back */ CHAIN: [0, 0.35], cd: 4 },
      CHILL: { SLOW: [0.7, 1.15, 0.03] /* round 14: as VIRUS */, AREA: [1, 0.4], LINGER: [0, 1.6], OVER: [0, 0.125] }, /* round 13: 0.08 -> 0.1 (Glacier trailed, near spread) */ /* round 12b: OVER 0.065 -> 0.08 (as VIRUS) */ // round 10e: OVER 0.075 -> 0.065 (Glacier); round 10c: OVER per tick on the units it slows
      MARK: { VULN: [0.9, 0.55], /* round 14 */ AREA: [0, 0.3] },
      REWIRE: { RATE: [1, 1.3], /* round 14 */ AREA: [0, 0.3] }
    },
    // ---- capstones (the CAP_AT-th pick of a family adds one effect to the class's base action): their numbers
    CAP: { HOT_OVER: 1.4, HOT_T: 3, AIM_CRIT: 2, VIRUS_T: 6, SIGNAL_STOP: 6 /* round 14: 4 -> 6 */, HAY_REV: 3, REWIRE_REARM: 3, MARK_AREA: 1, CHILL_AREA: 1, AIM_AREA: 1 /* round 14: AIM's reach +1 more at its capstone, whichever effect */ },
    // round 14: the numbers of each family's SECOND capstone effect (the pick chooses one of the two; both carry DEPTH_CUT.cap)
    CAP2: { FU_PIN: 2, HOT_AREA: 1, AIM_SHOTS: 1, DELAY_MORALE: 3, BLAST_REARM: 2, VIRUS_OVER: 1.5, SIGNAL_MORALE: 6, JAM_MORALE: 2, HAY_MORALE: 1.5, CHILL_LINGER: 4, MARK_VULN: 2.5, REWIRE_RATE: 3 }, /* round 11: the four burn capstones are gone with their families */
    // ---- round 11 BURN ON DEPTH (designer 2026-12-17, answer 1 A): every family's step 2 adds -step2 burn needed and its capstone (step CAP_AT) -cap more, on top of its own effect; FORENSICS trims these (never the base cut)
    DEPTH_CUT: { step2: 0.06, cap: 0.09 },   // round 11b (designer 1A): 0.08 / 0.12 -> 0.06 / 0.09 with BURN_MIN 0.5, so a second deep family still lowers the bar
    // ---- round 11 COMMANDER MIXES (designer answer 4 A: "just tie it to the commander ... Let it have a favored mix"): each commander's waves lean on two counter kinds (fixed per commander, never the build): a squad's majority is one of them with chance lean
    CMD_MIX: { LOCKDOWN: ['HARDENED', 'DISCIPLINED'], DECOY: ['NAV', 'FORENSICS'], OVERWATCH: ['SPRINTER', 'NAV'], SIEGE: ['SWEEPER', 'SPRINTER'], NONE: [] }, CMD_LEAN: 0.85, CMD_SHARE: 0.6, /* round 11 measured: lean 0.7 / share 0.4 left NAV, SPRINTER and SWEEPER commanders within noise of the others */ // CMD_SHARE: the majority share of a squad led by a favored kind (WAVE.majShare otherwise)
    // ---- round 11 HELD MORALE (designer answer 5 A: "make it very low. We prefer synergy to pair with an attacker"): a unit stopped (pin, jam, freeze) or slowed loses this much morale per tick held (no armor, no doctrine; a SPRINTER slowed loses SPRINT_RES of it; DISCIPLINED ignores its share)
    HELD_MORALE: 0.05,
    // ---- round 12 (designer 2026-12-18, DECISIONS "Mock P round 11b sheet (CRITICS_P11): designer answers": 1-6 A and idea a) ----
    SYNERGY_CAPS: ['AIM', 'HOT'], // 1 A synergy capstones: these gunner capstones give their bonus only on a unit another class is holding (stopped or slowed by another class, frozen by a trap, or it took a false sign this wave)
    MOVES_PER_PAUSE: 2,  // 2 A committed placement: place freely at setup; each pause relocates at most this many installations (the page counts them down)
    EARLY: { waves: 3, n: [3, 3, 3], morale: [0.12, 0.15, 0.18], hunters: false, lock: false }, /* lock false = LOCKDOWN locks no class before wave 4 (a class offline in wave 2 or 3 left the other stoppers unable to cover a 2-3 unit squad); */ /* round 12b (designer 4 A: early units weaker, a wave 1-3 leak still sets every penalty): hunters false = no HUNTER in waves 1-3 (the wave 3 hunter spawned beside the GUNNER it switched off and the early squad walked in: most early leaks once the bots stopped undoing their own moves); later hunters keep their cadence (HUNTER.from 3 shifted every hunter a wave later and measured Labyrinth / Glacier counter drops 0 / 2) */ /* measured: n [3, 3, 4] gave ~8 free routs a raid, random 10%, early losses 20% of greedy's and the counter drops 0-19 */ // 5 A: waves 1-3 bring more, weaker units (squad size before HEAT, and the morale multiplier, replace the layout's curve there)
    SIGN_CAP: 6,         // 6 A persistent signs: signs stay between pauses and build up: each SIGNAL pick adds its SIGN piece (at the pick's own strength) to every HACKER's signs to place, at most SIGN_CAP; a NAV strips the signs it passes (gone for the raid)
    CASCADE_MORALE: 1.5, // idea a ROUT CASCADE: a routed unit walking home takes this morale from each corp unit it passes on its street (once per pair; no armor; DISCIPLINED immune); a unit it routs walks home too
    // ---- round 13 (designer 2026-12-18, DECISIONS "Mock P round 12b sheet (CRITICS_P12)") ----
    BURNED: { len: 8, cap: 24, fade: 0 }, /* len 14 / cap 42 measured: greedy -9, entrance camping only 3 points below greedy (early routs push the routes onto uncovered streets); 8 / 24 keeps the fixed-board loss and hurts camping more */ // 1 A burned streets: each real corp unit that routs on a street adds `len` to the length the corp's routing counts for it from the next wave, at most `cap`; a street nobody routed on in a wave loses `fade`. Walking speed is unchanged (only the choice of road). len 0 = off. It reads where routs happened, never the build
    // round 14 THE EXIT LADDER: from the pause after EXIT_FROM of the waves (rounded up) every pause offers LEAVE (the tier of the share still to go right now; the bar met = clean) or HOLD the next wave. A unit at the site in a held wave costs one tier more than LEAVE would have: the share still to go at that LEAVE + ARRIVE_STEP (one tier's width), or ARRIVE_CLEAN (the mildest tier) when LEAVE was clean; the banked prizes are lost
    EXIT_FROM: 0.5, ARRIVE_STEP: 0.25, ARRIVE_CLEAN: 0.2,
    // round 14: what an ending is worth, for the bench and the bots only (never shown as a forecast): minus `integrity` per point lost, minus the tier's cost, plus the kept prizes' values (PRIZES)
    VALUE: { integrity: 1, tier: { CLEAN: 0, INTEGRITY: 3, ELITES: 5, HEALTH: 7, OPERATIVE: 12 } },
    SHIELD_COST: 1,      // round 14 LOCKDOWN: relocations one SHIELD costs (at a pause, one installation of the locked class stays on for the next wave; at most one a wave)
    HELD_NEEDS_STEP: 1,  // round 14: a class's hold (stop, freeze, slow, sign) counts for AIM and HOT only when it has at least this many upgrade picks (0 = the base kits count)
    OUTPOST_MORALE: 1.2, // round 14: a unit that enters at a taken outpost has this multiple of its morale
    PRIZES: [            // the prize of a held wave, by the waves after it (0 = the final push): a later wave's prize is better; value = its bench worth
      { key: 'RARE CARD', text: 'a rare card for an operative', value: 5 }, { key: 'CARD PICK', text: 'a card pick (1 of 3) for an operative', value: 3 }, { key: 'INTEL', text: 'intel: the next street shown in full', value: 2 }, { key: 'SALVAGE', text: 'salvage: 40 credits', value: 1 } ],
    RIDER: { share: 0.5, minStep: 2, rar: 'R', n: 2, capN: 3, capStep: 3, kind: { MISDIRECT: 'NAV', SLOW: 'SPRINTER', TRAP: 'SWEEPER', STOP: 'HARDENED', BREAK: 'DISCIPLINED', SUPPORT: 'FORENSICS' } }, // 3 A riders: an offer at step minStep or deeper, or of rarity rar, carries "+n KIND in wave W" with chance share (seeded; W a later wave). Round 14: KIND is the counter of the offer's own axis (the table: it reads the offer, never the board or the owned families); riders are extra: outside the unit total, and routing one burns nothing
    LOCK_SHOW: 2,        // 4 A LOCKDOWN shows the locked class of this many waves after the coming one
    AIM_FREE_CRIT: 0.5,  // 5 A AIM's own crit chance on a unit no other class is holding tops out here (on a held unit only the general 100% cap applies)
    // ---- hidden pricing: ticks bought per unit of each piece (per tick, per point, per 10%, per trap, per sign, per 1% less needed). price.js sums them; bal.js --price re-measures them. Never shown to the player.
    PRICE: { STOP: 5.14, CHAIN: 2, MORALE: 7.89, OVER: 50.91, CRIT: 2, REVERSE: 21.26, SLOW: 0.12, LINGER: 0.13, AREA: 3, FREEZE: 1.34, COUNT: 3, SIGN: 17.59, VULN: 0.92, RATE: 0.17 }, /* round 11: no BURN piece */ // round 9: re-priced from `node bal.js --price 12` (ticks bought per unit at strength 4); CHAIN, AREA, COUNT measure 0 on the no-pick probe boards and keep their round 8 price
    PRICE_REF: { C: 1, U: 2, R: 3 }, // reference strength per rarity for the price table
    COMBO_X: 2, KILL_X: 1.5, COVER_MULT: 1.5, CHAIN_PIN: 3, REGROW: 2, // combos (live when the two installations' rooftops share a junction)
    CMD_MORALE: { LOCKDOWN: 0.85, DECOY: 1, OVERWATCH: 0.94, SIEGE: 1, NONE: 1 },
    BONUS_AMP: 0.2, BONUS_SPEED: 0.2, BONUS_N: [2, 3],
    LOCK_FIRST: 1, SIEGE_X: 0.5, OW_HALF: 0.5, OW_SIZE: 2, // round 9 SIEGE: trap freezes on corp units last x SIEGE_X
    DECOY_GHOSTS: 2,     // DECOY: extra credible threats per pause: ghost groups drawn exactly like the real squad's; a ghost vanishes at its first junction
    DECK_MIN: 3, DECK_MAX: 12, DRAFT_ACTIONS: 2, DRAFT_W: { C: 6, U: 3, R: 1.5 },
    LEVEL0: 2, OFFERS: 4, OFFER_W: { C: 6, U: 3, R: 1.5 }, REROLLS: 2, REROLL_PER_WAVE: 0.1, RARITY_TILT: 0, OWN_TILT: 1.5, /* round 14: 4 -> 1.5 (the draft ran itself after the first family) */ /* round 12: 2 -> 4 measured (real-pool archetypes complete more builds) */ // rerolls per raid = REROLLS + floor(waves x REROLL_PER_WAVE). RARITY_TILT: each rarity step up weighs (1 + tilt)x more in the offer draw; OWN_TILT (round 12, designer 3 A; was DUP_TILT 0): an option of a family you already own weighs (1 + tilt)x more in its class pool (0 = even odds). Round 10: the always-on deepen offer is gone (the OFFER POOL)
    MAX_T: 1500
  };
  var L = LEVERS;
  var R = 7, SITE = 45, ENTRIES = [], FRONTS = [], CACHES = [45], NB = 36, NBC = 6, RIVER_ROW = 2, BRIDGES = [], CURNAME = '';
  var LAYOUT_NAMES = ['RIVER', 'GRID', 'PLAZA'];
  function nWaves() { return L.LAYOUTS[CURNAME].n.length; }

  function r2(v) { return Math.round(v * 100) / 100; }
  // ---- axes, unit kinds, counters ----
  var AXES = ['MISDIRECT', 'SLOW', 'TRAP', 'STOP', 'BREAK']; // round 11: no BURN axis (no burn families); FORENSICS counters DEPTH (the burn cuts every deep family gives)
  var AXIS_VERB = { MISDIRECT: 'longer road (signs, detour traps)', SLOW: 'units walk slower', TRAP: 'traps freeze the first unit to cross, then re-arm', STOP: 'units stand still', BREAK: 'morale damage until a unit routs (walks back)', DEPTH: 'fewer routs needed to leave clean: every family\'s step 2 and capstone cut the burn needed', SUPPORT: 'multiplies the other axes (vulnerability, rate)' };
  var UNIT_KINDS = ['PATROL', 'NAV', 'SPRINTER', 'SWEEPER', 'HARDENED', 'DISCIPLINED', 'FORENSICS', 'HUNTER'];
  var COUNTERS = ['NAV', 'SPRINTER', 'SWEEPER', 'HARDENED', 'DISCIPLINED', 'FORENSICS'];
  var COUNTER_OF = { MISDIRECT: 'NAV', SLOW: 'SPRINTER', TRAP: 'SWEEPER', STOP: 'HARDENED', BREAK: 'DISCIPLINED', DEPTH: 'FORENSICS' };
  var KIND_AXIS = { NAV: 'MISDIRECT', SPRINTER: 'SLOW', SWEEPER: 'TRAP', HARDENED: 'STOP', DISCIPLINED: 'BREAK', FORENSICS: 'DEPTH' };
  var KIND_BLURB = { PATROL: 'plain walker', NAV: 'ignores false signs and detour traps (only itself)', SPRINTER: 'slows bite only ' + Math.round(L.SPRINT_RES * 100) + '% as hard', SWEEPER: 'sets traps off without being frozen',
    HARDENED: 'immune to stops for ' + L.HARD_IMMUNE + ' ticks from the start of each stop it takes', DISCIPLINED: 'ignores ' + Math.round(L.DISC_ARMOR * 100) + '% of morale damage, cannot be walked back directly', FORENSICS: 'each one not routed (on the map or got away) cuts your -% burn needed by ' + Math.round(100 * L.FORENSICS_CUT) + '%',
    HUNTER: 'walks to the nearest working installation instead of the site; at its rooftop it switches it off for the rest of the wave and ' + L.HUNTER.waves + ' more, then leaves' };
  var KIND_TAG = { PATROL: 'P', NAV: 'N', SPRINTER: 'S', SWEEPER: 'W', HARDENED: 'H', DISCIPLINED: 'D', FORENSICS: 'F', HUNTER: 'T' };

  // ---- tiny helpers ----
  function tk(x) { return Math.max(1, Math.round(x)); }
  function hashId(id) { var h = 7; id = String(id); for (var i = 0; i < id.length; i++) h = (Math.imul(h, 31) + id.charCodeAt(i)) | 0; return Math.abs(h); }
  /** A stateless seeded float in [0,1) from four integers: draws never depend on what the player did. */
  function hrand(a, b, c, d) {
    var x = (Math.imul(a + 1, 2654435761) ^ Math.imul(b + 1, 40503) ^ Math.imul(c + 7, 2246822519) ^ Math.imul(d + 13, 3266489917)) >>> 0;
    x ^= x >>> 15; x = Math.imul(x, 2246822507) >>> 0; x ^= x >>> 13; x = Math.imul(x, 3266489909) >>> 0; x ^= x >>> 16; return (x >>> 0) / 4294967296;
  }
  function log(s, kind, text) { s.log.push({ tick: s.tick, kind: kind, text: text }); }
  /** The effective strength of a same-family stack on one class: the average strength of its picks times STACK_CURVE for the number of picks. */
  function effStr(sum, n) { return Math.min(L.STR_MAX, r2(sum / n * L.STACK_CURVE[Math.min(n, L.STACK_CURVE.length) - 1])); }

  // ---- families: class, axis, pieces ----
  var FAMILIES = {
    'FOLLOW-UP': { cls: 'GUNNER', axis: 'STOP', blurb: 'pins units on its streets' },
    HOT: { cls: 'GUNNER', axis: 'BREAK', blurb: 'morale loss every tick a unit is on its streets' },
    AIM: { cls: 'GUNNER', axis: 'BREAK', blurb: 'a heavy morale shot at the unit nearest the site within reach, can crit' },
    DELAY: { cls: 'SAPPER', axis: 'MISDIRECT', blurb: 'detour traps: the unit that sets one off turns back and takes another road' },
    BLAST: { cls: 'SAPPER', axis: 'TRAP', blurb: 'longer freezes, and more traps' },
    VIRUS: { cls: 'SAPPER', axis: 'SLOW', blurb: 'a slow field on and around its traps, lingering after units leave' },
    SIGNAL: { cls: 'HACKER', axis: 'MISDIRECT', blurb: 'more false signs, placed further out' },
    JAM: { cls: 'HACKER', axis: 'STOP', blurb: 'jams units on its streets' },
    HAYWIRE: { cls: 'HACKER', axis: 'BREAK', blurb: 'walks units on its streets back toward their entry (the rout walk-back, without the morale)' },
    CHILL: { cls: 'FIXER', axis: 'SLOW', blurb: 'a slow field over its streets and beyond, lingering' },
    MARK: { cls: 'FIXER', axis: 'SUPPORT', blurb: 'units on its streets (and further with reach) take more from every effect (vulnerability)' },
    REWIRE: { cls: 'FIXER', axis: 'SUPPORT', blurb: 'allies whose rooftop is within its reach act faster (rate; reach 1 = sharing a junction)' }
  };
  var FAMILY_ORDER = ['FOLLOW-UP', 'HOT', 'AIM', 'DELAY', 'BLAST', 'VIRUS', 'SIGNAL', 'JAM', 'HAYWIRE', 'CHILL', 'MARK', 'REWIRE']; // round 11: the four burn families (SMOKE, THERMITE, WIPE, SCORCH) are gone: the burn cut lives on every family's depth
  var BURN_FAMS = [];
  /** Round 12 (designer 1 A): the synergy capstones' condition, in the offer and capstone text. */
  var SYN_TEXT = ', only on a unit another class is holding (slowed, frozen, stopped, or it took a false sign this wave' + (L.HELD_NEEDS_STEP > 0 ? '; that class needs an upgrade of its own' : '') + ')';
  /** Round 9: one line per capstone, each adds one effect or multiplies one number. */
  var CAPSTONE = {
    'FOLLOW-UP': 'adds: the base pin hits every unit on the target\'s street', HOT: 'adds: the base shot leaves PANIC (' + L.CAP.HOT_OVER + ' morale per tick for ' + L.CAP.HOT_T + ' ticks)' + (L.SYNERGY_CAPS.indexOf('HOT') >= 0 ? SYN_TEXT : ''), AIM: 'adds: the base shot always crits (x' + L.CAP.AIM_CRIT + ' morale)' + (L.SYNERGY_CAPS.indexOf('AIM') >= 0 ? SYN_TEXT : ''),
    DELAY: 'adds: every trap of this class also turns the frozen unit back (a detour)', BLAST: 'adds: a trap freezes every unit on its street, not just the first', VIRUS: 'adds: a unit a trap froze stays slowed ' + L.CAP.VIRUS_T + ' ticks after',
    SIGNAL: 'adds: a unit that takes a false sign is jammed +' + L.CAP.SIGNAL_STOP + ' ticks (lost signal)', JAM: 'adds: the base jam hits two units', HAYWIRE: 'adds: the base jam ends with a walk-back of ' + L.CAP.HAY_REV + ' ticks',
    CHILL: 'adds: the base slow reaches +1 street', MARK: 'adds: the marks reach +1 street', REWIRE: 'x' + L.CAP.REWIRE_REARM + ': traps in its reach re-arm ' + L.CAP.REWIRE_REARM + ' times as fast'
  };
  /** Round 14: the second effect of each capstone (the pick takes CAPSTONE or CAPSTONE2): an add, a multiply or an effect the sim already has. */
  var CAPSTONE2 = {
    'FOLLOW-UP': 'adds: the base pin holds +' + L.CAP2.FU_PIN + ' ticks', HOT: 'adds: its morale loss reaches +' + L.CAP2.HOT_AREA + ' street', AIM: 'adds: the base shot hits +' + L.CAP2.AIM_SHOTS + ' unit (the next nearest the site on its streets)',
    DELAY: 'adds: a unit its traps turn back also loses ' + L.CAP2.DELAY_MORALE + ' morale', BLAST: 'x' + L.CAP2.BLAST_REARM + ': its traps re-arm ' + L.CAP2.BLAST_REARM + ' times as fast', VIRUS: 'x' + L.CAP2.VIRUS_OVER + ': its field takes ' + L.CAP2.VIRUS_OVER + ' times the morale per tick',
    SIGNAL: 'adds: a unit that takes a false sign loses ' + L.CAP2.SIGNAL_MORALE + ' more morale', JAM: 'adds: the base jam takes ' + L.CAP2.JAM_MORALE + ' more morale', HAYWIRE: 'adds: a unit it walks back loses ' + L.CAP2.HAY_MORALE + ' morale',
    CHILL: 'adds: its slow lingers +' + L.CAP2.CHILL_LINGER + ' ticks', MARK: 'adds: +' + Math.round(10 * L.CAP2.MARK_VULN) + '% vulnerability on marked units', REWIRE: 'adds: +' + Math.round(10 * L.CAP2.REWIRE_RATE) + '% action rate for the allies in its reach'
  };
  /** The text of a family's capstone effect `alt` (1 = CAPSTONE, 2 = CAPSTONE2). */
  function capText(fam, alt) { return (alt === 2 ? CAPSTONE2 : CAPSTONE)[fam]; }
  /** Round 9 DOCTRINES (the breadth capstone): holding a family in all 4 classes unlocks the doctrine of the axis with the most picks. Each adds to a number or multiplies one, weaker than a depth capstone. */
  var DOCTRINE_TEXT = { STOP: '+' + L.DOCTRINE.STOP + ' tick on every stop (pin, jam, freeze)', BREAK: '+' + L.DOCTRINE.BREAK + ' morale on every morale hit', SLOW: '+' + Math.round(L.DOCTRINE.SLOW * 10) + '% on every slow', TRAP: '+' + L.DOCTRINE.TRAP + ' trap for every SAPPER', MISDIRECT: '+' + L.DOCTRINE.MISDIRECT + ' sign for every HACKER', SUPPORT: 'x' + r2(1 + L.DOCTRINE.SUPPORT) + ' action rate for every installation' };
  var PIECES = ['STOP', 'CHAIN', 'MORALE', 'OVER', 'CRIT', 'REVERSE', 'SLOW', 'LINGER', 'AREA', 'FREEZE', 'COUNT', 'SIGN', 'VULN', 'RATE']; // round 11: no BURN piece (the burn cut is on depth)
  var INT_PIECES = { CHAIN: 1, COUNT: 1, SIGN: 1, AREA: 1 };
  var PIECE_UNIT = { STOP: 'tick', CHAIN: 'extra unit', MORALE: 'point', OVER: 'morale per tick', CRIT: '10% crit', REVERSE: 'tick', SLOW: '10% slow', LINGER: 'tick', AREA: 'street of reach', FREEZE: 'freeze tick', COUNT: 'extra trap', SIGN: 'sign', VULN: '10% vulnerability', RATE: '10% rate' };
  /** The amount of one piece of a family at effective strength x (s.boost adds a bench delta). Integer pieces are floored. */
  function famAmt(s, fam, piece, x) { var d = L.FAM[fam][piece]; if (!d) return 0; var v = d[0] + d[1] * x + (d[2] || 0) * x * x + (s && s.boost && s.boost[fam] && s.boost[fam][piece] || 0);
    if (INT_PIECES[piece]) { v = Math.max(x > 0 ? 1 : 0, Math.floor(v + 1e-9)); // every integer piece is at least 1 from strength 1 (no dead pick)
      return piece === 'SIGN' ? Math.min(v, L.SIGN_ADD_MAX) : piece === 'AREA' ? Math.min(v, 3) : v; }
    var cap = PIECE_CAP[piece]; return cap === undefined ? v : Math.min(v, cap()); } // round 9: the caps are enforced in the amount itself, so the stat text shows the capped value
  /** Round 9: the cap of each capped piece (the amount never reads past it). */
  var PIECE_CAP = { SLOW: function () { return (1 - L.SLOW_FLOOR) * 10; }, STOP: function () { return L.STOP_MAX; }, FREEZE: function () { return L.FREEZE_MAX - L.TRAP_FREEZE; }, CRIT: function () { return 10; }, REVERSE: function () { return L.REV_MAX; } };
  /** All the pieces of a family at effective strength x: {piece: amount}. */
  function famPieces(fam, x, s) { var o = {}; PIECES.forEach(function (p) { if (L.FAM[fam][p]) o[p] = r2(famAmt(s, fam, p, x)); }); return o; }
  /** The internal (hidden) price of a family at effective strength x: the sum of its pieces times their unit prices. */
  function priceOf(fam, x) { var t = 0, ps = famPieces(fam, x); Object.keys(ps).forEach(function (p) { t += (L.PRICE[p] || 0) * ps[p]; }); return r2(t); }
  function famCd(fam) { return L.FAM[fam].cd || 0; }

  // ---- cards (cards.json, the 12 raid families renamed to round 6 families; the burn cards are new): id:FAMILY:RARITY ----
  var CARD_SRC = 'ALL:BLAST:U VIRUS:VIRUS:C JAM:JAM:C MARK:SIGNAL:C WEAKENED:JAM:C TOXIN:MARK:C EXPOSED:SIGNAL:C EXPLOIT:SIGNAL:C SIDEEFFECT:SIGNAL:R CORRODE:VIRUS:C THORNS:CHILL:C DELAY:DELAY:C REFLECT:CHILL:C CASCADE:FOLLOW-UP:C BOMB:DELAY:C FOLLOWUP:FOLLOW-UP:C COUNTER:CHILL:C PAYLOAD:VIRUS:U DETONATE:DELAY:U FORTIFY:CHILL:C INCUBATE:VIRUS:R CARRIER:VIRUS:R DEADLINE:DELAY:R BULWARK:CHILL:R BREACH:FOLLOW-UP:R SPOILS:FOLLOW-UP:R HOT:HOT:C SALVO:HOT:U FIRENOW:HOT:C BELT:HOT:R MOMENTUM:FOLLOW-UP:R BLAST:BLAST:C FIRESTORM:BLAST:U WIDEBAND:BLAST:R KILLLIST:SIGNAL:R PAINT:SIGNAL:C EXECUTE:SIGNAL:U BLACKOUT:JAM:C SCRAMBLE:JAM:C SHORTCIRCUIT:JAM:R AIM:AIM:C NUDGE:AIM:C LOCKON:AIM:C FOCUS:AIM:R ANCHOR:AIM:U HAYWIRE:HAYWIRE:C PUPPET:HAYWIRE:U FEEDBACK:HAYWIRE:R DRAIN:MARK:C TRIAGE:MARK:C LIFELINE:MARK:R TURRET:REWIRE:C MEDIC:REWIRE:C WALLMODE:REWIRE:C SIGMODE:REWIRE:C SOLDER:REWIRE:R OVERDRAW:MARK:U RAMPAGE:FOLLOW-UP:U';
  var CARDS = {}, CARD_LIST = [];
  CARD_SRC.split(' ').forEach(function (t) { var p = t.split(':'), c = { id: p[0], fam: p[1], cls: FAMILIES[p[1]].cls, rar: p[2], str: L.STR[p[2]] }; CARDS[c.id] = c; CARD_LIST.push(c); });
  // round 5 family name -> round 6 family (the export's names; the check compares cards.json through this map)
  var FAM_FROM_R5 = { 'FOLLOW-UP': 'FOLLOW-UP', HOT: 'HOT', AIM: 'AIM', VIRUS: 'VIRUS', DELAY: 'DELAY', BLAST: 'BLAST', MARK: 'SIGNAL', JAM: 'JAM', HAYWIRE: 'HAYWIRE', REFLECT: 'CHILL', DRAIN: 'MARK', REWIRE: 'REWIRE' };
  var STARTER = {
    GUNNER: ['FOLLOWUP', 'CASCADE', 'HOT', 'FIRENOW', 'AIM', 'NUDGE'],
    SAPPER: ['VIRUS', 'CORRODE', 'DELAY', 'BOMB', 'BLAST', 'PAYLOAD'],
    HACKER: ['MARK', 'EXPOSED', 'JAM', 'WEAKENED', 'HAYWIRE', 'PAINT'],
    FIXER: ['REFLECT', 'THORNS', 'DRAIN', 'TOXIN', 'TURRET', 'MEDIC']
  };
  /** Six axis-led builds (the archetypes): their families and the counter kind that beats them. */
  var ARCHETYPES = {
    Labyrinth: { axis: 'MISDIRECT', fams: ['SIGNAL', 'DELAY'] }, Glacier: { axis: 'SLOW', fams: ['CHILL', 'VIRUS'] }, Trapper: { axis: 'TRAP', fams: ['BLAST', 'REWIRE'] },
    Stasis: { axis: 'STOP', fams: ['FOLLOW-UP', 'JAM'] }, Terror: { axis: 'BREAK', fams: ['HOT', 'AIM', 'HAYWIRE'] } // round 11: Pyre retires with the burn families (going deep in any family is the burn build now)
  };
  var ARCH_ORDER = ['Labyrinth', 'Glacier', 'Trapper', 'Stasis', 'Terror'];
  /** An archetype's decks: a class with archetype families draws only those (every card of them); the others keep their starter. */
  function archetypeDecks(name) { var a = ARCHETYPES[name], o = {}; OPR.forEach(function (k) { var fs = a.fams.filter(function (f) { return FAMILIES[f].cls === k; }); o[k] = fs.length ? CARD_LIST.filter(function (c) { return fs.indexOf(c.fam) >= 0; }).map(function (c) { return c.id; }).sort() : STARTER[k].slice(); }); return o; }

  // one combo per class pair (round 5's combos, renamed families); live where the two installations' rooftops share a junction
  var COMBOS = { KILLBOX: 'KILL BOX', CHAINPIN: 'CHAIN PIN', GHOST: 'GHOST TRAP', REGROW: 'REGROW', COVER: 'COVER FIRE', FIREWALL: 'FIREWALL' };
  var COMBO_PAIRS = { KILLBOX: ['GUNNER', 'SAPPER'], CHAINPIN: ['GUNNER', 'HACKER'], GHOST: ['SAPPER', 'HACKER'], REGROW: ['SAPPER', 'FIXER'], COVER: ['GUNNER', 'FIXER'], FIREWALL: ['HACKER', 'FIXER'] };
  var COMBO_SIG = { KILLBOX: ['FOLLOW-UP', 'BLAST'], CHAINPIN: ['AIM', 'JAM'], COVER: ['HOT', 'MARK'], GHOST: ['DELAY', 'SIGNAL'], REGROW: ['VIRUS', 'CHILL'], FIREWALL: ['HAYWIRE', 'REWIRE'] };
  var COMBO_BLURB = { KILLBOX: 'x' + (L.KILL_X * L.COMBO_X) + ' gunfire on units a trap froze', CHAINPIN: 'adds: a jammed unit is pinned ' + (L.CHAIN_PIN * L.COMBO_X) + ' ticks the moment the jam ends', GHOST: 'adds: traps on these streets turn the frozen unit back (a detour)',
    REGROW: 'x' + L.REGROW + ': traps on these streets re-arm ' + L.REGROW + ' times as fast', COVER: 'x' + (L.COVER_MULT * L.COMBO_X) + ' gunfire', FIREWALL: 'adds: LOCKDOWN cannot switch installations off' };

  // ---- the district ----
  var SEGS = [], SEGBY = {}, ADJ = [], ALLEYS = [], BLOCKSEGS = [], SEGBLOCKS = {}, AREA_C = {};
  function nid(r, c) { return r * R + c; }
  function addSeg(id, a, b, len) { var o = { id: id, a: a, b: b, len: len, alley: id.charAt(0) === 'x' }; SEGS.push(o); SEGBY[id] = o; ADJ[a].push({ to: b, seg: id }); ADJ[b].push({ to: a, seg: id }); if (o.alley) ALLEYS.push(id); }
  /** A seeded irregular district: the full lattice, a river row crossed only at the bridge columns, a few streets dropped (never disconnecting), a few alleys. */
  function genDistrict(g) {
    var Rn = g.R, edges = [], present = {}, r, c, i;
    function addE(id) { edges.push(id); present[id] = 1; }
    for (r = 0; r < Rn; r++) for (c = 0; c < Rn - 1; c++) addE('h' + r + '_' + c);
    for (r = 0; r < Rn - 1; r++) for (c = 0; c < Rn; c++) { if (r === g.riverRow && g.bridgeCols.indexOf(c) < 0) continue; addE('v' + r + '_' + c); }
    function ends(id) { var m = /^([hv])(\d+)_(\d+)$/.exec(id), p1 = +m[2], p2 = +m[3]; return m[1] === 'h' ? [p1 * Rn + p2, p1 * Rn + p2 + 1] : [p1 * Rn + p2, (p1 + 1) * Rn + p2]; }
    function deg(n) { var d = 0; Object.keys(present).forEach(function (id) { if (present[id]) { var e = ends(id); if (e[0] === n || e[1] === n) d++; } }); return d; }
    function connected() { var seen = {}, st = [0], n = 0, adj = {}; Object.keys(present).forEach(function (id) { if (!present[id]) return; var e = ends(id); (adj[e[0]] = adj[e[0]] || []).push(e[1]); (adj[e[1]] = adj[e[1]] || []).push(e[0]); });
      seen[0] = 1; while (st.length) { var u = st.pop(); n++; (adj[u] || []).forEach(function (v) { if (!seen[v]) { seen[v] = 1; st.push(v); } }); } return n === Rn * Rn; }
    var order = edges.slice().sort(function (x, y) { return hrand(g.seed, 31, hashId(x), 0) - hrand(g.seed, 31, hashId(y), 0); }), dropped = 0;
    for (i = 0; i < order.length && dropped < g.drops; i++) { var id = order[i], e = ends(id); present[id] = 0; if (!connected() || deg(e[0]) < 2 || deg(e[1]) < 2) present[id] = 1; else dropped++; }
    var toks = [], al = 0, k;
    edges.forEach(function (id) { if (present[id]) toks.push(id + ':' + ((g.lenBase || 6) + 2 * Math.floor(hrand(g.seed, 41, hashId(id), 0) * 4))); });
    for (k = 0; k < 40 && al < g.alleys; k++) { var br = Math.floor(hrand(g.seed, 51, k, 0) * (Rn - 1)), bc = Math.floor(hrand(g.seed, 51, k, 1) * (Rn - 1)); if (br === g.riverRow) continue;
      var anti = hrand(g.seed, 51, k, 2) < 0.5, na = anti ? br * Rn + bc + 1 : br * Rn + bc, nb = anti ? (br + 1) * Rn + bc : (br + 1) * Rn + bc + 1, aid = 'x' + na + '_' + nb; if (toks.some(function (x) { return x.split(':')[0] === aid; })) continue; toks.push(aid + ':' + ((g.lenBase || 6) + 2 * Math.floor(hrand(g.seed, 41, hashId(aid), 0) * 4))); al++; }
    return toks.join(' ');
  }
  /** The PLAZA district: the full lattice with the square in the middle left open, so the streets form a ring round it. */
  function plazaDistrict(g, Rn) {
    var toks = [], r, c, inside = function (n) { var rr = Math.floor(n / Rn), cc = n % Rn; return rr >= g.lo && rr <= g.hi && cc >= g.lo && cc <= g.hi; };
    function add(id, a, b) { if (inside(a) || inside(b)) return; toks.push(id + ':' + (6 + 2 * Math.floor(hrand(g.seed, 41, hashId(id), 0) * 4))); }
    for (r = 0; r < Rn; r++) for (c = 0; c < Rn - 1; c++) add('h' + r + '_' + c, r * Rn + c, r * Rn + c + 1);
    for (r = 0; r < Rn - 1; r++) for (c = 0; c < Rn; c++) add('v' + r + '_' + c, r * Rn + c, (r + 1) * Rn + c);
    return toks.join(' ');
  }
  function buildGraph(def) {
    var r, c, k;
    R = def.R; NBC = R - 1; NB = NBC * NBC; RIVER_ROW = def.gen ? def.gen.riverRow : -1;
    SEGS.length = 0; ALLEYS.length = 0; ADJ.length = 0; BLOCKSEGS.length = 0; for (k in SEGBY) delete SEGBY[k]; for (k in SEGBLOCKS) delete SEGBLOCKS[k]; for (k in AREA_C) delete AREA_C[k];
    for (r = 0; r < R; r++) for (c = 0; c < R; c++) ADJ[nid(r, c)] = [];
    (def.gen ? genDistrict(def.gen) : plazaDistrict(def.plaza, def.R)).split(' ').forEach(function (tok) {
      var id = tok.split(':')[0], len = +tok.split(':')[1], m = /^([hvx])(\d+)_(\d+)$/.exec(id), p1 = +m[2], p2 = +m[3];
      if (m[1] === 'h') addSeg(id, nid(p1, p2), nid(p1, p2 + 1), len); else if (m[1] === 'v') addSeg(id, nid(p1, p2), nid(p1 + 1, p2), len); else addSeg(id, p1, p2, len);
    });
    BRIDGES.length = 0; if (def.gen && def.gen.riverRow >= 0) def.gen.bridgeCols.forEach(function (bc) { BRIDGES.push('v' + def.gen.riverRow + '_' + bc); });
    SEGS.forEach(function (sg) { SEGBLOCKS[sg.id] = []; });
    for (r = 0; r < R - 1; r++) for (c = 0; c < R - 1; c++) { var bi = r * NBC + c, ss = ['h' + r + '_' + c, 'h' + (r + 1) + '_' + c, 'v' + r + '_' + c, 'v' + r + '_' + (c + 1)].filter(function (x) { return !!SEGBY[x]; }); BLOCKSEGS[bi] = ss; ss.forEach(function (x) { SEGBLOCKS[x].push(bi); }); }
    ALLEYS.forEach(function (id) { var al = SEGBY[id], ra = Math.floor(al.a / R), ca = al.a % R, rb = Math.floor(al.b / R), cb = al.b % R, bi = Math.min(ra, rb) * NBC + Math.min(ca, cb); BLOCKSEGS[bi].push(id); SEGBLOCKS[id].push(bi); });
    FRONTS.length = 0; ENTRIES.length = 0; def.fronts.forEach(function (f) { FRONTS.push(f.slice()); f.forEach(function (e) { ENTRIES.push(e); }); });
    CACHES.length = 0; def.caches.forEach(function (x) { CACHES.push(x); }); SITE = CACHES[0];
  }
  function segBetween(a, b) { var l = ADJ[a], best = null; for (var i = 0; i < l.length; i++) if (l[i].to === b && (best === null || SEGBY[l[i].seg].len < SEGBY[best].len)) best = l[i].seg; return best; }
  function nrc(n) { return { r: Math.floor(n / R), c: n % R }; }
  function adjacentSegs(sg) { var o = SEGBY[sg], out = []; SEGS.forEach(function (x) { if (x.id !== sg && (x.a === o.a || x.a === o.b || x.b === o.a || x.b === o.b)) out.push(x.id); }); return out; }
  function otherEnd(sg, n) { var o = SEGBY[sg]; return o.a === n ? o.b : o.b === n ? o.a : -1; }
  /** The corner nodes of a rooftop block that its streets touch (its junctions). */
  function blockNodes(b) { var out = []; (BLOCKSEGS[b] || []).forEach(function (sg) { [SEGBY[sg].a, SEGBY[sg].b].forEach(function (n) { if (out.indexOf(n) < 0) out.push(n); }); }); return out.sort(function (a, c) { return a - c; }); }
  /** The streets within `area` streets of a block's own streets (area 0 = its own streets). Cached per layout. */
  function streetsWithin(b, area) {
    var key = b + ':' + area; if (AREA_C[key]) return AREA_C[key];
    var out = (BLOCKSEGS[b] || []).slice(), k; for (k = 0; k < area; k++) out.slice().forEach(function (sg) { adjacentSegs(sg).forEach(function (x) { if (out.indexOf(x) < 0) out.push(x); }); });
    out.sort(); AREA_C[key] = out; return out;
  }
  /** The junctions within `reach` streets of a block's corners (reach 0 = its corners). */
  function nodesWithin(b, reach) { var key = 'n' + b + ':' + reach; if (AREA_C[key]) return AREA_C[key]; var out = blockNodes(b), k; for (k = 0; k < reach; k++) out.slice().forEach(function (n) { ADJ[n].forEach(function (e) { if (out.indexOf(e.to) < 0) out.push(e.to); }); }); out.sort(function (a, c) { return a - c; }); AREA_C[key] = out; return out; }

  // ---- the three map layouts ----
  var LAYOUT_DEFS = {
    RIVER: { R: 7, gen: { R: 7, seed: 2, riverRow: 2, bridgeCols: [2, 5], alleys: 3, drops: 6 }, fronts: [[0, 1, 2, 3, 4, 5, 6, 7, 13]], caches: [45], title: 'RIVER', blurb: 'a river with two bridges, ten short waves' },
    GRID: { R: 7, gen: { R: 7, seed: 5, riverRow: -1, bridgeCols: [], alleys: 4, drops: 9 }, fronts: [[0, 1, 2, 3, 4, 5, 6, 7, 13]], caches: [45], title: 'GRID', blurb: 'downtown blocks, no river, eight short waves' },
    PLAZA: { R: 6, plaza: { seed: 3, lo: 2, hi: 3 }, fronts: [[0, 1, 2, 3, 4, 5, 6, 11]], caches: [33], title: 'PLAZA', blurb: 'a ring road round a square, seven short waves' }
  };
  var OPR = ['GUNNER', 'SAPPER', 'HACKER', 'FIXER'];
  var OPS = { GUNNER: { cls: 'GUNNER', tag: 'G' }, SAPPER: { cls: 'SAPPER', tag: 'S' }, HACKER: { cls: 'HACKER', tag: 'H' }, FIXER: { cls: 'FIXER', tag: 'F' } };
  var CLASS_TYPE = { GUNNER: 'A', SAPPER: 'D', HACKER: 'S', FIXER: 'H' }, TYPE_CLASS = { A: 'GUNNER', D: 'SAPPER', S: 'HACKER', H: 'FIXER' }, TYPE_LETTERS = ['A', 'D', 'H', 'S'];
  var BASE_BLURB = { GUNNER: 'every ' + L.GUN_CD + ' ticks: a pin (' + L.GUN_PIN + ' ticks) and a morale shot (' + L.GUN_MORALE + ') at the unit nearest the site on its streets', SAPPER: L.TRAP_N + ' trap' + (L.TRAP_N === 1 ? '' : 's') + ' on streets round its rooftop: the first unit to cross is frozen ' + L.TRAP_FREEZE + ' ticks and loses ' + L.TRAP_MORALE + ' morale, then it re-arms after ' + L.TRAP_CD,
    HACKER: 'jams the unit nearest the site on its streets (' + L.HACK_JAM + ' ticks and ' + L.HACK_MORALE + ' morale, every ' + L.HACK_CD + '); its false signs come from SIGNAL picks (on junctions within ' + L.SIGN_REACH + ' street of its rooftop, more with reach)', FIXER: 'slows units on its streets (' + Math.round(L.FIX_SLOW * 100) + '%)' };
  var END_KINDS = { burn: 'CLEAN EXIT' };
  function useLayout(name) { if (!LAYOUT_DEFS[name]) name = 'RIVER'; if (CURNAME === name) return; CURNAME = name; buildGraph(LAYOUT_DEFS[name]); }
  useLayout('RIVER');

  // ---- routes ----
  var NOS = { blocks: {}, signs: {}, ban: null, cmd: null, units: [] }; // an empty board: unhindered routes
  function segLen(s, seg) { return SEGBY[seg].len; }
  /** Round 9: no walls; a street costs its length (a banned street is out). */
  function edgeCost(s, seg) { return (s.ban === seg ? 100000 : 0) + segLen(s, seg) + burnedLen(s, seg); }
  /** Round 13 BURNED STREETS: the length the corp's routing adds to a street where units routed in earlier waves. */
  function burnedLen(s, seg) { return (s.burnedSt && s.burnedSt[seg]) || 0; }
  /** The street a rout burns: the one the unit is on; at a junction the one it came by, else the one it was about to take. */
  function routStreet(s, u) { if (u.seg !== null) return u.seg; if (u.came) return u.came; var p = route(s, u.node, viewOf(s, u), CACHES[0]); return p && p.length > 1 ? segBetween(p[0], p[1]) : null; }
  /** At the end of a wave the routs of that wave lengthen their streets for the corp (BURNED.len each, at most cap); the others fade. */
  function burnStreets(s) { var B = L.BURNED, nw = s.burnedNew || {}; s.burnedNew = {}; if (!(B.len > 0)) return; var names = [];
    if (B.fade > 0) Object.keys(s.burnedSt).forEach(function (sg) { if (nw[sg]) return; s.burnedSt[sg] -= B.fade; if (s.burnedSt[sg] <= 0) delete s.burnedSt[sg]; });
    Object.keys(nw).sort().forEach(function (sg) { s.burnedSt[sg] = Math.min(B.cap, (s.burnedSt[sg] || 0) + B.len * nw[sg]); names.push(sg + ' +' + s.burnedSt[sg]); });
    s.ver = ++VERSEQ; if (names.length) log(s, 'reroute', 'BURNED STREETS: the corp now counts ' + names.join(', ') + ' as longer (units routed there); its routes from the next wave take that into account.'); }
  /** The corp's shortest route (array of nodes) from a node to a goal on this board, or null. view = {kind, nav}. */
  var VERSEQ = 0;
  var RCACHE = typeof WeakMap !== 'undefined' ? new WeakMap() : null;
  /** route() with a per-board cache (key: build version, tick, phase; a revealed wall bumps the version). */
  function route(s, from, view, tg) {
    if (!RCACHE || s === NOS) return route0(s, from, view, tg);
    var bk = s.ver + '/' + s.tick + '/' + s.phase + '/' + CURNAME, c = RCACHE.get(s); if (!c || c.bk !== bk) { c = { bk: bk, m: {} }; RCACHE.set(s, c); }
    var k = from + ':' + (tg === undefined || tg === null ? CACHES[0] : tg) + ':' + (s.ban || ''); if (c.m[k] !== undefined) return c.m[k] ? c.m[k].slice() : null;
    var p = route0(s, from, view, tg); c.m[k] = p ? p.slice() : null; return p;
  }
  var NOSC = {};
  function route0(s, from, view, tg) {
    if (s === NOS) { var nk = CURNAME + ':' + from + ':' + tg; if (NOSC[nk] === undefined) NOSC[nk] = route1(s, from, view, tg); return NOSC[nk] ? NOSC[nk].slice() : null; }
    return route1(s, from, view, tg);
  }
  function route1(s, from, view, tg) {
    var goal = tg === undefined || tg === null ? CACHES[0] : tg, dist = [], prev = [], done = [], i;
    for (i = 0; i < R * R; i++) { dist[i] = Infinity; prev[i] = -1; done[i] = false; }
    dist[from] = 0;
    for (;;) {
      var u = -1, best = Infinity;
      for (i = 0; i < R * R; i++) if (!done[i] && dist[i] < best) { best = dist[i]; u = i; }
      if (u < 0) break; done[u] = true; if (u === goal) break;
      for (var k = 0; k < ADJ[u].length; k++) { var e = ADJ[u][k], nd = dist[u] + edgeCost(s, e.seg); if (nd < dist[e.to]) { dist[e.to] = nd; prev[e.to] = u; } }
    }
    if (dist[goal] === Infinity) return null;
    var p = [goal], x = goal; while (x !== from) { x = prev[x]; p.unshift(x); } return p;
  }
  function routeBan(s, from, view, tg, ban) { var keep = s.ban; s.ban = ban || null; var p = route(s, from, view, tg); s.ban = keep; return p; }
  function pathLen(p) { var t = 0; for (var i = 0; i + 1 < p.length; i++) t += SEGBY[segBetween(p[i], p[i + 1])].len; return t; }
  function routeTicks(s, p, kind, sp) { var t = 0; for (var i = 0; i + 1 < p.length; i++) { var sg = segBetween(p[i], p[i + 1]); t += Math.ceil(segLen(s, sg) / (L.RATE * (sp || 1))); } return t; }
  function unhTicks(from, sp) { var p = route(NOS, from, null, CACHES[0]); return p ? routeTicks(NOS, p, 'PATROL', sp) : 9999; }
  function isFinalPush(i) { return nWaves() > 1 && i === nWaves() - 1; }
  /** Round 9 HEAT: the corp curve multiplier of one kind (n, morale, speed) at the current HEAT (1-4). */
  function heatX(k) { var a = L.HEAT_X[k], h = Math.max(1, Math.min(a.length, Math.round(L.HEAT || 1))); return a[h - 1]; }
  function speedOf(i) { var sp = L.LAYOUTS[CURNAME].speed; return r2(sp[Math.min(i, sp.length - 1)] * heatX('speed')); }
  function squadSize(i) { var E = L.EARLY, n = E && i < E.waves ? E.n : L.LAYOUTS[CURNAME].n; return Math.max(1, Math.round(n[Math.min(i, n.length - 1)] * heatX('n'))); }
  /** The entry nodes squad i may enter at: always the front (round 9: WAVE_ADVANCE is gone; round 10: FIRST_ARRIVAL_MIN is gone, a wave plays out fully). */
  function entryPool(i) { return FRONTS[0].slice().sort(function (a, b) { return a - b; }); }
  /** The corp entries of squad i: ENTRIES_PER nodes of its pool, seeded by the deal, never the same pair twice in a row. */
  function entriesAt(seed, i) {
    if (i < 0 || i >= nWaves()) return [];
    var prev = i > 0 ? entriesAt(seed, i - 1).join() : '', salt, out, base = entryPool(i);
    for (salt = 0; salt < 30; salt++) { var pool = base.slice(); out = []; for (var k = 0; k < L.ENTRIES_PER && pool.length; k++) out.push(pool.splice(Math.floor(hrand(seed, 300 + i, k + 10 * salt, 5) * pool.length), 1)[0]); out.sort(function (a, b) { return a - b; }); if (out.join() !== prev) break; }
    return out;
  }
  /** DECOY: the ghost groups' entries for squad i (DECOY_GHOSTS pool nodes that are not the squad's true entries). Seeded. */
  function decoyEntriesAt(seed, i) {
    var tr = entriesAt(seed, i), pool = entryPool(i).filter(function (e) { return tr.indexOf(e) < 0; }), out = [], k;
    if (pool.length < L.DECOY_GHOSTS) FRONTS[0].concat(entryPool(i)).forEach(function (e) { if (tr.indexOf(e) < 0 && pool.indexOf(e) < 0) pool.push(e); });
    for (k = 0; k < L.DECOY_GHOSTS && pool.length; k++) out.push(pool.splice(Math.floor(hrand(seed, 1400 + i, k, 8) * pool.length), 1)[0]);
    return out.sort(function (a, b) { return a - b; });
  }

  // ---- round 8: outposts ----
  /** The outposts of this layout (fixed per layout; none when OUTPOST is off for the raid). */
  function outpostNodes(s) { return (s ? s.outpostsOn : L.OUTPOST.on) ? (L.OUTPOST.nodes[CURNAME] || []).slice().sort(function (a, b) { return a - b; }) : []; }
  /** The outposts the corp has taken (node order). */
  function takenOutposts(s) { return Object.keys(s.outposts || {}).map(Number).sort(function (a, b) { return a - b; }); }
  /** Round 13: the rider units your picks have added to wave i (kinds, in pick order). */
  function ridersAt(s, i) { return (s.riders || []).filter(function (r) { return r.wave === i; }).map(function (r) { return r.kind; }); }
  /** The unit kinds of wave i in this raid: the wave rules' squad plus the riders your picks added. */
  function waveKinds(s, i) { return squadKinds(s.seed, i, s.cmd).concat(ridersAt(s, i)); }
  /** Where every unit of squad i enters, as the board stands now: {kind, node, outpost}. The last round(n x OUTPOST.share) units of a squad of at least OUTPOST.minN enter at the taken outposts (in turn, from a seeded start); the rest at the squad's entries. Never reads the build. */
  function spawnPlan(s, i) {
    var kinds = squadKinds(s.seed, i, s.cmd), ents = entriesAt(entSeed(s, i), i), tk = s.outpostsOn ? takenOutposts(s) : [], n = kinds.length, nOut = tk.length && n >= L.OUTPOST.minN ? Math.min(n - 1, Math.round(n * outpostShare(i))) : 0, off = tk.length ? Math.floor(hrand(s.seed, 1500 + i, 0, 9) * tk.length) : 0, out = [], k;
    for (k = 0; k < n; k++) { var o = k >= n - nOut; out.push({ kind: kinds[k], node: o ? tk[(off + k - (n - nOut)) % tk.length] : ents[k % ents.length], outpost: o }); }
    ridersAt(s, i).forEach(function (kd, q) { out.push({ kind: kd, node: ents[(n + q) % ents.length], outpost: false, rider: true }); }); // round 13: riders enter with their wave
    if (isFinalPush(i)) (s.rejoin || []).forEach(function (r) { out.push({ kind: r.kind, node: r.node, outpost: true, rejoin: true, rider: !!r.rider, uid: r.uid }); }); // round 11: every outpost taker rejoins the final push at its outpost
    return out;
  }

  /** Round 9: the share of squad i (0-based) that enters at the taken outposts: OUTPOST.share + shareStep x i, at most shareMax (a larger share of each later squad). */
  function outpostShare(i) { return Math.min(L.OUTPOST.shareMax, L.OUTPOST.share + L.OUTPOST.shareStep * i); }
  // ---- wave construction rules ----
  var KINDC = {};
  /** The unit kinds of squad i (0-based) for a deal: before squad WAVE.counterFrom plain PATROLs (a forced majority, the bench's "counter is the squad majority", fills every squad from squad 1); from there a seeded majority counter kind (rotating; WAVE.majority forces it as a strict majority of the squad), a share of other counters; from squad WAVE.fromSquad at least WAVE.minTypes kinds. Never reads the build. */
  function squadKinds(seed, i, cmd) {
    if (cmd === undefined) cmd = commanderOf(seed); var mix = (L.CMD_MIX && L.CMD_MIX[cmd]) || [];
    var W = L.WAVE, key = [CURNAME, seed, i, cmd, mix.join(), L.CMD_LEAN, JSON.stringify(W), JSON.stringify(L.HUNTER), JSON.stringify(L.EARLY), L.LAYOUTS[CURNAME].n.join(), L.HEAT, L.LOCK_FIRST].join('|'); if (KINDC[key]) return KINDC[key].slice();
    var n = squadSize(i), out = [], k;
    var cf = W.majority ? 1 : (W.counterFrom || W.fromSquad); if (i + 1 < cf) { for (k = 0; k < n; k++) out.push('PATROL'); KINDC[key] = out; return out.slice(); }
    var rot = COUNTERS.slice(); for (k = rot.length - 1; k > 0; k--) { var j = Math.floor(hrand(seed, 950, k, 1) * (k + 1)), t = rot[k]; rot[k] = rot[j]; rot[j] = t; }
    // round 11 COMMANDER MIX: with chance CMD_LEAN a squad's majority is one of the commander's two favored kinds (in turn); else the seeded rotation of the other counters. Fixed per commander, never the build.
    var rest = rot.filter(function (x) { return mix.indexOf(x) < 0; }), lean = mix.length && hrand(seed, 970, i, 3) < L.CMD_LEAN, mixN = 0; for (k = cf - 1; k < i; k++) if (mix.length && hrand(seed, 970, k, 3) < L.CMD_LEAN) mixN++;
    var maj = W.majority || (lean ? mix[(mixN + Math.floor(hrand(seed, 971, 0, 4) * mix.length)) % mix.length] : mix.length ? rest[(i - (cf - 1) - mixN) % rest.length] : rot[(i - (cf - 1)) % rot.length]), nMaj = W.majority ? Math.min(n, Math.max(Math.floor(n / 2) + 1, Math.round(n * Math.min(1, W.forcedShare * W.heat)))) : Math.max(1, Math.round(n * Math.min(1, (lean && L.CMD_SHARE ? L.CMD_SHARE : W.majShare) * W.heat))), nOth = Math.round(n * Math.min(1, W.otherShare * W.heat));
    if (nMaj + nOth > n) nOth = Math.max(0, n - nMaj);
    for (k = 0; k < nMaj; k++) out.push(maj);
    var others = rot.filter(function (x) { return x !== maj; });
    for (k = 0; k < nOth; k++) { var o = others[Math.floor(hrand(seed, 960 + i, k, 2) * others.length)]; if (out.filter(function (x) { return x === o; }).length + 1 >= nMaj) o = others[(others.indexOf(o) + 1) % others.length]; out.push(o); }
    while (out.length < n) out.push('PATROL');
    var kinds = {}; out.forEach(function (x) { kinds[x] = 1; }); if (i + 1 >= W.fromSquad && Object.keys(kinds).length < W.minTypes && n >= W.minTypes) out[out.length - 1] = out[0] === 'PATROL' ? others[0] : 'PATROL';
    // round 10 TOWER HUNTERS: from squad HUNTER.from, every HUNTER.every squads, HUNTER.n of the squad's non-majority units (last first) become HUNTERs
    var H = L.HUNTER, EH = L.EARLY && L.EARLY.hunters === false && i < L.EARLY.waves; /* round 12b: no hunter in the early waves */ var gl = cmd === 'LOCKDOWN' && i >= lockFirst() && lockClassAt(seed, i) === 'GUNNER'; /* round 14: no hunter in a wave that locks the GUNNERs */ if (H && H.n > 0 && !EH && !gl && i >= H.from && (i - H.from) % Math.max(1, H.every) === 0) { var hn = 0; for (k = out.length - 1; k >= 0 && hn < H.n; k--) if (out[k] !== maj || (!W.majority && out.length === 1)) { out[k] = 'HUNTER'; hn++; } }
    KINDC[key] = out; return out.slice();
  }
  /** The corp briefing (known before the raid): per squad the unit kinds coming. */
  function briefing(seed, cmd) { var out = { squads: [] }, i; for (i = 0; i < nWaves(); i++) { var ks = squadKinds(seed, i, cmd), cn = {}; ks.forEach(function (x) { cn[x] = (cn[x] || 0) + 1; }); out.squads.push({ squad: i + 1, kinds: ks, counts: cn, finalPush: isFinalPush(i) }); } return out; }
  function unitMorale(s, kind, wave) { var lay = L.LAYOUTS[s.layout || CURNAME], E = L.EARLY, mc = E && wave < E.waves ? E.morale : lay.morale, m = mc[Math.min(wave, mc.length - 1)] * heatX('morale'); /* round 12: waves 1-3 use EARLY.morale */ return Math.max(1, Math.round(L.UNIT[kind] * m * L.WAVE.difficulty * (L.CMD_MORALE[s.cmd] || 1) * 10) / 10); }
  function unitArmor(s, wave) { var a = L.LAYOUTS[s.layout || CURNAME].armor; return a[Math.min(wave, a.length - 1)] || 0; }

  // ---- commanders and bonus rooftops ----
  var COMMANDERS = ['LOCKDOWN', 'DECOY', 'OVERWATCH', 'SIEGE'];
  var CMD_INFO = {
    LOCKDOWN: { sticker: 'padlock', rule: 'From wave ' + (lockFirst() + 1) + ', each pause one installation class is switched off for the next wave (a different class each pause); a switched-off SAPPER lays nothing new, but its armed traps stay (they do not re-arm while it is off). At a pause, ' + L.SHIELD_COST + ' relocation SHIELDS one installation of the locked class for the next wave. No hunter comes in a wave that locks the GUNNERs.' },
    DECOY: { sticker: 'mask', rule: 'Each pause extra credible threats appear beside the real squad: ghost groups drawn exactly like real ones. A ghost vanishes when it reaches its first junction.' },
    OVERWATCH: { sticker: 'rotor', rule: 'A helicopter watches a 2x2-block square; corp units inside take half the stops, walk-backs and morale damage. It moves each pause.' },
    SIEGE: { sticker: 'ram', rule: 'Trap freezes on corp units last x' + L.SIEGE_X + '.' },
    NONE: { sticker: 'none', rule: 'No commander (bench only).' }
  };
  var BONUS_INFO = { AMP: { sticker: 'amp', blurb: 'AMP: the installation on this rooftop hits ' + Math.round(L.BONUS_AMP * 100) + '% harder' }, OVERCLOCK: { sticker: 'bolt', blurb: 'OVERCLOCK: the installation on this rooftop recovers its cooldowns ' + Math.round(L.BONUS_SPEED * 100) + '% faster' } };
  /** Round 11: the commander's favored counter mix as text (fixed per commander): the kinds and the builds they counter. */
  function cmdMixText(cmd) { var m = (L.CMD_MIX && L.CMD_MIX[cmd]) || []; return m.length ? 'favors ' + m.join(' + ') + ' (counters ' + m.map(function (k) { return KIND_AXIS[k]; }).join(' and ') + ' builds; ' + Math.round(100 * L.CMD_LEAN) + '% of its squads are led by one of them)' : 'no favored mix'; }
  function commanderOf(seed) { return COMMANDERS[Math.floor(hrand(seed, 1200, 0, 0) * COMMANDERS.length)]; }
  function lockClassAt(seed, p) { var a = OPR.slice(), i; for (i = 3; i > 0; i--) { var j = Math.floor(hrand(seed, 1210, i, 3) * (i + 1)), x = a[i]; a[i] = a[j]; a[j] = x; } return a[((p % 4) + 4) % 4]; }
  function owSpotAt(seed, p) {
    var span = NBC - L.OW_SIZE + 1, prev = p > 0 ? owSpotAt(seed, p - 1) : null, salt, o = { r: 0, c: 0 };
    for (salt = 0; salt < 30; salt++) { o = { r: Math.floor(hrand(seed, 1220 + p, salt, 6) * span), c: Math.floor(hrand(seed, 1220 + p, salt, 7) * span) }; if (!prev || o.r !== prev.r || o.c !== prev.c) break; }
    return o;
  }
  function inOverwatch(s, u) {
    if (!s.ow) return false; var a = nrc(u.node), pos = { r: a.r, c: a.c };
    if (u.seg !== null && u.to !== null) { var b = nrc(u.to), t = Math.min(1, u.prog / segLen(s, u.seg)); pos.r = a.r + (b.r - a.r) * t; pos.c = a.c + (b.c - a.c) * t; }
    return pos.r >= s.ow.r && pos.r <= s.ow.r + L.OW_SIZE && pos.c >= s.ow.c && pos.c <= s.ow.c + L.OW_SIZE;
  }
  function validBlock(b) { return b >= 0 && b < NB && BLOCKSEGS[b].length > 0; }
  function bonusRooftops(seed) {
    var ok = [], b, out = {}; for (b = 0; b < NB; b++) if (validBlock(b)) ok.push(b);
    var n = L.BONUS_N[0] + Math.floor(hrand(seed, 1300, 1, 1) * (L.BONUS_N[1] - L.BONUS_N[0] + 1)), k;
    for (k = 0; k < n && ok.length; k++) { var i = Math.floor(hrand(seed, 1301, k, 2) * ok.length), kind = k === 0 ? 'AMP' : k === 1 ? 'OVERCLOCK' : (hrand(seed, 1302, k, 3) < 0.5 ? 'AMP' : 'OVERCLOCK'); out[ok.splice(i, 1)[0]] = kind; }
    return out;
  }
  /** Round 10: the wave a board is set for (0-based): at setup and at a pause the coming wave, while it runs (or after) the running wave. */
  function curPause(s) { return s.phase === 'setup' || s.phase === 'plan' ? s.squadNext : Math.max(0, s.squadNext - 1); }
  function ensure(s) { if (s && s.layout) useLayout(s.layout); }

  // ---- installations, stacks, combos ----
  var RANK = { C: 1, U: 2, R: 3 };
  function instIds(levels) { var o = []; OPR.forEach(function (c) { for (var i = 1; i <= levels[c]; i++) o.push(OPS[c].tag + i); }); return o; }
  function totalLevels(levels) { var n = 0; OPR.forEach(function (o) { n += levels[o]; }); return n; }
  function fullDecks() { var o = {}; OPR.forEach(function (k) { var d = STARTER[k].slice(), pool = CARD_LIST.filter(function (c) { return c.cls === k && d.indexOf(c.id) < 0; }).sort(function (a, b) { return RANK[b.rar] - RANK[a.rar] || (a.id < b.id ? -1 : 1); }); while (d.length < L.DECK_MAX && pool.length) d.push(pool.shift().id); o[k] = d; }); return o; }
  function starterDecks() { var o = {}; OPR.forEach(function (k) { o[k] = STARTER[k].slice(); }); return o; }
  function ringOfType(s, t) { return TYPE_CLASS[t]; }
  /** The effective upgrades of every class, rebuilt from the picks: one entry per family, its strength from the stack (effStr), n = picks (n >= CAP_AT is the capstone). */
  function rebuild(s) {
    TYPE_LETTERS.forEach(function (t) {
      var by = {};
      s.owned[t].forEach(function (p) { var e = by[p.fam]; if (!e) e = by[p.fam] = { n: 0, sum: 0, best: p }; e.n++; e.sum += p.str; if (p.alt) e.alt = p.alt; if (RANK[p.rar] >= RANK[e.best.rar]) e.best = p; });
      s.stack[t] = FAMILY_ORDER.filter(function (f) { return !!by[f]; }).map(function (f) { var e = by[f]; return { card: e.best.card, fam: f, cls: FAMILIES[f].cls, axis: FAMILIES[f].axis, rar: e.best.rar, str: effStr(e.sum, e.n), n: e.n, cap: e.n >= L.CAP_AT, alt: e.n >= L.CAP_AT ? e.alt || 1 : 0, type: t }; });
    });
  }
  function famOf(s, cls, fam) { var st = s.stack[CLASS_TYPE[cls]]; for (var i = 0; i < st.length; i++) if (st[i].fam === fam) return st[i]; return null; }
  function capOf(s, cls, fam) { var w = famOf(s, cls, fam); return !!(w && w.cap); }
  /** Round 14: the family's first (capA) or second (capB) capstone effect is on. */
  function capA(w) { return !!(w && w.cap && w.alt !== 2); }
  function capB(w) { return !!(w && w.cap && w.alt === 2); }
  function hasFam(s, t, fam) { return s.stack[t].some(function (w) { return w.fam === fam; }); }
  function famCount(s, t, fam) { return s.owned[t].filter(function (p) { return p.fam === fam; }).length; }
  function placed(s) { return s.insts.filter(function (i) { return s.ops[i] !== null; }); }
  function mine(s, op) { var b = s.ops[op]; return b === null || b === undefined ? [] : BLOCKSEGS[b]; }
  function zoneOf(b) { return BLOCKSEGS[b] || []; }
  function within(s, op, area) { var b = s.ops[op]; return b === null || b === undefined ? [] : streetsWithin(b, Math.max(0, Math.min(3, area))); }
  /** The junctions two installations' rooftops share. */
  function sharedNodes(s, a, b) { if (s.ops[a] === null || s.ops[b] === null) return []; var na = blockNodes(s.ops[a]), nb = blockNodes(s.ops[b]); return na.filter(function (x) { return nb.indexOf(x) >= 0; }); }
  /** The streets of two installations' zones that touch a junction their rooftops share. */
  function shared(s, a, b) { var ns = sharedNodes(s, a, b); if (!ns.length) return []; var out = []; mine(s, a).concat(mine(s, b)).forEach(function (sg) { if (out.indexOf(sg) < 0 && (ns.indexOf(SEGBY[sg].a) >= 0 || ns.indexOf(SEGBY[sg].b) >= 0)) out.push(sg); }); return out.sort(); }
  function acts(s, op) { return s.ops[op] !== null && s.ops[op] !== undefined && !s.off[op]; }
  /** The streets where combo `kind` is built: an installation of the class owning family 1 and one of the class owning family 2 whose rooftops share a junction. */
  function comboStreets(s, kind, actingOnly) {
    var g = COMBO_SIG[kind], out = [];
    s.insts.forEach(function (i) {
      if (s.ops[i] === null || (actingOnly && !acts(s, i)) || !hasFam(s, s.itype[i], g[0])) return;
      s.insts.forEach(function (j) { if (i === j || s.ops[j] === null || (actingOnly && !acts(s, j)) || !hasFam(s, s.itype[j], g[1])) return; shared(s, i, j).forEach(function (x) { if (out.indexOf(x) < 0) out.push(x); }); });
    });
    return out.sort();
  }
  var MEMO = typeof WeakMap !== 'undefined' ? new WeakMap() : null;
  function liveCombos(s) {
    var key = s.tick + '/' + s.ver + '/' + s.phase, m = MEMO && MEMO.get(s); if (m && m.key === key) return m.v;
    var o = {}; if (!s.noCombos) Object.keys(COMBO_PAIRS).forEach(function (k) { var sg = comboStreets(s, k, true); if (sg.length) o[k] = sg; }); if (MEMO) MEMO.set(s, { key: key, v: o }); return o;
  }
  function comboOn(s, kind, seg) { var l = liveCombos(s)[kind]; return !!l && l.indexOf(seg) >= 0; }
  function combosLive(s) { var l = liveCombos(s); return Object.keys(COMBO_PAIRS).filter(function (k) { return l[k]; }).map(function (k) { return { kind: k, name: COMBOS[k], fams: COMBO_SIG[k], segs: l[k] }; }); }
  function comboStatus(s, kind) {
    var g = COMBO_SIG[kind], has = [0, 1].map(function (k) { return TYPE_LETTERS.filter(function (t) { return hasFam(s, t, g[k]) && s.insts.some(function (i) { return s.itype[i] === t && s.ops[i] !== null; }); }); });
    var segs = liveCombos(s)[kind] || [], st = segs.length ? 'live' : has[0].length && has[1].length ? 'apart' : has[0].length || has[1].length ? 'one' : 'none';
    return { kind: kind, name: COMBOS[kind], fams: g, state: st, need: st === 'one' ? (has[0].length ? g[1] : g[0]) : null, segs: segs, types: has };
  }
  function comboFire(s, kind, seg, key, text) { s.comboAt[seg] = { name: COMBOS[kind], tick: s.tick }; if (!s.comboSeen[key]) { s.comboSeen[key] = 1; log(s, 'combo', 'COMBO ' + COMBOS[kind] + ': ' + text); s.comboFired[kind] = (s.comboFired[kind] || 0) + 1; } }
  function densest2x2(s) {
    var best = [], r, c; for (r = 0; r < NBC - 1; r++) for (c = 0; c < NBC - 1; c++) { var bl = [r * NBC + c, r * NBC + c + 1, (r + 1) * NBC + c, (r + 1) * NBC + c + 1], m = s.insts.filter(function (i) { return s.ops[i] !== null && bl.indexOf(s.ops[i]) >= 0; }); if (m.length > best.length) best = m; }
    return best;
  }
  /** Round 9: the DOCTRINE (breadth capstone) this build has unlocked, or null: every class holds a family; the axis with the most picks (ties by AXES order, SUPPORT last). */
  function doctrineOf(s) {
    if (!TYPE_LETTERS.every(function (t) { return s.stack[t].length > 0; })) return null;
    var n = {}, best = null; TYPE_LETTERS.forEach(function (t) { s.stack[t].forEach(function (w) { n[w.axis] = (n[w.axis] || 0) + w.n; }); });
    AXES.concat(['SUPPORT']).forEach(function (a) { if (n[a] && (!best || n[a] > n[best])) best = a; }); return best;
  }
  function doc(s, axis) { return s.doctrine === axis ? L.DOCTRINE[axis] : 0; }
  /** Recompute what each class carries, the commander's rule for this pause, the barricades and the signs that stand. */
  /** The first pause LOCKDOWN locks a class at: LOCK_FIRST, or (round 12b, EARLY.lock false) not before the wave after the early waves. */
  function lockFirst() { var E = L.EARLY; return Math.max(L.LOCK_FIRST, E && E.lock === false ? E.waves : 0); }
  function refresh(s) {
    ensure(s); s.ver = ++VERSEQ; rebuild(s); s.off = {}; s.lock = null; s.ow = null;
    var p = curPause(s);
    s.shield = !s.noCombos && comboStreets(s, 'FIREWALL', false).length > 0;
    if (s.cmd === 'LOCKDOWN' && p >= lockFirst()) { s.lock = lockClassAt(s.spinSeed, p); if (!s.shield) s.insts.forEach(function (i) { if (s.ops[i] !== null && s.cls[i] === s.lock && !shielding(s, i)) s.off[i] = 1; }); }
    Object.keys(s.hunted || {}).forEach(function (i) { if (p <= s.hunted[i]) s.off[i] = 1; }); // round 10: a hunted installation stays off through wave s.hunted[i]
    if (s.cmd === 'OVERWATCH') s.ow = owSpotAt(s.spinSeed, p);
    s.doctrine = doctrineOf(s);
    if (s.phase === 'setup' || s.phase === 'plan') { plantTraps(s); trimSigns(s); }
    s.ver = ++VERSEQ;
  }
  /** Round 12 (designer 2 A): relocations allowed per pause (a bench raid may set opts.moves). */
  function movesCap(s) { return s.movesPer !== null && s.movesPer !== undefined ? s.movesPer : L.MOVES_PER_PAUSE; }
  /** Round 14: this installation is SHIELDED from LOCKDOWN's lock in the current wave. */
  function shielding(s, i) { return !!(s.shieldOn && s.shieldOn.inst === i && s.shieldOn.wave === curPause(s)); }
  /** The installations a SHIELD can keep on this pause ([] when none, no lock, or no relocation left). */
  function shieldable(s) { if (s.phase !== 'plan' || s.cmd !== 'LOCKDOWN' || !s.lock || s.shield || s.movesLeft < L.SHIELD_COST || (s.shieldOn && s.shieldOn.wave === curPause(s))) return []; var p = curPause(s); return s.insts.filter(function (i) { return s.cls[i] === s.lock && s.ops[i] !== null && !(s.hunted[i] >= p); }); }
  /** SHIELD (LOCKDOWN): SHIELD_COST relocations keep one installation of the locked class working in the next wave (one a wave; Undo takes it back). */
  function shieldInst(s, id) {
    if (s.phase !== 'plan') return 'A SHIELD is raised at a pause.'; if (s.cmd !== 'LOCKDOWN' || !s.lock) return 'No class is locked in the next wave.'; if (s.shield) return 'FIREWALL already keeps every installation on.';
    if (s.shieldOn && s.shieldOn.wave === curPause(s)) return s.shieldOn.inst + ' is already shielded (one a wave).'; if (s.movesLeft < L.SHIELD_COST) return 'A SHIELD costs ' + L.SHIELD_COST + ' relocation' + (L.SHIELD_COST === 1 ? '' : 's') + ': none left this pause.';
    if (s.cls[id] !== s.lock || s.ops[id] === null) return 'Pick a placed ' + s.lock + ' (the locked class).'; if (shieldable(s).indexOf(id) < 0) return id + ' was switched off by a hunter: a SHIELD does not bring it back.';
    snap(s); s.movesLeft -= L.SHIELD_COST; s.shieldOn = { inst: id, wave: curPause(s) }; s.shieldsUsed++; refresh(s); log(s, 'land', 'SHIELD on ' + id + ': LOCKDOWN does not switch it off in wave ' + (s.squadNext + 1) + ' (' + L.SHIELD_COST + ' relocation spent, ' + s.movesLeft + ' left).'); return '';
  }
  /** Relocations left this pause (setup: unlimited, null). */
  function movesLeft(s) { return s.phase === 'plan' ? s.movesLeft : null; }

  // ---- state ----
  /** Setup phase: place the installations (N = sum of operative levels). opts: {layout, commander, levels, bonus, noPicks, noCombos, grant: [{fam, x}], boost: {fam: {piece: delta}}, measure}. */
  function newRaid(seed, decks, opts) {
    opts = opts || {}; var lay = opts.layout || LAYOUT_NAMES[Math.floor(hrand(seed, 1100, 0, 0) * LAYOUT_NAMES.length)]; useLayout(lay); var levels = {}; OPR.forEach(function (k) { levels[k] = opts.levels && opts.levels[k] !== undefined ? opts.levels[k] : L.LEVEL0; });
    var n = totalLevels(levels), ids = instIds(levels), s = { seed: seed, spinSeed: seed, tick: 0, phase: 'setup', squadNext: 0, units: [], nextUid: 1, traps: {}, signs: {}, doctrine: null,
      levels: levels, n: n, insts: ids, ops: {}, itype: {}, decks: decks ? JSON.parse(JSON.stringify(decks)) : starterDecks(), off: {}, cd: {}, cls: {}, trapTarget: {},
      offers: [], decided: false, pickedId: null, rerolls: 0, owned: { A: [], D: [], H: [], S: [] }, puid: 0, ver: 0, spins: [], layout: lay, noPicks: !!opts.noPicks, noCombos: !!opts.noCombos, cmd: opts.commander || commanderOf(seed),
      bonus: null, lock: null, ow: null, shield: false, hits: [], rep: freshRep(), segRep: freshRep(), snaps: [], arrival: null, arriver: null, burned: 0, burn0: 0, unitsTotal: 0, cacheArr: {}, fired: [], acts: [], burnSeg: {}, noted: {},
      comboAt: {}, comboSeen: {}, comboFired: {}, result: null, log: [], recaps: [], stack: { A: [], D: [], H: [], S: [] }, roundT0: 0, entries: [], boost: opts.boost || null, measure: !!opts.measure, firstArrival: null, burnDone: null, pushAt: null, routs: 0, outposts: {}, outpostsOn: opts.outposts === undefined ? !!L.OUTPOST.on : !!opts.outposts, outpostSpawns: 0, trapsFired: 0, signTakes: 0, ghostsSeen: 0, pausesRun: 0, comboPauses: 0, vulnNow: {}, slowNow: {}, rateNow: {},
      burnedSt: {}, burnedNew: {}, barMet: 0, exitOpen: false, holding: false, holdBase: 0, exitLog: [], shieldOn: null, shieldsUsed: 0, heldWaves: [], banked: [], prizesLost: [], riders: [], closest: [], hunted: {}, hunts: 0, huntEscapes: 0, movesPer: opts.moves === undefined ? null : opts.moves, movesLeft: 0, movesMade: 0, cascadeRouts: 0, cascadeHits: 0, cascadeAt: {}, signLost: {}, signsStripped: 0, stripAt: {}, synHits: 0, synMiss: 0, routsByWave: [], slowPrev: {}, offTally: { lock: 0, hunt: 0 }, waveOpen: false, waveEnds: [], routedHome: 0, outpostLeft: 0, guaranteed: 0, rejoin: [], rejoined: 0, heldLoss: 0 };
    s.unitsTotal = unitsTotal(s); // round 10c: known at raid start from the fixed wave rules
    OPR.forEach(function (c) { ids.filter(function (i) { return i.charAt(0) === OPS[c].tag; }).forEach(function (i) { s.cls[i] = c; s.itype[i] = CLASS_TYPE[c]; s.ops[i] = null; s.cd[i] = {}; }); });
    s.bonus = opts.bonus ? (Array.isArray(opts.bonus) ? opts.bonus.reduce(function (a, x) { a[x.block] = x.kind; return a; }, {}) : opts.bonus) : bonusRooftops(seed);
    (opts.grant || []).forEach(function (g) { var cls = FAMILIES[g.fam].cls, card = CARD_LIST.filter(function (c) { return c.fam === g.fam; })[0]; for (var k = 0; k < (g.n || 1); k++) s.owned[CLASS_TYPE[cls]].push({ uid: ++s.puid, card: card.id, fam: g.fam, cls: cls, rar: card.rar, str: g.x, type: CLASS_TYPE[cls], pause: 0 }); });
    log(s, 'setup', 'SETUP (' + lay + ', ' + nWaves() + ' waves, ' + (nWaves() - 1) + ' pauses, commander ' + s.cmd + '): place ' + n + ' installations on rooftops (' + OPR.map(function (c) { return levels[c] + ' ' + c; }).join(', ') + '); move them as often as you like. SAPPERs lay traps; signs come from SIGNAL picks. Start runs wave 1; every wave plays out fully, then a pause with offers.'); refresh(s);
    return s;
  }
  function freshRep() { var o = {}; OPR.forEach(function (k) { o[k] = { stop: 0, morale: 0, routs: 0, rev: 0, slow: 0, freeze: 0, signs: 0, burn: 0 }; }); return o; }
  function bump(s, cls, key, n) { if (!cls || !s.rep[cls]) return; s.rep[cls][key] += n; s.segRep[cls][key] += n; }
  function closeSegment(s) {
    var rec = {};
    log(s, 'burn', 'BURN this wave (ticks ' + s.roundT0 + ' to ' + s.tick + '): ' + (s.burned - s.burn0) + ' unit' + (s.burned - s.burn0 === 1 ? '' : 's') + ' routed; ' + s.burned + ' of ' + s.unitsTotal + ' so far (' + Math.round(100 * burnShare(s)) + '%; ' + Math.round(100 * neededShare(s)) + '% burn needed to leave clean).');
    s.burn0 = s.burned; OPR.forEach(function (k) { var x = s.segRep[k]; rec[k] = {}; Object.keys(x).forEach(function (f) { rec[k][f] = r2(x[f]); }); }); s.recaps.push({ tick: s.tick, rec: rec }); s.segRep = freshRep();
  }
  /** Round 13: the spawns of wave i as the screen shows them, by junction: under DECOY the ghost groups stand among the real ones, unmarked. [{kind, node, atOutpost}] */
  function drawnSpawns(s, i) { return waveSpawns(s, i, spawnPlan(s, i)).map(function (x) { return { kind: x.kind, node: x.node, atOutpost: !!x.p.outpost }; }); }
  /** Every unit wave i puts on the map, ghosts included; under DECOY in junction order, so neither the order nor the unit numbers give a ghost away. */
  function waveSpawns(s, i, plan) {
    var list = plan.map(function (p) { return { p: p, kind: p.kind, node: p.node, ghost: false }; }), ents = entriesAt(entSeed(s, i), i), kinds = waveKinds(s, i);
    if (s.cmd === 'DECOY') { decoyEntriesAt(s.spinSeed, i).forEach(function (e, g) { kinds.forEach(function (t, k) { if (k % ents.length === g % ents.length) list.push({ p: {}, kind: t, node: e, ghost: true }); }); }); list = list.map(function (x, k) { x.k = k; return x; }).sort(function (a, b) { return a.node - b.node || a.k - b.k; }); }
    return list;
  }
  function spawnUnit(s, kind, node, squad, ghost) {
    var w = squad - 1, u = { id: s.nextUid++, type: kind, squad: squad, entry: node, node: node, seg: null, to: null, prog: 0, came: null, stop: 0, stopKind: null, stopBy: null, immune: 0, rev: 0, routed: false,
      morale: unitMorale(s, kind, w), mmax: unitMorale(s, kind, w), armor: unitArmor(s, w), panic: null, linger: null, hotSeg: null, hotN: 0, signed: {}, noBack: null, atSite: false, out: 0, ghost: !!ghost, spawnT: s.tick, sp: speedOf(w), rallies: 0, jamRev: 0, chainPin: 0, revImmune: 0 };
    s.units.push(u); return u;
  }
  /** Round 10: wave i comes on: its units spawn (entries and taken outposts; DECOY ghosts beside them) and it runs until every unit of it is resolved. */
  function startWave(s) {
    var i = s.squadNext++, kinds = waveKinds(s, i), plan = spawnPlan(s, i);
    s.phase = 'run'; refresh(s); s.offTally.lock += Object.keys(s.off).filter(function (x) { return !(s.hunted[x] >= i); }).length; s.offTally.hunt += Object.keys(s.off).filter(function (x) { return s.hunted[x] >= i; }).length;
    s.entries = entriesAt(entSeed(s, i), i); var list = waveSpawns(s, i, plan);
    list.forEach(function (x) { var p = x.p, u = spawnUnit(s, x.kind, x.node, i + 1, x.ghost); if (x.ghost) return; u.rider = !!p.rider; if (p.outpost) u.morale = u.mmax = Math.round(10 * u.mmax * L.OUTPOST_MORALE) / 10; /* round 14 */ if (p.rejoin) { u.fromOutpost = true; u.rejoin = p.uid; s.rejoined++; } else if (p.outpost) { u.fromOutpost = true; s.outpostSpawns++; } });
    var rj = plan.filter(function (p) { return p.rejoin; }); if (rj.length) log(s, 'outpost', 'FINAL PUSH grows: ' + rj.length + ' unit' + (rj.length > 1 ? 's' : '') + ' that took an outpost rejoin' + (rj.length > 1 ? '' : 's') + ' it at the outpost' + (rj.length > 1 ? 's' : '') + ' (' + rj.map(function (p) { return p.kind + ' #' + p.uid + ' at ' + p.node; }).join(', ') + ').');
    var fromOut = plan.filter(function (p) { return p.outpost && !p.rejoin; }); if (fromOut.length) log(s, 'outpost', 'OUTPOST: ' + fromOut.length + ' unit' + (fromOut.length > 1 ? 's' : '') + ' of wave ' + (i + 1) + ' enter' + (fromOut.length > 1 ? '' : 's') + ' at the taken outpost' + (takenOutposts(s).length > 1 ? 's' : '') + ' (' + fromOut.map(function (p) { return p.kind + ' at ' + p.node; }).join(', ') + ').');
    s.snaps = []; s.phase = 'run'; s.waveOpen = true; s.roundT0 = s.tick; s.burn0 = s.burned;
    log(s, 'squad', 'WAVE ' + (i + 1) + ' of ' + nWaves() + (isFinalPush(i) ? ' (the FINAL PUSH)' : '') + ' comes on (' + kinds.join(', ') + ')' + (s.holding ? ': a HELD wave' : '') + '; it plays out until every unit has routed home, taken an outpost or reached the site.');
  }
  /** Round 10: every unit of the running wave is resolved: the pause opens (offers), or after the last wave the raid ends CLEAN (every wave held; the cell burns the rest in the quiet). */
  function endWave(s) {
    var b0 = s.burn0; s.waveOpen = false; s.units.forEach(function (u) { if (u.ghost && !u.out) u.out = s.tick; }); closeSegment(s); s.waveEnds.push(r2(burnShare(s)));
    var i = s.squadNext - 1, gone = s.units.filter(function (u) { return u.squad === i + 1 && !u.ghost; }), home = gone.filter(function (u) { return u.home; }).length, op = gone.filter(function (u) { return u.tookOutpost; }).length, hu = gone.filter(function (u) { return u.hunted; }).length;
    log(s, 'squad', 'WAVE ' + (i + 1) + ' HELD at tick ' + s.tick + ': ' + home + ' routed home' + (op ? ', ' + op + ' took an outpost' : '') + (hu ? ', ' + hu + ' hunter' + (hu > 1 ? 's' : '') + ' switched an installation off' : '') + '; ' + Math.round(100 * burnShare(s)) + '% burned, ' + Math.round(100 * neededShare(s)) + '% needed.');
    var bdone = burnReached(s); if (s.measure) { if (bdone && s.burnDone === null) s.burnDone = s.tick; if (s.squadNext >= nWaves()) return; }
    else {
      burnStreets(s);
      if (!s.barMet && bdone && s.burned > b0) s.barMet = s.squadNext; // the bar met by this wave's routs (an escaped hunter or a routed FORENSICS can tip it)
      if (s.holding) { var pz = prizeOf(i); s.banked.push(pz); s.heldWaves.push(i + 1); s.holding = false; log(s, 'end', 'WAVE ' + (i + 1) + ' HELD for the prize: ' + pz.key + ' banked (' + pz.text + '). Banked so far: ' + s.banked.map(function (p) { return p.key; }).join(', ') + '.'); }
      if (s.squadNext >= nWaves()) return finish(s, s.barMet ? 'burn' : 'held'); s.exitOpen = s.squadNext >= exitFrom();
    }
    s.snaps = []; s.phase = 'plan'; s.movesLeft = movesCap(s); // round 12: the relocations of this pause
    log(s, 'squad', 'PAUSE ' + s.squadNext + ' of ' + (nWaves() - 1) + ': wave ' + (s.squadNext + 1) + (isFinalPush(s.squadNext) ? ' (the FINAL PUSH)' : '') + ' is next (' + waveKinds(s, s.squadNext).join(', ') + '). Four offers from the class pools: pick one, relocate up to ' + movesCap(s) + ' installation' + (movesCap(s) === 1 ? '' : 's') + ', aim traps and place signs, then Run.');
    spin(s, s.squadNext - 1); if (s.exitOpen) log(s, 'end', 'THE EXIT: ' + leaveText(s) + ' ' + holdText(s));
  }
  /** Round 13: the prize for holding wave i (0-based): PRIZES by how many waves come after it (the last entry repeats for earlier waves). */
  function prizeOf(i) { var k = Math.min(L.PRIZES.length - 1, nWaves() - 1 - i); return L.PRIZES[k]; }
  /** Round 14 THE EXIT LADDER: the first pause (1-based, = waves played) that offers LEAVE or HOLD. */
  function exitFrom() { return Math.ceil(nWaves() * L.EXIT_FROM - 1e-9); }
  /** The share still to go if you LEAVE now (0 = clean: the bar was met by routs in a wave). */
  function leaveShare(s) { return s.barMet ? 0 : Math.max(0.01, shortShare(s)); }
  /** The share an arrival in a held wave counts as: one tier worse than LEAVE at share `ls` would have been. */
  function arriveShare(ls) { return ls <= 1e-9 ? L.ARRIVE_CLEAN : Math.min(1, ls + L.ARRIVE_STEP); }
  function exitName(sh) { var t = tierOf(sh); return t.name + (sh > 0 ? ' (' + lostOf(sh) + ' integrity)' : ''); }
  /** The two choices of the ladder, one plain line each: the rules' outcome of each button, no forecast. */
  function leaveText(s) { return 'LEAVE: ' + exitName(leaveShare(s)) + (s.banked.length ? ', keep ' + s.banked.map(function (p) { return p.key; }).join(', ') : '') + '.'; }
  function holdText(s) { return 'HOLD wave ' + (s.squadNext + 1) + (isFinalPush(s.squadNext) ? ' (the final push)' : '') + ': play for ' + prizeOf(s.squadNext).key + '; a unit at the site = ' + exitName(arriveShare(s.holding ? s.holdBase : leaveShare(s))) + (s.banked.length ? ', prizes lost' : ', no prize') + '.'; }
  /** The ladder is open and this pause has no choice yet. */
  function mustChoose(s) { return s.phase === 'plan' && s.exitOpen && !s.holding; }
  var CHOOSE = 'LEAVE or HOLD first (the exit is open from the halfway pause on).';
  function logExit(s, choice) { s.exitLog.push({ pause: s.squadNext, waves: nWaves(), burn: r2(burnShare(s)), share: r2(leaveShare(s)), choice: choice, banked: s.banked.length }); }
  /** LEAVE: the raid ends at the tier of the share still to go right now (clean once the bar is met); the banked prizes are kept. */
  function leave(s) { if (s.phase !== 'plan' || !s.exitOpen) return 'The exit opens at the pause after wave ' + exitFrom() + '.'; if (s.holding) return 'You chose to hold this wave (Undo takes it back).'; logExit(s, 'leave'); finish(s, s.barMet ? 'burn' : 'leave'); return ''; }
  /** HOLD: the next wave is played for its prize and its routs; a unit at the site then costs one tier more than leaving now. */
  function hold(s) { if (s.phase !== 'plan' || !s.exitOpen) return 'There is nothing to hold yet: the exit opens at the pause after wave ' + exitFrom() + '.'; if (s.holding) return 'You already hold this wave.'; snap(s); s.holdBase = leaveShare(s); logExit(s, 'hold'); s.holding = true; log(s, 'end', 'YOU HOLD wave ' + (s.squadNext + 1) + ' for ' + prizeOf(s.squadNext).key + '.'); return ''; }
  function entSeed(s, i) { return s.entryAlt && i > s.entryKnown ? s.seed + s.entryAlt : s.seed; }
  function clone(s) { var c = JSON.parse(JSON.stringify(s, function (k, v) { return k === 'snaps' ? undefined : v; })); c.snaps = []; c.log = []; return c; }
  function snap(s) { s.snaps.push(JSON.stringify(s, function (k, v) { return k === 'snaps' ? undefined : v; })); }
  function undo(s) { if ((s.phase !== 'plan' && s.phase !== 'setup') || !s.snaps.length) return false; var keep = { log: s.log, spins: s.spins }, o = JSON.parse(s.snaps.pop()); for (var k in o) s[k] = o[k]; for (k in keep) s[k] = keep[k]; return true; }
  function liveUnits(s) { return s.units.filter(function (u) { return !u.atSite && !u.out; }); }
  function realUnits(s) { return s.units.filter(function (u) { return !u.atSite && !u.out && !u.ghost; }); }
  function squadNav(s, squad) { for (var i = 0; i < s.units.length; i++) { var u = s.units[i]; if (u.squad === squad && u.type === 'NAV' && !u.out && !u.atSite && !u.ghost) return true; } return false; }
  /** The streets a unit stands on: its street, or at a junction every street that meets there. */
  function unitStreets(u) { return u.seg !== null ? [u.seg] : ADJ[u.node].map(function (e) { return e.seg; }); }
  function shareStreet(a, b) { var sa = unitStreets(a), sb = unitStreets(b); for (var i = 0; i < sa.length; i++) if (sb.indexOf(sa[i]) >= 0) return true; return false; }
  /** Round 9 (designer): only the NAV itself ignores signs and detour traps; it shields no other unit. Returns the unit if it is a NAV, else null. */
  function navOf(s, u) { return u.type === 'NAV' ? u : null; }
  function shielded(s, u) { return !!navOf(s, u); }
  function viewOf(s, u) { return { kind: u.type, nav: u.type === 'NAV' }; }

  // ---- setup ----
  function place(s, b, cls) {
    ensure(s); if (s.phase !== 'setup') return 'Installations are placed before the first pause (later they move).'; if (!validBlock(b)) return 'Pick a block rooftop that has streets round it.';
    if (OPR.indexOf(cls) < 0) return 'Pick a class.';
    for (var k in s.ops) if (s.ops[k] === b) return 'There is already an installation on that rooftop.';
    var id = s.insts.filter(function (i) { return s.cls[i] === cls && s.ops[i] === null; })[0]; if (!id) return 'All ' + s.levels[cls] + ' ' + cls + ' installations are placed (a class has as many as its operative\'s level).';
    snap(s); s.ops[id] = b; s.trapTarget[id] = null; refresh(s); return '';
  }
  function unplace(s, b) { ensure(s); if (s.phase !== 'setup') return 'Installations only come back at setup (later they move).'; var id = s.insts.filter(function (i) { return s.ops[i] === b; })[0]; if (!id) return 'Nothing there.'; snap(s); s.ops[id] = null; removeTraps(s, id); clearSignsOf(s, id); refresh(s); return ''; }
  function startRaid(s) {
    ensure(s); if (s.phase !== 'setup') return 'Already started.'; var left = s.insts.filter(function (i) { return s.ops[i] === null; }).length; if (left) return 'Place ' + left + ' more installation' + (left > 1 ? 's' : '') + ' first.';
    s.snaps = []; s.decided = true; s.pickedId = null; s.offers = []; return begin(s); // round 10: no pause before wave 1 (7-10 waves, 6-9 pauses); Start runs wave 1
  }
  function setCommander(s, name) { if (s.phase !== 'setup') return 'The commander is chosen at setup.'; if (COMMANDERS.indexOf(name) < 0 && name !== 'NONE') return 'No such commander.'; s.cmd = name; s.unitsTotal = unitsTotal(s); refresh(s); return ''; } // round 11: the commander's mix shapes the waves, so the raid's units are counted again

  // ---- the pause: offers and picks ----
  /** The families this raid already holds that can still take a pick (under FAM_CAP), in family order. */
  function heldFams(s) { var out = []; FAMILY_ORDER.forEach(function (f) { var t = CLASS_TYPE[FAMILIES[f].cls], n = famCount(s, t, f); if (n > 0 && n < L.FAM_CAP) out.push(f); }); return out; }
  /** Round 10: what one more pick of a family at strength `str` (k picks: the guaranteed capstone fills several) adds, piece by piece: {piece: amount added} (only pieces that grow). */
  function pickAdds(s, type, fam, str, k) {
    var ps = s.owned[type].filter(function (p) { return p.fam === fam; }), sum = 0, n = ps.length; ps.forEach(function (p) { sum += p.str; }); k = k || 1;
    var before = n ? famPieces(fam, effStr(sum, n), s) : null, after = famPieces(fam, effStr(sum + str * k, n + k), s), out = {};
    Object.keys(after).forEach(function (p) { var d = r2(after[p] - (before ? before[p] : 0)); if (d > 1e-9) out[p] = d; });
    if (fam === 'AIM' && L.CAP.AIM_AREA && n < L.CAP_AT && n + k >= L.CAP_AT) out.AREA = (out.AREA || 0) + L.CAP.AIM_AREA; // round 14: the capstone's reach
    if (fam === 'SIGNAL') { var sg = Math.min(L.SIGN_CAP - signsEarned(s), famAmt(s, 'SIGNAL', 'SIGN', str) * k); if (sg > 0) out.SIGN = sg; else delete out.SIGN; } // round 12: each SIGNAL pick adds its own signs (they build up, at most SIGN_CAP)
    return out;
  }
  /** Round 11: the burn-needed text a pick's depth cut adds ('' when none). */
  function depthText(c) { return c > 1e-9 ? ', -' + Math.round(100 * c) + '% burn needed' : ''; }
  /** Round 10: the one-line text of what a pick adds ("adds: +0.28 morale per tick on its streets, ..."), never what the stack becomes. */
  function addsText(fam, adds) {
    var parts = PIECES.filter(function (p) { return adds[p] !== undefined; }).map(function (p) { var v = adds[p]; return fam === 'SIGNAL' && p === 'AREA' ? 'sign reach +' + v : fam === 'SIGNAL' && p === 'STOP' ? 'a unit that takes a sign is jammed +' + v + ' ticks' : fam === 'BLAST' && p === 'MORALE' ? '+' + v + ' morale per freeze' : (fam === 'FOLLOW-UP' || fam === 'JAM') && p === 'MORALE' ? '+' + v + ' morale per stop' : fam === 'SIGNAL' && p === 'MORALE' ? '+' + v + ' morale on a unit that takes a sign' : (fam === 'CHILL' || fam === 'VIRUS') && p === 'OVER' ? '+' + v + ' morale per tick on the units it slows' : fam === 'DELAY' && p === 'COUNT' ? '+' + v + ' detour trap' + (v > 1 ? 's' : '') : fam === 'SIGNAL' && p === 'SIGN' ? '+' + v + ' sign' + (v > 1 ? 's' : '') + ' to place (signs stay up between pauses)' : PIECE_WORD[p](v); }).filter(function (t) { return t; });
    return parts.length ? 'adds: ' + parts.join(', ') : 'adds: its next step';
  }
  /** Round 10 OFFER POOL: a class's pool holds each family of its deck once, at its next step (the first step until you take it; taking a step removes it and adds the family's next, stronger step, up to its capstone). A step whose stats are all capped is never in the pool. [{fam, step, cap}] in family order. */
  function offerPool(s, op) {
    var t = CLASS_TYPE[op], fams = []; (s.decks[op] || []).forEach(function (id) { var f = CARDS[id] && CARDS[id].fam; if (f && FAMILIES[f].cls === op && fams.indexOf(f) < 0) fams.push(f); });
    if (!fams.length) fams = FAMILY_ORDER.filter(function (f) { return FAMILIES[f].cls === op; });
    return FAMILY_ORDER.filter(function (f) { return fams.indexOf(f) >= 0; }).map(function (f) { var n = famCount(s, t, f); return { fam: f, step: n + 1, cap: n + 1 === L.CAP_AT }; })
      .filter(function (o) { return o.step <= L.FAM_CAP && (o.cap || depthAdd(o.step - 1) > 0 || Object.keys(pickAdds(s, t, o.fam, L.STR.C)).length > 0); }); // round 11: a step that cuts the burn needed always adds something
  }
  /** The pause indexes (0-based) of the guaranteed capstone: the halfway pause and the last pause of the raid. */
  function halfPause() { return Math.max(0, Math.ceil((nWaves() - 1) / 2) - 1); }
  function lastPause() { return Math.max(0, nWaves() - 2); }
  /** The offers of a pause (rr = reroll count): one per class, each a seeded draw from that class's OFFER POOL (DUP_TILT: a held family weighs (1 + tilt)x more), its rarity drawn by OFFER_W (RARITY_TILT; never under a deck card of that family). With CAP_GUARANTEE on, at the halfway / last pause the held family nearest its capstone (most picks, then family order) is offered as its CAPSTONE instead of its class's draw. Seeded; never reads the corp side. */
  function drawOffers(s, pause, rr) {
    var sd = (s.spinSeed + hashId(s.layout + '/' + s.cmd)) | 0, out = [], CUR = ['C', 'U', 'R'], G = L.CAP_GUARANTEE || {}, guar = null;
    if ((G.half && pause === halfPause()) || (G.last && pause === lastPause())) FAMILY_ORDER.forEach(function (f) { var t = CLASS_TYPE[FAMILIES[f].cls], n = famCount(s, t, f); if (n > 0 && n < L.CAP_AT && (!guar || n > guar.n)) guar = { fam: f, n: n }; });
    function rw(c) { return L.OFFER_W[c] * Math.pow(1 + (L.RARITY_TILT || 0), RANK[c] - 1); } // RARITY_TILT: each rarity step weighs (1 + tilt)x more (0 = even odds)
    function rarity(k, floor) { var tot = 0, acc = 0, rar = 'R', q, x; CUR.forEach(function (c) { tot += rw(c); }); x = hrand(sd, pause, 30 + k, 13 + 5 * rr) * tot; for (q = 0; q < 3; q++) { acc += rw(CUR[q]); if (x < acc) { rar = CUR[q]; break; } } return RANK[rar] < RANK[floor] ? floor : rar; }
    OPR.forEach(function (op, k) {
      var fam, rar, q, pool, card, g = guar && FAMILIES[guar.fam].cls === op, step;
      if (g) { fam = guar.fam; rar = rarity(k, 'C'); step = L.CAP_AT; }
      else { var opts = offerPool(s, op); if (!opts.length) return; var ws = opts.map(function (o) { return o.step > 1 ? 1 + (L.OWN_TILT || 0) : 1; }), /* round 12 (designer 3 A): a family you own weighs (1 + OWN_TILT)x */ tot = ws.reduce(function (a, b) { return a + b; }, 0), x = hrand(sd, pause, 20 + k, 12 + 5 * rr) * tot, i = 0; while (i < opts.length - 1 && x >= ws[i]) { x -= ws[i]; i++; }
        fam = opts[i].fam; step = opts[i].step; var dk = (s.decks[op] || []).filter(function (id) { return CARDS[id] && CARDS[id].fam === fam; }).sort(), floor = dk.length ? CARDS[dk[Math.floor(hrand(sd, pause, 50 + k, 15 + 5 * rr) * dk.length)]].rar : 'C'; rar = rarity(k, floor); }
      for (q = RANK[rar] - 1; q >= 0; q--) { pool = CARD_LIST.filter(function (c) { return c.fam === fam && c.rar === CUR[q]; }).sort(function (a, b) { return a.id < b.id ? -1 : 1; }); if (pool.length) break; }
      card = pool[Math.floor(hrand(sd, pause, 40 + k, 14 + 5 * rr) * pool.length)];
      var rd = riderFor(s, pause, rr, k, step, card.rar, FAMILIES[card.fam].axis);
      var t = CLASS_TYPE[op], np = g ? L.CAP_AT - famCount(s, t, fam) : 1, adds = pickAdds(s, t, fam, card.str, np);
      out.push({ id: 'O' + (out.length + 1), op: op, fam: card.fam, axis: FAMILIES[card.fam].axis, cls: card.cls, rar: card.rar, str: card.str, card: card.id, type: t, step: step, picks: np, guaranteed: !!g, capstone: famCount(s, t, fam) + np >= L.CAP_AT, capEffects: famCount(s, t, fam) + np >= L.CAP_AT ? [CAPSTONE[card.fam], CAPSTONE2[card.fam]] : null, rider: rd, riderText: rd ? '+' + rd.n + ' ' + rd.kind + ' in wave ' + (rd.wave + 1) : '', adds: adds, burnCut: r2(depthCut(famCount(s, t, fam) + np) - depthCut(famCount(s, t, fam))), addsText: addsText(card.fam, adds) + depthText(depthCut(famCount(s, t, fam) + np) - depthCut(famCount(s, t, fam))) + (famCount(s, t, fam) + np >= L.CAP_AT ? '; CAPSTONE, choose one: (1) ' + CAPSTONE[card.fam] + '; (2) ' + CAPSTONE2[card.fam] : '') /* round 12 fix: the offer shows the capstone's effect */ + (g ? ' (the guaranteed capstone: ' + np + ' pick' + (np > 1 ? 's' : '') + ')' : '') });
    });
    return out;
  }
  /** Round 13 RIDER of a strong offer (step RIDER.minStep or deeper, or rarity RIDER.rar), or null: seeded by the deal, the pause, the reroll and the class; its kind is the counter of the offer's own axis (RIDER.kind), its wave one after the coming wave (the final push when none is left). It reads the offer only: never the board, the owned families or the commander. */
  function riderFor(s, pause, rr, k, step, rar, axis) {
    var C = L.RIDER; if (!C || !(C.share > 0) || (step < C.minStep && rar !== C.rar)) return null; var sd = (s.spinSeed + hashId(s.layout + '/' + s.cmd)) | 0; if (hrand(sd, pause, 60 + k, 16 + 5 * rr) >= C.share) return null;
    var lo = Math.min(nWaves() - 1, pause + 2), w = lo + Math.floor(hrand(sd, pause, 70 + k, 17 + 5 * rr) * (nWaves() - lo));
    return { kind: C.kind[axis], wave: w, n: step >= C.capStep ? C.capN : C.n };
  }
  function stackAfter(s, type, fam, addStr) { var ps = s.owned[type].filter(function (p) { return p.fam === fam; }), sum = addStr; ps.forEach(function (p) { sum += p.str; }); return effStr(sum, ps.length + 1); }
  /** Round 9: every piece reads as one addition or one multiplication. */
  var PIECE_WORD = { STOP: function (v) { return 'stop +' + r2(v) + ' ticks'; }, CHAIN: function (v) { return v > 0 ? '+' + v + ' unit' + (v > 1 ? 's' : '') + ' per use' : ''; }, MORALE: function (v) { return '+' + r2(v) + ' morale per shot'; }, OVER: function (v) { return '+' + r2(v) + ' morale per tick on its streets'; },
    CRIT: function (v) { return Math.round(v * 10) + '% chance of x2' + (v > 10 * L.AIM_FREE_CRIT ? ' (at most ' + Math.round(100 * L.AIM_FREE_CRIT) + '% on a unit no other class is holding)' : ''); }, REVERSE: function (v) { return 'walk-back +' + r2(v) + ' ticks'; }, SLOW: function (v) { return 'slow +' + Math.round(v * 10) + '%'; }, LINGER: function (v) { return 'lingers +' + r2(v) + ' ticks'; }, AREA: function (v) { return 'reach +' + v; },
    FREEZE: function (v) { return 'freeze +' + r2(v) + ' ticks'; }, COUNT: function (v) { return v > 0 ? '+' + v + ' trap' + (v > 1 ? 's' : '') : ''; }, SIGN: function (v) { return v > 0 ? '+' + v + ' sign' + (v > 1 ? 's' : '') : ''; }, VULN: function (v) { return 'x' + r2(1 + v / 10) + ' from every effect'; }, RATE: function (v) { return 'x' + r2(1 + v / 10) + ' action rate for allies'; } };
  /** The stat line of a family at effective strength x: what it does, in numbers, capped (never what that does to the result, never a stack projection). */
  function statText(fam, x, s, cap) {
    var ps = famPieces(fam, x, s); if (fam === 'AIM' && cap) ps.AREA += L.CAP.AIM_AREA; var parts = PIECES.filter(function (p) { return ps[p] !== undefined; }).map(function (p) { return fam === 'SIGNAL' && p === 'AREA' ? '' : fam === 'SIGNAL' && p === 'SIGN' ? (s && s.owned ? signsEarned(s) + ' sign' + (signsEarned(s) === 1 ? '' : 's') + ' to place (max ' + L.SIGN_CAP + ')' : '+' + ps[p] + ' signs per pick') : fam === 'SIGNAL' && p === 'STOP' ? (ps[p] > 0 ? 'a unit that takes a sign is jammed +' + r2(ps[p]) + ' ticks' : '') : fam === 'BLAST' && p === 'MORALE' ? '+' + r2(ps[p]) + ' morale per freeze' : (fam === 'FOLLOW-UP' || fam === 'JAM') && p === 'MORALE' ? '+' + r2(ps[p]) + ' morale per stop' : fam === 'SIGNAL' && p === 'MORALE' ? '+' + r2(ps[p]) + ' morale on a unit that takes a sign' : (fam === 'CHILL' || fam === 'VIRUS') && p === 'OVER' ? '+' + r2(ps[p]) + ' morale per tick on the units it slows' : fam === 'DELAY' && p === 'COUNT' ? '+' + ps[p] + ' detour trap' + (ps[p] > 1 ? 's' : '') : PIECE_WORD[p](ps[p]); }).filter(function (t) { return t; });
    if (famCd(fam)) parts.push('cooldown ' + famCd(fam));
    if (fam === 'SIGNAL') parts.push('sign reach +' + famAmt(s, fam, 'AREA', x));
    return parts.join(', ');
  }
  function spin(s, pause) { var rec = { pause: pause, offers: [], buff: '' }; s.decided = false; s.pickedId = null; s.offers = drawOffers(s, pause, 0); refresh(s); rec.buff = s.cmd + (s.lock ? ':' + s.lock : '') + (s.ow ? ':' + s.ow.r + '_' + s.ow.c : ''); rec.offers = s.offers.map(function (o) { return o.id + ':' + o.card; }); s.spins.push(rec);
    log(s, 'spin', 'Offers: ' + s.offers.map(function (o) { return o.fam + ' ' + o.rar + ' step ' + o.step + (o.rider ? ' [RIDER ' + o.riderText + ']' : '') + ' (' + o.axis + ', to ' + o.op + (o.guaranteed ? ', GUARANTEED CAPSTONE' : '') + ')'; }).join(', ') + '. Commander ' + s.cmd + ': ' + cmdNote(s) + '.'); }
  /** Round 13 LOCKDOWN: the class locked in the coming wave and the LOCK_SHOW waves after it: [{wave (1-based), cls or null}]. */
  function lockPlan(s) { var out = [], p = curPause(s), k; if (s.cmd !== 'LOCKDOWN') return out; for (k = p; k <= p + L.LOCK_SHOW && k < nWaves(); k++) out.push({ wave: k + 1, cls: k >= lockFirst() ? lockClassAt(s.spinSeed, k) : null }); return out; }
  function cmdNote(s) {
    if (s.cmd === 'LOCKDOWN') return (s.lock ? s.lock + ' installations are offline for this wave' + (s.shield ? ' (FIREWALL shields them)' : '') : 'no class is offline this wave') + lockPlan(s).slice(1).map(function (x) { return ', wave ' + x.wave + ': ' + (x.cls || 'none'); }).join(''); if (s.cmd === 'OVERWATCH') return 'the helicopter watches the square at block row ' + s.ow.r + ', column ' + s.ow.c;
    if (s.cmd === 'DECOY') return 'some of the groups on the map are ghosts; each vanishes at its first junction'; if (s.cmd === 'NONE') return 'none'; return 'trap freezes on corp units last x' + L.SIEGE_X;
  }
  function autoPick(s) { var best = null; (s.offers || []).forEach(function (o) { if (famCount(s, o.type, o.fam) >= L.FAM_CAP) return; if (!best || o.str > best.str) best = o; }); return best; }
  function pick(s, id, alt) {
    if (s.phase !== 'plan') return 'Picks are for the pause.'; if (mustChoose(s)) return CHOOSE; if (s.noPicks) return 'This raid is played with no picks.'; if (s.decided) return 'You already chose this pause (Undo takes it back).';
    var o = s.offers.filter(function (x) { return x.id === id; })[0]; if (!o) return 'That offer is not on the table.';
    if (famCount(s, o.type, o.fam) >= L.FAM_CAP) return o.fam + ' is already stacked ' + L.FAM_CAP + ' deep on ' + TYPE_CLASS[o.type] + ': pick another offer.';
    snap(s); for (var gk = 0; gk < (o.picks || 1); gk++) give(s, o.type, o.card, o.op, o.capstone ? (alt === 2 ? 2 : 1) : 0); if (o.guaranteed) s.guaranteed++; if (o.rider) for (gk = 0; gk < o.rider.n; gk++) { s.riders.push({ kind: o.rider.kind, wave: o.rider.wave, offer: o.fam }); } s.decided = true; s.pickedId = id;
    var w = s.stack[o.type].filter(function (x) { return x.fam === o.fam; })[0];
    log(s, 'land', 'PICK ' + o.card + ' (' + o.fam + ' ' + o.rar + ', ' + o.axis + ') installs on ' + TYPE_CLASS[o.type] + ': ' + w.n + ' of ' + L.FAM_CAP + ' stacked, strength ' + w.str + (w.cap && w.n === L.CAP_AT ? '; CAPSTONE: ' + capText(o.fam, w.alt) : '') + (o.burnCut ? '; -' + Math.round(100 * o.burnCut) + '% burn needed (depth), now ' + Math.round(100 * neededShare(s)) + '%' : '') + (o.rider ? '; RIDER ' + o.riderText + ' (extra: it is outside the raid\'s ' + s.unitsTotal + ' units and burns nothing)' : '') + (s.doctrine && s.docLogged !== s.doctrine ? (s.docLogged = s.doctrine, '; DOCTRINE ' + s.doctrine + ' unlocked (a family in all 4 classes): ' + DOCTRINE_TEXT[s.doctrine]) : '') + '.'); return '';
  }
  function give(s, type, cardId, op, alt) { var c = CARDS[cardId]; s.owned[type].push({ uid: ++s.puid, alt: alt || 0, card: c.id, fam: c.fam, cls: c.cls, rar: c.rar, str: c.str, opn: op || c.cls, type: type, pause: Math.max(0, s.squadNext - 1) }); refresh(s); }
  function skip(s) {
    if (s.phase !== 'plan') return 'Picks are for the pause.'; if (mustChoose(s)) return CHOOSE; if (s.decided) return 'You already chose this pause (Undo takes it back).'; if (autoPick(s) && !s.noPicks) return 'Take one of the offers (a pick is taken each pause).';
    snap(s); s.decided = true; s.pickedId = null; log(s, 'land', 'No offer can be taken: nothing picked this pause.'); return '';
  }
  /** Rerolls per raid: REROLLS + floor(waves x REROLL_PER_WAVE). */
  function rerollCap() { return L.REROLLS + Math.floor(nWaves() * L.REROLL_PER_WAVE + 1e-9); }
  function rerollsLeft(s) { return rerollCap() - s.rerolls; }
  function reroll(s) {
    if (s.phase !== 'plan') return 'Rerolls are for the pause.'; if (mustChoose(s)) return CHOOSE; if (s.decided) return 'You already chose this pause (Undo takes it back).'; if (rerollsLeft(s) <= 0) return 'The rerolls are spent (' + rerollCap() + ' this raid).';
    s.rerolls++; s.offers = drawOffers(s, s.squadNext - 1, s.rerolls); s.snaps = s.snaps.map(function (j) { var o = JSON.parse(j); o.rerolls = s.rerolls; o.offers = s.offers; return JSON.stringify(o); }); /* round 13: Undo never refunds a Reroll (the earlier undo steps keep the new offers and the count) */ s.spins[s.spins.length - 1].offers = s.offers.map(function (o) { return o.id + ':' + o.card; });
    log(s, 'nudge', 'REROLL: four new offers: ' + s.offers.map(function (o) { return o.fam + ' ' + o.rar + ' (' + o.op + ')'; }).join(', ') + '.'); return '';
  }
  function move(s, id, b) {
    ensure(s); if (s.phase !== 'plan' && s.phase !== 'setup') return 'Installations move at setup and at a pause.'; if (!s.cls[id] || s.ops[id] === null) return 'Pick a placed installation.'; if (!validBlock(b)) return 'Pick a block rooftop that has streets round it.';
    if (s.ops[id] === b) return 'It already stands there.'; for (var k in s.ops) if (s.ops[k] === b) return 'There is already an installation on that rooftop.';
    if (s.phase === 'plan' && s.movesLeft <= 0) return 'No relocations left this pause (' + movesCap(s) + ' a pause; setup was free): Undo takes one back.'; // round 12 (designer 2 A)
    var from = s.ops[id], dropped = signsOf(s, id); snap(s); s.ops[id] = b; s.trapTarget[id] = null; removeTraps(s, id); clearSignsOf(s, id); if (s.phase === 'plan') { s.movesLeft--; s.movesMade++; } refresh(s);
    if (s.phase === 'plan' || dropped.length) log(s, 'land', 'MOVE ' + id + ' (' + s.cls[id] + ') from rooftop ' + from + ' to ' + b + (dropped.length ? '; its sign' + (dropped.length > 1 ? 's' : '') + ' at junction' + (dropped.length > 1 ? 's ' : ' ') + dropped.join(', ') + ' come' + (dropped.length > 1 ? '' : 's') + ' down (moving a HACKER takes its signs down)' : '') + '.'); return '';
  }

  // ---- round 9: the SAPPER's TRAPS (TRAP; DELAY detour traps = MISDIRECT). No walls: nothing ever stops a unit for good. ----
  function removeTraps(s, id) { Object.keys(s.traps).forEach(function (sg) { if (s.traps[sg].inst === id) delete s.traps[sg]; }); }
  function trapsOf(s, id) { return Object.keys(s.traps).filter(function (sg) { return s.traps[sg].inst === id; }).sort(); }
  function routeUse(s) { var use = {}; squadRoutes(s).forEach(function (r) { for (var k = 0; k + 1 < r.nodes.length; k++) { var sg = segBetween(r.nodes[k], r.nodes[k + 1]); use[sg] = (use[sg] || 0) + 1; } }); return use; }
  function autoTrap(s, list, use) { var best = null, bn = -1; list.slice().sort().forEach(function (sg) { if (s.traps[sg]) return; var n = use[sg] || 0; if (n > bn) { bn = n; best = sg; } }); return best; }
  /** What one SAPPER lays: TRAP_N traps (the aimed street first, then the busiest of its zone), BLAST's extra traps and DELAY's detour traps on its zone and the streets next to it; the freeze in ticks. */
  function trapSpec(s) {
    var bl = famOf(s, 'SAPPER', 'BLAST'), de = famOf(s, 'SAPPER', 'DELAY');
    return { n: L.TRAP_N + (bl ? famAmt(s, 'BLAST', 'COUNT', bl.str) : 0) + doc(s, 'TRAP'), detour: de ? famAmt(s, 'DELAY', 'COUNT', de.str) : 0, freeze: L.TRAP_FREEZE + (bl ? famAmt(s, 'BLAST', 'FREEZE', bl.str) : 0), allDetour: capA(de), all: capA(bl), back: capB(de) ? L.CAP2.DELAY_MORALE : 0 };
  }
  /** Lay every placed SAPPER's traps (setup and pauses), all armed. An offline (LOCKDOWN) SAPPER lays nothing new; its traps stay as they are. */
  function plantTraps(s) {
    var use = null;
    s.insts.forEach(function (id) {
      if (s.cls[id] !== 'SAPPER') return; if (s.ops[id] === null) { removeTraps(s, id); return; }
      if (s.off[id]) return;
      if (!use) use = routeUse(s);
      removeTraps(s, id); var spec = trapSpec(s), zone = mine(s, id), near = streetsWithin(s.ops[id], 1), tg = s.trapTarget[id], k, nx;
      if (!tg || zone.indexOf(tg) < 0 || s.traps[tg]) tg = autoTrap(s, zone, use); if (!tg) return; s.trapTarget[id] = tg;
      var mk = function (sg, kind) { s.traps[sg] = { inst: id, kind: kind, cd: 0 }; };
      mk(tg, 'TRAP');
      for (k = 1; k < spec.n; k++) { nx = autoTrap(s, zone, use) || autoTrap(s, near, use); if (nx) mk(nx, 'TRAP'); }
      for (k = 0; k < spec.detour; k++) { nx = autoTrap(s, zone, use) || autoTrap(s, near, use); if (nx) mk(nx, 'DETOUR'); }
    });
  }
  /** Aim a SAPPER's first trap at one of the streets round its rooftop (setup and pauses). */
  function setTrap(s, id, seg) {
    if (s.phase !== 'setup' && s.phase !== 'plan') return 'Traps are aimed at setup and at a pause.'; if (s.cls[id] !== 'SAPPER' || s.ops[id] === null) return 'Pick a placed SAPPER installation.';
    if (mine(s, id).indexOf(seg) < 0) return 'The trap goes on one of the streets around its rooftop.'; if (s.traps[seg] && s.traps[seg].inst !== id) return 'There is already a trap on that street.';
    snap(s); s.trapTarget[id] = seg; removeTraps(s, id); plantTraps(s); s.ver = ++VERSEQ; return '';
  }

  // ---- the HACKER's false signs (MISDIRECT) ----
  /** Round 12 (designer 6 A) PERSISTENT SIGNS: the signs a HACKER's SIGNAL picks have earned (each pick adds the SIGN piece at its own strength), at most SIGN_CAP. */
  function signsEarned(s) { var n = 0; ((s.owned && s.owned[CLASS_TYPE.HACKER]) || []).forEach(function (p) { if (p.fam === 'SIGNAL') n += famAmt(s, 'SIGNAL', 'SIGN', p.str); }); return Math.min(L.SIGN_CAP, n); }
  /** The signs a HACKER may have up: the base, the earned signs, the doctrine, less the ones a NAV stripped from it (gone for the raid). */
  function signCap(s, id) { return Math.max(0, L.SIGN_N + signsEarned(s) + doc(s, 'MISDIRECT') - ((s.signLost && s.signLost[id]) || 0)); }
  /** Round 12: a NAV at a junction strips the false sign there (logged, drawn): the sign is gone for the raid. */
  function stripSign(s, u) { var g = s.signs[u.node]; if (!g) return; delete s.signs[u.node]; s.signLost[g.inst] = (s.signLost[g.inst] || 0) + 1; s.signsStripped++; s.stripAt[u.node] = s.tick; s.ver = ++VERSEQ;
    log(s, 'sign', 'NAV #' + u.id + ' strips the false sign at junction ' + u.node + ' (' + g.inst + ': ' + signCap(s, g.inst) + ' sign' + (signCap(s, g.inst) === 1 ? '' : 's') + ' left this raid).'); }
  /** Round 9: the junctions no sign may stand on: the site, and the final push's spawn junctions (its entries and every outpost). */
  function noSignNodes(s) { var last = nWaves() - 1, out = [CACHES[0]].concat(entriesAt(entSeed(s, last), last), outpostNodes(s)); return out.filter(function (x, k) { return out.indexOf(x) === k; }).sort(function (a, b) { return a - b; }); }
  /** Streets from every junction to the site (hops, per layout). */
  function siteHops() { var key = 'hops:' + CURNAME; if (AREA_C[key]) return AREA_C[key]; var d = [], q = [CACHES[0]], i; for (i = 0; i < R * R; i++) d[i] = Infinity; d[CACHES[0]] = 0; while (q.length) { var u = q.shift(); ADJ[u].forEach(function (e) { if (d[e.to] === Infinity) { d[e.to] = d[u] + 1; q.push(e.to); } }); } AREA_C[key] = d; return d; }
  function signReach(s, id) { var w = famOf(s, 'HACKER', 'SIGNAL'); return L.SIGN_REACH + (w ? famAmt(s, 'SIGNAL', 'AREA', w.str) : 0); }
  function signsOf(s, id) { return Object.keys(s.signs).filter(function (n) { return s.signs[n].inst === id; }).map(Number).sort(function (a, b) { return a - b; }); }
  /** The junctions a HACKER may sign: within its reach, never within SIGN_SITE_GAP streets of the site (round 9: 0, next to the site is fine), never on the final push's spawn junctions. */
  function signNodes(s, id) { if (s.cls[id] !== 'HACKER' || s.ops[id] === null) return []; var hops = siteHops(), no = noSignNodes(s); return nodesWithin(s.ops[id], signReach(s, id)).filter(function (n) { return hops[n] > L.SIGN_SITE_GAP && ADJ[n].length > 1 && no.indexOf(n) < 0; }); }
  /** Place a false sign (setup and pauses; free): at junction `node` within the HACKER's reach, pointing down street `seg` (a street at that junction). Every unit that reaches the junction takes it (once per unit), unless it came down that street or a NAV shields it (the NAV itself and units on its street). Returns '' or the refusal. */
  function setSign(s, id, node, seg) {
    if (s.phase !== 'setup' && s.phase !== 'plan') return 'Signs are placed at setup and at a pause.'; if (s.cls[id] !== 'HACKER' || s.ops[id] === null) return 'Pick a placed HACKER installation.';
    if (node === CACHES[0]) return 'No false sign on the site.'; if (noSignNodes(s).indexOf(node) >= 0) return 'No false sign on the final push\'s spawn junctions (its entries and the outposts).';
    if (signNodes(s, id).indexOf(node) < 0) return 'That junction is out of the HACKER\'s reach (' + signReach(s, id) + ' street' + (signReach(s, id) === 1 ? '' : 's') + ' from its rooftop).';
    if (!SEGBY[seg] || otherEnd(seg, node) < 0) return 'The sign points down one of the streets at that junction.';
    if (s.signs[node] && s.signs[node].inst !== id) return 'Another HACKER\'s sign stands there.';
    if (!s.signs[node] && signsOf(s, id).length >= signCap(s, id)) return id + ' has placed all its signs (' + signCap(s, id) + '): take one down first.';
    snap(s); s.signs[node] = { seg: seg, inst: id }; return '';
  }
  function clearSign(s, node) { if (s.phase !== 'setup' && s.phase !== 'plan') return 'Signs are taken down at setup and at a pause.'; if (!s.signs[node]) return 'No sign there.'; snap(s); delete s.signs[node]; return ''; }
  function clearSignsOf(s, id) { signsOf(s, id).forEach(function (n) { delete s.signs[n]; }); }
  /** Drop signs that no longer fit (reach or capacity shrank, the HACKER moved). */
  function trimSigns(s) { s.insts.forEach(function (id) { if (s.cls[id] !== 'HACKER') return; var ok = signNodes(s, id), cap = signCap(s, id), n = 0; signsOf(s, id).forEach(function (nd) { if (ok.indexOf(nd) < 0 || n >= cap) delete s.signs[nd]; else n++; }); }); }
  /** The sign a unit obeys at a junction, or null: a sign whose HACKER works, not yet taken by this unit, not pointing back down the street it came by, and the unit is not shielded by a NAV. */
  function signFor(s, node, came, used, nav) { var g = s.signs[node]; if (!g || nav || (used && used[node]) || g.seg === came || !acts(s, g.inst)) return null; return g; }

  // ---- drawn routes ----
  /** The nodes a unit walks from a node to the goal on the board as it stands now, false signs included (the grease-pen line). */
  function planPath(s, from, view, tg, came, signed) {
    var goal = tg === undefined || tg === null ? CACHES[0] : tg, path = [from], node = from, used = {}, nb = null, guard = 0, k; for (k in (signed || {})) used[k] = 1;
    while (node !== goal && guard++ < 80) {
      var p = routeBan(s, node, view, goal, nb && nb.node === node ? nb.seg : null); if (!p || p.length < 2) return path.length > 1 ? path : null;
      var g = signFor(s, node, came, used, view && view.nav), next;
      if (g) { used[node] = 1; next = otherEnd(g.seg, node); nb = { node: next, seg: g.seg }; came = g.seg; } else { next = p[1]; came = segBetween(node, next); nb = null; }
      path.push(next); node = next;
    }
    return path;
  }
  /** The routes drawn on the map: every unit on the map from where it is (ghosts look exactly the same; a routed unit walking home is not drawn), plus the coming wave's from its spawn junctions (round 10: at setup and at a pause, the wave about to run), DECOY ghost entries included. A HUNTER's route leads to its target's rooftop. {squad, kind, from, nodes, uid}. No ETA, no outcome. */
  function squadRoutes(s) {
    ensure(s); var out = [], seen = {}, i; if (s.phase === 'done') return out;
    liveUnits(s).forEach(function (u) { if (u.routed) return; var from = u.seg !== null ? (u.rev > 0 ? u.node : u.to) : u.node, came = u.seg !== null && u.rev <= 0 ? u.seg : u.came, p = planPath(s, from, viewOf(s, u), goalOf(s, u, from), came, u.signed); if (!p) return; var key = u.squad + ':' + p.join('-'); if (seen[key]) return; seen[key] = 1; out.push({ squad: u.squad, kind: u.type, from: 'unit', nodes: p, uid: u.id }); });
    var first = s.squadNext, last = s.phase === 'setup' || s.phase === 'plan' ? s.squadNext : -1;
    for (i = first; i <= last && i < nWaves(); i++) {
      var ks = waveKinds(s, i), tr = entriesAt(entSeed(s, i), i), gh = s.cmd === 'DECOY' ? decoyEntriesAt(s.spinSeed, i) : [], plan = spawnPlan(s, i), ents = tr.concat(gh).sort(function (a, b) { return a - b; });
      // round 9: one drawn route per spawn junction for its plain units, and one for a NAV there (only the NAV itself ignores signs)
      var draw = function (e, from, kinds) { ['PATROL', 'NAV', 'HUNTER'].forEach(function (kd) { if (!kinds.some(function (k) { return kd === 'PATROL' ? k !== 'NAV' && k !== 'HUNTER' : k === kd; })) return; var p = planPath(s, e, { kind: kd, nav: kd === 'NAV' }, kd === 'HUNTER' ? goalOf(s, { type: 'HUNTER' }, e) : CACHES[0], null, null); if (p) out.push({ squad: i + 1, kind: kd, from: from, nodes: p }); }); };
      ents.forEach(function (e) { var ti = tr.indexOf(e), gi = gh.indexOf(e), kinds = ti >= 0 ? plan.filter(function (q) { return !q.outpost && q.node === e; }).map(function (q) { return q.kind; }) : ks.filter(function (t, k) { return k % tr.length === gi % tr.length; }); if (kinds.length) draw(e, 'entry', kinds); });
      plan.filter(function (q) { return q.outpost; }).map(function (q) { return q.node; }).filter(function (x, k, a) { return a.indexOf(x) === k; }).forEach(function (e) { draw(e, 'outpost', plan.filter(function (q) { return q.outpost && q.node === e; }).map(function (q) { return q.kind; })); });
    }
    return out;
  }
  /** A unit's distance to the site along its drawn route: streets and length ("2 streets, 18 long"). */
  function unitDist(s, u) {
    if (u.atSite || u.out) return null; var rem = 0, from = u.node, came = u.came;
    if (u.seg !== null) { if (u.rev > 0) { rem = u.prog; from = u.node; } else { rem = segLen(s, u.seg) - u.prog; from = u.to; came = u.seg; } }
    var p = planPath(s, from, viewOf(s, u), goalOf(s, u, from), came, u.signed); if (!p) return null;
    return { streets: p.length - 1 + (u.seg !== null ? 1 : 0), len: Math.round(rem + pathLen(p)) };
  }
  /** The lead unit: the live unit with the shortest walking distance to the site (ties by id). {uid, streets, len}. */
  function leadUnit(s) { var best = null; liveUnits(s).forEach(function (u) { if (u.rev > 0 || u.routed || u.type === 'HUNTER') return; var d = unitDist(s, u); if (!d) return; if (!best || d.len < best.len || (d.len === best.len && u.id < best.uid)) best = { uid: u.id, streets: d.streets, len: d.len }; }); return best; }
  /** The pause summary: every unit on the map by walking distance to the site (stats only). */
  function pauseSummary(s) { return liveUnits(s).map(function (u) { var d = unitDist(s, u); return { uid: u.id, kind: u.type, squad: u.squad, streets: d ? d.streets : null, len: d ? d.len : null, morale: r2(u.morale), mmax: u.mmax, routed: u.routed, rev: u.rev, unconfirmed: unconfirmed(s, u) }; }).sort(function (a, b) { return (a.len === null ? 1e9 : a.len) - (b.len === null ? 1e9 : b.len) || a.uid - b.uid; }); }
  /** Under DECOY a unit is UNCONFIRMED until it reaches its first junction (a ghost vanishes there; a real unit is confirmed): real and ghost read the same. */
  function unconfirmed(s, u) { return s.cmd === 'DECOY' && u.came === null && !u.out && !u.atSite; }
  function unitStatus(s, u) {
    if (u.routed) return { kind: 'ROUTED', n: u.rev }; if (u.rev > 0) return { kind: 'WALKED BACK', n: u.rev };
    if (u.stop > 0) return { kind: u.stopKind === 'jam' ? 'JAMMED' : u.stopKind === 'trap' ? 'FROZEN' : 'PINNED', n: u.stop };
    if (stopSpent(u)) return { kind: 'STOP SPENT', n: 0 };
    if (u.linger && u.linger.t > 0) return { kind: 'SLOWED', n: u.linger.t };
    if (u.immune > 0) return { kind: 'IMMUNE', n: u.immune };
    return null;
  }

  // ---- begin a run ----
  function begin(s) {
    if (s.phase !== 'plan' && s.phase !== 'setup') return ''; if (mustChoose(s)) return CHOOSE; if (!s.decided) return 'Pick one of the four offers before Run.'; refresh(s);
    var owned = []; TYPE_LETTERS.forEach(function (t) { if (s.stack[t].length) owned.push(TYPE_CLASS[t] + ' ' + s.stack[t].map(function (w) { return w.fam + (w.n > 1 ? ' x' + w.n : '') + ' ' + w.str; }).join(', ')); });
    log(s, 'land', 'BUILD going into the run: ' + (owned.join('; ') || 'nothing yet') + (s.doctrine ? '; DOCTRINE ' + s.doctrine + ': ' + DOCTRINE_TEXT[s.doctrine] : '') + '. Traps: ' + (Object.keys(s.traps).length ? Object.keys(s.traps).sort().map(function (sg) { return sg + (s.traps[sg].kind === 'DETOUR' ? ' (detour)' : ''); }).join(', ') : 'none') + '. Signs: ' + (Object.keys(s.signs).length ? Object.keys(s.signs).map(function (n) { return n + ' -> ' + s.signs[n].seg; }).join(', ') : 'none') + '.');
    s.pausesRun++; if (combosLive(s).length) s.comboPauses++;
    combosLive(s).forEach(function (j) { log(s, 'combo', 'COMBO LIVE ' + j.name + ' (' + j.fams.join(' + ') + ', ' + j.segs.length + ' street' + (j.segs.length > 1 ? 's' : '') + '): ' + COMBO_BLURB[j.kind] + '.'); });
    s.cmdLog = (s.cmdLog || []); s.cmdLog.push({ pause: s.squadNext, cmd: s.cmd, lock: s.lock, offline: Object.keys(s.off).length });
    if (s.cmd !== 'NONE') log(s, 'core', 'COMMANDER ' + s.cmd + ': ' + cmdNote(s) + (s.cmd === 'LOCKDOWN' ? ' (offline: ' + (Object.keys(s.off).join(', ') || 'none') + ')' : '') + '.');
    startWave(s); return '';
  }

  // ---- the shared pieces in action ----
  function ampOf(s, op) { return s.bonus[s.ops[op]] === 'AMP' ? 1 + L.BONUS_AMP : 1; }
  /** Effect multiplier on a unit this tick: MARK vulnerability and the OVERWATCH square. */
  function vulnMult(s, u) { return ((s.vulnNow && s.vulnNow[u.id]) || 1) * (inOverwatch(s, u) ? L.OW_HALF : 1); }
  function critMult(s, op, u, chance10) { var c = chance10 / 10; if (c <= 0) return 1; if (c > 1) return 1 + c; return hrand(s.seed, s.tick, hashId(op), u.id) < c ? 2 : 1; }
  function recHit(s, op, u, kind, amt) { s.hits.push({ tick: s.tick, op: op, cls: s.cls[op], uid: u.id, kind: kind, amt: r2(amt), seg: u.seg }); }
  function noteOnce(s, key, kind, text) { if (s.noted[key]) return; s.noted[key] = 1; log(s, kind, text); }
  /** The street a unit's stop budget counts on: its street, or at a junction the street it came by. */
  function stopKey(u) { return u.seg !== null ? u.seg : (u.came || 'n' + u.node); }
  function stopSpent(u) { return L.STOP_STREET > 0 && u.stopSeg === stopKey(u) && (u.stopUsed || 0) >= L.STOP_STREET; }
  /** STOP piece: pin / jam a unit t ticks (HARDENED shrugs it off while immune; piles up to STOP_MAX; at most STOP_STREET stop ticks per unit per street). */
  function stopUnit(s, u, op, t, kind) {
    var trap = kind === 'trap'; if (u.atSite || u.out || u.routed || (u.immune > 0 && !trap)) return 0; // a trap freeze is the TRAP axis (its counter is the SWEEPER), so HARDENED immunity does not cover it
    t = (t + doc(s, 'STOP')) * vulnMult(s, u) * (trap && s.cmd === 'SIEGE' ? L.SIEGE_X : 1); if (trap) t = Math.min(t, L.FREEZE_MAX); if (t < 0.5) return 0; t = Math.round(t);
    if (L.STOP_STREET > 0) { var sk = stopKey(u); if (u.stopSeg !== sk) { u.stopSeg = sk; u.stopUsed = 0; } t = Math.min(t, L.STOP_STREET - u.stopUsed); if (t <= 0) return 0; }
    var before = u.stop; u.stop = Math.min(L.STOP_MAX, u.stop + t); if (L.STOP_STREET > 0) u.stopUsed += u.stop - before; u.stopKind = kind; u.stopBy = op; var got = u.stop - before; if (got > 0 && !trap && u.type === 'HARDENED') u.immune = L.HARD_IMMUNE; /* round 10: HARDENED immunity counts from the start of the stop */ bump(s, s.cls[op], trap ? 'freeze' : 'stop', got); recHit(s, op, u, kind, got); return got;
  }
  /** MORALE piece: morale damage (armor per hit, DISCIPLINED's share ignored); at 0 the unit routs. */
  function hitMorale(s, u, op, amt, kind) {
    if (u.atSite || u.out || u.routed || amt <= 0) return 0; amt = (amt + doc(s, 'BREAK')) * vulnMult(s, u) * ampOf(s, op); amt = Math.max(0, amt - u.armor); if (u.type === 'DISCIPLINED') amt *= (1 - L.DISC_ARMOR); if (amt <= 0) return 0;
    u.morale = Math.max(0, u.morale - amt); bump(s, s.cls[op], 'morale', amt); recHit(s, op, u, kind || 'morale', amt); if (u.morale <= 0) rout(s, u, op); return amt;
  }
  /** Round 11 HELD MORALE: a unit stopped or slowed this tick loses HELD_MORALE (no armor, no doctrine; MARK and OVERWATCH scale it; a SPRINTER slowed loses SPRINT_RES of it; DISCIPLINED ignores its share). Credited to the stopper, else the strongest slow. */
  function heldMorale(s, u, m) {
    var op = u.stop > 0 ? u.stopBy : null; if (!op) { var sl = ((s.slowNow && s.slowNow[u.id]) || []).slice().sort(function (a, b) { return b.f - a.f || (a.op < b.op ? -1 : 1); })[0]; op = sl ? sl.op : (u.linger ? u.linger.op : null); }
    var amt = L.HELD_MORALE * vulnMult(s, u) * (u.stop <= 0 && u.type === 'SPRINTER' ? L.SPRINT_RES : 1); if (u.type === 'DISCIPLINED') amt *= (1 - L.DISC_ARMOR); if (amt <= 0) return;
    u.morale = Math.max(0, u.morale - amt); s.heldLoss += amt; if (op) bump(s, s.cls[op], 'morale', amt); if (u.morale <= 0) rout(s, u, op);
  }
  /** Round 10: a unit at 0 morale ROUTS: it turns round and walks home to its entry (ROUT_SPEED x its speed; nothing holds it), then leaves the map for good. No rally. */
  function rout(s, u, op, by) { var rs = u.ghost ? null : routStreet(s, u); if (rs) s.burnedNew[rs] = (s.burnedNew[rs] || 0) + 1; u.routed = true; if (!u.ghost) { if (!u.rider) s.burned++; /* round 14: routing a rider burns nothing */ if (!u.rider && !s.measure && !s.barMet && burnReached(s)) { s.barMet = s.squadNext; log(s, 'end', 'THE BURN NEEDED IS MET in wave ' + s.squadNext + ' (' + Math.round(100 * burnShare(s)) + '% of ' + Math.round(100 * neededShare(s)) + '%): hold this wave and LEAVE is a CLEAN EXIT.'); } /* round 13: only a rout meets the bar */ s.routsByWave[u.squad - 1] = (s.routsByWave[u.squad - 1] || 0) + 1; } /* round 10c: a rout burns one unit share of the evidence */ u.stop = 0; u.panic = null; u.rev = 0; u.linger = null; turnBack(s, u); s.routs++; bump(s, s.cls[op], 'routs', 1); bump(s, s.cls[op], 'burn', 1);
    log(s, 'break', (by ? 'CASCADE ROUT: ' + u.type + ' #' + u.id + ' loses its nerve as routed ' + by.type + ' #' + by.id + ' runs past: it walks home to junction ' + u.entry + ' and leaves.' : 'ROUT: ' + u.type + ' #' + u.id + ' has no morale left: it walks home to junction ' + u.entry + ' and leaves (' + (s.cls[op] || '?') + ').')); }
  /** Round 12: two units pass each other on a street: the same street, the same junction, or one at a junction the other's street ends at. */
  function passing(a, b) { if (a.seg !== null && b.seg !== null) return a.seg === b.seg; if (a.seg === null && b.seg === null) return a.node === b.node; var j = a.seg === null ? a : b, w = a.seg === null ? b : a; return SEGBY[w.seg].a === j.node || SEGBY[w.seg].b === j.node; }
  /** Round 12 ROUT CASCADE (idea a): a routed unit walking home takes CASCADE_MORALE from each corp unit it passes (once per pair; no armor, no doctrine; DISCIPLINED immune); a unit it routs walks home too (a CASCADE ROUT, credited to no class). */
  function cascade(s, u) {
    if (!(L.CASCADE_MORALE > 0) || u.ghost) return; var hit = u.cascaded || (u.cascaded = {});
    liveUnits(s).forEach(function (v) { if (v === u || v.ghost || v.routed || hit[v.id] || !passing(u, v)) return; hit[v.id] = 1; if (v.type === 'DISCIPLINED') return; s.cascadeHits++;
      v.morale = Math.max(0, r2(v.morale - L.CASCADE_MORALE)); var k = v.seg !== null ? v.seg : 'n' + v.node; s.cascadeAt[k] = { tick: s.tick, n: ((s.cascadeAt[k] && s.cascadeAt[k].tick === s.tick) ? s.cascadeAt[k].n : 0) + 1 };
      if (v.morale <= 0) { s.cascadeRouts++; rout(s, v, null, u); } });
  }
  /** Round 14: a class's hold counts for AIM and HOT once it has HELD_NEEDS_STEP upgrade picks of its own. */
  function stepped(s, cls) { return s.owned[CLASS_TYPE[cls]].length >= L.HELD_NEEDS_STEP; }
  /** Round 12 (designer 1 A): another class is holding this unit: stopped by another class or frozen by a trap, slowed by another class (this tick or the last), or it took a false sign this wave. */
  function heldByOther(s, u, cls) {
    var by = u.stop > 0 ? (u.stopKind === 'trap' ? 'SAPPER' : s.cls[u.stopBy]) : null; if (by && (by !== cls || u.stopKind === 'trap') && stepped(s, by)) return true;
    var sl = ((s.slowNow && s.slowNow[u.id]) || []).concat((s.slowPrev && s.slowPrev[u.id]) || []); for (var i = 0; i < sl.length; i++) if (s.cls[sl[i].op] !== cls && stepped(s, s.cls[sl[i].op])) return true;
    if (u.linger && u.linger.t > 0 && s.cls[u.linger.op] !== cls && stepped(s, s.cls[u.linger.op])) return true;
    return stepped(s, 'HACKER') && Object.keys(u.signed || {}).length > 0;
  }
  /** A capstone's bonus applies on this unit: not a synergy capstone, or another class is holding it (counted for the bench). */
  function synOK(s, u, fam, op) { if (L.SYNERGY_CAPS.indexOf(fam) < 0) return true; var y = heldByOther(s, u, s.cls[op]); if (y) s.synHits++; else s.synMiss++; return y; }
  /** REVERSE piece (HAYWIRE): walk a unit back toward its entry for t ticks without touching its morale. DISCIPLINED cannot be walked back directly. */
  function reverseUnit(s, u, op, t) { if (u.atSite || u.out || u.routed || u.type === 'DISCIPLINED' || u.revImmune > 0) return 0; t = Math.round(t * vulnMult(s, u) * ampOf(s, op)); if (t < 1) return 0; if (u.rev <= 0) turnBack(s, u); u.rev = Math.max(u.rev, t); u.stop = 0; bump(s, s.cls[op], 'rev', t); recHit(s, op, u, 'reverse', t); return t; }
  function turnBack(s, u) { if (u.seg !== null && u.revDir !== true) { var t = u.node; u.node = u.to; u.to = t; u.prog = Math.max(0, segLen(s, u.seg) - u.prog); } u.revDir = true; }
  /** SLOW piece: a slow of share f on the unit this tick (and lingering `linger` ticks after). */
  function slowUnit(s, u, op, f, linger) { if (u.atSite || u.out) return; f = Math.min(0.9, (f + doc(s, 'SLOW') / 10) * ((s.vulnNow && s.vulnNow[u.id]) || 1) * ampOf(s, op)); if (f <= 0) return; ((s.slowNow = s.slowNow || {})[u.id] = s.slowNow[u.id] || []).push({ f: f, op: op }); if (linger > 0 && (!u.linger || u.linger.f * u.linger.t <= f * linger)) u.linger = { f: f, t: Math.round(linger), op: op }; }
  /** The speed share a unit walks at this tick: the strongest slow on it counts in full, every other source adds SLOW_STACK of its depth (slows do not multiply), never under SLOW_FLOOR. */
  function speedMult(s, u) {
    var fs = ((s.slowNow && s.slowNow[u.id]) || []).map(function (x) { return x.f; });
    if (u.linger && u.linger.t > 0 && !((s.slowNow && s.slowNow[u.id]) || []).some(function (x) { return x.op === u.linger.op; })) fs.push(u.linger.f);
    fs.sort(function (a, b) { return b - a; }); var d = 0; fs.forEach(function (f, i) { d += i === 0 ? f : f * L.SLOW_STACK; });
    var m = Math.max(L.SLOW_FLOOR, 1 - d); if (u.type === 'SPRINTER') m = 1 - (1 - m) * L.SPRINT_RES; // SPRINTER: the whole slow bites SPRINT_RES as hard
    return m;
  }
  /** The live units on any of these streets. A unit at a junction counts as on every street that meets there (no blind spot: a unit that crosses a short street in one tick stands at one of its ends at every tick). */
  function onStreets(s, list) { return liveUnits(s).filter(function (u) { if (u.seg !== null) return list.indexOf(u.seg) >= 0; var a = ADJ[u.node]; for (var i = 0; i < a.length; i++) if (list.indexOf(a[i].seg) >= 0) return true; return false; }); }
  /** Units ordered by walking distance to the site (nearest first; ties by id), those walking back last. */
  function byDist(s, ctx, us) { return us.slice().sort(function (a, b) { return dKey(s, ctx, a) - dKey(s, ctx, b) || a.id - b.id; }); }
  /** Walking distance to the site from every junction on this board (the nav's view, walls counted), one search per tick. */
  function distField(s, nav) { /* round 13: the road is chosen by the corp's cost (burned streets count longer), the distance returned is the real length walked */
    var dist = [], real = [], done = [], i; for (i = 0; i < R * R; i++) { dist[i] = Infinity; real[i] = Infinity; done[i] = false; } dist[CACHES[0]] = 0; real[CACHES[0]] = 0; var view = { kind: 'PATROL', nav: nav };
    for (;;) { var u = -1, best = Infinity; for (i = 0; i < R * R; i++) if (!done[i] && dist[i] < best) { best = dist[i]; u = i; } if (u < 0) break; done[u] = true; for (var k = 0; k < ADJ[u].length; k++) { var e = ADJ[u][k], nd = dist[u] + edgeCost(s, e.seg, view); if (nd < dist[e.to]) { dist[e.to] = nd; real[e.to] = real[u] + segLen(s, e.seg); } } }
    return real;
  }
  function dKey(s, ctx, u) { if (ctx.d[u.id] === undefined) { var nav = shielded(s, u), k = nav ? 'fn' : 'f', f = ctx[k] || (ctx[k] = distField(s, nav)), d = u.seg === null ? f[u.node] : (u.rev > 0 ? 5000 : (segLen(s, u.seg) - u.prog) + f[u.to]); ctx.d[u.id] = d + (u.rev > 0 ? 5000 : 0); } return ctx.d[u.id]; }
  function cdReady(s, op, key) { return (s.cd[op][key] || 0) <= 0; }
  function setCd(s, op, key, t) { s.cd[op][key] = t; }
  /** KILL BOX and COVER FIRE: the gunfire multiplier on a unit. */
  function gunMult(s, u) {
    var m = 1; if (u.seg === null) return m;
    if (u.stop > 0 && u.stopKind === 'trap' && comboOn(s, 'KILLBOX', u.seg)) { m *= L.KILL_X * L.COMBO_X; comboFire(s, 'KILLBOX', u.seg, 'K' + s.squadNext + u.seg, 'units a trap froze on ' + u.seg + ' take x' + (L.KILL_X * L.COMBO_X) + ' gunfire.'); }
    if (comboOn(s, 'COVER', u.seg)) { m *= L.COVER_MULT * L.COMBO_X; comboFire(s, 'COVER', u.seg, 'Q' + s.squadNext + u.seg, 'gunfire on ' + u.seg + ' is ' + (L.COVER_MULT * L.COMBO_X) + 'x as strong.'); }
    return m;
  }
  /** FORENSICS (round 10c): every FORENSICS that has come on and not been routed (on the map, or gone unrouted: an outpost, the site) cuts the burn cuts x (1 - FORENSICS_CUT) each (never under FORENSICS_MIN). Rout it to lift its cut. */
  function forensicsMult(s) { var n = s.units.filter(function (u) { return u.type === 'FORENSICS' && !u.ghost && !u.routed; }).length; return Math.max(L.FORENSICS_MIN, 1 - L.FORENSICS_CUT * n); }
  function eligible(u) { return u.stop <= 0 && u.rev <= 0 && !u.routed && u.immune <= 0; }
  /** Round 10: a unit the base shot can hit: any unit on its streets that is not routed or walking back. */
  function shootable(u) { return u.rev <= 0 && !u.routed; }

  function actGunner(s, op, ctx) {
    var us = onStreets(s, mine(s, op)), fu = famOf(s, 'GUNNER', 'FOLLOW-UP'), aim = famOf(s, 'GUNNER', 'AIM'), hot = famOf(s, 'GUNNER', 'HOT'), smk = famOf(s, 'GUNNER', 'SMOKE');
    if (cdReady(s, op, 'BASE')) {
      var shots = byDist(s, ctx, us.filter(shootable)).slice(0, 1 + (capB(aim) ? L.CAP2.AIM_SHOTS : 0)), t = shots[0]; // round 10: the base shot hits a stopped unit too (a stalled unit under fire routs); the pin only lands on a walking one. Round 14: AIM's second capstone shoots one more
      if (t) {
        var tg = capA(fu) ? shots.concat(us.filter(function (x) { return x.seg === t.seg && shootable(x) && shots.indexOf(x) < 0; })) : shots;
        tg.forEach(function (u) { var gm = gunMult(s, u); if (eligible(u)) stopUnit(s, u, op, (L.GUN_PIN + (capB(fu) ? L.CAP2.FU_PIN : 0)) * gm, 'pin'); if (shots.indexOf(u) < 0) return; /* round 10: the FOLLOW-UP capstone spreads the PIN (as its text says), not the shot */ var held = capA(aim) || capA(hot) ? { AIM: capA(aim) && synOK(s, u, 'AIM', op), HOT: capA(hot) && synOK(s, u, 'HOT', op) } : {}; /* round 12: synergy capstones read the hold before the shot */ hitMorale(s, u, op, L.GUN_MORALE * gm * (held.AIM ? L.CAP.AIM_CRIT : 1), 'shot');
          if (held.HOT && !u.routed) u.panic = { a: L.CAP.HOT_OVER, t: L.CAP.HOT_T, op: op }; });
        setCd(s, op, 'BASE', L.GUN_CD); s.acts.push({ op: op, fam: 'PIN', segs: [t.seg] });
      }
    }
    if (fu && cdReady(s, op, 'FU')) { var c = byDist(s, ctx, us.filter(eligible)).slice(0, 1 + famAmt(s, 'FOLLOW-UP', 'CHAIN', fu.str)); if (c.length) { c.forEach(function (u) { stopUnit(s, u, op, famAmt(s, 'FOLLOW-UP', 'STOP', fu.str) * ampOf(s, op) * gunMult(s, u), 'pin'); hitMorale(s, u, op, famAmt(s, 'FOLLOW-UP', 'MORALE', fu.str) * gunMult(s, u), 'pin'); }); setCd(s, op, 'FU', famCd('FOLLOW-UP')); s.acts.push({ op: op, fam: 'FOLLOW-UP', segs: c.map(function (u) { return u.seg; }) }); noteOnce(s, op + 'FU' + s.squadNext, 'fire', op + ' FOLLOW-UP: ' + statText('FOLLOW-UP', fu.str, s) + '.'); } }
    if (aim && cdReady(s, op, 'AIM')) { var a = byDist(s, ctx, onStreets(s, within(s, op, famAmt(s, 'AIM', 'AREA', aim.str) + (aim.cap ? L.CAP.AIM_AREA : 0))).filter(function (u) { return !u.routed && u.rev <= 0; }))[0];
      if (a) { var cc = famAmt(s, 'AIM', 'CRIT', aim.str), cm = critMult(s, op, a, heldByOther(s, a, 'GUNNER') ? cc : Math.min(cc, 10 * L.AIM_FREE_CRIT)) /* round 13: at most AIM_FREE_CRIT on a unit nobody else holds */, dmg = hitMorale(s, a, op, famAmt(s, 'AIM', 'MORALE', aim.str) * cm * gunMult(s, a), cm > 1 ? 'crit' : 'shot'); setCd(s, op, 'AIM', famCd('AIM')); s.acts.push({ op: op, fam: 'AIM', segs: [a.seg] }); if (cm > 1 && dmg > 0) noteOnce(s, op + 'CR' + a.id, 'fire', op + ' AIM crits ' + a.type + ' #' + a.id + ' for ' + r2(dmg) + ' morale.'); } }
    if (hot) (capB(hot) ? onStreets(s, within(s, op, L.CAP2.HOT_AREA)) : us).forEach(function (u) { if (u.routed) return; hitMorale(s, u, op, famAmt(s, 'HOT', 'OVER', hot.str) * gunMult(s, u), 'hot'); });
  }
  function actSapper(s, op) {
    var vi = famOf(s, 'SAPPER', 'VIRUS'); if (!vi) return; var area = famAmt(s, 'VIRUS', 'AREA', vi.str), segs = [];
    trapsOf(s, op).forEach(function (sg) { [sg].concat(area > 0 ? adjacentSegs(sg) : []).forEach(function (x) { if (segs.indexOf(x) < 0) segs.push(x); }); });
    onStreets(s, segs).forEach(function (u) { slowUnit(s, u, op, famAmt(s, 'VIRUS', 'SLOW', vi.str) / 10, famAmt(s, 'VIRUS', 'LINGER', vi.str)); bump(s, 'SAPPER', 'slow', 1); hitMorale(s, u, op, famAmt(s, 'VIRUS', 'OVER', vi.str) * (capB(vi) ? L.CAP2.VIRUS_OVER : 1) * (u.type === 'SPRINTER' ? L.SPRINT_RES : 1), 'chill'); });
  }
  function actHacker(s, op, ctx) {
    var us = onStreets(s, mine(s, op)), jm = famOf(s, 'HACKER', 'JAM'), hw = famOf(s, 'HACKER', 'HAYWIRE'), wp = famOf(s, 'HACKER', 'WIPE');
    if (cdReady(s, op, 'BASE')) { var tg = byDist(s, ctx, us.filter(eligible)).slice(0, capA(jm) ? 2 : 1);
      if (tg.length) { tg.forEach(function (u) { hitMorale(s, u, op, L.HACK_MORALE + (capB(jm) ? L.CAP2.JAM_MORALE : 0), 'jam'); if (!u.routed && stopUnit(s, u, op, L.HACK_JAM * ampOf(s, op), 'jam') > 0) { if (capA(hw)) u.jamRev = L.CAP.HAY_REV; } }); setCd(s, op, 'BASE', L.HACK_CD); s.acts.push({ op: op, fam: 'JAM', segs: tg.map(function (u) { return u.seg; }) }); } }
    if (jm && cdReady(s, op, 'JAM')) { var c = byDist(s, ctx, us.filter(eligible)).slice(0, 1 + famAmt(s, 'JAM', 'CHAIN', jm.str)); if (c.length) { c.forEach(function (u) { stopUnit(s, u, op, famAmt(s, 'JAM', 'STOP', jm.str) * ampOf(s, op), 'jam'); hitMorale(s, u, op, famAmt(s, 'JAM', 'MORALE', jm.str), 'jam'); }); setCd(s, op, 'JAM', famCd('JAM')); s.acts.push({ op: op, fam: 'JAM', segs: c.map(function (u) { return u.seg; }) }); noteOnce(s, op + 'JM' + s.squadNext, 'fire', op + ' JAM: ' + statText('JAM', jm.str, s) + '.'); } }
    if (hw && cdReady(s, op, 'HAY')) { var h = byDist(s, ctx, us.filter(function (u) { return !u.routed && u.rev <= 0 && u.type !== 'DISCIPLINED'; })).slice(0, 1 + famAmt(s, 'HAYWIRE', 'CHAIN', hw.str)); if (h.length) { h.forEach(function (u) { var t = reverseUnit(s, u, op, famAmt(s, 'HAYWIRE', 'REVERSE', hw.str)); if (t) noteOnce(s, op + 'HW' + u.id + s.squadNext, 'fire', op + ' HAYWIRE walks ' + u.type + ' #' + u.id + ' back ' + t + ' ticks.'); if (t && capB(hw)) hitMorale(s, u, op, L.CAP2.HAY_MORALE, 'jam'); }); setCd(s, op, 'HAY', famCd('HAYWIRE')); s.acts.push({ op: op, fam: 'HAYWIRE', segs: h.map(function (u) { return u.seg; }) }); } }
  }
  function actFixer(s, op) {
    var ch = famOf(s, 'FIXER', 'CHILL');
    var us = onStreets(s, within(s, op, capA(ch) ? L.CAP.CHILL_AREA : 0));
    us.forEach(function (u) { slowUnit(s, u, op, L.FIX_SLOW, 0); bump(s, 'FIXER', 'slow', 1); });
    if (ch) { onStreets(s, within(s, op, famAmt(s, 'CHILL', 'AREA', ch.str))).forEach(function (u) { slowUnit(s, u, op, famAmt(s, 'CHILL', 'SLOW', ch.str) / 10, famAmt(s, 'CHILL', 'LINGER', ch.str) + (capB(ch) ? L.CAP2.CHILL_LINGER : 0)); bump(s, 'FIXER', 'slow', 1); hitMorale(s, u, op, famAmt(s, 'CHILL', 'OVER', ch.str) * (u.type === 'SPRINTER' ? L.SPRINT_RES : 1), 'chill'); }); }
  }
  /** Prepass each tick: MARK vulnerability on units, REWIRE rate for allies sharing a junction. */
  function prepass(s) {
    s.vulnNow = {}; s.rateNow = {}; s.rearmX = {};
    s.insts.forEach(function (f) {
      if (s.cls[f] !== 'FIXER' || !acts(s, f)) return; var mk = famOf(s, 'FIXER', 'MARK'), rw = famOf(s, 'FIXER', 'REWIRE');
      if (mk) onStreets(s, within(s, f, famAmt(s, 'MARK', 'AREA', mk.str) + (capA(mk) ? L.CAP.MARK_AREA : 0))).forEach(function (u) { s.vulnNow[u.id] = Math.max(s.vulnNow[u.id] || 1, 1 + (famAmt(s, 'MARK', 'VULN', mk.str) + (capB(mk) ? L.CAP2.MARK_VULN : 0)) / 10); });
      if (rw) { var near = nodesWithin(s.ops[f], famAmt(s, 'REWIRE', 'AREA', rw.str) - 1); s.insts.forEach(function (j) { if (j !== f && acts(s, j) && blockNodes(s.ops[j]).some(function (n) { return near.indexOf(n) >= 0; })) { s.rateNow[j] = Math.max(s.rateNow[j] || 0, (famAmt(s, 'REWIRE', 'RATE', rw.str) + (capB(rw) ? L.CAP2.REWIRE_RATE : 0)) / 10); if (capA(rw) && s.cls[j] === 'SAPPER') s.rearmX[j] = L.CAP.REWIRE_REARM; } }); }
    });
    if (s.doctrine === 'SUPPORT') s.insts.forEach(function (j) { s.rateNow[j] = (s.rateNow[j] || 0) + L.DOCTRINE.SUPPORT; });
  }

  // ---- EVIDENCE BURN by routs (round 10c, designer 2026-12-17: "100 percent is deter all enemies. Upgrades help to reduce the number needed to repel."). No time burn: the BURN meter rises only when a corp unit routs ----
  function evPer() { return L.EVIDENCE / CACHES.length; }
  /** Every real corp unit of the raid, from the fixed wave rules (hunters included, DECOY ghosts not): known at raid start, never reads the build. */
  function unitsTotal(s) { var n = 0; for (var i = 0; i < nWaves(); i++) n += squadKinds(s.seed, i, s.cmd).length; return n; } // round 14: riders are extra, never in the total
  /** The burned share: routed units over every unit of the raid. */
  function burnShare(s) { return s.unitsTotal ? s.burned / s.unitsTotal : 0; }
  /** The cuts to the share needed, before the FORENSICS cut: each held burn family (-X% burn needed), its capstone, the doctrine (round 10d: no FIXER base cut). {source: share}. Reads only the build. */
  function burnCuts(s) {
    var out = {}; TYPE_LETTERS.forEach(function (t) { s.stack[t].forEach(function (w) { var c = depthCut(w.n); if (c > 0) out[w.fam] = c; }); }); // round 11 BURN ON DEPTH: each family's step 2 and capstone
    return out;
  }
  /** Round 11: the burn cut a family stack of n picks carries: DEPTH_CUT.step2 from its 2nd pick, DEPTH_CUT.cap more at its capstone (CAP_AT). */
  function depthCut(n) { return (n >= 2 ? L.DEPTH_CUT.step2 : 0) + (n >= L.CAP_AT ? L.DEPTH_CUT.cap : 0); }
  /** Round 11: the burn cut one more pick adds to a family holding n picks (0 at most steps). */
  function depthAdd(n) { return r2(depthCut(n + 1) - depthCut(n)); }
  /** The share of the raid's units that must rout for a CLEAN EXIT: BURN_TARGET minus the base cut (round 10e) minus the upgrade cuts (x the FORENSICS cut), never under BURN_MIN. */
  function neededShare(s) { var c = burnCuts(s), t = 0; Object.keys(c).forEach(function (k) { t += c[k]; }); return Math.max(L.BURN_MIN, baseNeeded() - t * forensicsMult(s)); }
  /** Round 10e: the share needed on a board with no burn picks: BURN_TARGET minus the base cut every board has (FORENSICS never trims it). */
  function baseNeeded() { return L.BURN_TARGET - (L.BURN_BASE_CUT || 0); }
  /** The share still needed, of the needed share (0 = clean): it sets the tier. */
  function shortShare(s) { var n = neededShare(s); return Math.max(0, n - burnShare(s)) / n; }
  function burnReached(s) { return burnShare(s) >= neededShare(s) - 1e-9; }
  /** Integrity lost for a share still needed (in evidence, rounded up). */
  function lostOf(short) { return Math.max(0, Math.ceil(L.EVIDENCE * short - 1e-9)); }
  /** Round 9 OUTCOME TIERS: the tier of the share still needed (0 = CLEAN EXIT); the penalties stack downward. */
  function tierOf(unburned) {
    if (unburned <= 1e-9) return { key: 'CLEAN', name: 'CLEAN EXIT', penalties: [] };
    var i, pen = []; for (i = 0; i < L.TIERS.length; i++) if (unburned >= L.TIERS[i].at - 1e-9) break;
    var top = L.TIERS[Math.min(i, L.TIERS.length - 1)]; for (var k = Math.min(i, L.TIERS.length - 1); k < L.TIERS.length; k++) pen.push(L.TIERS[k].text);
    return { key: top.key, name: top.key === 'INTEGRITY' ? 'INTEGRITY LOSS' : top.key === 'ELITES' ? 'ELITES' : top.key === 'HEALTH' ? 'WOUNDED' : 'OPERATIVE LOST', penalties: pen };
  }
  /** The raid ends. kind: 'burn' (the burned share reached the share needed), 'arrive' (a unit reached the site), 'held' (the last wave played out short of it), 'timeout'. */
  function finish(s, kind) {
    var a = kind === 'arrive' ? s.cacheArr[CACHES[0]] : null, hl = (kind === 'arrive' || kind === 'timeout') && s.holding, sh = kind === 'burn' ? 0 : hl ? arriveShare(s.holdBase) : kind === 'leave' ? leaveShare(s) : s.barMet ? 0 : Math.max(0.01, a ? a.short : shortShare(s)) /* round 14: a held wave lost sets one tier worse than LEAVE at its pause (arriveShare); round 13: the bar met by a rout in this very wave leaves clean; a bar only a pick brought down never does */, nd = a ? a.needed : neededShare(s), tr = tierOf(sh);
    var res = { kind: tr.key === 'CLEAN' ? 'burn' : kind, clean: tr.key === 'CLEAN', tier: tr.key, tierName: tr.name, penalties: tr.penalties, short: r2(sh), unburned: r2(sh), needed: r2(nd), burned: r2(burnShare(s)), routed: s.burned, total: s.unitsTotal, tick: s.tick, lost: tr.key === 'CLEAN' ? 0 : lostOf(sh) };
    res.wave = res.clean ? null : (s.arriverSquad || s.squadNext); res.wavesHeld = s.waveEnds.length; res.heldLoss = !!hl; res.left = kind === 'leave' || (kind === 'burn' && s.phase === 'plan'); res.exitLog = s.exitLog.slice(); res.heldWaves = s.heldWaves.slice(); if (hl) { s.prizesLost = s.banked; s.banked = []; } res.prizes = s.banked.map(function (p) { return p.key; }); res.prizesLost = s.prizesLost.map(function (p) { return p.key; }); res.prizeValue = s.banked.reduce(function (x, p) { return x + p.value; }, 0);
    res.value = r2(res.prizeValue - L.VALUE.integrity * res.lost - L.VALUE.tier[tr.key]); // bench only
    // when the clean exit came: the wave running (or just held), and whether it came before the last wave wrapped up
    res.cleanWave = res.clean ? s.squadNext : null; res.midWave = !!s.waveOpen; res.early = res.clean && (s.squadNext < nWaves() || !!s.waveOpen);
    s.result = res; s.phase = 'done'; if (s.waveOpen) closeSegment(s); s.waveOpen = false;
    var nums = s.burned + ' of ' + s.unitsTotal + ' units routed (' + Math.round(100 * burnShare(s)) + '%; ' + Math.round(100 * nd) + '% burn needed)';
    log(s, 'end', res.clean ? 'CLEAN EXIT at tick ' + res.tick + ': ' + nums + (res.midWave ? ', in the middle of wave ' + s.squadNext : ', after wave ' + s.squadNext) + (res.prizes.length ? ', with ' + res.prizes.join(', ') : '') + (res.early ? ' (before the last wave wrapped up)' : '') + '. The evidence is burned; the cell leaves clean and the site is the corp\'s.'
      : (kind === 'arrive' ? 'The ' + s.arriver + ' reaches the site at tick ' + res.tick : kind === 'leave' ? 'The cell LEAVES after wave ' + s.squadNext : kind === 'held' ? 'Every wave has played out' : 'Time ran out') + ': ' + (hl ? 'a HELD wave is lost (it counts as ' + Math.round(100 * sh) + '% still to go' + (res.prizesLost.length ? '; ' + res.prizesLost.join(', ') + ' lost' : '') + '): ' : nums + ', ' + Math.round(100 * sh) + '% of the needed share still to go: ') + res.tierName + '. Penalties: ' + res.penalties.join('; ') + ' (' + res.lost + ' integrity).' + (res.prizes.length ? ' Prizes kept: ' + res.prizes.join(', ') + '.' : ''));
  }

  // ---- one tick ----
  /** At a junction: the next street (a false sign first, else the nav's route). */
  /** Walking distance from one junction to every junction on this board. */
  function distFrom(s, from) {
    var dist = [], done = [], i; for (i = 0; i < R * R; i++) { dist[i] = Infinity; done[i] = false; } dist[from] = 0;
    for (;;) { var u = -1, best = Infinity; for (i = 0; i < R * R; i++) if (!done[i] && dist[i] < best) { best = dist[i]; u = i; } if (u < 0) break; done[u] = true; for (var k = 0; k < ADJ[u].length; k++) { var e = ADJ[u][k], nd = dist[u] + edgeCost(s, e.seg); if (nd < dist[e.to]) dist[e.to] = nd; } }
    return dist;
  }
  /** Round 10 HUNTER: its target from a junction: the nearest working installation by walking distance to a junction of its rooftop (ties by installation id), {inst, node, d}, or null (none working). */
  function hunterTarget(s, from) {
    var d = distFrom(s, from), best = null;
    s.insts.slice().sort().forEach(function (i) { if (!acts(s, i)) return; blockNodes(s.ops[i]).forEach(function (n) { if (d[n] < Infinity && (!best || d[n] < best.d)) best = { inst: i, node: n, d: d[n] }; }); });
    return best;
  }
  /** Where a unit walks: the site, or (a HUNTER) the junction of its target's rooftop. */
  function goalOf(s, u, from) { if (u.type !== 'HUNTER') return CACHES[0]; var t = hunterTarget(s, from === undefined ? u.node : from); return t ? t.node : CACHES[0]; }
  /** A HUNTER at its target's rooftop switches it off (the rest of this wave and HUNTER.waves more) and leaves. */
  function hunt(s, u, inst) {
    var w = Math.max(0, s.squadNext - 1); s.hunted[inst] = Math.max(s.hunted[inst] === undefined ? -1 : s.hunted[inst], w + L.HUNTER.waves); if (!s.off[inst]) s.offTally.hunt++; s.off[inst] = 1; s.hunts++; s.ver = ++VERSEQ;
    u.out = s.tick; u.hunted = inst; if (!u.ghost) { s.huntEscapes = (s.huntEscapes || 0) + 1; s.unitsTotal = Math.max(1, s.unitsTotal - 1); } /* round 12 (designer 4 A): an escaped hunter leaves the unit total (it neither burns nor raises the bar) */ /* round 11 (designer 2 A, reverses the round 10d answer): a hunter counts only when routed; one that finishes its hunt escapes uncounted */ log(s, 'hunt', 'HUNTER #' + u.id + ' reaches the rooftop of ' + inst + ' (' + s.cls[inst] + ') and switches it off through wave ' + (s.hunted[inst] + 1) + '; the hunter leaves (it escapes: it does not count as burned and leaves the unit total, now ' + s.unitsTotal + ').');
  }
  function chooseNext(s, u) {
    if (u.type === 'NAV' && !u.ghost && s.signs[u.node]) stripSign(s, u); // round 12 (designer 6 A)
    var goal = CACHES[0]; if (u.type === 'HUNTER' && !u.ghost) { var ht = hunterTarget(s, u.node); if (ht && ht.d === 0) { hunt(s, u, ht.inst); return; } if (ht) goal = ht.node; }
    var view = viewOf(s, u), nb = u.noBack && u.noBack.node === u.node ? u.noBack.seg : null, p = routeBan(s, u.node, view, goal, nb); if (!p || p.length < 2) return;
    var g = signFor(s, u.node, u.came, u.signed, view.nav);
    if (g) { u.signed[u.node] = 1; u.seg = g.seg; u.to = otherEnd(g.seg, u.node); u.noBack = { node: u.to, seg: g.seg }; s.signTakes++; bump(s, 'HACKER', 'signs', 1); if (!u.ghost) s.acts.push({ op: g.inst, fam: 'SIGN', segs: [g.seg] });
      noteOnce(s, 'SG' + u.id + ':' + u.node, 'fire', u.type + ' #' + u.id + ' follows the false sign at junction ' + u.node + ' down ' + g.seg + '.');
      var sgw = famOf(s, 'HACKER', 'SIGNAL'), sst = (sgw ? famAmt(s, 'SIGNAL', 'STOP', sgw.str) : 0) + (capA(sgw) ? L.CAP.SIGNAL_STOP : 0); if (sst > 0) stopUnit(s, u, g.inst, sst, 'jam'); if (sgw) hitMorale(s, u, g.inst, famAmt(s, 'SIGNAL', 'MORALE', sgw.str) + (capB(sgw) ? L.CAP2.SIGNAL_MORALE : 0), 'sign'); }
    else { u.seg = segBetween(u.node, p[1]); u.to = p[1]; u.noBack = null; }
    u.prog = 0;
  }
  /** Round 9: the traps a unit crosses this tick (its walk passed the TRAP_AT middle of a trapped street). The first real unit to cross an armed trap sets it off: a SWEEPER without being frozen; anyone else is frozen (BLAST capstone: every unit on the street); a DETOUR trap (DELAY, or the DELAY capstone, or GHOST TRAP) turns the frozen unit back so it takes another road (a NAV is frozen but never detoured). The trap re-arms after TRAP_CD. */
  function crossTrap(s, u, before) {
    var tr = s.traps[u.seg]; if (!tr || tr.cd > 0 || u.ghost || u.rev > 0 || u.routed) return; var len = segLen(s, u.seg), mid = len * L.TRAP_AT; if (!(before < mid && u.prog >= mid)) return;
    var sap = tr.inst, spec = trapSpec(s); tr.cd = L.TRAP_CD; s.trapsFired++; s.acts.push({ op: sap, fam: 'TRAP', segs: [u.seg] });
    if (L.SWEEP && u.type === 'SWEEPER') { noteOnce(s, 'SW' + u.id + u.seg + s.tick, 'stall', 'SWEEPER #' + u.id + ' sets off the trap on ' + u.seg + ' without being frozen.'); return; }
    var victims = spec.all ? liveUnits(s).filter(function (x) { return x.seg === u.seg && !x.ghost && x.rev <= 0 && x.type !== 'SWEEPER'; }) : [u];
    var detour = tr.kind === 'DETOUR' || spec.allDetour || comboOn(s, 'GHOST', u.seg), vi = famOf(s, 'SAPPER', 'VIRUS'), bl = famOf(s, 'SAPPER', 'BLAST'), tm = L.TRAP_MORALE + (bl ? famAmt(s, 'BLAST', 'MORALE', bl.str) : 0);
    var gots = [];
    victims.forEach(function (v) {
      var got = stopUnit(s, v, sap, spec.freeze, 'trap'); gots.push(got); hitMorale(s, v, sap, tm + (detour && v.type !== 'NAV' && v.seg !== null ? spec.back : 0), 'trap'); if (got > 0 && capA(vi)) v.linger = { f: famAmt(s, 'VIRUS', 'SLOW', vi.str) / 10, t: L.CAP.VIRUS_T + got, op: sap };
      if (detour && v.type !== 'NAV' && v.seg !== null) { var from = v.node; turnBack(s, v); v.revDir = false; v.noBack = { node: from, seg: v.seg }; if (comboOn(s, 'GHOST', v.seg) && tr.kind !== 'DETOUR' && !spec.allDetour) comboFire(s, 'GHOST', v.seg, 'G' + v.id + s.tick, 'the trap on ' + v.seg + ' turns ' + v.type + ' #' + v.id + ' back.'); }
    });
    noteOnce(s, 'TR' + u.seg + s.tick, 'stall', 'TRAP on ' + u.seg + ' (' + sap + ') freezes ' + victims.map(function (v, k) { return v.type + ' #' + v.id + ' ' + gots[k] + ' ticks'; }).join(', ') + (s.cmd === 'SIEGE' ? ' (SIEGE: x' + L.SIEGE_X + ')' : '') + (detour ? ' and turns ' + (victims.length > 1 ? 'them' : 'it') + ' back' : '') + '; it re-arms in ' + L.TRAP_CD + '.');
  }
  function arriveNode(s, u) {
    u.came = u.seg; u.node = u.to; u.seg = null; u.to = null; if (!u.ghost && !u.routed && u.type !== 'HUNTER') { var hp = siteHops()[u.node], cw = u.squad - 1; if (s.closest[cw] === undefined || s.closest[cw] === null || hp < s.closest[cw]) s.closest[cw] = hp; }
    if (u.ghost) { u.out = s.tick; s.ghostsSeen++; noteOnce(s, 'GH' + u.squad + ':' + u.entry, 'out', 'A contact from node ' + u.entry + ' vanishes at junction ' + u.node + ': it was a DECOY ghost.'); return; }
    if (s.outpostsOn && !u.routed && !s.outposts[u.node] && outpostNodes(s).indexOf(u.node) >= 0) { s.outposts[u.node] = { tick: s.tick, by: u.type + ' #' + u.id, squad: u.squad }; s.ver = ++VERSEQ;
      // round 11 (designer 3 A): the taker leaves and rejoins the FINAL PUSH at this outpost (it stays one of the raid's units: routed there, it burns). In the final push itself there is no later wave, so it takes the outpost and walks on.
      if (isFinalPush(u.squad - 1)) { log(s, 'outpost', 'OUTPOST TAKEN: ' + u.type + ' #' + u.id + ' takes the outpost at junction ' + u.node + ' and walks on (the final push).'); }
      else { u.out = s.tick; u.tookOutpost = true; s.outpostLeft++; s.rejoin.push({ kind: u.type, node: u.node, uid: u.id, rider: !!u.rider }); log(s, 'outpost', 'OUTPOST TAKEN: ' + u.type + ' #' + u.id + ' takes the outpost at junction ' + u.node + ' and leaves; it rejoins the FINAL PUSH there (final push +' + s.rejoin.length + '), and from the next wave some corp units enter there.'); return; } }
    if (u.type === 'HUNTER') { var ht = hunterTarget(s, u.node); if (ht && ht.d === 0) { hunt(s, u, ht.inst); return; } }
    if (u.node === CACHES[0]) { u.atSite = true; u.arrT = s.tick; if (s.firstArrival === null) s.firstArrival = s.tick; if (s.arrival === null) { s.arrival = s.tick; s.arriver = u.type + ' #' + u.id; s.arriverSquad = u.squad; s.arriverOutpost = !!u.fromOutpost; } if (!s.cacheArr[u.node]) s.cacheArr[u.node] = { tick: s.tick, short: shortShare(s), needed: neededShare(s), burned: burnShare(s), by: u.type + ' #' + u.id }; }
  }
  /** One tick of one unit walking back toward its entry (rout or HAYWIRE): barricades do not hold it; at its entry it waits. */
  function walkBack(s, u, m) {
    if (u.seg === null) { if (u.node === u.entry) return; var p = route(NOS, u.node, null, u.entry); if (!p || p.length < 2 || p[1] === CACHES[0]) return; /* never walks back through the site */ u.seg = segBetween(u.node, p[1]); u.to = p[1]; u.prog = 0; }
    u.prog = Math.min(segLen(s, u.seg), u.prog + L.RATE * u.sp * m);
    if (u.prog >= segLen(s, u.seg)) { u.came = u.seg; u.node = u.to; u.seg = null; u.to = null; }
  }
  /** Round 10: one tick of a routed unit walking home (ROUT_SPEED x its speed, nothing holds it); at its entry it leaves the map for good (so does a unit whose way home would cross the site). */
  function walkHome(s, u) {
    var leave = function () { u.out = s.tick; u.home = true; s.routedHome++; };
    if (u.seg === null) { if (u.node === u.entry) return leave(); var p = route(NOS, u.node, null, u.entry); if (!p || p.length < 2 || p[1] === CACHES[0]) return leave(); u.seg = segBetween(u.node, p[1]); u.to = p[1]; u.prog = 0; }
    u.prog = Math.min(segLen(s, u.seg), u.prog + L.RATE * u.sp * L.ROUT_SPEED);
    if (u.prog >= segLen(s, u.seg)) { u.came = u.seg; u.node = u.to; u.seg = null; u.to = null; if (u.node === u.entry) leave(); }
  }
  /** The walk-back (HAYWIRE) ends: the unit turns toward the site again. */
  function endWalkBack(s, u) {
    u.revDir = false; u.revImmune = L.REV_GRACE;
    if (u.seg !== null) { var p = route(s, u.to, viewOf(s, u), CACHES[0]); if (p && p.length > 1 && p[1] === u.node) { var t = u.node; u.node = u.to; u.to = t; u.prog = Math.max(0, segLen(s, u.seg) - u.prog); } }
    u.signed = {}; u.noBack = null;
  }
  function step(s) {
    ensure(s); if (s.phase !== 'run') return;
    s.tick++; s.fired = []; s.acts = []; s.hits = []; s.slowPrev = s.slowNow || {}; s.slowNow = {}; // round 12: last tick's slows count as a hold for the synergy capstones (the FIXER acts after the GUNNER)
    var ctx = { d: {} };
    prepass(s);
    // cooldowns recover (OVERCLOCK, REWIRE), traps re-arm (a working SAPPER only; REWIRE capstone x3, REGROW x2), then every working installation acts
    s.insts.forEach(function (op) { var dec = (s.bonus[s.ops[op]] === 'OVERCLOCK' && acts(s, op) ? 1 + L.BONUS_SPEED : 1) * (1 + (s.rateNow[op] || 0)); Object.keys(s.cd[op]).forEach(function (k) { if (s.cd[op][k] > 0) s.cd[op][k] = Math.max(0, s.cd[op][k] - dec); }); });
    var blB = capB(famOf(s, 'SAPPER', 'BLAST')); Object.keys(s.traps).sort().forEach(function (sg) { var tr = s.traps[sg], op = tr.inst; if (tr.cd <= 0 || !acts(s, op)) return; var dec = (s.bonus[s.ops[op]] === 'OVERCLOCK' ? 1 + L.BONUS_SPEED : 1) * (1 + (s.rateNow[op] || 0)) * (s.rearmX[op] || 1) * (comboOn(s, 'REGROW', sg) ? L.REGROW : 1) * (blB ? L.CAP2.BLAST_REARM : 1); tr.cd = Math.max(0, tr.cd - dec); if (tr.cd <= 0 && comboOn(s, 'REGROW', sg)) comboFire(s, 'REGROW', sg, 'R' + s.squadNext + sg, 'the trap on ' + sg + ' re-arms x' + L.REGROW + ' as fast.'); });
    s.insts.forEach(function (op) { if (!acts(s, op)) return; var c = s.cls[op]; if (c === 'GUNNER') actGunner(s, op, ctx); else if (c === 'SAPPER') actSapper(s, op); else if (c === 'HACKER') actHacker(s, op, ctx); else actFixer(s, op); });
    // units
    s.units.forEach(function (u) {
      if (u.atSite || u.out) return;
      if (u.immune > 0) u.immune--; if (u.revImmune > 0 && u.rev <= 0) u.revImmune--; if (u.linger && u.linger.t > 0) u.linger.t--;
      if (u.panic && u.panic.t > 0 && !u.routed) { var pn = u.panic; pn.t--; hitMorale(s, u, pn.op, pn.a, 'panic'); }
      if (u.routed) { walkHome(s, u); if (!u.out) cascade(s, u); return; }
      var m = speedMult(s, u);
      if (!u.ghost && L.HELD_MORALE > 0 && (u.stop > 0 || m < 1 - 1e-9)) heldMorale(s, u, m); // round 11: a unit held (stopped or slowed) loses a little morale each tick
      if (u.routed) return;
      if (u.stop > 0) { u.stop--; if (u.stop === 0) { if (u.type !== 'HARDENED') u.immune = Math.max(u.immune, L.STOP_GRACE); if (u.jamRev && u.stopKind === 'jam') { var jr = u.jamRev; u.jamRev = 0; reverseUnit(s, u, u.stopBy, jr); }
          else if (u.stopKind === 'jam' && u.seg !== null && comboOn(s, 'CHAINPIN', u.seg) && !u.chainPin) { u.chainPin = 1; stopUnit(s, u, u.stopBy, L.CHAIN_PIN * L.COMBO_X, 'pin'); comboFire(s, 'CHAINPIN', u.seg, 'C' + u.id + s.tick, 'the jammed ' + u.type + ' #' + u.id + ' is pinned the moment the jam ends.'); } else u.chainPin = 0; } return; }
      if (u.rev > 0) { walkBack(s, u, m); u.rev--; if (u.rev <= 0) endWalkBack(s, u); return; }
      if (u.seg === null) { if (u.node === CACHES[0]) return; chooseNext(s, u); if (u.seg === null) return; }
      var len = segLen(s, u.seg), before = u.prog;
      if (u.prog < len) u.prog = Math.min(len, u.prog + L.RATE * u.sp * m);
      crossTrap(s, u, before); if (u.stop > 0) return;
      if (u.prog >= len) arriveNode(s, u);
    });
    // round 10c: the raid ends (an arrival, the burned share reaching the share needed, or time)
    var done = burnReached(s);
    if (s.measure) { if (done && s.burnDone === null) s.burnDone = s.tick; if ((s.burnDone !== null && s.squadNext >= nWaves() && !s.waveOpen) || s.tick >= L.MAX_T) { s.meanArrival = s.units.filter(function (u) { return !u.ghost; }).reduce(function (a, u) { return a + (u.atSite ? u.arrT : L.MAX_T); }, 0) / Math.max(1, s.units.filter(function (u) { return !u.ghost; }).length); s.meanTransit = s.units.filter(function (u) { return !u.ghost; }).reduce(function (a, u) { return a + (u.atSite ? u.arrT : L.MAX_T) - u.spawnT; }, 0) / Math.max(1, s.units.filter(function (u) { return !u.ghost; }).length); s.result = { kind: 'measure', win: false, tick: s.tick, lost: 0 }; s.phase = 'done'; return; } }
    else {
      if (Object.keys(s.cacheArr).length >= CACHES.length) return finish(s, 'arrive'); // round 10c: an arrival ends the raid; the share still needed at that moment sets the tier (0 = a CLEAN EXIT: the rout that finished the burn came first)
      if (s.tick >= L.MAX_T) return finish(s, 'timeout');
    }
    // round 10: the wave is resolved when no unit of it is left on the map (routed home, took an outpost, hunted, or at the site in a measured raid)
    if (s.waveOpen && realUnits(s).length === 0) endWave(s);
  }
  /** Leave the pause and run until the running wave plays out (the next pause) or the raid ends. */
  function resume(s) { if (mustChoose(s)) { if (s.barMet) { leave(s); return; } hold(s); } /* no choice made: leave once the bar is met, else hold */ if (s.phase === 'plan') { if (!s.decided) { var a = s.noPicks ? null : autoPick(s); if (a) pick(s, a.id); else skip(s); } begin(s); } var g = 0; while (s.phase === 'run' && g++ < L.MAX_T + 10) step(s); }
  /** The result if you act no more (bots and tests only: the page never shows it). */
  function outcome(s) { var c = clone(s); if (c.phase === 'setup') { var r = startRaid(c); if (r) return null; } while (c.phase !== 'done') resume(c); return c.result; }
  /** The raid played from a script: {setup: [[block, class], ...], signs: [[inst, node, seg]], pauses: [{pick: index, reroll, moves: [[id, block]], walls: [[id, seg]], signs: [[inst, node, seg]]}]}. */
  function playScript(seed, script, decks, opts) {
    var s = newRaid(seed, decks, opts), i = 0; (script.setup || []).forEach(function (x) { place(s, x[0], x[1]); }); (script.signs || []).forEach(function (g) { setSign(s, g[0], g[1], g[2]); }); startRaid(s);
    while (s.phase !== 'done') { var st = (script.pauses || [])[i++] || {}; if (mustChoose(s) && st.exit) { if (st.exit === 'leave') { leave(s); break; } hold(s); } if (st.reroll) reroll(s); if (st.pick !== undefined && s.offers[st.pick]) pick(s, s.offers[st.pick].id); (st.moves || []).forEach(function (m) { move(s, m[0], m[1]); }); (st.traps || st.walls || []).forEach(function (m) { setTrap(s, m[0], m[1]); }); (st.signs || []).forEach(function (g) { setSign(s, g[0], g[1], g[2]); }); resume(s); }
    return s;
  }
  function segInfo(s, sg) { var tr = s.traps[sg]; return { trap: tr ? tr.kind : '', armed: !!(tr && tr.cd <= 0), rearm: tr ? Math.ceil(tr.cd) : 0, inst: tr ? tr.inst : '', alley: SEGBY[sg].alley, combo: s.comboAt[sg] && s.tick - s.comboAt[sg].tick <= 2 ? s.comboAt[sg].name : '' }; }

  // ---- the deckbuilding layer ----
  function newDraft(seed, round) {
    var d = { seed: seed, round: round, actions: L.DRAFT_ACTIONS, offers: {}, log: [] };
    OPR.forEach(function (op, oi) {
      var pool = CARD_LIST.filter(function (c) { return c.cls === op; }).sort(function (a, b) { return a.id < b.id ? -1 : 1; }), out = [];
      for (var j = 0; j < 3; j++) { var tot = 0; pool.forEach(function (c) { tot += L.DRAFT_W[c.rar]; }); var x = hrand(seed, 500 + round, oi, j) * tot, k = 0; while (k < pool.length - 1 && x >= L.DRAFT_W[pool[k].rar]) { x -= L.DRAFT_W[pool[k].rar]; k++; } out.push(pool[k].id); pool.splice(k, 1); }
      d.offers[op] = out;
    });
    return d;
  }
  function draftTake(d, decks, op, id) { if (d.actions <= 0) return 'No draft action left this round.'; if (d.offers[op].indexOf(id) < 0) return 'That card is not on offer.'; if (decks[op].length >= L.DECK_MAX) return op + '\'s deck is full (' + L.DECK_MAX + ' cards): remove a card first.'; decks[op].push(id); d.actions--; d.log.push(op + ' takes ' + id + ' (' + CARDS[id].fam + ', ' + CARDS[id].rar + ').'); return ''; }
  function draftRemove(d, decks, op, idx) { if (d.actions <= 0) return 'No draft action left this round.'; if (decks[op].length <= L.DECK_MIN) return op + '\'s deck cannot go under ' + L.DECK_MIN + ' cards.'; if (!(idx >= 0 && idx < decks[op].length)) return 'No such card.'; var id = decks[op].splice(idx, 1)[0]; d.actions--; d.log.push(op + ' removes ' + id + ' (' + decks[op].length + ' cards left).'); return ''; }
  function odds(deck, fam) { var n = 0; deck.forEach(function (id) { if (CARDS[id].fam === fam) n++; }); return n / deck.length; }

  var BASE_L = JSON.parse(JSON.stringify(L));
  var API = {
    LEVERS: L, BASE_L: BASE_L, OPR: OPR, OPS: OPS, TYPE_LETTERS: TYPE_LETTERS, CLASS_TYPE: CLASS_TYPE, TYPE_CLASS: TYPE_CLASS, FAMILIES: FAMILIES, FAMILY_ORDER: FAMILY_ORDER, BURN_FAMS: BURN_FAMS, CARDS: CARDS, CARD_LIST: CARD_LIST, STARTER: STARTER, FAM_FROM_R5: FAM_FROM_R5,
    COMBOS: COMBOS, COMBO_PAIRS: COMBO_PAIRS, COMBO_SIG: COMBO_SIG, COMBO_BLURB: COMBO_BLURB, END_KINDS: END_KINDS, DOCTRINE_TEXT: DOCTRINE_TEXT, doctrineOf: doctrineOf, tierOf: tierOf, heatX: heatX, outpostShare: outpostShare, noSignNodes: noSignNodes, burnCuts: burnCuts, depthCut: depthCut, depthAdd: depthAdd, depthText: depthText, cmdMixText: cmdMixText, heldMorale: heldMorale, crossTrap: crossTrap, trapsOf: trapsOf, trapSpec: trapSpec, plantTraps: plantTraps, setTrap: setTrap, AXES: AXES, AXIS_VERB: AXIS_VERB, UNIT_KINDS: UNIT_KINDS, COUNTERS: COUNTERS, COUNTER_OF: COUNTER_OF, KIND_AXIS: KIND_AXIS, KIND_BLURB: KIND_BLURB, KIND_TAG: KIND_TAG,
    CAPSTONE: CAPSTONE, PIECES: PIECES, PIECE_UNIT: PIECE_UNIT, ARCHETYPES: ARCHETYPES, ARCH_ORDER: ARCH_ORDER, BASE_BLURB: BASE_BLURB,
    SEGS: SEGS, SEGBY: SEGBY, ADJ: ADJ, BLOCKSEGS: BLOCKSEGS, SEGBLOCKS: SEGBLOCKS, ALLEYS: ALLEYS, CACHES: CACHES, FRONTS: FRONTS, ENTRIES: ENTRIES, BRIDGES: BRIDGES,
    LAYOUT_NAMES: LAYOUT_NAMES, LAYOUT_DEFS: LAYOUT_DEFS, COMMANDERS: COMMANDERS, CMD_INFO: CMD_INFO, BONUS_INFO: BONUS_INFO, NOS: NOS, RANK: RANK,
    useLayout: useLayout, nWaves: nWaves, unitsTotal: unitsTotal, burnShare: burnShare, neededShare: neededShare, baseNeeded: baseNeeded, shortShare: shortShare, burnReached: burnReached, lostOf: lostOf, offerPool: offerPool, pickAdds: pickAdds, addsText: addsText, halfPause: halfPause, lastPause: lastPause, startWave: startWave, endWave: endWave, walkHome: walkHome, hunterTarget: hunterTarget, goalOf: goalOf, distFrom: distFrom, hunt: hunt, commanderOf: commanderOf, lockClassAt: lockClassAt, owSpotAt: owSpotAt, inOverwatch: inOverwatch, decoyEntriesAt: decoyEntriesAt, bonusRooftops: bonusRooftops, validBlock: validBlock, setCommander: setCommander, cmdNote: cmdNote,
    curPause: curPause, squadKinds: squadKinds, briefing: briefing, unitMorale: unitMorale, squadSize: squadSize, speedOf: speedOf,
    famAmt: famAmt, famPieces: famPieces, priceOf: priceOf, famCd: famCd, statText: statText, stackAfter: stackAfter, effStr: effStr, archetypeDecks: archetypeDecks, famOf: famOf, capOf: capOf,
    totalLevels: totalLevels, starterDecks: starterDecks, fullDecks: fullDecks, newRaid: newRaid, clone: clone, undo: undo, place: place, unplace: unplace, startRaid: startRaid, move: move,
    setSign: setSign, clearSign: clearSign, signsOf: signsOf, signCap: signCap, signReach: signReach, signNodes: signNodes, signFor: signFor, trimSigns: trimSigns,
    squadRoutes: squadRoutes, planPath: planPath, leadUnit: leadUnit, unitDist: unitDist, pauseSummary: pauseSummary, isFinalPush: isFinalPush, entryPool: entryPool, entriesAt: entriesAt,
    spin: spin, drawOffers: drawOffers, autoPick: autoPick, pick: pick, skip: skip, reroll: reroll, rerollsLeft: rerollsLeft, rerollCap: rerollCap, outpostNodes: outpostNodes, takenOutposts: takenOutposts, spawnPlan: spawnPlan, give: give, famCount: famCount, hasFam: hasFam, rebuild: rebuild, combosLive: combosLive, liveCombos: liveCombos, comboStreets: comboStreets, comboStatus: comboStatus, densest2x2: densest2x2,
    begin: begin, step: step, resume: resume, outcome: outcome, playScript: playScript, refresh: refresh, ringOfType: ringOfType, placed: placed, mine: mine, zoneOf: zoneOf, within: within, shared: shared, sharedNodes: sharedNodes, blockNodes: blockNodes, streetsWithin: streetsWithin, nodesWithin: nodesWithin, acts: acts, comboOn: comboOn,
    route: route, routeTicks: routeTicks, liveUnits: liveUnits, realUnits: realUnits, segBetween: segBetween, adjacentSegs: adjacentSegs, otherEnd: otherEnd, nid: nid, nrc: nrc, segInfo: segInfo, evPer: evPer, segLen: segLen,
    unitStatus: unitStatus, unconfirmed: unconfirmed, stopSpent: stopSpent, navOf: navOf, shielded: shielded, unitStreets: unitStreets, heldFams: heldFams, onStreets: onStreets, siteHops: siteHops, speedMult: speedMult, forensicsMult: forensicsMult, squadNav: squadNav, newDraft: newDraft, draftTake: draftTake, draftRemove: draftRemove, odds: odds, hrand: hrand, closeSegment: closeSegment, genDistrict: genDistrict,
    stopUnit: stopUnit, hitMorale: hitMorale, reverseUnit: reverseUnit, slowUnit: slowUnit, rout: rout,
    movesCap: movesCap, movesLeft: movesLeft, signsEarned: signsEarned, stripSign: stripSign, cascade: cascade, passing: passing, heldByOther: heldByOther, burnedLen: burnedLen, drawnSpawns: drawnSpawns, burnStreets: burnStreets, routStreet: routStreet, ridersAt: ridersAt, waveKinds: waveKinds, riderFor: riderFor, prizeOf: prizeOf, leaveText: leaveText, holdText: holdText, exitFrom: exitFrom, leaveShare: leaveShare, arriveShare: arriveShare, shieldable: shieldable, shieldInst: shieldInst, shielding: shielding, CAPSTONE2: CAPSTONE2, capText: capText, capA: capA, capB: capB, stepped: stepped, mustChoose: mustChoose, leave: leave, hold: hold, lockPlan: lockPlan, edgeCost: edgeCost, synOK: synOK, SYN_TEXT: SYN_TEXT };
  ['R', 'SITE', 'NB', 'NBC', 'RIVER_ROW'].forEach(function (k) { Object.defineProperty(API, k, { enumerable: true, get: function () { return ({ R: R, SITE: SITE, NB: NB, NBC: NBC, RIVER_ROW: RIVER_ROW })[k]; } }); });
  if (typeof module !== 'undefined' && module.exports) module.exports = API; else root.RG = API;
})(typeof window !== 'undefined' ? window : this);
