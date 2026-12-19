// Mock P, Class Installations: the rules of a raid. Four operative CLASSES stand on rooftops; corp waves walk a seeded district to the site; every unit routed burns evidence, and the burn still to go when the raid ends sets the penalty.
// Every effect adds to a number, multiplies one or adds an effect, and is built from one small shared set of PIECES (STOP, CHAIN, MORALE, HELD, OVER, CRIT, REVERSE, SLOW, LINGER, AREA, FREEZE, COUNT, SIGN, VULN, RATE); each piece has a hidden unit price (LEVERS.PRICE).
// The corp's waves come from seeded WAVE CONSTRUCTION RULES (map, wave, commander); nothing here reads the player's build.
// Pure deterministic sim (no DOM, no Math.random; a seeded hash for every draw; ties by id). UMD: node (require) and the page (global RG). Every tuning number is in LEVERS.
(function (root) {
  'use strict';
  var LEVERS = {
    EVIDENCE: 10,        // integrity scale: integrity lost = the share still needed x EVIDENCE (rounded up)
    BURN_TARGET: 1.0,    // the share of the raid's units to rout before any cut (1.0 = every unit)
    BURN_BASE_CUT: 0.2,   // every board starts with this cut to the share needed; FORENSICS never trims it
    BURN_MIN: 0.5,       // the share needed never drops under this
    RATE: 6.5,           // street length a unit walks per tick at speed 1
    LAYOUTS: {           // per wave: units per squad (n), morale multiplier (morale), flat morale armor per hit (armor), speed multiplier (speed). Waves per layout = the curves' length. Late waves rise in danger; the final push is the hardest
      RIVER: { n: [1, 1, 2, 3, 3, 4, 4, 5, 4, 4], morale: [0.3, 0.34, 0.38, 1.35, 2, 3, 4.6, 7.6, 12, 17.5], armor: [0, 0, 0, 0, 0.1, 0.25, 0.3, 0.35, 0.4, 0.45], speed: [0.45, 0.5, 0.54, 0.58, 0.63, 0.68, 0.73, 0.78, 0.83, 0.88] },
      GRID: { n: [1, 1, 2, 3, 4, 5, 5, 4], morale: [0.3, 0.35, 0.4, 1.35, 2, 3.4, 5.4, 8.2], armor: [0, 0, 0, 0.1, 0.25, 0.3, 0.35, 0.45], speed: [0.45, 0.5, 0.55, 0.62, 0.69, 0.76, 0.82, 0.88] },
      PLAZA: { n: [1, 1, 2, 3, 4, 4, 3], morale: [0.3, 0.36, 0.43, 1.6, 3.2, 5.7, 9.5], armor: [0, 0, 0.1, 0.2, 0.3, 0.35, 0.45], speed: [0.45, 0.5, 0.56, 0.64, 0.72, 0.79, 0.86] }
    },
    ROUT_SPEED: 1.5,     // a routed unit walks home to its entry at this multiple of its speed (slows do not hold it), then leaves the map for good
    HUNTER: { from: 2, every: 2, n: 1, waves: 2 }, // from squad `from` (0-based), every `every` squads, n units of the squad (never its majority) are HUNTERs: a hunter walks to the working installation nearest the HOT STREET (hotStreet), switches it off for the rest of the wave and `waves` more, then leaves
    OUTPOST: { on: true, nodes: { RIVER: [16, 23, 28], GRID: [10, 17, 25], PLAZA: [16, 19] }, from: 1, payFrom: 3, share: 0.2, shareStep: 0.06, shareMax: 0.6, minN: 2 }, // fixed junctions nearer the site than any entry. From wave `from` (0-based) a unit that reaches one takes it, leaves, and comes back in the final push's second beat; from the next wave round(n x min(shareMax, share + shareStep x i)) units of a squad of minN or more enter at the taken outposts. At every pause from the one after wave payFrom each standing outpost raises one offer by a rarity step
    OPENING: { waves: [1, 2] }, // these waves (0-based) march on one untaken outpost (seeded, the one drawn) instead of the site; once it falls, the rest of the wave that reach it leave the map for good (they stay in the raid's unit total)
    HEAT: 2, HEAT_X: { n: [0.75, 1, 1.25, 1.5], morale: [0.85, 1, 1.15, 1.3], speed: [0.95, 1, 1.05, 1.1] }, // the corp curve by raid heat 1-4
    TIERS: [{ at: 0.75, key: 'OPERATIVE', text: 'an operative is lost' }, { at: 0.5, key: 'HEALTH', text: 'the next netrun starts at 75% health' }, { at: 0.25, key: 'ELITES', text: 'the next netrun has more elites' }, { at: 0, key: 'INTEGRITY', text: 'HQ integrity loss' }], // the share still needed when the raid ends sets the tier; penalties stack downward
    WAVE: { heat: 1, difficulty: 0.215, minTypes: 2, fromSquad: 2, counterFrom: 1, majShare: 0.4, otherShare: 0.1, majority: null, forcedShare: 0.6 }, // squad mix: from squad fromSquad at least minTypes kinds; one counter kind leads (majShare), others fill in (otherShare). majority / forcedShare force a leader (bench only)
    UNIT: { PATROL: 10, NAV: 28, SPRINTER: 25, SWEEPER: 30, HARDENED: 18.5, DISCIPLINED: 12, FORENSICS: 9, HUNTER: 8 }, // base morale per unit kind (times the layout's and commander's morale multipliers)
    SPRINT_RES: 0.05,    // SPRINTER: slows (and the morale CHILL / VIRUS take with them) bite this share as hard
    HARD_IMMUNE: 24,     // HARDENED: immune to stops for this many ticks from the start of each stop it takes
    DISC_ARMOR: 0.81,    // DISCIPLINED: share of morale damage it ignores
    DISC_HELD: 0.5,      // a DISCIPLINED another class is holding ignores only this share of that
    DISC_BACK: 0.5,      // a walk-back (HAYWIRE) lasts this share as long on a DISCIPLINED
    SHAKE: { at: 0.5, ground: 6, run: 1.5, heldGround: 0.5 }, // TWO STAGES: a unit whose morale falls to `at` of its full morale is SHAKEN, once. It runs (`run` x its speed) for the next junction and goes to ground there for `ground` ticks, or until another shaken unit joins it; then it comes on. Nothing touches it from the moment it is shaken until it comes on. It never runs onto the site or an outpost: it runs back to the junction behind. heldGround: the share of that time when another class held it as it was shaken. at 0 = off
    HIT_CAP: 0.5,        // one hit never takes more than this share of a unit's full morale; the rest goes to the next unit on the street. Morale per tick is not a hit. 0 = off
    HELD_CAP: 0.75,      // ... this share while another class is holding the unit
    SETUP_FAMS: 4,       // families shown at setup, one per class; step 1 of the one you pick is installed. 0 = off
    FORENSICS_CUT: 0.6,  // each FORENSICS not routed (on the map, or gone unrouted) trims the upgrade cuts to the burn needed by this share
    FORENSICS_MIN: 0.1,  // never below this share of them
    REV_MAX: 9,          // a walk-back (HAYWIRE) never lasts more than this many ticks
    REV_GRACE: 3,        // after a walk-back ends the unit walks this many ticks before it can be walked back again
    SLOW_FLOOR: 0.2,     // slows never take a unit under this share of its speed
    SLOW_STACK: 0.15,    // the strongest slow on a unit counts in full, every other source adds this share of its depth
    STOP_MAX: 16,        // stop ticks on one unit never pile above this
    STOP_GRACE: 0,       // every unit walks this many ticks after a stop before it can be stopped again (HARDENED: HARD_IMMUNE)
    STOP_STREET: 12,     // no unit takes more than this many stop ticks on one street (the budget resets on its next street). 0 = off
    ENTRIES_PER: 2,
    STACK_CURVE: [0.35, 1.7, 4.2, 12.5, 18.5], // same-family stack on one class: effective strength = the picks' average strength x this for 1..5 picks (FAM_CAP reads the first three)
    STR_MAX: 45, FAM_CAP: 3, CAP_AT: 3, // effective strength cap; picks of one family on one class; the CAP_AT-th is the CAPSTONE
    DOCTRINE: { STOP: 0.12, BREAK: 0.2, SLOW: 0.12, TRAP: 1, MISDIRECT: 1, SUPPORT: 0.025 }, // holding a family in all 4 classes unlocks the doctrine of the axis with the most picks (ties by AXES order)
    STR: { C: 1, U: 2, R: 3 },
    // ---- the classes' base actions (before any upgrade)
    GUN_PIN: 1, GUN_MORALE: 3, GUN_CD: 3, // GUNNER: every GUN_CD ticks one shot on its streets (held units first, then the nearest the site): a pin of GUN_PIN ticks and GUN_MORALE morale
    TRAP_N: 2, TRAP_FREEZE: 3, TRAP_CD: 5, TRAP_AT: 0.5, FREEZE_MAX: 16, // SAPPER: TRAP_N traps on streets round its rooftop; the first unit to cross the middle (TRAP_AT) is FROZEN TRAP_FREEZE ticks; re-armed after TRAP_CD ticks and at every pause
    TRAP_MORALE: 2, HACK_MORALE: 1.5, // the morale a trap freeze and a base jam take
    SWEEP: true,         // SWEEPER: it sets traps off without being frozen
    HACK_JAM: 3, HACK_CD: 6, SIGN_N: 0, SIGN_REACH: 1, SIGN_ADD_MAX: 8, SIGN_SITE_GAP: 0, // HACKER: jams the unit nearest the site on its streets HACK_JAM ticks every HACK_CD; signs come from SIGNAL picks, within SIGN_REACH streets of its rooftop, SIGN_SITE_GAP streets or more from the site
    FIX_SLOW: 0.2,       // FIXER: slows units on its streets by this share
    // ---- upgrade families as pieces: amount at effective strength x = a + b * x (+ c * x * x); integer pieces CHAIN, COUNT, SIGN, AREA are floored, at least 1 from strength 1; cd = cooldown in ticks. Step 1 already does what the family does, at a weak size; steps 2 and 3 scale it; the capstone effects carry the rest of step 3
    FAM: {
      'FOLLOW-UP': { STOP: [0.6, 0.15], CHAIN: [0, 0.2], MORALE: [0.35, 0.13], cd: 2 },
      HOT: { OVER: [0.3, 0.11] },
      AIM: { MORALE: [0.25, 0.22], HELD: [0.3, 0.3], CRIT: [0, 0.8], AREA: [1, 0], cd: 2 }, // HELD = more morale on a unit another class is holding
      DELAY: { COUNT: [2, 1.1], MORALE: [1, 2.6] }, // MORALE = on a unit its trap turns back
      BLAST: { FREEZE: [0.8, 2.6], COUNT: [0.4, 0.8], MORALE: [1.6, 5.4] },
      VIRUS: { SLOW: [0.75, 0.8, 0], LINGER: [0, 2.2], AREA: [1, 0], OVER: [0, 0.07] }, // OVER = morale per tick on the units its field slows
      SIGNAL: { SIGN: [2, 0.5], AREA: [1, 0.3], STOP: [1.2, 0.9], MORALE: [2, 3.3] }, // SIGN is per pick (signs build up); STOP and MORALE = on a unit that takes one of its signs
      JAM: { STOP: [0.6, 0.15], CHAIN: [0, 0.2], MORALE: [0.35, 0.13], cd: 2 },
      HAYWIRE: { REVERSE: [1.6, 0.7], MORALE: [1.1, 0.5], CHAIN: [0, 0.2], cd: 4 }, // MORALE = on each unit it walks back
      CHILL: { SLOW: [0.7, 1.15, 0.03], AREA: [1, 0.1], LINGER: [0, 1.6], OVER: [0, 0.18] },
      MARK: { VULN: [2, 0.6], AREA: [0, 0.15] },
      REWIRE: { RATE: [3.6, 1.8], AREA: [0, 0.2] }
    },
    // ---- capstones: the CAP_AT-th pick of a family takes one of two effects, WIDE (CAP: reach, more units, more streets) or TALL (CAP2: one street or one unit, much harder)
    CAP: { HOT_AREA: 1, AIM_SHOTS: 1, AIM_AREA: 1, FU_AREA: 1, DELAY_TRAPS: 6, BLAST_AREA: 1, BLAST_TRAPS: 3, VIRUS_AREA: 2, SIGNAL_SIGNS: 8, JAM_UNITS: 3, JAM_AREA: 2, HAY_UNITS: 3, HAY_AREA: 1, CHILL_AREA: 2, MARK_AREA: 2, REWIRE_AREA: 2 },
    CAP2: { FU_PIN: 5, HOT_OVER: 12, HOT_T: 9, AIM_CRIT: 7, AIM_SOONER: 1, DELAY_MORALE: 10, DELAY_REARM: 2, BLAST_MORALE: 14, BLAST_REARM: 3, VIRUS_OVER: 6, SIGNAL_MORALE: 10, JAM_MORALE: 12, JAM_HOPS: 1, HAY_MORALE: 12, CHILL_OVER: 5, CHILL_FREEZE: 4, MARK_VULN: 8, MARK_MORALE: 10, REWIRE_RATE: 8 },
    DEPTH_CUT: { step2: 0.06, cap: 0.09 }, // every family's step 2 lowers the burn needed by step2, its capstone by cap more; FORENSICS trims these
    CMD_MIX: { LOCKDOWN: ['HARDENED', 'DISCIPLINED'], DECOY: ['NAV', 'FORENSICS'], OVERWATCH: ['SPRINTER', 'NAV'], SIEGE: ['SWEEPER', 'SPRINTER'], NONE: [] }, CMD_LEAN: 0.85, CMD_SHARE: 0.6, // a squad's leading kind is one of its commander's two with chance CMD_LEAN, and then fills CMD_SHARE of it
    HELD_MORALE: 0.05,   // a unit stopped or slowed loses this much morale per tick held (no armor, no doctrine)
    SYNERGY_CAPS: ['AIM', 'HOT'], // these gunner families' TALL effects work only on a unit another class is holding
    MOVES_PER_PAUSE: 2,  // relocations a pause (setup is free)
    EARLY: { waves: 3, n: [3, 3, 3], morale: [0.12, 1.2, 1.3], hunters: false, lock: false }, // waves 1-3: squad size and morale in place of the layout's curve; no hunter and no LOCKDOWN lock in them
    SIGN_CAP: 6,         // signs stay between pauses and build up: each SIGNAL pick adds its SIGN piece to every HACKER's signs, at most this many (the capstone's are on top)
    CASCADE_MORALE: 1.5, // ROUT CASCADE: a routed unit walking home takes this morale from each corp unit it passes (once per pair; no armor; DISCIPLINED immune)
    BURNED: { len: 12, cap: 24 }, // each unit that routs on a street adds `len` to the length the corp's routing counts for it from the next wave, at most `cap`. Walking speed is unchanged
    WORK: { perPause: 1, max: 2, block: 60, bait: 1 }, // STREET WORK: at setup and at each pause `perPause` streets may be worked. BLOCK: the corp's routing counts the street `block` longer. BAIT: it counts the street as `bait` long, burned or not. At most `max` works stand; a newer one removes the oldest
    DUG: { step: 0.08, max: 3 }, // DUG IN: an installation that has not moved gains `step` to all its numbers (morale, stops, slows, walk-backs, marks, rates) at each pause, at most `max` times. Moving it takes it back to 0
    CHOICE: {            // the two waves HOLD offers at an exit pause, same number of units: morale multiplier, entries, the share of the squad its leading counter fills, the share other counters fill, a tower hunter or not, the units one rout burns
      plain: { name: 'PLAIN', morale: 1, entries: 1, lead: 0.25, other: 0, hunter: false, burn: 1 },
      hard: { name: 'HARD', morale: 2.1, entries: 2, lead: 0.6, other: 0.25, hunter: true, burn: 1.5 } },
    PUSH: { at: 14, min: 2 }, // the final push's second beat enters `at` ticks after the first: every outpost veteran, topped up from the squad to at least `min` units
    EXIT_LAST: 3, ARRIVE_STEP: 0.25, ARRIVE_CLEAN: 0.25, ARRIVE_MET: 0.1, LEAVE_STEP: 0.25, LEAVE_HALF: 0.5, // the exit ladder covers the last EXIT_LAST pauses. LEAVE ends the raid one tier milder than you stand (the share still to go - LEAVE_STEP; in the mildest tier the share x LEAVE_HALF). A unit at the site in a held wave ends it one tier worse than the burn at that moment (the share + ARRIVE_STEP); at ELITES (ARRIVE_CLEAN) when you stood clean as you held; at INTEGRITY LOSS (ARRIVE_MET) when the need was met during that wave
    VALUE: { integrity: 1, tier: { CLEAN: 0, INTEGRITY: 3, ELITES: 5, HEALTH: 7, OPERATIVE: 12 } }, // what an ending is worth to the bots and the bench (never shown): minus `integrity` per point lost, minus the tier's cost, plus the kept prizes' values
    SHIELD_COST: 1,      // LOCKDOWN: relocations one SHIELD costs (one installation of the locked class stays on for the next wave; one a wave)
    HELD_LINGER: 2,      // a unit still counts as held this many ticks after the hold ends
    HELD_NEEDS_STEP: 0,  // a class's hold (stop, freeze, slow, sign) counts only when it has at least this many upgrade picks (0 = the base kits count)
    OUTPOST_MORALE: 1.2, // a veteran in the second beat, or a unit that enters at a taken outpost has this multiple of its morale
    PRIZES: [            // the prize of each held wave [PLAIN, HARD], by the waves after it (0 = the final push)
      [{ key: 'REPAIR', text: 'HQ gets 3 integrity back', value: 3 }, { key: 'RARE CARD', text: 'a rare card for an operative', value: 5 }],
      [{ key: 'SALVAGE', text: 'salvage: 60 credits', value: 1.5 }, { key: 'CARD PICK', text: 'a card pick (1 of 3) for an operative', value: 3 }],
      [{ key: 'INTEL', text: 'intel: the next street shown in full', value: 1 }, { key: 'BIG SALVAGE', text: 'salvage: 120 credits', value: 2 }] ],
    SURPLUS: { per: 3 }, // SURPLUS BURN: every `per` units burned past the need raise the next banked prize one rank; the ranks are the PRIZES by value (ties by name)
    RIDER: { share: 0.5, burn: 1, morale: 0.5, minStep: 2, rar: 'R', n: 1, capN: 2, capStep: 3, kind: { MISDIRECT: 'NAV', SLOW: 'SPRINTER', TRAP: 'SWEEPER', STOP: 'HARDENED', BREAK: 'DISCIPLINED', SUPPORT: 'FORENSICS' } }, // an offer at step minStep or deeper, or of rarity rar, carries "+n KIND in wave W" with chance share (seeded; W a wave every raid plays: one before the exit opens, else the next wave). KIND is the counter of the offer's own axis; riders are outside the unit total; they come with `morale` x the morale of their kind; each one routed burns `burn` units as a bonus
    LOCK_SHOW: 2,        // LOCKDOWN shows the locked class of this many waves after the coming one
    AIM_FREE_CRIT: 0.5,  // AIM's own crit chance on a unit no other class is holding tops out here
    PRICE: { STOP: 5.14, CHAIN: 2, MORALE: 7.89, HELD: 2, OVER: 50.91, CRIT: 2, REVERSE: 21.26, SLOW: 0.12, LINGER: 0.13, AREA: 3, FREEZE: 1.34, COUNT: 3, SIGN: 17.59, VULN: 0.92, RATE: 0.17 }, // hidden price of one unit of each piece
    PRICE_REF: { C: 1, U: 2, R: 3 }, // reference strength per rarity for the price table
    FUSION: {            // when one family of a pair holds `step` picks and the other `with`, their fusion joins the offers (a slot of its own) at the next pause; at most `max` a raid; a rider with chance `rider`. Taking it also installs one step of the pair's weaker family
      step: 2, with: 1, max: 2, rider: 0.25, stop: 3, freeze: 3, back: 2, // ticks: TURNCOAT's stop, BLACK ICE's freeze, LOCKJAW's walk back; // each effect: [its amount, its amount on streets where rooftops of the two classes share a junction]
      DEADEND: [6, 9], BLACKICE: [1, 1.5], LIVEWIRE: [12, 18], LOCKJAW: [5, 8], TURNCOAT: [12, 18], COVERFIRE: [1.5, 2], reach: { DEADEND: 1, LIVEWIRE: 2, TURNCOAT: 1 } }, // reach = how many streets round the one it happens on it works on
    ACT_TWO: true,       // after the first capstone a family you do not own is offered at step 2 (both steps in one pick), and at least one of the four offers is a next step, or the fusion partner, of a family you own
    CMD_MORALE: { LOCKDOWN: 0.75, DECOY: 1, OVERWATCH: 0.94, SIEGE: 1, NONE: 1 },
    BONUS_AMP: 0.2, BONUS_SPEED: 0.2, BONUS_N: [2, 3],
    LOCK_FIRST: 1, SIEGE_X: 0.5, OW_HALF: 0.5, OW_SIZE: 2, // SIEGE: trap freezes last x SIEGE_X; OVERWATCH: inside its square effects count OW_HALF
    DECOY_GHOSTS: 2,     // DECOY: ghost groups per pause, drawn exactly like the real squad's; a ghost vanishes at its first junction
    DECK_MIN: 3, DECK_MAX: 12, DRAFT_ACTIONS: 2, DRAFT_W: { C: 6, U: 3, R: 1.5 },
    LEVEL0: 2, OFFERS: 4, OFFER_W: { C: 6, U: 3, R: 1.5 }, REROLLS: 2, REROLL_PER_WAVE: 0.1, OWN_TILT: 4.5, // rerolls per raid = REROLLS + floor(waves x REROLL_PER_WAVE). An option of a family you own, or of the fusion partner of one, weighs (1 + OWN_TILT)x in its class pool
    MAX_T: 1500
  };
  var L = LEVERS;
  var R = 7, SITE = 45, ENTRIES = [], FRONTS = [], CACHES = [45], NB = 36, NBC = 6, RIVER_ROW = 2, BRIDGES = [], CURNAME = '';
  var LAYOUT_NAMES = ['RIVER', 'GRID', 'PLAZA'];
  function nWaves() { return L.LAYOUTS[CURNAME].n.length; }

  function r2(v) { return Math.round(v * 100) / 100; }
  // ---- axes, unit kinds, counters ----
  var AXES = ['MISDIRECT', 'SLOW', 'TRAP', 'STOP', 'BREAK'];
  var AXIS_VERB = { MISDIRECT: 'longer road (signs, detour traps)', SLOW: 'units walk slower', TRAP: 'traps freeze the first unit to cross, then re-arm', STOP: 'units stand still', BREAK: 'morale damage until a unit routs (walks back)', DEPTH: 'fewer routs needed to leave clean: every family\'s step 2 and capstone cut the burn needed', SUPPORT: 'multiplies the other axes (vulnerability, rate)' };
  var UNIT_KINDS = ['PATROL', 'NAV', 'SPRINTER', 'SWEEPER', 'HARDENED', 'DISCIPLINED', 'FORENSICS', 'HUNTER'];
  var COUNTERS = ['NAV', 'SPRINTER', 'SWEEPER', 'HARDENED', 'DISCIPLINED', 'FORENSICS'];
  var COUNTER_OF = { MISDIRECT: 'NAV', SLOW: 'SPRINTER', TRAP: 'SWEEPER', STOP: 'HARDENED', BREAK: 'DISCIPLINED', DEPTH: 'FORENSICS' };
  var KIND_AXIS = { NAV: 'MISDIRECT', SPRINTER: 'SLOW', SWEEPER: 'TRAP', HARDENED: 'STOP', DISCIPLINED: 'BREAK', FORENSICS: 'DEPTH' };
  var KIND_BLURB = { PATROL: 'plain walker', NAV: 'ignores false signs and detour traps (only itself)', SPRINTER: 'slows bite only ' + Math.round(L.SPRINT_RES * 100) + '% as hard', SWEEPER: 'sets traps off without being frozen',
    HARDENED: 'immune to stops for ' + L.HARD_IMMUNE + ' ticks from the start of each stop it takes', DISCIPLINED: 'ignores ' + Math.round(L.DISC_ARMOR * 100) + '% of morale damage (' + Math.round(L.DISC_ARMOR * L.DISC_HELD * 100) + '% while another class holds it) and walks back half as long', FORENSICS: 'each one not routed (on the map or got away) cuts your -% burn needed by ' + Math.round(100 * L.FORENSICS_CUT) + '%',
    HUNTER: 'walks to the working installation nearest the street that routed the most units in the last wave; at its rooftop it switches it off for the rest of the wave and ' + L.HUNTER.waves + ' more, then leaves' };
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
  var FAMILY_ORDER = ['FOLLOW-UP', 'HOT', 'AIM', 'DELAY', 'BLAST', 'VIRUS', 'SIGNAL', 'JAM', 'HAYWIRE', 'CHILL', 'MARK', 'REWIRE'];
  var BURN_FAMS = [];
  /** The synergy capstones' condition, in the offer and capstone text. */
  var SYN_TEXT = ', only on a unit another class is holding (slowed, frozen, stopped, or it took a false sign this wave; the hold counts ' + L.HELD_LINGER + ' ticks more' + (L.HELD_NEEDS_STEP > 0 ? '; that class needs an upgrade of its own' : '') + ')';
  /** One line per capstone, each adds one effect or multiplies one number. */
  var CAPSTONE = {
    'FOLLOW-UP': 'adds: the base pin hits every unit on its streets and reaches +' + L.CAP.FU_AREA + ' street', HOT: 'adds: its morale loss reaches +' + L.CAP.HOT_AREA + ' street', AIM: 'adds: the base shot hits ' + L.CAP.AIM_SHOTS + ' more unit' + (L.CAP.AIM_SHOTS > 1 ? 's' : '') + ', and the AIM shot reaches +' + L.CAP.AIM_AREA + ' street',
    DELAY: 'adds: +' + L.CAP.DELAY_TRAPS + ' traps, and every trap of this class also turns the frozen unit back (a detour)', BLAST: 'adds: +' + L.CAP.BLAST_TRAPS + ' traps, and a trap freezes every unit on its street and on the streets next to it', VIRUS: 'adds: its field reaches +' + L.CAP.VIRUS_AREA + ' streets',
    SIGNAL: 'adds: +' + L.CAP.SIGNAL_SIGNS + ' signs for every HACKER', JAM: 'adds: the base jam hits +' + L.CAP.JAM_UNITS + ' units and reaches +' + L.CAP.JAM_AREA + ' streets', HAYWIRE: 'adds: it walks back +' + L.CAP.HAY_UNITS + ' units per use and reaches +' + L.CAP.HAY_AREA + ' street',
    CHILL: 'adds: its field and the base slow reach +' + L.CAP.CHILL_AREA + ' streets', MARK: 'adds: the marks reach +' + L.CAP.MARK_AREA + ' streets', REWIRE: 'adds: its reach grows by ' + L.CAP.REWIRE_AREA + ' streets'
  };
  /** The TALL effect of each capstone: one street or one unit, much harder. */
  var CAPSTONE2 = {
    'FOLLOW-UP': 'adds: the base pin (one unit) holds +' + L.CAP2.FU_PIN + ' ticks, and no unit behind it on the street can pass it', HOT: 'adds: the base shot leaves PANIC (' + L.CAP2.HOT_OVER + ' morale per tick for ' + L.CAP2.HOT_T + ' ticks) that jumps to the next unit on the street when the unit is shaken or routs' + (L.SYNERGY_CAPS.indexOf('HOT') >= 0 ? SYN_TEXT : ''), AIM: 'x' + L.CAP2.AIM_CRIT + ': the base shot comes ' + L.CAP2.AIM_SOONER + ' tick sooner and always crits for ' + L.CAP2.AIM_CRIT + ' times the morale' + (L.SYNERGY_CAPS.indexOf('AIM') >= 0 ? ', only on a unit that has been shaken or that another class is holding' : ''),
    DELAY: 'x' + L.CAP2.DELAY_REARM + ': its traps re-arm ' + L.CAP2.DELAY_REARM + ' times as fast; a unit a trap turns back loses ' + L.CAP2.DELAY_MORALE + ' morale, and the units behind it on the street turn back with it', BLAST: 'x' + L.CAP2.BLAST_REARM + ': its traps re-arm ' + L.CAP2.BLAST_REARM + ' times as fast, the one unit a trap freezes loses ' + L.CAP2.BLAST_MORALE + ' more morale, and if that routs it the trap is armed again at once', VIRUS: 'x' + L.CAP2.VIRUS_OVER + ': on the trapped streets themselves its field takes ' + L.CAP2.VIRUS_OVER + ' times the morale per tick, and a unit carries that dose on while the slow lingers',
    SIGNAL: 'adds: a unit that takes a false sign loses ' + L.CAP2.SIGNAL_MORALE + ' more morale, and the next unit to reach that junction follows it, even a NAV', JAM: 'adds: the base jam (one unit) takes ' + L.CAP2.JAM_MORALE + ' more morale, and when it ends it jumps to the next unit on the street', HAYWIRE: 'adds: a unit it walks back loses ' + L.CAP2.HAY_MORALE + ' more morale and drags back every unit it passes',
    CHILL: 'x' + L.CAP2.CHILL_OVER + ': on the streets round its own rooftop its field takes ' + L.CAP2.CHILL_OVER + ' times the morale per tick, and each unit is frozen ' + L.CAP2.CHILL_FREEZE + ' ticks the first time it steps there', MARK: 'adds: +' + Math.round(10 * L.CAP2.MARK_VULN) + '% vulnerability on the one marked unit nearest the site; when it routs, every unit on its street loses ' + L.CAP2.MARK_MORALE + ' morale', REWIRE: 'adds: +' + Math.round(10 * L.CAP2.REWIRE_RATE) + '% action rate for the allies whose rooftop shares a junction with it, and when one of them routs a unit it is ready to act again at once'
  };
  /** The text of a family's capstone effect `alt` (1 = CAPSTONE, 2 = CAPSTONE2). */
  function capText(fam, alt) { return alt === 2 ? 'TALL, ' + CAPSTONE2[fam] : 'WIDE, ' + CAPSTONE[fam]; }
  /** DOCTRINES (the breadth capstone): holding a family in all 4 classes unlocks the doctrine of the axis with the most picks. Each adds to a number or multiplies one, weaker than a depth capstone. */
  var DOCTRINE_TEXT = { STOP: '+' + L.DOCTRINE.STOP + ' tick on every stop (pin, jam, freeze)', BREAK: '+' + L.DOCTRINE.BREAK + ' morale on every morale hit', SLOW: '+' + Math.round(L.DOCTRINE.SLOW * 10) + '% on every slow', TRAP: '+' + L.DOCTRINE.TRAP + ' trap for every SAPPER', MISDIRECT: '+' + L.DOCTRINE.MISDIRECT + ' sign for every HACKER', SUPPORT: 'x' + r2(1 + L.DOCTRINE.SUPPORT) + ' action rate for every installation' };
  var PIECES = ['STOP', 'CHAIN', 'MORALE', 'HELD', 'OVER', 'CRIT', 'REVERSE', 'SLOW', 'LINGER', 'AREA', 'FREEZE', 'COUNT', 'SIGN', 'VULN', 'RATE'];
  var INT_PIECES = { CHAIN: 1, COUNT: 1, SIGN: 1, AREA: 1 };
  var PIECE_UNIT = { STOP: 'tick', CHAIN: 'extra unit', MORALE: 'point', HELD: 'point on a held unit', OVER: 'morale per tick', CRIT: '10% crit', REVERSE: 'tick', SLOW: '10% slow', LINGER: 'tick', AREA: 'street of reach', FREEZE: 'freeze tick', COUNT: 'extra trap', SIGN: 'sign', VULN: '10% vulnerability', RATE: '10% rate' };
  /** The amount of one piece of a family at effective strength x (s.boost adds a bench delta). Integer pieces are floored. */
  function famAmt(s, fam, piece, x) { var d = L.FAM[fam][piece]; if (!d) return 0; var v = d[0] + d[1] * x + (d[2] || 0) * x * x + (s && s.boost && s.boost[fam] && s.boost[fam][piece] || 0);
    if (INT_PIECES[piece]) { v = Math.max(x > 0 ? 1 : 0, Math.floor(v + 1e-9)); // every integer piece is at least 1 from strength 1 (no dead pick)
      return piece === 'SIGN' ? Math.min(v, L.SIGN_ADD_MAX) : piece === 'AREA' ? Math.min(v, 3) : v; }
    var cap = PIECE_CAP[piece]; return cap === undefined ? v : Math.min(v, cap()); } // the caps are enforced in the amount itself, so the stat text shows the capped value
  /** The cap of each capped piece (the amount never reads past it). */
  var PIECE_CAP = { SLOW: function () { return (1 - L.SLOW_FLOOR) * 10; }, STOP: function () { return L.STOP_MAX; }, FREEZE: function () { return L.FREEZE_MAX - L.TRAP_FREEZE; }, CRIT: function () { return 10; }, REVERSE: function () { return L.REV_MAX; } };
  /** All the pieces of a family at effective strength x: {piece: amount}. */
  function famPieces(fam, x, s) { var o = {}; PIECES.forEach(function (p) { if (L.FAM[fam][p]) o[p] = r2(famAmt(s, fam, p, x)); }); return o; }
  /** The internal (hidden) price of a family at effective strength x: the sum of its pieces times their unit prices. */
  function priceOf(fam, x) { var t = 0, ps = famPieces(fam, x); Object.keys(ps).forEach(function (p) { t += (L.PRICE[p] || 0) * ps[p]; }); return r2(t); }
  function famCd(fam) { return L.FAM[fam].cd || 0; }

  // ---- cards (cards.json, the 12 raid families renamed to families; the burn cards are new): id:FAMILY:RARITY ----
  var CARD_SRC = 'ALL:BLAST:U VIRUS:VIRUS:C JAM:JAM:C MARK:SIGNAL:C WEAKENED:JAM:C TOXIN:MARK:C EXPOSED:SIGNAL:C EXPLOIT:SIGNAL:C SIDEEFFECT:SIGNAL:R CORRODE:VIRUS:C THORNS:CHILL:C DELAY:DELAY:C REFLECT:CHILL:C CASCADE:FOLLOW-UP:C BOMB:DELAY:C FOLLOWUP:FOLLOW-UP:C COUNTER:CHILL:C PAYLOAD:VIRUS:U DETONATE:DELAY:U FORTIFY:CHILL:C INCUBATE:VIRUS:R CARRIER:VIRUS:R DEADLINE:DELAY:R BULWARK:CHILL:R BREACH:FOLLOW-UP:R SPOILS:FOLLOW-UP:R HOT:HOT:C SALVO:HOT:U FIRENOW:HOT:C BELT:HOT:R MOMENTUM:FOLLOW-UP:R BLAST:BLAST:C FIRESTORM:BLAST:U WIDEBAND:BLAST:R KILLLIST:SIGNAL:R PAINT:SIGNAL:C EXECUTE:SIGNAL:U BLACKOUT:JAM:C SCRAMBLE:JAM:C SHORTCIRCUIT:JAM:R AIM:AIM:C NUDGE:AIM:C LOCKON:AIM:C FOCUS:AIM:R ANCHOR:AIM:U HAYWIRE:HAYWIRE:C PUPPET:HAYWIRE:U FEEDBACK:HAYWIRE:R DRAIN:MARK:C TRIAGE:MARK:C LIFELINE:MARK:R TURRET:REWIRE:C MEDIC:REWIRE:C WALLMODE:REWIRE:C SIGMODE:REWIRE:C SOLDER:REWIRE:R OVERDRAW:MARK:U RAMPAGE:FOLLOW-UP:U';
  var CARDS = {}, CARD_LIST = [];
  CARD_SRC.split(' ').forEach(function (t) { var p = t.split(':'), c = { id: p[0], fam: p[1], cls: FAMILIES[p[1]].cls, rar: p[2], str: L.STR[p[2]] }; CARDS[c.id] = c; CARD_LIST.push(c); });
  // family name -> family (the export's names; the check compares cards.json through this map)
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
    Stasis: { axis: 'STOP', fams: ['FOLLOW-UP', 'JAM'] }, Terror: { axis: 'BREAK', fams: ['HOT', 'AIM', 'HAYWIRE'] }
  };
  var ARCH_ORDER = ['Labyrinth', 'Glacier', 'Trapper', 'Stasis', 'Terror'];
  /** An archetype's decks: a class with archetype families draws only those (every card of them); the others keep their starter. */
  function archetypeDecks(name) { var a = ARCHETYPES[name], o = {}; OPR.forEach(function (k) { var fs = a.fams.filter(function (f) { return FAMILIES[f].cls === k; }); o[k] = fs.length ? CARD_LIST.filter(function (c) { return fs.indexOf(c.fam) >= 0; }).map(function (c) { return c.id; }).sort() : STARTER[k].slice(); }); return o; }

  /** FUSIONS: one per pair of families of different classes; every family is in one pair, and every archetype owns one pair. */
  var FUSIONS = {
    DEADEND: { name: 'DEAD END', fams: ['DELAY', 'SIGNAL'] }, BLACKICE: { name: 'BLACK ICE', fams: ['VIRUS', 'CHILL'] }, LIVEWIRE: { name: 'LIVE WIRE', fams: ['BLAST', 'REWIRE'] },
    LOCKJAW: { name: 'LOCKJAW', fams: ['FOLLOW-UP', 'JAM'] }, TURNCOAT: { name: 'TURNCOAT', fams: ['AIM', 'HAYWIRE'] }, COVERFIRE: { name: 'COVER FIRE', fams: ['HOT', 'MARK'] }
  };
  var FUSION_ORDER = Object.keys(FUSIONS);
  /** One line per fusion: the effect it adds, and its size where the two classes' streets meet (their rooftops share a junction). */
  function fusionText(id) {
    var a = L.FUSION[id], g = FUSIONS[id].fams, m = ' (' + (id === 'COVERFIRE' ? 'x' : '') + a[1] + ' where a ' + FAMILIES[g[0]].cls + '\'s and a ' + FAMILIES[g[1]].cls + '\'s rooftops share a junction)', nr = L.FUSION.reach[id], round = nr > 1 ? ' and the streets up to ' + nr + ' away' : ' and the streets next to it';
    return { DEADEND: 'adds: when a unit takes a false sign, or a detour trap turns one back, every other unit on that street' + round + ' turns back too and takes another road (once per unit, never a NAV). They all lose ' + a[0] + ' morale' + m,
      BLACKICE: 'adds: a unit slowed by a SAPPER\'s and a FIXER\'s field at once is frozen ' + L.FUSION.freeze + ' ticks, once on each street, and loses ' + a[0] + ' morale per tick' + m,
      LIVEWIRE: 'adds: a trap that goes off sets off every armed trap up to ' + nr + ' streets away. Each freezes every unit on its street, and they lose ' + a[0] + ' morale' + m,
      LOCKJAW: 'adds: when a pin or a jam ends, the unit walks back ' + L.FUSION.back + ' ticks (once on each street) and loses ' + a[0] + ' morale' + m,
      TURNCOAT: 'adds: when HAYWIRE turns a unit back, every other unit on its street' + round + ' stops ' + L.FUSION.stop + ' ticks. They all lose ' + a[0] + ' morale' + m,
      COVERFIRE: 'adds: every GUNNER\'s base shot also hits every marked unit, wherever it stands. Gunfire on marked units takes x' + a[0] + ' morale' + m }[id];
  }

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
    var r, c, k, set = def.set || {}; // set: streets added to the district, or given another length
    R = def.R; NBC = R - 1; NB = NBC * NBC; RIVER_ROW = def.gen ? def.gen.riverRow : -1;
    SEGS.length = 0; ALLEYS.length = 0; ADJ.length = 0; BLOCKSEGS.length = 0; for (k in SEGBY) delete SEGBY[k]; for (k in SEGBLOCKS) delete SEGBLOCKS[k]; for (k in AREA_C) delete AREA_C[k];
    for (r = 0; r < R; r++) for (c = 0; c < R; c++) ADJ[nid(r, c)] = [];
    (def.gen ? genDistrict(def.gen) : plazaDistrict(def.plaza, def.R)).split(' ').filter(function (t) { return !set[t.split(':')[0]]; }).concat(Object.keys(set).map(function (k) { return k + ':' + set[k]; })).forEach(function (tok) {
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
  /** A street and the streets within n streets of it. Cached per layout. */
  function streetsRound(sg, n) { var key = 'r' + sg + ':' + n; if (AREA_C[key]) return AREA_C[key]; var out = [sg], k; for (k = 0; k < n; k++) out.slice().forEach(function (x) { adjacentSegs(x).forEach(function (y) { if (out.indexOf(y) < 0) out.push(y); }); }); AREA_C[key] = out; return out; }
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
    GRID: { R: 7, gen: { R: 7, seed: 5, riverRow: -1, bridgeCols: [], alleys: 4, drops: 9 }, fronts: [[0, 1, 2, 3, 4, 5, 6, 7, 13]], caches: [45], set: { h6_2: 6, v4_2: 6, v5_3: 12, v2_3: 12, h6_3: 6 }, title: 'GRID', blurb: 'downtown blocks, three roads into the site, eight short waves' },
    PLAZA: { R: 6, plaza: { seed: 3, lo: 2, hi: 3 }, fronts: [[0, 1, 2, 3, 4, 5, 6, 11]], caches: [33], title: 'PLAZA', blurb: 'a ring road round a square, seven short waves' }
  };
  var OPR = ['GUNNER', 'SAPPER', 'HACKER', 'FIXER'];
  var OPS = { GUNNER: { cls: 'GUNNER', tag: 'G' }, SAPPER: { cls: 'SAPPER', tag: 'S' }, HACKER: { cls: 'HACKER', tag: 'H' }, FIXER: { cls: 'FIXER', tag: 'F' } };
  var CLASS_TYPE = { GUNNER: 'A', SAPPER: 'D', HACKER: 'S', FIXER: 'H' }, TYPE_CLASS = { A: 'GUNNER', D: 'SAPPER', S: 'HACKER', H: 'FIXER' }, TYPE_LETTERS = ['A', 'D', 'H', 'S'];
  var BASE_BLURB = { GUNNER: 'every ' + L.GUN_CD + ' ticks: a pin (' + L.GUN_PIN + ' ticks) and a morale shot (' + L.GUN_MORALE + ') at a unit another class is holding, else the one nearest the site, on its streets', SAPPER: L.TRAP_N + ' trap' + (L.TRAP_N === 1 ? '' : 's') + ' on streets round its rooftop: the first unit to cross is frozen ' + L.TRAP_FREEZE + ' ticks and loses ' + L.TRAP_MORALE + ' morale, then it re-arms after ' + L.TRAP_CD,
    HACKER: 'jams the unit nearest the site on its streets (' + L.HACK_JAM + ' ticks and ' + L.HACK_MORALE + ' morale, every ' + L.HACK_CD + '); its false signs come from SIGNAL picks (on junctions within ' + L.SIGN_REACH + ' street of its rooftop, more with reach)', FIXER: 'slows units on its streets (' + Math.round(L.FIX_SLOW * 100) + '%)' };
  var END_KINDS = { burn: 'CLEAN EXIT' };
  function useLayout(name) { if (!LAYOUT_DEFS[name]) name = 'RIVER'; if (CURNAME === name) return; CURNAME = name; buildGraph(LAYOUT_DEFS[name]); }
  useLayout('RIVER');

  // ---- routes ----
  var NOS = { blocks: {}, signs: {}, ban: null, cmd: null, units: [] }; // an empty board: unhindered routes
  function segLen(s, seg) { return SEGBY[seg].len; }
  /** No walls; a street costs its length (a banned street is out). */
  function edgeCost(s, seg) { var w = workOn(s, seg); return (s.ban === seg ? 100000 : 0) + (w === 'bait' ? L.WORK.bait : segLen(s, seg) + burnedLen(s, seg) + (w === 'block' ? L.WORK.block : 0)); }
  /** BURNED STREETS: the length the corp's routing adds to a street where units routed in earlier waves. */
  function burnedLen(s, seg) { return (s.burnedSt && s.burnedSt[seg]) || 0; }
  /** The street a rout burns: the one the unit is on; at a junction the one it came by, else the one it was about to take. */
  function routStreet(s, u) { if (u.seg !== null) return u.seg; if (u.came) return u.came; var p = route(s, u.node, viewOf(s, u), goalOf(s, u)); return p && p.length > 1 ? segBetween(p[0], p[1]) : null; }
  /** At the end of a wave the routs of that wave lengthen their streets for the corp (BURNED.len each, at most cap), and the street with the most of them is the HOT STREET. */
  function burnStreets(s) { var B = L.BURNED, nw = s.burnedNew || {}, names = [], hot = null; s.burnedNew = {};
    Object.keys(nw).sort().forEach(function (sg) { if (!hot || nw[sg] > hot.routs) hot = { street: sg, routs: nw[sg] }; if (B.len > 0) { s.burnedSt[sg] = Math.min(B.cap, (s.burnedSt[sg] || 0) + B.len * nw[sg]); names.push(sg + ' +' + s.burnedSt[sg]); } }); s.hotStreet = hot;
    s.ver = ++VERSEQ; if (names.length) log(s, 'reroute', 'BURNED STREETS: the corp now counts ' + names.join(', ') + ' as longer (units routed there); its routes from the next wave take that into account.'); if (hot) log(s, 'reroute', 'THE CORP GOES FOR ' + hot.street + ' next: it routed the most units in this wave (' + hot.routs + '). HUNTERs head for it, and a HARD wave enters nearest to it.'); }
  // ---- street work ----
  /** The work that stands on a street: 'block', 'bait' or null. */
  function workOn(s, seg) { var ws = s.works; if (ws) for (var i = 0; i < ws.length; i++) if (ws[i].street === seg) return ws[i].how; return null; }
  /** The works as they would stand with one more: a new one on the same street replaces the old one there; over WORK.max the oldest goes. */
  function worksWith(s, how, seg) { var out = s.works.filter(function (w) { return w.street !== seg; }).concat([{ street: seg, how: how }]); while (out.length > L.WORK.max) out.shift(); return out; }
  /** The streets that can be worked now: {block: [streets], bait: [streets]} (empty when this pause's work is done). */
  function workMoves(s) { if ((s.phase !== 'plan' && s.phase !== 'setup') || s.workLeft <= 0) return { block: [], bait: [] }; var ids = SEGS.map(function (x) { return x.id; }).sort(), on = function (how) { return ids.filter(function (sg) { return workOn(s, sg) !== how; }); }; return { block: on('block'), bait: on('bait') }; }
  /** STREET WORK: BLOCK or BAIT one street (how = 'block' | 'bait'). It never seals a street; it only changes the length the corp counts. Undo takes it back. */
  function streetWork(s, how, seg) {
    if (s.phase !== 'plan' && s.phase !== 'setup') return 'Streets are worked at setup and at a pause.'; if (how !== 'block' && how !== 'bait') return 'BLOCK or BAIT a street.'; if (!SEGBY[seg]) return 'No such street.'; if (s.workLeft <= 0) return 'One street work a pause: Undo takes this one back.'; if (workOn(s, seg) === how) return 'That street already has this work.';
    snap(s); var old = s.works.map(function (w) { return w.street; }); s.works = worksWith(s, how, seg); s.workLeft--; s.workUses[how]++; var gone = old.filter(function (x) { return x !== seg && !workOn(s, x); }); refresh(s);
    log(s, 'reroute', (how === 'block' ? 'BLOCK ' + seg + ': the corp counts it ' + L.WORK.block + ' longer. Units cross it only when every other road is longer' : 'BAIT ' + seg + ': the corp counts it as ' + L.WORK.bait + ' long, burned or not') + '.' + (gone.length ? ' The work on ' + gone.join(', ') + ' comes down (at most ' + L.WORK.max + ' stand).' : '')); return '';
  }
  /** Run fn on the board as it would stand after one street work, then put everything back. */
  function withStreet(s, how, seg, fn) { var ws = s.works, v = s.ver, out; s.ver = ++VERSEQ; s.works = worksWith(s, how, seg); out = fn(); s.works = ws; s.ver = v; return out; }
  /** The drawn routes' walking lengths, and what they would be after a street work: [{from, node, kind, now, then}] (the map's rule, not a forecast of the fight). */
  function routeLengths(s, how, seg) {
    var now = squadRoutes(s), then = how ? withStreet(s, how, seg, function () { return squadRoutes(s); }) : now;
    return now.map(function (r, k) { return { from: r.from, node: r.nodes[0], kind: r.kind, now: pathLen(r.nodes), then: then[k] ? pathLen(then[k].nodes) : pathLen(r.nodes) }; });
  }
  var VERSEQ = 0;
  var RCACHE = typeof WeakMap !== 'undefined' ? new WeakMap() : null;
  /** The corp's roads to one goal on this board: {next: the junction after each junction, real: the length walked from it}. One search per goal and board version; ties go to the lower junction id. No road to anywhere else leads through the site. */
  function roads(s, goal, ban) {
    var bk = s === NOS ? CURNAME : s.ver + '/' + CURNAME, c = RCACHE.get(s); if (!c || c.bk !== bk) { c = { bk: bk, m: {} }; RCACHE.set(s, c); } var key = goal + ':' + (ban || ''); if (c.m[key]) return c.m[key];
    var n = R * R, dist = [], next = [], real = [], done = [], i, k; for (i = 0; i < n; i++) { dist[i] = Infinity; real[i] = Infinity; next[i] = -1; done[i] = false; } dist[goal] = 0; real[goal] = 0;
    for (;;) {
      var u = -1, best = Infinity; for (i = 0; i < n; i++) if (!done[i] && dist[i] < best) { best = dist[i]; u = i; } if (u < 0) break; done[u] = true; if (u !== goal) real[u] = real[next[u]] + segLen(s, segBetween(u, next[u])); if (u === CACHES[0] && u !== goal) continue;
      for (k = 0; k < ADJ[u].length; k++) { var e = ADJ[u][k], nd = dist[u] + edgeCost(s, e.seg) + (e.seg === ban ? 100000 : 0); if (!done[e.to] && (nd < dist[e.to] || (nd === dist[e.to] && u < next[e.to]))) { dist[e.to] = nd; next[e.to] = u; } }
    }
    return (c.m[key] = { next: next, real: real });
  }
  /** The corp's road from a junction to a goal (the site by default), or null. ban: a street it may not take now. */
  function route(s, from, view, tg, ban) { var goal = tg === undefined || tg === null ? CACHES[0] : tg, nx = roads(s, goal, ban).next, p = [from], x = from; while (x !== goal) { x = nx[x]; if (x < 0) return null; p.push(x); } return p; }
  function routeBan(s, from, view, tg, ban) { return route(s, from, view, tg, ban); }
  function pathLen(p) { var t = 0; for (var i = 0; i + 1 < p.length; i++) t += SEGBY[segBetween(p[i], p[i + 1])].len; return t; }
  function routeTicks(s, p, kind, sp) { var t = 0; for (var i = 0; i + 1 < p.length; i++) { var sg = segBetween(p[i], p[i + 1]); t += Math.ceil(segLen(s, sg) / (L.RATE * (sp || 1))); } return t; }
  function unhTicks(from, sp) { var p = route(NOS, from, null, CACHES[0]); return p ? routeTicks(NOS, p, 'PATROL', sp) : 9999; }
  function isFinalPush(i) { return nWaves() > 1 && i === nWaves() - 1; }
  /** HEAT: the corp curve multiplier of one kind (n, morale, speed) at the current HEAT (1-4). */
  function heatX(k) { var a = L.HEAT_X[k], h = Math.max(1, Math.min(a.length, Math.round(L.HEAT || 1))); return a[h - 1]; }
  function speedOf(i) { var sp = L.LAYOUTS[CURNAME].speed; return r2(sp[Math.min(i, sp.length - 1)] * heatX('speed')); }
  function squadSize(i) { var E = L.EARLY, n = E && i < E.waves ? E.n : L.LAYOUTS[CURNAME].n; return Math.max(1, Math.round(n[Math.min(i, n.length - 1)] * heatX('n'))); }
  /** The entry nodes squad i may enter at: always the front. */
  function entryPool(i) { return FRONTS[0].slice().sort(function (a, b) { return a - b; }); }
  /** The corp entries of squad i: ENTRIES_PER nodes of its pool, seeded by the deal, never the same pair twice in a row. */
  function entriesAt(seed, i) {
    if (i < 0 || i >= nWaves()) return [];
    var prev = i > 0 ? entriesAt(seed, i - 1).join() : '', salt, out, base = entryPool(i);
    for (salt = 0; salt < 30; salt++) { var pool = base.slice(); out = []; for (var k = 0; k < L.ENTRIES_PER && pool.length; k++) out.push(pool.splice(Math.floor(hrand(seed, 300 + i, k + 10 * salt, 5) * pool.length), 1)[0]); out.sort(function (a, b) { return a - b; }); if (out.join() !== prev) break; }
    return out;
  }
  /** DECOY: the ghost groups' entries for squad i (DECOY_GHOSTS pool nodes that are not the squad's true entries). Seeded. */
  function decoyEntriesAt(seed, i, real) {
    var tr = real || entriesAt(seed, i), pool = entryPool(i).filter(function (e) { return tr.indexOf(e) < 0; }), out = [], k;
    if (pool.length < L.DECOY_GHOSTS) FRONTS[0].concat(entryPool(i)).forEach(function (e) { if (tr.indexOf(e) < 0 && pool.indexOf(e) < 0) pool.push(e); });
    for (k = 0; k < L.DECOY_GHOSTS && pool.length; k++) out.push(pool.splice(Math.floor(hrand(seed, 1400 + i, k, 8) * pool.length), 1)[0]);
    return out.sort(function (a, b) { return a - b; });
  }

  // ---- the two waves of an exit pause ----
  /** Which wave i is played (or looked at): 0 before the exit opens, else 1 = PLAIN, 2 = HARD (s.vars: chosen by HOLD; PLAIN until then). */
  function varOf(s, i) { if (s.look && s.look.i === i) return s.look.v; return (s.vars && s.vars[i]) || (i < exitFrom() ? 0 : 1); }
  function choiceOf(v) { return v === 1 ? L.CHOICE.plain : v === 2 ? L.CHOICE.hard : null; }
  /** Run fn with wave i shown as variant v, then put the view back. */
  function withWave(s, i, v, fn) { var k = s.look; s.look = { i: i, v: v }; var out = fn(); s.look = k; return out; }
  /** The unit kinds of wave i as this raid plays it. */
  function kindsOf(s, i) { return squadKinds(s.seed, i, s.cmd, varOf(s, i)); }
  /** The entries of wave i, the shortest walk to a street first (ties by junction id). */
  function nearestEntries(i, seg) { var g = SEGBY[seg], a = roads(NOS, g.a).real, b = roads(NOS, g.b).real; return entryPool(i).sort(function (x, y) { return Math.min(a[x], b[x]) - Math.min(a[y], b[y]) || x - y; }); }
  /** The entries of wave i as this raid plays it: the seeded pair; the HARD wave enters nearest the HOT STREET, the PLAIN wave elsewhere, by its own seeded draw. */
  function entriesOf(s, i) {
    var sd = entSeed(s, i), e = entriesAt(sd, i), v = varOf(s, i); if (v === 0) return e; e = s.hotStreet ? nearestEntries(i, s.hotStreet.street).slice(0, L.CHOICE.hard.entries).sort(function (a, b) { return a - b; }) : e.slice(0, L.CHOICE.hard.entries); if (v === 2) return e;
    var pool = entryPool(i).filter(function (x) { return e.indexOf(x) < 0; }), out = [], k; for (k = 0; k < L.CHOICE.plain.entries && pool.length; k++) out.push(pool.splice(Math.floor(hrand(sd, 340 + i, k, 5) * pool.length), 1)[0]); return out.sort(function (a, b) { return a - b; });
  }
  /** DECOY: the ghost groups' entries of wave i as this raid plays it. */
  function decoyOf(s, i) { return decoyEntriesAt(s.spinSeed, i, entriesOf(s, i)); }
  /** One of the two waves as the exit pause shows it: name, kinds with their morale, entries, spawns, drawn routes, prize. */
  function waveInfo(s, v) {
    var i = s.squadNext; return withWave(s, i, v, function () { return { v: v, name: choiceOf(v).name, kinds: waveKinds(s, i), morale: waveKinds(s, i).map(function (k, q) { var m = unitMorale(s, k, i); return q < kindsOf(s, i).length ? m : riderMorale(m); }), armor: unitArmor(s, i), speed: speedOf(i), entries: s.cmd === 'DECOY' ? entriesOf(s, i).concat(decoyOf(s, i)).sort(function (a, b) { return a - b; }) : entriesOf(s, i), spawns: drawnSpawns(s, i), routes: squadRoutes(s), prize: prizeFor(s, i, v) }; });
  }
  // ---- the final push's second beat ----
  /** The approach the second beat enters by: the entry with the fewest routs so far (ties: the shortest road to the site, then junction id). */
  function approachOf(s, i) {
    return entryPool(i).map(function (e) { var p = route(NOS, e, null, CACHES[0]); return { e: e, n: (s.routsAt && s.routsAt[e]) || 0, d: p ? pathLen(p) : 1e9 }; }).sort(function (a, b) { return a.n - b.n || a.d - b.d || a.e - b.e; })[0].e;
  }

  // ---- outposts ----
  /** The outposts of this layout (fixed per layout; none when OUTPOST is off for the raid). */
  function outpostNodes(s) { return (s ? s.outpostsOn : L.OUTPOST.on) ? (L.OUTPOST.nodes[CURNAME] || []).slice().sort(function (a, b) { return a - b; }) : []; }
  /** The outposts the corp has taken (node order). */
  function takenOutposts(s) { return Object.keys(s.outposts || {}).map(Number).sort(function (a, b) { return a - b; }); }
  /** The rider units your picks have added to wave i (kinds, in pick order). */
  function ridersAt(s, i) { return (s.riders || []).filter(function (r) { return r.wave === i; }).map(function (r) { return r.kind; }); }
  /** The unit kinds of wave i in this raid: the wave rules' squad plus the riders your picks added. */
  function waveKinds(s, i) { return kindsOf(s, i).concat(ridersAt(s, i)); }
  /** Where every unit of squad i enters, as the board stands now: {kind, node, outpost, late}. The last round(n x OUTPOST.share) units of a squad of at least OUTPOST.minN enter at the taken outposts (in turn, from a seeded start); the rest at the squad's entries. In the final push every unit that took an outpost comes back `late` (the second beat) by the approach with the fewest routs, topped up from the squad to PUSH.min units. Never reads the build. */
  function spawnPlan(s, i) {
    var kinds = kindsOf(s, i), ents = entriesOf(s, i), tk = s.outpostsOn ? takenOutposts(s) : [], n = kinds.length, nOut = tk.length && n >= L.OUTPOST.minN ? Math.min(n - 1, Math.round(n * outpostShare(i))) : 0, off = tk.length ? Math.floor(hrand(s.seed, 1500 + i, 0, 9) * tk.length) : 0, out = [], k;
    for (k = 0; k < n; k++) { var o = k >= n - nOut; out.push({ kind: kinds[k], node: o ? tk[(off + k - (n - nOut)) % tk.length] : ents[k % ents.length], outpost: o }); }
    ridersAt(s, i).forEach(function (kd, q) { out.push({ kind: kd, node: ents[(n + q) % ents.length], outpost: false, rider: true }); }); // riders enter with their wave
    if (isFinalPush(i)) { var ap = approachOf(s, i), vets = s.rejoin || [], need = Math.min(n - 1, Math.max(0, L.PUSH.min - vets.length)); [false, true].forEach(function (op) { for (k = n - 1; k >= 0 && need > 0; k--) if (!out[k].late && out[k].outpost === op && out[k].kind !== 'HUNTER') { out[k].late = true; out[k].outpost = false; out[k].node = ap; need--; } });
      vets.forEach(function (r) { out.push({ kind: r.kind, node: ap, outpost: false, late: true, rejoin: true, rider: !!r.rider, uid: r.uid }); }); }
    return out;
  }

  /** The share of squad i (0-based) that enters at the taken outposts: OUTPOST.share + shareStep x i, at most shareMax (a larger share of each later squad). */
  function outpostShare(i) { return Math.min(L.OUTPOST.shareMax, L.OUTPOST.share + L.OUTPOST.shareStep * i); }
  /** THE OPENING: the untaken outpost wave i (0-based) marches on, or null (the site). Seeded; fixed for the wave once it runs. */
  function marchOn(s, i) {
    if (!s.outpostsOn || L.OPENING.waves.indexOf(i) < 0) return null; if (s.phase === 'run' && i === s.squadNext - 1) return s.openAt;
    var free = outpostNodes(s).filter(function (n) { return !s.outposts[n]; }); return free.length ? free[Math.floor(hrand(s.seed, 1510, i, 4) * free.length)] : null;
  }
  // ---- wave construction rules ----
  var KINDC = {};
  /** The unit kinds of squad i (0-based) for a deal: before squad WAVE.counterFrom plain PATROLs (a forced majority, the bench's "counter is the squad majority", fills every squad from squad 1); from there a seeded majority counter kind (rotating; WAVE.majority forces it as a strict majority of the squad), a share of other counters; from squad WAVE.fromSquad at least WAVE.minTypes kinds. Never reads the build. */
  function squadKinds(seed, i, cmd, v) {
    v = i < exitFrom() ? 0 : v || 2; var C = choiceOf(v); // from the first exit wave on: the PLAIN (1) or the HARD (2) wave
    if (cmd === undefined) cmd = commanderOf(seed); var mix = (L.CMD_MIX && L.CMD_MIX[cmd]) || [];
    var W = L.WAVE, key = [CURNAME, seed, i, cmd, v, JSON.stringify(L.CHOICE), L.EXIT_LAST, mix.join(), L.CMD_LEAN, JSON.stringify(W), JSON.stringify(L.HUNTER), JSON.stringify(L.EARLY), L.LAYOUTS[CURNAME].n.join(), L.HEAT, L.LOCK_FIRST].join('|'); if (KINDC[key]) return KINDC[key].slice();
    var n = squadSize(i), out = [], k;
    var cf = W.majority ? 1 : (W.counterFrom || W.fromSquad); if (i + 1 < cf) { for (k = 0; k < n; k++) out.push('PATROL'); KINDC[key] = out; return out.slice(); }
    var rot = COUNTERS.slice(); for (k = rot.length - 1; k > 0; k--) { var j = Math.floor(hrand(seed, 950, k, 1) * (k + 1)), t = rot[k]; rot[k] = rot[j]; rot[j] = t; }
    // COMMANDER MIX: with chance CMD_LEAN a squad's majority is one of the commander's two favored kinds (in turn); else the seeded rotation of the other counters. Fixed per commander, never the build.
    var rest = rot.filter(function (x) { return mix.indexOf(x) < 0; }), lean = mix.length && hrand(seed, 970, i, 3) < L.CMD_LEAN, mixN = 0; for (k = cf - 1; k < i; k++) if (mix.length && hrand(seed, 970, k, 3) < L.CMD_LEAN) mixN++;
    var maj = W.majority || (lean ? mix[(mixN + Math.floor(hrand(seed, 971, 0, 4) * mix.length)) % mix.length] : mix.length ? rest[(i - (cf - 1) - mixN) % rest.length] : rot[(i - (cf - 1)) % rot.length]), nMaj = W.majority ? Math.min(n, Math.max(Math.floor(n / 2) + 1, Math.round(n * Math.min(1, W.forcedShare * W.heat)))) : Math.max(1, Math.round(n * Math.min(1, (lean && L.CMD_SHARE ? L.CMD_SHARE : W.majShare) * W.heat))), nOth = Math.round(n * Math.min(1, W.otherShare * W.heat));
    if (C && !W.majority) { if (v === 1) maj = mix.concat(rot).filter(function (x) { return x !== maj; })[0]; nMaj = Math.max(1, Math.round(n * Math.min(1, C.lead * W.heat))); nOth = Math.round(n * Math.min(1, C.other * W.heat)); } // the PLAIN wave is led by the commander's other counter
    if (nMaj + nOth > n) nOth = Math.max(0, n - nMaj);
    for (k = 0; k < nMaj; k++) out.push(maj);
    var others = rot.filter(function (x) { return x !== maj; });
    for (k = 0; k < nOth; k++) { var o = others[Math.floor(hrand(seed, 960 + i, k, 2) * others.length)]; if (out.filter(function (x) { return x === o; }).length + 1 >= nMaj) o = others[(others.indexOf(o) + 1) % others.length]; out.push(o); }
    while (out.length < n) out.push('PATROL');
    var kinds = {}; out.forEach(function (x) { kinds[x] = 1; }); if (i + 1 >= W.fromSquad && Object.keys(kinds).length < W.minTypes && n >= W.minTypes) out[out.length - 1] = out[0] === 'PATROL' ? others[0] : 'PATROL';
    // TOWER HUNTERS: from squad HUNTER.from, every HUNTER.every squads, HUNTER.n of the squad's non-majority units (last first) become HUNTERs
    var H = L.HUNTER, EH = L.EARLY && L.EARLY.hunters === false && i < L.EARLY.waves; /* no hunter in the early waves */ var gl = cmd === 'LOCKDOWN' && i >= lockFirst() && lockClassAt(seed, i) === 'GUNNER'; /* no hunter in a wave that locks the GUNNERs */ if (H && H.n > 0 && !EH && !gl && (!C || C.hunter) && i >= H.from && (i - H.from) % Math.max(1, H.every) === 0) { var hn = 0; for (k = out.length - 1; k >= 0 && hn < H.n; k--) if (out[k] !== maj || (!W.majority && out.length === 1)) { out[k] = 'HUNTER'; hn++; } }
    KINDC[key] = out; return out.slice();
  }
  /** The corp briefing (known before the raid): per squad the unit kinds coming. */
  function briefing(seed, cmd) { var out = { squads: [] }, i, tally = function (ks) { var cn = {}; ks.forEach(function (x) { cn[x] = (cn[x] || 0) + 1; }); return cn; }; for (i = 0; i < nWaves(); i++) { var ks = squadKinds(seed, i, cmd); out.squads.push({ squad: i + 1, kinds: ks, counts: tally(ks), finalPush: isFinalPush(i), choices: i < exitFrom() ? null : [1, 2].map(function (v) { var k = squadKinds(seed, i, cmd, v); return { name: choiceOf(v).name, kinds: k, counts: tally(k) }; }) }); } return out; }
  /** The morale multiplier of wave w as variant v: the layout's (or the opening's) curve, heat and the PLAIN / HARD multiplier. */
  function curveMorale(s, w, v) { var lay = L.LAYOUTS[s.layout || CURNAME], E = L.EARLY, mc = E && w < E.waves ? E.morale : lay.morale, C = choiceOf(v); return mc[Math.min(w, mc.length - 1)] * heatX('morale') * (C ? C.morale : 1); }
  function meanMorale(s, w, v) { var ks = squadKinds(s.seed || 0, w, s.cmd, v); return curveMorale(s, w, v) * ks.reduce(function (a, k) { return a + L.UNIT[k]; }, 0) / ks.length; }
  /** A unit's morale. The final push never has less morale a unit than the wave of its own kind (PLAIN or HARD) before it: its multiplier is raised to match. */
  function unitMorale(s, kind, wave) { var v = varOf(s, wave), m = curveMorale(s, wave, v); if (wave > 0 && isFinalPush(wave)) { var p = meanMorale(s, wave - 1, wave - 1 < exitFrom() ? 0 : v), q = meanMorale(s, wave, v); if (q < p) m *= p / q; } return Math.max(1, Math.round(L.UNIT[kind] * m * L.WAVE.difficulty * (L.CMD_MORALE[s.cmd] || 1) * 10) / 10); }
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
  /** The commander's favored counter mix as text (fixed per commander): the kinds and the builds they counter. */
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
  /** The wave a board is set for (0-based): at setup and at a pause the coming wave, while it runs (or after) the running wave. */
  function curPause(s) { return s.phase === 'setup' || s.phase === 'plan' ? s.squadNext : Math.max(0, s.squadNext - 1); }
  function ensure(s) { if (s && s.layout) useLayout(s.layout); }

  // ---- installations, stacks, fusions ----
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
  /** The family's first (capA) or second (capB) capstone effect is on. */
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
  /** The streets where the two classes of a fusion meet: those that touch a junction shared by rooftops of both classes (working installations only). */
  function meetStreets(s, id) {
    var g = FUSIONS[id].fams, a = FAMILIES[g[0]].cls, b = FAMILIES[g[1]].cls, out = [];
    s.insts.forEach(function (i) { if (s.cls[i] !== a || !acts(s, i)) return; s.insts.forEach(function (j) { if (s.cls[j] !== b || !acts(s, j)) return; shared(s, i, j).forEach(function (x) { if (out.indexOf(x) < 0) out.push(x); }); }); });
    return out.sort();
  }
  var MEMO = typeof WeakMap !== 'undefined' ? new WeakMap() : null;
  /** The fusions at work: {id: the streets where its classes meet}. One is off while either of its classes has no working installation. */
  function liveFusions(s) {
    var key = s.tick + '/' + s.ver + '/' + s.phase, m = MEMO && MEMO.get(s); if (m && m.key === key) return m.v;
    var o = {}; s.fusions.forEach(function (id) { if (FUSIONS[id].fams.every(function (f) { return s.insts.some(function (i) { return s.cls[i] === FAMILIES[f].cls && acts(s, i); }); })) o[id] = meetStreets(s, id); }); if (MEMO) MEMO.set(s, { key: key, v: o }); return o;
  }
  /** The amount of a fusion's effect on a street (its larger one where its classes meet), or 0 when it is not at work. */
  function fuseAmt(s, id, seg) { if (!s.fusions.length) return 0; var l = liveFusions(s)[id]; if (!l) return 0; var v = L.FUSION[id][l.indexOf(seg) >= 0 ? 1 : 0]; return v; }
  function fuseNote(s, id, seg) { s.fuseHits[id] = (s.fuseHits[id] || 0) + 1; if (seg) s.fuseAt[seg] = { name: FUSIONS[id].name, tick: s.tick }; }
  /** The fusion a pause offers, or null: one family of its pair holds FUSION.step picks and the other FUSION.with, it is not taken, FUSION.max is not reached. With several ready, the one shown longest ago (never first), then FUSION_ORDER. */
  function fusionReady(s) {
    if (s.noFusions || s.noPicks || s.fusions.length >= L.FUSION.max) return null;
    return FUSION_ORDER.filter(function (id) { return s.fusions.indexOf(id) < 0 && pairReady(FUSIONS[id].fams.map(function (f) { return famCount(s, CLASS_TYPE[FAMILIES[f].cls], f); })); }).sort(function (a, b) { return (s.fuseShown[a] || 0) - (s.fuseShown[b] || 0) || FUSION_ORDER.indexOf(a) - FUSION_ORDER.indexOf(b); })[0] || null;
  }
  function pairReady(n) { return Math.max(n[0], n[1]) >= L.FUSION.step && Math.min(n[0], n[1]) >= L.FUSION.with; }
  /** The family of a fusion's pair that holds fewer picks (ties: the first), or null when it is at its capstone: taking the fusion installs its next step too. */
  function weakerOf(s, id) { var g = FUSIONS[id].fams, n = g.map(function (f) { return famCount(s, CLASS_TYPE[FAMILIES[f].cls], f); }), w = n[1] < n[0] ? 1 : 0; return n[w] >= L.FAM_CAP ? null : g[w]; }
  function fusionOffer(s, pause) {
    var id = fusionReady(s); if (!id) return []; s.fuseShown[id] = pause + 1; var g = FUSIONS[id].fams, f = FAMILIES[g[0]], rd = riderFor(s, pause, 0, 9 + FUSION_ORDER.indexOf(id), L.RIDER.minStep, 'R', f.axis, L.FUSION.rider), w = weakerOf(s, id), wc = w && FAMILIES[w].cls, st = w ? makeOffer(s, 'F1', wc, CARDS[famOf(s, wc, w).card], null) : null;
    return [{ id: 'F1', fusion: id, fams: g.slice(), op: f.cls, fam: FUSIONS[id].name, axis: 'FUSION', cls: f.cls, rar: 'R', str: L.STR.R, card: id, type: CLASS_TYPE[f.cls], stepFam: w, stepType: st && st.type, stepCard: st && st.card, step: st ? st.step : 0, capstone: !!st && st.capstone, capEffects: st && st.capEffects, rider: rd, riderText: riderText(rd, s), adds: {}, burnCut: st ? st.burnCut : 0, addsText: fusionText(id) + (st ? '. Also installs step ' + st.step + ' of ' + w + ', ' + st.addsText : '') }];
  }
  function densest2x2(s) {
    var best = [], r, c; for (r = 0; r < NBC - 1; r++) for (c = 0; c < NBC - 1; c++) { var bl = [r * NBC + c, r * NBC + c + 1, (r + 1) * NBC + c, (r + 1) * NBC + c + 1], m = s.insts.filter(function (i) { return s.ops[i] !== null && bl.indexOf(s.ops[i]) >= 0; }); if (m.length > best.length) best = m; }
    return best;
  }
  /** The DOCTRINE (breadth capstone) this build has unlocked, or null: every class holds a family; the axis with the most picks (ties by AXES order, SUPPORT last). */
  function doctrineOf(s) {
    if (!TYPE_LETTERS.every(function (t) { return s.stack[t].length > 0; })) return null;
    var n = {}, best = null; TYPE_LETTERS.forEach(function (t) { s.stack[t].forEach(function (w) { n[w.axis] = (n[w.axis] || 0) + w.n; }); });
    AXES.concat(['SUPPORT']).forEach(function (a) { if (n[a] && (!best || n[a] > n[best])) best = a; }); return best;
  }
  function doc(s, axis) { return s.doctrine === axis ? L.DOCTRINE[axis] : 0; }
  /** Recompute what each class carries, the commander's rule for this pause, the traps and the signs that stand. */
  /** The first pause LOCKDOWN locks a class at: LOCK_FIRST, or not before the wave after the early waves. */
  function lockFirst() { var E = L.EARLY; return Math.max(L.LOCK_FIRST, E && E.lock === false ? E.waves : 0); }
  function refresh(s) {
    ensure(s); s.ver = ++VERSEQ; rebuild(s); s.off = {}; s.lock = null; s.ow = null;
    var p = curPause(s);
    if (s.cmd === 'LOCKDOWN' && p >= lockFirst()) { s.lock = lockClassAt(s.spinSeed, p); s.insts.forEach(function (i) { if (s.ops[i] !== null && s.cls[i] === s.lock && !shielding(s, i)) s.off[i] = 1; }); }
    Object.keys(s.hunted || {}).forEach(function (i) { if (p <= s.hunted[i]) s.off[i] = 1; }); // a hunted installation stays off through wave s.hunted[i]
    if (s.cmd === 'OVERWATCH') s.ow = owSpotAt(s.spinSeed, p);
    s.doctrine = doctrineOf(s); (s.offers || []).forEach(function (o) { o.riderText = riderText(o.rider, s); });
    if (s.phase === 'setup' || s.phase === 'plan') { plantTraps(s); trimSigns(s); }
    s.ver = ++VERSEQ;
  }
  /** Relocations allowed per pause (a bench raid may set opts.moves). */
  function movesCap(s) { return s.movesPer !== null && s.movesPer !== undefined ? s.movesPer : L.MOVES_PER_PAUSE; }
  /** This installation is SHIELDED from LOCKDOWN's lock in the current wave. */
  function shielding(s, i) { return !!(s.shieldOn && s.shieldOn.inst === i && s.shieldOn.wave === curPause(s)); }
  /** The installations a SHIELD can keep on this pause ([] when none, no lock, or no relocation left). */
  function shieldable(s) { if (s.phase !== 'plan' || s.cmd !== 'LOCKDOWN' || !s.lock || s.movesLeft < L.SHIELD_COST || (s.shieldOn && s.shieldOn.wave === curPause(s))) return []; var p = curPause(s); return s.insts.filter(function (i) { return s.cls[i] === s.lock && s.ops[i] !== null && !(s.hunted[i] >= p); }); }
  /** SHIELD (LOCKDOWN): SHIELD_COST relocations keep one installation of the locked class working in the next wave (one a wave; Undo takes it back). */
  function shieldInst(s, id) {
    if (s.phase !== 'plan') return 'A SHIELD is raised at a pause.'; if (s.cmd !== 'LOCKDOWN' || !s.lock) return 'No class is locked in the next wave.';
    if (s.shieldOn && s.shieldOn.wave === curPause(s)) return s.shieldOn.inst + ' is already shielded (one a wave).'; if (s.movesLeft < L.SHIELD_COST) return 'A SHIELD costs ' + L.SHIELD_COST + ' relocation' + (L.SHIELD_COST === 1 ? '' : 's') + ': none left this pause.';
    if (s.cls[id] !== s.lock || s.ops[id] === null) return 'Pick a placed ' + s.lock + ' (the locked class).'; if (shieldable(s).indexOf(id) < 0) return id + ' was switched off by a hunter: a SHIELD does not bring it back.';
    snap(s); s.movesLeft -= L.SHIELD_COST; s.shieldOn = { inst: id, wave: curPause(s) }; s.shieldsUsed++; refresh(s); log(s, 'land', 'SHIELD on ' + id + ': LOCKDOWN does not switch it off in wave ' + (s.squadNext + 1) + ' (' + L.SHIELD_COST + ' relocation spent, ' + s.movesLeft + ' left).'); return '';
  }
  /** Relocations left this pause (setup: unlimited, null). */
  function movesLeft(s) { return s.phase === 'plan' ? s.movesLeft : null; }

  // ---- state ----
  /** Setup phase: place the installations (N = sum of operative levels). opts: {layout, commander, levels, bonus, noPicks, noFusions, grant: [{fam, x}], boost: {fam: {piece: delta}}, measure}. */
  function newRaid(seed, decks, opts) {
    opts = opts || {}; var lay = opts.layout || LAYOUT_NAMES[Math.floor(hrand(seed, 1100, 0, 0) * LAYOUT_NAMES.length)]; useLayout(lay); var levels = {}; OPR.forEach(function (k) { levels[k] = opts.levels && opts.levels[k] !== undefined ? opts.levels[k] : L.LEVEL0; });
    var n = totalLevels(levels), ids = instIds(levels), s = { seed: seed, spinSeed: seed, tick: 0, phase: 'setup', squadNext: 0, units: [], nextUid: 1, traps: {}, signs: {}, doctrine: null,
      levels: levels, n: n, insts: ids, ops: {}, itype: {}, decks: decks ? JSON.parse(JSON.stringify(decks)) : starterDecks(), off: {}, cd: {}, cls: {}, trapTarget: {},
      offers: [], decided: false, pickedId: null, rerolls: 0, owned: { A: [], D: [], H: [], S: [] }, puid: 0, ver: 0, spins: [], layout: lay, noPicks: !!opts.noPicks, noFusions: !!opts.noFusions, fusions: [], fuseShown: {}, fuseHits: {}, fuseAt: {}, vars: {}, look: null, setupFams: [], setupFam: null, groundAt: {}, shakes: 0, regroups: 0, twoStreets: 0, riderRouts: 0, unitRouts: 0, entryHops: [], capPause: 0, routsAt: {}, beat: null, waveLen: [], follow: {}, oneMark: {}, tallRate: {}, raisedOffers: 0, cmd: opts.commander || commanderOf(seed),
      bonus: null, lock: null, ow: null, hits: [], rep: freshRep(), segRep: freshRep(), snaps: [], arrival: null, arriver: null, burned: 0, burn0: 0, unitsTotal: 0, cacheArr: {}, fired: [], acts: [], burnSeg: {}, noted: {},
      result: null, log: [], recaps: [], stack: { A: [], D: [], H: [], S: [] }, roundT0: 0, entries: [], boost: opts.boost || null, measure: !!opts.measure, firstArrival: null, burnDone: null, pushAt: null, routs: 0, outposts: {}, outpostsOn: opts.outposts === undefined ? !!L.OUTPOST.on : !!opts.outposts, outpostSpawns: 0, trapsFired: 0, signTakes: 0, ghostsSeen: 0, pausesRun: 0, vulnNow: {}, slowNow: {}, rateNow: {},
      burnedSt: {}, burnedNew: {}, barMet: 0, metAt: 0, ready: {}, exitOpen: false, holding: false, holdBase: 0, exitLog: [], shieldOn: null, shieldsUsed: 0, dug: {}, ranksUsed: 0, works: [], workLeft: L.WORK.perPause, workUses: { block: 0, bait: 0 }, hotStreet: null, openAt: null, stoodDown: 0, aimShots: 0, aimPaired: 0, aimHeld: 0, heldWaves: [], banked: [], prizesLost: [], riders: [], closest: [], hunted: {}, hunts: 0, huntEscapes: 0, movesPer: opts.moves === undefined ? null : opts.moves, movesLeft: 0, movesMade: 0, cascadeRouts: 0, cascadeHits: 0, cascadeAt: {}, signLost: {}, signsStripped: 0, stripAt: {}, synHits: 0, synMiss: 0, routsByWave: [], slowPrev: {}, offTally: { lock: 0, hunt: 0 }, waveOpen: false, waveEnds: [], routedHome: 0, outpostLeft: 0, rejoin: [], rejoined: 0, heldLoss: 0 };
    s.unitsTotal = unitsTotal(s); // known at raid start from the fixed wave rules
    OPR.forEach(function (c) { ids.filter(function (i) { return i.charAt(0) === OPS[c].tag; }).forEach(function (i) { s.cls[i] = c; s.itype[i] = CLASS_TYPE[c]; s.ops[i] = null; s.cd[i] = {}; }); });
    s.bonus = opts.bonus ? (Array.isArray(opts.bonus) ? opts.bonus.reduce(function (a, x) { a[x.block] = x.kind; return a; }, {}) : opts.bonus) : bonusRooftops(seed);
    (opts.grant || []).forEach(function (g) { var cls = FAMILIES[g.fam].cls, card = CARD_LIST.filter(function (c) { return c.fam === g.fam; })[0]; for (var k = 0; k < (g.n || 1); k++) s.owned[CLASS_TYPE[cls]].push({ uid: ++s.puid, card: card.id, fam: g.fam, cls: cls, rar: card.rar, str: g.x, type: CLASS_TYPE[cls], pause: 0 }); });
    log(s, 'setup', 'SETUP (' + lay + ', ' + nWaves() + ' waves, ' + (nWaves() - 1) + ' pauses, commander ' + s.cmd + '): place ' + n + ' installations on rooftops (' + OPR.map(function (c) { return levels[c] + ' ' + c; }).join(', ') + '); move them as often as you like. SAPPERs lay traps; signs come from SIGNAL picks. Start runs wave 1; every wave plays out fully, then a pause with offers.'); if (L.SETUP_FAMS > 0 && !s.noPicks) s.setupFams = OPR.slice(0, L.SETUP_FAMS).map(function (c, k) { var fs = FAMILY_ORDER.filter(function (f) { return FAMILIES[f].cls === c; }); return fs[Math.floor(hrand(seed, 1600, hashId(lay), k) * fs.length)]; }); refresh(s);
    return s;
  }
  function freshRep() { var o = {}; OPR.forEach(function (k) { o[k] = { stop: 0, morale: 0, routs: 0, rev: 0, slow: 0, freeze: 0, signs: 0, burn: 0 }; }); return o; }
  function bump(s, cls, key, n) { if (!cls || !s.rep[cls]) return; s.rep[cls][key] += n; s.segRep[cls][key] += n; }
  function closeSegment(s) {
    var rec = {};
    log(s, 'burn', 'BURN this wave (ticks ' + s.roundT0 + ' to ' + s.tick + '): ' + (s.burned - s.burn0) + ' unit' + (s.burned - s.burn0 === 1 ? '' : 's') + ' routed; ' + s.burned + ' so far: ' + burnText(s) + '.');
    s.burn0 = s.burned; OPR.forEach(function (k) { var x = s.segRep[k]; rec[k] = {}; Object.keys(x).forEach(function (f) { rec[k][f] = r2(x[f]); }); }); s.recaps.push({ tick: s.tick, rec: rec }); s.segRep = freshRep();
  }
  /** The spawns of wave i as the screen shows them, by junction: under DECOY the ghost groups stand among the real ones, unmarked. [{kind, node, atOutpost}] */
  function drawnSpawns(s, i) { return waveSpawns(s, i, spawnPlan(s, i)).map(function (x) { return { kind: x.kind, node: x.node, atOutpost: !!x.p.outpost, beat: x.p.late ? 2 : 1 }; }); }
  /** Every unit wave i puts on the map, ghosts included; under DECOY in junction order, so neither the order nor the unit numbers give a ghost away. */
  function waveSpawns(s, i, plan) {
    var list = plan.map(function (p) { return { p: p, kind: p.kind, node: p.node, ghost: false }; }), ents = entriesOf(s, i), kinds = waveKinds(s, i);
    if (s.cmd === 'DECOY') { decoyOf(s, i).forEach(function (e, g) { kinds.forEach(function (t, k) { if (k % ents.length === g % ents.length) list.push({ p: {}, kind: t, node: e, ghost: true }); }); }); list = list.map(function (x, k) { x.k = k; return x; }).sort(function (a, b) { return a.node - b.node || a.k - b.k; }); }
    return list;
  }
  function spawnUnit(s, kind, node, squad, ghost) {
    var w = squad - 1, u = { id: s.nextUid++, type: kind, squad: squad, entry: node, node: node, seg: null, to: null, prog: 0, came: null, stop: 0, stopKind: null, stopBy: null, immune: 0, rev: 0, routed: false,
      morale: unitMorale(s, kind, w), mmax: unitMorale(s, kind, w), armor: unitArmor(s, w), panic: null, linger: null, hotSeg: null, hotN: 0, signed: {}, noBack: null, atSite: false, out: 0, ghost: !!ghost, spawnT: s.tick, sp: speedOf(w), rallies: 0, chainPin: 0, revImmune: 0 };
    s.units.push(u); return u;
  }
  /** Wave i comes on: its units spawn (entries and taken outposts; DECOY ghosts beside them) and it runs until every unit of it is resolved. */
  function startWave(s) {
    s.openAt = marchOn(s, s.squadNext); var i = s.squadNext++, kinds = waveKinds(s, i), plan = spawnPlan(s, i), late = plan.filter(function (p) { return p.late; }); plan = plan.filter(function (p) { return !p.late; });
    s.phase = 'run'; s.look = null; s.follow = {}; s.groundAt = {}; refresh(s); s.entryHops[i] = Math.min.apply(null, entriesOf(s, i).map(function (e) { return siteHops()[e]; })); s.offTally.lock += Object.keys(s.off).filter(function (x) { return !(s.hunted[x] >= i); }).length; s.offTally.hunt += Object.keys(s.off).filter(function (x) { return s.hunted[x] >= i; }).length;
    s.entries = entriesOf(s, i); var list = waveSpawns(s, i, plan); s.beat = late.length ? { at: s.tick + L.PUSH.at, units: late } : null;
    list.forEach(function (x) { var p = x.p, u = spawnUnit(s, x.kind, x.node, i + 1, x.ghost); if (x.ghost) return; u.rider = !!p.rider; if (u.rider) u.morale = u.mmax = riderMorale(u.mmax); if (p.outpost) u.morale = u.mmax = Math.round(10 * u.mmax * L.OUTPOST_MORALE) / 10; if (p.outpost) { u.fromOutpost = true; s.outpostSpawns++; } });
    if (s.beat) log(s, 'outpost', 'THE SECOND BEAT: ' + late.length + ' more unit' + (late.length > 1 ? 's' : '') + ' (' + late.map(function (p) { return p.kind + (p.rejoin ? ' #' + p.uid + ', an outpost veteran' : ''); }).join(', ') + ') enter at junction ' + late[0].node + ' in ' + L.PUSH.at + ' ticks.');
    var fromOut = plan.filter(function (p) { return p.outpost; }); if (fromOut.length) log(s, 'outpost', 'OUTPOST: ' + fromOut.length + ' unit' + (fromOut.length > 1 ? 's' : '') + ' of wave ' + (i + 1) + ' enter' + (fromOut.length > 1 ? '' : 's') + ' at the taken outpost' + (takenOutposts(s).length > 1 ? 's' : '') + ' (' + fromOut.map(function (p) { return p.kind + ' at ' + p.node; }).join(', ') + ').');
    s.snaps = []; s.phase = 'run'; s.waveOpen = true; s.roundT0 = s.tick; s.burn0 = s.burned;
    log(s, 'squad', 'WAVE ' + (i + 1) + ' of ' + nWaves() + (isFinalPush(i) ? ' (the FINAL PUSH)' : '') + ' comes on (' + kinds.join(', ') + ')' + (s.holding ? ': a HELD wave' : '') + '; ' + (s.openAt !== null ? 'it marches on the outpost at junction ' + s.openAt + ', not the site' : 'it plays out until every unit has routed home, taken an outpost or reached the site') + '.');
  }
  /** The final push's second beat comes on. */
  function spawnBeat(s) {
    var b = s.beat; s.beat = null; b.units.forEach(function (p) { var u = spawnUnit(s, p.kind, p.node, s.squadNext, false); u.rider = !!p.rider; if (u.rider) u.morale = u.mmax = riderMorale(u.mmax); u.beat = 2; if (p.rejoin) { u.morale = u.mmax = Math.round(10 * u.mmax * L.OUTPOST_MORALE) / 10; u.fromOutpost = true; u.rejoin = p.uid; s.rejoined++; } }); s.ver = ++VERSEQ;
    log(s, 'outpost', 'SECOND BEAT: ' + b.units.map(function (p) { return p.kind; }).join(', ') + ' enter at junction ' + b.units[0].node + '.');
  }
  /** DUG IN: the multiplier on an installation's numbers. */
  function dugOf(s, op) { return 1 + L.DUG.step * (s.dug[op] || 0); }
  /** Every unit of the running wave is resolved: the pause opens (offers), or after the last wave the raid ends CLEAN (every wave held; the cell burns the rest in the quiet). */
  function endWave(s) {
    s.waveOpen = false; s.waveLen.push(s.tick - s.roundT0); s.units.forEach(function (u) { if (u.ghost && !u.out) u.out = s.tick; }); closeSegment(s); s.waveEnds.push(r2(burnShare(s)));
    var i = s.squadNext - 1, gone = s.units.filter(function (u) { return u.squad === i + 1 && !u.ghost; }), home = gone.filter(function (u) { return u.home; }).length, op = gone.filter(function (u) { return u.tookOutpost; }).length, hu = gone.filter(function (u) { return u.hunted; }).length;
    log(s, 'squad', 'WAVE ' + (i + 1) + ' HELD at tick ' + s.tick + ': ' + home + ' routed home' + (op ? ', ' + op + ' took an outpost' : '') + (hu ? ', ' + hu + ' hunter' + (hu > 1 ? 's' : '') + ' switched an installation off' : '') + '; ' + burnText(s) + '.');
    var bdone = burnReached(s); if (s.measure) { if (bdone && s.burnDone === null) s.burnDone = s.tick; if (s.squadNext >= nWaves()) return; }
    else {
      burnStreets(s);
      checkBar(s);
      if (s.holding) { var pz = bankPrize(s, i); log(s, 'end', 'WAVE ' + (i + 1) + ' HELD for the prize: ' + pz.key + ' banked (' + pz.text + '). Banked so far: ' + s.banked.map(function (p) { return p.key; }).join(', ') + '.'); }
      if (s.squadNext >= nWaves()) return finish(s, s.barMet ? 'burn' : 'held'); s.exitOpen = s.squadNext >= exitFrom();
    }
    s.snaps = []; s.phase = 'plan'; s.movesLeft = movesCap(s); s.workLeft = L.WORK.perPause; s.insts.forEach(function (id) { if (s.ops[id] !== null) s.dug[id] = Math.min(L.DUG.max, (s.dug[id] || 0) + 1); });
    log(s, 'squad', 'PAUSE ' + s.squadNext + ' of ' + (nWaves() - 1) + ': wave ' + (s.squadNext + 1) + (isFinalPush(s.squadNext) ? ' (the FINAL PUSH)' : '') + ' is next' + (s.squadNext >= exitFrom() ? ' (two waves to choose from)' : ' (' + waveKinds(s, s.squadNext).join(', ') + ')') + '. Pick one offer, relocate up to ' + movesCap(s) + ' installation' + (movesCap(s) === 1 ? '' : 's') + ', work one street, aim traps and place signs, then Run.');
    spin(s, s.squadNext - 1); if (s.exitOpen) log(s, 'end', 'THE EXIT: ' + leaveText(s) + ' ' + holdText(s));
  }
  /** The prizes of wave i (0-based), [PLAIN, HARD], by how many waves come after it (the last entry repeats for earlier waves). */
  function prizesOf(i) { return L.PRIZES[Math.max(0, Math.min(L.PRIZES.length - 1, nWaves() - 1 - i))]; }
  /** The prize of wave i as variant v (1 PLAIN, 2 HARD). */
  function prizeOf(i, v) { return prizesOf(i)[v === 2 ? 1 : 0]; }
  /** Every prize by rank: value, then name. */
  function prizeRanks() { return L.PRIZES.reduce(function (a, p) { return a.concat(p); }, []).sort(function (a, b) { return a.value - b.value || (a.key < b.key ? -1 : 1); }); }
  /** SURPLUS BURN: the units burned past the need (0 until it is met), and the ranks they still have to give. */
  function surplusOf(s) { return s.barMet ? Math.max(0, r2(s.burned - neededUnits(s))) : 0; }
  function ranksReady(s) { return Math.max(0, Math.floor(surplusOf(s) / L.SURPLUS.per + 1e-9) - s.ranksUsed); }
  /** A prize raised by n ranks, at most to the best one. */
  function raisePrize(pz, n) { var l = prizeRanks(), k = l.map(function (p) { return p.key; }).indexOf(pz.key); return l[Math.min(l.length - 1, k + n)]; }
  /** The prize wave i would bank now as variant v, raised by the surplus burned so far. */
  function prizeFor(s, i, v) { return raisePrize(prizeOf(i, v), ranksReady(s)); }
  /** THE EXIT LADDER: the first pause (1-based, = waves played) that offers LEAVE or HOLD. */
  function exitFrom() { return Math.max(1, nWaves() - L.EXIT_LAST); }
  /** The share still to go where you stand (0 = the bar is met). */
  function standShare(s) { return s.barMet ? 0 : shortShare(s); }
  /** The share LEAVE ends at: one tier milder than you stand; the mildest tier stays, at half the share. */
  function leaveShare(s) { return leaveOf(standShare(s)); }
  function leaveOf(v) { return v <= 1e-9 ? 0 : v < L.TIERS[L.TIERS.length - 2].at ? v * L.LEAVE_HALF : Math.max(0.01, v - L.LEAVE_STEP); }
  /** The share an arrival in a held wave ends at: base = the share still to go when you held, now = at the arrival (left out: the same). */
  function arriveEnd(base, now) { if (now === undefined) now = base; return base <= 1e-9 ? L.ARRIVE_CLEAN : now <= 1e-9 ? L.ARRIVE_MET : Math.min(1, now + L.ARRIVE_STEP); }
  /** The held wave is through: its chosen prize is banked, raised by the surplus burn. */
  function bankPrize(s, i) { var base = prizeOf(i, varOf(s, i)), n = ranksReady(s), l = prizeRanks().map(function (p) { return p.key; }), pz = raisePrize(base, n); s.ranksUsed += l.indexOf(pz.key) - l.indexOf(base.key); s.banked.push(pz); s.heldWaves.push(i + 1); s.holding = false; return pz; }
  function exitName(sh) { var t = tierOf(sh); return t.name + (sh > 0 ? ' (' + lostOf(sh) + ' integrity)' : ''); }
  /** The two choices of the ladder, one plain line each: the rules' outcome of each button, no forecast. */
  function leaveText(s) { var st = standShare(s); return 'LEAVE: ' + exitName(leaveShare(s)) + (st > 1e-9 ? ' (you stand at ' + exitName(st) + ')' : '') + (s.banked.length ? ', keep ' + s.banked.map(function (p) { return p.key; }).join(', ') : '') + '.'; }
  function holdText(s, k) { var i = s.squadNext, v = k || varOf(s, i), ls = s.holding ? s.holdBase : standShare(s); return 'HOLD the ' + choiceOf(v).name + ' wave ' + (i + 1) + (isFinalPush(i) ? ' (the final push)' : '') + ' for ' + prizeFor(s, i, v).key + (prizeFor(s, i, v).key !== prizeOf(i, v).key ? ' (raised from ' + prizeOf(i, v).key + ')' : '') + (choiceOf(v).burn !== 1 ? '; each rout burns ' + choiceOf(v).burn : '') + '; a unit at the site = ' + exitName(arriveEnd(ls)) + ' now, ' + worseText(ls) + (s.banked.length ? ', prizes lost' : ', no prize') + '.'; }
  /** What an arrival in a held wave costs, in words: `ls` = the share still to go when you held, `met` = the need was met during the wave. */
  function worseText(ls, met) { return ls <= 1e-9 ? 'two tiers worse than you stand' : met ? 'the need was met in that wave' : 'one tier worse than the burn at that moment'; }
  /** The ladder is open and this pause has no choice yet. */
  function mustChoose(s) { return s.phase === 'plan' && s.exitOpen && !s.holding; }
  var CHOOSE = 'LEAVE or HOLD first (the exit is open at the last ' + L.EXIT_LAST + ' pauses).';
  function logExit(s, choice) { s.exitLog.push({ pause: s.squadNext, waves: nWaves(), burn: r2(burnShare(s)), share: r2(standShare(s)), choice: choice, banked: s.banked.length }); }
  /** LEAVE: the raid ends one tier milder than you stand (clean once the bar is met); the banked prizes are kept. */
  function leave(s) { if (s.phase !== 'plan' || !s.exitOpen) return 'The exit opens at the pause after wave ' + exitFrom() + '.'; if (s.holding) return 'You chose to hold this wave (Undo takes it back).'; logExit(s, 'leave'); finish(s, s.barMet ? 'burn' : 'leave'); return ''; }
  /** HOLD: the next wave is played as PLAIN (1) or HARD (2), for that wave's prize and its routs; a unit at the site then costs one tier more than where you stood. */
  function hold(s, k) { if (s.phase !== 'plan' || !s.exitOpen) return 'There is nothing to hold yet: the exit opens at the pause after wave ' + exitFrom() + '.'; if (s.holding) return 'You already hold this wave.'; if (k !== 1 && k !== 2) return 'HOLD the PLAIN wave (1) or the HARD wave (2).'; snap(s); s.holdBase = standShare(s); logExit(s, k === 2 ? 'hard' : 'plain'); s.holding = true; s.look = null; s.vars[s.squadNext] = k; refresh(s); log(s, 'end', 'YOU HOLD the ' + choiceOf(k).name + ' wave ' + (s.squadNext + 1) + ' (' + waveKinds(s, s.squadNext).join(', ') + ') for ' + prizeOf(s.squadNext, k).key + '.'); return ''; }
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
  /** Only the NAV itself ignores signs and detour traps; it shields no other unit. Returns the unit if it is a NAV, else null. */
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
  /** SETUP: choose one of the families shown (one per class, seeded); its step 1 (a common card) is installed. Choosing again swaps it. */
  function chooseFamily(s, fam) {
    if (s.phase !== 'setup') return 'The first family is chosen at setup.'; if (s.setupFams.indexOf(fam) < 0) return 'Pick one of the families shown: ' + s.setupFams.join(', ') + '.'; if (s.setupFam === fam) return fam + ' is already installed.';
    snap(s); OPR.forEach(function (c) { var t = CLASS_TYPE[c]; s.owned[t] = s.owned[t].filter(function (p) { return !p.setup; }); }); s.setupFam = fam; give(s, CLASS_TYPE[FAMILIES[fam].cls], setupCard(fam).id); s.owned[CLASS_TYPE[FAMILIES[fam].cls]].slice(-1)[0].setup = true; return '';
  }
  /** The common card a setup family installs. */
  function setupCard(fam) { return CARD_LIST.filter(function (c) { return c.fam === fam && c.rar === 'C'; }).sort(function (a, b) { return a.id < b.id ? -1 : 1; })[0]; }
  function startRaid(s) {
    ensure(s); if (s.phase !== 'setup') return 'Already started.'; var left = s.insts.filter(function (i) { return s.ops[i] === null; }).length; if (left) return 'Place ' + left + ' more installation' + (left > 1 ? 's' : '') + ' first.'; if (s.setupFams.length && !s.setupFam) return 'Pick one of the ' + s.setupFams.length + ' families first (' + s.setupFams.join(', ') + ').';
    s.snaps = []; s.decided = true; s.pickedId = null; s.offers = []; return begin(s); // no pause before wave 1 (7-10 waves, 6-9 pauses); Start runs wave 1
  }
  function setCommander(s, name) { if (s.phase !== 'setup') return 'The commander is chosen at setup.'; if (COMMANDERS.indexOf(name) < 0 && name !== 'NONE') return 'No such commander.'; s.cmd = name; s.unitsTotal = unitsTotal(s); refresh(s); return ''; } // the commander's mix shapes the waves, so the raid's units are counted again

  // ---- the pause: offers and picks ----
  /** The families this raid already holds that can still take a pick (under FAM_CAP), in family order. */
  function heldFams(s) { var out = []; FAMILY_ORDER.forEach(function (f) { var t = CLASS_TYPE[FAMILIES[f].cls], n = famCount(s, t, f); if (n > 0 && n < L.FAM_CAP) out.push(f); }); return out; }
  /** What one more pick (or `times` picks) of a family at strength `str` adds, piece by piece: {piece: amount added} (only pieces that grow). */
  function pickAdds(s, type, fam, str, times) {
    var k = times || 1, ps = s.owned[type].filter(function (p) { return p.fam === fam; }), sum = 0, n = ps.length; ps.forEach(function (p) { sum += p.str; });
    var before = n ? famPieces(fam, effStr(sum, n), s) : null, after = famPieces(fam, effStr(sum + k * str, n + k), s), out = {};
    Object.keys(after).forEach(function (p) { var d = r2(after[p] - (before ? before[p] : 0)); if (d > 1e-9) out[p] = d; });
    if (fam === 'SIGNAL') { var sg = Math.min(L.SIGN_CAP - signsEarned(s), k * famAmt(s, 'SIGNAL', 'SIGN', str)); if (sg > 0) out.SIGN = sg; else delete out.SIGN; } // each SIGNAL pick adds its own signs (they build up, at most SIGN_CAP)
    return out;
  }
  /** The burn-needed text a pick's depth cut adds ('' when none). */
  function depthText(c) { return c > 1e-9 ? ', -' + Math.round(100 * c) + '% burn needed' : ''; }
  /** The one-line text of what a pick adds ("adds: +0.28 morale per tick on its streets, ..."), never what the stack becomes. */
  function addsText(fam, adds) {
    var parts = PIECES.filter(function (p) { return adds[p] !== undefined; }).map(function (p) { var v = adds[p]; return fam === 'SIGNAL' && p === 'AREA' ? 'sign reach +' + v : fam === 'SIGNAL' && p === 'STOP' ? 'a unit that takes a sign is jammed +' + v + ' ticks' : fam === 'BLAST' && p === 'MORALE' ? '+' + v + ' morale per freeze' : (fam === 'FOLLOW-UP' || fam === 'JAM') && p === 'MORALE' ? '+' + v + ' morale per stop' : fam === 'DELAY' && p === 'MORALE' ? '+' + v + ' morale on a unit its trap turns back' : fam === 'HAYWIRE' && p === 'MORALE' ? '+' + v + ' morale on a unit it walks back' : fam === 'SIGNAL' && p === 'MORALE' ? '+' + v + ' morale on a unit that takes a sign' : (fam === 'CHILL' || fam === 'VIRUS') && p === 'OVER' ? '+' + v + ' morale per tick on the units it slows' : fam === 'DELAY' && p === 'COUNT' ? '+' + v + ' detour trap' + (v > 1 ? 's' : '') : fam === 'SIGNAL' && p === 'SIGN' ? '+' + v + ' sign' + (v > 1 ? 's' : '') + ' to place (signs stay up between pauses)' : PIECE_WORD[p](v); }).filter(function (t) { return t; });
    return parts.length ? 'adds: ' + parts.join(', ') : 'adds: its next step';
  }
  /** ACT TWO of the draft: a family is at its capstone. */
  function actTwo(s) { return L.ACT_TWO && TYPE_LETTERS.some(function (t) { return s.stack[t].some(function (w) { return w.cap; }); }); }
  /** An offer that builds on what you hold: a family you own, or the fusion partner of one. */
  function extendsBuild(s, fam) { return famCount(s, CLASS_TYPE[FAMILIES[fam].cls], fam) > 0 || hasMate(s, fam); }
  /** OFFER POOL: a class's pool holds each family of its deck once, at its next step (the first step until you take it; taking a step removes it and adds the family's next, stronger step, up to its capstone). A step whose stats are all capped is never in the pool. In ACT TWO a family you do not hold comes at step 2: both steps in one pick (`two`). [{fam, step, cap, two}] in family order. */
  function offerPool(s, op) {
    var t = CLASS_TYPE[op], fams = []; (s.decks[op] || []).forEach(function (id) { var f = CARDS[id] && CARDS[id].fam; if (f && FAMILIES[f].cls === op && fams.indexOf(f) < 0) fams.push(f); });
    if (!fams.length) fams = FAMILY_ORDER.filter(function (f) { return FAMILIES[f].cls === op; });
    return FAMILY_ORDER.filter(function (f) { return fams.indexOf(f) >= 0; }).map(function (f) { var n = famCount(s, t, f), two = !n && actTwo(s); return { fam: f, step: n + (two ? 2 : 1), cap: n + 1 === L.CAP_AT, two: two }; })
      .filter(function (o) { return o.step <= L.FAM_CAP && (o.cap || depthAdd(o.step - 1) > 0 || Object.keys(pickAdds(s, t, o.fam, L.STR.C)).length > 0); }); // a step that cuts the burn needed always adds something
  }
  /** The offers of a pause (rr = reroll count): one per class, each a seeded draw from that class's OFFER POOL (a family you own, or the fusion partner of one, weighs (1 + OWN_TILT)x), its rarity drawn by OFFER_W (never under a deck card of that family). In ACT TWO, when none of the four builds on what you hold, one of them (seeded) is drawn again from the options that do. Seeded; never reads the corp side. */
  function drawOffers(s, pause, rr) {
    var picks = [], sd = (s.spinSeed + hashId(s.layout + '/' + s.cmd)) | 0, out = [], CUR = ['C', 'U', 'R'];
    function rarity(k, floor) { var tot = 0, acc = 0, rar = 'R', q, x; CUR.forEach(function (c) { tot += L.OFFER_W[c]; }); x = hrand(sd, pause, 30 + k, 13 + 5 * rr) * tot; for (q = 0; q < 3; q++) { acc += L.OFFER_W[CUR[q]]; if (x < acc) { rar = CUR[q]; break; } } return RANK[rar] < RANK[floor] ? floor : rar; }
    function draw(op, k, opts) {
      var fam, rar, q, pool, card, step; if (!opts.length) return null; var ws = opts.map(function (o) { return extendsBuild(s, o.fam) ? 1 + L.OWN_TILT : 1; }), tot = ws.reduce(function (a, b) { return a + b; }, 0), x = hrand(sd, pause, 20 + k, 12 + 5 * rr) * tot, i = 0; while (i < opts.length - 1 && x >= ws[i]) { x -= ws[i]; i++; }
        fam = opts[i].fam; step = opts[i].step; var dk = (s.decks[op] || []).filter(function (id) { return CARDS[id] && CARDS[id].fam === fam; }).sort(), floor = dk.length ? CARDS[dk[Math.floor(hrand(sd, pause, 50 + k, 15 + 5 * rr) * dk.length)]].rar : 'C'; rar = rarity(k, floor);
      for (q = RANK[rar] - 1; q >= 0; q--) { pool = CARD_LIST.filter(function (c) { return c.fam === fam && c.rar === CUR[q]; }).sort(function (a, b) { return a.id < b.id ? -1 : 1; }); if (pool.length) break; }
      card = pool[Math.floor(hrand(sd, pause, 40 + k, 14 + 5 * rr) * pool.length)];
      return { op: op, card: card, rider: riderFor(s, pause, rr, k, step, card.rar, FAMILIES[card.fam].axis), k: k, up: 0 };
    }
    OPR.forEach(function (op, k) { var p = draw(op, k, offerPool(s, op)); if (p) picks.push(p); });
    if (actTwo(s) && !picks.some(function (p) { return extendsBuild(s, p.card.fam); })) { // one slot always builds on what you hold
      var can = picks.map(function (p, i) { return { i: i, l: offerPool(s, p.op).filter(function (o) { return extendsBuild(s, o.fam); }) }; }).filter(function (x) { return x.l.length; });
      if (can.length) { var c = can[Math.floor(hrand(sd, pause, 90, 19 + 5 * rr) * can.length)]; picks[c.i] = draw(picks[c.i].op, picks[c.i].k, c.l); }
    }
    // every standing outpost raises one offer by a rarity step (seeded; the rider is drawn before, from the offer as it was)
    var up = outpostPay(s); if (up) picks.filter(function (p) { return rarityUp(p.card); }).sort(function (a, b) { return hrand(sd, pause, 80 + a.k, 18 + 5 * rr) - hrand(sd, pause, 80 + b.k, 18 + 5 * rr) || a.k - b.k; }).slice(0, up).forEach(function (p) { p.card = rarityUp(p.card); p.up = 1; });
    picks.forEach(function (p) { var o = makeOffer(s, 'O' + (out.length + 1), p.op, p.card, p.rider); o.raised = !!p.up; out.push(o); });
    return out;
  }
  /** A family you own has a fusion with `fam`. */
  function hasMate(s, fam) { return FUSION_ORDER.some(function (k) { var g = FUSIONS[k].fams, m = g[0] === fam ? g[1] : g[1] === fam ? g[0] : null; return m && famCount(s, CLASS_TYPE[FAMILIES[m].cls], m) > 0; }); }
  /** The next rarity of a card's family (its first card by id), or null when there is none. */
  function rarityUp(c) { var CUR = ['C', 'U', 'R'], q, p; for (q = RANK[c.rar]; q < 3; q++) { p = CARD_LIST.filter(function (x) { return x.fam === c.fam && x.rar === CUR[q]; }).sort(function (a, b) { return a.id < b.id ? -1 : 1; }); if (p.length) return p[0]; } return null; }
  /** How many offers the standing outposts raise at this pause: one each, from the pause after wave OUTPOST.payFrom. */
  function outpostPay(s) { return s.squadNext < L.OUTPOST.payFrom ? 0 : outpostNodes(s).filter(function (n) { return !s.outposts[n]; }).length; }
  /** A rider comes with less morale than its kind has in that wave. */
  function riderMorale(m) { return Math.max(1, r2(m * L.RIDER.morale)); }
  /** The rider line of an offer: its morale is what arrives (for both waves until you choose one). */
  function riderText(rd, s) {
    if (!rd) return ''; var m = function (v) { return riderMorale(v ? withWave(s, rd.wave, v, function () { return unitMorale(s, rd.kind, rd.wave); }) : unitMorale(s, rd.kind, rd.wave)); }, open = mustChoose(s) && rd.wave === s.squadNext;
    return '+' + rd.n + ' ' + rd.kind + ' in wave ' + (rd.wave + 1) + ' (' + (open ? m(1) + ' morale in the PLAIN wave, ' + m(2) + ' in the HARD one' : m(0) + ' morale') + ')';
  }
  /** The present board facts that matter for an offer, in one line: its class is locked or switched off, SIEGE, how many of its counters come next wave, and the morale of the next wave's units when it takes morale. No forecast. */
  function offerNote(s, o) {
    if (s.phase !== 'plan' || s.squadNext >= nWaves()) return ''; var out = [], i = s.squadNext, kinds = waveKinds(s, i), cls = o.cls, fs = o.fusion ? o.fams : [o.fam], cn = {};
    if (s.cmd === 'LOCKDOWN' && s.lock && fs.some(function (f) { return FAMILIES[f].cls === s.lock; })) out.push(s.lock + ' is locked next wave');
    s.insts.forEach(function (x) { if (s.cls[x] === cls && s.hunted[x] >= i) out.push(x + ' is switched off next wave'); });
    if (s.cmd === 'SIEGE' && (o.fam === 'BLAST' || o.fam === 'DELAY')) out.push('SIEGE halves freezes');
    kinds.forEach(function (k) { cn[k] = (cn[k] || 0) + 1; }); var ct = COUNTER_OF[FAMILIES[fs[0]].axis]; if (ct && cn[ct]) out.push(cn[ct] + ' ' + ct + ' next wave (' + (cn[ct] > 1 ? 'they counter' : 'it counters') + ' ' + FAMILIES[fs[0]].axis + ')');
    if (o.fusion || o.capstone || ['MORALE', 'HELD', 'OVER'].some(function (p) { return L.FAM[o.fam][p]; })) { var ks = Object.keys(cn).sort(function (a, b) { return cn[b] - cn[a] || (a < b ? -1 : 1); }).slice(0, 2); out.push('In the next wave a ' + ks.map(function (k, q) { return k + (q ? ' ' : ' has ') + unitMorale(s, k, i) + (q ? '' : ' morale'); }).join(', a ')); }
    return out.join('. ') + (out.length ? '.' : '');
  }
  /** One offer as the pause shows it: the card, its family's next step for this build, what it adds and its rider. */
  function makeOffer(s, id, op, card, rd) {
    var t = CLASS_TYPE[op], n = famCount(s, t, card.fam), two = !n && actTwo(s), k = two ? 2 : 1, adds = pickAdds(s, t, card.fam, card.str, k), cap = n + k >= L.CAP_AT, cut = depthCut(n + k) - depthCut(n);
    return { id: id, op: op, fam: card.fam, axis: FAMILIES[card.fam].axis, cls: card.cls, rar: card.rar, str: card.str, card: card.id, type: t, step: n + k, two: two, capstone: cap, capEffects: cap ? [capText(card.fam, 1), capText(card.fam, 2)] : null, rider: rd, riderText: riderText(rd, s), adds: adds, burnCut: r2(cut),
      addsText: (two ? 'steps 1 and 2 at once, ' : '') + addsText(card.fam, adds) + depthText(cut) + (cap ? '; CAPSTONE, choose one: (1) ' + capText(card.fam, 1) + '; (2) ' + capText(card.fam, 2) : '') };
  }
  /** RIDER of a strong offer (step RIDER.minStep or deeper, or rarity RIDER.rar), or null: seeded by the deal, the pause, the reroll and the class; its kind is the counter of the offer's own axis (RIDER.kind), its wave a later one that every raid plays (before the exit opens), else the next wave. It reads the offer only: never the board, the owned families or the commander. */
  function riderFor(s, pause, rr, k, step, rar, axis, share) {
    var C = L.RIDER; if (!C || !(C.share > 0) || (step < C.minStep && rar !== C.rar)) return null; var sd = (s.spinSeed + hashId(s.layout + '/' + s.cmd)) | 0; if (hrand(sd, pause, 60 + k, 16 + 5 * rr) >= (share === undefined ? C.share : share)) return null;
    var lo = pause + 2, n = exitFrom() - lo, w = n > 0 ? lo + Math.floor(hrand(sd, pause, 70 + k, 17 + 5 * rr) * n) : pause + 1;
    return { kind: C.kind[axis], wave: w, n: step >= C.capStep ? C.capN : C.n };
  }
  function stackAfter(s, type, fam, addStr) { var ps = s.owned[type].filter(function (p) { return p.fam === fam; }), sum = addStr; ps.forEach(function (p) { sum += p.str; }); return effStr(sum, ps.length + 1); }
  /** Every piece reads as one addition or one multiplication. */
  var PIECE_WORD = { STOP: function (v) { return 'stop +' + r2(v) + ' ticks'; }, CHAIN: function (v) { return v > 0 ? '+' + v + ' unit' + (v > 1 ? 's' : '') + ' per use' : ''; }, MORALE: function (v) { return '+' + r2(v) + ' morale per shot'; }, HELD: function (v) { return '+' + r2(v) + ' more on a unit another class is holding'; }, OVER: function (v) { return '+' + r2(v) + ' morale per tick on its streets'; },
    CRIT: function (v) { return Math.round(v * 10) + '% chance of x2' + (v > 10 * L.AIM_FREE_CRIT ? ' (at most ' + Math.round(100 * L.AIM_FREE_CRIT) + '% on a unit no other class is holding)' : ''); }, REVERSE: function (v) { return 'walk-back +' + r2(v) + ' ticks'; }, SLOW: function (v) { return 'slow +' + Math.round(v * 10) + '%'; }, LINGER: function (v) { return 'lingers +' + r2(v) + ' ticks'; }, AREA: function (v) { return 'reach +' + v; },
    FREEZE: function (v) { return 'freeze +' + r2(v) + ' ticks'; }, COUNT: function (v) { return v > 0 ? '+' + v + ' trap' + (v > 1 ? 's' : '') : ''; }, SIGN: function (v) { return v > 0 ? '+' + v + ' sign' + (v > 1 ? 's' : '') : ''; }, VULN: function (v) { return 'x' + r2(1 + v / 10) + ' from every effect'; }, RATE: function (v) { return 'x' + r2(1 + v / 10) + ' action rate for allies'; } };
  /** The stat line of a family at effective strength x: what it does, in numbers, capped (never what that does to the result, never a stack projection). */
  function statText(fam, x, s, cap) {
    var ps = famPieces(fam, x, s); var parts = PIECES.filter(function (p) { return ps[p] !== undefined; }).map(function (p) { return fam === 'SIGNAL' && p === 'AREA' ? '' : fam === 'SIGNAL' && p === 'SIGN' ? (s && s.owned ? signsEarned(s) + ' sign' + (signsEarned(s) === 1 ? '' : 's') + ' to place (max ' + L.SIGN_CAP + ')' : '+' + ps[p] + ' signs per pick') : fam === 'SIGNAL' && p === 'STOP' ? (ps[p] > 0 ? 'a unit that takes a sign is jammed +' + r2(ps[p]) + ' ticks' : '') : fam === 'BLAST' && p === 'MORALE' ? '+' + r2(ps[p]) + ' morale per freeze' : (fam === 'FOLLOW-UP' || fam === 'JAM') && p === 'MORALE' ? '+' + r2(ps[p]) + ' morale per stop' : fam === 'DELAY' && p === 'MORALE' ? '+' + r2(ps[p]) + ' morale on a unit its trap turns back' : fam === 'HAYWIRE' && p === 'MORALE' ? '+' + r2(ps[p]) + ' morale on a unit it walks back' : fam === 'SIGNAL' && p === 'MORALE' ? '+' + r2(ps[p]) + ' morale on a unit that takes a sign' : (fam === 'CHILL' || fam === 'VIRUS') && p === 'OVER' ? '+' + r2(ps[p]) + ' morale per tick on the units it slows' : fam === 'DELAY' && p === 'COUNT' ? '+' + ps[p] + ' detour trap' + (ps[p] > 1 ? 's' : '') : PIECE_WORD[p](ps[p]); }).filter(function (t) { return t; });
    if (famCd(fam)) parts.push('cooldown ' + famCd(fam));
    if (fam === 'SIGNAL') parts.push('sign reach +' + famAmt(s, fam, 'AREA', x));
    return parts.join(', ');
  }
  function spin(s, pause) { var rec = { pause: pause, offers: [], buff: '' }; s.decided = false; s.pickedId = null; s.offers = drawOffers(s, pause, 0).concat(fusionOffer(s, pause)); s.raisedOffers += s.offers.filter(function (o) { return o.raised; }).length; refresh(s); rec.buff = s.cmd + (s.lock ? ':' + s.lock : '') + (s.ow ? ':' + s.ow.r + '_' + s.ow.c : ''); rec.offers = s.offers.map(function (o) { return o.id + ':' + o.card; }); s.spins.push(rec);
    log(s, 'spin', 'Offers: ' + s.offers.map(function (o) { return o.fam + (o.fusion ? ' FUSION' : ' ' + o.rar + (o.raised ? ' (raised by an outpost)' : '') + ' step ' + o.step) + (o.rider ? ' [RIDER ' + o.riderText + ']' : '') + ' (' + o.axis + ', to ' + o.op + ')'; }).join(', ') + '. Commander ' + s.cmd + ': ' + cmdNote(s) + '.'); }
  /** LOCKDOWN: the class locked in the coming wave and the LOCK_SHOW waves after it: [{wave (1-based), cls or null}]. */
  function lockPlan(s) { var out = [], p = curPause(s), k; if (s.cmd !== 'LOCKDOWN') return out; for (k = p; k <= p + L.LOCK_SHOW && k < nWaves(); k++) out.push({ wave: k + 1, cls: k >= lockFirst() ? lockClassAt(s.spinSeed, k) : null }); return out; }
  function cmdNote(s) {
    if (s.cmd === 'LOCKDOWN') return (s.lock ? s.lock + ' installations are offline for this wave' : 'no class is offline this wave') + lockPlan(s).slice(1).map(function (x) { return ', wave ' + x.wave + ': ' + (x.cls || 'none'); }).join(''); if (s.cmd === 'OVERWATCH') return 'the helicopter watches the square at block row ' + s.ow.r + ', column ' + s.ow.c;
    if (s.cmd === 'DECOY') return 'some of the groups on the map are ghosts; each vanishes at its first junction'; if (s.cmd === 'NONE') return 'none'; return 'trap freezes on corp units last x' + L.SIEGE_X;
  }
  function autoPick(s) { var best = null; (s.offers || []).forEach(function (o) { if (famCount(s, o.type, o.fam) >= L.FAM_CAP) return; if (!best || o.str > best.str) best = o; }); return best; }
  function pick(s, id, alt) {
    if (s.phase !== 'plan') return 'Picks are for the pause.'; if (mustChoose(s)) return CHOOSE; if (s.noPicks) return 'This raid is played with no picks.'; if (s.decided) return 'You already chose this pause (Undo takes it back).';
    var o = s.offers.filter(function (x) { return x.id === id; })[0]; if (!o) return 'That offer is not on the table.';
    if (o.fusion) {
      snap(s); s.fusions.push(o.fusion); if (o.stepFam) { give(s, o.stepType, o.stepCard, null, o.capstone ? (alt === 2 ? 2 : 1) : 0); if (o.capstone) s.capPause = s.capPause || s.squadNext; } if (o.rider) for (var q = 0; q < o.rider.n; q++) s.riders.push({ kind: o.rider.kind, wave: o.rider.wave, offer: o.fam }); s.decided = true; s.pickedId = id; s.fusePause = s.fusePause || s.squadNext; refresh(s); checkBar(s);
      log(s, 'fusion', 'FUSION ' + o.fam + ' (' + o.fams.join(' + ') + '): ' + o.addsText + (o.rider ? '; RIDER ' + o.riderText + ' (extra; each one you rout burns ' + L.RIDER.burn + ' unit)' : '') + '.'); return '';
    }
    if (famCount(s, o.type, o.fam) >= L.FAM_CAP) return o.fam + ' is already stacked ' + L.FAM_CAP + ' deep on ' + TYPE_CLASS[o.type] + ': pick another offer.';
    snap(s); if (o.two) give(s, o.type, o.card, o.op, 0); give(s, o.type, o.card, o.op, o.capstone ? (alt === 2 ? 2 : 1) : 0); if (o.rider) for (var gk = 0; gk < o.rider.n; gk++) { s.riders.push({ kind: o.rider.kind, wave: o.rider.wave, offer: o.fam }); } s.decided = true; s.pickedId = id; if (o.capstone) s.capPause = s.capPause || s.squadNext; checkBar(s);
    var w = s.stack[o.type].filter(function (x) { return x.fam === o.fam; })[0];
    log(s, 'land', 'PICK ' + o.card + ' (' + o.fam + ' ' + o.rar + ', ' + o.axis + ') installs on ' + TYPE_CLASS[o.type] + ': ' + w.n + ' of ' + L.FAM_CAP + ' stacked, strength ' + w.str + (w.cap && w.n === L.CAP_AT ? '; CAPSTONE: ' + capText(o.fam, w.alt) : '') + (o.burnCut ? '; -' + Math.round(100 * o.burnCut) + '% burn needed (depth), now ' + neededUnits(s) + ' of ' + s.unitsTotal + ' units' : '') + (o.rider ? '; RIDER ' + o.riderText + ' (extra; each one you rout burns ' + L.RIDER.burn + ' unit)' : '') + (s.doctrine && s.docLogged !== s.doctrine ? (s.docLogged = s.doctrine, '; DOCTRINE ' + s.doctrine + ' unlocked (a family in all 4 classes): ' + DOCTRINE_TEXT[s.doctrine]) : '') + '.'); return '';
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
    s.rerolls++; var stay = s.offers.filter(function (o) { return o.fusion; }); s.offers = drawOffers(s, s.squadNext - 1, s.rerolls).concat(stay); s.snaps = s.snaps.map(function (j) { var o = JSON.parse(j); o.rerolls = s.rerolls; o.offers = s.offers; o.fuseShown = s.fuseShown; return JSON.stringify(o); }); /* Undo never refunds a Reroll (the earlier undo steps keep the new offers and the count) */ s.spins[s.spins.length - 1].offers = s.offers.map(function (o) { return o.id + ':' + o.card; });
    log(s, 'nudge', 'REROLL: four new offers: ' + s.offers.map(function (o) { return o.fam + ' ' + o.rar + ' (' + o.op + ')'; }).join(', ') + '.'); return '';
  }
  function move(s, id, b) {
    ensure(s); if (s.phase !== 'plan' && s.phase !== 'setup') return 'Installations move at setup and at a pause.'; if (!s.cls[id] || s.ops[id] === null) return 'Pick a placed installation.'; if (!validBlock(b)) return 'Pick a block rooftop that has streets round it.';
    if (s.ops[id] === b) return 'It already stands there.'; for (var k in s.ops) if (s.ops[k] === b) return 'There is already an installation on that rooftop.';
    if (s.phase === 'plan' && s.movesLeft <= 0) return 'No relocations left this pause (' + movesCap(s) + ' a pause; setup was free): Undo takes one back.'; //
    var from = s.ops[id], dropped = signsOf(s, id); snap(s); s.ops[id] = b; s.trapTarget[id] = null; removeTraps(s, id); clearSignsOf(s, id); if (s.phase === 'plan') { s.movesLeft--; s.movesMade++; s.dug[id] = 0; } refresh(s);
    if (s.phase === 'plan' || dropped.length) log(s, 'land', 'MOVE ' + id + ' (' + s.cls[id] + ') from rooftop ' + from + ' to ' + b + (dropped.length ? '; its sign' + (dropped.length > 1 ? 's' : '') + ' at junction' + (dropped.length > 1 ? 's ' : ' ') + dropped.join(', ') + ' come' + (dropped.length > 1 ? '' : 's') + ' down (moving a HACKER takes its signs down)' : '') + '.'); return '';
  }

  // ---- the SAPPER's TRAPS (TRAP; DELAY detour traps = MISDIRECT). No walls: nothing ever stops a unit for good. ----
  function removeTraps(s, id) { Object.keys(s.traps).forEach(function (sg) { if (s.traps[sg].inst === id) delete s.traps[sg]; }); }
  function trapsOf(s, id) { return Object.keys(s.traps).filter(function (sg) { return s.traps[sg].inst === id; }).sort(); }
  function routeUse(s) { var use = {}; squadRoutes(s).forEach(function (r) { for (var k = 0; k + 1 < r.nodes.length; k++) { var sg = segBetween(r.nodes[k], r.nodes[k + 1]); use[sg] = (use[sg] || 0) + 1; } }); return use; }
  function autoTrap(s, list, use) { var best = null, bn = -1; list.slice().sort().forEach(function (sg) { if (s.traps[sg]) return; var n = use[sg] || 0; if (n > bn) { bn = n; best = sg; } }); return best; }
  /** What one SAPPER lays: TRAP_N traps (the aimed street first, then the busiest of its zone), BLAST's extra traps and DELAY's detour traps on its zone and the streets next to it; the freeze in ticks. */
  function trapSpec(s) {
    var bl = famOf(s, 'SAPPER', 'BLAST'), de = famOf(s, 'SAPPER', 'DELAY');
    return { n: L.TRAP_N + (capA(bl) ? L.CAP.BLAST_TRAPS : 0) + (bl ? famAmt(s, 'BLAST', 'COUNT', bl.str) : 0) + doc(s, 'TRAP'), detour: (de ? famAmt(s, 'DELAY', 'COUNT', de.str) : 0) + (capA(de) ? L.CAP.DELAY_TRAPS : 0), cd: Math.max(1, Math.round(L.TRAP_CD / Math.max(capB(bl) ? L.CAP2.BLAST_REARM : 1, capB(de) ? L.CAP2.DELAY_REARM : 1))), freeze: L.TRAP_FREEZE + (bl ? famAmt(s, 'BLAST', 'FREEZE', bl.str) : 0), allDetour: capA(de), all: capA(bl), back: capB(de) ? L.CAP2.DELAY_MORALE : 0, hard: capB(bl) ? L.CAP2.BLAST_MORALE : 0 };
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
  /** PERSISTENT SIGNS: the signs a HACKER's SIGNAL picks have earned (each pick adds the SIGN piece at its own strength), at most SIGN_CAP. */
  function signsEarned(s) { var n = 0; ((s.owned && s.owned[CLASS_TYPE.HACKER]) || []).forEach(function (p) { if (p.fam === 'SIGNAL') n += famAmt(s, 'SIGNAL', 'SIGN', p.str); }); return Math.min(L.SIGN_CAP, n); }
  /** The signs a HACKER may have up: the base, the earned signs, the doctrine, less the ones a NAV stripped from it (gone for the raid). */
  function signCap(s, id) { return Math.max(0, L.SIGN_N + signsEarned(s) + (capA(famOf(s, 'HACKER', 'SIGNAL')) ? L.CAP.SIGNAL_SIGNS : 0) + doc(s, 'MISDIRECT') - ((s.signLost && s.signLost[id]) || 0)); }
  /** A NAV at a junction strips the false sign there (logged, drawn): the sign is gone for the raid. */
  function stripSign(s, u) { var g = s.signs[u.node]; if (!g) return; delete s.signs[u.node]; s.signLost[g.inst] = (s.signLost[g.inst] || 0) + 1; s.signsStripped++; s.stripAt[u.node] = s.tick; s.ver = ++VERSEQ;
    log(s, 'sign', 'NAV #' + u.id + ' strips the false sign at junction ' + u.node + ' (' + g.inst + ': ' + signCap(s, g.inst) + ' sign' + (signCap(s, g.inst) === 1 ? '' : 's') + ' left this raid).'); }
  /** The junctions no sign may stand on: the site, the corp's entries and the outposts. */
  function noSignNodes(s) { var out = [CACHES[0]].concat(entryPool(0), outpostNodes(s)); return out.filter(function (x, k) { return out.indexOf(x) === k; }).sort(function (a, b) { return a - b; }); }
  /** Streets from every junction to the site (hops, per layout). */
  function siteHops() { var key = 'hops:' + CURNAME; if (AREA_C[key]) return AREA_C[key]; var d = [], q = [CACHES[0]], i; for (i = 0; i < R * R; i++) d[i] = Infinity; d[CACHES[0]] = 0; while (q.length) { var u = q.shift(); ADJ[u].forEach(function (e) { if (d[e.to] === Infinity) { d[e.to] = d[u] + 1; q.push(e.to); } }); } AREA_C[key] = d; return d; }
  function signReach(s, id) { var w = famOf(s, 'HACKER', 'SIGNAL'); return L.SIGN_REACH + (w ? famAmt(s, 'SIGNAL', 'AREA', w.str) : 0); }
  function signsOf(s, id) { return Object.keys(s.signs).filter(function (n) { return s.signs[n].inst === id; }).map(Number).sort(function (a, b) { return a - b; }); }
  /** The junctions a HACKER may sign: within its reach, never within SIGN_SITE_GAP streets of the site, never on an entry or an outpost. */
  function signNodes(s, id) { if (s.cls[id] !== 'HACKER' || s.ops[id] === null) return []; var hops = siteHops(), no = noSignNodes(s); return nodesWithin(s.ops[id], signReach(s, id)).filter(function (n) { return hops[n] > L.SIGN_SITE_GAP && ADJ[n].length > 1 && no.indexOf(n) < 0; }); }
  /** Place a false sign (setup and pauses; free): at junction `node` within the HACKER's reach, pointing down street `seg` (a street at that junction). Every unit that reaches the junction takes it (once per unit), unless it came down that street or a NAV shields it (the NAV itself and units on its street). Returns '' or the refusal. */
  function setSign(s, id, node, seg) {
    if (s.phase !== 'setup' && s.phase !== 'plan') return 'Signs are placed at setup and at a pause.'; if (s.cls[id] !== 'HACKER' || s.ops[id] === null) return 'Pick a placed HACKER installation.';
    if (node === CACHES[0]) return 'No false sign on the site.'; if (noSignNodes(s).indexOf(node) >= 0) return 'No false sign on an entry or an outpost.';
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
  /** The routes drawn on the map: every unit on the map from where it is (ghosts look exactly the same; a routed unit walking home is not drawn), plus the coming wave's from its spawn junctions, DECOY ghost entries included. A HUNTER's route leads to its target's rooftop. {squad, kind, from, nodes, uid, takes}; takes = the first standing outpost on the way, which the first unit there takes, or null. No ETA, no outcome. */
  function squadRoutes(s) {
    ensure(s); var ops = s.outpostsOn ? outpostNodes(s).filter(function (n) { return !s.outposts[n]; }) : [], takes = function (w, ns) { if (w < L.OUTPOST.from) return null; for (var k = 1; k < ns.length; k++) if (ops.indexOf(ns[k]) >= 0) return ns[k]; return null; }, out = [], seen = {}, i; if (s.phase === 'done') return out;
    liveUnits(s).forEach(function (u) { if (u.routed) return; var from = u.seg !== null ? (u.rev > 0 ? u.node : u.to) : u.node, came = u.seg !== null && u.rev <= 0 ? u.seg : u.came, p = planPath(s, from, viewOf(s, u), goalOf(s, u, from), came, u.signed); if (!p) return; var key = u.squad + ':' + p.join('-'); if (seen[key]) return; seen[key] = 1; out.push({ squad: u.squad, kind: u.type, from: 'unit', nodes: p, uid: u.id, takes: takes(u.squad - 1, p) }); });
    var first = s.squadNext, last = s.phase === 'setup' || s.phase === 'plan' ? s.squadNext : -1;
    for (i = first; i <= last && i < nWaves(); i++) {
      var ks = waveKinds(s, i), tr = entriesOf(s, i), gh = s.cmd === 'DECOY' ? decoyOf(s, i) : [], plan = spawnPlan(s, i), ents = tr.concat(gh).sort(function (a, b) { return a - b; });
      // one drawn route per spawn junction for its plain units, and one for a NAV there (only the NAV itself ignores signs)
      var draw = function (e, from, kinds) { ['PATROL', 'NAV', 'HUNTER'].forEach(function (kd) { if (!kinds.some(function (k) { return kd === 'PATROL' ? k !== 'NAV' && k !== 'HUNTER' : k === kd; })) return; var p = planPath(s, e, { kind: kd, nav: kd === 'NAV' }, goalOf(s, { type: kd, squad: i + 1 }, e), null, null); if (p) out.push({ squad: i + 1, kind: kd, from: from, nodes: p, takes: takes(i, p) }); }); };
      ents.forEach(function (e) { var ti = tr.indexOf(e), gi = gh.indexOf(e), kinds = ti >= 0 ? plan.filter(function (q) { return !q.outpost && !q.late && q.node === e; }).map(function (q) { return q.kind; }) : ks.filter(function (t, k) { return k % tr.length === gi % tr.length; }); if (kinds.length) draw(e, 'entry', kinds); });
      plan.filter(function (q) { return q.outpost; }).map(function (q) { return q.node; }).filter(function (x, k, a) { return a.indexOf(x) === k; }).forEach(function (e) { draw(e, 'outpost', plan.filter(function (q) { return q.outpost && q.node === e; }).map(function (q) { return q.kind; })); });
      var late = plan.filter(function (q) { return q.late; }); if (late.length) draw(late[0].node, 'beat2', late.map(function (q) { return q.kind; }));
    }
    if (s.beat) { var bu = s.beat.units, pb = planPath(s, bu[0].node, { kind: 'PATROL', nav: false }, CACHES[0], null, null); if (pb) out.push({ squad: s.squadNext, kind: 'PATROL', from: 'beat2', nodes: pb, takes: takes(s.squadNext - 1, pb) }); }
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
    if (u.routed) return { kind: 'ROUTED', n: u.rev }; if (u.hide) return u.hide === 'run' ? { kind: 'SHAKEN', n: 0 } : { kind: 'TO GROUND', n: Math.max(1, u.groundTil - s.tick) }; if (u.rev > 0) return { kind: 'WALKED BACK', n: u.rev };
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
    s.pausesRun++;
    s.fusions.forEach(function (id) { var l = liveFusions(s)[id]; log(s, 'fusion', 'FUSION ' + FUSIONS[id].name + (l ? ': its streets meet on ' + (l.join(', ') || 'none') : ' is off: one of its classes has no working installation') + '.'); });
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
  /** The nearest other unit on a unit's street (by distance along it, then id) that is not routed, or null. */
  function nextOnStreet(s, u) {
    if (u.seg === null) return null; var pos = function (x) { return x.to === SEGBY[u.seg].b ? x.prog : segLen(s, u.seg) - x.prog; }, p = pos(u);
    return foes(s).filter(function (x) { return x !== u && x.seg === u.seg && !x.routed && !x.ghost; }).sort(function (a, b) { return Math.abs(pos(a) - p) - Math.abs(pos(b) - p) || a.id - b.id; })[0] || null;
  }
  /** STOP piece: pin / jam a unit t ticks (HARDENED shrugs it off while immune; piles up to STOP_MAX; at most STOP_STREET stop ticks per unit per street). */
  function stopUnit(s, u, op, t, kind) {
    var trap = kind === 'trap'; if (u.atSite || u.out || u.routed || u.hide || (u.immune > 0 && !trap)) return 0; // a trap freeze is the TRAP axis (its counter is the SWEEPER), so HARDENED immunity does not cover it
    t = (t + doc(s, 'STOP')) * vulnMult(s, u) * dugOf(s, op) * (trap && s.cmd === 'SIEGE' ? L.SIEGE_X : 1); if (trap) t = Math.min(t, L.FREEZE_MAX); if (t < 0.5) return 0; t = Math.round(t);
    if (L.STOP_STREET > 0) { var sk = stopKey(u); if (u.stopSeg !== sk) { u.stopSeg = sk; u.stopUsed = 0; } t = Math.min(t, L.STOP_STREET - u.stopUsed); if (t <= 0) return 0; }
    var before = u.stop; u.stop = Math.min(L.STOP_MAX, u.stop + t); if (L.STOP_STREET > 0) u.stopUsed += u.stop - before; u.stopKind = kind; u.stopBy = op; var got = u.stop - before; if (got > 0 && !trap && u.type === 'HARDENED') u.immune = L.HARD_IMMUNE; /* HARDENED immunity counts from the start of the stop */ bump(s, s.cls[op], trap ? 'freeze' : 'stop', got); recHit(s, op, u, kind, got); return got;
  }
  /** The share of morale damage a unit ignores: DISCIPLINED, less while a class other than `cls` is holding it. */
  function discRes(s, u, cls) { return u.type !== 'DISCIPLINED' ? 0 : L.DISC_ARMOR * (L.DISC_HELD < 1 && heldByOther(s, u, cls) ? L.DISC_HELD : 1); }
  /** Morale losses that come every tick; everything else is a hit (HIT_CAP). */
  var PER_TICK = { hot: 1, panic: 1, chill: 1 };
  /** MORALE piece: morale damage (armor per hit, DISCIPLINED's share ignored); at 0 the unit routs. Returns what it took. */
  function hitMorale(s, u, op, amt, kind) {
    if (u.atSite || u.out || u.routed || u.hide || amt <= 0) return 0; return takeHit(s, u, op, (amt + doc(s, 'BREAK')) * vulnMult(s, u) * ampOf(s, op) * dugOf(s, op), kind || 'morale');
  }
  /** The share of a unit's full morale one hit may take: HIT_CAP, HELD_CAP while another class than the hitter's is holding it. */
  function hitCap(s, u, cls) { return L.HELD_CAP > L.HIT_CAP && heldByOther(s, u, cls) ? L.HELD_CAP : L.HIT_CAP; }
  /** One hit lands: at most hitCap of the unit's full morale; what is left over goes to the next unit on the street. */
  function takeHit(s, u, op, amt, kind) {
    amt = Math.max(0, amt - u.armor) * (1 - discRes(s, u, s.cls[op])); if (amt <= 0) return 0;
    var left = 0, nx = null; if (L.HIT_CAP > 0 && !PER_TICK[kind]) { var take = Math.min(amt, hitCap(s, u, s.cls[op]) * u.mmax, u.morale); left = amt - take; amt = take; if (left > 1e-9) nx = nextOnStreet(s, u); }
    bump(s, s.cls[op], 'morale', amt); recHit(s, op, u, kind, amt); lose(s, u, amt, op); if (nx && !nx.routed && !nx.hide) takeHit(s, nx, op, left, kind); return amt;
  }
  /** A unit loses morale: at 0 it routs; the first time it falls to SHAKE.at of its full morale it is shaken. */
  function lose(s, u, amt, op, by) { u.morale = Math.max(0, u.morale - amt); if (u.morale <= 1e-9) { u.morale = 0; rout(s, u, op, by); } else if (L.SHAKE.at > 0 && !u.shaken && u.morale <= L.SHAKE.at * u.mmax + 1e-9) shake(s, u, op ? s.cls[op] : null); }
  /** Units an effect can touch: on the map, and not shaken and running or gone to ground. */
  function foes(s) { return liveUnits(s).filter(function (u) { return !u.hide; }); }
  /** SHAKEN: everything on the unit falls away and it runs for the next junction (the one behind it when the next is the site or an outpost). Once per unit. A unit another class than `cls` was holding lies there SHAKE.heldGround as long. */
  function shake(s, u, cls) {
    u.shortGround = heldByOther(s, u, cls || null); panicJumps(s, u); u.shaken = true; u.shookAt = u.seg !== null ? u.seg : u.came; u.stop = 0; u.hop = 0; u.rev = 0; u.revDir = false; u.panic = null; u.dose = null; u.linger = null; u.drag = null; u.hide = 'run';
    if (u.seg !== null && (u.to === CACHES[0] || (s.outpostsOn && outpostNodes(s).indexOf(u.to) >= 0))) { var t = u.node; u.node = u.to; u.to = t; u.prog = Math.max(0, segLen(s, u.seg) - u.prog); }
    if (!u.ghost) s.shakes++; log(s, 'break', 'SHAKEN: ' + u.type + ' #' + u.id + ' is down to ' + r2(u.morale) + ' of ' + u.mmax + ' morale and runs for junction ' + (u.seg === null ? u.node : u.to) + '.'); if (u.seg === null) toGround(s, u);
  }
  /** HOT's TALL capstone: the panic on a unit that is shaken or routs jumps to the next unit on its street. */
  function panicJumps(s, u) { var pn = u.panic, nx = pn && pn.t > 0 && !u.ghost ? nextOnStreet(s, u) : null; if (nx) nx.panic = { a: pn.a, t: L.CAP2.HOT_T, op: pn.op }; }
  /** A shaken unit goes to ground at its junction; if another one lies there, they come on together at the next tick. */
  function toGround(s, u) {
    u.hide = 'ground'; u.groundTil = s.tick + Math.round(L.SHAKE.ground * (u.shortGround ? L.SHAKE.heldGround : 1)); var m = u.ghost ? [] : s.units.filter(function (v) { return v !== u && v.hide === 'ground' && !v.out && !v.ghost && v.node === u.node; }); s.groundAt[u.node] = { tick: s.tick, n: ((s.groundAt[u.node] || {}).n || 0) + 1 };
    if (m.length) { m.concat([u]).forEach(function (v) { v.groundTil = s.tick + 1; }); s.regroups++; log(s, 'break', 'REGROUP: ' + m.concat([u]).map(function (v) { return v.type + ' #' + v.id; }).join(' and ') + ' come on together from junction ' + u.node + '.'); }
  }
  /** One tick of a shaken unit: it runs to its junction, then lies there until its time is up. */
  function hideStep(s, u) {
    if (u.hide === 'ground') { if (s.tick >= u.groundTil) u.hide = null; return; }
    u.prog = Math.min(segLen(s, u.seg), u.prog + L.RATE * u.sp * L.SHAKE.run); if (u.prog >= segLen(s, u.seg)) { arriveNode(s, u); if (!u.out && !u.atSite) toGround(s, u); }
  }
  /** The units one rout burns: 1, more in a HARD wave; a rider burns its bonus. */
  function routBurn(s, u) { if (u.rider) return L.RIDER.burn; var c = choiceOf(varOf(s, u.squad - 1)); return c ? c.burn : 1; }
  /** HELD MORALE: a unit stopped or slowed this tick loses HELD_MORALE (no armor, no doctrine; MARK and OVERWATCH scale it; a SPRINTER slowed loses SPRINT_RES of it; DISCIPLINED ignores its share). Credited to the stopper, else the strongest slow. */
  function heldMorale(s, u, m) {
    var op = u.stop > 0 ? u.stopBy : null; if (!op) { var sl = ((s.slowNow && s.slowNow[u.id]) || []).slice().sort(function (a, b) { return b.f - a.f || (a.op < b.op ? -1 : 1); })[0]; op = sl ? sl.op : (u.linger ? u.linger.op : null); }
    if (op && s.cls[op]) markHeld(s, u, s.cls[op]); var amt = L.HELD_MORALE * vulnMult(s, u) * (u.stop <= 0 && u.type === 'SPRINTER' ? L.SPRINT_RES : 1); amt *= 1 - discRes(s, u, op ? s.cls[op] : null); if (amt <= 0) return;
    s.heldLoss += amt; if (op) bump(s, s.cls[op], 'morale', amt); lose(s, u, amt, op);
  }
  /** A unit at 0 morale ROUTS: it turns round and walks home to its entry (ROUT_SPEED x its speed; nothing holds it), then leaves the map for good. No rally. */
  function rout(s, u, op, by) { var rs = u.ghost ? null : routStreet(s, u); if (rs) s.burnedNew[rs] = (s.burnedNew[rs] || 0) + 1; u.routed = true; u.hide = null; if (!u.ghost) { s.burned = r2(s.burned + routBurn(s, u)); if (u.rider) s.riderRouts++; else s.unitRouts++; if (u.shaken && u.shookAt !== rs) s.twoStreets++; s.routsAt[u.entry] = (s.routsAt[u.entry] || 0) + 1; checkBar(s); s.routsByWave[u.squad - 1] = (s.routsByWave[u.squad - 1] || 0) + 1; } 
    panicJumps(s, u);
    var mates = u.ghost ? [] : Object.keys(s.oneMark).sort().filter(function (m) { return s.oneMark[m] === u.id; }).map(function (m) { return { op: m, us: u.seg === null ? [] : foes(s).filter(function (x) { return x !== u && x.seg === u.seg && !x.routed && !x.ghost; }) }; });
    if (op && s.tallRate[op]) s.ready[op] = 1; // REWIRE's second capstone: ready again at the next tick
    u.stop = 0; u.panic = null; u.dose = null; u.rev = 0; u.linger = null; turnBack(s, u); s.routs++; bump(s, s.cls[op], 'routs', 1); bump(s, s.cls[op], 'burn', 1);
    log(s, 'break', (by ? 'CASCADE ROUT: ' + u.type + ' #' + u.id + ' loses its nerve as routed ' + by.type + ' #' + by.id + ' runs past: it walks home to junction ' + u.entry + ' and leaves.' : 'ROUT: ' + u.type + ' #' + u.id + ' has no morale left: it walks home to junction ' + u.entry + ' and leaves (' + (s.cls[op] || '?') + ').'));
    mates.forEach(function (m) { m.us.forEach(function (x) { hitMorale(s, x, m.op, L.CAP2.MARK_MORALE, 'shaken'); }); }); /* MARK's second capstone */ }
  /** Two units pass each other on a street: the same street, the same junction, or one at a junction the other's street ends at. */
  function passing(a, b) { if (a.seg !== null && b.seg !== null) return a.seg === b.seg; if (a.seg === null && b.seg === null) return a.node === b.node; var j = a.seg === null ? a : b, w = a.seg === null ? b : a; return SEGBY[w.seg].a === j.node || SEGBY[w.seg].b === j.node; }
  /** ROUT CASCADE (idea a): a routed unit walking home takes CASCADE_MORALE from each corp unit it passes (once per pair; no armor, no doctrine; DISCIPLINED immune); a unit it routs walks home too (a CASCADE ROUT, credited to no class). */
  function cascade(s, u) {
    if (!(L.CASCADE_MORALE > 0) || u.ghost) return; var hit = u.cascaded || (u.cascaded = {});
    liveUnits(s).forEach(function (v) { if (v === u || v.ghost || v.routed || v.hide || hit[v.id] || !passing(u, v)) return; hit[v.id] = 1; if (v.type === 'DISCIPLINED') return; s.cascadeHits++;
      var k = v.seg !== null ? v.seg : 'n' + v.node; s.cascadeAt[k] = { tick: s.tick, n: ((s.cascadeAt[k] && s.cascadeAt[k].tick === s.tick) ? s.cascadeAt[k].n : 0) + 1 };
      if (v.morale <= L.CASCADE_MORALE + 1e-9) s.cascadeRouts++; lose(s, v, L.CASCADE_MORALE, null, u); });
  }
  /** A class's hold counts for AIM and HOT once it has HELD_NEEDS_STEP upgrade picks of its own. */
  function stepped(s, cls) { return s.owned[CLASS_TYPE[cls]].length >= L.HELD_NEEDS_STEP; }
  /** Another class is holding this unit: stopped by another class or frozen by a trap, slowed by another class (this tick or the last), or it took a false sign this wave. */
  function heldByOther(s, u, cls) {
    var by = u.stop > 0 ? (u.stopKind === 'trap' ? 'SAPPER' : s.cls[u.stopBy]) : null; if (by && (by !== cls || u.stopKind === 'trap') && stepped(s, by)) return true;
    var sl = ((s.slowNow && s.slowNow[u.id]) || []).concat((s.slowPrev && s.slowPrev[u.id]) || []); for (var i = 0; i < sl.length; i++) if (s.cls[sl[i].op] !== cls && stepped(s, s.cls[sl[i].op])) return true;
    if (u.linger && u.linger.t > 0 && s.cls[u.linger.op] !== cls && stepped(s, s.cls[u.linger.op])) return true;
    var ht = u.heldT || {}; for (var c in ht) if (c !== cls && s.tick - ht[c] <= L.HELD_LINGER && stepped(s, c)) return true;
    return stepped(s, 'HACKER') && Object.keys(u.signed || {}).length > 0;
  }
  /** A capstone's bonus applies on this unit: not a synergy capstone, or another class is holding it (counted for the bench). */
  function synOK(s, u, fam, op) { if (L.SYNERGY_CAPS.indexOf(fam) < 0) return true; var y = heldByOther(s, u, s.cls[op]) || (fam === 'AIM' && u.shaken); if (y) s.synHits++; else s.synMiss++; return y; }
  /** REVERSE piece (HAYWIRE): walk a unit back toward its entry for t ticks without touching its morale. A DISCIPLINED walks back DISC_BACK as long. */
  function reverseUnit(s, u, op, t) { if (u.atSite || u.out || u.routed || u.hide || u.revImmune > 0) return 0; t = Math.round(t * vulnMult(s, u) * ampOf(s, op) * dugOf(s, op) * (u.type === 'DISCIPLINED' ? L.DISC_BACK : 1)); if (t < 1) return 0; if (u.rev <= 0) turnBack(s, u); u.rev = Math.max(u.rev, t); u.stop = 0; bump(s, s.cls[op], 'rev', t); recHit(s, op, u, 'reverse', t); return t; }
  function turnBack(s, u) { if (u.seg !== null && u.revDir !== true) { var t = u.node; u.node = u.to; u.to = t; u.prog = Math.max(0, segLen(s, u.seg) - u.prog); } u.revDir = true; }
  /** The tick a class last held this unit (HELD_LINGER reads it). */
  function markHeld(s, u, cls) { (u.heldT = u.heldT || {})[cls] = s.tick; }
  /** SLOW piece: a slow of share f on the unit this tick (and lingering `linger` ticks after). */
  function slowUnit(s, u, op, f, linger) { if (u.atSite || u.out || u.hide) return; f = Math.min(0.9, (f + doc(s, 'SLOW') / 10) * ((s.vulnNow && s.vulnNow[u.id]) || 1) * ampOf(s, op) * dugOf(s, op)); if (f <= 0) return; ((s.slowNow = s.slowNow || {})[u.id] = s.slowNow[u.id] || []).push({ f: f, op: op }); markHeld(s, u, s.cls[op]); if (linger > 0 && (!u.linger || u.linger.f * u.linger.t <= f * linger)) u.linger = { f: f, t: Math.round(linger), op: op }; }
  /** The speed share a unit walks at this tick: the strongest slow on it counts in full, every other source adds SLOW_STACK of its depth (slows do not multiply), never under SLOW_FLOOR. */
  function speedMult(s, u) {
    var fs = ((s.slowNow && s.slowNow[u.id]) || []).map(function (x) { return x.f; });
    if (u.linger && u.linger.t > 0 && !((s.slowNow && s.slowNow[u.id]) || []).some(function (x) { return x.op === u.linger.op; })) fs.push(u.linger.f);
    fs.sort(function (a, b) { return b - a; }); var d = 0; fs.forEach(function (f, i) { d += i === 0 ? f : f * L.SLOW_STACK; });
    var m = Math.max(L.SLOW_FLOOR, 1 - d); if (u.type === 'SPRINTER') m = 1 - (1 - m) * L.SPRINT_RES; // SPRINTER: the whole slow bites SPRINT_RES as hard
    return m;
  }
  /** The live units on any of these streets. A unit at a junction counts as on every street that meets there (no blind spot: a unit that crosses a short street in one tick stands at one of its ends at every tick). */
  function onStreets(s, list) { return foes(s).filter(function (u) { if (u.seg !== null) return list.indexOf(u.seg) >= 0; var a = ADJ[u.node]; for (var i = 0; i < a.length; i++) if (list.indexOf(a[i].seg) >= 0) return true; return false; }); }
  /** Units ordered by walking distance to the site (nearest first; ties by id), those walking back last. */
  function byDist(s, ctx, us) { return us.slice().sort(function (a, b) { return dKey(s, ctx, a) - dKey(s, ctx, b) || a.id - b.id; }); }
  /** Walking distance to the site from every junction on this board: the road is the corp's choice (burned streets count longer), the distance is the real length. */
  function distField(s) { return roads(s, CACHES[0]).real; }
  function dKey(s, ctx, u) { if (ctx.d[u.id] === undefined) { var f = ctx.f || (ctx.f = distField(s)), d = u.seg === null ? f[u.node] : (u.rev > 0 ? 5000 : (segLen(s, u.seg) - u.prog) + f[u.to]); ctx.d[u.id] = d + (u.rev > 0 ? 5000 : 0); } return ctx.d[u.id]; }
  function cdReady(s, op, key) { return (s.cd[op][key] || 0) <= 0; }
  function setCd(s, op, key, t) { s.cd[op][key] = t; }
  /** The gunfire multiplier on a unit: COVER FIRE on a marked one. */
  function gunMult(s, u) {
    var m = 1, a; if (!s.fusions.length) return m;
    if (s.vulnNow && s.vulnNow[u.id] > 1 && (a = fuseAmt(s, 'COVERFIRE', u.seg))) { m *= a; fuseNote(s, 'COVERFIRE', u.seg); }
    return m;
  }
  /** FORENSICS: every FORENSICS that has come on and not been routed (on the map, or gone unrouted: an outpost, the site) cuts the burn cuts x (1 - FORENSICS_CUT) each (never under FORENSICS_MIN). Rout it to lift its cut. */
  function forensicsMult(s) { var n = s.units.filter(function (u) { return u.type === 'FORENSICS' && !u.ghost && !u.routed; }).length; return Math.max(L.FORENSICS_MIN, 1 - L.FORENSICS_CUT * n); }
  function eligible(u) { return u.stop <= 0 && u.rev <= 0 && !u.routed && u.immune <= 0; }
  /** A unit the base shot can hit: any unit on its streets that is not routed or walking back. */
  function shootable(u) { return u.rev <= 0 && !u.routed; }

  /** GUNNERs shoot units another class is holding first, then the nearest the site (a stable split of a distance-sorted list). */
  function heldFirst(s, us) { var a = [], b = []; us.forEach(function (u) { (heldByOther(s, u, 'GUNNER') ? a : b).push(u); }); return a.concat(b); }
  function actGunner(s, op, ctx) {
    var us = onStreets(s, mine(s, op)), fu = famOf(s, 'GUNNER', 'FOLLOW-UP'), aim = famOf(s, 'GUNNER', 'AIM'), hot = famOf(s, 'GUNNER', 'HOT');
    if (cdReady(s, op, 'BASE')) {
      var shots = heldFirst(s, byDist(s, ctx, us.filter(shootable))).slice(0, 1 + (capA(aim) ? L.CAP.AIM_SHOTS : 0)), far = s.fusions.length && liveFusions(s).COVERFIRE ? foes(s).filter(function (x) { return shootable(x) && !x.ghost && s.vulnNow[x.id] > 1 && shots.indexOf(x) < 0; }) : [], t = shots[0] || far[0]; shots = shots.concat(far); /* COVER FIRE: every marked unit, wherever it stands */ // the base shot hits a stopped unit too (a stalled unit under fire routs); the pin only lands on a walking one. AIM's second capstone shoots one more
      if (t) {
        var tg = capA(fu) ? shots.concat(onStreets(s, within(s, op, L.CAP.FU_AREA)).filter(function (x) { return shootable(x) && shots.indexOf(x) < 0; })) : shots;
        tg.forEach(function (u) { var gm = gunMult(s, u); if (eligible(u) && stopUnit(s, u, op, L.GUN_PIN + (capB(fu) ? L.CAP2.FU_PIN : 0), 'pin') > 0 && capB(fu)) u.wall = s.tick + u.stop; if (shots.indexOf(u) < 0) return; /* the FOLLOW-UP capstone spreads the PIN (as its text says), not the shot */ var held = capB(aim) || capB(hot) ? { AIM: capB(aim) && synOK(s, u, 'AIM', op), HOT: capB(hot) && synOK(s, u, 'HOT', op) } : {}; /* synergy capstones read the hold before the shot */ var nxt = held.HOT ? nextOnStreet(s, u) : null; hitMorale(s, u, op, L.GUN_MORALE * gm * (held.AIM ? L.CAP2.AIM_CRIT : 1), held.AIM ? 'crit' : 'shot');
          var scared = u.routed || u.hide ? nxt : u; if (held.HOT && scared) scared.panic = { a: L.CAP2.HOT_OVER, t: L.CAP2.HOT_T, op: op }; });
        setCd(s, op, 'BASE', L.GUN_CD - (capB(aim) ? L.CAP2.AIM_SOONER : 0)); s.acts.push({ op: op, fam: 'PIN', segs: [t.seg] });
      }
    }
    if (fu && cdReady(s, op, 'FU')) { var c = byDist(s, ctx, us.filter(eligible)).slice(0, 1 + famAmt(s, 'FOLLOW-UP', 'CHAIN', fu.str)); if (c.length) { c.forEach(function (u) { stopUnit(s, u, op, famAmt(s, 'FOLLOW-UP', 'STOP', fu.str) * ampOf(s, op), 'pin'); hitMorale(s, u, op, famAmt(s, 'FOLLOW-UP', 'MORALE', fu.str) * gunMult(s, u), 'pin'); }); setCd(s, op, 'FU', famCd('FOLLOW-UP')); s.acts.push({ op: op, fam: 'FOLLOW-UP', segs: c.map(function (u) { return u.seg; }) }); noteOnce(s, op + 'FU' + s.squadNext, 'fire', op + ' FOLLOW-UP: ' + statText('FOLLOW-UP', fu.str, s) + '.'); } }
    if (aim && cdReady(s, op, 'AIM')) { var a = heldFirst(s, byDist(s, ctx, onStreets(s, within(s, op, famAmt(s, 'AIM', 'AREA', aim.str) + (capA(aim) ? L.CAP.AIM_AREA : 0))).filter(shootable)))[0];
      if (a) { var cc = famAmt(s, 'AIM', 'CRIT', aim.str), hd = heldByOther(s, a, 'GUNNER'), cm = critMult(s, op, a, hd ? cc : Math.min(cc, 10 * L.AIM_FREE_CRIT)) /* at most AIM_FREE_CRIT on a unit nobody else holds */, dmg = hitMorale(s, a, op, (famAmt(s, 'AIM', 'MORALE', aim.str) + (hd ? famAmt(s, 'AIM', 'HELD', aim.str) : 0)) * cm * gunMult(s, a), cm > 1 ? 'crit' : 'shot'); s.aimShots++; if (['SAPPER', 'HACKER', 'FIXER'].some(function (c) { return stepped(s, c); })) s.aimPaired++; if (hd) s.aimHeld++; setCd(s, op, 'AIM', famCd('AIM')); s.acts.push({ op: op, fam: 'AIM', segs: [a.seg] }); if (cm > 1 && dmg > 0) noteOnce(s, op + 'CR' + a.id, 'fire', op + ' AIM crits ' + a.type + ' #' + a.id + ' for ' + r2(dmg) + ' morale.'); } }
    if (hot) (capA(hot) ? onStreets(s, within(s, op, L.CAP.HOT_AREA)) : us).forEach(function (u) { if (u.routed) return; hitMorale(s, u, op, famAmt(s, 'HOT', 'OVER', hot.str) * gunMult(s, u), 'hot'); });
  }
  function actSapper(s, op) {
    var vi = famOf(s, 'SAPPER', 'VIRUS'); if (!vi) return; var area = famAmt(s, 'VIRUS', 'AREA', vi.str) + (capA(vi) ? L.CAP.VIRUS_AREA : 0), own = trapsOf(s, op), segs = [];
    own.forEach(function (sg) { streetsRound(sg, area).forEach(function (x) { if (segs.indexOf(x) < 0) segs.push(x); }); }); var on = capB(vi) ? onStreets(s, own) : [];
    onStreets(s, segs).forEach(function (u) { slowUnit(s, u, op, famAmt(s, 'VIRUS', 'SLOW', vi.str) / 10, famAmt(s, 'VIRUS', 'LINGER', vi.str)); bump(s, 'SAPPER', 'slow', 1); hitMorale(s, u, op, famAmt(s, 'VIRUS', 'OVER', vi.str) * (on.indexOf(u) >= 0 ? L.CAP2.VIRUS_OVER : 1) * (u.type === 'SPRINTER' ? L.SPRINT_RES : 1), 'chill');
      if (on.indexOf(u) >= 0 && !u.routed) u.dose = { a: famAmt(s, 'VIRUS', 'OVER', vi.str) * L.CAP2.VIRUS_OVER * (u.type === 'SPRINTER' ? L.SPRINT_RES : 1), t: Math.round(famAmt(s, 'VIRUS', 'LINGER', vi.str)), op: op, at: s.tick }; });
  }
  function actHacker(s, op, ctx) {
    var us = onStreets(s, mine(s, op)), jm = famOf(s, 'HACKER', 'JAM'), hw = famOf(s, 'HACKER', 'HAYWIRE');
    if (cdReady(s, op, 'BASE')) { var tg = byDist(s, ctx, (capA(jm) ? onStreets(s, within(s, op, L.CAP.JAM_AREA)) : us).filter(eligible)).slice(0, 1 + (capA(jm) ? L.CAP.JAM_UNITS : 0));
      if (tg.length) { tg.forEach(function (u) { hitMorale(s, u, op, L.HACK_MORALE + (capB(jm) ? L.CAP2.JAM_MORALE : 0), 'jam'); if (!u.routed && stopUnit(s, u, op, L.HACK_JAM * ampOf(s, op), 'jam') > 0 && capB(jm)) u.hop = L.CAP2.JAM_HOPS; }); setCd(s, op, 'BASE', L.HACK_CD); s.acts.push({ op: op, fam: 'JAM', segs: tg.map(function (u) { return u.seg; }) }); } }
    if (jm && cdReady(s, op, 'JAM')) { var c = byDist(s, ctx, us.filter(eligible)).slice(0, 1 + famAmt(s, 'JAM', 'CHAIN', jm.str)); if (c.length) { c.forEach(function (u) { stopUnit(s, u, op, famAmt(s, 'JAM', 'STOP', jm.str) * ampOf(s, op), 'jam'); hitMorale(s, u, op, famAmt(s, 'JAM', 'MORALE', jm.str), 'jam'); }); setCd(s, op, 'JAM', famCd('JAM')); s.acts.push({ op: op, fam: 'JAM', segs: c.map(function (u) { return u.seg; }) }); noteOnce(s, op + 'JM' + s.squadNext, 'fire', op + ' JAM: ' + statText('JAM', jm.str, s) + '.'); } }
    if (hw && cdReady(s, op, 'HAY')) { var h = byDist(s, ctx, (capA(hw) ? onStreets(s, within(s, op, L.CAP.HAY_AREA)) : us).filter(function (u) { return !u.routed && u.rev <= 0; })).slice(0, 1 + famAmt(s, 'HAYWIRE', 'CHAIN', hw.str) + (capA(hw) ? L.CAP.HAY_UNITS : 0)); if (h.length) { h.forEach(function (u) { var on = u.seg || u.came || ADJ[u.node][0].seg, t = reverseUnit(s, u, op, famAmt(s, 'HAYWIRE', 'REVERSE', hw.str)); if (t) noteOnce(s, op + 'HW' + u.id + s.squadNext, 'fire', op + ' HAYWIRE walks ' + u.type + ' #' + u.id + ' back ' + t + ' ticks.'); if (t) hitMorale(s, u, op, famAmt(s, 'HAYWIRE', 'MORALE', hw.str) + (capB(hw) ? L.CAP2.HAY_MORALE : 0), 'jam'); if (t && capB(hw)) u.drag = op; var tc = t ? fuseAmt(s, 'TURNCOAT', on) : 0; if (tc) fuseRound(s, 'TURNCOAT', on, op, tc, 'jam', function (v) { if (v !== u && eligible(v)) stopUnit(s, v, op, L.FUSION.stop, 'jam'); }); }); setCd(s, op, 'HAY', famCd('HAYWIRE')); s.acts.push({ op: op, fam: 'HAYWIRE', segs: h.map(function (u) { return u.seg; }) }); } }
  }
  function actFixer(s, op) {
    var ch = famOf(s, 'FIXER', 'CHILL');
    var us = onStreets(s, within(s, op, capA(ch) ? L.CAP.CHILL_AREA : 0));
    us.forEach(function (u) { slowUnit(s, u, op, L.FIX_SLOW, 0); bump(s, 'FIXER', 'slow', 1); });
    if (ch) { var own = capB(ch) ? onStreets(s, mine(s, op)) : []; own.forEach(function (u) { if (u.ghost || (u.iced && u.iced[op]) || !eligible(u)) return; if (stopUnit(s, u, op, L.CAP2.CHILL_FREEZE, 'ice') > 0) (u.iced = u.iced || {})[op] = 1; });  onStreets(s, within(s, op, famAmt(s, 'CHILL', 'AREA', ch.str) + (capA(ch) ? L.CAP.CHILL_AREA : 0))).forEach(function (u) { slowUnit(s, u, op, famAmt(s, 'CHILL', 'SLOW', ch.str) / 10, famAmt(s, 'CHILL', 'LINGER', ch.str)); bump(s, 'FIXER', 'slow', 1); hitMorale(s, u, op, famAmt(s, 'CHILL', 'OVER', ch.str) * (own.indexOf(u) >= 0 ? L.CAP2.CHILL_OVER : 1) * (u.type === 'SPRINTER' ? L.SPRINT_RES : 1), 'chill'); }); }
  }
  /** Prepass each tick: MARK vulnerability on units, REWIRE rate for allies sharing a junction. */
  function prepass(s, ctx) {
    s.vulnNow = {}; s.rateNow = {}; s.oneMark = {}; s.tallRate = {};
    s.insts.forEach(function (f) {
      if (s.cls[f] !== 'FIXER' || !acts(s, f)) return; var mk = famOf(s, 'FIXER', 'MARK'), rw = famOf(s, 'FIXER', 'REWIRE');
      if (mk) { var ms = onStreets(s, within(s, f, famAmt(s, 'MARK', 'AREA', mk.str) + (capA(mk) ? L.CAP.MARK_AREA : 0))), one = capB(mk) ? byDist(s, ctx, ms.filter(shootable))[0] : null; if (one) s.oneMark[f] = one.id; ms.forEach(function (u) { s.vulnNow[u.id] = Math.max(s.vulnNow[u.id] || 1, 1 + (famAmt(s, 'MARK', 'VULN', mk.str) + (u === one ? L.CAP2.MARK_VULN : 0)) * dugOf(s, f) / 10); }); }
      if (rw) { var near = nodesWithin(s.ops[f], famAmt(s, 'REWIRE', 'AREA', rw.str) - 1 + (capA(rw) ? L.CAP.REWIRE_AREA : 0)), next = blockNodes(s.ops[f]); s.insts.forEach(function (j) { if (j === f || !acts(s, j)) return; var bn = blockNodes(s.ops[j]); if (capB(rw) && bn.some(function (n) { return next.indexOf(n) >= 0; })) s.tallRate[j] = 1; if (bn.some(function (n) { return near.indexOf(n) >= 0; })) s.rateNow[j] = Math.max(s.rateNow[j] || 0, (famAmt(s, 'REWIRE', 'RATE', rw.str) + (capB(rw) && bn.some(function (n) { return next.indexOf(n) >= 0; }) ? L.CAP2.REWIRE_RATE : 0)) * dugOf(s, f) / 10); }); }
    });
    if (s.doctrine === 'SUPPORT') s.insts.forEach(function (j) { s.rateNow[j] = (s.rateNow[j] || 0) + L.DOCTRINE.SUPPORT; });
  }

  // ---- EVIDENCE BURN by routs. No time burn: the BURN meter rises only when a corp unit routs ----
  function evPer() { return L.EVIDENCE / CACHES.length; }
  /** Every real corp unit of the raid, from the fixed wave rules (hunters included, DECOY ghosts not): known at raid start, never reads the build. */
  function unitsTotal(s) { var n = 0; for (var i = 0; i < nWaves(); i++) n += squadKinds(s.seed, i, s.cmd).length; return n; } // riders are extra, never in the total
  /** The burned share: routed units over every unit of the raid. */
  function burnShare(s) { return s.unitsTotal ? s.burned / s.unitsTotal : 0; }
  /** The cuts to the share needed, before the FORENSICS cut: each held burn family (-X% burn needed), its capstone, the doctrine. {source: share}. Reads only the build. */
  function burnCuts(s) {
    var out = {}; TYPE_LETTERS.forEach(function (t) { s.stack[t].forEach(function (w) { var c = depthCut(w.n); if (c > 0) out[w.fam] = c; }); }); // BURN ON DEPTH: each family's step 2 and capstone
    return out;
  }
  /** The burn cut a family stack of n picks carries: DEPTH_CUT.step2 from its 2nd pick, DEPTH_CUT.cap more at its capstone (CAP_AT). */
  function depthCut(n) { return (n >= 2 ? L.DEPTH_CUT.step2 : 0) + (n >= L.CAP_AT ? L.DEPTH_CUT.cap : 0); }
  /** The burn cut one more pick adds to a family holding n picks (0 at most steps). */
  function depthAdd(n) { return r2(depthCut(n + 1) - depthCut(n)); }
  /** The share of the raid's units that must rout for a CLEAN EXIT: BURN_TARGET minus the base cut minus the upgrade cuts (x the FORENSICS cut), never under BURN_MIN. */
  function neededShare(s) { var c = burnCuts(s), t = 0; Object.keys(c).forEach(function (k) { t += c[k]; }); return Math.max(L.BURN_MIN, baseNeeded() - t * forensicsMult(s)); }
  /** The share needed on a board with no burn picks: BURN_TARGET minus the base cut every board has (FORENSICS never trims it). */
  function baseNeeded() { return L.BURN_TARGET - (L.BURN_BASE_CUT || 0); }
  /** The share still needed, of the needed share (0 = clean): it sets the tier. */
  function shortShare(s) { var n = neededUnits(s); return Math.max(0, n - s.burned) / n; }
  function burnReached(s) { return s.burned >= neededUnits(s); }
  /** The units that must rout for a CLEAN EXIT: the share needed of the raid's total, rounded up. Once met it stays met: it never shows more than the count that met it. */
  function neededUnits(s) { var n = Math.ceil(neededShare(s) * s.unitsTotal - 1e-9); return Math.max(1, s.barMet ? Math.min(n, s.metAt) : n); }
  /** "9 of 18 needed (30 in the raid)". */
  function burnText(s) { return s.burned + ' of ' + neededUnits(s) + ' units needed (' + s.unitsTotal + ' in the raid)'; }
  /** The bar is met the moment the routed units reach the units needed, whatever moved last: a rout, a pick, a total that fell. */
  function checkBar(s) { if (s.barMet || s.measure || s.phase === 'done' || !burnReached(s)) return; s.barMet = s.squadNext; s.metAt = s.burned; log(s, 'end', 'THE BURN NEEDED IS MET: ' + burnText(s) + '. ' + (s.phase === 'run' ? 'Hold this wave and LEAVE is a CLEAN EXIT.' : 'LEAVE is a CLEAN EXIT.')); }
  /** Integrity lost for a share still needed (in evidence, rounded up). */
  function lostOf(short) { return Math.max(0, Math.ceil(L.EVIDENCE * short - 1e-9)); }
  /** OUTCOME TIERS: the tier of the share still needed (0 = CLEAN EXIT); the penalties stack downward. */
  function tierOf(unburned) {
    if (unburned <= 1e-9) return { key: 'CLEAN', name: 'CLEAN EXIT', penalties: [] };
    var i, pen = []; for (i = 0; i < L.TIERS.length; i++) if (unburned >= L.TIERS[i].at - 1e-9) break;
    var top = L.TIERS[Math.min(i, L.TIERS.length - 1)]; for (var k = Math.min(i, L.TIERS.length - 1); k < L.TIERS.length; k++) pen.push(L.TIERS[k].text);
    return { key: top.key, name: top.key === 'INTEGRITY' ? 'INTEGRITY LOSS' : top.key === 'ELITES' ? 'ELITES' : top.key === 'HEALTH' ? 'WOUNDED' : 'OPERATIVE LOST', penalties: pen };
  }
  /** The raid ends. kind: 'burn' (the burned share reached the share needed), 'arrive' (a unit reached the site), 'held' (the last wave played out short of it), 'timeout'. */
  function finish(s, kind) {
    var a = kind === 'arrive' ? s.cacheArr[CACHES[0]] : null, hl = (kind === 'arrive' || kind === 'timeout') && s.holding, sh = kind === 'burn' ? 0 : hl ? arriveEnd(s.holdBase, s.barMet ? 0 : a ? a.short : shortShare(s)) : kind === 'leave' ? leaveShare(s) : s.barMet ? 0 : (a ? a.short : shortShare(s)) /* a held wave lost: arriveEnd; the bar met by a rout in this very wave leaves clean */, nd = a ? a.needed : neededShare(s), needU = neededUnits(s), tr = tierOf(sh);
    var res = { kind: tr.key === 'CLEAN' ? 'burn' : kind, clean: tr.key === 'CLEAN', tier: tr.key, tierName: tr.name, penalties: tr.penalties, short: r2(sh), unburned: r2(sh), needed: r2(nd), neededUnits: needU, burned: r2(burnShare(s)), routed: s.burned, total: s.unitsTotal, tick: s.tick, lost: tr.key === 'CLEAN' ? 0 : lostOf(sh) };
    res.wave = res.clean ? null : (s.arriverSquad || s.squadNext); res.wavesHeld = s.waveEnds.length; res.heldLoss = !!hl; res.left = kind === 'leave' || (kind === 'burn' && s.phase === 'plan'); res.exitLog = s.exitLog.slice(); res.heldWaves = s.heldWaves.slice(); if (hl) { s.prizesLost = s.banked; s.banked = []; } res.prizes = s.banked.map(function (p) { return p.key; }); res.prizesLost = s.prizesLost.map(function (p) { return p.key; }); res.prizeValue = s.banked.reduce(function (x, p) { return x + p.value; }, 0);
    res.value = r2(res.prizeValue - L.VALUE.integrity * res.lost - L.VALUE.tier[tr.key]); // bench only
    // when the clean exit came: the wave running (or just held), and whether it came before the last wave wrapped up
    res.cleanWave = res.clean ? s.squadNext : null; res.midWave = !!s.waveOpen; res.early = res.clean && (s.squadNext < nWaves() || !!s.waveOpen);
    s.result = res; s.phase = 'done'; if (s.waveOpen) { closeSegment(s); s.waveLen.push(s.tick - s.roundT0); } s.waveOpen = false;
    var nums = s.burned + ' of ' + needU + ' units needed burned (' + s.unitsTotal + ' in the raid)';
    log(s, 'end', res.clean ? 'CLEAN EXIT at tick ' + res.tick + ': ' + nums + (res.midWave ? ', in the middle of wave ' + s.squadNext : ', after wave ' + s.squadNext) + (res.prizes.length ? ', with ' + res.prizes.join(', ') : '') + (res.early ? ' (before the last wave wrapped up)' : '') + '. The evidence is burned; the cell leaves clean and the site is the corp\'s.'
      : (kind === 'arrive' ? 'The ' + s.arriver + ' reaches the site at tick ' + res.tick : kind === 'leave' ? 'The cell LEAVES after wave ' + s.squadNext : kind === 'held' ? 'Every wave has played out' : 'Time ran out') + ': ' + (hl ? 'a HELD wave is lost, ' + worseText(s.holdBase, s.barMet) + (res.prizesLost.length ? ' (' + res.prizesLost.join(', ') + ' lost)' : '') + ': ' : nums + ', ' + Math.round(100 * sh) + '% of the needed share still to go: ') + res.tierName + '. Penalties: ' + res.penalties.join('; ') + ' (' + res.lost + ' integrity).' + (res.prizes.length ? ' Prizes kept: ' + res.prizes.join(', ') + '.' : ''));
  }

  // ---- one tick ----
  /** At a junction: the next street (a false sign first, else the nav's route). */
  /** Walking distance from one junction to every junction on this board. */
  function distFrom(s, from) {
    var dist = [], done = [], i; for (i = 0; i < R * R; i++) { dist[i] = Infinity; done[i] = false; } dist[from] = 0;
    for (;;) { var u = -1, best = Infinity; for (i = 0; i < R * R; i++) if (!done[i] && dist[i] < best) { best = dist[i]; u = i; } if (u < 0) break; done[u] = true; for (var k = 0; k < ADJ[u].length; k++) { var e = ADJ[u][k], nd = dist[u] + edgeCost(s, e.seg); if (nd < dist[e.to]) dist[e.to] = nd; } }
    return dist;
  }
  /** How far a rooftop is from a street: 0 = beside it, else 1 + the streets to walk from its ends to the rooftop's nearest junction. */
  function streetToBlock(seg, b) { if (BLOCKSEGS[b].indexOf(seg) >= 0) return 0; for (var k = 0; k <= R * 2; k++) { var ns = blockNodes(b), g = streetsRound(seg, k); if (g.some(function (x) { return ns.indexOf(SEGBY[x].a) >= 0 || ns.indexOf(SEGBY[x].b) >= 0; })) return 1 + k; } return 99; }
  /** HUNTER: its target, {inst, node, d}, or null: the working installation nearest the HOT STREET (with none yet: nearest the hunter), by the junction of its rooftop nearest the hunter (ties: the shorter walk, then installation id). */
  function hunterTarget(s, from) {
    var d = distFrom(s, from), best = null, hot = s.hotStreet && s.hotStreet.street;
    s.insts.slice().sort().forEach(function (i) { if (!acts(s, i)) return; var h = hot ? streetToBlock(hot, s.ops[i]) : 0; blockNodes(s.ops[i]).forEach(function (n) { if (d[n] < Infinity && (!best || h < best.h || (h === best.h && d[n] < best.d))) best = { inst: i, node: n, d: d[n], h: h }; }); });
    return best;
  }
  /** Where a unit walks: the site, in the opening waves the outpost they march on, or (a HUNTER) the junction of its target's rooftop. */
  function goalOf(s, u, from) { if (u.type !== 'HUNTER') { var m = u.squad ? marchOn(s, u.squad - 1) : null; return m === null || m === undefined ? CACHES[0] : m; } var t = hunterTarget(s, from === undefined ? u.node : from); return t ? t.node : CACHES[0]; }
  /** A HUNTER at its target's rooftop switches it off (the rest of this wave and HUNTER.waves more) and leaves. */
  function hunt(s, u, inst) {
    var w = Math.max(0, s.squadNext - 1); s.hunted[inst] = Math.max(s.hunted[inst] === undefined ? -1 : s.hunted[inst], w + L.HUNTER.waves); if (!s.off[inst]) s.offTally.hunt++; s.off[inst] = 1; s.hunts++; s.ver = ++VERSEQ;
    u.out = s.tick; u.hunted = inst; if (!u.ghost) { s.huntEscapes = (s.huntEscapes || 0) + 1; s.unitsTotal = Math.max(1, s.unitsTotal - 1); checkBar(s); } /* an escaped hunter leaves the unit total (it neither burns nor raises the bar) */ /* a hunter counts only when routed; one that finishes its hunt escapes uncounted */ log(s, 'hunt', 'HUNTER #' + u.id + ' reaches the rooftop of ' + inst + ' (' + s.cls[inst] + ') and switches it off through wave ' + (s.hunted[inst] + 1) + '; the hunter leaves (it escapes: it does not count as burned and leaves the unit total, now ' + s.unitsTotal + ').');
  }
  function chooseNext(s, u) {
    if (u.type === 'NAV' && !u.ghost && s.signs[u.node] && !s.follow[u.node]) stripSign(s, u); //
    var goal = u.type === 'HUNTER' ? CACHES[0] : goalOf(s, u); if (u.type === 'HUNTER' && !u.ghost) { var ht = hunterTarget(s, u.node); if (ht && ht.d === 0) { hunt(s, u, ht.inst); return; } if (ht) goal = ht.node; }
    var fl = s.follow[u.node]; if (fl && !u.ghost) { delete s.follow[u.node]; if (fl.seg !== u.came) { u.signed[u.node] = 1; u.seg = fl.seg; u.to = otherEnd(fl.seg, u.node); u.noBack = { node: u.to, seg: fl.seg }; u.prog = 0; s.signTakes++; bump(s, 'HACKER', 'signs', 1); noteOnce(s, 'FL' + u.id + ':' + u.node, 'fire', u.type + ' #' + u.id + ' follows the unit ahead down ' + fl.seg + '.'); signHit(s, u, fl.op, false); return; } }
    var view = viewOf(s, u), nb = u.noBack && u.noBack.node === u.node ? u.noBack.seg : null, p = routeBan(s, u.node, view, goal, nb); if (!p || p.length < 2) return;
    var g = signFor(s, u.node, u.came, u.signed, view.nav);
    if (g) { u.signed[u.node] = 1; u.seg = g.seg; u.to = otherEnd(g.seg, u.node); u.noBack = { node: u.to, seg: g.seg }; s.signTakes++; bump(s, 'HACKER', 'signs', 1); if (!u.ghost) s.acts.push({ op: g.inst, fam: 'SIGN', segs: [g.seg] });
      noteOnce(s, 'SG' + u.id + ':' + u.node, 'fire', u.type + ' #' + u.id + ' follows the false sign at junction ' + u.node + ' down ' + g.seg + '.');
      signHit(s, u, g.inst, true); }
    else { u.seg = segBetween(u.node, p[1]); u.to = p[1]; u.noBack = null; }
    u.prog = 0;
  }
  /** What a false sign does to a unit that took it: SIGNAL's stop and morale, DEAD END; its second capstone sends the next unit to reach that junction after it. */
  function signHit(s, u, op, leads) {
    var w = famOf(s, 'HACKER', 'SIGNAL'), st = w ? famAmt(s, 'SIGNAL', 'STOP', w.str) : 0, seg = u.seg; if (leads && capB(w) && !u.ghost) s.follow[u.node] = { seg: seg, op: op };
    if (st > 0) stopUnit(s, u, op, st, 'jam'); if (w) hitMorale(s, u, op, famAmt(s, 'SIGNAL', 'MORALE', w.str) + (capB(w) ? L.CAP2.SIGNAL_MORALE : 0), 'sign'); deadEnd(s, u, seg, op, 'sign');
  }
  /** A unit turns round on its street and takes another road from the junction behind it. */
  function turnAway(s, v) { var from = v.node; turnBack(s, v); v.revDir = false; v.noBack = { node: from, seg: v.seg }; }
  /** DEAD END: the other units round this one turn away too (once per unit, never a NAV), and all of them lose the morale. */
  function deadEnd(s, u, seg, op, kind) { var a = u.ghost ? 0 : fuseAmt(s, 'DEADEND', seg); if (a) fuseRound(s, 'DEADEND', seg, op, a, kind, function (v) { if (v === u || v.seg === null || v.type === 'NAV' || v.rev > 0 || v.deadEnd) return; v.deadEnd = true; turnAway(s, v); }); }
  /** LIVE WIRE: every other armed trap within reach goes off too; each freezes every unit on its street (a SWEEPER never), and they lose the morale. */
  function liveWire(s, seg, op, freeze, cd) {
    var a = fuseAmt(s, 'LIVEWIRE', seg); if (!a) return; var segs = streetsRound(seg, L.FUSION.reach.LIVEWIRE).filter(function (x) { var t = s.traps[x]; if (x === seg) return true; if (!t || t.cd > 0 || !acts(s, t.inst)) return false; t.cd = cd; s.trapsFired++; s.acts.push({ op: t.inst, fam: 'TRAP', segs: [x] }); fuseNote(s, 'LIVEWIRE', x); return true; });
    fuseNote(s, 'LIVEWIRE', seg); foes(s).filter(function (v) { return segs.indexOf(v.seg) >= 0 && !v.routed && !v.ghost; }).forEach(function (v) { if (v.type !== 'SWEEPER') stopUnit(s, v, op, freeze, 'trap'); hitMorale(s, v, op, a, 'trap'); });
  }
  /** The traps a unit crosses this tick (its walk passed the TRAP_AT middle of a trapped street). The first real unit to cross an armed trap sets it off: a SWEEPER without being frozen; anyone else is frozen (BLAST capstone: every unit on the street); a DETOUR trap (DELAY, or the DELAY capstone) turns the frozen unit back so it takes another road (a NAV is frozen but never detoured). The trap re-arms after TRAP_CD. */
  function crossTrap(s, u, before) {
    var tr = s.traps[u.seg]; if (!tr || tr.cd > 0 || u.ghost || u.rev > 0 || u.routed) return; var len = segLen(s, u.seg), mid = len * L.TRAP_AT; if (!(before < mid && u.prog >= mid)) return;
    var sap = tr.inst, spec = trapSpec(s); tr.cd = spec.cd; s.trapsFired++; s.acts.push({ op: sap, fam: 'TRAP', segs: [u.seg] });
    if (L.SWEEP && u.type === 'SWEEPER') { noteOnce(s, 'SW' + u.id + u.seg + s.tick, 'stall', 'SWEEPER #' + u.id + ' sets off the trap on ' + u.seg + ' without being frozen.'); liveWire(s, u.seg, sap, spec.freeze, spec.cd); return; }
    var blast = spec.all ? streetsRound(u.seg, L.CAP.BLAST_AREA) : null, victims = spec.all ? foes(s).filter(function (x) { return blast.indexOf(x.seg) >= 0 && !x.routed && !x.ghost && x.rev <= 0 && x.type !== 'SWEEPER'; }) : [u];
    var detour = tr.kind === 'DETOUR' || spec.allDetour, dl = famOf(s, 'SAPPER', 'DELAY'), street = u.seg, rank = foes(s).filter(function (x) { return x !== u && x.seg === u.seg && x.to === u.to && x.prog < u.prog && !x.routed && !x.ghost && x.rev <= 0 && x.type !== 'NAV' && x.stop <= 0; }), bl = famOf(s, 'SAPPER', 'BLAST'), tm = L.TRAP_MORALE + (bl ? famAmt(s, 'BLAST', 'MORALE', bl.str) : 0) + spec.hard;
    var gots = [], dm = dl ? famAmt(s, 'DELAY', 'MORALE', dl.str) : 0; // DELAY takes morale from a unit its trap turns back
    victims.forEach(function (v) {
      var got = stopUnit(s, v, sap, spec.freeze, 'trap'); gots.push(got); hitMorale(s, v, sap, tm + (detour && v.type !== 'NAV' && v.seg !== null ? spec.back + dm : 0), 'trap');
      if (detour && v.type !== 'NAV' && v.seg !== null && !v.routed && !v.hide) { turnAway(s, v); deadEnd(s, v, v.seg, sap, 'trap'); }
    });
    if (detour && capB(dl)) rank.forEach(function (v) { if (!v.routed && !v.hide) turnAway(s, v); }); // DELAY's second capstone: the units behind turn back too
    liveWire(s, street, sap, spec.freeze, spec.cd);
    if (capB(bl) && u.routed) tr.cd = 0; // BLAST's second capstone: armed again at once
    noteOnce(s, 'TR' + u.seg + s.tick, 'stall', 'TRAP on ' + u.seg + ' (' + sap + ') freezes ' + victims.map(function (v, k) { return v.type + ' #' + v.id + ' ' + gots[k] + ' ticks'; }).join(', ') + (s.cmd === 'SIEGE' ? ' (SIEGE: x' + L.SIEGE_X + ')' : '') + (detour ? ' and turns ' + (victims.length > 1 ? 'them' : 'it') + ' back' : '') + '; it re-arms in ' + spec.cd + '.');
  }
  function arriveNode(s, u) {
    u.came = u.seg; u.node = u.to; u.seg = null; u.to = null; if (!u.ghost && !u.routed && u.type !== 'HUNTER') { var hp = siteHops()[u.node], cw = u.squad - 1; if (s.closest[cw] === undefined || s.closest[cw] === null || hp < s.closest[cw]) s.closest[cw] = hp; }
    if (u.ghost) { u.out = s.tick; s.ghostsSeen++; noteOnce(s, 'GH' + u.squad + ':' + u.entry, 'out', 'A contact from node ' + u.entry + ' vanishes at junction ' + u.node + ': it was a DECOY ghost.'); return; }
    if (s.outpostsOn && !u.routed && !u.hide && u.squad - 1 >= L.OUTPOST.from && !s.outposts[u.node] && outpostNodes(s).indexOf(u.node) >= 0) { s.outposts[u.node] = { tick: s.tick, by: u.type + ' #' + u.id, squad: u.squad }; s.ver = ++VERSEQ;
      // the taker leaves and comes back in the FINAL PUSH's second beat (it stays one of the raid's units: routed there, it burns). In the final push itself there is no later wave, so it takes the outpost and walks on.
      if (isFinalPush(u.squad - 1)) { log(s, 'outpost', 'OUTPOST TAKEN: ' + u.type + ' #' + u.id + ' takes the outpost at junction ' + u.node + ' and walks on (the final push).'); }
      else { u.out = s.tick; u.tookOutpost = true; s.outpostLeft++; s.rejoin.push({ kind: u.type, node: u.node, uid: u.id, rider: !!u.rider }); log(s, 'outpost', 'OUTPOST TAKEN: ' + u.type + ' #' + u.id + ' takes the outpost at junction ' + u.node + ' and leaves; it comes back in the FINAL PUSH, with the second beat (+' + s.rejoin.length + '), and from the next wave some corp units enter there.'); return; } }
    if (s.openAt !== null && u.node === s.openAt && !u.routed && !u.hide && u.type !== 'HUNTER' && u.squad === s.squadNext) { u.out = s.tick; u.stood = true; s.stoodDown++; log(s, 'outpost', u.type + ' #' + u.id + ' reaches the fallen outpost at junction ' + u.node + ': its wave\'s work is done and it leaves the map unrouted (it still counts in the raid\'s ' + s.unitsTotal + ' units).'); return; }
    if (u.type === 'HUNTER') { var ht = hunterTarget(s, u.node); if (ht && ht.d === 0) { hunt(s, u, ht.inst); return; } }
    if (u.node === CACHES[0]) { u.atSite = true; u.arrT = s.tick; if (s.firstArrival === null) s.firstArrival = s.tick; if (s.arrival === null) { s.arrival = s.tick; s.arriver = u.type + ' #' + u.id; s.arriverSquad = u.squad; s.arriverOutpost = !!u.fromOutpost; } if (!s.cacheArr[u.node]) s.cacheArr[u.node] = { tick: s.tick, short: shortShare(s), needed: neededShare(s), burned: burnShare(s), by: u.type + ' #' + u.id }; }
  }
  /** One tick of one unit walking back toward its entry (rout or HAYWIRE); at its entry it waits. */
  function walkBack(s, u, m) {
    if (u.seg === null) { if (u.node === u.entry) return; var p = route(NOS, u.node, null, u.entry); if (!p || p.length < 2 || p[1] === CACHES[0]) return; /* never walks back through the site */ u.seg = segBetween(u.node, p[1]); u.to = p[1]; u.prog = 0; }
    u.prog = Math.min(segLen(s, u.seg), u.prog + L.RATE * u.sp * m);
    if (u.prog >= segLen(s, u.seg)) { u.came = u.seg; u.node = u.to; u.seg = null; u.to = null; }
  }
  /** One tick of a routed unit walking home (ROUT_SPEED x its speed, nothing holds it); at its entry it leaves the map for good (so does a unit whose way home would cross the site). */
  function walkHome(s, u) {
    var leave = function () { u.out = s.tick; u.home = true; s.routedHome++; };
    if (u.seg === null) { if (u.node === u.entry) return leave(); var p = route(NOS, u.node, null, u.entry); if (!p || p.length < 2 || p[1] === CACHES[0]) return leave(); u.seg = segBetween(u.node, p[1]); u.to = p[1]; u.prog = 0; }
    u.prog = Math.min(segLen(s, u.seg), u.prog + L.RATE * u.sp * L.ROUT_SPEED);
    if (u.prog >= segLen(s, u.seg)) { u.came = u.seg; u.node = u.to; u.seg = null; u.to = null; if (u.node === u.entry) leave(); }
  }
  /** The walk-back (HAYWIRE) ends: the unit turns toward the site again. */
  function endWalkBack(s, u) {
    u.revDir = false; u.revImmune = L.REV_GRACE;
    if (u.seg !== null) { var p = route(s, u.to, viewOf(s, u), goalOf(s, u, u.to)); if (p && p.length > 1 && p[1] === u.node) { var t = u.node; u.node = u.to; u.to = t; u.prog = Math.max(0, segLen(s, u.seg) - u.prog); } }
    u.signed = {}; u.noBack = null;
  }
  /** A pin, jam or freeze runs out: a moment's immunity, LOCKJAW, and JAM's second capstone jumps on. */
  function stopEnds(s, u) {
    if (u.type !== 'HARDENED') u.immune = Math.max(u.immune, L.STOP_GRACE); var op = u.stopBy, jaw = !u.ghost && (u.stopKind === 'jam' || u.stopKind === 'pin') ? fuseAmt(s, 'LOCKJAW', u.seg) : 0, hop = u.stopKind === 'jam' ? u.hop || 0 : 0; u.hop = 0;
    if (hop > 0) { var n = nextOnStreet(s, u); if (n && eligible(n) && stopUnit(s, n, op, L.HACK_JAM * ampOf(s, op), 'jam') > 0) { n.hop = hop - 1; hitMorale(s, n, op, L.HACK_MORALE, 'jam'); } }
    if (jaw) { fuseNote(s, 'LOCKJAW', u.seg); hitMorale(s, u, op, jaw, u.stopKind); var jk = stopKey(u); u.jaw = u.jaw || {}; if (!u.jaw[jk] && reverseUnit(s, u, op, L.FUSION.back)) u.jaw[jk] = 1; }
  }
  /** A fusion goes off on a street: `act` happens to every unit there and round it (FUSION.reach), then they lose the morale. */
  function fuseRound(s, id, seg, op, amt, kind, act) { if (seg === null) return; fuseNote(s, id, seg); onStreets(s, streetsRound(seg, L.FUSION.reach[id])).filter(function (v) { return !v.routed && !v.ghost; }).forEach(function (v) { if (act) act(v); hitMorale(s, v, op, amt, kind); }); }
  /** The SAPPER whose field slows this unit while a FIXER's does too (this tick, or lingering), else null. */
  function bothFields(s, u) { var l = ((s.slowNow && s.slowNow[u.id]) || []).map(function (x) { return x.op; }); if (u.linger && u.linger.t > 0) l.push(u.linger.op); var a = l.filter(function (o) { return s.cls[o] === 'SAPPER'; })[0], b = l.some(function (o) { return s.cls[o] === 'FIXER'; }); return a && b ? a : null; }
  /** HAYWIRE's second capstone: a unit walking back drags back every unit it passes, for as long as it still walks. */
  function dragAlong(s, u) { liveUnits(s).forEach(function (v) { if (v === u || v.ghost || v.routed || v.hide || v.rev > 0 || v.revImmune > 0 || !passing(u, v)) return; turnBack(s, v); v.rev = v.type === 'DISCIPLINED' ? Math.ceil(u.rev * L.DISC_BACK) : u.rev; v.stop = 0; bump(s, 'HACKER', 'rev', u.rev); recHit(s, u.drag, v, 'reverse', u.rev); }); }
  function step(s) {
    ensure(s); if (s.phase !== 'run') return;
    s.tick++; s.fired = []; s.acts = []; s.hits = []; s.slowPrev = s.slowNow || {}; s.slowNow = {}; // last tick's slows count as a hold for the synergy capstones (the FIXER acts after the GUNNER)
    var ctx = { d: {} };
    prepass(s, ctx);
    // cooldowns recover (OVERCLOCK, REWIRE), traps re-arm (a working SAPPER only; REWIRE capstone), then every working installation acts
    if (s.beat && s.tick >= s.beat.at) spawnBeat(s);
    Object.keys(s.ready).forEach(function (op) { s.cd[op] = {}; Object.keys(s.traps).forEach(function (sg) { if (s.traps[sg].inst === op) s.traps[sg].cd = 0; }); }); s.ready = {}; // REWIRE's second capstone
    s.insts.forEach(function (op) { var dec = (s.bonus[s.ops[op]] === 'OVERCLOCK' && acts(s, op) ? 1 + L.BONUS_SPEED : 1) * (1 + (s.rateNow[op] || 0)); Object.keys(s.cd[op]).forEach(function (k) { if (s.cd[op][k] > 0) s.cd[op][k] = Math.max(0, s.cd[op][k] - dec); }); });
    Object.keys(s.traps).sort().forEach(function (sg) { var tr = s.traps[sg], op = tr.inst; if (tr.cd <= 0 || !acts(s, op)) return; var dec = (s.bonus[s.ops[op]] === 'OVERCLOCK' ? 1 + L.BONUS_SPEED : 1) * (1 + (s.rateNow[op] || 0)); tr.cd = Math.max(0, tr.cd - dec); });
    s.insts.forEach(function (op) { if (!acts(s, op)) return; var c = s.cls[op]; if (c === 'GUNNER') actGunner(s, op, ctx); else if (c === 'SAPPER') actSapper(s, op); else if (c === 'HACKER') actHacker(s, op, ctx); else actFixer(s, op); });
    // units
    s.units.forEach(function (u) {
      if (u.atSite || u.out) return; if (u.hide) { hideStep(s, u); return; }
      if (u.immune > 0) u.immune--; if (u.revImmune > 0 && u.rev <= 0) u.revImmune--; if (u.linger && u.linger.t > 0) u.linger.t--;
      if (u.panic && u.panic.t > 0 && !u.routed) { var pn = u.panic; pn.t--; hitMorale(s, u, pn.op, pn.a, 'panic'); }
      if (u.dose && u.dose.at !== s.tick && !u.routed) { var ds = u.dose; if (ds.t-- > 0) hitMorale(s, u, ds.op, ds.a, 'chill'); else u.dose = null; } // VIRUS's second capstone, after the trapped street
      if (s.fusions.length && !u.routed && !u.ghost && bothFields(s, u)) { var bi = fuseAmt(s, 'BLACKICE', u.seg), bo = bi && bothFields(s, u); if (bi) { fuseNote(s, 'BLACKICE', u.seg); hitMorale(s, u, bo, bi, 'chill'); u.bice = u.bice || {}; if (u.seg !== null && !u.bice[u.seg] && u.type !== 'SPRINTER' && eligible(u) && stopUnit(s, u, bo, L.FUSION.freeze, 'ice') > 0) u.bice[u.seg] = 1; } }
      if (u.hide) return; // shaken this tick: it starts to run on the next
      if (u.routed) { walkHome(s, u); if (!u.out) cascade(s, u); return; }
      var m = speedMult(s, u);
      if (!u.ghost && L.HELD_MORALE > 0 && (u.stop > 0 || m < 1 - 1e-9)) heldMorale(s, u, m); // a unit held (stopped or slowed) loses a little morale each tick
      if (u.routed || u.hide) return;
      if (u.stop > 0) { u.stop--; if (u.stop === 0) stopEnds(s, u); return; }
      if (u.rev > 0) { walkBack(s, u, m); if (u.drag) dragAlong(s, u); u.rev--; if (u.rev <= 0) { u.drag = null; endWalkBack(s, u); } return; }
      if (u.seg === null) { if (u.node === CACHES[0]) return; chooseNext(s, u); if (u.seg === null || u.hide) return; }
      var len = segLen(s, u.seg), before = u.prog;
      if (u.prog < len) u.prog = Math.min(len, u.prog + L.RATE * u.sp * m);
      s.units.forEach(function (v) { if (v.wall > s.tick && v.stop > 0 && v !== u && !v.out && !v.routed && v.seg === u.seg && v.to === u.to && v.prog > before) u.prog = Math.min(u.prog, Math.max(before, v.prog - 0.01)); }); // FOLLOW-UP's second capstone: nobody behind the pinned unit passes it
      crossTrap(s, u, before); if (u.stop > 0 || u.hide) return;
      if (u.prog >= len) arriveNode(s, u);
    });
    // the raid ends (an arrival, the burned share reaching the share needed, or time)
    var done = burnReached(s);
    if (s.measure) { if (done && s.burnDone === null) s.burnDone = s.tick; if ((s.burnDone !== null && s.squadNext >= nWaves() && !s.waveOpen) || s.tick >= L.MAX_T) { s.meanArrival = s.units.filter(function (u) { return !u.ghost; }).reduce(function (a, u) { return a + (u.atSite ? u.arrT : L.MAX_T); }, 0) / Math.max(1, s.units.filter(function (u) { return !u.ghost; }).length); s.meanTransit = s.units.filter(function (u) { return !u.ghost; }).reduce(function (a, u) { return a + (u.atSite ? u.arrT : L.MAX_T) - u.spawnT; }, 0) / Math.max(1, s.units.filter(function (u) { return !u.ghost; }).length); s.result = { kind: 'measure', win: false, tick: s.tick, lost: 0 }; s.phase = 'done'; return; } }
    else {
      if (s.unitRouts >= s.unitsTotal) { if (s.holding) bankPrize(s, s.squadNext - 1); log(s, 'end', 'EVERY UNIT of the raid\'s total has been routed: nothing is left to burn.'); return finish(s, 'burn'); }
      if (Object.keys(s.cacheArr).length >= CACHES.length) return finish(s, 'arrive'); // an arrival ends the raid; the share still needed at that moment sets the tier (0 = a CLEAN EXIT: the rout that finished the burn came first)
      if (s.tick >= L.MAX_T) return finish(s, 'timeout');
    }
    // the wave is resolved when no unit of it is left on the map (routed home, took an outpost, hunted, or at the site in a measured raid)
    if (s.waveOpen && !s.beat && realUnits(s).length === 0) endWave(s);
  }
  /** Leave the pause and run until the running wave plays out (the next pause) or the raid ends. */
  function resume(s) { if (mustChoose(s)) { if (s.barMet) { leave(s); return; } hold(s, 1); } /* no choice made: leave once the bar is met, else hold the PLAIN wave */ if (s.phase === 'plan') { if (!s.decided) { var a = s.noPicks ? null : autoPick(s); if (a) pick(s, a.id); else skip(s); } begin(s); } var g = 0; while (s.phase === 'run' && g++ < L.MAX_T + 10) step(s); }
  /** The result if you act no more (bots and tests only: the page never shows it). */
  function outcome(s) { var c = clone(s); if (c.phase === 'setup') { var r = startRaid(c); if (r) return null; } while (c.phase !== 'done') resume(c); return c.result; }
  /** The raid played from a script: {setup: [[block, class], ...], signs: [[inst, node, seg]], pauses: [{pick: index, reroll, moves: [[id, block]], walls: [[id, seg]], signs: [[inst, node, seg]]}]}. */
  function playScript(seed, script, decks, opts) {
    var s = newRaid(seed, decks, opts), i = 0; (script.setup || []).forEach(function (x) { place(s, x[0], x[1]); }); (script.signs || []).forEach(function (g) { setSign(s, g[0], g[1], g[2]); }); startRaid(s);
    while (s.phase !== 'done') { var st = (script.pauses || [])[i++] || {}; if (mustChoose(s) && st.exit) { if (st.exit === 'leave') { leave(s); break; } hold(s, st.wave || 1); } if (st.reroll) reroll(s); if (st.pick !== undefined && s.offers[st.pick]) pick(s, s.offers[st.pick].id); (st.moves || []).forEach(function (m) { move(s, m[0], m[1]); }); (st.traps || st.walls || []).forEach(function (m) { setTrap(s, m[0], m[1]); }); (st.signs || []).forEach(function (g) { setSign(s, g[0], g[1], g[2]); }); resume(s); }
    return s;
  }
  function segInfo(s, sg) { var tr = s.traps[sg]; return { trap: tr ? tr.kind : '', armed: !!(tr && tr.cd <= 0), rearm: tr ? Math.ceil(tr.cd) : 0, inst: tr ? tr.inst : '', alley: SEGBY[sg].alley, fusion: s.fuseAt[sg] && s.tick - s.fuseAt[sg].tick <= 2 ? s.fuseAt[sg].name : '' }; }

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
    FUSIONS: FUSIONS, FUSION_ORDER: FUSION_ORDER, fusionText: fusionText, fusionReady: fusionReady, liveFusions: liveFusions, meetStreets: meetStreets, fuseAmt: fuseAmt, withStreet: withStreet, routeLen: pathLen, decoyOf: decoyOf,  routeLengths: routeLengths, varOf: varOf, choiceOf: choiceOf, withWave: withWave, waveInfo: waveInfo, kindsOf: kindsOf, entriesOf: entriesOf, prizeOf: prizeOf, approachOf: approachOf, rarityUp: rarityUp, outpostPay: outpostPay, neededUnits: neededUnits, burnText: burnText, checkBar: checkBar, nextOnStreet: nextOnStreet, END_KINDS: END_KINDS, DOCTRINE_TEXT: DOCTRINE_TEXT, doctrineOf: doctrineOf, tierOf: tierOf, heatX: heatX, outpostShare: outpostShare, noSignNodes: noSignNodes, burnCuts: burnCuts, depthCut: depthCut, depthAdd: depthAdd, depthText: depthText, cmdMixText: cmdMixText, heldMorale: heldMorale, crossTrap: crossTrap, trapsOf: trapsOf, trapSpec: trapSpec, plantTraps: plantTraps, setTrap: setTrap, AXES: AXES, AXIS_VERB: AXIS_VERB, UNIT_KINDS: UNIT_KINDS, COUNTERS: COUNTERS, COUNTER_OF: COUNTER_OF, KIND_AXIS: KIND_AXIS, KIND_BLURB: KIND_BLURB, KIND_TAG: KIND_TAG,
    CAPSTONE: CAPSTONE, PIECES: PIECES, PIECE_UNIT: PIECE_UNIT, ARCHETYPES: ARCHETYPES, ARCH_ORDER: ARCH_ORDER, BASE_BLURB: BASE_BLURB,
    SEGS: SEGS, SEGBY: SEGBY, ADJ: ADJ, BLOCKSEGS: BLOCKSEGS, SEGBLOCKS: SEGBLOCKS, ALLEYS: ALLEYS, CACHES: CACHES, FRONTS: FRONTS, ENTRIES: ENTRIES, BRIDGES: BRIDGES,
    LAYOUT_NAMES: LAYOUT_NAMES, LAYOUT_DEFS: LAYOUT_DEFS, COMMANDERS: COMMANDERS, CMD_INFO: CMD_INFO, BONUS_INFO: BONUS_INFO, NOS: NOS, RANK: RANK,
    useLayout: useLayout, nWaves: nWaves, unitsTotal: unitsTotal, burnShare: burnShare, neededShare: neededShare, baseNeeded: baseNeeded, shortShare: shortShare, burnReached: burnReached, lostOf: lostOf, offerPool: offerPool, pickAdds: pickAdds, addsText: addsText, startWave: startWave, endWave: endWave, walkHome: walkHome, hunterTarget: hunterTarget, goalOf: goalOf, distFrom: distFrom, hunt: hunt, commanderOf: commanderOf, lockClassAt: lockClassAt, owSpotAt: owSpotAt, inOverwatch: inOverwatch, decoyEntriesAt: decoyEntriesAt, bonusRooftops: bonusRooftops, validBlock: validBlock, setCommander: setCommander, cmdNote: cmdNote,
    curPause: curPause, squadKinds: squadKinds, briefing: briefing, unitMorale: unitMorale, squadSize: squadSize, speedOf: speedOf,
    famAmt: famAmt, famPieces: famPieces, priceOf: priceOf, famCd: famCd, statText: statText, stackAfter: stackAfter, effStr: effStr, archetypeDecks: archetypeDecks, famOf: famOf, capOf: capOf,
    totalLevels: totalLevels, starterDecks: starterDecks, fullDecks: fullDecks, newRaid: newRaid, clone: clone, undo: undo, place: place, unplace: unplace, startRaid: startRaid, move: move,
    setSign: setSign, clearSign: clearSign, signsOf: signsOf, signCap: signCap, signReach: signReach, signNodes: signNodes, signFor: signFor, trimSigns: trimSigns,
    squadRoutes: squadRoutes, planPath: planPath, leadUnit: leadUnit, unitDist: unitDist, pauseSummary: pauseSummary, isFinalPush: isFinalPush, entryPool: entryPool, entriesAt: entriesAt,
    spin: spin, drawOffers: drawOffers, autoPick: autoPick, pick: pick, skip: skip, reroll: reroll, rerollsLeft: rerollsLeft, rerollCap: rerollCap, outpostNodes: outpostNodes, takenOutposts: takenOutposts, spawnPlan: spawnPlan, give: give, famCount: famCount, hasFam: hasFam, rebuild: rebuild, densest2x2: densest2x2,
    begin: begin, step: step, resume: resume, outcome: outcome, playScript: playScript, refresh: refresh, ringOfType: ringOfType, placed: placed, mine: mine, zoneOf: zoneOf, within: within, shared: shared, sharedNodes: sharedNodes, blockNodes: blockNodes, streetsWithin: streetsWithin, nodesWithin: nodesWithin, acts: acts,
    route: route, routeTicks: routeTicks, liveUnits: liveUnits, foes: foes, shake: shake, lose: lose, chooseFamily: chooseFamily, setupCard: setupCard, deadEnd: deadEnd, liveWire: liveWire, bothFields: bothFields, actTwo: actTwo, extendsBuild: extendsBuild, weakerOf: weakerOf, offerNote: offerNote, standShare: standShare, leaveOf: leaveOf, routBurn: routBurn, riderMorale: riderMorale, discRes: discRes, realUnits: realUnits, segBetween: segBetween, adjacentSegs: adjacentSegs, otherEnd: otherEnd, nid: nid, nrc: nrc, segInfo: segInfo, evPer: evPer, segLen: segLen,
    unitStatus: unitStatus, unconfirmed: unconfirmed, stopSpent: stopSpent, navOf: navOf, shielded: shielded, unitStreets: unitStreets, heldFams: heldFams, onStreets: onStreets, siteHops: siteHops, speedMult: speedMult, forensicsMult: forensicsMult, squadNav: squadNav, newDraft: newDraft, draftTake: draftTake, draftRemove: draftRemove, odds: odds, hrand: hrand, closeSegment: closeSegment, genDistrict: genDistrict,
    stopUnit: stopUnit, hitMorale: hitMorale, reverseUnit: reverseUnit, slowUnit: slowUnit, rout: rout,
    movesCap: movesCap, movesLeft: movesLeft, signsEarned: signsEarned, stripSign: stripSign, cascade: cascade, passing: passing, heldByOther: heldByOther, burnedLen: burnedLen, drawnSpawns: drawnSpawns, burnStreets: burnStreets, routStreet: routStreet, ridersAt: ridersAt, waveKinds: waveKinds, riderFor: riderFor, prizesOf: prizesOf, prizeFor: prizeFor, prizeRanks: prizeRanks, raisePrize: raisePrize, surplusOf: surplusOf, ranksReady: ranksReady, dugOf: dugOf, marchOn: marchOn, workOn: workOn, workMoves: workMoves, streetWork: streetWork, nearestEntries: nearestEntries, roads: roads, heldFirst: heldFirst, streetsRound: streetsRound, worseText: worseText, leaveText: leaveText, holdText: holdText, exitFrom: exitFrom, leaveShare: leaveShare, arriveEnd: arriveEnd, hitCap: hitCap, shieldable: shieldable, shieldInst: shieldInst, shielding: shielding, CAPSTONE2: CAPSTONE2, capText: capText, capA: capA, capB: capB, stepped: stepped, mustChoose: mustChoose, leave: leave, hold: hold, lockPlan: lockPlan, edgeCost: edgeCost, synOK: synOK, SYN_TEXT: SYN_TEXT };
  ['R', 'SITE', 'NB', 'NBC', 'RIVER_ROW'].forEach(function (k) { Object.defineProperty(API, k, { enumerable: true, get: function () { return ({ R: R, SITE: SITE, NB: NB, NBC: NBC, RIVER_ROW: RIVER_ROW })[k]; } }); });
  if (typeof module !== 'undefined' && module.exports) module.exports = API; else root.RG = API;
})(typeof window !== 'undefined' ? window : this);
