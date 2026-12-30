// The raid rules of the joined campaign: a copy of ../raid_mock_slowburn13/sim.js (version 13), which stays as it is, with the raid lines of talents and the levers of growth.js added; all of them are off unless a raid is given them. With nothing given a raid is the very raid of version 13 (check.js, part raids). Pure and seeded: same seed and moves = same raid.
// The corp's column pushes through the DMZ into your ground to one of your sites. ground.js says who holds which blocks, what each site is, and which streets a raid plays on.
(function (root, make) { if (typeof module === 'object' && module.exports) module.exports = make(require('../raid_mock_slowburn13/ground.js'), require('./growth.js')); else root.SlowBurn = make(root.SlowGround, root.Growth); })(typeof self !== 'undefined' ? self : this, function (G, GROW) {
  'use strict';
  const { CITY, HOUSES, LOTS, FAR, YOURS, DMZ, CORP, links, far, rng, deal } = G;
  const LEVERS = Object.assign(G.LEVERS, {
    // what a raid is made of; EXTRA and HARD_EXTRA: trucks and bikes more in a raid and in a HARD one; CLOCK: the most steps before the next group comes, from START and from the second group on
    EVIDENCE: [29, 44, 60, 85], HARD_EVIDENCE: [0, 4, 6, 0], PER_CORP: 2, TROOPERS: [3, 4, 4, 4], LATE: [[1, 2], [1, 2], [1, 2], [1, 2]], RAIDS: 4, CLOCK: [10, 10], EXTRA: [0, 3, 3, 3], HARD_EXTRA: [0, 2, 2, 1],
    // the last raid, on two sites and the HQ: its evidence (every place that stands burns 1 a step), troopers in the first group, more [at least, at most] in the second and third, trucks and bikes more, steps before the next group at most
    LAST: { EVIDENCE: 172, TROOPERS: 5, LATE: [[2, 3], [2, 3]], EXTRA: 4, CLOCK: [7, 7] },
    // what it costs: the Heat of each raid, the health a failed one takes, the share burned at each step, and the share of the loss below and in each of them; CLEAN_BACK: what a HARD raid with nothing left gives back; STAY, STAY_LAST: the share of all evidence that burns when somebody stays behind, in the last raid at each place that falls and at the HQ
    HEAT: [25, 50, 75, 100], FULL: [10, 30, 60, 100], BANDS: [0.66, 0.75, 0.83, 0.92], PART: [1, 0.75, 0.5, 0.25, 0.1, 0], CLEAN_BACK: 5, STAY: 0.08, STAY_LAST: 0.04,
    HQ: 100, MAX_PICKS: 4, FIRST_PICKS: 1, ROADBLOCKS: 2, HOLD: 3, CREW: 3, CREW_MAX: 4, RECRUIT: 0.5, HOLDER_BLOCKS: 1, OUTSIDE: 2, SCAVENGE: 1, DRIVES: 1, GUNNER_DRIVES: 1, DRIVE_FAR: 4, JUMP_HQ: 75, JUMP_PICKS: 3, JUMP_WORKS: 2, LESSON: [4, 2], LESSON_HELD: 4, LESSON_TRIES: 16,
    // units and traps; MORE: how many of your crew bring one more trap of their own, by raid
    SMASH: 2, CUT: 3, COMMAND: 3, BRIDGE: 2, GAP: [0, 1, 2], AHEAD: 2, TWICE: 2, LEN: { JAM: 2, FOAM: 3, ORDERS: 3, FIRE: 3, DARK: 3 }, REACHES: { JAM: 0, FOAM: 1, ORDERS: 0, FIRE: 0, DARK: 2 }, CARD_HOLD: 3, CARD_BACK: 3, CARD_FAST: 5, REWIRE: 2, MORE: [0, 0, 1, 2],
    // what RUN stops for: so many on one street or corner in reach of a FREIGHT YARD; the first unit so many blocks from the site
    // BETTER: a piece named before is named again when it has come to cost them so many steps more; NEAR_AGAIN: the second warning before the site
    BUNCH: 3, NEAR_SITE: 4, MORE_US: 3, BETTER: 4, NEAR_AGAIN: 3,
    // trucks: FALSE ORDERS send one back 1 / HALF as far, unless it passes a roadblock to ram; a BLACKOUT costs it BLIND steps more, once
    HALF: 2, BLIND: 2,
    // the farthest FALSE ORDERS throw anybody, whatever adds up: on foot or in a truck, and a bike
    THROW: 10, THROW_BIKE: 14,
    // RUN: up to FEW units a piece would do nothing for are no stop; a moved roadblock is named when it makes ROUND_US units or more lose ROUND_STEPS each, or the first one MOVE_FIRST; a container for a roadblock when it buys the first one SWAP steps
    FEW: 3, MOVE_FIRST: 6, SWAP: 6,
    // so many streets in a row on their way where no roadblock could go: said before a work is built
    TIGHT: 3,
    // shutting the last street on a column that has walked deep: so many units lose so many steps or more, all of them past the first round line
    ROUND_US: 3, ROUND_STEPS: 8,
    // upgrades: [rank I, II, III] where a rank counts. STICKY: steps FOAM holds longer; BONFIRE: steps longer; LOOSE_FAR: blocks a roadblock moves; LOOSE_HOLD: steps a moved one holds whoever stands beside it; DOOR: steps it turns, DOOR_BACK: blocks it turns them back; PASS: blocks FALSE ORDERS reach further; NIGHT: they lose every so-manieth step; TWINS: traps doubled a round; MINUTE_MORE: roadblocks more a round; MINUTE_TRAPS: traps more a raid; COOL: steps until the wired trap is set again
    RANKS: 3, NIGHT_REACH: 6, NIGHT_LEN: 10, NIGHT_EVERY: [4, 3, 2], BONFIRE_LEN: [1, 3, 5], DOOR: 6, DOOR_BACK: [7, 8, 10], PASS: [1, 3, 5], STICKY: [0, 1, 2], BONFIRE: 1, LOOSE: 3, LOOSE_FAR: 6, LOOSE_HOLD: [1, 3, 5], MINUTE: 3, MINUTE_MORE: 1, MINUTE_TRAPS: [2, 4, 6], TWINS: [1, 2, 3], COOL: [10, 8, 6],
    /**
     * The combos, one row each, for everybody from the first raid on. They are looked at in this order: of the rows that would change what happens to one unit, the first that fits does (CRUSH before BOXED IN, HIJACK before STAMPEDE); rows that reach further units (PINNED, MARKET DAY, MUTINY, CROSSED LINES) come before that.
     * two: the pieces, as the book shows them. on, with: the pieces of the street the marks on the map join up, one of each list; none where the partner is a unit. fam: the one family upgrade that makes it stronger. state: what has to be so (STATE); effect: what then happens (EFFECT).
     * Numbers are [without the family, rank I, II, III]: n steps or blocks, r blocks round, x times. say: its line; {n} {b} {r} {x} stand for them, and what is in square brackets is left out while its number is 0.
     */
    COMBO: {
      CRUSH: { name: 'CRUSH', two: 'container + stuck units', on: ['BOX'], with: ['FOAM', 'JAM'], fam: 'LIFT', state: 'STUCK', effect: 'OUT', r: [0, 1, 2, 2], say: 'Everybody stuck on the street it hits[, and within {r} of it,] is out, {q} at most.' },
      GOOD: { name: 'ROADBLOCK FOR GOOD', two: 'container + truck', on: ['BOX'], with: [], fam: 'LIFT', state: 'TRUCK', effect: 'WALL', n: [0, 1, 2, 2], say: 'The wreck shuts the street for good[, and the {c} nearest to it].' },
      BOXED: { name: 'BOXED IN', two: 'container behind + roadblock ahead', on: ['BOX'], with: ['WALL'], fam: 'LIFT', state: 'BETWEEN', effect: 'STUCK', n: [2, 4, 5, 5], r: [3, 3, 4, 4], say: 'Everyone between them, {r} apart at most, is stuck {n}.' },
      HIJACK: { name: 'HIJACK', two: 'FALSE ORDERS + truck stuck in FOAM', on: ['ORDERS'], with: ['FOAM'], fam: 'TALK', state: 'FOAMTRUCK', effect: 'DRIVE', n: [2, 5, 7, 7], say: 'The truck drives back, whoever it rams is stuck {n}, and it parks as a roadblock.' },
      STAMPEDE: { name: 'STAMPEDE', two: 'FALSE ORDERS + units whose way ahead is shut', on: ['ORDERS'], with: ['FIRE', 'JAM', 'BRIDGE'], fam: 'TALK', state: 'STOPPED', effect: 'BACK', x: [2, 4, 5, 5], say: 'They run {x} as far, {m} at most, and take along whoever they meet.' },
      PANIC: { name: 'BLIND PANIC', two: 'FALSE ORDERS + BLACKOUT', on: ['ORDERS'], with: ['DARK'], fam: 'TALK', state: 'DARK', effect: 'BACK', n: [2, 5, 8, 8], say: 'Whoever stands in the dark runs {b} further, {m} at most.' },
      MUTINY: { name: 'MUTINY', two: 'FALSE ORDERS + commander in the dark', on: ['ORDERS'], with: ['DARK'], fam: 'TALK', state: 'LOSTVOICE', effect: 'WIDER', r: [3, 4, 5, 5], n: [0, 3, 5, 5], say: 'Everyone within {r} of the commander goes back too[, {b} further].' },
      CROSSED: { name: 'CROSSED LINES', two: 'RADIO MAST + FALSE ORDERS in the DMZ', on: ['ORDERS'], with: [], fam: 'TALK', state: 'DMZ', effect: 'WIDER', n: [0, 4, 7, 7], say: 'It reaches every unit in the DMZ[, {b} further].' },
      BOOMERANG: { name: 'BOOMERANG', two: 'FALSE ORDERS + ready JAM, FOAM or BLACKOUT behind them', on: ['ORDERS'], with: ['JAM', 'FOAM', 'DARK', 'ORDERS'], fam: 'TALK', state: 'RUN', effect: 'AGAIN', x: [1, 2, 4, 4], say: 'The trap catches them on the run[, {x} as long,] and stays ready, once a raid.' },
      HEADON: { name: 'HEAD-ON', two: 'FALSE ORDERS + units coming the other way', on: ['ORDERS'], with: [], fam: 'TALK', state: 'RUN', effect: 'STUCK', n: [1, 3, 5, 5], say: 'Both groups are stuck {n} where they meet.' },
      WRONGWAY: { name: 'WRONG WAY', two: 'FALSE ORDERS + ONE WAY street', on: ['ORDERS'], with: ['ONEWAY'], fam: 'TALK', state: 'RUN', effect: 'SHUT', n: [6, 12, 16, 16], say: 'The street they run down beside it shuts behind them for {n}.' },
      CUTOFF: { name: 'CUT OFF', two: 'FALSE ORDERS + raised bridge', on: ['BRIDGE'], with: ['ORDERS'], fam: 'TALK', state: 'RANOVER', effect: 'LONGER', n: [4, 6, 9, 9], say: 'Raised behind them, it stays up {n} longer.' },
      BUSY: { name: 'BUSY HANDS', two: 'scout cutting a trap + any other trap', on: ['JAM', 'FOAM', 'FIRE', 'DARK', 'ORDERS'], with: [], fam: 'GLUE', state: 'CUTTING', effect: 'OUT', r: [1, 2, 3, 3], n: [0, 1, 2, 2], say: 'Within {r} of the other trap the scout is out[, and those beside it are stuck {n}].' },
      PINNED: { name: 'PINNED', two: 'JAM + BLACKOUT', on: ['JAM'], with: ['DARK'], fam: 'GLUE', state: 'DARKNEAR', effect: 'WIDER', r: [2, 3, 4, 4], n: [0, 3, 4, 4], say: 'It holds everyone in the dark within {r}[, {n} longer].' },
      MARKETDAY: { name: 'MARKET DAY', two: 'MARKET roadblock + JAM or FOAM', on: ['JAM', 'FOAM'], with: ['STALL'], fam: 'GLUE', state: 'STALL', effect: 'WIDER', r: [1, 2, 3, 3], n: [0, 1, 2, 2], say: 'It holds everyone {r} further round[, {n} longer].' },
      WIPEOUT: { name: 'WIPEOUT', two: 'FOAM + bike', on: ['FOAM'], with: [], fam: 'GLUE', state: 'BIKE', effect: 'OUT', n: [0, 2, 3, 3], say: 'The bike is out[, and those within 1 block are stuck {n} longer].' },
      TAILBACK: { name: 'TAILBACK', two: 'FOAM + truck', on: ['FOAM'], with: [], fam: 'GLUE', state: 'TRUCK', effect: 'PLUG', n: [0, 2, 3, 3], say: 'As long as the truck is stuck nobody gets past it[, {n} longer].' },
      MUD: { name: 'DEEP MUD', two: 'FOAM + RUBBLE', on: ['FOAM'], with: ['RUBBLE'], fam: 'GLUE', state: 'RUBBLE', effect: 'LONGER', x: [2, 3, 4, 4], say: 'It holds them {x} as long.' },
      FLYTRAP: { name: 'FLYTRAP', two: 'FOAM + JAM on neighboring corners', on: ['FOAM', 'JAM'], with: ['JAM', 'FOAM'], fam: 'GLUE', state: 'NEIGHBORS', effect: 'STICK', n: [1, 2, 3, 3], say: 'Whoever bumps into the stuck is stuck as long as they are, and {n} more.' },
      BACKFIRE: { name: 'BACKFIRE', two: 'CAR FIRE + truck smashing', on: ['FIRE'], with: [], fam: 'GAS', state: 'SMASHING', effect: 'OUT', n: [0, 5, 8, 8], say: 'The truck is out[, and those within 1 block are stuck {n}].' },
      WILDFIRE: { name: 'FLASHOVER', two: 'CAR FIRE + sprung FOAM', on: ['FIRE'], with: ['FOAM'], fam: 'GAS', state: 'FOAMED', effect: 'SPREAD', n: [0, 4, 7, 7], say: 'The fire takes every corner the FOAM covers[, burns {n} longer] and holds those in it.' },
      BARRICADE: { name: 'BURNING BARRICADE', two: 'CAR FIRE + roadblock', on: ['FIRE'], with: ['WALL'], fam: 'GAS', state: 'WALLED', effect: 'SHUT', n: [0, 6, 10, 10], say: 'No truck can smash it while it burns[, {n} longer than the fire].' },
      PINBALL: { name: 'PINBALL', two: 'FALSE ORDERS or REVOLVING DOOR + CAR FIRE', on: ['FIRE'], with: ['ORDERS', 'DOOR'], fam: 'GAS', state: 'TURNED', effect: 'TURN', n: [3, 9, 14, 14], say: 'Whoever was turned back before and comes up to the fire is turned back again, {b}.' },
      SIGNALS: { name: 'DEAD SIGNALS', two: 'BLACKOUT + GRIDLOCK', on: ['DARK'], with: ['GRID'], fam: 'LIGHTS', state: 'GRID', effect: 'LONGER', x: [2, 3, 4, 4], say: 'While it is dark every gridlocked corner holds {x} as long.' },
      SILENCE: { name: 'RADIO SILENCE', two: 'BLACKOUT + commander', on: ['DARK'], with: [], fam: 'LIGHTS', state: 'COMMANDER', effect: 'MUTE', n: [0, 3, 5, 5], say: 'Nobody hears the commander while it stands in the dark[, which lasts {n} longer].' },
      CITY: { name: 'CITY BLACKOUT', two: 'BLACKOUT + BLACKOUT, touching', on: ['DARK'], with: ['DARK'], fam: 'LIGHTS', state: 'TOUCHING', effect: 'JOIN', n: [0, 3, 5, 5], say: 'They join and last as long as the longer one[, and {n} more].' },
      SPILL: { name: 'SPILL', two: 'roadblock + bike about to ride into it', on: ['WALL'], with: [], fam: 'ROADS', state: 'RIDING', effect: 'STUCK', n: [3, 5, 7, 7], b: [1, 2, 3, 3], say: 'The bike is stuck {n}, and those behind it stop.' },
      SLAMMED: { name: 'SLAMMED SHUT', two: 'late roadblock + three or more about to pass', on: ['WALL'], with: [], fam: 'ROADS', state: 'PASSING', effect: 'STUCK', n: [2, 4, 5, 5], say: 'They lose {n} turning round.' },
      GATEJAM: { name: 'GATE JAM', two: 'STEEL GATE shut on a crowd', on: ['GATE'], with: [], fam: 'ROADS', state: 'ATGATE', effect: 'STUCK', n: [4, 8, 11, 11], r: [1, 1, 2, 2], say: 'Everyone within {r} of the gate is stuck {n}.' },
      LOADING: { name: 'LOADING TIME', two: 'HARBOR + raised bridge', on: ['BRIDGE'], with: [], fam: 'ROADS', state: 'HARBOR', effect: 'BURN', n: [1, 2, 3, 3], say: 'The boat takes {e} more evidence a step while the bridge is up.' }
    },
    // so many blocks before a late roadblock count as about to pass; so many of them make it SLAMMED SHUT, so many at the ends of a STEEL GATE a GATE JAM; FLYTRAP: steps STICKY adds
    // LIFT_DROPS: containers more over the streets with HEAVY LIFT; CRUSHED: the most one container takes out
    CRUSHED: 4,
    // CHAIN: a piece used so many steps before another at most counts as part of the same play
    CHAIN: 12,
    LIFT_DROPS: 1, SOON: 4, SLAM: 3, CROWD: 2, STICKY_FLY: 2,
    /** The family upgrades: one for all combos a piece sets off. needs: the crew brings one of these. gives: one more of these traps a raid, for the pieces the crew brings fewest of. III: the first of these combos in a raid gives its piece back. */
    FAMILY: {
      LIFT: { name: 'HEAVY LIFT', two: 'container', needs: null, piece: 'a container' }, TALK: { name: 'SMOOTH TALKER', two: 'FALSE ORDERS', needs: ['ORDERS'], piece: 'FALSE ORDERS', gives: 'ORDERS' }, GLUE: { name: 'SUPERGLUE', two: 'FOAM and JAM', needs: ['FOAM', 'JAM'], piece: 'FOAM or JAM', gives: ['FOAM', 'JAM'] },
      GAS: { name: 'GASOLINE', two: 'CAR FIRE', needs: ['FIRE'], piece: 'CAR FIRE', gives: 'FIRE' }, LIGHTS: { name: 'LIGHTS OUT', two: 'BLACKOUT', needs: ['DARK'], piece: 'BLACKOUT' }, ROADS: { name: 'ROAD CREW', two: 'roadblocks and gates', needs: null, piece: 'a late roadblock, a gate or a bridge' }
    },
    // sites, two of a kind at most: a round: roadblocks, thrown stalls, evidence a boat takes, traps for the DMZ; a raid: containers a FREIGHT YARD drops, within so many meters of the site; POWER: steps a trap lasts longer
    SITE_MOST: 2, GARAGE: 1, PARKED: 2, MARKET: 1, THROWN: 3, FREIGHT: 1, YARD: 600, BOAT: 2, POWER: 1, RADIO: 2,
    // a STEEL GATE: how often it opens and shuts, a raid or (GATE_ROUND) a round
    GATE_OPENS: 1, GATE_SHUTS: 1, GATE_ROUND: true,
    // the best plays of a raid that stay in the streets: so many to choose from; a play counts when the crowd lost PLAY steps or a unit went out, and is ranked by its steps and PLAY_OUT for each unit out
    // ONE_RUN: streets in a row of a ONE WAY; HOME_NEAR: so many blocks round the HQ is where the last raid comes in any case
    PLAYS: 3, PLAY: 3, PLAY_OUT: 10, ONE_RUN: 4, HOME_NEAR: 4
  });
  const KINDS = ['JAM', 'FOAM', 'ORDERS', 'FIRE', 'DARK'], ORDER = ['FIRE', 'JAM', 'FOAM', 'DARK', 'ORDERS'];
  const steps = n => n + (n === 1 ? ' step' : ' steps'), blocksOf = n => n + (n === 1 ? ' block' : ' blocks'), times = n => n === 1 ? 'once' : n === 2 ? 'twice' : n + ' times';
  const ROMAN = ['', 'I', 'II', 'III'];
  /** Upgrades are carried as a list in the order they were gained, one entry a rank: ['PASS', 'DOOR', 'PASS'] is PASS IT ON II and REVOLVING DOOR I. */
  const rankIn = (power, k) => { let n = 0; for (const x of power) if (x === k) n++; return n; }, distinct = power => power.filter((k, i) => power.indexOf(k) === i);
  /** The number of a lever that has one for each rank; at least rank I. */
  const atRank = (list, n) => list[Math.max(0, Math.min(list.length, n) - 1)];
  /** What each trap does: t = how long or how far; has(k): whether you carry upgrade k; x2: doubled by DOUBLE UP, which counts in t already where it makes a trap longer. */
  const TH = { 2: 'second', 3: 'third', 4: 'fourth' };
  const TRAP = {
    JAM: { name: 'JAM', say: (t, has, x2) => { const on = 'its corner' + (x2 ? ' and the corners beside it' : ''); return has('DOOR') ? 'Turns back whoever stands on ' + on + ', and for ' + steps(t) + ' whoever walks in, ' + blocksOf(atRank(LEVERS.DOOR_BACK, has('DOOR'))) + '. Holds nobody.' : 'Holds everyone on ' + on + ' for ' + steps(t) + ' and lets nobody in.'; } },
    FOAM: { name: 'FOAM', say: t => 'Holds everyone on its corner and the corners beside it for ' + steps(t) + '.' },
    ORDERS: { name: 'FALSE ORDERS', say: (t, has) => 'Everyone on its corner walks back ' + blocksOf(t) + (has('PASS') ? ' and takes along whoever they meet.' : '.') + ' A truck rams the first roadblock it passes on the way back; with none, it goes half as far.' },
    FIRE: { name: 'CAR FIRE', say: (t, has) => 'Shuts its corner' + (has('BONFIRE') ? ' and the corners beside it' : '') + ' for ' + steps(t) + '. Spring it before they get there.' },
    DARK: { name: 'BLACKOUT', say: (t, has, x2) => (has('NIGHT') ? blocksOf(LEVERS.NIGHT_REACH) + ' round for ' + steps(t) + ': they lose ' + (x2 ? ['', 'every second step', 'two steps of three', 'three steps of four'][has('NIGHT')] : 'every ' + TH[atRank(LEVERS.NIGHT_EVERY, has('NIGHT'))] + ' step') + ', nobody in it hears a commander, and the scout finds nothing.' : 'Two blocks round for ' + steps(t) + ': ' + (x2 ? 'quarter' : 'half') + ' speed, and the scout finds nothing.') + ' A truck loses ' + steps(LEVERS.BLIND) + ' more.' }
  };
  // one line each; marks: the traps that do nothing (0) or double (2) to it
  const UNIT = {
    SCOUT: { name: 'SCOUT', say: 'Stops at a trap to cut it. Spring it within ' + steps(LEVERS.CUT) + ', or it is gone.', marks: {} }, TROOPER: { name: 'TROOPER', say: 'No tricks.', marks: {} },
    TRUCK: { name: 'RAM TRUCK', say: 'Smashes a roadblock open for all in ' + steps(LEVERS.SMASH) + '; a distance in blocks leaves that out. No alleys. FALSE ORDERS: it rams the first roadblock on its way back, or goes half as far. FOAM holds it twice as long.', marks: { FOAM: 2 } },
    BIKE: { name: 'BIKE', say: 'Walks 2 blocks a step, all others 1. It stops at a trap. JAM holds it twice as long.', marks: { JAM: 2 } },
    COMMANDER: { name: 'COMMANDER', say: 'While it walks free, units within ' + LEVERS.COMMAND + ' blocks of it shake off any hold after 1 step and never walk back. Hold it first; it is free again when that ends.', marks: {} }
  };
  const SPECIAL = ['TRUCK', 'BIKE', 'COMMANDER'];
  const CARDS = {
    SPIKE: { name: 'ROAD SPIKES', say: () => 'everyone on the map is held ' + steps(LEVERS.CARD_HOLD) + ', on top of any other hold' }, GHOST: { name: 'FALSE ALARM', say: () => 'everyone on the map but the truck walks back ' + blocksOf(LEVERS.CARD_BACK) }, OVERCLOCK: { name: 'ACCELERANT', say: () => 'the next ' + steps(LEVERS.CARD_FAST) + ' burn double' },
    REWIRE: { name: 'REROUTE', say: () => 'move up to ' + LEVERS.REWIRE + ' of your ready traps to other corners' }, KILL: { name: 'KILL SWITCH', say: () => 'the unit in front is out for good' }
  };
  /** The four classes of netrunner. brings: the traps each adds to the raid; blocks: roadblocks, once; copies: more of a kind the others bring. hold: what one can do while holding the site. */
  const CLASS = {
    SAPPER: { name: 'SAPPER', brings: ['FOAM', 'FIRE'], blocks: 1, hold: () => 'One more roadblock each round.' },
    GUNNER: { name: 'GUNNER', brings: ['JAM', 'JAM'], blocks: 0, hold: () => 'Moves ' + (LEVERS.GUNNER_DRIVES === 1 ? 'one more roadblock' : LEVERS.GUNNER_DRIVES + ' more roadblocks') + ' a round while they walk.' },
    HACKER: { name: 'HACKER', brings: ['ORDERS', 'DARK'], blocks: 0, hold: () => 'One more FALSE ORDERS, and ' + (LEVERS.SCAVENGE === 1 ? 'one more piece' : LEVERS.SCAVENGE + ' more pieces') + ' in the DMZ.' },
    FIXER: { name: 'FIXER', brings: [], copies: 1, blocks: 0, hold: () => 'Once a raid, one sprung trap is ready again.' }
  };
  const CLASSES = Object.keys(CLASS), SIGNS = ['MOTH', 'KITE', 'ASH', 'RELAY', 'CINDER', 'VOLT', 'HEX', 'ROOK', 'FLINT', 'NULL', 'WIRE', 'SALT', 'LATCH', 'FUSE', 'DRIFT', 'ONYX'];
  /** A roster from classes, for tests and bots. */
  const crewOf = list => list.map((k, i) => ({ sign: SIGNS[i], kind: k })), ONE_EACH = crewOf(CLASSES);
  /** The kinds of trap a roster brings, whatever the raid. */
  const kindsOf = crew => KINDS.filter(k => crew.some(q => CLASS[q.kind].brings.includes(k)));
  /** What everybody brings to one raid: [{sign, kind, traps, blocks}]. A FIXER copies a kind the others bring, by the seed; in the later raids MORE of the crew bring one more of their own. */
  function packs(crew, seed, raid) {
    const r = rng(seed * 37 + 11), have = kindsOf(crew), l = crew.map(q => ({ sign: q.sign, kind: q.kind, traps: CLASS[q.kind].brings.concat(deal(have.length ? have.concat(have) : ['JAM', 'JAM'], CLASS[q.kind].copies || 0, r)), blocks: CLASS[q.kind].blocks })), q = rng(seed * 41 + 3);
    for (let i = 0; i < LEVERS.MORE[raid || 0] && l.length; i++) { const p = l[i % l.length], own = CLASS[p.kind].brings.length ? CLASS[p.kind].brings : have.length ? have : ['JAM']; p.traps = p.traps.concat(deal(own, 1, q)); } return l;
  }
  /** What each kind of site brings to every raid while you hold it, whatever the streets; n: how many you hold, SITE_MOST at most. mark: its sign on the map. */
  const SITE = {
    FREIGHT: { name: 'FREIGHT YARD', mark: 'F', say: n => times(n * LEVERS.FREIGHT).replace(/^./, x => x.toUpperCase()) + ' a raid, drop a container on any street near the site while they walk. It takes out a unit and shuts the street.' },
    HARBOR: { name: 'HARBOR', mark: 'H', say: n => 'A boat takes ' + n * LEVERS.BOAT + ' evidence away each time a new group comes. Bridges can be raised every round.' },
    MARKET: { name: 'MARKET', mark: 'M', say: n => (n * LEVERS.MARKET > 1 ? n * LEVERS.MARKET + ' free roadblocks' : 'A free roadblock') + ' each round, thrown up right at them while they walk. Whoever stands beside it is held ' + steps(LEVERS.THROWN) + '.' },
    POWER: { name: 'POWER STATION', mark: 'P', say: n => 'Every trap lasts ' + steps(n * LEVERS.POWER) + ' longer. FALSE ORDERS: ' + blocksOf(n * LEVERS.POWER) + ' further.' },
    GARAGE: { name: 'GARAGE', mark: 'G', say: n => n * LEVERS.GARAGE + ' more roadblock' + (n * LEVERS.GARAGE > 1 ? 's' : '') + ' each round, ' + n * LEVERS.GARAGE + ' more may move while they walk, and a truck needs ' + steps(n * LEVERS.PARKED) + ' longer for any.' },
    RADIO: { name: 'RADIO MAST', mark: 'R', say: n => n * LEVERS.RADIO + ' more trap' + (n * LEVERS.RADIO > 1 ? 's' : '') + ' each round for the DMZ. Traps there never count.' }
  };
  /** The first word of a site's own name, by kind, so that no two sites of a city are called the same; the second word stays that of its kind. */
  const CALLED = {
    FREIGHT: ['RUST', 'IRON', 'CRANE', 'GRAVEL', 'SMOKE', 'COPPER', 'AXLE', 'SLATE'], HARBOR: ['GULL', 'ANCHOR', 'FOG', 'SHELL', 'HERON', 'TAR', 'PEARL', 'STORM'], MARKET: ['LANTERN', 'PEPPER', 'SILK', 'PLUM', 'TIN', 'GINGER', 'SPARROW', 'MIDNIGHT'],
    POWER: ['EMBER', 'DYNAMO', 'COIL', 'BOLT', 'COMET', 'TURBINE', 'FURNACE', 'ARC'], GARAGE: ['DUNE', 'PISTON', 'CHROME', 'DIESEL', 'CLUTCH', 'RUBBER', 'GREASE', 'MAPLE'], RADIO: ['OWL', 'NORTH', 'RAVEN', 'CLOUD', 'FALCON', 'HILLTOP', 'MOON', 'STAR']
  }, called = new Map();
  /** What a site is called: LANTERN MARKET. seed: the city, d: its district. Read from the city itself, so a save holds nothing of it. */
  function siteName(seed, d) {
    let l = called.get(seed); if (!l) { const w = G.worldOf(seed), n = {}; l = w.districts.map(q => { const k = q.kind, own = CALLED[k]; if (q.i === w.home) return 'HQ'; if (!own) return SITE[k] ? SITE[k].name : ''; const i = n[k] = (n[k] === undefined ? -1 : n[k]) + 1; return own[(i + seed) % own.length] + ' ' + SITE[k].name.split(' ').pop() + (i < own.length ? '' : ' ' + (Math.floor(i / own.length) + 1)); }); called.set(seed, l); }
    return l[d] !== undefined ? l[d] : SITE[G.worldOf(seed).districts[d].kind].name;
  }
  const SITES = Object.keys(SITE);
  /**
   * Upgrades: two for each class, offered only while that class is in your crew, and some for any crew. say(n): the whole rule at rank n (I when left out); more(n): what rank II or III adds.
   * Rank I changes a rule, II and III move one number of it.
   */
  const POWER = {
    STICKY: { name: 'STICKY', cls: 'SAPPER', say: n => 'Whoever walks into somebody held is held as long, whatever holds them; a FLYTRAP ' + steps(LEVERS.STICKY_FLY) + ' longer.' + (atRank(LEVERS.STICKY, n || 1) ? ' FOAM holds ' + steps(atRank(LEVERS.STICKY, n || 1)) + ' longer.' : ''), more: n => 'FOAM holds longer by ' + gain1(LEVERS.STICKY, n, steps) },
    BONFIRE: { name: 'BONFIRE', cls: 'SAPPER', say: n => 'CAR FIRE shuts the corners beside it too, ' + steps(atRank(LEVERS.BONFIRE_LEN, n || 1)) + ' longer.', more: n => 'burns longer by ' + gain1(LEVERS.BONFIRE_LEN, n, steps) },
    LOOSE: { name: 'LOOSE BARRICADES', cls: 'GUNNER', say: n => 'Move ' + LEVERS.LOOSE + ' more roadblocks a round while they walk, ' + LEVERS.LOOSE_FAR + ' blocks at most.' + ' They go up right at them and hold whoever stands beside them ' + steps(atRank(LEVERS.LOOSE_HOLD, n || 1)) + '.', more: n => 'they hold them for ' + gain1(LEVERS.LOOSE_HOLD, n, steps) },
    DOOR: { name: 'REVOLVING DOOR', cls: 'GUNNER', say: n => 'JAM holds nobody. It turns back whoever stands there, and for ' + steps(LEVERS.DOOR) + ' whoever walks in, ' + blocksOf(atRank(LEVERS.DOOR_BACK, n || 1)) + '. Not trucks.', more: n => 'turns them back ' + gain1(LEVERS.DOOR_BACK, n, blocksOf) },
    PASS: { name: 'PASS IT ON', cls: 'HACKER', say: n => 'Every FALSE ORDERS takes others along like a STAMPEDE, trucks and commanders too.' + (atRank(LEVERS.PASS, n || 1) ? ' FALSE ORDERS: ' + blocksOf(atRank(LEVERS.PASS, n || 1)) + ' further.' : ''), more: n => 'FALSE ORDERS send them further by ' + gain1(LEVERS.PASS, n, blocksOf) },
    NIGHT: { name: 'LONG NIGHT', cls: 'HACKER', say: n => 'BLACKOUT reaches ' + LEVERS.NIGHT_REACH + ' blocks for ' + steps(LEVERS.NIGHT_LEN) + ' and nobody in it hears a commander. They lose only every ' + TH[atRank(LEVERS.NIGHT_EVERY, n || 1)] + ' step.', more: n => 'they lose every ' + TH[atRank(LEVERS.NIGHT_EVERY, n)] + ' step' },
    DOUBLE: { name: 'DOUBLE UP', cls: 'FIXER', say: n => 'Each round, ' + (atRank(LEVERS.TWINS, n || 1) > 1 ? atRank(LEVERS.TWINS, n) + ' traps' : 'one trap') + ' you place ' + (atRank(LEVERS.TWINS, n || 1) > 1 ? 'are' : 'is') + ' doubled: twice as long, as far or as slow. A JAM also covers the corners beside it.', more: n => 'doubles ' + atRank(LEVERS.TWINS, n) + ' traps a round' },
    MINUTE: { name: 'LAST MINUTE', cls: 'FIXER', say: n => 'Planning allows only ' + LEVERS.MINUTE + ' roadblocks. But any number of held pieces go up while they walk. Roadblocks go up even right at them, traps still ' + LEVERS.AHEAD + ' blocks away. ' + LEVERS.MINUTE_MORE + ' more roadblock a round, ' + atRank(LEVERS.MINUTE_TRAPS, n || 1) + ' more trap' + (atRank(LEVERS.MINUTE_TRAPS, n || 1) > 1 ? 's' : '') + ' a raid.', more: n => 'more traps a raid: ' + gain1(LEVERS.MINUTE_TRAPS, n, String) },
    WIRES: { name: 'TRIPWIRES', cls: null, say: n => 'Once a raid, wire one trap: it springs by itself on the first unit it would touch and is set again after ' + steps(atRank(LEVERS.COOL, n || 1)) + '. You cannot spring that one.', more: n => 'set again after ' + steps(atRank(LEVERS.COOL, n)) }
  };
  /** The twelve combos that have a name for the player: in the book, the count, the marks and the report. first: the order, or what they have to be doing. The rest work as well, told in ordinary words. */
  const TWELVE = {
    CRUSH: 'First hold them on that street, then the container.', GOOD: 'When the truck is about to drive down that street.', BACKFIRE: 'First let it start on the roadblock, then CAR FIRE beside it.', WIPEOUT: 'When the bike is in reach of the FOAM.',
    STAMPEDE: 'First shut the way ahead of them, then FALSE ORDERS.', BOOMERANG: 'Lay the other trap first, where they have already walked: FALSE ORDERS run them back into it. Not CAR FIRE.', PANIC: 'First BLACKOUT, then FALSE ORDERS.', MARKETDAY: 'First the MARKET roadblock at a corner the trap reaches, then the trap.',
    SPILL: 'When the bike is ' + LEVERS.SOON + ' blocks from that street or less.', WILDFIRE: 'First FOAM, then CAR FIRE beside it.', BUSY: 'While the scout cuts one trap, spring another beside it.', MUTINY: 'First BLACKOUT on the commander, then FALSE ORDERS on its corner.'
  };
  const NAMED = Object.keys(TWELVE), isNamed = k => TWELVE[k] !== undefined;
  /** The table of combos, in the order they are looked at. */
  const COMBO = LEVERS.COMBO, COMBOS = Object.keys(COMBO), FAMILY = LEVERS.FAMILY, FAMILIES = Object.keys(FAMILY);
  /** The number of a combo at rank n of its family (0: without it). w: n steps or blocks, r blocks round, x times, b a second one. */
  const numAt = (k, w, n) => COMBO[k][w] ? COMBO[k][w][n] : w === 'x' ? 1 : 0, num = (s, k, w) => s.off === k ? w === 'x' ? 1 : 0 : numAt(k, w, rank(s, COMBO[k].fam));
  /** For the bots: s.off is one combo that does not exist; s.blind one that whoever looks ahead does not reckon with. */
  const barred = (s, k) => s.off === k;
  /** The line of a combo at rank n of its family. */
  const comboLine = (k, n) => { const v = { n: steps(numAt(k, 'n', n)), b: blocksOf(numAt(k, 'n', n)), r: blocksOf(numAt(k, 'r', n)), x: times(numAt(k, 'x', n)), c: numAt(k, 'n', n) === 1 ? 'one street' : numAt(k, 'n', n) + ' streets', e: '' + numAt(k, 'n', n), q: '' + LEVERS.CRUSHED, m: LEVERS.THROW + ' blocks (a bike ' + LEVERS.THROW_BIKE + ')' }, zero = w => w === 'x' ? numAt(k, 'x', n) < 2 : !numAt(k, w === 'r' ? 'r' : 'n', n); return COMBO[k].say.replace(/\[([^\]]*)\]/g, (_, q) => /\{(\w)\}/.test(q) && zero(/\{(\w)\}/.exec(q)[1]) ? '' : q).replace(/\{(\w)\}/g, (_, w) => v[w]); };
  const cap1 = x => x.replace(/^./, q => q.toUpperCase());
  const people = n => n + (n === 1 ? ' unit' : ' units');
  /** What a combo can do; the tale of each for the report, from what was noted: {us, len, corners}. */
  const EFFECT = {
    OUT: c => people(c.us.length) + ' out', WALL: c => (c.len > 1 ? c.len + ' streets are' : 'the wreck is') + ' a wall now', STUCK: c => people(c.us.length) + ' stuck ' + steps(c.len), DRIVE: c => 'the truck is yours' + (c.us.length > 1 ? ', ' + people(c.us.length - 1) + ' rammed' : ''), BACK: c => people(c.us.length) + ' back ' + c.len,
    WIDER: c => people(c.us.length) + ' more ' + (c.back ? 'back ' : 'held ') + c.len, AGAIN: c => 'the ' + TRAP[c.trap].name + ' caught ' + people(c.us.length) + ' and stays ready', SHUT: c => 'shut for ' + steps(c.len), LONGER: c => c.us.length && !c.bridge ? people(c.us.length) + ' held ' + c.len : 'up for ' + steps(c.len), PLUG: c => 'nobody gets past the truck for ' + steps(c.len),
    STICK: c => people(c.us.length) + ' stuck to them ' + steps(c.len), SPREAD: c => c.corners + ' corners burn for ' + steps(c.len) + (c.us.length ? ', ' + people(c.us.length) + ' in it' : ''), TURN: c => people(c.us.length) + ' back again ' + c.len, MUTE: c => 'nobody hears the commander', JOIN: c => c.corners + ' corners dark for ' + steps(c.len), BURN: c => c.len + ' more evidence a step for ' + steps(c.up)
  };
  const EFFECTS = Object.keys(EFFECT);
  /** The named combos a family makes stronger, in words. */
  const famNames = f => NAMED.filter(k => COMBO[k].fam === f).map(k => COMBO[k].name).join(', ').replace(/, ([^,]*)$/, ' and $1');
  FAMILIES.forEach(k => { const f = FAMILY[k], l = famNames(k), what = l ? 'Combos with ' + f.piece + ' (' + l + ')' : 'What ' + f.piece + ' does together with another BLACKOUT, a commander or a GRIDLOCK', be = l ? ' are ' : ' is '; POWER[k] = { name: f.name, cls: null, family: true, needs: f.needs ? [f.needs] : null, two: f.two, say: n => what + be + ['', 'about twice as strong.', 'more than twice as strong.', 'more than twice as strong, and the first in a raid gives its piece back.'][n || 1] + (k === 'LIFT' ? ' ' + (LEVERS.LIFT_DROPS === 1 ? 'One more container' : LEVERS.LIFT_DROPS + ' more containers') + ' a raid over the streets.' : f.gives ? ' You bring one more' + (Array.isArray(f.gives) ? ', FOAM if you have any.' : '.') : ''), more: n => n === 2 ? 'they last longer or reach further still' : 'the first in a raid gives its piece back' }; });
  /** What a lever is at rank n and what it was at the one before, in words: 5 blocks, not 3. */
  function gain1(list, n, word) { const was = atRank(list, n - 1); return word(atRank(list, n)) + (was ? ', not ' + was : ''); }
  /** What a card for upgrade k shows when you would then have rank n: at I the rule, later only what the rank adds. */
  const cardOf = (k, n) => n > 1 ? ROMAN[n] + ': ' + POWER[k].more(n) + '.' : POWER[k].say(1);
  // by what each saves alone (node bal.js upgrades): the hard raid's netrun carries the better one
  const WORTH = ['LIFT', 'WIRES', 'BONFIRE', 'NIGHT', 'TALK', 'GLUE', 'LOOSE', 'DOUBLE', 'STICKY', 'DOOR', 'PASS', 'GAS', 'ROADS', 'LIGHTS', 'MINUTE'];
  /** Lasting works: what you leave in the streets between raids. on: what you click. */
  const WORK = {
    DEAD: { name: 'DEAD END', on: 'street', say: () => 'A street inside your ground and the nearest one beside it are walled up for good, for trucks too.' },
    STEEL: { name: 'STEEL GATE', on: 'street', say: () => 'A street over your border and the one nearest to it start every raid shut. You may open it ' + times(LEVERS.GATE_OPENS) + ' and shut it ' + times(LEVERS.GATE_SHUTS) + (LEVERS.GATE_ROUND ? ' a round.' : ' a raid.') + ' You may shut it right at them. A truck breaks it open in ' + steps(LEVERS.STEEL) + '.' },
    ONEWAY: { name: 'ONE WAY', on: 'street', say: () => 'Up to ' + LEVERS.ONE_RUN + ' streets in a row can no longer be walked in the direction away from the end you click.' },
    RUBBLE: { name: 'RUBBLE', on: 'corner', say: () => 'Every street at a corner takes everybody ' + steps(LEVERS.RUBBLE) + ' longer.' },
    GRID: { name: 'GRIDLOCK', on: 'corner', say: () => 'A corner and those beside it, ' + G.LEVERS.GRID + ' at most: everyone takes ' + steps(G.LEVERS.GRID_SLOW) + ' longer on each. Their way does not take that into account.' }
  };
  const WORKS = Object.keys(WORK);
  /** What a ROADBLOCK FOR GOOD leaves: stands like a work, but is never on offer. */
  WORK.WRECK = { name: 'WRECK', on: 'street', say: () => 'The wreck of a truck shuts this street for good.' };
  const POWERS = Object.keys(POWER);
  /** Whether this roster can use an upgrade: it has the class, or brings a piece of the family. */
  const useful = (k, crew) => (!POWER[k].cls || crew.some(q => q.kind === POWER[k].cls)) && (!POWER[k].needs || POWER[k].needs.every(l => l.some(t => kindsOf(crew).includes(t))));

  /** Who comes, in marching order, with the round each joins in: by raid, kind of raid and seed only, never by what you bring. A HARD raid is the normal one with HARD_EXTRA specials more. */
  function drawColumn(seed, raid, hard, last) {
    const r = rng(seed * 61 + raid * 17 + 5), list = [], two = deal(['TRUCK', 'BIKE'], 2, r), late = last ? LEVERS.LAST.LATE : LEVERS.LATE[raid], extra = last ? LEVERS.LAST.EXTRA : LEVERS.EXTRA[raid]; if (raid === 0) list.push([two[0], 1]); if (raid === 1) list.push([two[0], 0], [two[1], 1 + Math.floor(r() * 2)]);
    if (raid >= 2) { deal(SPECIAL, 3, r).forEach((k, i) => list.push([k, raid === 2 ? i : Math.max(0, i - 1)])); if (raid === 3) list.push([deal(SPECIAL, 1, r)[0], 2]); } const more = (n, q) => { for (let i = 0; i < n; i++) list.push([deal(['TRUCK', 'BIKE'], 1, q)[0], 1 + i % 2]); }; more(extra, rng(seed * 71 + 13)); if (hard && !last) { const n = LEVERS.HARD_EXTRA[raid], q = rng(seed * 67 + 9); if (raid === 1 && n) list.push(['COMMANDER', 1]); more(raid === 1 ? n - 1 : n, q); }
    const of = k => list.filter(x => x[0] === k), foot = Array.from({ length: last ? LEVERS.LAST.TROOPERS : LEVERS.TROOPERS[raid] }, () => ['TROOPER', 0]), group = k => Array.from({ length: last ? late[k - 1][0] + Math.floor(r() * (late[k - 1][1] - late[k - 1][0] + 1)) : late[k - 1] }, () => ['TROOPER', k]);
    { const w = GROW.WAVE, q = rng(seed * 89 + 3); for (let k = 0; k < 3; k++) for (let i = 0; i < w.TROOPERS[raid]; i++) foot.push(['TROOPER', k]); more(w.SPECIALS[raid], q); }
    return [['SCOUT', 0]].concat(foot.slice(0, 1), of('TRUCK'), foot.slice(1, 2), of('COMMANDER'), foot.slice(2), group(1), group(2), of('BIKE'));
  }

  // ---- the streets round one raid ----
  /** The part of the city this raid plays on, with its own corner numbers: what fits the screen round the way, SLACK extra blocks at most. zone and lane: whose each corner and street is. */
  function readMap(d) {
    const W = G.worksOf(d.lasting), shut = new Set(d.works), g = G.groundOf(G.worldOf(d.world), d.held, d.open), old = d.corners, ix = new Map(old.map((n, i) => [n, i])), nodes = old.map((n, i) => ({ i, id: 'C' + i, x: CITY.nodes[n][0], y: CITY.nodes[n][1], tunnel: -1, city: n })), edges = [];
    CITY.edges.forEach(e => { if (ix.has(e.a) && ix.has(e.b)) edges.push({ i: edges.length, a: ix.get(e.a), b: ix.get(e.b), kind: W.dead.has(e.i) ? 'dead' : shut.has(e.i) ? 'works' : e.kind, mark: e.mark, via: e.via, city: e.i }); }); const of = new Map(edges.map(e => [e.city, e.i])), list = l => [...l].filter(e => of.has(e)).map(e => of.get(e)).sort((a, b) => a - b), entry = ix.get(d.from), one = new Map(); W.one.forEach((n, e) => { if (of.has(e)) one.set(of.get(e), ix.get(n)); });
    return build(nodes, edges, { entry, exit: ix.get(d.site), goals: d.goals ? d.goals.slice(0, -1).map(n => ix.get(n)) : null, aims: d.goals ? d.aims.map(n => n === d.site ? undefined : ix.get(n)) : null, pair: d.pair || null, lead: [entry], joins: d.joins.map(n => ix.get(n)), lines: d.lines, way: d.way, house: d.house, zone: old.map(n => g.corners[n]), lane: edges.map(e => g.streets[e.city]), gates: d.gates.map(e => of.get(e)).filter(e => e !== undefined), steel: new Set(list(W.steel)), slow: new Set(list(W.slow)), one, jam: new Set([...W.jam].filter(n => ix.has(n)).map(n => ix.get(n)).filter(n => old[n] !== d.site && !(d.goals && d.goals.includes(old[n]))).sort((a, b) => a - b)), leaves: d.lasting.filter(q => q.kind === 'STEEL').map(q => list(q.all || [q.e])).filter(l => l.length) });
  }
  /** Finishes a map from its corners and streets: tunnels, street features and the blocks to the site. The tests build small ones with it. */
  function build(nodes, edges, o) {
    const adj = links(nodes.length, edges), runs = kind => {
      const seen = new Set(), out = []; // connected runs of one kind of street: a tunnel
      edges.forEach(e0 => { if (e0.kind !== kind || seen.has(e0.i)) return; const es = [], ns = new Set(), todo = [e0]; seen.add(e0.i); while (todo.length) { const e = todo.pop(); es.push(e.i); [e.a, e.b].forEach(n => { ns.add(n); adj[n].forEach(l => { if (edges[l.e].kind === kind && !seen.has(l.e)) { seen.add(l.e); todo.push(edges[l.e]); } }); }); } out.push({ edges: es.sort((x, y) => x - y), nodes: [...ns].sort((x, y) => x - y) }); }); return out;
    };
    const tunnels = runs('tunnel'); tunnels.forEach((t, i) => t.nodes.forEach(n => { nodes[n].tunnel = i; })); const features = []; edges.forEach(e => { if (e.kind === 'bridge' || e.kind === 'overpass') features.push({ i: features.length, type: e.kind === 'bridge' ? 'BRIDGE' : 'OVERPASS', edges: [e.i] }); });
    const hops = new Map(), hop = n => { let h = hops.get(n); if (!h) { h = far(adj, n); hops.set(n, h); } return h; };
    const m = Object.assign({ nodes, edges, adj, tunnels, features, rest: far(adj, o.exit), memo: new Map(), fields: new Map(), costs: {}, hop, zone: nodes.map(() => YOURS), lane: edges.map(() => YOURS), gates: [], steel: new Set(), slow: new Set(), one: new Map(), jam: new Set(), leaves: [] }, o); m.odd = m.steel.size + m.slow.size + m.one.size > 0; return m;
  }
  const made = new Map(); let lastS = null, lastM = null;
  function mapFor(d) { if (d.map) return d.map; const k = JSON.stringify(d); let m = made.get(k); if (!m) { if (made.size > 40) made.clear(); m = readMap(d); made.set(k, m); } return m; }
  const mapOf = s => { if (s.streets !== lastS) { lastM = mapFor(s.streets); lastS = s.streets; } return lastM; };
  // ---- the places of the last raid: two sites and the HQ, each with streets of its own ----
  /** Where unit u is going: its corner, and the blocks to it from every corner. u.to: a site of the last raid; without it, the site of the raid or your HQ (m.exit). */
  const goalOf = (m, u) => u.to === undefined ? m.exit : u.to, restOf = (m, u) => u.to === undefined ? m.rest : m.hop(u.to);
  /** The sites of the last raid that still stand; none in other raids. How many places burn: they and the HQ, or the one site. */
  const standing = s => s.goals ? s.goals.filter(g => !g.fell) : [], placesUp = s => 1 + (s.goals ? standing(s).length : 0);
  /** Whether corner n is a site or the HQ of this raid. */
  const isPlace = (m, n) => n === m.exit || !!m.goals && m.goals.includes(n);
  /** The place whose streets corner n belongs to: the nearest by blocks of those that stand: 0, 1 (sites) or, last, the HQ. */
  function placeAt(s, n) { const m = mapOf(s); let b = s.goals.length, v = m.rest[n]; s.goals.forEach((g, i) => { if (g.fell) return; const h = m.hop(g.n)[n]; if (h < v || h === v && b === s.goals.length) { v = h; b = i; } }); return b; }
  /** The places street e belongs to: those of its two ends. */
  const placesAt = (s, e) => { const q = mapOf(s).edges[e], a = placeAt(s, q.a), b = placeAt(s, q.b); return a === b ? [a] : [a, b]; };
  /** The place that i counts as now: a fallen site's people are at the HQ. */
  const now8 = (s, i) => i < s.goals.length && s.goals[i].fell ? s.goals.length : i;
  /** The place operative q is at now, or -1 when away at a post off this map. */
  const placeOf = (s, q) => { const d = s.at[q.sign]; if (d === undefined) return -1; const i = s.goals.findIndex(g => g.d === d); return i >= 0 ? now8(s, i) : d === s.places[s.goals.length].d ? s.goals.length : -1; };
  /** Those of this class whose ability works in the streets of these places; all of them without places. */
  const onDuty = (s, kind, places) => s.crew.filter(q => q.kind === kind && (p => p >= 0 && (!places || places.includes(p)))(placeOf(s, q)));
  /** The name of place i: the HQ or the kind of site. */
  const placeName = (s, i) => i >= s.goals.length ? 'HQ' : siteName(s.world, s.goals[i].d);
  /** Who covers place i now, by call sign. */
  const coverOf = (s, i) => s.crew.filter(q => placeOf(s, q) === i).map(q => q.sign);
  /** Traps of a kind nobody's streets bind: what upgrades add. */
  const spare = (s, k) => s.own ? s.kit[k] - s.own.reduce((v, o) => v + o[k], 0) : s.kit[k];
  /** How many traps of a kind are left for corner n: in the last raid those of whoever covers it, and the spare ones. */
  const kitIn = (s, p, k) => s.own ? spare(s, k) + s.own.reduce((v, o, i) => v + (now8(s, i) === p ? o[k] : 0), 0) : s.kit[k], kitAt = (s, n, k) => s.own ? kitIn(s, placeAt(s, n), k) : s.kit[k];
  /** The corners something on corner n reaches; a tunnel is covered whole. */
  function area(m, n, r) { const N = m.nodes[n]; if (N.tunnel >= 0) return m.tunnels[N.tunnel].nodes; if (!r) return [n]; const o = [n]; let at = 0; for (let k = 0; k < r; k++) { const end = o.length; for (; at < end; at++) m.adj[o[at]].forEach(l => { if (!o.includes(l.to)) o.push(l.to); }); } return o.sort((a, b) => a - b); }
  // ---- raid lines: what somebody's signature and majors do in a raid, only round their post (growth.js says what each is) ----
  const LN = GROW.LINE;
  /** The corners where the lines of somebody posted at district d work: those of the district, and the DMZ beside it. One byte a corner. */
  function areaOf(s, d) {
    const m = mapOf(s); if (!m.areas) m.areas = {}; if (m.areas[d]) return m.areas[d]; const lots = new Set(G.worldOf(s.world).districts[d].lots), edge = new Set(); lots.forEach(k => LOTS[k].corners.forEach(n => edge.add(n))); const near = far(CITY.adj, [...edge], null, G.LEVERS.DMZ + 1), beside = G.lotsAt.map(l => l.some(k => LOTS[k].corners.some(n => near[n] <= G.LEVERS.DMZ))); // a block of the DMZ is one that touches your ground
    m.areaD = m.areaD || {}; m.areaD[d] = Int16Array.from(m.nodes, q => m.zone[q.i] === YOURS ? 0 : near[q.city]); // how far each corner is from the post, for where two areas meet
    return m.areas[d] = Uint8Array.from(m.nodes, q => m.zone[q.i] === YOURS ? G.lotsAt[q.city].some(k => lots.has(k)) ? 1 : 0 : m.zone[q.i] === DMZ && beside[q.city] ? 1 : 0);
  }
  /** The district where somebody's lines work now: their post, and the HQ once the place they held in the last raid has fallen; undefined without a post. */
  const postOf = (s, q) => { const d = s.at[q.sign]; return d !== undefined && s.goals && s.goals.some(g => g.d === d && g.fell) ? s.places[s.goals.length].d : d; };
  /**
   * Puts together where each talent works, from who is posted where: {talent: corners}. Without talents nothing at all.
   * Where the areas of two people meet whose signatures change the same kind of trap differently, the nearer post decides, then the name (J2.12).
   */
  function relines(s) {
    if (!s.talents) return; const o = {}, key = [], few = {}, L8 = GROW.LINES_OF, here = s.crew.map(q => ({ q, d: postOf(s, q) })).filter(x => x.d !== undefined), ids = q => [...new Set(s.talents[q.sign] || [])], big = q => ids(q).find(k => L8[k] && L8[k].sig && L8[k].at === 'area'); let any = here.length > 0 || GROW.TALENT_REACH === 'own';
    here.forEach(({ q, d }) => (s.talents[q.sign] || []).forEach(id => { const k = GROW.MINOR_RAID[id], a = k && areaOf(s, d); if (!k) return; few[k] = few[k] ? few[k].map((v, i) => v + a[i]) : a; if (k === 'TRUCK') key.push(id + d); }));
    here.forEach(({ q, d }) => ids(q).forEach(id => {
      const w = L8[id]; if (!w || w.at !== 'area') return; let a = areaOf(s, d); const mine = mapOf(s).areaD[d], rivals = !w.sig ? NONE : here.filter(x => x.q !== q && (k => k && k !== id && L8[k].kind === w.kind)(big(x.q))).map(x => ({ a: areaOf(s, x.d), far: mapOf(s).areaD[x.d], sign: x.q.sign }));
      if (rivals.length) a = a.map((v, i) => v && !rivals.some(x => x.a[i] && (x.far[i] < mine[i] || x.far[i] === mine[i] && x.sign < q.sign)) ? 1 : 0); o[id] = o[id] ? o[id].map((v, i) => v | a[i]) : a;
    })); s.lines = any ? o : null; s.small = few; s.lk = key.sort().join();
  }
  /** Whether talent id changes trap t, {kind, n, who}: by where it stands, or, with TALENT_REACH 'own', by who brought it. */
  const tal = (s, id, t) => { if (!s.lines) return false; if (GROW.TALENT_REACH !== 'own') return lineAt(s, id, t.n); const w = t.who || (q => q && q.who)(s.bag.find(q => q.kind === t.kind)); return !!w && s.crew.some(q => q.sign === w) && (s.talents[w] || []).includes(id); };
  /** The talents that change trap t, in the order of the table. */
  const talsOf = (s, t) => { if (!s.lines) return NONE; const L8 = GROW.LINES_OF, copy8 = (q => !!q && q.kind === 'FIXER')(s.crew.find(q => q.sign === t.who)); return Object.keys(L8).filter(id => L8[id].kind && (L8[id].kind === t.kind || L8[id].kind === 'ANY' || L8[id].kind === 'COPY' && copy8 || id === 'RESON' && t.kind === 'FIRE') && tal(s, id, t)); };
  /** Whether the person called who has talent id. */
  const owns = (s, who, id) => !!s.talents && (s.talents[who] || []).includes(id);
  /** Whether anybody who is still there has this line of the whole cell. */
  const cellLine = (s, id) => !!s.talents && s.crew.some(q => (s.talents[q.sign] || []).includes(id));
  /** What minors add at corner n, or on street e (the end where they add more): several of a kind add up. k: JAM, FOAM, FIRE, DARK, TRUCK or DMZ. */
  const smallAt = (s, k, n) => s.small[k] ? GROW.SMALL[k].n * s.small[k][n] : 0, smallOn = (s, k, e) => { if (!s.small[k]) return 0; const q = mapOf(s).edges[e]; return Math.max(smallAt(s, k, q.a), smallAt(s, k, q.b)); };
  /** Notes that a raid line has just done something, where it did, for the page: {id: the line, or a kind of small effect, who, say, step, n: corner or e: street}. Never in a look ahead. */
  function works(s, id, at, say) {
    if (!s.combo || !s.talents) return; const ends = at.n !== undefined ? [at.n] : (q => [q.a, q.b])(mapOf(s).edges[at.e]), has = q => (s.talents[q.sign] || []).some(k => k === id || GROW.MINOR_RAID[k] === id), q = s.crew.find(x => has(x) && (d => d !== undefined && ends.some(n => areaOf(s, d)[n]))(postOf(s, x))) || s.crew.find(has);
    s.works = s.works.concat(Object.assign({ id, who: q ? q.sign : '', say: say || '', step: s.steps }, at));
  }
  /** What lines do to a trap that goes off now, c: whom it catches. */
  function worked(s, t, c) {
    if (!s.combo || !s.lines) return; const few = smallAt(s, t.kind, t.n); talsOf(s, t).forEach(id => { if (!['QUICK', 'EXEC', 'OVERRIDE', 'TRANSF', 'REFIT', 'FORT', 'OVERSEER'].includes(id)) works(s, id, { n: t.n }, GROW.LINES_OF[id].name); }); if (few) works(s, t.kind, { n: t.n }, '+' + few);

  }
  /** Lines that make a truck take longer for the roadblock on street e. */
  const slowTruck = (s, e) => { if (!s.combo || !s.lk || mapOf(s).steel.has(e)) return; const v = smallOn(s, 'TRUCK', e); if (v) works(s, 'TRUCK', { e }, '+' + v); };
  /** Pieces more that may go in the DMZ at corner n, or on street e: minors. */
  const ghostsAt = (s, n) => smallAt(s, 'DMZ', n), ghostsOn = (s, e) => smallOn(s, 'DMZ', e);
  /** Whether line id works at corner n, or on street e, one end of which is enough. */
  const lineAt = (s, id, n) => !!s.lines && !!s.lines[id] && s.lines[id][n] === 1, lineOn = (s, id, e) => { if (!s.lines || !s.lines[id]) return false; const q = mapOf(s).edges[e], a = s.lines[id]; return a[q.a] === 1 || a[q.b] === 1; };
  /** The pieces that lines add, [{id, what: WALL or a kind of trap or ANY, who}]: they go only where their owner is. */
  function giftsOf(s) {
    const l = []; if (s.talents) s.crew.forEach(q => { if (s.at[q.sign] === undefined) return; [...new Set(s.talents[q.sign] || [])].forEach(id => { const w = GROW.LINES_OF[id] && GROW.LINES_OF[id].gift; if (!w) return; const have = kindsOf(s.crew), what = w === 'COPY' ? deal(have.length ? have : ['JAM'], 1, rng(s.seed * 83 + SIGNS.indexOf(q.sign)))[0] : w; for (let i = 0; i < (LN[id + '_GIFT'] || LN[id]); i++) l.push({ id, what, who: q.sign }); }); }); return l;
  }
  const inArea = (s, who, n) => { const q = s.crew.find(x => x.sign === who), d = q && postOf(s, q); return d !== undefined && !!q && areaOf(s, d)[n] === 1; };
  /** The number of a given piece that can go there, or -1: a roadblock on street e, a trap of this kind on corner n. */
  const giftWall = (s, e) => !s.gifts.length ? -1 : s.gifts.findIndex(g => g.what === 'WALL' && (q => inArea(s, g.who, q.a) || inArea(s, g.who, q.b))(mapOf(s).edges[e])), giftTrap = (s, n, kind) => { if (!s.gifts.length) return -1; const i = s.gifts.findIndex(g => g.what === kind && inArea(s, g.who, n)); return i >= 0 ? i : s.gifts.findIndex(g => g.what === 'ANY' && kindsOf(s.crew).includes(kind) && inArea(s, g.who, n)); };
  const walls8 = s => s.gifts.filter(g => g.what === 'WALL').length, traps8 = s => s.gifts.length - walls8(s);
  /** Every line that works in this raid now: [{who, kind, id, name, say, d: the district, on: false without a post or for one that works everywhere}], in the order of the crew. */
  const linesNow = s => [].concat(...s.crew.map(q => [].concat([...new Set(s.talents && s.talents[q.sign] || [])].filter(id => GROW.LINES_OF[id] && id !== 'CROSS').map(id => { const w = GROW.LINES_OF[id], d = postOf(s, q); return { who: q.sign, kind: q.kind, id, name: w.name, say: w.say, d, cell: w.at === 'cell', on: w.at === 'cell' || w.at === 'post' ? w.at === 'cell' || (s.goals ? d !== undefined : s.who === q.sign || !s.who && d === s.places[0].d) : d !== undefined }; }), smallNow(s, q))));
  /** The small effects of somebody's minors in a raid, one for each kind, added up: as in linesNow, with n. */
  const smallNow = (s, q) => { const n = {}, d = postOf(s, q); (s.talents && s.talents[q.sign] || []).forEach(id => { const k = GROW.MINOR_RAID[id]; if (k) n[k] = (n[k] || 0) + GROW.SMALL[k].n; }); return Object.keys(GROW.SMALL).filter(k => n[k]).map(k => ({ who: q.sign, kind: q.kind, id: k, small: true, n: n[k], name: GROW.SMALL[k].name + ' +' + n[k], say: GROW.SMALL[k].say(n[k]), d, cell: false, on: d !== undefined })); };
  /** How many corners of the way they would take now lie where lines of somebody posted at district d work. */
  const wayIn = (s, d) => { const a = areaOf(s, d); return route(s, leadOf(mapOf(s))).filter(n => a[n]).length; };
  /** The round a corner lies in by its distance to the site: 0 to 2. */
  const roundOf = (m, n) => { let k = 0; while (k < m.lines.length && m.rest[n] <= m.lines[k]) k++; return k; };

  // ---- a raid ----
  /**
   * raid: 0 to 3; hard: a HARD raid; power: your upgrades; gone: cards already burned; world, held, open: whose ground it is; target: the raided district; base: where they start, when that was drawn before;
   * crew: your roster; locks: who is fixed at a site for this raid, {call sign: district} (J2.6); who: the one who holds the site, when that is settled; standing: what still stands from earlier raids, in city numbers; hq: what your HQ has left;
   * sites: {kind: how many}, else counted from the ground you hold. It opens with who holds the site. No cards in the first raid.
   */
  function newRaid(seed, opts) {
    const o = Object.assign({ raid: 0, hard: false, power: [], gone: [], world: Math.floor(seed / 10) || 1, crew: ONE_EACH, open: [], lasting: [], standing: { blocks: [], traps: [] }, hq: LEVERS.HQ }, opts), r = rng(seed * 43 + 3), L = LEVERS, world = G.worldOf(o.world), held = o.held || world.start, target = o.target === undefined ? G.drawSite(world, held, seed) : o.target;
    const sites = o.sites || {}, pair = o.base && o.base.last ? o.base.pair : null, streets = G.drawStreets(world, held, o.open, o.base || G.drawBase(world, held, o.open, seed, target, { lasting: o.lasting }), o.lasting); if (!streets) throw new Error('nobody gets through: seed ' + seed);
    const s = {
      seed, world: o.world, talents: o.talents && Object.values(o.talents).some(l => l.length) ? o.talents : null, lines: null, small: {}, works: [], lk: '', gifts: [], foamed: false, chained: -1, early: !!o.early, more: o.more || 0,
      raid: o.raid, hard: !!o.hard, hq: o.hq, power: o.power.slice(), sites, streets, crew: o.crew.slice(), packs: packs(o.crew, seed, o.raid), who: null, skill: null,
      // places: where somebody can be posted, the site under attack first: [{d: district, kind, must}]; at: {call sign: district}; given: the sites were given with the raid, no posts
      places: o.sites && !pair ? [] : (pair ? pair.concat(world.home) : [target]).map(d => ({ d, kind: world.districts[d].kind || null, must: true })).concat(held.filter(d => d !== target && !(pair && pair.includes(d))).map(d => ({ d, kind: world.districts[d].kind }))), at: {}, given: !!o.sites && !pair,
      // the last raid: goals: its sites [{n: corner, d: district, kind, fell: the step it fell, or 0}]; own: each place's own traps, bricks: roadblocks a SAPPER adds in their streets only, by place; asks: places that have fallen where somebody may stay behind [{i, who, lost: their traps not laid}]; left: who did [{sign, kind, i}]; mended, gunned: the FIXERS and GUNNERS (this round) who have used their ability
      // bag: whose the traps in hand are: [{kind, who: call sign, from: their place in the last raid}]; what upgrades add is nobody's and not in it
      goals: null, locks: {}, asks: [], left: [], own: null, bag: [], bricks: [], brickAt: {}, giftAt: {}, mended: [], gunned: [],
      // bought (J2.13): what was bought for this raid {blocks, traps: [kinds]}; spare, spareT: how much of that is still in hand (it is used after everything else); hired: streets where a bought roadblock stands. Bought traps have buy. Nothing of it is there for the next raid
      bought: o.bought || null, spare: 0, spareT: {}, hired: [],
      round: 0, phase: 'crew', ev: 0, start: 0, steps: 0, t: 0, due: [L.CLOCK[0], FAR], marks: [], units: [], blocks: [], traps: [], stock: { blocks: 0, traps: 0 }, kit: {}, placed: { blocks: [], traps: [] }, outside: 0, live: { block: false, trap: false },
      used: [], shut: [], drops: 1, dropped: 0, closedN: {}, closedE: {}, dark: [], doors: [], fires: [], fuses: [], foams: [], jams: [], sticky: [], tails: [], wrecks: [], load: 0, off: null, blind: null, wrong: null, springs: 0, did: [], paid: [], fired: [], wave: 0, rearmed: false, wires: o.power.includes('WIRES') ? 1 : 0, yard: 0, gates: [], twin: 0, rewire: 0, moved: 0, radio: 0, market: 0, thrown: [], cards: [], combo: [], gone: o.gone.slice(), sacrificed: false, burnt8: 0, fast: 0, could: false, seen: {}, ghost: false, safe: false, result: null, undo: [], acts: []
    };
    if (o.raid) s.cards = deal(Object.keys(CARDS).filter(k => !s.gone.includes(k)), 3 + (o.dealt || 0), r); const count = {}, col = drawColumn(seed, o.raid, o.hard, !!pair), m = mapOf(s), lead = m.lead, q = rng(seed * 31 + 1); if (pair) { s.goals = pair.map((d, i) => ({ n: m.goals[i], d, kind: world.districts[d].kind, fell: 0 })); s.due = [L.LAST.CLOCK[0], FAR]; } let g = 0, first = true;
    col.forEach((c, i) => {
      count[c[0]] = (count[c[0]] || 0) + 1; const u = { id: i, kind: c[0], no: col.filter(x => x[0] === c[0]).length > 1 ? count[c[0]] : 0, from: c[1], door: c[1] ? m.joins[c[1] - 1] : m.entry, out: false, n: -1, wait: 0, hold: 0, by: '', herd: false, lone: false, run: 0, ram: 0, turned: false, got: [], ran: [], back: 0, jam: 0, turn: 0, wave: 0, trail: null, smash: null, cut: 0, over: -1, span: 0, aim: null, to: m.aims ? m.aims[c[1]] : undefined };
      if (!c[1]) { if (!first) g += L.GAP[Math.floor(q() * L.GAP.length)]; first = false; const at = lead.length - 1 - g; if (at >= 0) { u.n = lead[at]; for (let k = 0; k <= at; k++) u.trail = { n: lead[k], p: u.trail }; } else u.wait = -at; } s.units.push(u);
    });
    s.ev = s.start = evidence(s);
    // your lasting works: gates of steel, shut at first
    s.blocks = [...m.steel]; s.gates = m.leaves.map(es => ({ es, open: false, opens: L.GATE_OPENS, shuts: L.GATE_SHUTS }));
    // what stands from earlier raids, as long as it leaves them a way through
    o.standing.blocks.forEach(e => { const k = m.edges.findIndex(x => x.city === e); if (k >= 0 && !noBlock(s, k)) s.blocks = s.blocks.concat(k).sort((a, b) => a - b); }); o.standing.traps.forEach(x => { const n = m.nodes.findIndex(y => y.city === x.n); if (n >= 0 && !isPlace(m, n) && ahead(s, n)) s.traps = s.traps.concat(Object.assign({ n, kind: x.kind, found: false, cool: 0 }, x.twin ? { twin: true } : {}, x.who ? { who: x.who } : {})).sort(byCorner); });
    s.old = { blocks: s.blocks.slice(), traps: s.traps.map(t => t.n), since: o.standing.since || {} };
    // J2.6: whoever is locked at a site stands there from the start and stays there
    if (o.locks) s.crew.forEach(q => { const d = o.locks[q.sign]; if (d !== undefined && s.places.some(p => p.d === d) && !staffed(s, d)) { s.locks[q.sign] = d; s.at[q.sign] = d; } });
    outfit(s); if (o.who) guard(s, o.who); else if (Object.keys(s.locks).length) fill(s); else if (!s.crew.length) s.phase = 'plan'; /* nobody left to hold it */ return s;
  }
  /** What the raid begins with, from who is where: the traps and roadblocks of the packs, what upgrades add, the sites that are staffed. Done again whenever a post changes, before anything is placed. */
  function outfit(s) {
    const L = LEVERS, add = k => { s.kit[k]++; s.stock.traps++; }; s.kit = {}; KINDS.forEach(k => { s.kit[k] = 0; }); s.stock = { blocks: 0, traps: 0 }; s.skill = null; relines(s); s.gifts = giftsOf(s); if (!s.given) { s.sites = {}; s.sites = staffedSites(s); }
    const last = s.goals && s.goals.length; if (last) { s.own = Array.from({ length: last + 1 }, () => Object.fromEntries(KINDS.map(k => [k, 0]))); s.bricks = s.own.map(() => 0); s.brickAt = {}; s.mended = []; }
    s.bag = []; s.packs.forEach(p => { const i = last ? placeOf(s, p) : 0; if (i >= 0 || s.phase === 'crew') { p.traps.forEach(k => { add(k); s.bag.push(Object.assign({ kind: k, who: p.sign }, last && i >= 0 ? { from: i } : {})); if (last && i >= 0) s.own[i][k]++; }); s.stock.blocks += p.blocks; } }); FAMILIES.forEach(k => { const g = FAMILY[k].gives; if (g && rank(s, k)) add(givenBy(s, k)); }); if (late1(s)) { const have = kindsOf(s.crew), l = have.length ? have : ['JAM']; deal(l.concat(l, l), atRank(L.MINUTE_TRAPS, rank(s, 'MINUTE')), rng(s.seed * 47 + 5)).forEach(add); }
    s.drops = 1 + (rank(s, 'LIFT') ? L.LIFT_DROPS : 0); s.yard = L.FREIGHT * (s.sites.FREIGHT || 0); s.radio = 0; s.spare = 0; s.spareT = {}; s.hired = []; supply(s); if (s.bought) { s.bought.traps.forEach(k => { add(k); s.spareT[k] = (s.spareT[k] || 0) + 1; }); s.spare = s.bought.blocks; s.stock.blocks += s.spare; } const q = s.who && s.crew.find(x => x.sign === s.who); if (last) s.crew.forEach(x => { const i = placeOf(s, x); if (i >= 0 && x.kind === 'HACKER') { add('ORDERS'); s.bag.push({ kind: 'ORDERS', who: x.sign, from: i }); s.own[i].ORDERS++; } }); else if (q) { s.skill = q.kind; if (q.kind === 'SAPPER') s.stock.blocks += L.HOLDER_BLOCKS; if (q.kind === 'HACKER') { add('ORDERS'); s.bag.push({ kind: 'ORDERS', who: q.sign }); } }
  }
  /** What the sites with somebody there bring now: {kind: how many}, SITE_MOST at most. A site that has fallen brings nothing. */
  function staffedSites(s) { const o = {}; s.places.forEach(p => { if (p.kind && staffed(s, p.d) && !(s.goals && s.goals.some(g => g.d === p.d && g.fell))) o[p.kind] = Math.min(LEVERS.SITE_MOST, (o[p.kind] || 0) + 1); }); return o; }
  /** The trap a family upgrade adds: the one it names first that the crew brings. */
  const givenBy = (s, k) => { const have = kindsOf(s.crew), l = [].concat(FAMILY[k].gives); return l.find(t => have.includes(t)) || l[0]; };
  /** The kinds of site among the districts held, SITE_MOST of each at most. */
  function sitesOf(world, held) { const o = {}; held.forEach(d => { const k = world.districts[d].kind; if (k) o[k] = Math.min(LEVERS.SITE_MOST, (o[k] || 0) + 1); }); return o; }
  const byCorner = (a, b) => a.n - b.n || KINDS.indexOf(a.kind) - KINDS.indexOf(b.kind);
  // ---- posts: a site's ability works only while somebody is there ----
  /** Who is at district d, by call sign, or null. */
  const staffed = (s, d) => { const q = s.crew.find(x => s.at[x.sign] === d); return q ? q.sign : null; };
  /** Those without a post yet, and the places without anybody. */
  const unposted = s => s.crew.filter(q => s.at[q.sign] === undefined), openPlaces = s => s.places.filter(p => !staffed(s, p.d));
  const lockedAt = (s, d) => s.crew.some(q => s.locks[q.sign] === d);
  /** Whether posts can still change: until the first piece of the first planning is placed. */
  const canPost = s => !(s.crew.length && s.crew.every(q => s.locks[q.sign] !== undefined)) && (s.phase === 'crew' && !s.steps || s.phase === 'plan' && !s.given && !s.round && !s.steps && !s.undo.length && s.crew.length > 0);
  /** After every change of a post. With everybody locked elsewhere nobody holds the raided site, and the raid is planned like that. With enough people for every other site they are filled by themselves; the raid can be planned once nobody who could take a post is without one. */
  function fill(s) {
    if (s.goals) { // three places first, then posts; the last one left goes to the last place by itself
      const free = unposted(s), must = s.places.filter(p => p.must && !staffed(s, p.d)); if (free.length === 1 && must.length === 1 && s.crew.length >= s.goals.length + 1) s.at = Object.assign({}, s.at, { [free[0].sign]: must[0].d }); s.who = staffed(s, s.places[s.goals.length].d); s.phase = unposted(s).length ? 'crew' : 'plan'; outfit(s); return '';
    }
    const first = s.places[0]; s.who = s.given ? s.who : staffed(s, first.d); if (!s.given && s.who) { const free = unposted(s), open = openPlaces(s); if (free.length >= open.length) open.forEach((p, i) => { s.at = Object.assign({}, s.at, { [free[i].sign]: p.d }); }); }
    s.phase = (s.who || s.crew.every(q => s.locks[q.sign] !== undefined)) && (s.given || !unposted(s).length || !openPlaces(s).length) ? 'plan' : 'crew'; outfit(s); return '';
  }
  /** Who holds the site under attack, by call sign. Whoever held it takes over the post that leaves empty. */
  function guard(s, sign) { if (!canPost(s)) return 'Not now.'; if (!s.crew.some(x => x.sign === sign)) return 'Choose who holds the site.'; if (s.given) { s.who = sign; return fill(s); } return post(s, s.places[s.goals ? s.goals.length : 0].d, sign); }
  /** Posts somebody at district d; no sign: the first one without a post, or, where somebody is already, takes that one away again. Two change places. */
  function post(s, d, sign) {
    if (!canPost(s) || s.given) return 'Not now.'; const p = s.places.find(q => q.d === d), hq = s.goals && p && p === s.places[s.goals.length], one = staffed(s, d), was = hq && sign && one !== sign && s.crew.length > s.goals.length + 1 && s.places.every(q => !q.must || staffed(s, q.d)) ? null : one; if (!p) return 'No site of yours.'; if (sign && !s.crew.some(q => q.sign === sign)) return 'Nobody of that name.'; const at = Object.assign({}, s.at);
    if (sign && s.locks[sign] !== undefined && s.locks[sign] !== d) return sign + ' stays at the ' + siteName(s.world, s.locks[sign]) + ' until this raid is over.'; if (lockedAt(s, d) && sign !== one) return one + ' holds this post until the raid is over.';
    if (!sign) { if (was) { delete at[was]; s.at = at; s.who = staffed(s, s.places[s.goals ? s.goals.length : 0].d); s.phase = 'crew'; outfit(s); return ''; } const q = unposted(s); if (!q.length) return 'Nobody is free. Click a post to take somebody away from it.'; sign = q[0].sign; }
    const from = at[sign]; if (was && was !== sign) { if (from === undefined) delete at[was]; else at[was] = from; } at[sign] = d; if (s.goals) { const by = Object.values(at), mine = Object.keys(at).filter(k => s.locks[k] === undefined).map(k => at[k]), must = s.places.filter(q => q.must); if (mine.length > new Set(mine.filter(x => must.some(q => q.d === x))).size && must.some(q => !by.includes(q.d))) return 'First somebody for each place they come for.'; } s.at = at; return fill(s);
  }
  /** What a site does, or why it does nothing now. */
  const postSay = s => { const n = s.places.length, k = s.crew.length; return n + (n === 1 ? ' site, ' : ' sites, ') + k + (k === 1 ? ' person' : ' people'); };
  /** Still in the raid and on the streets or on their way from the first entry; later units count from the moment their round begins. */
  const live = s => s.units.filter(u => !u.out && u.from <= s.round), onMap = s => s.units.filter(u => !u.out && u.n >= 0);
  const BYKIND = ['SCOUT', 'TRUCK', 'BIKE', 'COMMANDER', 'TROOPER'], unitName = u => UNIT[u.kind].name + (u.no ? ' ' + u.no : '');
  /** Several units in words: SCOUT, RAM TRUCK and 3 TROOPERS. */
  function names(us) { const o = BYKIND.map(k => us.filter(u => u.kind === k)).filter(l => l.length).map(l => l.length > 1 ? l.length + ' ' + UNIT[l[0].kind].name + 'S' : unitName(l[0])); return o.join(', ').replace(/, ([^,]*)$/, ' and $1'); }
  /** Whether you have upgrade k, or whoever holds the site is of class k; in the last raid classes are looked at by place (onDuty). */
  const has = (s, k) => s.power.includes(k) || s.skill === k;
  /** The units the player knows of: those of this round and the next. Who comes after that is shown when the next round begins. */
  const known = s => s.units.filter(u => !u.out && (s.early || u.from <= s.round + 1));
  /** What every planning brings on top of what you still have: roadblocks, up to HOLD in hand, and what your sites give each round. The traps are there from the start, for the whole raid. */
  function supply(s) {
    const L = LEVERS, S = s.sites, kept = Math.min(s.spare, s.stock.blocks), had = s.stock.blocks - kept, extra = (late1(s) ? L.MINUTE_MORE : 0) + L.GARAGE * (S.GARAGE || 0) + (!s.round && cellLine(s, 'TRAINER') ? LN.TRAINER_WALL : 0); s.spare = kept; s.stock = { blocks: kept + Math.max(had, Math.min(L.HOLD + extra, had + L.ROADBLOCKS + extra + (has(s, 'SAPPER') ? L.HOLDER_BLOCKS : 0))), traps: s.stock.traps };
    if (s.goals) { s.gunned = []; s.bricks = s.bricks.map((n, i) => n + L.HOLDER_BLOCKS * s.crew.filter(q => q.kind === 'SAPPER' && s.at[q.sign] === s.places[i].d).length); } s.radio += L.RADIO * (S.RADIO || 0); s.market = L.MARKET * (S.MARKET || 0); if (S.HARBOR) s.used = s.used.filter(f => mapOf(s).features[f].type !== 'BRIDGE');
    if (L.GATE_ROUND) s.gates = s.gates.map(g => Object.assign({}, g, { opens: L.GATE_OPENS, shuts: L.GATE_SHUTS }));
    Object.assign(s, { placed: { blocks: [], traps: [] }, twin: s.power.includes('DOUBLE') ? atRank(L.TWINS, rank(s, 'DOUBLE')) : 0, moved: 0, live: { block: false, trap: false }, undo: [] });
  }
  /** The rank you have of upgrade k, 0 to 3. */
  const rank = (s, k) => rankIn(s.power, k);
  /** The trap that springs by itself (TRIPWIRES), if you wired one. */
  const wired = s => s.traps.find(t => t.wired), cooling = s => s.traps.some(t => t.cool);
  /** How long (or how far back) a trap works, with your upgrades and POWER STATIONS. twin: doubled. */
  function trapLen(s, k, twin) { const L = LEVERS, p = q => rank(s, q), t = (k === 'JAM' && p('DOOR') ? L.DOOR : k === 'FOAM' && p('STICKY') ? L.LEN.FOAM + atRank(L.STICKY, p('STICKY')) : k === 'ORDERS' && p('PASS') ? L.LEN.ORDERS + atRank(L.PASS, p('PASS')) : k === 'DARK' && p('NIGHT') ? L.NIGHT_LEN : k === 'FIRE' && p('BONFIRE') ? L.LEN.FIRE + atRank(L.BONFIRE_LEN, p('BONFIRE')) : L.LEN[k]) + L.POWER * (s.sites.POWER || 0); const v = twin && k !== 'JAM' && k !== 'DARK' ? 2 * t : t; return k === 'ORDERS' ? Math.min(L.THROW, v) : v; }
  const trapSay = (s, k, twin) => [TRAP[k].say(trapLen(s, k, twin), q => rank(s, q), twin), longSay(s, k), notSay(s, k)].filter(x => x).join(' ');
  /** What makes a trap of this kind last longer (or send them further) than it does by itself in this raid: a site, an upgrade, somebody's ground; or ''. n: on this corner. */
  function longSay(s, k, n) {
    const L = LEVERS, add = (p, v) => rank(s, p) && v > 0 ? [POWER[p].name + ' +' + v] : [], P = L.POWER * (s.sites.POWER || 0), l = [].concat(P ? ['POWER STATION +' + P] : [], k === 'JAM' ? add('DOOR', L.DOOR - L.LEN.JAM) : k === 'FOAM' ? add('STICKY', atRank(L.STICKY, rank(s, 'STICKY'))) : k === 'ORDERS' ? add('PASS', atRank(L.PASS, rank(s, 'PASS'))) : k === 'DARK' ? add('NIGHT', L.NIGHT_LEN - L.LEN.DARK) : add('BONFIRE', atRank(L.BONFIRE_LEN, rank(s, 'BONFIRE'))));
    const own = s.lines ? linesNow(s).filter(q => q.on && q.id === k && (n === undefined || smallAt(s, k, n) > 0)) : [];
    if (n !== undefined) { const v = s.lines ? smallAt(s, k, n) : 0; if (v) l.push(own.map(q => q.name + ' of ' + q.who).join(', ') + ' +' + v); return l.length ? 'In that: ' + l.join(', ') + '.' : ''; }
    return [l.length ? 'In that: ' + l.join(', ') + '.' : '', own.length ? 'More on their ground: ' + own.map(q => q.name + ' of ' + q.who).join(', ') + '.' : ''].filter(x => x).join(' ');
  }
  /** The same for the trap that stands on corner n: how long it lasts there, and what makes it so. */
  function lastsSay(s, n) { const t = trapsAt(s, n)[0], v = t ? lasts(s, t) : 0; return t ? TRAP[t.kind].name + (t.kind === 'ORDERS' ? ': ' + blocksOf(v) + ' back' : t.kind === 'JAM' && rank(s, 'DOOR') ? ' turns for ' + steps(v) : ' lasts ' + steps(v)) + (t.twin && t.kind !== 'JAM' && t.kind !== 'DARK' ? ', doubled' : '') + '. ' + longSay(s, t.kind, n) : ''; }
  /** What DOUBLE UP does to a trap of this kind, in one line. */
  function twinSay(s, k) { const n = trapLen(s, k), d = trapLen(s, k, true); return k === 'JAM' ? 'Doubled: the corners beside it too.' : k === 'DARK' ? 'Doubled: ' + (rank(s, 'NIGHT') ? 'they lose ' + ['', 'every second step', 'two steps of three', 'three steps of four'][rank(s, 'NIGHT')] : 'a quarter of their speed, not half') + '.' : 'Doubled: ' + (k === 'ORDERS' ? 'back ' + blocksOf(d) : steps(d)) + ', not ' + n + '.'; }
  /** What still stands from earlier raids, in a line, or ''. */
  function stillStand(s) { const m = mapOf(s), b = s.old.blocks.filter(e => !m.steel.has(e)).length, t = s.old.traps.length, l = [b ? b + (b > 1 ? ' roadblocks' : ' roadblock') : '', t ? t + (t > 1 ? ' traps' : ' trap') : ''].filter(x => x); return l.length ? l.join(' and ') + ' still stand' + (b + t > 1 ? '' : 's') + '.' : ''; }
  const bridgeLen = () => LEVERS.BRIDGE;

  // ---- the way they take: always the quickest; they go round something shut for a while only if that is quicker than waiting ----
  const cls = u => (u.kind === 'TRUCK' ? 'T' : u.kind === 'BIKE' ? 'B' : 'F') + (u.to === undefined ? '' : u.to), speed = c => c[0] === 'B' ? 2 : 1;
  /** A list as text, made once: lists of roadblocks are replaced, never changed. */
  const texts = new WeakMap(), textOf = l => { let t = texts.get(l); if (t === undefined) { t = l.join(); texts.set(l, t); } return t; };
  /** c: a kind of unit (T, B, F) with the corner it goes to behind it, none for the site or HQ. Blocks to there from every corner, with nothing shut for a while; what each street costs (0 = closed to them); next[n]: the usual street from there. */
  let atBlocks = null, atShut = null, atMap = null, atPark = -1, atLk = '', atHand = null; // the fields of the streets asked for last: nearly every question is about the same ones
  function field(s, c) {
    const park = s.sites.GARAGE || 0; if (s.blocks !== atBlocks || s.shut !== atShut || park !== atPark || s.lk !== atLk || s.streets !== lastS || lastM !== atMap) { atMap = mapOf(s); atBlocks = s.blocks; atShut = s.shut; atPark = park; atLk = s.lk; atHand = new Map(); } let f = atHand.get(c); if (f === undefined) { f = fieldOf(s, c); atHand.set(c, f); } return f;
  }
  function fieldOf(s, c) {
    const L = LEVERS, m = mapOf(s), truck = c[0] === 'T', bike = c[0] === 'B' && m.odd, goal = c.length > 1 ? +c.slice(1) : m.exit, key = (truck ? 'T' + (s.sites.GARAGE || 0) + (s.lk ? '~' + s.lk + '~' : '') : bike ? 'B' : 'F') + (goal === m.exit ? '' : '>' + goal + ':') + textOf(s.blocks) + '/' + textOf(s.shut), seen = m.fields.get(key); if (seen) return seen;
    const kind = truck ? 'T' : bike ? 'B' : 'F'; if (!m.costs[kind]) m.costs[kind] = Uint8Array.from(m.edges, (e, i) => e.kind === 'works' || e.kind === 'dead' || truck && e.kind === 'alley' ? 0 : 1 + (m.slow.has(i) ? L.RUBBLE * (bike ? 2 : 1) : 0));
    const cost = m.costs[kind].slice(), d = new Int16Array(m.nodes.length).fill(FAR), one = m.one.size > 0; s.blocks.forEach(e => { if (cost[e]) cost[e] = truck ? cost[e] + smashLen(s, e) : 0; }); s.shut.forEach(e => { cost[e] = 0; });
    // adj: the streets out of each corner that this kind of unit may enter there
    const adj = one ? m.adj.map((l, n) => l.some(q => m.one.get(q.e) === n) ? l.filter(q => m.one.get(q.e) !== n) : l) : m.adj;
    d[goal] = 0; const todo = [goal]; for (let k = 0; k < todo.length; k++) { const a = todo[k], da = d[a], out = m.adj[a]; for (let i = 0; i < out.length; i++) { const l = out[i], v = da + cost[l.e]; if (v > da && v < d[l.to] && !(one && m.one.get(l.e) === l.to)) { d[l.to] = v; todo.push(l.to); } } }
    const out = { d, cost, adj, goal, next: new Array(m.nodes.length), ways: new Map() }; if (m.fields.size > 20000) m.fields.clear(); m.fields.set(key, out); return out;
  }
  /** Steps a truck needs to open the roadblock on street e: longer when it is a gate of steel. */
  const smashLen = (s, e) => mapOf(s).steel.has(e) ? LEVERS.STEEL : LEVERS.SMASH + LEVERS.PARKED * (s.sites.GARAGE || 0) + (s.lk ? smallOn(s, 'TRUCK', e) : 0);
  const flatNext = (m, F, n) => { let b = F.next[n]; if (b !== undefined) return b; b = null; let v = FAR; if (n !== F.goal) for (const l of F.adj[n]) { const q = F.cost[l.e]; if (q && F.d[l.to] + q < v) { v = F.d[l.to] + q; b = l; } } F.next[n] = b; return b; };
  /** next(n, t): the street taken from corner n, t blocks of walking from now (a bike walks 2 a step), or null to wait. at(n, t): the blocks left, waits counted. */
  function planner(s, c) {
    const m = mapOf(s), F = field(s, c), d = F.d, cost = F.cost, cn = s.closedN, ce = s.closedE, v2 = speed(c); let T = 0; for (const k in cn) if (cn[k] > T) T = cn[k]; for (const k in ce) if (ce[k] > T) T = ce[k]; T *= v2;
    if (!T) return { at: n => d[n], next: n => flatNext(m, F, n) };
    const memo = new Int32Array(m.nodes.length * (T + 1)), open = (l, t) => { if (!cost[l.e]) return false; const k = v2 === 2 ? t >> 1 : t; return !((ce[l.e] || 0) > k) && !((cn[l.to] || 0) > k); };
    const look = (n, t) => { if (t >= T || n === F.goal) return d[n]; const k = n * T + t, seen = memo[k]; if (seen) return seen - 1; let v = FAR + T; const f = flatNext(m, F, n), dn = d[n]; if (f && open(f, t)) v = cost[f.e] + look(f.to, t + cost[f.e]); if (v > dn) { for (const l of F.adj[n]) if (l !== f && cost[l.e] + d[l.to] < v && open(l, t)) { const q = cost[l.e], w = q + look(l.to, t + q); if (w < v) v = w; } if (dn + 1 < v) v = Math.min(v, look(n, t + 1) + 1); } memo[k] = v + 1; return v; }; // nobody is quicker than with nothing shut, d: a way that cannot beat the best so far is not looked at
    return {
      at: (n, t) => look(n, t || 0),
      // of equally quick ways: walk on along the usual one, then wait, then go round
      next: (n, t) => { t = t || 0; if (t >= T) return flatNext(m, F, n); if (n === F.goal) return null; const best = look(n, t), ok = l => open(l, t) && cost[l.e] + look(l.to, t + cost[l.e]) === best, f = flatNext(m, F, n); if (f && ok(f)) return f; if (look(n, t + 1) + 1 === best) return null; return F.adj[n].find(ok) || null; }
    };
  }
  const plans = s => { const c = {}; return u => { const t = cls(u); return c[t] || (c[t] = planner(s, t)); }; };
  const spotOf = (s, u) => u.n >= 0 ? u.n : u.door;
  /** The corners unit u would walk from here, ending at the site. */
  function route(s, u) { const p = planner(s, cls(u)), F = field(s, cls(u)), c = F.cost, o = [spotOf(s, u)]; let t = 0, n = o[0]; while (n !== F.goal && t < 300) { const l = p.next(n, t); if (!l) { t++; continue; } t += c[l.e]; n = l.to; o.push(n); } return o; }
  /** Somebody who could no longer get where they are going, or, in the last raid, from that site on to the HQ. */
  function sealed(s) { const up = standing(s); return s.units.find(u => !u.out && (field(s, cls(u)).d[spotOf(s, u)] >= FAR || u.to !== undefined && field(s, cls(u)[0]).d[u.to] >= FAR)) || (up.length && up.some(g => field(s, 'F').d[g.n] >= FAR) ? s.units[0] : undefined); }

  // ---- one step of the column ----
  const inDark = (s, n) => s.dark.some(z => z.area.includes(n)), slowed = (s, n) => s.dark.some(z => z.age % z.every < z.skip && z.area.includes(n));
  const free = u => !u.out && u.n >= 0 && !u.hold && !u.back, anyIn = o => { for (const k in o) return true; return false; };
  /** The free commander whose voice unit u hears, if any. */
  function hears(s, u, but) { if (u.n < 0 || s.dark.length && s.power.includes('NIGHT') && inDark(s, u.n)) return null; let h = null; return s.units.find(c => c.kind === 'COMMANDER' && c.id !== u.id && free(c) && !(s.dark.length && !barred(s, 'SILENCE') && inDark(s, c.n)) && !(but && but.includes(c)) && (h = h || mapOf(s).hop(u.n))[c.n] <= LEVERS.COMMAND) || null; }
  /** Those of a new round come in at their gate one after the other; a corner that is shut keeps them out, a REVOLVING DOOR on it turns them back: with no way behind them they stand there as long. */
  function enter(s, ev) { for (const u of s.units) { if (u.out || u.n >= 0 || u.from > s.round || u.wait > 0 || u.from && s.closedN[u.door]) continue; u.n = u.door; u.trail = { n: u.door, p: null }; if (s.doors.length && s.doors.some(z => z.area.includes(u.n)) && turn(s, [u], doorBack(s)).length) { u.lone = true; if (ev) ev.push({ type: 'door', n: u.n, u: u.id }); } } }
  function advance(s, ev) {
    const m = mapOf(s), P = plans(s); let stops = null; const set0 = s.traps, halts = n => (stops || (stops = halting(s, m, set0)))(n) /* only a bike goes on in the same step, so only it asks */; const bl = s.blocks, sh = s.shut, go = [], broken = [], up = k => s.power.includes(k), pins = [], ways = [], boom = []; let loose = null; s.t++;
    for (const u of s.units) if (!u.out && u.hold > 0 && !u.firm && u.n >= 0 && hears(s, u)) (loose = loose || []).push(u);
    // TAILBACK: the corner opens when its truck is free, gone or driving
    if (s.tails.length) s.tails = s.tails.filter(z => { const u = s.units[z.u]; if (!u.out && u.n === z.n && u.hold > 0 && !u.ram && !(loose && loose.includes(u))) return true; if (s.closedN[z.n]) { s.closedN = Object.assign({}, s.closedN); delete s.closedN[z.n]; } return false; });
    // through a roadblock, or over the RUBBLE: the next step walks on
    const through = u => { const w = u.smash; u.smash = null; if (w.climb) u.over = w.e; else broken.push(w.e); }, grid = s.dark.length && m.jam.size ? s.dark.find(z => z.area.some(n => m.jam.has(n))) : null;
    for (const u of s.units) {
      if (u.out || u.from > s.round) continue; if (u.n < 0) { if (u.wait > 0) u.wait--; continue; } if (inPlace(m, u) || s.dark.length && slowed(s, u.n)) continue;
      if (u.hold > 0) { const l = !!loose && loose.includes(u); if (l && u.hold > 1 && ev) ev.push({ type: 'loose', u: u.id, by: hears(s, u).id }); u.hold = l ? 0 : u.hold - 1; if (!u.hold) u.by = ''; continue; }
      if (u.jam > 0) { u.jam--; continue; } // stuck in a GRIDLOCK
      if (u.goo > 0 && u.goo-- % 2) continue; // NECROSIS: every second step in the FOAM is lost
      const pace = speed(cls(u)), was = u.n;
      if (u.back > 0) { let tr = u.trail; for (let k = 0; k < pace && u.back > 0; k++) { u.back--; const at = tr.n, to = tr.p ? tr.p.n : -1, l = to >= 0 && !s.closedN[to] ? m.adj[at].find(x => x.to === to && !sh.includes(x.e) && (!s.closedE[x.e] || s.wrong && s.wrong.run === u.run && s.wrong.e === x.e)) : null; if (l) { tr = tr.p; if (u.ram) u.last = l.e; else if (u.run) { if (m.one.size && !barred(s, 'WRONGWAY') && !(s.wrong && s.wrong.run === u.run && s.wrong.e !== l.e) && [at, to].some(n => m.adj[n].some(q => m.one.has(q.e)))) { if (!s.wrong || s.wrong.run !== u.run) s.wrong = { run: u.run, e: l.e }; ways.push([u, l.e]); } if (m.edges[l.e].kind === 'bridge' && !u.ran.includes(l.e)) u.ran = u.ran.concat(l.e); } if (pace > 1 && halts(tr.n)) break; } } go.push([u, tr, was, true]); continue; }
      if (u.smash) { const w = Object.assign({}, u.smash, { left: u.smash.left - 1 }); u.smash = w; if (w.left <= 0) through(u); continue; }
      if (u.cut > 0) { if (--u.cut === 0) { const q = s.traps.filter(x => x.n === u.n); if (q.length && forts(s, u.n)) works(s, 'FORT', { n: u.n }, 'cannot be cut'); else if (q.length) { if (ev) ev.push({ type: 'gone', n: u.n, u: u.id, kinds: q.map(x => x.kind), who: q[0].who }); s.traps = s.traps.filter(x => !q.includes(x)); } } continue; }
      // PINBALL: turned back before, and now up against a fire
      if (u.turned && s.fires.length && !barred(s, 'PINBALL')) { const z = blaze(s, u); if (z && !tagged(u, 'PINBALL', z.id) && movable(s, [u]).length) { pins.push([u, z]); continue; } }
      let n = u.n, tr = null; const goal = goalOf(m, u);
      for (let k = 0; k < pace && n !== goal && n !== m.exit; k++) { const l = P(u).next(n, k); if (!l) continue; if (bl.includes(l.e)) { u.smash = { e: l.e, left: smashLen(s, l.e) - 1 }; slowTruck(s, l.e); if (ev) ev.push({ type: 'smash', e: l.e, u: u.id }); if (!u.smash.left) through(u); break; } if (m.slow.has(l.e) && u.over !== l.e) { u.smash = { e: l.e, left: LEVERS.RUBBLE - 1, climb: true }; if (!u.smash.left) through(u); break; } u.over = -1; n = l.to; if (u.ran.length && u.ran.includes(l.e)) u.ran = u.ran.filter(x => x !== l.e); tr = { n, p: tr || u.trail }; if (pace > 1 && halts(n)) break; }
      if (tr) go.push([u, tr, was, false]);
    }
    for (const g of go) { g[0].trail = g[1]; g[0].n = g[1].n; }
    // STATIC BURST: the dark goes along with the one it caught
    if (s.dark.some(z => z.u !== undefined)) s.dark = s.dark.map(z => { if (z.u === undefined) return z; const u = z.u < 0 ? first8(s, onMap(s).filter(q => z.area.includes(q.n) && !inPlace(m, q))) : s.units[z.u]; if (!u || u.out || u.n < 0 || u.n === z.n && z.u === u.id) return z; return Object.assign({}, z, { u: u.id, n: u.n, area: joined8(z.fix, darkArea(s, u.n, z.shape)) }); });
    for (const g of go) { if (g[0].aim && !g[0].back) { const q = g[0].aim; g[0].aim = null; if (g[0].n === q.n && s.blocks.includes(q.e)) { g[0].smash = { e: q.e, left: smashLen(s, q.e) }; slowTruck(s, q.e); } } if (s.dark.length && g[0].kind === 'TRUCK' && g[0].n !== g[2]) blinded(s, g[0]); if (g[0].n !== g[2] && m.jam.has(g[0].n)) { g[0].jam += G.LEVERS.GRID_SLOW * (grid ? num(s, 'SIGNALS', 'x') : 1); if (grid && !tagged(g[0], 'SIGNALS', grid.id)) happened(s, 'SIGNALS', grid.id, { n: grid.n }, [g[0]], { len: g[0].jam }); } }
    pins.forEach(([u, z]) => { const n = Math.min(thrown(u), num(s, 'PINBALL', 'n')); if (turn(s, [u], n).length) { u.lone = true; happened(s, 'PINBALL', z.id, { n: z.n }, [u], { len: n }); } });
    // REVOLVING DOOR: whoever walked in is turned back
    if (s.doors.length) for (const g of go) if (!g[3] && s.doors.some(z => z.area.includes(g[0].n) && !z.area.includes(g[2]))) { if (turn(s, [g[0]], doorBack(s)).length) { g[0].lone = true; if (ev) ev.push({ type: 'door', n: g[0].n, u: g[0].id }); } }
    // FLYTRAP: whoever bumps into the stuck there, or stands before the shut corner they are on, is stuck too
    for (const z of s.sticky) for (const u of s.units) { if (!free(u) || u.cut || u.smash || inPlace(m, u) || tagged(u, 'FLYTRAP', z.id)) continue; const g = go.find(q => q[0] === u); let at = g && !g[3] && z.area.includes(u.n) ? u.n : -1; if (at < 0 && !g) { const l = flatNext(m, field(s, cls(u)), u.n); if (l && z.area.includes(l.to) && s.closedN[l.to]) at = l.to; } if (at < 0) continue; let h = 0; for (const q of s.units) if (q !== u && !q.out && q.n === at && q.hold > h) h = q.hold; if (h && stick(s, u, h + num(s, 'FLYTRAP', 'n') + (up('STICKY') ? LEVERS.STICKY_FLY : 0), 'FOAM')) happened(s, 'FLYTRAP', z.id, { n: at }, [u], { len: u.hold }); }
    // OVERPENETRATION: whoever comes to a corner where a JAM holds is held too
    if (s.jams.some(z => z.pin)) for (const g of go) if (!g[3] && !inPlace(m, g[0])) { const z = s.jams.find(q => q.pin && q.area.includes(g[0].n) && !q.area.includes(g[2])); if (z && stick(s, g[0], z.pin, 'JAM')) { if (z.firm) g[0].firm = true; if (ev) works(s, 'PIERCE', { n: g[0].n }, 'held too'); } }
    // STICKY: whoever walked into somebody held is held as long
    if (up('STICKY')) for (const g of go) if (!g[3] && !g[0].back) { let h = 0; for (const u of s.units) if (!u.out && u.n === g[0].n && u.hold > h && !go.some(q => q[0] === u)) h = u.hold; if (h) stick(s, g[0], h, 'FOAM'); }
    // HIJACK: the truck rams whoever it meets, and parks when it is done
    for (const g of go) { const a = g[0]; if (!a.ram) continue; const n = num(s, 'HIJACK', 'n'), hit = s.units.filter(u => u !== a && !u.out && u.n >= 0 && !tagged(u, 'HIJACK', a.ram) && (u.n === a.n || go.some(q => q[0] === u && !q[3] && q[2] === a.n && u.n === g[2]))); if (hit.length) { hit.forEach(u => stick(s, u, n, '')); happened(s, 'HIJACK', a.ram, { n: a.n }, hit, { len: n }); } if (!a.back) park(s, a, broken); }
    // STAMPEDE, PASS IT ON: whoever is sent back takes along those on its corner and those it met on the street; else FALSE ORDERS run them HEAD-ON into each other
    const meets = (a, g, u) => u !== a && free(u) && (u.n === a.n || go.some(q => q[0] === u && !q[3] && q[2] === a.n && u.n === g[2]));
    // HANDOFF: the next unit one of them meets goes back in turn, as far; once each
    const relay = []; for (const g of go) { const a = g[0]; if (!g[3] || !a.pass || a.out || a.ram || a.herd) continue; const b = s.units.find(u => u.wave !== a.wave && !tagged(u, 'HANDOFF', a.run) && meets(a, g, u) && movable(s, [u], true).length > 0); if (b && !relay.some(q => q[1] === b)) relay.push([a, b, a.turn, a.wave, a.run]); }
    if (go.some(g => g[3])) for (const g of go) if (g[3]) {
      const a = g[0]; if (a.ram || a.out) continue; if (a.herd || up('PASS') && !a.lone) { const met = s.units.filter(u => u.wave !== a.wave && meets(a, g, u)); if (met.length) { const l = turn(s, met, a.turn, a.wave, true, a.run); if (a.herd) l.forEach(u => { u.herd = true; }); if (l.length && ev) ev.push({ type: 'along', u: a.id, us: l.map(u => u.id) }); } continue; }
      if (!a.run || a.hold || barred(s, 'HEADON')) continue; const met = s.units.filter(u => !tagged(u, 'HEADON', a.run) && !(u.run === a.run) && meets(a, g, u)); if (!met.length) continue; const n = num(s, 'HEADON', 'n'), all = go.filter(q => q[3] && q[0].run === a.run && q[0].n === a.n && !q[0].hold && !tagged(q[0], 'HEADON', a.run)).map(q => q[0]).concat(met); all.forEach(u => stick(s, u, n, '')); happened(s, 'HEADON', a.run, { n: a.n }, all, { len: n });
    }
    relay.forEach(([a, b, n, wave, run]) => { a.pass = false; b.got = (b.got || []).concat('HANDOFF' + run); turn(s, [b], n, wave, true, run); b.pass = true; works(s, 'HANDOFF', { n: b.n }, 'passed on'); });
    // BOOMERANG: a ready trap on the corner they run through
    for (const g of go) { const a = g[0]; if (!g[3] || !a.run || barred(s, 'BOOMERANG') || a.ram || a.out || a.n === g[2] || boom.some(q => q.n === a.n)) continue; const t = s.traps.find(x => x.n === a.n && !x.cool && !x.wired && !x.boom && x.kind !== 'FIRE' && !doorLike(s, x.kind)); if (t) boom.push({ n: a.n, run: a.run }); }
    for (const g of go) { const u = g[0]; if (g[3] || u.back || u.hold || u.n === g[2] || inDark(s, u.n)) continue; const q = s.traps.filter(x => x.n === u.n && !x.cool); if (!q.length) continue; if (u.kind === 'SCOUT') { if (!q[0].found) { s.traps = s.traps.map(x => q.includes(x) ? Object.assign({}, x, { found: true }) : x); u.cut = LEVERS.CUT; if (ev) ev.push({ type: 'found', n: u.n, kinds: q.map(x => x.kind) }); } } }
    if (broken.length) { s.blocks = s.blocks.filter(x => !broken.includes(x)); /* open for all: whoever else was at it walks on */ s.units.forEach(u => { if (u.smash && !u.smash.climb && broken.includes(u.smash.e)) u.smash = null; }); if (ev) broken.forEach(e => ev.push({ type: 'smashed', e })); }
    if (anyIn(s.closedN)) s.closedN = tick(s.closedN); if (anyIn(s.closedE)) s.closedE = tick(s.closedE);
    if (s.dark.length) { const all = s.dark.map(z => Object.assign({}, z, { age: z.age + 1 })); s.dark = all.filter(z => z.age < z.len); } const less = l => l.map(z => Object.assign({}, z, { len: z.len - 1 })).filter(z => z.len > 0); if (s.doors.length) s.doors = less(s.doors); if (s.fires.length) s.fires = less(s.fires); if (s.jams.length) s.jams = less(s.jams); if (s.sticky.length) s.sticky = less(s.sticky);
    if (s.foams.some(z => z.len)) s.foams = s.foams.map(z => z.len ? Object.assign({}, z, { len: z.len - 1 }) : z); if (s.load > 0) s.load--;
    if (cooling(s)) s.traps = s.traps.map(x => x.cool ? Object.assign({}, x, { cool: x.cool - 1 }) : x);
    boom.forEach(b => { const t = s.traps.find(x => x.n === b.n && !x.cool && !x.wired && !x.boom); if (!t || !cast(s, t, num(s, 'BOOMERANG', 'x')).list.length) return; s.traps = s.traps.map(x => x === t ? Object.assign({}, x, { boom: true }) : x); const hit = spring(s, { trap: b.n }, { keep: true, x: num(s, 'BOOMERANG', 'x') }); happened(s, 'BOOMERANG', b.run, { n: b.n }, hit.map(i => s.units[i]), { trap: t.kind }); });
    // SHRAPNEL: a CAR FIRE on its fuse
    if (s.fuses.length) { const lit = s.fuses.filter(z => z.left <= 1); s.fuses = s.fuses.filter(z => z.left > 1).map(z => Object.assign({}, z, { left: z.left - 1 })); lit.forEach(z => { const hit = spring(s, { trap: z.t.n }, { t: z.t, id: z.id }); if (ev) ev.push({ type: 'lit', n: z.t.n, us: hit }); }); }
    // WRONG WAY: the first street at a ONE WAY street they ran down shuts behind them, one a spring
    ways.forEach(([u, e]) => { const n = num(s, 'WRONGWAY', 'n'); s.closedE = Object.assign({}, s.closedE, { [e]: n }); happened(s, 'WRONGWAY', u.run, { e }, [u], { len: n }); });
    if (s.dark.length) silence(s);
    // TRIPWIRES: the wired trap, when it is set, springs on the first unit it would touch
    { const t = wired(s); if (t && !t.cool && trips(s, t)) { const a0 = ev ? arrivals(calmed(s)) : null, us = live(s), n0 = s.combo ? s.combo.length : 0, id0 = s.springs, spot = ev ? { piece: t.kind, n: t.n, who: t.who, door: doorLike(s, t.kind), next: onward(s, t.n) } : null, hit = spring(s, { trap: t.n }); if (ev && !s.ghost) { const l = crowdLoss(us, a0, arrivals(calmed(s))), out = us.filter(u => u.out).length, k = s.combo ? s.combo.slice(n0) : []; s.acts.push(Object.assign({ name: 'the wired ' + theirs2(spot, TRAP[t.kind].name), bought: 0, crowd: l.all + OUT_WORTH * out, us: l.n, lost: l.all, out, round: s.round, step: s.steps }, spot, { two: helper(s, k, id0) })); } if (ev) { const a1 = arrivals(calmed(s)), lost = s.units.filter(u => !u.out && later(a0, a1, u.id) > 0); ev.push({ type: 'sprung', n: t.n, kinds: [t.kind], us: hit, lose: lost.length, most: Math.max(0, ...lost.map(u => later(a0, a1, u.id))) }); } } }
    if (s.goals && !s.stone) falls(s, m, ev);
    // the next group comes when somebody crosses the line, or when its steps are up
    // the line counts only once a piece of yours could have been used since the round began
    const could = s.could; if (!could && s.round < m.lines.length && s.units.some(u => !u.out && u.n >= 0) && useful8(s).some(q => s.units.some(u => !u.out && u.n >= 0 && q.at.has(u.n)))) s.could = true;
    if (s.round < m.lines.length && (s.t >= s.due[s.round] || (s.goals ? m.aims[s.round] !== undefined && !standing(s).some(g => g.n === m.aims[s.round]) : false) || could && s.units.some(u => !u.out && u.n >= 0 && (s.goals ? u.from === s.round && restOf(m, u)[u.n] <= m.lines[s.round] : m.rest[u.n] <= m.lines[s.round])))) { s.round++; s.could = false; s.due = s.due.slice(); if (s.round < m.lines.length) s.due[s.round] = s.t + (s.goals ? LEVERS.LAST.CLOCK : LEVERS.CLOCK)[s.round]; let i = 0; s.units.forEach(u => { if (!u.out && u.from === s.round) u.wait = i++; }); } enter(s, ev);
  }
  /** Whether unit u stands in the site, in the last raid in the HQ. One turned back on its corner has not arrived. inPlace: at the place it goes to, whichever that is, or in the HQ on the way there: that ends the raid too. */
  const arrived = (m, u) => !u.out && u.n === m.exit && !u.back, inPlace = (m, u) => !u.out && (u.n === goalOf(m, u) || u.n === m.exit) && !u.back;
  /** The last raid: a site somebody stands in has fallen. It burns no more and does nothing more, whoever was after it goes on to the HQ. The traps its operative had not laid are lost; those laid stay. Whether that one gets out to the HQ or stays is asked after the step (step, stay); looking ahead they get out. */
  function falls(s, m, ev) {
    s.goals.forEach((g, i) => {
      if (g.fell || !s.units.some(u => !u.out && u.n === g.n && !u.back)) return; s.goals = s.goals.map(q => q === g ? Object.assign({}, g, { fell: s.t }) : q); const us = s.units.filter(u => !u.out && u.to === g.n); us.forEach(u => { u.to = undefined; if (u.smash) u.smash = null; u.over = -1; });
      const was = s.sites, now = s.sites = staffedSites(s), less = k => (was[k] || 0) > (now[k] || 0), L = LEVERS; if (less('FREIGHT')) s.yard = Math.min(s.yard, L.FREIGHT * (now.FREIGHT || 0)); if (less('MARKET')) s.market = Math.min(s.market, L.MARKET * (now.MARKET || 0)); if (less('RADIO')) s.radio = now.RADIO ? Math.min(s.radio, L.RADIO * now.RADIO * (s.round + 1)) : 0;
      const lost = unlaid(s, i), who = staffed(s, g.d); if (KINDS.some(k => lost[k])) { s.kit = Object.assign({}, s.kit); KINDS.forEach(k => { s.kit[k] -= lost[k] || 0; }); s.stock = Object.assign({}, s.stock, { traps: s.stock.traps - KINDS.reduce((v, k) => v + (lost[k] || 0), 0) }); s.own = s.own.map((o, j) => j === i ? Object.fromEntries(KINDS.map(k => [k, 0])) : o); s.bag = s.bag.filter(q => q.from !== i); } if (s.talents) { s.gifts = s.gifts.filter(x => s.at[x.who] !== g.d); relines(s); }
      if (!s.who) s.who = who; if (ev) ev.push({ type: 'fell', i, n: g.n, us: us.filter(u => u.n >= 0).map(u => u.id), who, lost });
    });
  }
  /** The traps of place i that are not laid yet: {kind: how many}. */
  const unlaid = (s, i) => { const o = {}; if (s.own && s.own[i]) KINDS.forEach(k => { if (s.own[i][k]) o[k] = s.own[i][k]; }); return o; };
  /** A truck that comes into a BLACKOUT, or stands where one falls, stands still BLIND steps, once for each. */
  function blinded(s, u) { const z = s.dark.find(q => q.area.includes(u.n) && !tagged(u, 'BLIND', q.id)); if (!z) return; s.dark.forEach(q => { if (q.area.includes(u.n)) u.got = (u.got || []).concat('BLIND' + q.id); }); u.jam += LEVERS.BLIND; }
  /** The pieces somebody could be caught with, as the corners where one has to stand for it: [{at: Set, n: the trap's corner}]. A trap that shuts its corner counts from one block before it, a bridge or container from the ends of its street. */
  function useful8(s) { const m = mapOf(s), o = [], clear = at => { at.delete(m.exit); if (m.goals) m.goals.forEach(n => at.delete(n)); }; s.traps.forEach(t => { if (t.wired || t.cool) return; const a = reach(s, t), at = new Set(a); if (gateLike(s, t.kind)) a.forEach(n => m.adj[n].forEach(l => at.add(l.to))); clear(at); o.push({ at, n: t.n }); }); m.features.forEach(f => { if (spent(s, f)) return; const q = m.edges[f.edges[0]], at = new Set([q.a, q.b]); clear(at); o.push({ at, n: -1 }); }); return o; }
  /** How much later unit i gets there: a0, a1 as from arrivals; one who no longer gets there at all counts 0 here. */
  const later = (a0, a1, i) => a0[i] === undefined || a1[i] === undefined ? 0 : a1[i] - a0[i];
  /** Where a unit that could go on in the same step stops: at a ready trap, in a GRIDLOCK, at a REVOLVING DOOR. Returns a test for a corner. */
  function halting(s, m, traps) { const at = new Set((traps || s.traps).filter(t => !t.cool).map(t => t.n)); s.doors.forEach(z => z.area.forEach(n => at.add(n))); return n => at.has(n) || m.jam.has(n); }
  /** The fire unit u stands before: the next corner of its usual way burns. */
  function blaze(s, u) { if (u.back || u.n < 0) return null; const m = mapOf(s), l = flatNext(m, field(s, cls(u)), u.n); return l && s.fires.find(z => z.area.includes(l.to) || z.es && z.es.includes(l.e)) || null; }
  /** The end of a HIJACK: the truck is out and stands as a roadblock in the last street it drove, unless that would shut them out. broken: roadblocks smashed in this step. */
  function park(s, u, broken) { u.out = true; u.ram = 0; const e = u.last; if (e === undefined || s.blocks.includes(e) && !broken.includes(e) || s.shut.includes(e)) return; const was = s.blocks; s.blocks = was.concat(e).sort((a, b) => a - b); if (sealed(s)) s.blocks = was; }
  /** The raid with its wired trap taken to be cooling: to say what one springing was worth, not the next one too. */
  const calmed = s => { const c = copy(s); c.traps = c.traps.map(t => t.wired ? Object.assign({}, t, { wired: false }) : t); return c; };
  const tick = c => { const o = {}; for (const k in c) if (c[k] > 1) o[k] = c[k] - 1; return o; };
  /** A copy for looking ahead: nothing done to it touches the raid. Lists that are always replaced, never changed in place, are shared. */
  function copy(s) { const c = { ...s }; c.units = s.units.map(u => ({ ...u })); c.stock = { ...s.stock }; c.kit = { ...s.kit }; c.seen = { ...s.seen }; ['used', 'fired', 'gone', 'acts', 'marks'].forEach(k => { c[k] = s[k].slice(); }); c.live = Object.assign({}, s.live); c.placed = { blocks: s.placed.blocks, traps: s.placed.traps }; c.undo = []; c.combo = null; if (s.blind) c.off = s.blind; return c; }
  /** With nobody held, turned, cutting or smashing, nothing shut and no trap about to spring by itself, the rest of the raid can be read off the streets: {id: steps}, or null when it cannot. */
  function calm(s) {
    if (anyIn(s.closedN) || anyIn(s.closedE) || s.dark.length || s.doors.length || s.fuses.length || s.jams.some(z => z.pin)) return null; const m = mapOf(s), three = !!s.goals; if (three && s.round < m.lines.length && m.aims[s.round] !== undefined && !standing(s).some(g => g.n === m.aims[s.round])) return null; const o = {}, walks = [], tw = wired(s), wires = tw ? new Set(reach(s, tw)) : null, seen = { cut: null, rode: null }, gone = {}; let later = false;
    for (const u of s.units) { if (u.out) continue; if (u.from > s.round) { later = true; continue; } if (u.hold || u.goo || u.back || u.cut || u.smash || u.over >= 0 || u.n < 0 && u.from) return null; const w = walk(s, m, u, spotOf(s, u), wires, seen); if (!w) return null; const t0 = u.n < 0 ? Math.max(1, u.wait) : u.jam; walks.push({ t0, cross: w.cross, on: u.n >= 0, w, from: u.from }); if (w.cuts) w.cuts.forEach(q => { if (gone[q.n] === undefined && !forts(s, q.n)) gone[q.n] = t0 + q.t; }); o[u.id] = t0 + w.time; }
    const clash = () => !!seen.cut && !!seen.rode && seen.rode.some(n => seen.cut.includes(n)); if (!later) return clash() ? null : o; let last = 0, due = s.due[s.round]; const use = useful8(s);
    // the first step after `last` at which somebody stands where a piece could be used on them
    const first = () => { let v = FAR; for (const p of use) { const end = gone[p.n] === undefined ? FAR : gone[p.n]; for (const q of walks) { const pos = q.w.pos, ns = q.w.ns, late = q.w.late; for (let i = 0; i < pos.length; i++) { const from = i ? q.t0 + i + (late ? late(i) : 0) : q.on ? 0 : q.t0; if (from >= v || from >= end) break; if (!p.at.has(ns[pos[i]])) continue; const to = i + 1 < pos.length ? q.t0 + i + (late ? late(i + 1) : 0) : FAR, at = Math.max(from, last + 1); if (at <= to && at < end && at < v) { v = at; break; } } } } return v; };
    // when each round begins: somebody crosses its line, or its steps are up; one round a step
    for (let r = s.round; r < m.lines.length; r++) {
      let at = Math.max(1, due - s.t), over = FAR; for (const w of walks) { if (three && w.from !== r) continue; const t = w.on && !w.cross[r] ? 1 : w.t0 + Math.max(1, w.cross[r]); if (t < over) over = t; } if (over < at && !(r === s.round && s.could)) over = Math.max(over, first() + 1); if (over < at) at = over; if (at <= last) at = last + 1; last = at; due = s.t + at + ((three ? LEVERS.LAST.CLOCK : LEVERS.CLOCK)[r + 1] || FAR); let i = 0;
      for (const u of s.units) { if (u.out || u.from !== r + 1) continue; const w = walk(s, m, u, u.door, wires, seen), t = at + i++; if (!w) return null; walks.push({ t0: t, cross: w.cross, w, from: u.from }); o[u.id] = t + w.time; }
    }
    return clash() ? null : o;
  }
  /** One unit's undisturbed walk from corner n: {time, cross: steps until each round line}; null when it meets a roadblock to smash or comes near a trap that springs by itself (wires: the corners those reach). RUBBLE, GRIDLOCK and the scout's cutting are counted. */
  function walk(s, m, u, n, wires, seen) {
    const c = cls(u), F = field(s, c), rest = restOf(m, u), exit = F.goal, v = speed(c), bike = v > 1, stop = bike ? s.traps.filter(t => !t.cool).map(t => t.n) : null, key = bike ? n + 'B' + stop.join() : n; let w = F.ways.get(key);
    if (!w) {
      const ns = [n], es = []; let smash = false; for (let x = n; x !== exit && x !== m.exit;) { const l = flatNext(m, F, x); if (!l) return null; if (s.blocks.includes(l.e)) smash = true; x = l.to; ns.push(x); es.push(l.e); } const end = es.length, pos = [0]; let i = 0, climb = 0, over = false, stuck = 0;
      while (i < end) { if (stuck > 0) stuck--; else if (climb > 0) { if (!--climb) over = true; } else for (let k = 0; k < v && i < end; k++) { if (m.slow.has(es[i]) && !over) { climb = LEVERS.RUBBLE - 1; if (!climb) over = true; break; } over = false; i++; if (m.jam.has(ns[i])) { stuck = G.LEVERS.GRID_SLOW; break; } if (bike && stop.includes(ns[i])) break; } pos.push(i); } w = { ns, smash, time: pos.length - 1, cross: m.lines.map(q => { const i = pos.findIndex(k => rest[ns[k]] <= q); return i < 0 ? FAR : i; }), pos }; F.ways.set(key, w);
    }
    if (w.smash || wires && w.ns.some(x => wires.has(x))) return null; if (bike && stop.length && seen) { const l = w.ns.filter((x, i) => i && stop.includes(x)); if (l.length) seen.rode = (seen.rode || []).concat(l); } if (u.kind !== 'SCOUT' || !s.traps.length) return w;
    const stops = []; w.ns.forEach((x, i) => { if (i && x !== exit && s.traps.some(q => q.n === x && !q.found)) stops.push(w.pos.indexOf(i)); }); if (!stops.length) return w; if (seen) seen.cut = w.ns.filter((x, i) => i && x !== exit && s.traps.some(q => q.n === x && !q.found)); const late = t => LEVERS.CUT * stops.filter(q => q < t).length; return { time: w.time + late(w.time), cross: w.cross.map(t => t + late(t)), ns: w.ns, pos: w.pos, late, cuts: stops.map(t => ({ n: w.ns[w.pos[t]], t: t + late(t) + LEVERS.CUT })) };
  }
  /** Steps until each unit reaches the site if nothing more is done; in the last raid the place it goes to now, as if none of them fell. */
  function arrivals(s) {
    const o = {}, m = mapOf(s); let c = s;
    for (let t = 0; t < 250; t++) { const q = calm(c); if (q) { for (const k in q) if (o[k] === undefined) o[k] = t + q[k]; return o; } if (c === s) { c = copy(s); c.stone = true; } let left = 0; c.units.forEach(u => { if (u.out || o[u.id] !== undefined) return; if (inPlace(m, u)) o[u.id] = t; else left++; }); if (!left) break; advance(c); } return o;
  }
  /** Steps until the first unit reaches the site if nothing more is done. */
  function eta(s) { if (s.goals) return outlook(s).eta; const m = mapOf(s); let c = s; const inside = c => { for (const u of c.units) if (u.n === m.exit && !u.out && !u.back) return true; return false; }; for (let t = 0; t < 250; t++) { if (inside(c)) return t; const q = calm(c); if (q) { let v = 250; for (const k in q) if (q[k] < v) v = q[k]; return t + v; } if (c === s) c = copy(s); advance(c); } return 250; }
  /** The same as arrivals, one step at a time (the tests hold the short cut against this). */
  function slowArrivals(s) { const m = mapOf(s), c = copy(s), o = {}; c.stone = true; for (let t = 0; t < 250; t++) { let left = 0; c.units.forEach(u => { if (u.out || o[u.id] !== undefined) return; if (inPlace(m, u)) o[u.id] = t; else left++; }); if (!left) break; advance(c); } return o; }
  /** The last raid played on with nothing more done: {eta: steps until somebody stands in the HQ, falls: the step each site falls in, undefined when it does not before that}. */
  function outlook(s) {
    const m = mapOf(s), falls = s.goals.map(() => undefined); let c = s; for (let t = 0; t < 250; t++) {
      if (c.units.some(u => arrived(m, u))) return { eta: t, falls }; if (!standing(c).length) { const q = calm(c); if (q) { let v = 250; for (const k in q) if (q[k] < v) v = q[k]; return { eta: t + v, falls }; } } if (c === s) { c = copy(s); c.stone = false; } const was = c.goals; advance(c); if (c.goals !== was) c.goals.forEach((g, i) => { if (g.fell && !was[i].fell) falls[i] = t + 1; });
    } return { eta: 250, falls };
  }
  /** What burns in the next t steps, with the places falling as in falls: every place that stands burns 1. */
  function burnsIn(s, falls, t) { let v = 0; for (let k = 1; k <= t; k++) { let n = 1; s.goals.forEach((g, i) => { if (!g.fell && !(falls[i] < k)) n++; }); v += n * (k <= s.fast ? 2 : 1); } return v + num(s, 'LOADING', 'n') * Math.min(t, s.load); }
  /**
   * How the raid stands if nothing more is done: {eta, falls, val: what a report and the bots count: the steps until the site is reached, in the last raid the evidence that burns until the HQ is, safe: nobody gets there in time}.
   */
  function prospect(s) { if (!s.goals) { const e = eta(s); return { eta: e, falls: [], val: e, safe: e >= burnTime(s) }; } const o = outlook(s), val = burnsIn(s, o.falls, o.eta); return Object.assign(o, { val, safe: val >= s.ev }); }
  const lasts4 = s => s.goals ? prospect(s).val : eta(s);

  // ---- moves; each returns '' when done, or the reason why not ----
  /** Evidence: more every raid and more in a HARD one, and PER_CORP for every block they walk before your border. So a block on their way that is yours leaves that much less to burn. */
  const evidence = s => s.goals ? LEVERS.LAST.EVIDENCE + LEVERS.PER_CORP * s.streets.out + s.more : s.more + LEVERS.EVIDENCE[s.raid] + (s.hard ? LEVERS.HARD_EVIDENCE[s.raid] : 0) + LEVERS.PER_CORP * s.streets.out;
  /** The most that may be left for each band, worst band first: [66%, 75%, 83%, 92% burned]. */
  const bandsOf = s => LEVERS.BANDS.map(b => Math.floor(s.start * (1 - b) + 1e-6));
  /** The band this much left falls in: 0 under 66% burned, 1 to 4, 5 all burned. */
  const bandOf = (s, left) => left <= 0 ? 5 : bandsOf(s).reduce((k, most, i) => left <= most ? i + 1 : k, 0);
  /** The health a raid costs in a band by the old rule (GROW.RAID_COST null): a share of the full loss at this Heat, never nothing where it costs something. */
  const stepCost = (raid, band) => LEVERS.PART[band] ? Math.max(1, Math.round(LEVERS.FULL[raid] * LEVERS.PART[band])) : 0;
  /** The health the HQ loses with this much left (J2.10): a straight line between the marks of the bar, whole percent, at least 1 while anything is left. The one place a cost comes from. */
  function costOf(s, left) {
    const P = GROW.RAID_COST; if (left <= 0) return 0; if (!P) return stepCost(s.raid, bandOf(s, left)); const at = [s.start].concat(bandsOf(s), 0), n = Math.min(left, s.start); let i = 0; while (i < at.length - 2 && n <= at[i + 1]) i++;
    const wide = at[i] - at[i + 1], part = P[i + 1] + (wide > 0 ? (P[i] - P[i + 1]) * (n - at[i + 1]) / wide : 0); return Math.max(1, Math.round(LEVERS.FULL[s.raid] * part / 100));
  }
  /**
   * What happens if this much is left: {band, cost: health in percent; up: upgrades paid; leaves: lasting works you may build after it; back: health back; drop: upgrades lost; gone: the one who holds the site is lost}.
   * The health goes by every bit that is left (costOf), the rest by the band. One number for the health and one thing more at most. The loss is the same in a NORMAL and a HARD raid. After the last raid there is no upgrade to win or lose.
   */
  function fate(s, left) {
    const band = bandOf(s, left), last = s.raid >= LEVERS.RAIDS - 1, up = band === 5 ? s.hard ? 2 : 1 : band === 4 && s.hard ? 1 : 0;
    return { band, cost: costOf(s, left), up: last ? 0 : up, leaves: last ? 0 : s.hard && band === 5 ? 2 : 1, back: s.hard && band === 5 ? LEVERS.CLEAN_BACK : 0, drop: band === 1 && s.hard && !last && s.power.length ? 1 : 0, gone: band === 0 && s.hard && (!!s.who || (!s.goals || s.phase === 'crew') && s.crew.some(q => s.locks[q.sign] === undefined)) };
  }
  /** The evidence bar, from nothing left to everything: [{from, to: how much is left, share: burned, cost: with the most of it left, least: with the least, say: what else}], the first for all burned. */
  function zones(s) {
    const ups = n => '+' + n + (n === 1 ? ' UPGRADE' : ' UPGRADES'), most = [0].concat(bandsOf(s).reverse(), s.start);
    return [{ from: 0, to: 0, share: 1 }].concat(most.slice(1).map((to, i) => ({ from: most[i], to, share: i < 4 ? LEVERS.BANDS[3 - i] : 0 }))).map(z => { const f = fate(s, z.to); return Object.assign(z, { cost: f.cost, least: costOf(s, Math.min(z.to, z.from + 1)), band: f.band, say: [f.up ? ups(f.up) : '', f.leaves > 1 ? '+1 LASTING WORK' : '', f.back ? '+' + f.back + '% HEALTH' : '', f.drop ? 'UPGRADE LOST' : '', f.gone ? (s.who || 'HOLDER') + ' LOST' : ''].filter(x => x).join(', ') }); });
  }
  const save = s => { s.undo.push({ own: s.own, bag: s.bag, bricks: s.bricks, brickAt: s.brickAt, giftAt: s.giftAt, blocks: s.blocks, traps: s.traps, stock: Object.assign({}, s.stock), kit: Object.assign({}, s.kit), placed: Object.assign({}, s.placed), outside: s.outside, radio: s.radio, gifts: s.gifts, spare: s.spare, spareT: s.spareT, hired: s.hired, gates: s.gates, twin: s.twin, wires: s.wires }); };
  function undo(s) { const u = s.phase === 'plan' && s.undo.pop(); if (!u) return 'Nothing to take back.'; Object.assign(s, u); return ''; }
  /** Blocks of walking from the nearest unit on the map to every corner, as the streets stand: behind a roadblock is further away. */
  function walkFrom(s) {
    const m = mapOf(s), at = [...new Set(onMap(s).map(u => u.n))].sort((a, b) => a - b), key = 'W' + at.join() + '/' + textOf(s.blocks) + '/' + textOf(s.shut); let d = m.memo.get(key); if (d) return d;
    const no = new Set(s.blocks.concat(s.shut)); d = far(m.adj, at, e => no.has(e)); if (m.memo.size > 3000) m.memo.clear(); m.memo.set(key, d); return d;
  }
  const ahead = (s, n) => walkFrom(s)[n] >= LEVERS.AHEAD, late = d => (d < 1 ? 'A unit stands here' : 'A unit is 1 block away') + '. Pieces go at least ' + LEVERS.AHEAD + ' blocks of walking from every unit.';
  /** How many more pieces may go in the DMZ; a HACKER's extra one in the last raid only in the streets of these places. */
  const room = (s, places, ghost) => LEVERS.OUTSIDE + (ghost || 0) + (s.skill === 'HACKER' || s.goals && onDuty(s, 'HACKER', places).length ? LEVERS.SCAVENGE : 0) - s.outside;
  /** Why nothing may go on ground of this kind, or ''. extra: places there that do not count. */
  const noGround = (s, z, extra, places, ghost) => z === YOURS ? '' : z === CORP ? 'Corp ground. Pieces go on your own blocks or in the DMZ.' : room(s, places, ghost) < 1 && !extra ? 'No more in the DMZ: ' + (s.outside === 1 ? '1 piece' : s.outside + ' pieces') + ' a raid.' : '';
  /** How near to a unit a roadblock may go up: right at them when the MARKET throws it or with LAST MINUTE, while they walk. */
  const nearest = (s, e) => s.phase === 'run' && (s.market > 0 || late1(s)) || behind(s, e) ? 0 : LEVERS.AHEAD;
  /** COUNTERWEIGHT: whether street e lies behind them: somebody here has walked it, and nobody's way leads through it now. */
  const behind = (s, e) => { if (!lineOn(s, 'W_COUNTER', e)) return false; const q = mapOf(s).edges[e], is = (a, b) => a === q.a && b === q.b || a === q.b && b === q.a; return onMap(s).some(u => { for (let r = u.trail; r && r.p; r = r.p) if (is(r.n, r.p.n)) return true; return false; }) && !live(s).some(u => { const w = route(s, u); return w.some((n, i) => i > 0 && is(w[i - 1], n)); }); };
  /** Why a roadblock cannot stand on street e, whoever's ground it is, or ''. */
  function noBlock(s, e, near) {
    const q = mapOf(s).edges[e]; if (!q) return 'No such street.'; if (q.kind === 'works') return 'This street is closed: nobody gets through.'; if (q.kind === 'dead') return 'This street is gone for good.'; if (s.shut.includes(e)) return 'The container shuts this street.'; if (mapOf(s).steel.has(e)) return 'Your STEEL GATE stands here.'; if (s.blocks.includes(e)) return 'There is a roadblock here.'; { const w = walkFrom(s), d = Math.min(w[q.a], w[q.b]); if (d < (near === undefined ? nearest(s, e) : near)) return late(d); }
    const was = s.blocks; s.blocks = was.concat(e).sort((a, b) => a - b); const u = sealed(s); s.blocks = was; return u ? u.kind === 'TRUCK' ? 'The truck would have no way through.' : 'That seals the map. They need one way through.' : '';
  }
  /** Why a new roadblock cannot go up on street e, whose ground it is counted in, or ''. */
  const noNewBlock = (s, e, near) => { const m = mapOf(s); return noBlock(s, e, near) || (m.lane[e] === YOURS ? '' : noGround(s, m.lane[e], 0, s.goals ? placesAt(s, e) : null, ghostsOn(s, e))); };
  const LIVE = 'They walk. One held roadblock and one held trap a round can still go up.', late1 = s => s.power.includes('MINUTE');
  /** A SAPPER's own roadblock for street e in the last raid: the place whose it is, or -1. */
  function brickFor(s, e) { if (!s.goals || !s.bricks.some(n => n > 0)) return -1; const l = placesAt(s, e); return s.bricks.findIndex((n, i) => n > 0 && l.includes(now8(s, i))); }
  /** All roadblocks in hand, a SAPPER's own ones too. */
  const blocksLeft = s => s.stock.blocks + s.bricks.reduce((a, b) => a + b, 0) + walls8(s);
  /** QUICK DRAW and LONG SHOT: whether one more held piece may still go up this round, there. */
  const quick8 = (s, e) => !!s.lines && e !== undefined && behind(s, e), shot8 = (s, n) => (s.live.scope || 0) < LN.SCOPE && (n === undefined ? !!s.lines && !!s.lines.SCOPE : lineAt(s, 'SCOPE', n));
  /** Why no roadblock may be placed on street e for want of one, or ''. */
  function noneLeft(s, e) {
    const run = s.phase === 'run'; if (run && s.market > 0) return ''; if (run && s.live.block && !late1(s) && !quick8(s, e)) return LIVE; if (!run && late1(s) && s.placed.blocks.length >= LEVERS.MINUTE) return 'LAST MINUTE: only ' + LEVERS.MINUTE + ' roadblocks while you plan. The rest while they walk.';
    if (s.stock.blocks > 0 || e !== undefined && (brickFor(s, e) >= 0 || giftWall(s, e) >= 0)) return ''; if (walls8(s) > 0) return s.gifts.find(g => g.what === 'WALL').who + ' has a roadblock left, only for the streets round their post.'; if (blocksLeft(s) > 0) return 'Only the SAPPER has a roadblock left, for the streets of the ' + placeName(s, now8(s, s.bricks.findIndex(n => n > 0))) + '.'; return run ? 'You held no roadblock back.' : 'No roadblock left. Click a new one to take it back.';
  }
  /** What street e says to a new roadblock now: '' when it can go up. */
  const canBlock = (s, e) => noneLeft(s, e) || noNewBlock(s, e);
  /** A roadblock on street e: while you plan, or, once a round, one you held back while they walk. Again on a new one: take it back (planning only). */
  function block(s, e) {
    const run = s.phase === 'run', m = mapOf(s); if (s.phase !== 'plan' && !run) return 'Not now.'; const out = m.lane[e] !== YOURS;
    if (s.blocks.includes(e) && !m.steel.has(e)) { if (run || !s.placed.blocks.includes(e)) return 'This one stays where it is.'; save(s); s.blocks = s.blocks.filter(x => x !== e); s.placed.blocks = s.placed.blocks.filter(x => x !== e); if (s.brickAt[e] !== undefined) { const i = s.brickAt[e]; s.bricks = s.bricks.map((n, j) => j === i ? n + 1 : n); s.brickAt = Object.assign({}, s.brickAt); delete s.brickAt[e]; } else if (s.giftAt[e]) { s.gifts = s.gifts.concat(s.giftAt[e]); s.giftAt = Object.assign({}, s.giftAt); delete s.giftAt[e]; } else { s.stock.blocks++; if (s.hired.includes(e)) { s.spare++; s.hired = s.hired.filter(x => x !== e); } } if (out) s.outside--; return ''; }
    const no = canBlock(s, e); if (no) return no; const stall = run && s.market > 0, name = stall ? 'the MARKET' : 'a held ROADBLOCK', told = opening(s, name, { piece: 'WALL', e }), pass = run ? passing(s, e) : null, close = run && !s.ghost ? almost(s, { wall: e, pass }) : null; if (stall) { s.thrown = s.thrown.concat(e); heldAt(s, e, LEVERS.THROWN); } else if (run) { if (behind(s, e)) works(s, 'W_COUNTER', { e }, 'behind them'); else s.live.block = true; } else save(s);
    s.blocks = s.blocks.concat(e).sort((a, b) => a - b); s.placed.blocks = s.placed.blocks.concat(e); { const i = stall ? -1 : brickFor(s, e), g = stall ? -1 : giftWall(s, e); if (stall) s.market--; else if (g >= 0) { s.giftAt = Object.assign({}, s.giftAt, { [e]: s.gifts[g] }); if (run) works(s, s.gifts[g].id, { e }, 'their roadblock'); s.gifts = s.gifts.filter((_, j) => j !== g); } else if (i >= 0) { s.bricks = s.bricks.map((n, j) => j === i ? n - 1 : n); s.brickAt = Object.assign({}, s.brickAt, { [e]: i }); } else { if (s.spare >= s.stock.blocks) { s.spare--; s.hired = s.hired.concat(e); } s.stock.blocks--; } } if (out) s.outside++;
    if (run) { slam(s, e, pass, { wall: stall ? 'market' : 'held' }); told(close && close.say); } return '';
  }
  /** Whose trap t is and to which place of the last raid it belongs, as far as that is known. */
  const ownerOf = t => Object.assign({}, t.who ? { who: t.who } : {}, t.from !== undefined ? { from: t.from } : {}, t.buy ? { buy: true } : {});
  /** The trap on corner n, as a list. */
  const trapsAt = (s, n) => s.traps.filter(t => t.n === n);
  /** Why a new trap cannot go on corner n, whatever else stands there, or ''. */
  const noTrap = (s, n, kind) => { const m = mapOf(s), close = !!s.lines && !!m.nodes[n] && (kind === 'JAM' && tal(s, 'EXEC', { n, kind }) || onThem(s, n, kind)); return !m.nodes[n] ? 'No such corner.' : n === m.exit && m.goals ? 'This is your HQ itself.' : isPlace(m, n) ? 'This is the site itself.' : !close && !ahead(s, n) ? late(walkFrom(s)[n]) : m.zone[n] === YOURS || onThem(s, n, kind) ? '' : noGround(s, m.zone[n], s.sites.RADIO, s.goals ? [placeAt(s, n)] : null, ghostsAt(s, n)); };
  /** Whether a trap of this kind on corner n would be one the RADIO MAST gives: in the DMZ, any kind your crew brings. */
  const gifted = (s, n, kind) => s.radio > 0 && mapOf(s).zone[n] === DMZ && (s.kit[kind] > 0 || kindsOf(s.crew).includes(kind)), canSet = (s, n, kind) => kitAt(s, n, kind) > 0 || giftTrap(s, n, kind) >= 0 || gifted(s, n, kind);
  /** Why no trap of this kind is left for corner n: in the last raid whose streets these are. */
  function noKit(s, n, kind) { if (!s.own || !(s.kit[kind] > 0)) return 'No ' + TRAP[kind].name + ' left.'; const i = placeAt(s, n), l = coverOf(s, i), at = i >= s.goals.length ? 'the HQ' : 'the ' + placeName(s, i); return l.length ? 'These are ' + l.join(' and ') + '\'s streets, round ' + at + ': no ' + TRAP[kind].name + ' left there.' : 'Nobody is at ' + at + ': no traps in its streets.'; }
  /** A trap of this kind on corner n: while you plan, or once a round one you held back. Again on a new one: take it back (planning only). */
  /** OVERRIDE: whether a BLACKOUT laid on corner n lies right on a unit. */
  const onThem = (s, n, kind) => kind === 'DARK' && !!s.lines && tal(s, 'OVERRIDE', { n, kind }) && s.units.some(u => !u.out && u.n === n);
  /** QUICK DRAW: a held JAM that goes up beside the one trap a round; FOREMAN: the trap that came back. */
  const more8 = (s, n, kind) => !!s.lines && (kind === 'JAM' && tal(s, 'QUICK', { n, kind }) || (s.live.hand || 0) > 0);
  function trap(s, n, kind) {
    const run = s.phase === 'run', m = mapOf(s); if (s.phase !== 'plan' && !run) return 'Not now.'; const here = trapsAt(s, n), out = m.zone[n] !== YOURS;
    if (here.length) {
      const old = here[0], i = s.placed.traps.findIndex(x => x.n === n); const back8 = !run && i < 0 && !old.cool && !old.wired && !!s.lines && tal(s, 'TRANSF', old); if (run || i < 0 && !back8) return 'This one stays where it is.'; save(s); if (back8) works(s, 'TRANSF', { n }, 'back in hand'); if (old.gift) s.gifts = s.gifts.concat(old.gift); if (!old.free && !old.gift) { s.kit[old.kind]++; s.stock.traps++; if (old.buy) s.spareT = Object.assign({}, s.spareT, { [old.kind]: (s.spareT[old.kind] || 0) + 1 }); if (old.who) s.bag = s.bag.concat(Object.assign({ kind: old.kind, who: old.who }, old.from !== undefined ? { from: old.from } : {})); if (old.from !== undefined) s.own = s.own.map((o, i) => i === old.from ? Object.assign({}, o, { [old.kind]: o[old.kind] + 1 }) : o); } s.traps = s.traps.filter(t => t !== old); if (old.twin && i >= 0) s.twin++; if (old.wired) s.wires++;
      if (old.free) s.radio++; else if (out && !s.sites.RADIO && !old.over && !s.old.traps.includes(n)) s.outside = Math.max(0, s.outside - 1); s.placed.traps = s.placed.traps.filter((_, j) => j !== i); return '';
    }
    if (run && s.live.trap && !late1(s) && !shot8(s, n) && !more8(s, n, kind)) return LIVE; const free = gifted(s, n, kind), gi = free ? -1 : giftTrap(s, n, kind), gift = gi >= 0 ? s.gifts[gi] : null;
    if (s.stock.traps < 1 && !free && !gift) return run ? 'You held no trap back.' : 'No trap left to set. Click a new one to take it back.'; const no = noTrap(s, n, kind); if (no) return no; if (!canSet(s, n, kind)) return TRAP[kind] ? noKit(s, n, kind) : 'Pick a trap first.'; const over8 = onThem(s, n, kind); if (run) { if (more8(s, n, kind) && s.live.trap) { if (kind === 'JAM' && tal(s, 'QUICK', { n, kind })) works(s, 'QUICK', { n }, 'one more goes up'); else s.live.hand--; } else if (s.live.trap && !late1(s)) { s.live.scope = (s.live.scope || 0) + 1; works(s, 'SCOPE', { n }, 'one more goes up'); } s.live.trap = true; } else save(s); if (gift) { if (run) works(s, gift.id, { n }, 'their ' + TRAP[kind].name); s.gifts = s.gifts.filter(g => g !== gift); } const from = !free && !gift && s.own ? s.own.findIndex((o, i) => o[kind] > 0 && now8(s, i) === placeAt(s, n)) : -1;
    const mine = free || gift ? undefined : s.bag.find(q => q.kind === kind && (from < 0 ? q.from === undefined : q.from === from)); if (mine) s.bag = s.bag.filter(q => q !== mine);
    const buy = !free && !gift && !mine && from < 0 && (s.spareT[kind] || 0) >= spare(s, kind); if (buy) s.spareT = Object.assign({}, s.spareT, { [kind]: s.spareT[kind] - 1 });
    s.traps = s.traps.concat(Object.assign({ n, kind, found: false, cool: 0 }, free ? { free: true } : {}, over8 && out ? { over: true } : {}, gift ? { gift, who: gift.who } : {}, from >= 0 ? { from } : {}, mine ? { who: mine.who } : {}, buy ? { buy: true } : {})).sort(byCorner); if (from >= 0) s.own = s.own.map((o, i) => i === from ? Object.assign({}, o, { [kind]: o[kind] - 1 }) : o); s.placed.traps = s.placed.traps.concat({ n, kind }); if (free) s.radio--; else { if (!gift) { s.kit[kind]--; s.stock.traps--; } if (out && !s.sites.RADIO && !over8) s.outside++; } return '';
  }
  /** DOUBLE UP: doubles the trap you placed on corner n this round, or takes that back while you plan. */
  function twin(s, n) {
    if (s.phase !== 'plan' && s.phase !== 'run') return 'Not now.'; if (!s.power.includes('DOUBLE')) return 'You do not have DOUBLE UP.'; const t = trapsAt(s, n)[0]; if (!t) return 'No trap here.'; if (!s.placed.traps.some(q => q.n === n)) return 'Only a trap you placed this round.';
    if (t.twin && s.phase === 'run') return 'It is doubled already.'; if (!t.twin && s.twin < 1) { const k = atRank(LEVERS.TWINS, rank(s, 'DOUBLE')); return k > 1 ? k + ' traps a round, and they are doubled already.' : 'One trap a round.'; } if (s.phase === 'plan') save(s); s.twin += t.twin ? 1 : -1; s.traps = s.traps.map(q => q === t ? Object.assign({}, q, { twin: !t.twin }) : q); return '';
  }
  /** TRIPWIRES: wires the trap on corner n for the raid, or takes that back while you plan. */
  function wire(s, n) {
    if (s.phase !== 'plan' && s.phase !== 'run') return 'Not now.'; if (!s.power.includes('WIRES')) return 'You do not have TRIPWIRES.'; const t = trapsAt(s, n)[0]; if (!t) return 'No trap here.'; if (t.wired && (s.phase === 'run' || t.live)) return 'It is wired already.';
    if (!t.wired && s.wires < 1) return 'One trap a raid.'; if (s.phase === 'plan') save(s); s.wires += t.wired ? 1 : -1; s.traps = s.traps.map(q => { if (q !== t) return q; const c = Object.assign({}, q, { wired: true }); if (t.wired) delete c.wired; return c; }); return '';
  }
  /** The STEEL GATE street e belongs to: {es: its streets, open, opens, shuts: how often it still can}, or undefined. */
  const gateAt = (s, e) => s.gates.find(g => g.es.includes(e));
  /** Why the STEEL GATE on street e cannot be opened or shut now, or ''. */
  function noGate(s, e) {
    const g = gateAt(s, e), m = mapOf(s), often = LEVERS.GATE_ROUND ? ' this round.' : ' this raid.'; if (!g) return 'No STEEL GATE here.'; if (s.phase !== 'plan' && s.phase !== 'run') return 'Not now.'; if (!g.open) return !g.es.some(x => s.blocks.includes(x)) ? 'The truck broke it open.' : g.opens > 0 ? '' : 'You have opened it already' + often;
    if (g.shuts < 1) return 'You have shut it already' + often; const w = walkFrom(s), d = Math.min(...g.es.map(x => Math.min(w[m.edges[x].a], w[m.edges[x].b]))); if (s.phase === 'plan' && d < LEVERS.AHEAD) return late(d); const was = s.blocks; s.blocks = was.concat(g.es).sort((a, b) => a - b); const u = sealed(s); s.blocks = was; return u ? 'That seals the map. They need one way through.' : '';
  }
  /** Opens or shuts the STEEL GATE on street e, both its streets at once. A street the truck broke open stays open. */
  function gate(s, e) {
    const no = noGate(s, e); if (no) return no; const g = gateAt(s, e), run = s.phase === 'run', shuts = g.open, told = opening(s, 'the STEEL GATE', { piece: 'GATE', e }); if (!run) save(s); const es = g.open ? g.es : g.es.filter(x => s.blocks.includes(x));
    s.gates = s.gates.map(q => q === g ? Object.assign({}, g, { es, open: !g.open, opens: g.opens - (g.open ? 0 : 1), shuts: g.shuts - (g.open ? 1 : 0) }) : q); s.blocks = g.open ? s.blocks.concat(es).sort((a, b) => a - b) : s.blocks.filter(x => !es.includes(x)); s.units.forEach(u => { if (u.smash && es.includes(u.smash.e)) u.smash = null; });
    if (run && shuts) { const m = mapOf(s), ends = new Set([].concat(...es.map(x => [m.edges[x].a, m.edges[x].b]))), n = num(s, 'GATEJAM', 'n'), near = num(s, 'GATEJAM', 'r'), us = onMap(s).filter(u => !inPlace(m, u) && (h => [...ends].some(x => h[x] <= near))(m.hop(u.n))); if (us.length >= LEVERS.CROWD) { const id = began(s, { gate: g.es[0] }), l = us.filter(u => stick(s, u, n, '')); if (l.length) happened(s, 'GATEJAM', id, { e: es[0] }, l, { len: n }); } } if (run) told(); return '';
  }
  /** They walk again. Notes what the best roadblock of this planning buys, for the report at the end. */
  function start(s) {
    if (s.phase !== 'plan') return 'Not now.'; if (!s.ghost && s.placed.blocks.length) { const v = lasts4(s), a1 = arrivals(s), was = s.blocks, us = live(s), l = s.placed.blocks.map(e => { s.blocks = was.filter(x => x !== e); const c = crowdLoss(us, arrivals(s), a1); return { v: v - lasts4(s), c }; }).sort((p, q) => q.c.all - p.c.all); s.blocks = was; s.acts.push({ name: 'a ROADBLOCK', bought: l[0].v, crowd: l[0].c.all, us: l[0].c.n, round: s.round, step: s.steps }); }
    if (wired(s)) s.traps = s.traps.map(t => t.wired ? Object.assign({}, t, { live: true }) : t); // from here on it stays wired
    s.phase = 'run'; s.undo = []; settle(s); return '';
  }
  /** Steps until all is burned, if nothing changes. */
  const burnTime = s => { if (s.goals) { const o = outlook(s); let t = 0; while (burnsIn(s, o.falls, t) < s.ev && t < 400) t++; return t; } let t = 0; const n = num(s, 'LOADING', 'n'); while (t + Math.min(t, s.fast) + n * Math.min(t, s.load) < s.ev) t++; return t; };
  /** They are too late: nobody can be there in time any more even if nothing more is done. All burns, and the raid is over at once; the page shows them running in. */
  function settle(s) { if (s.ghost || s.phase !== 'run' || (s.goals ? !prospect(s).safe : eta(s) < burnTime(s))) return false; s.safe = true; s.steps += burnTime(s); s.ev = 0; over(s); return true; }
  /** How many roadblocks may move this round: everybody one, a GUNNER at the site, GARAGES and LOOSE BARRICADES more. */
  const drives = s => LEVERS.DRIVES + LEVERS.GARAGE * (s.sites.GARAGE || 0) + (s.goals ? LEVERS.GUNNER_DRIVES * onDuty(s, 'GUNNER').length : has(s, 'GUNNER') ? LEVERS.GUNNER_DRIVES : 0) + (s.power.includes('LOOSE') ? LEVERS.LOOSE : 0);
  /** Whether the move from street e to street to is a GUNNER's own in the last raid, in their streets: who, or null. */
  const gunnerFor = (s, e, to) => { if (!s.goals) return null; const a = placesAt(s, e), l = placesAt(s, to).filter(i => a.includes(i)), q = onDuty(s, 'GUNNER', l).find(x => s.gunned.filter(y => y === x.sign).length < LEVERS.GUNNER_DRIVES); return q ? q.sign : null; };
  /** The moves left this round: {free: anywhere, own: [{who, i: place}] a GUNNER's one more in their streets of the last raid}. */
  function movesLeft(s) { const d = s.goals ? onDuty(s, 'GUNNER') : [], own = d.filter(q => s.gunned.filter(y => y === q.sign).length < LEVERS.GUNNER_DRIVES).map(q => ({ who: q.sign, i: placeOf(s, q) })); return { free: Math.max(0, drives(s) - LEVERS.GUNNER_DRIVES * d.length - (s.moved - s.gunned.length)), own }; }
  /** Why roadblock e cannot be moved now, wherever to, or ''. */
  function noMove(s, e) { if (s.phase !== 'run') return 'Roadblocks move only while they walk.'; if (!s.blocks.includes(e)) return 'No roadblock here.'; if (mapOf(s).steel.has(e)) return 'The STEEL GATE stays where it is.'; const l = movesLeft(s); if (l.free > 0 || l.own.some(q => placesAt(s, e).includes(q.i))) return ''; return l.own.length ? 'Only ' + l.own.map(q => q.who).join(' and ') + ' may move one more, in the streets of the ' + l.own.map(q => placeName(s, q.i)).join(' and ') + '.' : 'You have moved ' + s.moved + ' this round.'; }
  /** How many blocks a roadblock moves at most. */
  const driveFar = (s, e) => (s.power.includes('LOOSE') ? LEVERS.LOOSE_FAR : LEVERS.DRIVE_FAR);
  /** How many blocks street b is from street a: 1 when they meet. */
  const apart = (s, a, b) => { const m = mapOf(s), p = m.edges[a], q = m.edges[b], h = m.hop(p.a), k = m.hop(p.b); return 1 + Math.min(h[q.a], h[q.b], k[q.a], k[q.b]); };
  /** Whoever stands at an end of street e is held n steps. */
  function heldAt(s, e, n) { const q = mapOf(s).edges[e]; let k = 0; onMap(s).forEach(u => { if ((u.n === q.a || u.n === q.b) && !u.back && stick(s, u, n, '')) k++; }); return k; }
  /** Puts roadblock e on street to, while they walk; as far from them as any other. */
  function drive(s, e, to) {
    const most = drives(s); if (s.phase !== 'run' || !most) return 'Roadblocks move only while they walk.'; if (s.moved >= most) return 'You have moved ' + most + ' this round.'; const own = gunnerFor(s, e, to); if (s.goals && !own && s.moved - s.gunned.length >= most - LEVERS.GUNNER_DRIVES * onDuty(s, 'GUNNER').length) return movesLeft(s).own.length ? 'Only ' + movesLeft(s).own.map(q => q.who).join(' and ') + ' may move one more, in the streets of the ' + movesLeft(s).own.map(q => placeName(s, q.i)).join(' and ') + '.' : 'You have moved ' + s.moved + ' this round.'; if (!s.blocks.includes(e)) return 'No roadblock here.'; if (mapOf(s).steel.has(e)) return 'The STEEL GATE stays where it is.'; if (s.blocks.includes(to)) return 'There is a roadblock here.'; if (!mapOf(s).edges[to]) return 'No such street.'; if (apart(s, e, to) > driveFar(s, e)) return 'Too far: a roadblock moves ' + driveFar(s, e) + ' blocks at most.';
    const was = s.blocks, out = mapOf(s).lane[e] !== YOURS && s.outside > 0 ? 1 : 0, told = opening(s, 'a moved ROADBLOCK', { piece: 'WALL', e: to }); s.blocks = was.filter(x => x !== e); s.outside -= out; const H = s.power.includes('LOOSE') ? atRank(LEVERS.LOOSE_HOLD, rank(s, 'LOOSE')) : 0, no = noNewBlock(s, to, H ? 0 : undefined); if (no) { s.blocks = was; s.outside += out; return no; } const pass = passing(s, to); s.blocks = s.blocks.concat(to).sort((a, b) => a - b); s.units.forEach(u => { if (u.smash && u.smash.e === e) u.smash = null; }); if (mapOf(s).lane[to] !== YOURS) s.outside++; s.moved++; if (s.hired.includes(e)) s.hired = s.hired.map(x => x === e ? to : x); if (own) s.gunned = s.gunned.concat(own); if (H) heldAt(s, to, H);
    slam(s, to, pass, { wall: 'moved' }); told(); return '';
  }
  /** Whether a sprung trap could be made ready again now: a FIXER who holds the site, once a raid. */
  const canAgain = s => s.phase === 'run' && (s.goals ? onDuty(s, 'FIXER').some(q => !s.mended.includes(q.sign)) : has(s, 'FIXER') && !s.rearmed);
  /** The FIXER of the last raid who can still do that for corner n, or undefined. */
  const fixerFor = (s, n) => onDuty(s, 'FIXER', [placeAt(s, n)]).find(q => !s.mended.includes(q.sign));
  /** Who would do that for corner n. */
  const mender = (s, n) => s.goals ? (q => q && q.sign)(fixerFor(s, n)) : s.who;
  /** The corners with a sprung trap that could be made ready again. */
  const sprungAt = s => [...new Set(s.traps.filter(t => t.cool).map(t => t.n).concat(s.fired.map(t => t.n).filter(n => !s.traps.some(q => q.n === n))))].filter(n => (!s.goals || fixerFor(s, n)) && !(s.lines && owns(s, mender(s, n), 'HAGGLE'))).sort((a, b) => a - b);
  /** HAGGLER: the corners with a ready trap that could be turned into another kind now. */
  const turnAt = s => !s.lines || !canAgain(s) ? NONE : s.traps.filter(t => !t.cool && !t.wired && owns(s, mender(s, t.n), 'HAGGLE')).map(t => t.n);
  /** HAGGLER: turns the ready trap on corner n into another kind, once a raid, instead of making one ready. */
  function retool(s, n, kind) {
    if (!turnAt(s).includes(n)) return s.phase !== 'run' ? 'Only while they walk.' : !canAgain(s) ? 'The FIXER has done that already this raid.' : 'No ready trap here for a HAGGLER.'; const t = trapsAt(s, n)[0]; if (!KINDS.includes(kind)) return 'No such trap.'; if (kind === t.kind) return 'It is one already.'; const q = mender(s, n);
    s.traps = s.traps.map(x => { if (x !== t) return x; const y = Object.assign({}, x, { kind }); delete y.side; return y; }); works(s, 'HAGGLE', { n }, 'now ' + TRAP[kind].name); forget(s, n); if (s.goals) s.mended = s.mended.concat(q); else s.rearmed = true; return '';
  }
  /** RUN may name the trap on corner n again. */
  const forget = (s, n) => { delete s.seen['t' + n]; };
  /** Makes the sprung trap on corner n ready again: the FIXER, once a raid. */
  function rearm(s, n) {
    if (s.goals ? !onDuty(s, 'FIXER').length : !has(s, 'FIXER')) return 'This trap is sprung.'; if (canAgain(s) && s.lines && !s.goals && owns(s, s.who, 'HAGGLE') || s.goals && s.lines && canAgain(s) && fixerFor(s, n) && owns(s, fixerFor(s, n).sign, 'HAGGLE')) return 'HAGGLER: this FIXER turns a ready trap into another kind instead.'; if (!canAgain(s)) return s.phase === 'run' ? 'The FIXER has done that already this raid.' : 'Not now.'; if (!sprungAt(s).includes(n)) return s.goals && s.fired.some(t => t.n === n) ? 'Not in the FIXER\'s streets.' : s.traps.some(t => t.n === n) ? 'It is ready already.' : 'Nothing sprung here.';
    if (s.traps.some(t => t.n === n)) s.traps = s.traps.map(t => t.n === n ? Object.assign({}, t, { cool: 0 }) : t); else { const f = s.fired.filter(t => t.n === n).slice(-1)[0]; s.traps = s.traps.concat(Object.assign({ n, kind: f.kind, found: false, cool: 0 }, f.twin ? { twin: true } : {}, ownerOf(f))).sort(byCorner); s.fired = s.fired.filter(t => t !== f); }
    if (s.lines) { const q = mender(s, n); if (q && owns(s, q, 'W_FOREMAN')) { const x = trapsAt(s, n)[0]; if (!x.wired) { s.traps = s.traps.filter(y => y !== x); s.kit = Object.assign({}, s.kit, { [x.kind]: s.kit[x.kind] + 1 }); s.stock = Object.assign({}, s.stock, { traps: s.stock.traps + 1 }); s.bag = s.bag.concat(Object.assign({ kind: x.kind }, x.who ? { who: x.who } : {})); if (x.buy) s.spareT = Object.assign({}, s.spareT, { [x.kind]: (s.spareT[x.kind] || 0) + 1 }); s.live.hand = (s.live.hand || 0) + 1; works(s, 'W_FOREMAN', { n }, 'back in hand'); } } }
    forget(s, n); if (s.goals) s.mended = s.mended.concat(fixerFor(s, n).sign); else s.rearmed = true; return '';
  }
  /** FIELD REFIT: whether trap t may be moved to the next corner now; once a round. */
  const canRefit = (s, t) => s.phase === 'run' && !!s.lines && !s.live.refit && !t.cool && !t.wired && tal(s, 'REFIT', t);
  /** REWIRE: puts the ready trap of corner n on corner to while they walk, by the rules for placing one. */
  function rewire(s, n, to) {
    const t = trapsAt(s, n)[0], m = mapOf(s), refit = s.phase === 'run' && !!t && canRefit(s, t) && m.adj[n].some(l => l.to === to); if (s.phase !== 'run' || s.rewire < 1 && !refit) return s.phase === 'run' && t && canRefit(s, t) ? 'FIELD REFIT: only to the next corner.' : 'Burn the card REROUTE first.'; if (!t) return 'No trap here.'; if (t.cool) return 'Only a trap that is ready.'; if (trapsAt(s, to).length) return 'A trap stands here already.'; if (s.goals && t.from !== undefined && placeAt(s, to) !== now8(s, t.from)) return 'It stays in the streets of the ' + placeName(s, now8(s, t.from)) + '.'; const out = m.zone[n] !== YOURS && !s.sites.RADIO && s.outside > 0 ? 1 : 0; s.outside -= out; const no = noTrap(s, to, t.kind); if (no) { s.outside += out; return no; }
    if (m.zone[to] !== YOURS && !s.sites.RADIO) s.outside++; s.traps = s.traps.map(q => q === t ? (x => { delete x.side; return x; })(Object.assign({}, q, { n: to, found: false })) : q).sort(byCorner); s.units.forEach(u => { if (u.n === n) u.cut = 0; }); if (refit) { s.live.refit = true; works(s, 'REFIT', { n: to }, 'moved here'); } else s.rewire--; forget(s, n); forget(s, to); return '';
  }
  const spent = (s, f) => f.type === 'OVERPASS' ? s.dropped >= s.drops || s.shut.includes(f.edges[0]) : s.used.includes(f.i);
  /** Everything you can still spring, the FREIGHT YARD apart: traps as {trap: corner}, street features as {feature: number}. */
  function ready(s) { return s.traps.filter(t => !t.wired).map(t => ({ trap: t.n })).concat(mapOf(s).features.filter(f => !spent(s, f)).map(f => ({ feature: f.i }))); }
  /** Holds unit u n steps, by what; false when it is held that long already. */
  function stick(s, u, n, by) { if (u.out || n <= u.hold) return false; u.hold = n; u.firm = false; u.span = n; u.by = by; return true; }
  // ---- combos: read from the table ----
  const NONE = [], tagged = (u, k, id) => !!u.got && u.got.includes(k + id), stuck = u => u.hold > 0 || u.jam > 0;
  /** Stopped: something shut stands before unit u on its usual way, or it is busy smashing a roadblock. */
  function stopped(s, u) { if (u.back || u.n < 0) return false; if (u.smash && !u.smash.climb) return true; const m = mapOf(s), l = flatNext(m, field(s, cls(u)), u.n); return !!l && (s.closedN[l.to] > 0 || s.closedE[l.e] > 0); }
  /** A new piece goes off: its number, by which its combos are told apart. x: what it was, for the family rank that gives it back. */
  function began(s, x) { s.springs++; s.did = s.did.concat(Object.assign({ id: s.springs, step: s.steps }, x)); return s.springs; }
  /** Notes a combo that happened: one entry for each spring and kind, whoever comes later is added. No unit is caught twice by the same combo of one spring. */
  function happened(s, kind, id, where, us, more) {
    if (barred(s, kind)) return;
    us.forEach(u => { u.got = (u.got || NONE).concat(kind + id); });
    if (s.combo) { const i = s.combo.findIndex(c => c.kind === kind && c.id === id), ids = us.map(u => u.id); if (i < 0) s.combo = s.combo.concat(Object.assign({ kind, id, step: s.steps, round: s.round, us: ids }, where, more)); else { const c = s.combo[i]; s.combo = s.combo.map((q, j) => j === i ? Object.assign({}, c, { us: c.us.concat(ids.filter(x => !c.us.includes(x))) }, more && more.len ? { len: Math.max(c.len || 0, more.len) } : {}) : q); } }
    if (s.lines && isNamed(kind) && s.chained !== s.round && us.some(u => lineAt(s, 'COMBO', u.n))) { s.chained = s.round; s.stock = Object.assign({}, s.stock, { blocks: s.stock.blocks + LN.COMBO }); works(s, 'COMBO', { n: us.find(u => lineAt(s, 'COMBO', u.n)).n }, LN.COMBO + ' roadblocks back'); }
    const f = COMBO[kind].fam; if (rank(s, f) >= LEVERS.RANKS && !s.paid.includes(f)) giveBack(s, f, id);
  }
  /** A trap comes back to the hand, to whoever brought it. */
  function toHand(s, x) { s.kit = Object.assign({}, s.kit, { [x.kind]: s.kit[x.kind] + 1 }); s.stock = Object.assign({}, s.stock, { traps: s.stock.traps + 1 }); const at = x.from !== undefined && s.own; if (at) s.own = s.own.map((o, i) => i === x.from ? Object.assign({}, o, { [x.kind]: o[x.kind] + 1 }) : o); if (x.who) s.bag = s.bag.concat(Object.assign({ kind: x.kind, who: x.who }, at ? { from: x.from } : {})); }
  /** Rank III of a family: the first of its combos in a raid gives its piece back: a trap to the hand, to be laid again, the wired one ready again where it lies. */
  function giveBack(s, f, id) {
    const x = s.did.find(q => q.id === id); if (!x) return; if (x.trap !== undefined) { const t = s.traps.find(q => q.n === x.trap); if (t ? !t.cool : !s.fired.some(q => q.n === x.trap && q.id === id)) return; if (t) { s.traps = s.traps.map(q => q === t ? Object.assign({}, q, { cool: 0 }) : q); forget(s, x.trap); } else { s.fired = s.fired.filter(q => q.id !== id); toHand(s, x); s.live = Object.assign({}, s.live, { trap: false }); } }
    else if (x.yard) s.yard++; else if (x.box) s.drops++; else if (x.bridge !== undefined) s.used = s.used.filter(q => q !== x.bridge); else if (x.gate !== undefined) s.gates = s.gates.map(q => q.es.includes(x.gate) ? Object.assign({}, q, { opens: q.opens + 1, shuts: q.shuts + 1 }) : q); else if (x.wall === 'market') s.market++; else if (x.wall === 'moved') s.moved--; else if (x.wall) { s.stock = Object.assign({}, s.stock, { blocks: s.stock.blocks + 1 }); s.live = Object.assign({}, s.live, { block: false }); } else return; s.paid = s.paid.concat(f);
  }
  /** What a combo needs, in the table's words. Where it is looked at: a trap in cast, a container in dropOn, a late roadblock in slam, a gate in gate, a bridge in spring, a run in advance. */
  const STATE = { STUCK: 'held by anything', TRUCK: 'a truck', BETWEEN: 'units between the two', FOAMTRUCK: 'a truck held by FOAM', STOPPED: 'something shut before them', DARK: 'units in the dark', LOSTVOICE: 'the commander on its corner, in the dark', DMZ: 'its corner in the DMZ, with a RADIO MAST', RUN: 'units on the run', RANOVER: 'units that ran back over it', CUTTING: 'a scout busy with another trap', DARKNEAR: 'its corner in the dark', STALL: 'a MARKET roadblock at a corner it reaches', BIKE: 'a bike', RUBBLE: 'units on RUBBLE', NEIGHBORS: 'the other trap, still holding, 1 block away', SMASHING: 'a truck smashing a roadblock beside it', FOAMED: 'sprung FOAM on or beside its corner', WALLED: 'a roadblock at its corner', TURNED: 'units turned back before', GRID: 'a gridlocked corner in the dark', COMMANDER: 'a free commander in the dark', TOUCHING: 'another BLACKOUT on or beside it', RIDING: 'a bike about to ride into it', PASSING: 'units about to pass', ATGATE: 'units at its ends', HARBOR: 'a HARBOR you hold' }, STATES = Object.keys(STATE);
  /** The corners within r blocks of any of these. */
  const round8 = (m, from, r) => { const h = from.map(n => m.hop(n)); return m.nodes.map(n => n.i).filter(n => h.some(d => d[n] <= r)); };
  /** Whom a trap reaches beyond its own corners: [{k: the combo, at: corners, n: more steps or blocks}]. */
  function wider(s, t, a) {
    const m = mapOf(s), o = [], kind = t.kind, add = (k, at) => barred(s, k) || o.push({ k, at: at.filter(n => !a.includes(n)), n: num(s, k, 'n') });
    if (kind === 'JAM' && s.dark.length && a.some(n => inDark(s, n))) add('PINNED', round8(m, [t.n], num(s, 'PINNED', 'r')).filter(n => inDark(s, n)));
    if ((kind === 'JAM' || kind === 'FOAM') && s.thrown.some(e => s.blocks.includes(e) && (a.includes(m.edges[e].a) || a.includes(m.edges[e].b)))) add('MARKETDAY', round8(m, a, num(s, 'MARKETDAY', 'r')));
    if (kind === 'ORDERS') { const c = s.dark.length && onMap(s).find(u => u.kind === 'COMMANDER' && a.includes(u.n) && inDark(s, u.n) && !u.back && !hears(s, u)); if (c) add('MUTINY', round8(m, [c.n], num(s, 'MUTINY', 'r'))); if (s.sites.RADIO && m.zone[t.n] === DMZ) add('CROSSED', m.nodes.map(n => n.i).filter(n => m.zone[n] === DMZ)); } return o;
  }
  /** Whether a scout busy with another trap stands near enough to this one. */
  const busy = (s, t, u) => !barred(s, 'BUSY') && u.kind === 'SCOUT' && u.cut > 0 && u.n !== t.n && mapOf(s).hop(t.n)[u.n] <= num(s, 'BUSY', 'r');
  /** The streets with a roadblock at these corners. */
  const wallsAt = (s, a) => { const m = mapOf(s); return s.blocks.filter(e => a.includes(m.edges[e].a) || a.includes(m.edges[e].b)); };
  /** What a CAR FIRE shuts: {area, len, pools: sprung FOAM it takes (WILDFIRE), walls: roadblocks that burn, wall: for how long, balked: trucks that would have smashed one meanwhile}. */
  function burns(s, t, a, len) {
    const m = mapOf(s), pools = barred(s, 'WILDFIRE') ? NONE : s.foams.filter(z => z.area.some(n => a.includes(n) || m.adj[n].some(l => a.includes(l.to)))), es = streets8(s, t), walls = wallsAt(s, a), L = pools.length ? len + num(s, 'WILDFIRE', 'n') : len, area = pools.length ? [...new Set(a.concat(...pools.map(z => z.area)))].filter(n => !isPlace(m, n) && !(es.length && a.includes(n) && !pools.some(z => z.area.includes(n)))).sort((x, y) => x - y) : es.length ? NONE : a, wall = len + num(s, 'BARRICADE', 'n');
    const balked = !walls.length || barred(s, 'BARRICADE') ? NONE : onMap(s).filter(u => { if (u.kind !== 'TRUCK' || u.back || u.smash && walls.includes(u.smash.e)) return false; const r = route(s, u); for (let i = 1; i < r.length && i <= wall - u.hold; i++) { const l = m.adj[r[i - 1]].find(q => q.to === r[i]); if (walls.includes(l.e)) return true; } return false; }); return { area, es, len: L, pools, walls, wall, balked };
  }
  /** What a BLACKOUT makes dark: {area, len, every, skip, joins: those it touches (CITY BLACKOUT)}. */
  function darkness(s, t, a, len) {
    const m = mapOf(s), q = darkOf(s, t), joins = barred(s, 'CITY') ? NONE : s.dark.filter(z => z.area.some(n => a.includes(n) || m.adj[n].some(l => a.includes(l.to)))); if (!joins.length) return Object.assign({ area: a, len, joins }, q); const top = joins.concat(q).sort((x, y) => y.skip / y.every - x.skip / x.every)[0];
    return { area: [...new Set(a.concat(...joins.map(z => z.area)))].sort((x, y) => x - y), len: Math.max(len, ...joins.map(z => z.len - z.age)) + num(s, 'CITY', 'n'), every: top.every, skip: top.skip, joins };
  }
  /**
   * What trap t would do to whom if it sprang now, the one place that says it: {a: its corners, L: its length, list: [{u, v: held or back so long, out, k: the combo that changes it, via: the combo that reaches it}], b: a fire, d: a blackout}. Only those it changes something for. times: how much longer (BOOMERANG).
   */
  function cast(s, t, more) { return cast8(s, t, more); }


  function cast8(s, t, more) {
    const a = reach(s, t), L = lasts(s, t) * (more || 1), kind = t.kind, m = mapOf(s), o = { a, L, list: [], b: null, d: null }, all = onMap(s), put = (u, v, k, via, out) => o.list.push({ u, v, k: k && barred(s, k) ? null : k, via, out: !!out }); if (!all.length && kind !== 'FIRE' && kind !== 'DARK') return o; const W = kind === 'DARK' || kind === 'FIRE' ? NONE : wider(s, t, a), by = u => a.includes(u.n) ? null : W.find(w => w.at.includes(u.n)), scout = all.find(u => busy(s, t, u));
    if (kind === 'FIRE') { const b = o.b = burns(s, t, a, L), walls = b.walls; all.forEach(u => { if (u === scout) return put(u, 0, 'BUSY', null, true); if (u.kind === 'TRUCK' && u.smash && !u.smash.climb && !barred(s, 'BACKFIRE') && walls.includes(u.smash.e)) return put(u, 0, 'BACKFIRE', null, true); if (b.pools.length && b.area.includes(u.n) && u.hold < b.len) put(u, b.len, 'WILDFIRE', null); }); return o; }
    if (kind === 'DARK') { const d = o.d = darkness(s, t, a, L), grid = m.jam.size && a.some(n => m.jam.has(n)) && !s.dark.some(z => z.area.some(n => m.jam.has(n))); all.forEach(u => { if (u === scout) put(u, 0, 'BUSY', null, true); else if (grid && u.jam > 0) put(u, u.jam + G.LEVERS.GRID_SLOW * (num(s, 'SIGNALS', 'x') - 1), 'SIGNALS', null); else if (d.area.includes(u.n) && (u.kind === 'TRUCK' || darker(s, u.n, d, d.len))) put(u, 0, null, null); }); return o; }
    const on = all.filter(u => a.includes(u.n) || W.length > 0 && by(u)), is = id => !!s.lines && tal(s, id, t), here = s.lines ? on.filter(u => a.includes(u.n) && u !== scout) : NONE, one = kind === 'JAM' && is('W_DEADSHOT') ? first8(s, here) : null; if (kind === 'JAM' && here.length && is('VETHANDS')) on.push(...through8(s, t.n, a, here.filter(u => u.n === t.n))); if (kind === 'ORDERS' && is('W_LINES')) on.push(...all.filter(u => u.hold > 0 && !on.includes(u) && lineAt(s, 'W_LINES', u.n)));
    const goes0 = kind === 'ORDERS' || doorLike(s, kind) ? movable(s, on, kind === 'ORDERS') : null, every = goes0 && kind === 'ORDERS' && is('SWARMTAC') ? goes0.filter(u => a.includes(u.n)).sort((x, y) => (d => d(x) - d(y))(u => restOf(m, u)[u.n]) || x.id - y.id).filter((_, i) => i % LN.SWARM_PART) : NONE, goes = every.length ? goes0.filter(u => !every.includes(u)) : goes0, side = kind === 'ORDERS' && s.lines ? sideOf(s, t) : -1;
    if (scout && !on.includes(scout)) on.push(scout);
    on.sort((x, y) => x.id - y.id).forEach(u => {
      if (u === scout) return put(u, 0, 'BUSY', null, true); if (one && u !== one && a.includes(u.n)) return; const w = by(u), via = w ? w.k : null, plus = w ? w.n : 0;
      if (kind === 'ORDERS') { const most = thrown(u); if (u.ram || !goes.includes(u)) return; if (u.kind === 'TRUCK' && u.hold > 0 && u.by === 'FOAM' && !barred(s, 'HIJACK')) return put(u, Math.min(most, L), 'HIJACK', via); const k = stopped(s, u) ? 'STAMPEDE' : s.dark.length && inDark(s, u.n) ? 'PANIC' : null, v = Math.min(most, (k === 'STAMPEDE' ? L * num(s, k, 'x') : k === 'PANIC' ? L + num(s, k, 'n') : L) + plus); const tr = side >= 0 && a.includes(u.n) ? sideTrail(s, t, u, v) : null; if (u.kind === 'TRUCK') { const q = ramming(s, u, v, tr), h = q ? q.far : Math.ceil(v / LEVERS.HALF); if (!u.aim && (q || u.back < h)) { put(u, h, k, via); Object.assign(o.list[o.list.length - 1], { aim: q, tr }); } return; } if (u.back < v) { put(u, v, k, via); o.list[o.list.length - 1].tr = tr; } return; }
      if (goes) { const v = Math.min(thrown(u), doorBack(s) * (u === one ? LN.W_DEADSHOT : 1) + plus); if (goes.includes(u) && u.back < v) put(u, v, null, via); return; }
      if (kind === 'FOAM' && u.kind === 'BIKE' && !barred(s, 'WIPEOUT')) return put(u, 0, 'WIPEOUT', via, true); const k = kind !== 'FOAM' ? null : u.kind === 'TRUCK' ? 'TAILBACK' : m.slow.size && m.adj[u.n].some(l => m.slow.has(l.e)) ? 'MUD' : null, v = L * (UNIT[u.kind].marks[kind] === 2 ? LEVERS.TWICE : 1) * (k === 'MUD' ? num(s, k, 'x') : 1) * (u === one ? LN.W_DEADSHOT : 1) + (k === 'TAILBACK' ? num(s, k, 'n') : 0) + plus; if (kind === 'FOAM' && u.kind !== 'TRUCK' && is('NECRO')) { const g = v * LN.NECRO; if ((u.goo || 0) < g) { put(u, g, k, via); o.list[o.list.length - 1].slow = true; } return; } if (kind === 'FOAM' && u.hold > 0 && is('AFTER')) return put(u, v + u.hold, k, via); if (u.hold < v) put(u, v, k, via);
    }); return o;
  }
  /** The farthest FALSE ORDERS throw unit u. */
  const thrown = u => u.kind === 'BIKE' ? LEVERS.THROW_BIKE : LEVERS.THROW;
  /** The first roadblock truck u would pass on the way it came, v blocks back at most: {e, n: the corner it rams it from, far: blocks to there}, or null. One in the street itself, or one at a corner it comes to; never a STEEL GATE. */
  function ramming(s, u, v, trail) { const m = mapOf(s), wall = e => s.blocks.includes(e) && !m.steel.has(e); let t = trail || u.trail; for (let i = 0; t && i <= v; i++, t = t.p) { if (i) { const l = m.adj[t.n].find(q => wall(q.e)); if (l) return { e: l.e, n: t.n, far: i }; } else if (t.p) { const l = m.adj[t.n].find(q => q.to === t.p.n && wall(q.e)); if (l) return { e: l.e, n: t.n, far: 0 }; } } return null; }
  /** Those a container on street e takes out: the one it hits, and with it everybody stuck on the street or CRUSH's blocks round it, the nearest first, CRUSHED at most. */
  function victims(s, e) { const one = crushed(s, e), m = mapOf(s), q = m.edges[e], h = m.hop(q.a), k = m.hop(q.b), r = num(s, 'CRUSH', 'r'); const far = u => Math.min(h[u.n], k[u.n]), l = onMap(s).filter(u => u === one || !barred(s, 'CRUSH') && stuck(u) && !u.back && far(u) <= r); return l.length <= LEVERS.CRUSHED ? l : l.slice().sort((x, y) => (y === one) - (x === one) || far(x) - far(y) || x.id - y.id).slice(0, LEVERS.CRUSHED).sort((x, y) => x.id - y.id); }
  /** Blocks from corner n to the nearest place that still stands. */
  const toPlace = (s, n) => { const m = mapOf(s); return Math.min(m.rest[n], ...standing(s).map(g => m.hop(g.n)[n])); };
  /** The corners between street e, shut behind them, and a roadblock b nearer to the site; none when they are more than r blocks apart. */
  function between(s, e, b, r) { const m = mapOf(s), E = m.edges[e], B = m.edges[b], near = (q, n) => Math.min(m.hop(q.a)[n], m.hop(q.b)[n]), d = Math.min(near(E, B.a), near(E, B.b)); if (d > r || Math.min(toPlace(s, B.a), toPlace(s, B.b)) >= Math.min(toPlace(s, E.a), toPlace(s, E.b))) return NONE; return m.nodes.map(n => n.i).filter(n => !isPlace(m, n) && near(E, n) + near(B, n) === d); }
  /** Who stands between a container on street e and a roadblock ahead of it. */
  function boxed(s, e, b) { const r = num(s, 'BOXED', 'r'), at = new Set([].concat(...(b === undefined ? s.blocks : [b]).map(x => between(s, e, x, r)))); return at.size ? onMap(s).filter(u => at.has(u.n) && !u.back && !u.out) : NONE; }
  /** BOXED IN: a container on street e, with every roadblock ahead of it (or only wall b, when that comes second). */
  function boxIn(s, e, b, id) { const n = num(s, 'BOXED', 'n'), us = boxed(s, e, b).filter(u => stick(s, u, n, '')); if (us.length) happened(s, 'BOXED', id, { e: b === undefined ? e : b }, us, { len: n }); }
  /** Who is about to pass street e: it lies on their usual way, SOON blocks ahead at most: [{u, i: blocks to its far end}]. */
  function passing(s, e) { const m = mapOf(s), q = m.edges[e], o = [], h = m.hop(q.a), k = m.hop(q.b); onMap(s).forEach(u => { if (u.back || Math.min(h[u.n], k[u.n]) >= LEVERS.SOON) return; const r = route(s, u); for (let i = 1; i < r.length && i <= LEVERS.SOON; i++) if (r[i - 1] === q.a && r[i] === q.b || r[i - 1] === q.b && r[i] === q.a) { o.push({ u, i, r }); return; } }); return o; }
  /** A roadblock has gone up on street e while they walk; pass: who was about to go through. SPILL first, then SLAMMED SHUT for the rest; and BOXED IN behind a container. */
  function slam(s, e, pass, x) {
    const id = began(s, x), bikes = pass.filter(q => q.u.kind === 'BIKE').map(q => q.u), done = [];
    if (bikes.length) { const n = num(s, 'SPILL', 'n'), b = num(s, 'SPILL', 'b'), hit = bikes.filter(u => stick(s, u, n, '')), rest = pass.filter(q => !bikes.includes(q.u) && bikes.some(k => q.r.slice(0, 3).includes(k.n))).map(q => q.u).filter(u => stick(s, u, b, '')); done.push(...bikes, ...rest); if (hit.length) { happened(s, 'SPILL', id, { e }, hit.concat(rest), { len: n }); } }
    if (pass.length >= LEVERS.SLAM) { const n = num(s, 'SLAMMED', 'n'), us = pass.map(q => q.u).filter(u => !done.includes(u) && stick(s, u, n, '')); if (us.length) happened(s, 'SLAMMED', id, { e }, us, { len: n }); }
    s.shut.forEach(c => boxIn(s, c, e, id));
  }
  /** RADIO SILENCE: a free commander stands in the dark and somebody near would have heard it. Once for each BLACKOUT. */
  function silence(s) { if (barred(s, 'SILENCE')) return; s.dark.forEach(z => { if (z.mute) return; const c = s.units.find(u => u.kind === 'COMMANDER' && free(u) && z.area.includes(u.n)); if (!c) return; const h = mapOf(s).hop(c.n); if (!s.units.some(u => u !== c && !u.out && u.n >= 0 && h[u.n] <= LEVERS.COMMAND)) return; s.dark = s.dark.map(q => q === z || q.id === z.id ? Object.assign({}, q, { mute: true, len: q.len + num(s, 'SILENCE', 'n') }) : q); happened(s, 'SILENCE', z.id, { n: c.n }, [c], { len: z.len - z.age }); }); }
  /** Those beside somebody taken out by combo k are stuck, at the ranks where it says so. */
  function splash(s, k, outs) { const n = num(s, k, 'n'); if (!n || !outs.length) return; const h = outs.map(u => mapOf(s).hop(u.n)); onMap(s).forEach(u => { if (!u.back && h.some(d => d[u.n] <= 1)) stick(s, u, n + (k === 'WIPEOUT' ? u.hold : 0), 'FOAM'); }); }
  /** Before a roadblock or gate moves while they walk: returns what to call when it has, which notes what that bought, in s.said for the page. */
  function opening(s, name, piece) {
    if (s.phase !== 'run' || s.ghost) return () => {}; const n9 = s.springs; const n0 = s.combo ? s.combo.length : 0, a0 = arrivals(s), p0 = prospect(s), us = live(s); return close => {
      const a1 = arrivals(s), p1 = prospect(s), bought = p1.val - p0.val, combos = s.combo ? s.combo.slice(n0) : [], crowd = crowdLoss(us, a0, a1), round = longRound(s, us, a0, a1); s.said = { name, bought, combos, line: combos.filter(c => isNamed(c.kind)).concat(combos.filter(c => !isNamed(c.kind))).map(comboSay).concat(round, lossSay(s, crowd, p0, p1, p1.safe) || (combos.length ? '' : 'They keep their way.'), close || '').filter(x => x).join(' ') }; s.acts.push(Object.assign({ name, bought, crowd: crowd.all, us: crowd.n, lost: crowd.all, out: 0, round: s.round, step: s.steps }, piece || {}, { two: helper(s, combos, n9) })); settle(s);
    };
  }
  /** What the crowd lost: {n: how many come later, all: their steps later in all, one: the id when it is only one}. Those taken out are told apart. */
  function crowdLoss(us, a0, a1) { const l = us.filter(u => !u.out && later(a0, a1, u.id) > 0); return { n: l.length, all: l.reduce((v, u) => v + later(a0, a1, u.id), 0), one: l.length === 1 ? l[0] : null }; }
  /** The steps of a report, never twice the same: the whole crowd's, and what the first one lost. */
  function lossSay(s, c, p0, p1, safe) {
    const bought = p1.val - p0.val, gain = () => { if (!s.goals) return bought > 0 ? 'You gain ' + steps(bought) + '.' : ''; for (let i = 0; i < s.goals.length; i++) { const a = p0.falls[i], b = p1.falls[i]; if (!s.goals[i].fell && a !== undefined && !(b <= a)) return 'The ' + placeName(s, i) + (b === undefined ? ' holds until they are in the HQ.' : ' stands ' + steps(b - a) + ' longer.'); } return p1.eta > p0.eta ? 'They reach the HQ ' + steps(p1.eta - p0.eta) + ' later.' : ''; }; return [c.n > 1 ? people(c.n) + ' lose ' + steps(c.all) + ' between them.' : c.n && !safe && (s.goals ? !gain() : c.all !== bought) ? unitName(c.one) + ' loses ' + steps(c.all) + '.' : '', safe ? 'Nobody gets there in time now.' : gain()].filter(x => x).join(' ');
  }
  /** Shutting the last street on a column that has walked deep: its line, or ''. */
  function longRound(s, us, a0, a1) { const m = mapOf(s), l = us.filter(u => !u.out && u.n >= 0 && !u.back && (s.goals ? restOf(m, u)[u.n] <= (m.lines[u.from] || m.lines[1]) : m.rest[u.n] <= m.lines[0]) && later(a0, a1, u.id) - u.hold >= LEVERS.ROUND_STEPS); return l.length < LEVERS.ROUND_US ? '' : 'LONG WAY ROUND: ' + people(l.length) + ' walked in deep for nothing.'; }
  /** Those of list that can be sent back: no truck unless trucks says so (FALSE ORDERS), and nobody who hears a free commander (one who is sent back too says nothing). */
  function movable(s, list, trucks) { const com = list.filter(u => u.kind === 'COMMANDER' && !hears(s, u, list)); return list.filter(u => (trucks || u.kind !== 'TRUCK') && !hears(s, u, com)); }
  /** How many blocks a REVOLVING DOOR turns them back. */
  const doorBack = s => atRank(LEVERS.DOOR_BACK, rank(s, 'DOOR'));
  /** Sends units back n blocks; whatever they were doing is dropped. wave: the order they follow, so that PASS IT ON takes nobody along twice. all: trucks and those who hear the commander too. */
  function turn(s, list, n, wave, all, run) { const go = all ? list : movable(s, list); if (!wave) wave = ++s.wave; go.forEach(u => { u.herd = u.lone = u.pass = false; u.run = run || 0; u.ram = 0; u.turned = true; u.aim = null; u.back = Math.max(n, u.back); u.turn = n; u.wave = wave; u.smash = null; u.over = -1; if (u.cut) { u.cut = 0; s.traps = s.traps.map(x => x.n === u.n ? Object.assign({}, x, { found: false }) : x); } }); return go; }
  /** The unit a container on street e would hit: of those whose next block it is a truck, bike or commander first. */
  function crushed(s, e) { const l = under(s, e); return l.find(u => SPECIAL.includes(u.kind)) || l[0]; }
  /** The streets a unit walks in its next step: a bike two of them. P: the planner of its kind. */
  function strides(s, P, u) { const m = mapOf(s), o = [], stop = halting(s, m); let n = u.n; for (let k = 0; k < speed(cls(u)) && n !== goalOf(m, u); k++) { const l = P.next(n, k); if (!l) break; o.push(l); if (s.blocks.includes(l.e) || m.slow.has(l.e) && u.over !== l.e) break; n = l.to; if (stop(n)) break; } return o; }
  /** The units that walk street e in their next step, held ones too. */
  function under(s, e) { const m = mapOf(s), q = m.edges[e], h = m.hop(q.a), k = m.hop(q.b), on = onMap(s).filter(u => Math.min(h[u.n], k[u.n]) < speed(cls(u))); if (!on.length) return on; const P = plans(s); return on.filter(u => !u.back && !u.cut && (u.smash ? u.smash.e === e : strides(s, P(u), u).some(l => l.e === e))); }
  /** Whether anybody's way leads through street e. */
  const heading = (s, e) => { const m = mapOf(s), q = m.edges[e]; return live(s).some(u => { const w = route(s, u), i = w.indexOf(q.a); return i >= 0 && (w[i + 1] === q.b || w[i - 1] === q.b); }); };
  /** The units that walk onto one of these corners, or over this street, in the next len steps if nothing is done; stand: only those who stand there at the end of a step. Read off the raid itself, played on. */
  function walkers(s, len, at, street, stand) {
    const m = mapOf(s), ends = street === undefined ? at : [m.edges[street].a, m.edges[street].b], h = ends.map(n => m.hop(n)), near = live(s).filter(u => h.some(d => d[spotOf(s, u)] <= (len + 1) * speed(cls(u)))); if (!near.length) return [];
    const c = copy(s), got = new Set(), hit = (from, to) => street === undefined ? at.includes(to) : ends.includes(from) && ends.includes(to) && from !== to;
    for (let k = 0; k < len; k++) { const was = c.units.map(u => ({ tr: u.trail, back: u.back > 0 })); advance(c); near.forEach(u => { const q = c.units[u.id], w = was[u.id]; if (got.has(u.id) || q.out || q.trail === w.tr) return; if (stand) { if (at.includes(q.n) && !inPlace(m, q)) got.add(u.id); return; } if (w.back) { for (let t = w.tr; t && t !== q.trail; t = t.p) if (t.p && hit(t.n, t.p.n)) got.add(u.id); } else for (let t = q.trail; t && t !== w.tr; t = t.p) if (hit(t.p ? t.p.n : -1, t.n)) got.add(u.id); }); } return near.filter(u => got.has(u.id));
  }
  // ---- the shapes talents give to traps (J2.12; growth.js says what each does) ----
  /** The way from corner n to the nearest place they are after, on foot. */
  const way8 = (s, n) => { const l = s.goals ? standing(s).map(g => field(s, 'F' + g.n)) : []; return l.length ? l.reduce((a, b) => b.d[n] < a.d[n] ? b : a) : field(s, 'F'); };
  /** Corner n and the next k down the street, on their way from there. */
  function down(s, n, k) { const m = mapOf(s), F = way8(s, n), o = [n]; for (let x = n; k > 0; k--) { const l = flatNext(m, F, x); if (!l || isPlace(m, l.to)) break; x = l.to; o.push(x); } return o; }
  const union8 = (...l) => [...new Set([].concat(...l))].sort((a, b) => a - b), wide8 = (m, l) => union8(...l.map(n => area(m, n, 0)));
  /** The corners a BLACKOUT round corner n makes dark: {r: blocks round, line: BAD WIRING}. */
  const darkArea = (s, n, q) => q.line ? wide8(mapOf(s), down(s, n, 2 * q.r + LN.BADW)) : area(mapOf(s), n, q.r), joined8 = (fix, a) => fix ? union8(fix, a) : a;
  /** Who of these is nearest to where they are going, or undefined. */
  const first8 = (s, l) => { const m = mapOf(s), d = u => restOf(m, u)[u.n]; return l.slice().sort((a, b) => d(a) - d(b) || a.id - b.id)[0]; };
  const round9 = (s, t) => t.kind === 'DARK' && s.power.includes('NIGHT') ? LEVERS.NIGHT_REACH : t.kind === 'FIRE' && s.power.includes('BONFIRE') ? LEVERS.BONFIRE : LEVERS.REACHES[t.kind] + (t.twin && t.kind === 'JAM' ? 1 : 0);
  /** The corners of trap t by itself. */
  function shape8(s, t) {
    const m = mapOf(s), r = round9(s, t), n = t.n, is = id => tal(s, id, t); if (!s.lines) return area(m, n, r); let a;
    if (t.kind === 'JAM' && is('RANGEFINDER')) a = union8(wide8(m, down(s, n, LN.RANGEFINDER)), area(m, n, r)); else if (t.kind === 'FOAM' && is('CQB')) a = wide8(m, down(s, n, LN.CQB)); else if (t.kind === 'DARK') a = darkArea(s, n, { r, line: is('BADW') }); else if (t.kind === 'FIRE' && is('W_WRECK')) a = down(s, n, LN.W_WRECK + r).sort((x, y) => x - y); else a = area(m, n, t.kind === 'ORDERS' && is('SWARMTAC') ? LN.SWARMTAC : r);
    if (t.kind === 'FOAM' && is('CHAINB')) { const from = s.fires.map(z => z.area.concat(z.n)).concat(s.fuses.map(z => [z.t.n]), s.traps.filter(q => q.kind === 'FIRE' && !q.cool).map(q => [q.n])), used = new Set(); for (let go = true; go;) { go = false; from.forEach((l, i) => { if (used.has(i) || !l.some(x => a.includes(x))) return; used.add(i); go = true; a = union8(a, ...l.map(x => area(m, x, 1))); }); } }
    return a;
  }
  /** RESONANCE: the ready FOAM and CAR FIRE on the corners beside trap t that spring together with it. */
  const matesOf = (s, t) => !s.lines || t.kind !== 'FOAM' && t.kind !== 'FIRE' || t.wired || !tal(s, 'RESON', t) ? NONE : s.traps.filter(q => q !== t && q.n !== t.n && (q.kind === 'FOAM' || q.kind === 'FIRE') && !q.cool && !q.wired && mapOf(s).hop(t.n)[q.n] === 1 && tal(s, 'RESON', q));
  /** The corners trap t works on. */
  const reach = (s, t) => { if (t.wide) return t.wide; const a = shape8(s, t), l = matesOf(s, t); return l.length ? union8(a, ...l.map(q => shape8(s, q))) : a; };
  /** How long trap t works, or how far back it sends them. */
  const lasts = (s, t) => { let v = trapLen(s, t.kind, t.twin); if (!s.lines) return v; v += smallAt(s, t.kind, t.n); if (t.kind === 'JAM' && tal(s, 'RANGEFINDER', t)) v = Math.max(1, Math.ceil(v * LN.RANGE_PART)); if (t.kind === 'FIRE' && tal(s, 'SHRAPNEL', t)) v *= LN.FUSE_X; if (t.kind === 'FIRE' && tal(s, 'W_WRECK', t)) v *= LN.WRECK_X; return t.kind === 'ORDERS' ? Math.min(LEVERS.THROW, v) : v; };
  /** WRECKER: the streets trap t shuts, or none. */
  const streets8 = (s, t) => { if (t.kind !== 'FIRE' || !s.lines || !tal(s, 'W_WRECK', t)) return NONE; const m = mapOf(s), l = down(s, t.n, LN.W_WRECK + round9(s, t)); return l.slice(1).map((n, i) => m.adj[l[i]].find(q => q.to === n).e); };
  /** SHRAPNEL: whether trap t burns on a fuse. */
  const fused = (s, t) => t.kind === 'FIRE' && !!s.lines && tal(s, 'SHRAPNEL', t);
  /** VETERAN HANDS: with the last of a group on these corners, all the others of that group who came through corner n. */
  function through8(s, n, a, on) {
    const o = []; [...new Set(on.map(u => u.from))].forEach(g => { const us = live(s).filter(u => u.from === g && !on.includes(u)); if (us.some(u => !a.includes(u.n) && route(s, u).includes(n))) return; us.forEach(u => { if (u.n < 0 || inPlace(mapOf(s), u)) return; for (let r = u.trail; r; r = r.p) if (r.n === n) { o.push(u); return; } }); }); return o;
  }
  /** GHOST: the corners beside n that FALSE ORDERS there can send them to: not on their way, no place of yours; the one that leads furthest off first, where they come from last. */
  function sides(s, n) {
    const m = mapOf(s), F = way8(s, n), f = flatNext(m, F, n), from = new Set(onMap(s).filter(u => u.n === n && u.trail && u.trail.p).map(u => u.trail.p.n)); if (!from.size) live(s).forEach(u => { const r = route(s, u), i = r.indexOf(n); if (i > 0) from.add(r[i - 1]); });
    return m.adj[n].filter(l => F.cost[l.e] && !isPlace(m, l.to) && !(f && l.to === f.to)).sort((a, b) => from.has(a.to) - from.has(b.to) || F.d[b.to] - F.d[a.to] || a.to - b.to).map(l => l.to);
  }
  const sideOf = (s, t) => { if (t.kind !== 'ORDERS' || !s.lines || !tal(s, 'W_GHOST', t)) return -1; const l = sides(s, t.n); return l.includes(t.side) ? t.side : l.length ? l[0] : -1; };
  /** The way down that side street, k blocks: straight on where that is possible. */
  function sideWay(s, n, to, k) {
    const m = mapOf(s), F = way8(s, n), o = [n, to], N = i => m.nodes[i]; while (o.length <= k) { const b = o[o.length - 1], a = o[o.length - 2], dx = N(b).x - N(a).x, dy = N(b).y - N(a).y, on = l => ((N(l.to).x - N(b).x) * dx + (N(l.to).y - N(b).y) * dy) / (Math.hypot(N(l.to).x - N(b).x, N(l.to).y - N(b).y) || 1), l = m.adj[b].filter(q => F.cost[q.e] && !o.includes(q.to) && !isPlace(m, q.to)).sort((x, y) => on(y) - on(x) || x.to - y.to)[0]; if (!l) break; o.push(l.to); } return o;
  }
  /** The same as a trail unit u can run down, as they run back the way they came. */
  function sideTrail(s, t, u, k) { const l = sideWay(s, t.n, sideOf(s, t), k); let back = u.trail; for (let i = 1; i < l.length; i++) back = { n: l[i], p: back }; for (let i = l.length - 2; i >= 0; i--) back = { n: l[i], p: back }; return back; }
  /** GHOST: chooses the side street for the FALSE ORDERS on corner n: the corner it leads to. */
  function aim(s, n, to) {
    if (s.phase !== 'plan' && s.phase !== 'run') return 'Not now.'; const t = trapsAt(s, n)[0]; if (!t || t.cool) return 'No ready trap here.'; if (sideOf(s, t) < 0) return 'These are no FALSE ORDERS of a GHOST.'; if (!sides(s, n).includes(to)) return 'Only a side street of this corner that they do not take anyway.'; if (s.phase === 'plan') save(s);
    s.traps = s.traps.map(q => q === t ? Object.assign({}, q, { side: to }) : q); forget(s, n); return '';
  }
  /** OVERSEER: every copied trap that still lies ready turns into the kind that has just sprung. */
  function follow(s, kind) { if (!s.lines) return; const fix = new Set(s.crew.filter(q => q.kind === 'FIXER').map(q => q.sign)); if (!fix.size) return; const is = q => q.kind !== kind && !q.cool && !q.wired && fix.has(q.who) && tal(s, 'OVERSEER', q); if (!s.traps.some(is)) return; s.traps = s.traps.map(q => { if (!is(q)) return q; const y = Object.assign({}, q, { kind }); delete y.side; works(s, 'OVERSEER', { n: q.n }, 'now ' + TRAP[kind].name); forget(s, q.n); return y; }); }
  const forts = (s, n) => !!s.lines && s.traps.some(t => t.n === n && tal(s, 'FORT', t));


  /** Whether a JAM turns people back (REVOLVING DOOR). */
  const doorLike = (s, kind) => kind === 'JAM' && s.power.includes('DOOR');
  /** Whether a trap works on those who walk in later. */
  const gateLike = (s, kind) => kind === 'FIRE' || doorLike(s, kind);
  /** How a BLACKOUT slows: skip of every so many steps are lost. */
  const darkOf = (s, t) => { const n = rank(s, 'NIGHT'); if (!n) return t.twin ? { every: 4, skip: 3 } : { every: 2, skip: 1 }; const every = atRank(LEVERS.NIGHT_EVERY, n); return t.twin ? every > 2 ? { every, skip: 2 } : { every: 4, skip: 3 } : { every, skip: 1 }; };
  /** Whether one more BLACKOUT would cost a step on corner n that those there already do not. */
  function darker(s, n, q, len) { const had = s.dark.filter(z => z.area.includes(n)); if (!had.length) return true; for (let k = 0; k < len; k++) if (k % q.every < q.skip && !had.some(z => z.age + k < z.len && (z.age + k) % z.every < z.skip)) return true; return false; }
  /** The units trap t would change something for now: held, sent back, taken out or in the dark. */
  const caught = (s, t) => cast(s, t).list.map(q => q.u);
  /** The steps a bridge on street e stays up; ran: those it cuts off (CUT OFF). */
  function raising(s, e) { const ran = onMap(s).filter(u => u.ran && u.ran.includes(e) && u.n >= 0), len = bridgeLen() + num(s, 'CUTOFF', 'n'), l = ran.length && !barred(s, 'CUTOFF') ? walkers(s, len, null, e).filter(u => ran.includes(u)) : NONE; return l.length ? { len, ran: l } : { len: bridgeLen(), ran: NONE }; }
  /**
   * The units x would do something to if it were used now; the one rule for what can be sprung, what RUN stops for and what TRIPWIRES spring on. A trap: those it catches, and those who would walk into what it shuts or into its dark. A bridge: those who would cross it meanwhile.
   * A container: those whose next block is its street (it hits one of them), and those stuck there.
   */
  function affected(s, x) {
    if (s.lines && x.trap !== undefined) { const t = trapsAt(s, x.trap)[0], l = t ? matesOf(s, t) : NONE; if (l.length) { const wide = reach(s, t), ids = new Set([t, ...l].flatMap(q => affected8(s, { trap: q.n }, Object.assign({}, q, { wide })).map(u => u.id))); return s.units.filter(u => ids.has(u.id)); } } return affected8(s, x);
  }
  /** The same for one piece alone. t0: the trap as it goes off; lit: its fuse has burned down. */
  function affected8(s, x, t0, lit) {
    if (s.lines && !lit && x.trap !== undefined) { const t = t0 || trapsAt(s, x.trap)[0]; if (t && fused(s, t)) { const c = copy(s); c.ghost = true; c.traps = c.traps.filter(q => q.n !== t.n); for (let k = 0; k < LN.FUSE; k++) advance(c); const ids = affected8(c, x, t, true).map(u => u.id); return s.units.filter(u => ids.includes(u.id)); } }
    const m = mapOf(s), box = e => { const l = under(s, e); if (!l.length) return victims(s, e); const v = victims(s, e), n = num(s, 'BOXED', 'n'), b = boxed(s, e).filter(u => u.hold < n); return s.units.filter(u => l.includes(u) || v.includes(u) || b.includes(u)); }; if (x.yard !== undefined) return box(x.yard); if (x.feature !== undefined) { const f = m.features[x.feature]; return f.type === 'BRIDGE' ? walkers(s, raising(s, f.edges[0]).len, null, f.edges[0]) : box(f.edges[0]); }
    const t = t0 || trapsAt(s, x.trap)[0]; if (!t) return []; const c = cast(s, t), on = c.list.map(q => q.u), both = l => l.length ? s.units.filter(u => on.includes(u) || l.includes(u)) : on; if (t.kind === 'DARK') { let k = c.d.len - 1; while (k % c.d.every >= c.d.skip) k--; return both(k > 0 ? walkers(s, k, c.d.area, undefined, true).filter(u => !inDark(s, u.n)) : []); }
    if (t.kind === 'FIRE') return both(walkers(s, c.b.len, c.b.area).concat(c.b.balked, ...c.b.es.map(e => walkers(s, c.b.len, null, e)))); if (t.kind !== 'JAM' || s.lines && open8(s, t) && !tal(s, 'PIERCE', t)) return on; const door = doorLike(s, t.kind); return both(walkers(s, c.L, c.a).filter(u => !(door && (u.kind === 'TRUCK' || hears(s, u)))));
  }
  /** Whether a JAM leaves its corner open: DEADSHOT, AP ROUNDS and OVERPENETRATION. */
  const open8 = (s, t) => !!s.lines && (tal(s, 'W_DEADSHOT', t) || !doorLike(s, 'JAM') && (tal(s, 'AP', t) || tal(s, 'PIERCE', t)));
  /** Whether a TRIPWIRE trap springs now: somebody it catches, or, for one that shuts its corner, somebody who walks in with the next step. */
  function trips(s, t) {
    if (!s.traps.includes(t) && !s.traps.some(q => q.n === t.n && !q.cool)) return false; if (caught(s, t).length) return true; if (t.kind !== 'FIRE' && !doorLike(s, t.kind)) return false; const b8 = t.kind === 'FIRE' ? burns(s, t, reach(s, t), 1) : null, a = b8 ? b8.area : reach(s, t), m = mapOf(s), h = m.hop(t.n), near = onMap(s).filter(u => h[u.n] <= 5 && !u.hold && !u.back && !u.cut && !u.smash && !u.jam && !a.includes(u.n) && !(t.kind === 'JAM' && (u.kind === 'TRUCK' || hears(s, u)))); if (!near.length) return false; const P = plans(s); return near.some(u => strides(s, P(u), u).some(l => (a.includes(l.to) || !!b8 && b8.es.includes(l.e)) && !s.blocks.includes(l.e)));
  }
  /** Whether shutting street e for good would leave somebody no way. off: with this roadblock removed. */
  const seals = (s, e, off) => { const c = copy(s); c.blocks = s.blocks.filter(x => x !== e && x !== off); c.shut = c.shut.concat(e); return !!sealed(c); };
  /** The roadblocks of which one has to go before a container may shut street e; empty when none is in the way, or none would help. */
  const openers = (s, e) => seals(s, e) ? s.blocks.filter(x => x !== e && !mapOf(s).steel.has(x) && !seals(s, e, x)) : [];
  /** Whether street e lies in reach of your FREIGHT YARD's container: its middle, YARD meters from the site at most. */
  const inYard = (s, e) => { const m = mapOf(s), q = m.edges[e], a = m.nodes[q.a], b = m.nodes[q.b]; return [m.exit].concat(standing(s).map(g => g.n)).some(n => { const z = m.nodes[n]; return Math.hypot((a.x + b.x) / 2 - z.x, (a.y + b.y) / 2 - z.y) <= LEVERS.YARD; }); };
  /** Why springing x now would do nothing, or ''. x: {trap: corner}, {feature: number} or {yard: street, off: the roadblock you remove for it}. */
  function why(s, x) {
    if (s.phase !== 'run') return 'Not now.'; const m = mapOf(s);
    if (x.yard !== undefined) {
      const q = m.edges[x.yard]; if (!s.sites.FREIGHT) return s.places.some(p => p.kind === 'FREIGHT') ? 'Nobody stands at your FREIGHT YARD.' : 'You hold no FREIGHT YARD.'; if (s.yard < 1) return 'Your FREIGHT YARD has dropped its container.'; if (!q) return 'No such street.'; if (q.kind === 'works' || q.kind === 'dead') return 'Nobody gets through here anyway.'; if (s.shut.includes(x.yard)) return 'A container shuts this street already.'; if (!inYard(s, x.yard)) return 'Out of reach of the FREIGHT YARD.'; if (!victims(s, x.yard).length && !heading(s, x.yard)) return 'Nobody is heading down this street.';
      if (!seals(s, x.yard)) return ''; const l = openers(s, x.yard); return !l.length ? 'That would leave them no way through, whatever you remove.' : l.includes(x.off) ? '' : 'Choose a roadblock to remove first, or they have no way through.';
    }
    if (x.feature !== undefined) {
      const f = m.features[x.feature]; if (!f) return 'Nothing here.'; if (f.type === 'BRIDGE') return s.used.includes(f.i) ? s.sites.HARBOR ? 'This bridge has been raised this round.' : 'This bridge has been raised once already.' : affected(s, x).length ? '' : heading(s, f.edges[0]) ? 'Too early: it would be down again before they get there.' : 'Nobody is heading for this bridge.';
      if (spent(s, f)) return s.shut.includes(f.edges[0]) ? 'The container is down here.' : 'No container left.'; return !victims(s, f.edges[0]).length && !heading(s, f.edges[0]) ? 'Nobody is heading down this street.' : seals(s, f.edges[0]) ? 'That would leave them no way through.' : '';
    }
    const t = trapsAt(s, x.trap)[0]; if (!t) return 'Nothing here.'; if (t.wired) return t.cool ? 'Set again in ' + steps(t.cool) + '.' : 'TRIPWIRES: it springs by itself.'; if (affected(s, x).length) return '';
    const a = reach(s, t), on = onMap(s).filter(u => a.includes(u.n)); if (gateLike(s, t.kind) && !on.length) return live(s).some(u => route(s, u).some(n => a.includes(n))) ? 'Too early: it would be open again before they get there.' : 'Nobody is heading through here.'; if (!on.length) return a.length > 1 ? 'Nobody is in reach yet.' : 'Nobody is on this corner yet.';
    if (t.kind === 'DARK') return 'They are in the dark already.'; if (t.kind === 'JAM' && !doorLike(s, 'JAM') || t.kind === 'FOAM') return 'They are held that long already.'; if (t.kind === 'FIRE') return 'They are past it. Nobody else walks in.'; return doorLike(s, t.kind) && on.every(u => u.kind === 'TRUCK') ? 'The truck is too heavy for a REVOLVING DOOR.' : on.some(u => (t.kind === 'ORDERS' || u.kind !== 'TRUCK') && hears(s, u)) ? 'They hear the commander and will not turn back. Hold it first.' : 'They are walking back already.';
  }
  /** The units a trap on corner n would do something to now. */
  const catchAt = (s, n) => affected(s, { trap: n });
  /** A container comes down on street e: it takes out one of those about to walk it, and whoever is stuck there, and shuts the street for good; off: the roadblock removed for it. Returns who was hit. */
  function dropOn(s, e, off, id) {
    const l = victims(s, e), m = mapOf(s); if (l.length > 1) happened(s, 'CRUSH', id, { e }, l); l.forEach(u => { u.out = true; }); const clear = x => { s.shut = s.shut.concat(x); s.blocks = s.blocks.filter(q => q !== x); s.units.forEach(q => { if (q.smash && q.smash.e === x) q.smash = null; if (q.over === x) q.over = -1; }); }; if (off !== undefined) { s.blocks = s.blocks.filter(q => q !== off); s.units.forEach(q => { if (q.smash && q.smash.e === off) q.smash = null; }); } clear(e);
    const trucks = l.filter(u => u.kind === 'TRUCK'); if (trucks.length && !barred(s, 'GOOD')) { const all = [e], n = num(s, 'GOOD', 'n'), mid = x => { const a = m.nodes[m.edges[x].a], b = m.nodes[m.edges[x].b]; return [(a.x + b.x) / 2, (a.y + b.y) / 2]; }, c = mid(e); if (n) m.edges.filter(q => !s.shut.includes(q.i) && !s.blocks.includes(q.i) && !['works', 'dead', 'tunnel'].includes(q.kind)).map(q => ({ e: q.i, d: Math.hypot(mid(q.i)[0] - c[0], mid(q.i)[1] - c[1]) })).sort((p, q) => p.d - q.d || p.e - q.e).slice(0, 8).forEach(q => { if (all.length <= n && !seals(s, q.e)) { clear(q.e); all.push(q.e); } }); s.wrecks = s.wrecks.concat(all); happened(s, 'GOOD', id, { e }, trucks, { len: all.length }); }
    boxIn(s, e, undefined, id); return l.map(u => u.id);
  }
  /** Springs x with no checks and no report (the bots look ahead with this). keep: the trap stays ready (BOOMERANG), x times as long. Returns the ids of the units it touched. */
  function spring(s, x, how) {
    const m = mapOf(s), hit = [], shutFor = (o, ks, t) => { const c = Object.assign({}, o); ks.forEach(k => { c[k] = Math.max(t, c[k] || 0); }); return c; }, add = u => { if (!hit.includes(u.id)) hit.push(u.id); };
    if (x.yard !== undefined) { s.could = true; s.yard--; return dropOn(s, x.yard, x.off, began(s, { yard: true })); }
    if (x.feature !== undefined) {
      const f = m.features[x.feature], e = f.edges[0]; s.could = true; s.used.push(f.i); if (f.type !== 'BRIDGE') { s.dropped++; return dropOn(s, e, undefined, began(s, { box: true })); }
      const id = began(s, { bridge: f.i }), b = raising(s, e); s.closedE = shutFor(s.closedE, f.edges, b.len); if (b.ran.length) { happened(s, 'CUTOFF', id, { e }, b.ran, { len: b.len, bridge: true }); b.ran.forEach(u => { u.ran = u.ran.filter(q => q !== e); }); } if (s.sites.HARBOR) { s.load = Math.max(s.load, b.len); happened(s, 'LOADING', id, { e }, [], { len: num(s, 'LOADING', 'n'), up: b.len }); } return hit;
    }
    const o = how || {}; let t = o.t || s.traps.find(q => q.n === x.trap && !q.cool); if (!t) return hit; s.could = true; const t9 = t, mates = o.t || o.wide || o.keep ? NONE : matesOf(s, t), wide = o.wide || (mates.length ? reach(s, t) : null); if (wide) t = Object.assign({}, t, { wide });
    if (!o.t && fused(s, t)) { // SHRAPNEL: it goes off when the fuse has burned down
      const ids = affected8(s, x, t).map(u => u.id), z = { t, left: LN.FUSE, id: began(s, Object.assign({ trap: t.n, kind: t.kind }, t.twin ? { twin: true } : {}, ownerOf(t))) }; worked(s, t); if (t.wired) s.traps = s.traps.map(q => q === t9 ? Object.assign({}, q, { cool: atRank(LEVERS.COOL, rank(s, 'WIRES')), found: false, sprung: true }) : q); else { s.traps = s.traps.filter(q => q !== t9); s.fired.push(Object.assign({ n: t.n, kind: t.kind, id: z.id }, t.twin ? { twin: true } : {}, ownerOf(t))); } s.units.forEach(u => { if (u.n === t.n) u.cut = 0; }); s.fuses = s.fuses.concat(z);
      mates.forEach(q => spring(s, { trap: q.n }, { wide }).forEach(i => { if (!ids.includes(i)) ids.push(i); })); follow(s, t.kind); return ids;
    }
    const c = cast(s, t, o.x), at8 = id => !!s.lines && tal(s, id, t); if (!o.t) worked(s, t, c); if (t.kind === 'FOAM') s.foamed = true; const a = c.a, L = c.L, id = o.t ? o.id : began(s, Object.assign({ trap: t.n, kind: t.kind }, t.twin ? { twin: true } : {}, ownerOf(t))), door = doorLike(s, t.kind);
    if (o.t) ; else if (t.wired) s.traps = s.traps.map(q => q === t9 ? Object.assign({}, q, { cool: atRank(LEVERS.COOL, rank(s, 'WIRES')), found: false, sprung: true }) : q); else if (!o.keep) { s.traps = s.traps.filter(q => q !== t9); s.fired.push(Object.assign({ n: t.n, kind: t.kind, id }, t.twin ? { twin: true } : {}, ownerOf(t))); }
    s.units.forEach(u => { if (u.n === x.trap) u.cut = 0; }); const by = {}, via = {}; c.list.forEach(q => { add(q.u); if (q.k) (by[q.k] = by[q.k] || []).push(q); if (q.via) (via[q.via] = via[q.via] || []).push(q); }); const at = { n: t.n }, us = l => l.map(q => q.u), most = l => Math.max(...l.map(q => q.v)), back = t.kind === 'ORDERS' || door;
    // what happens to each of them
    if (t.kind === 'ORDERS') { c.list.forEach(q => { if (q.tr) q.u.trail = q.tr; }); const runs = c.list.filter(q => !q.out && q.k !== 'HIJACK'), far = [...new Set(runs.map(q => q.v))].sort((p, q) => p - q); far.forEach(v => turn(s, us(runs.filter(q => q.v === v)), v, 0, true, id)); runs.forEach(q => { if (!q.aim) return; const u = q.u; u.back = q.v; if (q.v) u.aim = { e: q.aim.e, n: q.aim.n }; else u.smash = { e: q.aim.e, left: smashLen(s, q.aim.e) }; }); (by.STAMPEDE || []).forEach(q => { q.u.herd = true; }); if (at8('HANDOFF')) runs.forEach(q => { q.u.pass = true; }); (by.HIJACK || []).forEach(q => { const u = q.u; Object.assign(u, { hold: 0, by: '', back: q.v, turn: q.v, ram: id, run: 0, herd: false, lone: false, smash: null, wave: ++s.wave }); }); }
    else if (door) [...new Set(c.list.filter(q => !q.out).map(q => q.v))].sort((p, q) => p - q).forEach(v => turn(s, us(c.list.filter(q => !q.out && q.v === v)), v)); else if (t.kind === 'JAM' || t.kind === 'FOAM') c.list.forEach(q => { if (q.out) return; if (q.slow) q.u.goo = q.v; else if (stick(s, q.u, q.v, t.kind) && t.kind === 'JAM' && at8('AP')) q.u.firm = true; }); else if (t.kind === 'FIRE') c.list.forEach(q => { if (!q.out) stick(s, q.u, q.v, 'FIRE'); }); else (by.SIGNALS || []).forEach(q => { q.u.jam = q.v; });
    ['BUSY', 'WIPEOUT', 'BACKFIRE'].forEach(k => { if (by[k]) { by[k].forEach(q => { q.u.out = true; }); splash(s, k, us(by[k])); } });
    // the corners it shuts, darkens or covers
    const open = t.kind === 'JAM' && open8(s, t); if (door) { if (!open) s.doors = s.doors.concat({ n: t.n, area: a, len: L }); } else if (t.kind === 'JAM') { if (!open) s.closedN = shutFor(s.closedN, a, L); s.jams = s.jams.concat(Object.assign({ n: t.n, area: a, len: L }, at8('PIERCE') ? { pin: L, firm: at8('AP') } : {})); } if (t.kind === 'FOAM') s.foams = s.foams.concat({ n: t.n, area: a, len: L });
    if (t.kind === 'JAM' || t.kind === 'FOAM') { const o8 = (t.kind === 'JAM' ? s.foams : s.jams.concat(s.doors)).find(z => z.len > 0 && z.n !== t.n && m.hop(t.n)[z.n] <= 1); if (o8 && !barred(s, 'FLYTRAP')) { const area = [...new Set(a.concat(o8.area))].sort((p, q) => p - q); s.sticky = s.sticky.concat({ n: t.n, id, area, len: Math.max(L, o8.len, ...onMap(s).filter(u => area.includes(u.n)).map(u => u.hold)) }); } }
    if (by.TAILBACK) by.TAILBACK.forEach(q => { const n = hears(s, q.u) ? 1 : q.v; s.closedN = shutFor(s.closedN, [q.u.n], n); s.tails = s.tails.concat({ u: q.u.id, n: q.u.n }); q.len = n; });
    if (t.kind === 'FIRE') { const b = c.b; s.closedN = shutFor(s.closedN, b.area, b.len); s.fires = s.fires.concat(Object.assign({ n: t.n, area: b.area, len: b.len, id }, b.es.length ? { es: b.es } : {})); if (b.es.length) s.closedE = shutFor(s.closedE, b.es, b.len); if (b.walls.length && !barred(s, 'BARRICADE')) s.closedE = shutFor(s.closedE, b.walls, b.wall); if (b.pools.length) { s.foams = s.foams.filter(z => !b.pools.includes(z)); happened(s, 'WILDFIRE', id, at, us(by.WILDFIRE || []), { len: b.len, corners: b.area.length }); } if (b.balked.length) happened(s, 'BARRICADE', id, { e: b.walls[0] }, b.balked, { len: b.wall }); }
    if (t.kind === 'DARK') { const d = c.d; s.dark = s.dark.filter(z => !d.joins.includes(z)).concat(Object.assign({ n: t.n, area: d.area, age: 0, len: d.len, every: d.every, skip: d.skip, id }, move8(s, t, a, d.joins))); onMap(s).forEach(u => { if (u.kind === 'TRUCK' && !u.out) blinded(s, u); }); if (d.joins.length) happened(s, 'CITY', id, at, NONE, { len: d.len, corners: d.area.length }); silence(s); }
    // what is told: whom a combo reached, then what one did to them
    COMBOS.forEach(k => { if (via[k]) happened(s, k, id, at, us(via[k]), { len: most(via[k]), back }); if (by[k] && k !== 'WILDFIRE') happened(s, k, id, at, us(by[k]), k === 'TAILBACK' ? { len: Math.max(...by[k].map(q => q.len)) } : { len: most(by[k]) }); }); mates.forEach(q => spring(s, { trap: q.n }, { wide }).forEach(i => { if (!hit.includes(i)) hit.push(i); })); if (!o.t) follow(s, t.kind); return hit;
  }
  /** STATIC BURST: what lets a BLACKOUT move: {u: whom it goes with, -1 for the first who comes in, shape, fix: what stays where it is of those it joined}. */
  function move8(s, t, a, joins) {
    if (!s.lines) return {}; const r = round9(s, t), j = joins.find(z => z.u !== undefined); if (tal(s, 'STATIC', t)) { const u = first8(s, onMap(s).filter(q => a.includes(q.n) && !inPlace(mapOf(s), q))); return Object.assign({ u: u ? u.id : -1, shape: { r, line: tal(s, 'BADW', t) } }, joins.length ? { fix: union8(...joins.map(z => z.area)) } : {}); } return j ? { u: j.u, shape: j.shape, fix: a } : {};
  }
  /** The raid is over with this much left. stayed: the one who held the site stayed behind and is lost, whatever the band says. */
  /** Staying behind only saves the HQ: it pays no upgrade and no HQ. */
  const STAYED = { gone: true, up: 0, leaves: 1, back: 0 };
  function over(s, stayed) { s.phase = 'done'; s.marks.push(s.steps); if (stayed && s.goals) s.left = s.left.concat(s.crew.filter(q => q.sign === s.who).map(q => ({ sign: q.sign, kind: q.kind, i: s.goals.length }))); s.result = Object.assign({ clean: s.ev <= 0, left: s.ev, late: s.safe, stayed: !!stayed }, fate(s, s.ev), stayed ? STAYED : {}); }
  /** What staying behind burns, about one step on the bar; in the last raid the same at every place. */
  const stayBurns = s => Math.ceil(s.start * (s.goals ? LEVERS.STAY_LAST : LEVERS.STAY));
  /** The question of a place that has just fallen: {who, kind, i, burns, after: what is left then, lost: traps not laid, ability: what they would do at the HQ}, or null. */
  function asked(s) { const a = s.phase === 'stay' && s.asks[0], q = a && s.crew.find(x => x.sign === a.who); return q ? { who: a.who, kind: q.kind, i: a.i, burns: Math.min(s.ev, stayBurns(s)), after: Math.max(0, s.ev - stayBurns(s)), lost: a.lost, ability: CLASS[q.kind].hold() } : null; }
  /** STAY BEHIND: what leaving now and what staying would come to, {leave, stay}: each {left, and what fate says}. */
  const choice = s => { const left = Math.max(0, s.ev - stayBurns(s)); return { leave: Object.assign({ left: s.ev }, fate(s, s.ev)), stay: Object.assign({ left }, fate(s, left), STAYED) }; };
  /** Whether there is anything to ask: in the first raids when the operative would get out, staying changes what is lost, and in the last raid whenever something is left. */
  function mayStay(s) { if (!s.who || s.ev <= 0) return false; const c = choice(s); if (s.goals) return true; if (s.raid >= LEVERS.RAIDS - 1) return s.hq <= c.leave.cost && s.hq > c.stay.cost; if (c.leave.gone || c.stay.band === c.leave.band && c.stay.cost === c.leave.cost) return false; return true; }
  /** The answer when they stand at the site: yes burns more at once and loses the operative for good. At a place of the last raid that has fallen the raid goes on after it; what that brings is in s.late. */
  function stay(s, yes) {
    if (s.phase !== 'stay') return 'Not now.'; if (s.asks.length) {
      const a = s.asks[0], q = s.crew.find(x => x.sign === a.who); s.asks = s.asks.slice(1); s.late = []; if (yes && q) { s.left = s.left.concat({ sign: q.sign, kind: q.kind, i: a.i }); s.bricks = s.bricks.map((n, i) => i === a.i ? 0 : n); s.crew = s.crew.filter(x => x !== q); if (s.who === q.sign) s.who = coverOf(s, s.goals.length)[0] || null; if (s.talents) { s.gifts = s.gifts.filter(x => x.who !== q.sign); relines(s); } s.ev = Math.max(0, s.ev - stayBurns(s)); if (!s.ev) { s.asks = []; over(s); return ''; } }
      if (!s.asks.length) { s.phase = 'run'; onwards(s, s.late, s.was); } return '';
    } if (yes) s.ev = Math.max(0, s.ev - stayBurns(s)); over(s, !!yes); return ''; }
  /** The container an overpass drops has a name of its own: CONTAINER is that of the FREIGHT YARD. */
  const DROP = 'OVERPASS DROP';
  const named = (s, x) => x.yard !== undefined ? 'FREIGHT YARD CONTAINER' : x.feature !== undefined ? mapOf(s).features[x.feature].type === 'BRIDGE' ? 'RAISED BRIDGE' : DROP : trapsAt(s, x.trap).map(t => TRAP[t.kind].name).join(' and ');
  /** The same with whose trap it is: ONYX's FOAM; colon: as the head of a report, ONYX: FOAM. */
  const whose = (who, name, colon) => who ? who + (colon ? ': ' : '\'s ') + name : name, theirs = (s, x, colon) => whose(x.trap === undefined ? null : (trapsAt(s, x.trap)[0] || {}).who, named(s, x), colon);
  // ---- what a trap leaves out, and what a combo lacked ----
  /** Whom a trap does nothing to, with your upgrades: [{id, say}]. VOICE: whoever hears a free commander; ON: whoever stands there already. JAM, FOAM and BLACKOUT leave nobody out. */
  const NOTFOR = { TRUCK: 'trucks', VOICE: 'who hears a free commander', ON: 'who stands there already' };
  const notFor = (s, kind) => (kind === 'ORDERS' ? ['VOICE'] : doorLike(s, kind) ? ['TRUCK', 'VOICE'] : kind === 'FIRE' ? ['ON'] : []).map(id => ({ id, say: NOTFOR[id] }));
  /** The same in a line, only for units you know to come. */
  function notSay(s, kind) { const k = known(s).map(u => u.kind), l = notFor(s, kind).filter(q => q.id === 'ON' || k.includes(q.id === 'TRUCK' ? 'TRUCK' : 'COMMANDER')).map(q => q.say); return l.length ? 'Not ' + l.join(', nor ') + '.' : ''; }
  /** Who stands in reach of trap t and would not be caught if it sprang now, and why: [{u, say}]. */
  function spares(s, t) {
    const a = reach(s, t), got = cast(s, t).list.map(q => q.u), door = doorLike(s, t.kind); return onMap(s).filter(u => a.includes(u.n) && !inPlace(mapOf(s), u) && !got.includes(u)).map(u => ({ u, say: door && u.kind === 'TRUCK' ? 'too heavy' : t.kind === 'FIRE' ? 'there before the fire' : t.kind === 'DARK' ? 'in the dark already' : t.kind !== 'ORDERS' && !door ? 'held as long already' : u.back || u.ram ? 'walking back already' : 'a COMMANDER keeps them going' }));
  }
  const sparedSay = l => { const by = {}; l.forEach(q => { (by[q.say] = by[q.say] || []).push(q.u); }); const o = Object.keys(by).map(k => names(by[k]) + ' (' + k + ')'); return o.length ? 'Not caught: ' + o.join(', ') + '.' : ''; };
  /** Blocks from street e to corner n; the usual way of unit u from here, as if nothing were shut for a while. */
  const near8 = (m, e, n) => Math.min(m.hop(m.edges[e].a)[n], m.hop(m.edges[e].b)[n]), route0 = (s, u) => { const m = mapOf(s), F = field(s, cls(u)), o = [spotOf(s, u)]; for (let k = 0; k < 4 && o[k] !== F.goal; k++) { const l = flatNext(m, F, o[k]); if (!l) break; o.push(l.to); } return o; };
  /** A near miss of one of the twelve: the right pieces, but the wrong order or state: {k, say}, or null. x as for why, or {wall: street, pass: who is about to go through}. Asked before the piece goes off; each is told once a raid, the four of SHORT_OF every time. */
  const SHORT_OF = ['STAMPEDE', 'CRUSH', 'BACKFIRE', 'PANIC'];
  function almost(s, x) {
    const m = mapOf(s), on = onMap(s), o = [], add = (k, say) => { if (!barred(s, k) && (SHORT_OF.includes(k) || !s.seen['m' + k]) && !o.length) o.push({ k, say: COMBO[k].name + ': ' + say }); }, ready8 = k => s.traps.filter(t => t.kind === k && !t.cool && !t.wired), ends = e => [m.edges[e].a, m.edges[e].b], near = (u, e) => Math.min(...ends(e).map(n => m.hop(n)[u.n]));
    if (x.wall !== undefined) { if (!x.pass.some(q => q.u.kind === 'BIKE') && on.some(u => { if (u.kind !== 'BIKE' || u.back || near(u, x.wall) > LEVERS.SOON + 4) return false; const r = route(s, u), q = m.edges[x.wall]; return r.some((n, i) => i && (r[i - 1] === q.a && n === q.b || r[i - 1] === q.b && n === q.a)); })) add('SPILL', 'too early, the bike has to be ' + LEVERS.SOON + ' blocks away or less.'); }
    else if (x.yard !== undefined || x.feature !== undefined) {
      if (x.feature !== undefined && m.features[x.feature].type === 'BRIDGE') return null; const e = x.yard !== undefined ? x.yard : m.features[x.feature].edges[0], v = victims(s, e), by = on.filter(u => !u.back && !v.includes(u) && near(u, e) <= 1);
      if (by.some(u => u.kind === 'TRUCK') && !v.some(u => u.kind === 'TRUCK')) add('GOOD', 'the truck has to be the one it hits.'); if (v.length < 2 && by.length + v.length >= 2 && !endedBy(s.power, 'CRUSH', ready8('FOAM').length ? 'FOAM' : 'JAM') && ready8('FOAM').concat(ready8('JAM')).some(t => ends(e).some(n => reach(s, t).includes(n)))) add('CRUSH', 'first hold them there, then the container.'); if (v.length < 2) { const r = num(s, 'CRUSH', 'r'), l = on.filter(u => stuck(u) && !u.back && !v.includes(u) && near(u, e) === r + 1); if (l.length) add('CRUSH', names(l) + (l.length > 1 ? ' are' : ' is') + ' held, but ' + (r ? blocksOf(r + 1) + ' from the street, not ' + r + '.' : 'not on that street.')); else if (v.length === 1 && stuck(v[0]) && !by.length) add('CRUSH', 'only one was held there, it takes two.'); else if (by.length + v.length >= 2) add('CRUSH', 'nobody was held there.'); }
    } else {
      const t = trapsAt(s, x.trap)[0]; if (!t) return null; const a = reach(s, t), here = on.filter(u => a.includes(u.n)), touch = b => b.some(n => a.includes(n) || m.adj[n].some(l => a.includes(l.to)));
      if (t.kind !== 'ORDERS' || here.length) { const c = on.find(u => u.kind === 'SCOUT' && u.cut > 0 && u.n !== t.n), d = c ? m.hop(t.n)[c.n] : 0, r = num(s, 'BUSY', 'r'); if (c && d > r && d <= r + 2) add('BUSY', 'the scout has to be within ' + blocksOf(r) + ' of it.'); }
      if (t.kind === 'FIRE') { const w = wallsAt(s, a); if (w.length && on.some(u => u.kind === 'TRUCK' && !u.back && !(u.smash && w.includes(u.smash.e)) && w.some(e => near(u, e) <= 2) && route(s, u).some((n, i, r) => i && w.some(e => ends(e).includes(n) && ends(e).includes(r[i - 1]))))) add('BACKFIRE', 'too early, first let the truck start on the roadblock.'); { const u = on.find(q => q.kind === 'TRUCK' && !q.back && q.smash && !q.smash.climb && !w.includes(q.smash.e) && a.some(n => near8(m, q.smash.e, n) <= 2)); if (u) add('BACKFIRE', 'the ' + unitName(u) + ' smashes a roadblock ' + blocksOf(Math.min(...a.map(n => near8(m, u.smash.e, n)))) + ' away, the fire has to be at its corner.'); } if (!s.foams.some(z => touch(z.area)) && ready8('FOAM').some(q => touch(reach(s, q)))) add('WILDFIRE', 'first FOAM, then CAR FIRE.'); }
      if (t.kind === 'FOAM') { if (s.fires.some(z => touch(z.area))) add('WILDFIRE', 'first FOAM, then CAR FIRE.'); const h = a.map(n => m.hop(n)); if (on.some(u => u.kind === 'BIKE' && !a.includes(u.n) && h.some(d => d[u.n] <= 2))) add('WIPEOUT', 'the bike has to stand in the FOAM.'); }
      if (t.kind === 'JAM' || t.kind === 'FOAM') { const at = s.thrown.filter(e => s.blocks.includes(e)); if (here.length && s.market > 0) add('MARKETDAY', 'first the MARKET roadblock beside them, then the ' + TRAP[t.kind].name + '.'); else if (at.length && !at.some(e => ends(e).some(n => a.includes(n))) && at.some(e => touch(ends(e)))) add('MARKETDAY', 'the MARKET roadblock has to stand at a corner the trap reaches.'); }
      if (t.kind === 'DARK' && here.some(u => u.back > 0)) add('PANIC', 'first BLACKOUT, then FALSE ORDERS.');
      if (t.kind === 'ORDERS') {
        const go = movable(s, here, true), dark = ready8('DARK').filter(q => reach(s, q).includes(t.n)); if (go.length && dark.length && !inDark(s, t.n)) add(go.some(u => u.kind === 'COMMANDER') ? 'MUTINY' : 'PANIC', go.some(u => u.kind === 'COMMANDER') ? 'first BLACKOUT on the commander, then FALSE ORDERS.' : 'first BLACKOUT, then FALSE ORDERS.');
        const u = go.find(q => !stopped(s, q)), l = u && flatNext(m, field(s, cls(u)), u.n); if (l && s.traps.some(q => (q.kind === 'FIRE' || q.kind === 'JAM' && !doorLike(s, 'JAM')) && !q.cool && !q.wired && reach(s, q).includes(l.to))) add('STAMPEDE', 'first shut the corner ahead of them, then FALSE ORDERS.');
        const shutAt = go.length && !go.some(q => stopped(s, q)) && go.map(q => { const r = route0(s, q); for (let i = 2; i < r.length && i <= 3; i++) if (s.closedN[r[i]] > 0) return i; return 0; }).find(i => i); if (shutAt) add('STAMPEDE', 'the shut corner is ' + blocksOf(shutAt) + ' ahead of them, it has to be the next one.');
        if (go.length && !inDark(s, t.n) && s.dark.some(z => z.area.some(n => m.hop(t.n)[n] <= 2))) add('PANIC', 'they stand just outside the BLACKOUT.');
        const v = lasts(s, t), w = go.find(q => q.kind !== 'TRUCK'); if (w) { let q = w.trail, i = 0; while (q.p && i <= v + 3) { q = q.p; i++; if (i > v && s.traps.some(z => z.n === q.n && !z.cool && !z.wired && !z.boom && z.kind !== 'FIRE' && !doorLike(s, z.kind))) { add('BOOMERANG', 'the trap behind them lies ' + blocksOf(i) + ' back, they run ' + v + '.'); break; } } }
      }
    } return o[0] || null;
  }
  /**
   * What an act did. hits: everybody it touched, [{u, held, back, out, dark}] with their own numbers; lost: how much later each unit gets to the site; bought: how much later the first one does; first: who gets there first now, moved: whether that is somebody else than before.
   * The line: who stood there and was not caught, what happened to the units, the steps gained. spared, close: what to say first and last.
   */
  function measure(s, act, name, seen, spared, close) {
    const n0 = s.combo ? s.combo.length : 0, a0 = arrivals(s), p0 = prospect(s), f0 = front(s), us = live(s), was = us.map(u => ({ hold: u.hold, back: u.back, jam: u.jam, smash: u.smash })), z0 = s.springs, ids = act(), a1 = arrivals(s), p1 = prospect(s), f1 = front(s), dark = s.dark.filter(z => z.id > z0), hits = [], lost = {};
    us.forEach((u, i) => { if (u.out) { hits.push({ u: u.id, out: true }); return; } const h = {}, deaf = u.hold > was[i].hold && !!hears(s, u); if (u.hold > was[i].hold) h.held = deaf ? 1 : u.hold; if (u.jam > was[i].jam) h.jam = u.jam; if (u.back > was[i].back) h.back = u.back; if (u.ram && h.back) h.ram = true; if (u.kind === 'TRUCK' && (u.aim || u.smash && !was[i].smash && !u.smash.climb && u.smash.e !== undefined)) h.rams = true; if (dark.some(z => z.area.includes(u.n))) h.dark = true; if (Object.keys(h).length) hits.push(Object.assign({ u: u.id, deaf }, h)); });
    us.forEach(u => { if (!u.out) lost[u.id] = later(a0, a1, u.id); }); const bought = p1.val - p0.val, by = {}, moved = !!f0 && !!f1 && f0 !== f1, doomed = us.filter(u => !u.out && a0[u.id] !== undefined && a1[u.id] === undefined);
    const combos = s.combo ? s.combo.slice(n0) : [], mine = combos.filter(c => isNamed(c.kind)), told = new Set([].concat(...mine.map(c => c.us))), gone = hits.filter(h => h.out && !told.has(h.u)).map(h => s.units[h.u]);
    hits.forEach(h => { if (h.out || told.has(h.u)) return; const l = []; if (h.held) l.push('held ' + h.held + (h.deaf ? ', then the COMMANDER calls them on' : '')); if (h.jam) l.push('stands still ' + h.jam); if (h.rams) l.push('rams the roadblock behind it'); else if (h.back) l.push((h.held ? 'then ' : '') + 'back ' + h.back); if (h.dark && !h.jam) l.push('in the dark'); const k = l.join(', '); (by[k] = by[k] || []).push(s.units[h.u]); });
    const crowd = crowdLoss(us, a0, a1), slower = us.filter(u => !u.out && lost[u.id] > 0);
    // one line: who was not caught, what happened to the units, the steps gained, and what a combo lacked
    const what = mine.map(comboSay).concat(gone.length ? names(gone) + ' out.' : '', together(by).map(([k, l]) => names(l) + ' ' + (l.length > 1 ? k.replace('rams the roadblock behind it', 'ram the roadblock behind them').replace('stands still', 'stand still') : k) + '.'), combos.filter(c => !isNamed(c.kind)).map(comboSay)).filter(x => x), gain = lossSay(s, crowd, p0, p1, us.length > 0 && p1.safe) || (!what.length && (seen || []).length ? 'It stops ' + people(seen.length) + ', no step gained.' : '');
    const news = [spared || '', longRound(s, us, a0, a1)].concat(what, gain, close || '').filter(x => x).join(' '), line = name + '. ' + news;
    return { name, bought, crowd: crowd.all, us: crowd.n, worth: crowd.all + OUT_WORTH * hits.filter(h => h.out).length, combos, lost, hits, hit: ids, slower: slower.map(u => u.id), first: f1 ? f1.id : -1, moved, out: (hits.find(h => h.out) || { u: -1 }).u, news, spared: spared || '', close: close || '', line };
  }
  /** What happened to the units, [words, units], with "back 2" and "back 5" told as one: "back up to 5". */
  function together(by) { const o = [], at = {}; Object.keys(by).forEach(k => { const q = /^(back|held|stands still) (\d+)$/.exec(k); if (!q) { o.push([k, by[k]]); return; } const w = at[q[1]]; if (!w) { o.push(at[q[1]] = [k, by[k], +q[2]]); return; } w[2] = Math.max(w[2], +q[2]); w[0] = q[1] + ' up to ' + w[2]; w[1] = w[1].concat(by[k]); }); return o; }
  /** What a combo without a name did, in ordinary words; '' where what happened to the units says it. */
  const PLAIN = {
    BOXED: c => people(c.us.length) + ' shut in between container and roadblock for ' + steps(c.len) + '.', HIJACK: c => c.us.length > 1 ? 'The truck drives back and rams ' + people(c.us.length - 1) + '.' : 'The truck drives back and parks as a roadblock.', CROSSED: () => 'It reaches everybody in the DMZ.', HEADON: c => people(c.us.length) + ' run into each other: stuck ' + c.len + '.',
    WRONGWAY: c => 'The street behind them is shut for ' + steps(c.len) + '.', CUTOFF: c => 'The bridge stays up ' + steps(c.len) + '.', PINNED: () => '', TAILBACK: c => 'Nobody gets past the truck for ' + steps(c.len) + '.', MUD: () => '', FLYTRAP: c => people(c.us.length) + ' stuck to them for ' + steps(c.len) + '.', BARRICADE: c => 'No truck gets through the burning roadblock for ' + steps(c.len) + '.', PINBALL: c => people(c.us.length) + ' turned back at the fire.',
    SIGNALS: () => '', SILENCE: () => 'Nobody hears the COMMANDER in the dark.', CITY: c => 'The two BLACKOUTS join for ' + steps(c.len) + '.', SLAMMED: c => people(c.us.length) + ' lose ' + steps(c.len) + ' turning round.', GATEJAM: c => people(c.us.length) + ' stuck at the gate for ' + steps(c.len) + '.', LOADING: c => 'The boat takes ' + c.len + ' more evidence a step.'
  };
  /** What a combo did: by its name for the twelve (STAMPEDE: 5 units back 6), in ordinary words for the rest. */
  function comboSay(c) { return isNamed(c.kind) ? COMBO[c.kind].name + ': ' + EFFECT[COMBO[c.kind].effect](c) + '.' : PLAIN[c.kind](c); }
  /** About how many steps a combo cost them, all units together: to put the best one first. */
  function comboWorth(c) { const e = COMBO[c.kind].effect, n = c.us.length, L = c.len || 1; return e === 'OUT' ? 15 * n : e === 'DRIVE' ? 15 + L * (n - 1) : e === 'BACK' || c.back || e === 'TURN' ? 2 * L * n : e === 'BURN' ? 3 * L * c.up : e === 'JOIN' || e === 'MUTE' ? 2 * L : e === 'WALL' ? 10 * L : L * Math.max(1, n); }
  /** The combos of a list, one line a kind, the best first: [{kind, times, best: the one worth most}]. */
  function tally(list) { const by = {}; list.forEach(c => { if (!isNamed(c.kind)) return; const q = by[c.kind] = by[c.kind] || { kind: c.kind, times: 0, best: c }; q.times++; if (comboWorth(c) > comboWorth(q.best)) q.best = c; }); return Object.values(by).sort((a, b) => comboWorth(b.best) - comboWorth(a.best) || COMBOS.indexOf(a.kind) - COMBOS.indexOf(b.kind)); }
  /** Whether an upgrade you hold has ended what piece p did for combo k: with REVOLVING DOOR a JAM holds nobody and shuts nothing. */
  const endedBy = (power, k, p) => p === 'JAM' && power.includes('DOOR') && ['CRUSH', 'STAMPEDE', 'BOOMERANG'].includes(k);
  /** Where a piece of this kind stands or lies in the streets now: {n: corner} or {e: street}. */
  function placesOf(s, p) {
    const m = mapOf(s), traps = k => s.traps.filter(q => q.kind === k).map(q => ({ n: q.n })), ns = l => l.map(n => ({ n })), es = l => l.map(e => ({ e }));
    return p === 'DOOR' ? s.power.includes('DOOR') ? traps('JAM') : [] : KINDS.includes(p) ? traps(p).concat(p === 'FOAM' ? ns(s.foams.map(z => z.n)) : p === 'DARK' ? ns(s.dark.map(z => z.n)) : p === 'FIRE' ? ns(s.fires.map(z => z.n)) : p === 'JAM' ? ns(s.jams.map(z => z.n)) : []) : p === 'BOX' ? es(m.features.filter(f => f.type === 'OVERPASS' && !spent(s, f)).map(f => f.edges[0]).concat(s.shut)) : p === 'BRIDGE' ? es(m.features.filter(f => f.type === 'BRIDGE' && !spent(s, f)).map(f => f.edges[0])) : p === 'WALL' ? es(s.blocks.filter(e => !m.steel.has(e))) : p === 'STALL' ? es(s.thrown.filter(e => s.blocks.includes(e))) : p === 'GRID' ? ns([...m.jam]) : p === 'RUBBLE' ? ns(m.nodes.map(n => n.i).filter(n => n !== m.exit && m.adj[n].some(l => m.slow.has(l.e)))) : p === 'ONEWAY' ? es([...m.one.keys()]) : [];
  }
  /**
   * What a piece in hand (a kind of trap, 'BOX' a container, 'WALL' a roadblock) would combine with: {traps: [corner], streets, names}. Facts about the pieces, whatever they will catch. near: a point of the map; most: only so many, the nearest to it.
   */
  function partners(s, kind, near, most) {
    const m = mapOf(s), l = [], add = (k, p) => placesOf(s, p).forEach(q => l.push(Object.assign({ k }, q)));
    NAMED.forEach(k => { const c = COMBO[k]; if (!c.with.length || endedBy(s.power, k, kind)) return; const l = c.on.includes(kind) ? c.with : c.with.includes(kind) ? c.on : []; l.forEach(p => { if (!endedBy(s.power, k, p)) add(k, p); }); });
    const xy = q => q.n !== undefined ? [m.nodes[q.n].x, m.nodes[q.n].y] : [(m.nodes[m.edges[q.e].a].x + m.nodes[m.edges[q.e].b].x) / 2, (m.nodes[m.edges[q.e].a].y + m.nodes[m.edges[q.e].b].y) / 2], id = q => q.n !== undefined ? 'n' + q.n : 'e' + q.e, one = [...new Map(l.map(q => [id(q), q])).values()]; if (near) one.sort((a, b) => Math.hypot(xy(a)[0] - near[0], xy(a)[1] - near[1]) - Math.hypot(xy(b)[0] - near[0], xy(b)[1] - near[1]) || (id(a) < id(b) ? -1 : 1)); const top = most ? one.slice(0, most) : one, ids = top.map(id);
    return { traps: top.filter(q => q.n !== undefined).map(q => q.n), streets: top.filter(q => q.e !== undefined).map(q => q.e), names: [...new Set(l.filter(q => ids.includes(id(q))).map(q => COMBO[q.k].name))], kinds: [...new Set(l.filter(q => ids.includes(id(q))).map(q => q.k))] };
  }
  /** The commander that makes the trap on corner n do nothing now: those who stand there, or step there next, all hear it and none would turn back. null when that is not so. */
  function silenced(s, n) {
    if (s.phase !== 'run') return null; const t = trapsAt(s, n)[0]; if (!t || t.cool || t.kind !== 'ORDERS' && !doorLike(s, t.kind)) return null; const a = reach(s, t), on = onMap(s), here = on.filter(u => a.includes(u.n) && !u.back), P = plans(s), l = (here.length ? here : on.filter(u => !u.hold && !u.back && !u.cut && !u.smash && !u.jam && strides(s, P(u), u).some(q => a.includes(q.to)))).filter(u => t.kind === 'ORDERS' || u.kind !== 'TRUCK');
    if (!l.length || movable(s, l, true).length) return null; return hears(s, l[0]);
  }
  /** The street the first unit on corner n would take from there, or -1. */
  function onward(s, n) { const m = mapOf(s), us = live(s).filter(u => !u.back), u = us.find(q => q.n === n) || us.find(q => route0(s, q).includes(n)) || us[0], l = u && flatNext(m, field(s, cls(u)), n); return l ? l.e : -1; }
  const theirs2 = (q, name) => q.who ? whose(q.who, TRAP[q.piece].name) : name;
  /** The earlier piece a combo of the spring after id0 stood on, as in s.did: {piece, who}, or null. */
  function helper(s, combos, id0) {
    const is = q => q.trap !== undefined ? q.kind : q.yard || q.box ? 'BOX' : q.bridge !== undefined ? 'BRIDGE' : q.gate !== undefined ? 'GATE' : 'WALL', me = s.did.find(q => q.id === id0 + 1), mine = me && is(me); let b = null;
    combos.forEach(c => { const C = COMBO[c.kind], l = C.on.concat(C.with), q = c.kind === 'BOOMERANG' ? null : s.did.filter(x => x.id <= id0 && s.steps - x.step <= LEVERS.CHAIN && l.includes(is(x)) && !(c.kind !== 'CITY' && is(x) === mine)).slice(-1)[0]; if (q && (!b || q.id > b.id)) b = { id: q.id, piece: is(q), who: q.who }; }); return b && { piece: b.piece, who: b.who };
  }
  /** Springs a trap or a street feature. Returns {err} or the report. */
  function fire(s, x) {
    const e = why(s, x); if (e) return Object.assign({ err: e }, x.yard !== undefined && /^Choose a roadblock/.test(e) ? { pick: openers(s, x.yard) } : {}); const name = theirs(s, x, true), id0 = s.springs, t = x.trap === undefined ? null : trapsAt(s, x.trap)[0], box = x.yard !== undefined || name === DROP, spot = t ? { piece: t.kind, n: t.n, who: t.who, door: doorLike(s, t.kind), next: onward(s, t.n) } : { piece: box ? 'BOX' : 'BRIDGE', e: x.yard !== undefined ? x.yard : mapOf(s).features[x.feature].edges[0] };
    const say = t && fused(s, t) ? 'It starts in ' + steps(LN.FUSE) + ' and burns for ' + steps(lasts(s, t)) + '.' : t && t.kind === 'FIRE' && streets8(s, t).length ? 'The next ' + blocksOf(streets8(s, t).length) + ' are shut for ' + steps(lasts(s, t)) + '.' : !t ? box ? 'The street is shut.' : 'Shut for ' + steps(bridgeLen()) + '.' : t.kind === 'FIRE' ? (reach(s, t).length > 1 ? 'Its corner and those beside it are shut for ' : 'Its corner is shut for ') + steps(lasts(s, t)) + '.' : doorLike(s, t.kind) ? 'For ' + steps(lasts(s, t)) + ' it turns back whoever walks in.' : '';
    const close = s.ghost ? null : almost(s, x), q = measure(s, () => spring(s, x), name, affected(s, x).map(u => u.id), t && !fused(s, t) ? sparedSay(spares(s, t)) : '', close && close.say); if (close) { if (q.combos.some(c => c.kind === close.k)) { q.news = q.news.replace(' ' + close.say, ''); q.line = q.line.replace(' ' + close.say, ''); q.close = ''; } else s.seen['m' + close.k] = 1; } if (say && !q.combos.some(c => ['WILDFIRE', 'CUTOFF', 'GOOD'].includes(c.kind))) q.line += ' ' + say; Object.assign(q, x, { kinds: t ? [t.kind] : [] }); s.acts.push(Object.assign({ name: theirs2(spot, name), bought: q.bought, crowd: q.worth, us: q.us, lost: q.crowd, out: q.hits.filter(h => h.out).length, round: s.round, step: s.steps }, spot, { two: helper(s, q.combos, id0) })); settle(s); return q;
  }
  /** Destroys one of the three cards for its effect; once a raid. */
  function sacrifice(s, k) {
    if (s.phase !== 'run') return { err: 'Only while they are on the streets.' }; if (s.sacrificed) return { err: (s.burnt8 > 1 ? 'Two cards' : 'One card') + ' a raid.' }; if (!s.cards.includes(k)) return { err: 'Not in your hand.' }; if (k === 'REWIRE' && !s.traps.some(t => !t.cool)) return { err: 'You have no ready trap to move.' };
    const r = measure(s, () => {
      const us = onMap(s); if (k === 'SPIKE') return us.map(u => { stick(s, u, u.hold + LEVERS.CARD_HOLD, u.by); return u.id; }); if (k === 'GHOST') return turn(s, us, LEVERS.CARD_BACK).map(u => u.id); if (k === 'KILL') { const f = front(s); if (!f) return []; f.out = true; return [f.id]; }
      if (k === 'OVERCLOCK') s.fast = LEVERS.CARD_FAST; else s.rewire = LEVERS.REWIRE; return [];
    }, CARDS[k].name);
    if (k === 'OVERCLOCK') r.line = 'ACCELERANT. The next ' + steps(LEVERS.CARD_FAST) + ' burn double.'; if (k === 'REWIRE') r.line = 'REROUTE. Move up to ' + LEVERS.REWIRE + ' ready traps: click one, then its new corner.';
    s.burnt8++; s.sacrificed = s.burnt8 >= 1 + (cellLine(s, 'PACK') ? LN.PACK_PLAY : 0); if (!s.sacrificed) s.cards = s.cards.filter(q => q !== k); s.gone.push(k); r.card = k; r.kinds = []; s.acts.push({ name: CARDS[k].name, bought: k === 'OVERCLOCK' ? LEVERS.CARD_FAST : r.bought, crowd: k === 'OVERCLOCK' ? LEVERS.CARD_FAST : r.worth, us: r.us, out: r.hits.filter(h => h.out).length, round: s.round, step: s.steps }); settle(s); return r;
  }
  /** The unit that would reach the site first. */
  function front(s) { const a = arrivals(s); const at = u => a[u.id] === undefined ? FAR : a[u.id]; return live(s).filter(u => !u.ram).sort((x, y) => at(x) - at(y) || x.id - y.id)[0]; }
  /** What burns in the next step. */
  const burnNow = s => (s.fast > 0 ? 2 : 1) * placesUp(s) + (s.load > 0 ? num(s, 'LOADING', 'n') : 0);
  /** What a HARBOR's boat takes when a new group comes. */
  const boat = s => LEVERS.BOAT * (s.sites.HARBOR || 0);
  /** One step: evidence burns, everyone moves. When a round begins, time stops for the next planning. Returns what happened. */
  function step(s) {
    if (s.phase !== 'run') return []; const ev = [], m = mapOf(s), was = s.round, had = s.combo || []; s.steps++; s.ev = Math.max(0, s.ev - burnNow(s)); if (s.fast > 0) s.fast--;
    advance(s, ev); (s.combo || []).forEach(c => { if (!had.some(q => q.kind === c.kind && q.id === c.id)) ev.push({ type: 'combo', combo: c }); }); if (s.round > was && boat(s)) { const n = Math.min(s.ev, boat(s)); s.ev -= n; if (n) ev.push({ type: 'boat', by: n }); }
    if (s.ev <= 0) { over(s); ev.push({ type: 'clean' }); return ev; } if (!s.ghost) { s.asks = ev.filter(e => e.type === 'fell' && e.who).map(e => ({ i: e.i, who: e.who, lost: e.lost })); if (s.asks.length) { s.was = was; s.phase = 'stay'; ev.push({ type: 'stay' }); return ev; } } return onwards(s, ev, was);
  }
  /** The end of a step, after the questions of the places that fell in it: they are in, too late, or the next round is planned. was: the round before it. */
  function onwards(s, ev, was) {
    const m = mapOf(s); if (onMap(s).some(u => arrived(m, u))) { if (!s.ghost && mayStay(s)) { s.phase = 'stay'; ev.push({ type: 'stay' }); } else over(s); ev.push({ type: 'site' }); return ev; }
    if (settle(s)) { ev.push({ type: 'safe' }); return ev; } if (s.round > was && !s.ghost) { ev.push({ type: 'line', round: s.round }); s.marks.push(s.steps); supply(s); s.phase = 'plan'; } return ev;
  }

  // ---- what RUN stops for ----
  const WORD = { JAM: 'hold', FOAM: 'hold', ORDERS: 'turn back', FIRE: 'stop', DARK: 'slow' }, pieceId = x => x.trap !== undefined ? 't' + x.trap : x.feature !== undefined ? 'f' + x.feature : 'y';
  /**
   * Every piece that would do something to somebody now: [{key, x, us: their ids, bye: those it would no longer reach after the next step, less: it would then reach fewer, say}]. Traps, bridges, containers, and the FREIGHT YARD where 3 or more, a special or the first unit in its reach stand.
   * Not the wired trap: that one is not yours to spring.
   */
  function watch(s) {
    if (s.phase !== 'run') return []; const o = [], m = mapOf(s), ids = l => l.map(u => u.id); let c = null; const soon = () => { if (!c) { c = copy(s); advance(c); } return c; };
    ready(s).forEach(x => {
      if (x.feature !== undefined && m.features[x.feature].type === 'OVERPASS' && !victims(s, m.features[x.feature].edges[0]).length || why(s, x)) return; const us = affected(s, x); if (!us.length) return; const box = x.feature !== undefined && m.features[x.feature].type === 'OVERPASS';
      const door = x.trap !== undefined && doorLike(s, trapsAt(s, x.trap)[0].kind), ar = door ? reach(s, trapsAt(s, x.trap)[0]) : null, near = !door || us.some(u => ar.includes(u.n)) || walkers(s, 1, ar).some(u => us.includes(u)), n = soon(), then = x.trap !== undefined && !n.traps.some(t => t.n === x.trap) ? [] : ids(affected(n, x)), bye = us.filter(u => !then.includes(u.id)), T = x.trap !== undefined ? trapsAt(s, x.trap)[0] : null, cut = T && !n.traps.some(t => t.n === x.trap), word = box ? 'hit' : !T ? 'stop' : doorLike(s, T.kind) ? 'turn back' : WORD[T.kind];
      const less = then.length < us.length, name = theirs(s, x), who = box ? names(victims(s, m.features[x.feature].edges[0])) : names(us), again = us.map(u => u.id); let line = null, end = null;
      // the line is made when it is read: whether it is the last chance is seen by walking on, which takes time
      o.push({ key: pieceId(x), x, us: ids(us), bye: ids(bye), less, near, cut: !!cut, best: false, next: n, last() { if (end === null) end = !!cut || !comesBack(n, x, s.units.filter(u => !u.out).map(u => u.id)); return end; }, get say() { if (this.best) return name + ' at its best now.'; if (line === null) line = (cut ? 'The scout cuts ' + (T.who ? '' : 'this ') + name + ' next step. It' : (!box && bye.length && less ? comesBack(n, x, again) ? 'Fewer next step: ' : 'Last chance: ' : '') + name) + ' would ' + word + ' ' + who + '.'; return line; } });
    });
    if (s.yard > 0) {
      const near = onMap(s).filter(u => m.adj[u.n].some(l => inYard(s, l.e))), by = new Map(), P = plans(s); near.forEach(u => { if (u.back || u.cut) return; const l = u.smash ? { e: u.smash.e } : strides(s, P(u), u)[0]; if (l && inYard(s, l.e)) by.set(l.e, (by.get(l.e) || []).concat(u)); });
      const hits = [...by].filter(([e]) => { const w = why(s, { yard: e }); return !w || /^Choose/.test(w); }).sort((a, b) => b[1].some(u => SPECIAL.includes(u.kind)) - a[1].some(u => SPECIAL.includes(u.kind)) || b[1].length - a[1].length || a[0] - b[0]); if (hits.length) { const big = Math.max(...hits.map(q => q[1].length)), us = [].concat(...hits.map(q => q[1])).filter(u => SPECIAL.includes(u.kind) || big >= LEVERS.BUNCH && hits.some(q => q[1].includes(u) && q[1].length >= LEVERS.BUNCH)), who = us.length ? crushed(s, hits[0][0]) : hits[0][1][0];
        o.push({ key: 'y', x: { yard: hits[0][0] }, us: us.length ? ids(us) : [who.id], bye: [], less: false, last: () => false, say: 'FREIGHT YARD CONTAINER would hit ' + names(victims(s, hits[0][0])) + '.' }); }
    } return o;
  }
  /** Whether piece x would do something to one of these units at some later step, from raid c on, if nothing is done. */
  function comesBack(c, x, us) { c = copy(c); c.ghost = true; for (let k = 0; k < 40 && c.phase === 'run'; k++) { if (x.trap !== undefined && !c.traps.some(t => t.n === x.trap)) return false; if (affected(c, x).some(u => us.includes(u.id))) return true; if (onMap(c).some(u => inPlace(mapOf(c), u))) return false; advance(c); } return false; }
  /** Whether line w of the watch is new: the scout is about to cut it, a truck or commander is in its reach for the last time, somebody is in reach who was not when it was told last, or it is the last time it would do anything to more than FEW. */
  function fresh(s, w) {
    const t = s.seen[w.key]; const say = () => !t || !dull(s, w); if (w.cut) return !(t && t.cutAt === s.steps); if (w.near === false) return w.less && !(t && t.less) && w.last() && say(); if (leaving(s, w).length) return true; if (!t) return say();
    if (w.x.yard !== undefined ? w.us.length >= t.n + LEVERS.MORE_US || !t.sp.length && w.us.some(i => SPECIAL.includes(s.units[i].kind)) : w.us.some(i => !t.sp.includes(i))) return say(); return w.less && !t.less && w.us.length > LEVERS.FEW && w.last() && say() || better(s, w, t);
  }
  /** The trucks and commanders that piece w reaches now and never again, not told before: their ids. */
  function leaving(s, w) { if (!w.less) return NONE; const t = s.seen[w.key], l = w.bye.filter(i => ['TRUCK', 'COMMANDER'].includes(s.units[i].kind) && !(t && t.off && t.off.includes(i))); return l.length ? l.filter(i => !comesBack(w.next, w.x, [i])) : l; }
  /** Stragglers: FEW units at most, and nothing would change: nobody out, nobody much later, the first one as soon as before. */
  function dull(s, w) { if (w.us.length > LEVERS.FEW || w.x.yard !== undefined) return false; const v = worthNow(s, w.x); return v.first <= 0 && v.two < LEVERS.BETTER && v.one < LEVERS.ROUND_STEPS; }
  /**
   * The move of a standing roadblock worth stopping for, or null: {v: steps the crowd loses, us: how many turn round, first}. It turns a crowd that is deep in (ROUND_US units lose ROUND_STEPS or more), or costs the first one MOVE_FIRST.
   * Looked for on the next streets of the first unit and of the biggest crowd.
   */
  function bigMove(s) {
    if (s.phase !== 'run' || s.moved >= drives(s)) return null; const m = mapOf(s), mine = s.blocks.filter(e => !m.steel.has(e)), on = onMap(s).filter(u => !u.back); if (!mine.length || !on.length) return null; const at = new Map(); on.forEach(u => at.set(u.n, (at.get(u.n) || []).concat(u))); const f = front(s), big = [...at.values()].sort((a, b) => b.length - a.length || a[0].id - b[0].id)[0][0], es = new Set();
    [f, big].forEach(u => { if (!u || u.n < 0 || u.back) return; const r = route(s, u).slice(0, 8); for (let i = 1; i < r.length; i++) es.add(m.adj[r[i - 1]].find(l => l.to === r[i]).e); }); const a0 = arrivals(s), e0 = lasts4(s), us = live(s); let b = null;
    es.forEach(e => mine.forEach(k => { if (k === e || apart(s, k, e) > driveFar(s, k)) return; const c = copy(s); c.ghost = true; if (drive(c, k, e)) return; const a1 = arrivals(c), l = us.filter(u => later(a0, a1, u.id) >= LEVERS.ROUND_STEPS), first = lasts4(c) - e0; if (l.length < LEVERS.ROUND_US && first < LEVERS.MOVE_FIRST) return; const v = crowdLoss(us, a0, a1).all; if (!b || v > b.v) b = { v, us: l.length, first, n: f && f.n >= 0 ? f.n : big.n }; })); return b;
  }
  /** A container of the FREIGHT YARD that may only shut a street once a roadblock is taken away, where that costs the first one SWAP steps or more: {yard, off, v}, or null. */
  function bigSwap(s) {
    if (s.phase !== 'run' || s.yard < 1) return null; const u = front(s); if (!u || u.n < 0 || u.back) return null; const m = mapOf(s), r = route(s, u).slice(0, 7), e0 = lasts4(s); let b = null;
    for (let i = 1; i < r.length; i++) { const e = m.adj[r[i - 1]].find(l => l.to === r[i]).e; if (!inYard(s, e)) continue; openers(s, e).forEach(off => { const c = copy(s); c.ghost = true; spring(c, { yard: e, off }); const v = lasts4(c) - e0; if (v >= LEVERS.SWAP && (!b || v > b.v)) b = { yard: e, off, v }; }); } return b;
  }
  /** Whether find (bigMove or bigSwap) has something now that would be worth less after the next step. */
  function atPeak(s, find) { const q = find(s); if (!q) return null; const c = copy(s); advance(c); const n = c.round === s.round ? find(c) : null; return n && n.v >= q.v ? null : q; }
  /** What piece x is worth now, by playing the raid on: {first: steps the first unit loses, two: steps that at least two units lose (one who is out or never gets there: OUT_WORTH), band}. */
  const OUT_WORTH = 15;
  function worthNow(s, x) { const a0 = arrivals(s), q = copy(s); q.ghost = true; const us = live(q); spring(q, x); const a1 = arrivals(q), least = (z, a) => s.goals ? lasts4(z) : Math.min(250, ...Object.values(a)), e = least(q, a1), l = us.map(u => u.out || a1[u.id] === undefined ? OUT_WORTH : later(a0, a1, u.id)).sort((p, r) => r - p); return { first: e - least(s, a0), one: l[0] || 0, two: l[1] || 0, band: bandOf(s, Math.max(0, s.ev - e)) }; }
  /** Whether a piece told before is clearly better now (BETTER steps, or a better part of the bar) and would be worth less next step. */
  function better(s, w, t) { if (!t.v || !w.next) return false; const v = worthNow(s, w.x); if (!(v.first >= t.v.first + LEVERS.BETTER || v.two >= t.v.two + LEVERS.BETTER || v.band > t.v.band && v.first > t.v.first)) return false; const n = why(w.next, w.x) ? { first: 0, two: 0 } : worthNow(w.next, w.x); if (n.first >= v.first && n.two >= v.two) return false; w.best = true; return true; }
  /** The free commander who frees somebody with the next step: {c, us: those he frees}, or null. */
  function voice(s) { let c = null; const us = onMap(s).filter(u => { if (u.hold < 2) return false; const h = hears(s, u); if (h) c = c || h; return !!h; }); return c ? { c, us } : null; }
  /** Whom a commander freed in this step, in words, or ''. */
  function freed(s, ev) { const l = (ev || []).filter(e => e.type === 'loose'); return l.length ? 'The ' + unitName(s.units[l[0].by]) + ' freed ' + names(l.map(e => s.units[e.u])) + '.' : ''; }
  /** Raid 1's lesson: what a roadblock held back would cost the first unit now, at the best street of the next ones on its way: {e, v, u}, or null. */
  function heldBack(s) {
    const u = front(s); if (!handBlock(s) || !u || u.n < 0 || u.back || u.hold) return null; const m = mapOf(s), r = route(s, u).slice(0, 8), e0 = lasts4(s); let b = null;
    for (let i = 1; i < r.length; i++) { const e = m.adj[r[i - 1]].find(l => l.to === r[i]).e; if (canBlock(s, e)) continue; const c = copy(s); c.ghost = true; c.blocks = c.blocks.concat(e).sort((x, y) => x - y); const v = lasts4(c) - e0; if (!b || v > b.v) b = { e, v, u: u.id }; } return b;
  }
  /** Why RUN stops here: what is new since it was last told. tell marks it as told. */
  const news = (s, w) => { const l = (w || watch(s)).filter(q => fresh(s, q)); return l.concat(cutting(s).filter(q => !l.some(z => z.x.trap === q.n) && !((s.seen['t' + q.n] || {}).cutAt === s.steps)).map(q => ({ key: 't' + q.n, cutter: true, x: { trap: q.n }, say: 'The scout cuts ' + (q.who ? whose(q.who, TRAP[q.kind].name) : 'this ' + TRAP[q.kind].name) + ' next step.' }))); };
  /** Of the news after something you did, what cannot wait a step: a cut, or a piece that would reach fewer then. The rest is told by the next step, when it still holds. */
  const urgent = s => news(s).filter(w => w.cutter || w.cut || w.less);
  const tell = (s, l) => l.forEach(w => { if (w.cutter) { s.seen[w.key] = Object.assign({ n: 0, sp: [], bye: [], less: false }, s.seen[w.key], { cutAt: s.steps }); return; } if (!w.us) return; const t = s.seen[w.key] || { n: 0, sp: [], bye: [], less: false }; s.seen[w.key] = { n: Math.max(t.n, w.us.length), sp: t.sp.concat(w.us.filter(i => !t.sp.includes(i))), bye: t.bye.concat(w.bye), off: (t.off || []).concat(w.less ? w.bye : []), less: t.less || w.less && w.last(), cutAt: w.cut ? s.steps : t.cutAt, v: w.next ? worthNow(s, w.x) : null }; });
  /** With the first unit NEAR_SITE blocks from the site: the roadblock tools that would still hold it up, in words. */
  function nearSite(s) {
    const u = front(s); if (!u || u.n < 0 || u.back || field(s, cls(u)).d[u.n] > LEVERS.NEAR_SITE) return []; const m = mapOf(s), r = route(s, u), es = r.slice(1).map((n, i) => m.adj[r[i]].find(l => l.to === n).e), e0 = lasts4(s), o = [];
    if (handBlock(s) && es.some(e => { if (canBlock(s, e)) return false; const c = copy(s); c.ghost = true; block(c, e); return lasts4(c) > e0; })) o.push(s.market > 0 ? 'the MARKET roadblock' : 'a held roadblock'); if (s.moved < drives(s) && s.blocks.some(b => es.some(e => { const c = copy(s); c.ghost = true; return !drive(c, b, e) && lasts4(c) > e0; }))) o.push('a roadblock you may move'); return o;
  }
  /** Who is near the site: all of them, not only the first. */
  function closeSay(s, u) { const l = onMap(s).filter(q => !q.back && field(s, cls(q)).d[q.n] <= LEVERS.NEAR_SITE), gap = q => route(s, q).length - 1, d = blocksOf(Math.max(...l.map(gap))), k = l.filter(q => q.kind === 'TRUCK').map(q => breaking(s, q)).filter(v => v > 0), more = k.length ? (l.length > 1 ? ' A truck needs ' : ' It needs ') + steps(Math.max(...k)) + ' more to break through.' : ''; return (l.length > 1 ? names(l) + ' are ' + d + ' from the site or less.' : unitName(u) + ' is ' + d + (s.goals ? ' from the ' + (u.to === undefined ? 'HQ' : placeName(s, s.goals.findIndex(g => g.n === u.to))) : ' from the site') + '.') + more; }
  /** The steps a truck still needs for the roadblocks on its way, which no distance in blocks holds. */
  function breaking(s, u) { const m = mapOf(s), r = route(s, u); return r.slice(1).reduce((v, n, i) => { const e = m.adj[r[i]].find(l => l.to === n).e; return v + (u.smash && u.smash.e === e ? u.smash.left : s.blocks.includes(e) ? smashLen(s, e) : 0); }, 0); }
  /** The unit that walks into the site next step while something could still be used, and what: {u, left}, or null. */
  function door(s) {
    if (s.phase !== 'run' || s.ev <= burnNow(s)) return null; const m = mapOf(s); if (!onMap(s).some(u => restOf(m, u)[u.n] <= 2)) return null; const c = copy(s), e0 = lasts4(s); c.stone = true; advance(c); const u = onMap(c).find(q => inPlace(m, q)); if (!u) return null;
    const left = watch(s).filter(w => { if (why(s, w.x)) return false; const q = copy(s); spring(q, w.x); return lasts4(q) > e0; }).map(w => named(s, w.x)); if (!s.sacrificed && s.cards.some(k => { const q = copy(s); q.ghost = true; return k === 'OVERCLOCK' || !sacrifice(q, k).err && lasts4(q) > e0; })) left.push('a card');
    return left.length ? { u: s.units.find(q => q.id === u.id), left } : null;
  }
  const handBlock = s => s.market > 0 || blocksLeft(s) > 0 && (!s.live.block || late1(s) || quick8(s)), handTrap = s => s.stock.traps + traps8(s) > 0 && (!s.live.trap || late1(s) || shot8(s));
  /** What you held back and can still place this round, in words. */
  /** Why what is still in hand cannot go up any more this round: kind 'block' or 'trap'; '' when it can. */
  const noHand = (s, kind) => (kind === 'block' ? handBlock(s) : handTrap(s)) ? '' : (kind === 'block' ? 'One held roadblock a round goes up while they walk' : 'One held trap a round goes up while they walk') + ': it has. ' + (s.round < mapOf(s).lines.length - 1 ? 'This one waits for the next planning.' : 'This was the last round.');
  /** Roadblocks for this round: free: for any street, bound: [{n, of: whose ground or which site}], may: how many may still go up while you plan (LAST MINUTE), or null for all. */
  const wallsNow = s => { const o = {}; s.gifts.filter(g => g.what === 'WALL').forEach(g => { o['the ground of ' + g.who] = (o['the ground of ' + g.who] || 0) + 1; }); s.bricks.forEach((n, i) => { if (n) o['the streets of the ' + placeName(s, now8(s, i))] = n; }); return { free: s.stock.blocks, bound: Object.keys(o).map(k => ({ n: o[k], of: k })), may: s.phase === 'plan' && late1(s) ? Math.max(0, LEVERS.MINUTE - s.placed.blocks.length) : null }; };
  /** How many cards may be burned in this raid, in words. */
  const cardsSay = s => 1 + (cellLine(s, 'PACK') ? LN.PACK_PLAY : 0) > 1 ? 'Two cards a raid, thanks to PACK RAT' + (s.burnt8 ? ': one more now.' : '.') : 'One card a raid.';
  const inHand = s => [handBlock(s) ? 'a roadblock' : '', handTrap(s) ? 'a trap' : ''].filter(x => x).join(' and ');
  /** The traps a scout has cut after the next step. */
  function cutting(s) { if (!s.units.some(u => !u.out && u.cut === 1)) return NONE; const c = copy(s), ev = []; c.ghost = true; advance(c, ev); const at = ev.filter(e => e.type === 'gone').map(e => e.n); return s.traps.filter(t => at.includes(t.n)); }
  /** What the scout cut in this step, in a line, or ''. */
  const cutSay = ev => (ev || []).filter(e => e.type === 'gone').map(e => 'The scout cut ' + (e.who ? whose(e.who, TRAP[e.kinds[0]].name) : 'your ' + TRAP[e.kinds[0]].name) + '.').join(' ');
  /** Nothing of yours can change anything any more before the next planning: nothing in hand, nothing that moves, and nobody will come to what is still ready. Then RUN walks on without a stop. */
  function powerless(s) {
    if (s.phase !== 'run' || handBlock(s) || handTrap(s) || s.radio > 0 || s.rewire > 0 || !s.sacrificed && s.cards.length || s.gates.some(g => !noGate(s, g.es[0])) || canAgain(s) && sprungAt(s).length || s.yard > 0) return false; if (s.blocks.some(e => !noMove(s, e))) return false;
    const all = live(s).map(u => u.id); return !ready(s).some(x => !why(s, x) || comesBack(s, x, all));
  }
  /** After a step: what RUN stops for, told once: [{say, x}]. Empty = walk on. Never without something to click. */
  function halt(s, ev) {
    if (s.phase !== 'run' || powerless(s)) return []; const w = watch(s), l = news(s, w); tell(s, l); const site = { trap: mapOf(s).exit };
    { const u = front(s), close = u && u.n >= 0 && !u.back && field(s, cls(u)).d[u.n] <= LEVERS.NEAR_SITE; const was = s.seen.near, e = close ? lasts4(s) : 0; if (!close) delete s.seen.near; else if (!was || !was.twice && field(s, cls(u)).d[u.n] <= LEVERS.NEAR_AGAIN && e + s.steps <= was.at) { const t = nearSite(s); if (t.length) { s.seen.near = { at: e + s.steps, twice: !!was }; l.push({ key: 'near', x: site, say: closeSay(s, u) + ' You have ' + t.join(' and ') + '.' }); } } }
    // a move that turns a crowd round, once a round at its best; a container in place of a roadblock, once a raid
    if (s.seen.move !== s.round ) { const q = atPeak(s, bigMove); if (q) { s.seen.move = s.round; l.push({ key: 'move', x: { trap: q.n }, say: 'A roadblock you may move would send ' + (q.us > 1 ? people(q.us) : 'the first one') + ' a long way round now.' }); } }
    if (!s.seen.swap) { const q = atPeak(s, bigSwap); if (q) { s.seen.swap = 1; l.push({ key: 'swap', x: { yard: q.yard }, say: 'FREIGHT YARD CONTAINER: shut this street and take a roadblock away, and they turn round.' }); } }
    { const v = voice(s), old = s.seen.voice || []; if (v && v.us.some(u => !old.includes(u.id))) { s.seen.voice = old.concat(v.us.map(u => u.id)); l.unshift({ key: 'voice', x: { trap: v.c.n }, say: 'The ' + unitName(v.c) + ' frees ' + names(v.us) + ' next step.' }); } }
    const d = door(s); if (d && s.told !== s.steps) { s.told = s.steps; l.unshift({ key: 'door', x: site, say: unitName(d.u) + ' walks in' + (d.u.to === undefined ? s.goals ? 'to the HQ' : '' : 'to the ' + placeName(s, s.goals.findIndex(g => g.n === d.u.to))) + ' next step. You have ' + d.left.join(', ') + '.' }); }
    // what happened by itself in this step: combos, the wired trap, a truck at a roadblock
    const own = []; (ev || []).forEach(e => { if (e.type === 'fell') own.push({ key: 'fell', x: { trap: e.n }, fell: e.i, say: fellSay(s, e) }); if (e.type === 'combo' && isNamed(e.combo.kind)) own.push({ key: 'combo', x: whereOf(s, e.combo), combo: e.combo, say: comboSay(e.combo) }); if (e.type === 'sprung') own.push({ key: 'sprung', x: { trap: e.n }, say: 'Your wired ' + e.kinds.map(k => TRAP[k].name).join(' and ') + ' sprang: ' + (e.lose ? people(e.lose) + (e.lose > 1 ? ' lose' : ' loses') + ' up to ' + steps(e.most) : 'it caught ' + people(e.us.length)) + '.' });
      if (e.type === 'smashed') { const m = mapOf(s), q = m.edges[e.e], us = onMap(s).filter(u => u.kind !== 'TRUCK' && !u.back && route(s, u).some((n, i, w) => i && (n === q.a && w[i - 1] === q.b || n === q.b && w[i - 1] === q.a))); if (us.length > 1) own.push({ key: 'broke', x: { street: e.e }, say: 'A truck broke through: ' + people(us.length) + ' change their way.' }); } }); return own.concat(l);
  }
  /** A site of the last raid has fallen, in a line. */
  const fellSay = (s, e) => 'The ' + placeName(s, e.i) + ' has fallen' + (e.us.length ? ': ' + people(e.us.length) + (e.us.length > 1 ? ' go' : ' goes') + ' on to your HQ.' : '.') + (e.who ? s.left.some(q => q.sign === e.who) ? ' ' + e.who + ' stayed behind.' : ' ' + e.who + ' is at the HQ.' : '');
  /** The corner or street a combo is shown at. */
  const whereOf = (s, c) => c.n !== undefined ? { trap: c.n } : { street: c.e };
  /** What can be sprung with something to catch or shut right now. */
  const contact = s => watch(s).map(w => w.x).filter(x => !why(s, x));
  /** Whose way gets shorter when a roadblock goes up on street e, moved there from street from: [{u, by}], the most first. Only those you know of, and only what is worse for you. */
  function shorter(s, e, from) { const c = copy(s); c.ghost = true; c.blocks = s.blocks.filter(x => x !== from).concat(e).sort((a, b) => a - b); if (from !== undefined) c.units.forEach(u => { if (u.smash && u.smash.e === from) u.smash = null; }); if (sealed(c)) return []; const a0 = arrivals(s), a1 = arrivals(c); return known(s).map(u => ({ u, by: later(a1, a0, u.id) })).filter(q => q.by > 0).sort((p, q) => q.by - p.by || p.u.id - q.u.id); }
  /** The corners of your traps they would walk into as things stand, and no longer after change q: {street: a roadblock there, from: moved from this street} {feature: a container or bridge there} or {yard: a container on this street}. */
  function missed(s, q) { const c = copy(s); if (q.street !== undefined) c.blocks = s.blocks.filter(e => e !== q.from).concat(q.street).sort((a, b) => a - b); else c.shut = c.shut.concat(q.yard !== undefined ? q.yard : mapOf(s).features[q.feature].edges); const on = x => new Set([].concat(...live(x).filter(u => field(x, cls(u)).d[spotOf(x, u)] < FAR).map(u => route(x, u)))), was = on(s), now = on(c); return [...new Set(s.traps.map(t => t.n))].filter(n => was.has(n) && !now.has(n)); }
  const total = s => s.start, burned = s => total(s) - s.ev;

  // ---- raid 1 teaches the trick ----
  /** The street where one roadblock costs them most now: {e, v}, or null. */
  function bestStreet(s) { const u = front(s); if (!u) return null; const m = mapOf(s), r = route(s, u).slice(0, 14), was = s.blocks, e0 = lasts4(s); let b = null; for (let i = 1; i < r.length; i++) { const e = m.adj[r[i - 1]].find(l => l.to === r[i]).e; if (noNewBlock(s, e)) continue; s.blocks = was.concat(e).sort((x, y) => x - y); const v = lasts4(s) - e0; s.blocks = was; if (!b || v > b.v) b = { e, v }; } return b; }
  /**
   * Shut the corner ahead, let them pile up behind it, send them back: the best two corners for that on their way as it is, {shut: corner, kind, back: the corner before it, bought}, or null.
   * Found by trying it: the shut goes as the first one is about to walk in, the FALSE ORDERS when three stand there or it is about to open.
   */
  function lesson(s) {
    const own = k => s.kit[k] > 0, kind = ['FIRE', 'JAM'].find(own); if (!kind || !own('ORDERS')) return null; const m = mapOf(s), r = route(s, front(s)), end = s.round < m.lines.length ? m.lines[s.round] : 0; let best = null;
    for (let i = 2; i < r.length - 1; i++) {
      if (m.rest[r[i]] < end - 1 || noTrap(s, r[i]) || noTrap(s, r[i - 1])) continue; const a = { trap: r[i] }, b = { trap: r[i - 1] }, c = copy(s); Object.assign(c, { ghost: true, ev: FAR, phase: 'run', traps: [{ n: r[i], kind, found: false, cool: 0 }, { n: r[i - 1], kind: 'ORDERS', found: false, cool: 0 }].sort(byCorner) }); let shut = false, sent = false;
      for (let t = 0; t < 40 && !sent && c.phase === 'run'; t++) { const on = onMap(c).filter(q => q.n === b.trap && !q.back); if (!shut && on.length && !why(c, a)) { spring(c, a); shut = true; } else if (shut && !why(c, b) && (on.length >= 3 || !(c.closedN[a.trap] > 1) || c.units.some(q => q.cut === 1))) { spring(c, b); sent = true; } step(c); }
      if (!sent) continue; const v = c.steps - s.steps + eta(c) - eta(s); if (!best || v > best.bought) best = { shut: r[i], kind, back: r[i - 1], bought: v };
    } return best;
  }

  // ---- four raids in a row, one HQ, one map ----
  const raidSeed = (seed, raid) => seed * 10 + raid;
  /**
   * A campaign: {held: districts you hold, open: sites lost clean, contested ground now, crew: operatives [{sign, kind}], standing: pieces on ground you kept, lasting: your works [{kind, e | n, from, all, tale: {raid, name: the play it was}}], next: the district raided next, hard: what the netrun drew,
   * base: the streets of the next raid, start: the corp district they come from, runs: the netruns on offer, best: the plays of the raid just played, plays: those on offer now, each with at: a place for it, build: the kinds of work they leave}. It opens with a first upgrade. jump: start at raid 3, as if two raids and two netruns were behind you; 'last': at the map before the last raid (toLast). The same seed always gives the same streets.
   */
  /** The joined campaign goes on differently after a raid, a pick and a play kept: it sets c.shape and these. c.shape: {choice: upgrades to choose from, builds: best plays more, scorch: lost ground stays DMZ}. */
  const HOOK = { next: null, picked: null, left: null };
  function newCampaign(seed, jump) {
    const c = { seed, raid: 0, power: [], gone: [], hq: LEVERS.HQ, held: G.worldOf(seed).start.slice(), open: [], crew: drawCrew(seed), signs: LEVERS.CREW, hard: false, base: null, start: -1, standing: { blocks: [], traps: [] }, lasting: [], results: [], pair: null, gains: LEVERS.FIRST_PICKS, best: [], plays: [], build: [], noPlay: false, made: !!jump, builds: 0, worksPaid: 0, dealt: 0, offer: [], runs: [], next: -1, hit: [], combos: [], met: [], phase: 'gain', s: null }; c.next = targetOf(c);
    if (jump && jump !== 'last') { for (let k = 0; k < 2; k++) { c.hit.push(c.next); c.held = c.held.filter(d => d !== c.next); c.raid++; c.next = targetOf(c); offerRuns(c); if (k < 1) { payRuns(c); take(c, c.runs.find(q => q.power) || c.runs[0], false); } } c.base = null; c.gains = LEVERS.JUMP_PICKS; c.worksPaid = LEVERS.JUMP_WORKS; } else if (jump !== null) firstStreets(c); offerPicks(c); return jump === 'last' ? toLast(c) : c;
  }
  /** The way straight to the last raid: a campaign at the map before the last netrun, as if three raids, two netruns, their picks and works were behind it, all settled by the seed. */
  function toLast(c) {
    const r = rng(c.seed * 131 + 7), L = LEVERS; let guard_ = 0;
    while (!(c.phase === 'map' && lastOf(c)) && c.phase !== 'end' && guard_++ < 60) {
      c.hq = L.HQ; if (c.phase === 'gain') { const k = c.offer[Math.floor(r() * c.offer.length)]; if (!k || pick(c, k, c.power[0])) pick(c, null); }
      else if (c.phase === 'work') { if (leave(c, c.plays[0].at)) leave(c, null); }
      else if (c.phase === 'map') { const i = c.runs.findIndex(q => q.recruit); run(c, i >= 0 && c.crew.length < L.CREW + 1 ? i : Math.max(0, c.runs.findIndex(q => q.power)), 'none'); }
      else { const s = c.s; s.ev = [0, 0, 14][c.raid] || 0; s.phase = 'done'; s.result = Object.assign({ clean: !s.ev, left: s.ev }, fate(s, s.ev), { gone: false, drop: 0 }); c.made = true; closeRaid(c); }
    } c.hq = L.JUMP_HQ; return c;
  }
  /** The streets of raid 1: drawn again until the trick it teaches works on them and one roadblock costs them a real way round; else the best draw. */
  const FIRST = new Map();
  const w0 = () => G.LEVERS.WAY[0];
  function firstStreets(c) {
    const had = FIRST.get(c.seed); if (had) { c.base = had; c.start = had.start; return; } const L = LEVERS, w = G.worldOf(c.seed); let best = null, top = -1e9; for (let k = 0; k < L.LESSON_TRIES; k++) { c.base = G.drawBase(w, c.held, c.open, raidSeed(c.seed, 0) + k * 100003, c.next); const inside = c.base.way - c.base.out; const s = raidOf(c), b = bestStreet(s), l = b && b.v >= L.LESSON[1] - 1 ? (s.blocks = [b.e], lesson(s)) : null, v = Math.min(L.LESSON[0], l ? l.bought : 0) + Math.min(L.LESSON[1], b ? b.v : 0) - (inside > c.base.lines[0] ? 0 : 99) - 2 * Math.max(0, w0() - c.base.way); if (v > top) { top = v; best = c.base; } if (v >= L.LESSON[0] + L.LESSON[1]) break; } c.base = best; c.start = best.start; FIRST.set(c.seed, best);
  }
  const signOf = (seed, i) => deal(SIGNS, SIGNS.length, rng(seed * 47 + 23))[i % SIGNS.length];
  /** Three operatives: a HACKER to send them back, one who can shut a corner, and one more. So raid 1 can teach the trick. */
  function drawCrew(seed) { const r = rng(seed * 73 + 31), l = ['HACKER', deal(['SAPPER', 'GUNNER'], 1, r)[0], deal(CLASSES, 1, r)[0]]; return deal(l, LEVERS.CREW, r).map((k, i) => ({ sign: signOf(seed, i), kind: k })); }
  const lastOf = c => c.raid === LEVERS.RAIDS - 1, targetOf = c => lastOf(c) ? G.worldOf(c.seed).home : G.drawSite(G.worldOf(c.seed), c.held, raidSeed(c.seed, c.raid), c.held.filter(d => !c.hit.includes(d)));
  /** The next raid as the campaign stands. The map's preview uses the same. In raid 1 your first operative holds the site: nothing to choose before the first street. */
  const raidOf = (c, but) => newRaid(raidSeed(c.seed, c.raid), Object.assign({ raid: c.raid, hard: c.hard, power: c.power, gone: c.gone, world: c.seed, held: c.held, open: c.open, lasting: c.lasting, target: c.next, base: c.base, crew: c.crew, who: c.raid ? null : c.crew[0].sign, standing: c.standing, hq: c.hq }, but));
  function openRaid(c) { c.phase = 'raid'; c.runs = []; c.offer = []; c.s = raidOf(c); c.met = KINDS.filter(k => c.met.includes(k) || c.s.kit[k] > 0); }
  const ABOUT = { STICKY: ['FOAM'], BONFIRE: ['FIRE'], DOOR: ['JAM'], PASS: ['ORDERS'], NIGHT: ['DARK'], TALK: ['ORDERS'], GLUE: ['FOAM', 'JAM'], GAS: ['FIRE'], LIGHTS: ['DARK'] };
  const SHORT = { JAM: 'JAM: shuts a corner and holds who stands there.', FOAM: 'FOAM: holds a corner and those beside it.', ORDERS: 'FALSE ORDERS: send a corner back the way it came.', FIRE: 'CAR FIRE: shuts a corner ahead of them.', DARK: 'BLACKOUT: slows everybody in it.' };
  /** One short line about the trap an upgrade is for, when you have not had one yet; else ''. */
  const intro = (c, k) => { const q = (ABOUT[k] || []).find(x => !c.met.includes(x)); return q && !(ABOUT[k] || []).some(x => c.met.includes(x)) ? SHORT[q] : ''; };
  /** How many trucks of the raid after netrun i you would see when it opens: those of its first group and the next, as in every raid. */
  function trucksSeen(c, i) { const z = Object.assign({}, c); take(z, c.runs[i], false); return known(raidOf(z)).filter(u => u.kind === 'TRUCK').length; }
  /** Somebody of the first group on foot, where they start. */
  const leadOf = m => ({ kind: 'TROOPER', n: m.entry, door: m.entry, to: m.aims ? m.aims[0] : undefined });
  /** The most streets in a row on the first units' way, on your ground, where a roadblock would seal the map. */
  function tight(s) { const m = mapOf(s), r = route(s, leadOf(m)); let n = 0, most = 0; for (let i = 1; i < r.length; i++) { const e = m.adj[r[i - 1]].find(l => l.to === r[i]).e; if (m.lane[e] === YOURS && !m.steel.has(e) && !s.blocks.includes(e)) { const was = s.blocks; s.blocks = was.concat(e).sort((a, b) => a - b); const q = sealed(s); s.blocks = was; n = q ? n + 1 : 0; } else n = 0; if (n > most) most = n; } return most; }
  /** What work q would do to the ways of the raids that may come: {longer: [steps more on foot, one for each netrun or for the next raid], tight: so many streets in a row where no roadblock could go, 0 when it makes none}. */
  function workEffect(c, q) { const base = i => { const z = Object.assign({}, c); if (i >= 0) take(z, c.runs[i], false); return z; }, on = z => { const s = raidOf(z); const m = mapOf(s); return { d: field(s, cls(leadOf(m))).d[m.entry], t: tight(s) }; }, l = (c.runs.length ? c.runs.map((_, i) => i) : [-1]).map(i => { const z = base(i), a = on(z), b = on(Object.assign({}, z, { lasting: z.lasting.concat(whole(c, q)) })); return { d: b.d - a.d, t: b.t > a.t && b.t >= LEVERS.TIGHT ? b.t : 0 }; }); return { longer: l.map(x => x.d), tight: Math.max(...l.map(x => x.t)) }; }
  /** What of this raid stays for the next one, on ground you keep: {blocks: streets, wrecks: streets, traps: corners}. */
  function stays(s) { const d = s.streets, m = mapOf(s); if (d.map || !d.held) return { blocks: [], wrecks: [], traps: [] }; const g = G.groundOf(G.worldOf(d.world), d.held.filter(x => x !== d.target), s.ev <= 0 ? d.open.concat(d.target) : d.open), own = e => g.streets[m.edges[e].city] === YOURS; return { blocks: s.blocks.filter(e => !m.steel.has(e) && own(e)), wrecks: s.wrecks.filter(own), traps: s.traps.filter(t => !t.sprung && g.corners[m.nodes[t.n].city] === YOURS).map(t => t.n) }; }
  /** The best moment of a raid, by what the whole crowd lost: {name, bought, crowd, us, out, round}, or null. */
  const bestAct = s => s.acts.reduce((b, q) => q.crowd > 0 && (!b || q.crowd > b.crowd) ? q : b, null);
  /** It in words: "FALSE ORDERS in round 2: 8 units lost 61 steps". */
  const actSay = q => q.name + ' in round ' + (q.round + 1) + ': ' + [q.out ? people(q.out) + ' out' : '', q.us && q.crowd - OUT_WORTH * (q.out || 0) > 0 ? people(q.us) + ' lost ' + steps(q.crowd - OUT_WORTH * (q.out || 0)) : q.out ? '' : q.crowd + ' more burned'].filter(x => x).join(', ');
  /** The upgrades that could be offered: {fresh: those you do not have that this crew can use, more: those you have below rank III}. */
  const canGet = c => ({ fresh: POWERS.filter(k => !c.power.includes(k) && useful(k, c.crew, c.power)), more: distinct(c.power).filter(k => rankIn(c.power, k) < LEVERS.RANKS) });
  /** n upgrades to choose from, new ones and ranks of those you have mixed: at least one of each where both exist. */
  function mixed(c, n, r) { const { fresh, more } = canGet(c), a = deal(fresh, fresh.length, r), b = deal(more, more.length, r), l = n > 1 ? a.splice(0, 1).concat(b.splice(0, 1)) : []; return deal(l.concat(deal(a.concat(b), n - l.length, r)), n, r); }
  /** Three to choose from: new upgrades and ranks. */
  function offerPicks(c) { c.offer = mixed(c, 3 + (c.shape ? c.shape.choice : 0), rng(c.seed * 53 + c.raid * 11 + c.dealt++ * 3 + 7)); }
  /** The rank you would have of upgrade k after taking it. */
  const nextRank = (c, k) => rankIn(c.power, k) + 1;
  /**
   * Where they start next, and three corp districts beside your ground: [{d, wins: districts it adds, size: blocks, back: how many of those you left clean, kind: what site it is, hard, power, recruit, base: the raid that would follow, start: the corp district that one starts from}]. Drawn as soon as a raid is over, so that the site they start from stays what the map says until a netrun changes it.
   * One of them is the site they start from, when it touches your ground: take it and they start from another. The richest draws the HARD raid and carries the better upgrade, the poorest a NORMAL one; the last raid is HARD whatever you take. With a free place in the crew one of them may bring a recruit instead of an upgrade.
   */
  function offerRuns(c) {
    const L = LEVERS, r = rng(c.seed * 59 + c.raid * 23 + 11), w = G.worldOf(c.seed), b = (lastOf(c) && lastStreets(c)) || G.drawBase(w, c.held, c.open, raidSeed(c.seed, c.raid), c.next, { offer: true, lasting: c.lasting }); c.start = b.start; c.pair = b.pair || null;
    const l = b.runs.map(({ d, base }) => { const wins = G.wins(w, c.held, c.open, d), size = n => n.reduce((a, i) => a + w.districts[i].size, 0); return { d, base, start: base.start, wins, size: size(wins), back: size(wins.slice(1)), kind: w.districts[d].kind, hard: false, power: null, recruit: null }; }); c.runs = l; if (!l.length) { c.base = b.base || G.drawBase(w, c.held, c.open, raidSeed(c.seed, c.raid), c.next, { lasting: c.lasting }); c.start = c.base.start; c.hard = c.raid === L.RAIDS - 1; } const rich = l.slice().sort((a, b) => b.size - a.size || a.d - b.d), dice = rich.map(() => r()); rich.forEach((q, i) => { q.hard = c.raid === L.RAIDS - 1 || i === 0 && l.length > 1 || i > 0 && i < rich.length - 1 && dice[i] < 0.5; });
  }
  /** The streets of the last raid as offerLast draws them, or null when your HQ is all there is to come for. */
  const lastStreets = c => c.held.length ? G.offerLast(G.worldOf(c.seed), c.held, c.open, raidSeed(c.seed, c.raid), c.lasting) : null;
  /** What each netrun on offer pays: an upgrade or a rank of one, or with a free place in the crew a recruit for one of them. */
  function payRuns(c) {
    const L = LEVERS, r = rng(c.seed * 71 + c.raid * 29 + 5), l = c.runs, rich = l.slice().sort((a, b) => b.size - a.size || a.d - b.d); if (!l.length) return; l.forEach(q => { q.power = null; q.recruit = null; });
    const ups = mixed(c, l.length, r).sort((a, b) => WORTH.indexOf(a) - WORTH.indexOf(b)), free = L.CREW_MAX - c.crew.length, some = free > 0 && (r() < L.RECRUIT || c.crew.length < 2 || ups.length < l.length) ? l[Math.floor(r() * l.length)] : null; if (some) some.recruit = { sign: signOf(c.seed, c.signs), kind: deal(CLASSES, 1, r)[0] };
    rich.slice().sort((a, b) => b.hard - a.hard).filter(q => !q.recruit).forEach(q => { q.power = ups.shift() || null; });
  }

  // ---- lasting works ----
  /** What a work q stands on, in words for sameness: a street or a corner. */
  const spotOfWork = q => q.e !== undefined ? 'e' + q.e : 'n' + q.n, groundNow = c => G.groundOf(G.worldOf(c.seed), c.held, c.open);
  /** The streets a work takes, from the one you click: q.all, [street] or for ONE WAY [street, the corner they cannot enter from]. A DEAD END has the nearest street running beside it, a STEEL GATE the nearest one over your border, ONE WAY runs on straight from the end you click, RUBBLE lies in every street of its corner, a GRIDLOCK on it and the nearest corners round it. */
  function whole(c, q, ground) {
    if (q.all || q.e === undefined && WORK[q.kind].on !== 'corner') return q; const g = ground || groundNow(c), E = CITY.edges, N = CITY.nodes, own = e => g.streets[e] === YOURS, home = new Set([G.worldOf(c.seed).home].concat(c.held).map(d => G.worldOf(c.seed).districts[d].site)), inside = e => own(e) && g.corners[E[e].a] === YOURS && g.corners[E[e].b] === YOURS && E[e].kind !== 'tunnel'; if (q.kind === 'GRID') { if (!N[q.n]) return q; const had = G.worksOf(c.lasting).jam, l = [q.n]; for (let i = 0; i < l.length && l.length < G.LEVERS.GRID; i++) CITY.adj[l[i]].map(x => x.to).sort((a, b) => a - b).forEach(n => { if (l.length < G.LEVERS.GRID && !l.includes(n) && !home.has(n) && !had.has(n) && g.corners[n] === YOURS) l.push(n); }); return Object.assign({}, q, { all: l }); } if (q.kind === 'RUBBLE') return N[q.n] ? Object.assign({}, q, { all: CITY.adj[q.n].map(l => l.e).filter(e => own(e) && E[e].kind !== 'tunnel').sort((a, b) => a - b) }) : q; if (!E[q.e]) return q;
    const on = (e, n) => { const far = E[e].a === n ? E[e].b : E[e].a, dx = N[far][0] - N[n][0], dy = N[far][1] - N[n][1]; let b = null, top = 0.6; CITY.adj[far].forEach(l => { if (l.e === e || !inside(l.e)) return; const x = N[l.to][0] - N[far][0], y = N[l.to][1] - N[far][1], v = (x * dx + y * dy) / (Math.hypot(x, y) * Math.hypot(dx, dy) || 1); if (v > top) { top = v; b = l.e; } }); return b === null ? null : [b, far]; };
    const line = (n, k) => { const l = [[q.e, n]]; while (l.length < k) { const x = on(...l[l.length - 1]); if (!x || l.some(y => y[0] === x[0])) break; l.push(x); } return l; };
    if (q.kind === 'ONEWAY') return Object.assign({}, q, { all: line(q.from, LEVERS.ONE_RUN) }); const mid = e => [(N[E[e].a][0] + N[E[e].b][0]) / 2, (N[E[e].a][1] + N[E[e].b][1]) / 2], m = mid(q.e), dir = e => { const a = N[E[e].a], b = N[E[e].b], h = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1; return [(b[0] - a[0]) / h, (b[1] - a[1]) / h]; }, d0 = dir(q.e), beside = e => { const d = dir(e), p = mid(e), x = p[0] - m[0], y = p[1] - m[1]; return Math.abs(d[0] * d0[0] + d[1] * d0[1]) > 0.8 && Math.abs(x * d0[0] + y * d0[1]) < 60 && Math.abs(x * d0[1] - y * d0[0]) > 25; }, took = new Set([].concat(...c.lasting.filter(x => x.kind === q.kind).map(x => x.all || [x.e]))); let b = -1, near = 1e9; E.forEach(e => { if (e.i === q.e || !own(e.i) || took.has(e.i) || q.kind === 'STEEL' && e.kind === 'alley' || e.kind === 'tunnel' || q.kind === 'STEEL' && (g.corners[e.a] === YOURS) === (g.corners[e.b] === YOURS) || q.kind === 'DEAD' && (!inside(e.i) || !beside(e.i))) return; const p = mid(e.i), v = Math.hypot(p[0] - m[0], p[1] - m[1]); if (v < near) { near = v; b = e.i; } }); return Object.assign({}, q, { all: b < 0 ? [q.e] : [q.e, b] });
  }
  /** Why work q cannot be built, or ''. q: {kind, e: street} (ONE WAY also from: the corner they cannot enter from) or {kind, n: corner}, all in city numbers. ground: whose blocks they are, when known. */
  function noWork(c, q, ground) {
    const w = WORK[q.kind]; if (!w) return 'No such work.'; const there = c.lasting.find(x => spotOfWork(x) === spotOfWork(q)); if (there) return 'Your ' + WORK[there.kind].name + ' is there already. Choose another ' + w.on + '.'; const g = ground || groundNow(c);
    if (w.on === 'corner') return !CITY.nodes[q.n] || g.corners[q.n] !== YOURS ? 'That corner is not yours. Choose another.' : G.worldOf(c.seed).districts[G.worldOf(c.seed).home].site === q.n ? 'This is your HQ itself.' : c.held.some(d => G.worldOf(c.seed).districts[d].site === q.n) ? 'This is the site itself.' : q.kind === 'GRID' && G.worksOf(c.lasting).jam.has(q.n) ? 'This corner is gridlocked already.' : '';
    const e = CITY.edges[q.e]; if (!e || g.streets[q.e] !== YOURS) return 'That street is not yours. Choose another.'; if (e.kind === 'tunnel') return 'Not in a tunnel.'; const gate = (g.corners[e.a] === YOURS) !== (g.corners[e.b] === YOURS); if (q.kind === 'STEEL' && !gate) return 'A STEEL GATE goes over your border.'; if (q.kind === 'DEAD' && gate) return 'A DEAD END goes inside your ground, not on the border.'; if (q.kind === 'STEEL' && e.kind === 'alley') return 'No truck gets into this alley: a gate here would never open.'; if (q.kind === 'ONEWAY' && q.from !== e.a && q.from !== e.b) return 'Choose the end they cannot enter from.';
    const next = c.lasting.concat(whole(c, q, g)), bases = c.runs.length ? c.runs.map(x => x.base) : c.base ? [c.base] : []; if (bases.some(b => b.works.includes(q.e))) { const by = c.lasting.find(x => (x.all || [x.e]).includes(q.e)); return by ? 'Your ' + WORK[by.kind].name + ' closes this street already. Choose another.' : 'This street is closed already. Choose another.'; } if (bases.every(b => G.cornersOf(b, next))) return ''; const with1 = [...new Set(c.lasting.filter(x => bases.every(b => G.cornersOf(b, next.filter(y => y !== x)))).map(x => WORK[x.kind].name))]; return 'That would leave them no way at all' + (with1.length ? ': your ' + with1.join(' and your ') + (with1.length > 1 ? ' are' : ' is') + ' in the way' : '') + '. Choose another.';
  }
  // ---- the best play stays: what a raid leaves for the next ones ----
  /** What a play leaves, by the piece that made it: {piece, door: a JAM as REVOLVING DOOR}. */
  const leavesOf = q => q.piece === 'BOX' || q.piece === 'FIRE' ? 'DEAD' : q.piece === 'ORDERS' || q.piece === 'JAM' && q.door ? 'ONEWAY' : q.piece === 'JAM' || q.piece === 'FOAM' ? 'RUBBLE' : q.piece === 'DARK' ? 'GRID' : 'STEEL';
  const PIECES = { BOX: 'a container', WALL: 'a roadblock', GATE: 'a STEEL GATE', BRIDGE: 'a raised bridge' }, pieceName = q => TRAP[q.piece] ? whose(q.who, TRAP[q.piece].name) : PIECES[q.piece];
  /** A play by its pieces, the one that finished it last: ONYX's FOAM and a container. */
  const playName = q => (q.two ? pieceName(q.two) + ' and ' : '') + pieceName(q);
  /** What it did, in the words of a report: Round 2: ONYX's FOAM and a container, 4 units out, 3 units lose 61 steps between them. */
  const playSay = q => q.round < 0 ? cap1(playName(q)) + '.' : 'Round ' + (q.round + 1) + ': ' + [playName(q), q.out ? people(q.out) + ' out' : '', q.lost ? people(q.us) + (q.us > 1 ? ' lose ' : ' loses ') + steps(q.lost) + (q.us > 1 ? ' between them' : '') : ''].filter(x => x).join(', ') + '.';
  /** The plays of a raid that cost them something, best first: [{kind: what it leaves, score, lost, us, out, round, step, piece, who, two, n | e: where, next: the street on from there, in city numbers}]. */
  function playsOf(s) {
    const m = mapOf(s), L = LEVERS; return s.acts.filter(q => q.piece && (q.lost >= L.PLAY || q.out > 0)).map((q, i) => Object.assign({ kind: leavesOf(q), score: q.lost + L.PLAY_OUT * q.out, lost: q.lost, us: q.us, out: q.out, round: q.round, step: q.step, piece: q.piece, door: !!q.door, who: q.who || null, two: q.two || null, i }, q.n !== undefined ? { n: m.nodes[q.n].city, next: q.next >= 0 ? m.edges[q.next].city : -1 } : { e: m.edges[q.e].city })).sort((a, b) => b.score - a.score || a.i - b.i);
  }
  /** Plays for a campaign that starts in the middle, where no raid was played: what this crew could have done, by the seed; they tell of no numbers. */
  function madeUp(c) { const r = rng(c.seed * 139 + c.raid * 7 + 3), l = packs(c.crew, raidSeed(c.seed, c.raid), c.raid), own = [].concat(...l.map(p => p.traps.map(k => ({ piece: k, who: p.sign })))); return deal(own.concat({ piece: 'BOX', who: null }, { piece: 'WALL', who: null }), 99, r).map(q => Object.assign({ kind: leavesOf(q), score: 0, lost: 0, us: 0, out: 0, round: -1, step: 0, door: false, two: null }, q)); }
  /** What this raid offers to keep: its best plays, PLAYS at most, no two that leave the same, and only what still finds a place on the ground you hold. */
  function offerPlays(c) { const l = []; c.best.forEach(q => { if (l.length < LEVERS.PLAYS && !l.some(x => x.kind === q.kind)) { const at = suggest(c, q); if (at) l.push(Object.assign({}, q, { at })); } }); c.plays = l; c.build = l.map(q => q.kind); }
  /** Where a play would go first: its own spot when that stays yours (own), else the first place that takes it on a way the next raid may take, else any: a work as for noWork, or null. */
  function suggest(c, q) {
    const g = groundNow(c), on = WORK[q.kind].on, E = CITY.edges, ends = e => q.kind === 'ONEWAY' ? [{ kind: q.kind, e, from: E[e].a }, { kind: q.kind, e, from: E[e].b }] : [{ kind: q.kind, e }], made = [], fits = x => !noWork(c, x, g);
    if (q.n !== undefined && on === 'corner') made.push({ kind: q.kind, n: q.n }); else if (q.n !== undefined) (q.next >= 0 ? [q.next] : []).concat(CITY.adj[q.n].map(l => l.e)).forEach(e => made.push(q.kind === 'ONEWAY' ? { kind: q.kind, e, from: q.n } : { kind: q.kind, e })); else if (q.e !== undefined) made.push(...(on === 'corner' ? [{ kind: q.kind, n: E[q.e].a }] : ends(q.e)));
    const own = made.find(fits); if (own) return Object.assign({ own: true }, own); const ways = c.runs.length ? c.runs.map((_, i) => preview(c, i)) : [wayOf(raidOf(c))];
    for (const p of ways) for (let i = p.way.length - 2; i > 0; i--) { const x = on === 'corner' ? { kind: q.kind, n: p.way[i] } : q.kind === 'ONEWAY' ? { kind: q.kind, e: p.streets[i], from: p.way[i] } : { kind: q.kind, e: p.streets[i] }; if (fits(x)) return Object.assign({ own: false }, x); }
    for (const e of E) { if (g.streets[e.i] !== YOURS) continue; const x = on === 'corner' ? { kind: q.kind, n: e.a } : ends(e.i)[0]; if (fits(x)) return Object.assign({ own: false }, x); } return null;
  }
  /** Where a work comes from, for the map and the lists: RUBBLE, from raid 2: ONYX's FOAM. */
  const workSay = q => WORK[q.kind].name + (q.tale ? ', from raid ' + q.tale.raid + ': ' + q.tale.name : '');
  /** The streets round your HQ, HOME_NEAR blocks: the last raid comes there whatever you hold. */
  function nearHome(c) { const g = groundNow(c), w = G.worldOf(c.seed), d = far(CITY.adj, w.districts[w.home].site); return CITY.edges.filter(e => g.streets[e.i] === YOURS && d[e.a] <= LEVERS.HOME_NEAR && d[e.b] <= LEVERS.HOME_NEAR).map(e => e.i); }
  /** Your works that lie on their way now and no longer would with work q, for any netrun on offer: their numbers in c.lasting. The page warns before you build. */
  function losesWay(c, q) {
    const runs = c.runs.length ? c.runs.map((_, i) => i) : [], out = new Set(), on = (x, p) => (x.kind === 'GRID' ? x.all : x.kind === 'RUBBLE' ? [x.n] : []).some(n => p.way.includes(n)) || x.kind === 'ONEWAY' && x.all.some(y => p.streets.includes(y[0]));
    runs.forEach(i => { const a = preview(c, i), b = preview(c, i, q); c.lasting.forEach((x, k) => { if (on(x, a) && !on(x, b)) out.add(k); }); }); return [...out].sort((a, b) => a - b);
  }
  /** Keeps a play of the raid: q is the work it leaves, where it goes; nothing: keeps no more of them. */
  function leave(c, q) { if (c.phase !== 'work') return 'Not now.'; if (q) { const p = c.plays.find(x => x.kind === q.kind); if (!p) return 'Not on offer.'; const no = noWork(c, q); if (no) return no; const { own, ...z } = q; c.lasting = c.lasting.concat(whole(c, Object.assign({}, z, { tale: { raid: c.raid, name: playName(p) } }))); c.best = c.best.filter(x => x.kind !== q.kind); c.builds--; offerPlays(c); } else c.builds = 0; if (c.builds < 1 || !c.build.length) { c.builds = 0; c.build = []; c.plays = []; if (c.shape) HOOK.left(c); else if (c.runs.length) c.phase = 'map'; else openRaid(c); } return ''; }
  /** Your works on the ground held: what stays when the rest is lost. */
  function standOn(c, held, open) { const g = G.groundOf(G.worldOf(c.seed), held, open); return c.lasting.filter(q => q.kind === 'GRID' ? q.all.some(n => g.corners[n] === YOURS) : q.n !== undefined ? g.corners[q.n] === YOURS : g.streets[q.e] === YOURS).map(q => { if (!q.all) return q; const l = q.all.filter(x => q.kind === 'GRID' ? g.corners[x] === YOURS : g.streets[Array.isArray(x) ? x[0] : x] === YOURS); return l.length === q.all.length ? q : Object.assign({}, q, { all: l }); }); }
  /** The works that go with the site they come for. */
  const goesWith = c => { const l = standOn(c, c.held.filter(d => d !== c.next), c.open).map(spotOfWork); return c.lasting.filter(q => !l.includes(spotOfWork(q))); };
  /** What a netrun changes on the map and in the crew; with power false not its upgrade. */
  function take(c, q, power) { const g = G.after(G.worldOf(c.seed), c.held, c.open, q.d); c.held = g.held; c.open = g.open; c.hard = q.hard; c.base = q.base; c.start = q.start; if (q.recruit) { c.crew = c.crew.concat(q.recruit); c.signs++; } if (power !== false && q.power) c.power = c.power.concat(q.power); }
  /** The way the first units would take in the raid after netrun i: {way: corners, streets: both in city numbers, own: how many blocks of it are yours, start: the corp district they come from}. Read from the very raid that would follow. work: also with this one built. */
  function preview(c, i, work) { const z = Object.assign({}, c, work ? { lasting: c.lasting.concat(whole(c, work)) } : {}); take(z, c.runs[i], false); return Object.assign(wayOf(raidOf(z)), { start: c.runs[i].start }); }
  /** Which of your works that raid would meet: those at a corner of the way. Their names. */
  const worksOn = (c, i) => onWay(c, i).map(q => WORK[q.kind].name);
  function onWay(c, i) { const p = preview(c, i), at = new Set(p.way), E = CITY.edges; return c.lasting.filter(q => q.kind === 'GRID' ? q.all.some(n => at.has(n)) : (q.all || [q.e]).some(x => { const e = E[Array.isArray(x) ? x[0] : x]; return at.has(e.a) || at.has(e.b); })); }
  function wayOf(s) { const m = mapOf(s), ns = route(s, leadOf(m)), es = ns.slice(1).map((n, i) => m.adj[ns[i]].find(l => l.to === n).e); return { way: ns.map(n => m.nodes[n].city), streets: es.map(e => m.edges[e].city), own: ns.filter(n => m.zone[n] === YOURS).length - 1 }; }
  /** How many blocks you hold, your HQ's included. */
  const blocksHeld = c => { const w = G.worldOf(c.seed); return [w.home].concat(c.held).reduce((n, d) => n + w.districts[d].size, 0); }, siteKind = (c, d) => G.worldOf(c.seed).districts[d].kind;
  /**
   * Takes the finished raid into the campaign. The site is lost with everything that stands there, your works too, and with it what it brought; burned clean, its blocks are contested ground (the DMZ), otherwise the corp's. What stands on ground you keep is there next time.
   * What is left decides the rest, by the evidence bar (fate). Health 0 ends the campaign; so does living through Heat 100: then one netrun is left to win it.
   */
  function closeRaid(c) {
    const s = c.s, f = s && s.result; if (c.phase !== 'raid' || !s || s.phase !== 'done') return 'Not now.'; const m = mapOf(s), t = s.streets.target; c.hq = Math.max(0, c.hq - f.cost); if (c.hq > 0) c.hq = Math.min(LEVERS.HQ, c.hq + f.back); c.held = c.held.filter(d => d !== t); c.hit = c.hit.concat(t); const goes = s.goals ? s.goals.filter(g => g.fell).map(g => g.d) : []; if (c.shape) { const lost = (s.goals ? goes : [t]).filter(d => d !== G.worldOf(c.seed).home); c.held = c.held.filter(d => !lost.includes(d)); if (f.clean || c.shape.scorch) c.open = c.open.concat(lost.filter(d => !c.open.includes(d))); c.hit = c.hit.concat(goes); } else if (f.clean) c.open = c.open.concat(t);
    const g = groundNow(c), here = k => m.edges.some(e => e.city === k), at = k => m.nodes.some(n => n.city === k), had = c.lasting; c.lasting = standOn(c, c.held, c.open);
    c.standing = { blocks: c.standing.blocks.filter(e => !here(e)).concat(s.blocks.filter(e => !m.steel.has(e) && !s.hired.includes(e)).map(e => m.edges[e].city)).filter(e => g.streets[e] === YOURS), traps: c.standing.traps.filter(q => !at(q.n)).concat(s.traps.filter(q => !q.sprung && !q.buy).map(q => Object.assign({ n: m.nodes[q.n].city, kind: q.kind }, q.twin ? { twin: true } : {}, q.who ? { who: q.who } : {}))).filter(q => g.corners[q.n] === YOURS), since: {} };
    // since: the raid each piece was placed in
    const old = s.old.since; c.standing.blocks.forEach(e => { c.standing.since['e' + e] = old['e' + e] === undefined ? c.raid : old['e' + e]; }); c.standing.traps.forEach(q => { c.standing.since['n' + q.n] = old['n' + q.n] === undefined ? c.raid : old['n' + q.n]; });
    // drop takes the newest rank; at rank I that is the upgrade itself
    const lost = f.drop ? c.power[c.power.length - 1] : null, lostRank = lost ? rankIn(c.power, lost) : 0; if (lost) c.power = c.power.slice(0, -1); if (f.gone) c.crew = c.crew.filter(q => q.sign !== s.who); c.crew = c.crew.filter(q => !s.left.some(x => x.sign === q.sign));
    c.results.push(Object.assign({ raid: c.raid, heat: LEVERS.HEAT[c.raid], hard: s.hard, steps: s.steps, who: s.who, kind: s.skill, took: lost, tookRank: lostRank, site: t, brought: siteKind(c, t) || null, fell: s.goals ? s.goals.filter(g => g.fell).map(g => g.kind) : [], pair: s.goals ? s.goals.map(g => g.kind) : null, behind: s.left.map(x => Object.assign({}, x)), held: blocksHeld(c), works: had.length - c.lasting.length, wrecks: 0, wreckGone: '' }, f)); c.combos = c.combos.concat((s.combo || []).map(q => Object.assign({ raid: c.raid }, q))); c.gone = s.gone.slice(); c.best = playsOf(s); c.raid++; c.gains = f.up; c.worksPaid = f.leaves || 1; c.base = null; c.runs = [];
    if (c.shape && c.hq > 0) { HOOK.next(c); keepWrecks(c, s.wrecks.map(e => m.edges[e].city)); if (c.gains > 0) { offerPicks(c); if (c.offer.length) { c.phase = 'gain'; return ''; } } toWork(c); return ''; }
    if (c.raid >= LEVERS.RAIDS || c.hq <= 0) { c.gains = 0; c.phase = 'end'; c.won = c.hq > 0; return ''; } c.next = targetOf(c); offerRuns(c); keepWrecks(c, s.wrecks.map(e => m.edges[e].city)); if (c.gains > 0) { offerPicks(c); if (c.offer.length) { c.phase = 'gain'; return ''; } } toWork(c); return '';
  }
  /** ROADBLOCK FOR GOOD: the wrecks of a raid stay in the streets like a work, on ground you kept, and only while they leave a way to every site of the next raid. What became of them goes into the results. */
  function keepWrecks(c, l) {
    const g = groundNow(c), r = c.results[c.results.length - 1], bases = c.runs.length ? c.runs.map(q => q.base) : c.base ? [c.base] : []; l.forEach(e => {
      if (g.streets[e] !== YOURS) { r.wreckGone = r.wreckGone || 'ground'; return; } const q = { kind: 'WRECK', e, all: [e], tale: { raid: c.raid, name: 'a container on a truck' } }, next = c.lasting.concat(q); if (c.lasting.some(x => spotOfWork(x) === spotOfWork(q))) return; if (!bases.every(b => G.cornersOf(b, next))) { r.wreckGone = 'way'; return; } c.lasting = next; r.wrecks++;
    });
  }
  /** After what the raid paid in upgrades: what each netrun pays is drawn, and you keep one of its best plays in the streets or, after a HARD raid with nothing left, two. A raid without one offers none (noPlay). With no district left that fits a netrun the raid simply comes after that. */
  function toWork(c) { c.offer = []; c.gains = 0; if (!c.shape) payRuns(c); if (c.made) { c.best = madeUp(c); c.made = false; } offerPlays(c); c.noPlay = !c.plays.length; c.builds = c.noPlay ? 0 : (c.worksPaid || 1) + (c.shape ? c.shape.builds : 0); if (!c.noPlay) c.phase = 'work'; else if (c.shape) HOOK.left(c); else if (c.runs.length) c.phase = 'map'; else openRaid(c); }
  /** Whether taking upgrade k asks which one to give up: a new one with MAX_PICKS in hand. */
  const mustDrop = (c, k) => !c.power.includes(k) && distinct(c.power).length >= LEVERS.MAX_PICKS;
  /** Adds an upgrade, or a rank to one you have; a new one with MAX_PICKS in hand replaces drop and all its ranks. Returns why not, or ''. */
  function gain(c, k, drop) { if (rankIn(c.power, k) >= LEVERS.RANKS) return 'It is at rank III already.'; if (mustDrop(c, k)) { if (!c.power.includes(drop)) return 'You carry ' + LEVERS.MAX_PICKS + '. Choose the one it replaces.'; c.power = c.power.filter(x => x !== drop); } c.power = c.power.concat(k); return ''; }
  /** Takes upgrade k, paid by a raid. No k: keep what you have. */
  function pick(c, k, drop) { if (c.phase !== 'gain') return 'Not now.'; if (k) { if (!c.offer.includes(k)) return 'Not on offer.'; const no = gain(c, k, drop); if (no) return no; } c.gains--; if (c.gains > 0) offerPicks(c); if (c.gains < 1 || !c.offer.length) { if (c.shape) HOOK.picked(c); else if (c.raid) toWork(c); else { c.gains = 0; openRaid(c); } } return ''; }
  /** Takes netrun i of the three: its blocks and its upgrade or recruit are yours, and the raid it drew begins. drop: the upgrade that makes room; 'none' leaves the new one. */
  function run(c, i, drop) {
    if (c.phase !== 'map') return 'Not now.'; const q = c.runs[i]; if (!q) return 'Not on offer.'; if (q.power && drop !== 'none') { const no = gain(c, q.power, drop); if (no) return no; } take(c, q, false);
    Object.assign(c.results[c.results.length - 1] || {}, { won: q.d, heldThen: blocksHeld(c) }); openRaid(c); return '';
  }
  return {
    siteName, speed, cls, GROW, areaOf, postOf, lineAt, lineOn, linesNow, giftWall, giftTrap, inArea,
    G, YOURS, DMZ, CORP, LEVERS, KINDS, COMBO, COMBOS, STATE, STATES, EFFECT, EFFECTS, FAMILY, FAMILIES, numAt, num, TWELVE, NAMED, isNamed, endedBy, comboLine, comboWorth, tally, whereOf, cast, notFor, notSay, spares, almost, twinSay, stillStand, ramming, arrived, worthNow, voice, freed, intro, trucksSeen, tight, workEffect, stays, bestAct, actSay, crowdLoss, bigMove, bigSwap, dull, thrown, worksOn, canPost, staffed, unposted, openPlaces, post, postSay, burns, victims, stopped, stuck, passing, between, TRAP, UNIT, SPECIAL, CARDS, CLASS, CLASSES, SIGNS, SITE, SITES, POWER, POWERS, WORTH, WORK, WORKS, CITY, HOUSES, LOTS, crewOf, kindsOf, packs, useful, drawColumn, readMap, build, mapOf, roundOf, area, sitesOf, siteKind,
    newRaid, guard, live, known, onMap, unitName, names, has, trapLen, trapSay, bridgeLen, raising, cap1, cls, spotOf, field, route, planner, hears, eta, arrivals, slowArrivals, copy, advance, evidence, costOf, fate, zones, bandsOf, bandOf, ahead, walkFrom, room, noBlock, noNewBlock, noneLeft, canBlock, noTrap, gifted, canSet, trapsAt, block, trap, twin, wire, wired, rank, rankIn, distinct, atRank, ROMAN, cardOf, nextRank, mustDrop, canGet, gateAt, noGate, gate, rewire, lasts, undo, start, settle, drives, movesLeft, noMove, drive, apart, canAgain, sprungAt, rearm,
    wayIn, ready, longSay, lastsSay, breaking, noHand, wallsNow, cardsSay, DROP, spent, seals, openers, inYard, crushed, under, strides, reach, talsOf, tal, owns, sides, sideOf, sideWay, aim, streets8, fused, turnAt, retool, canRefit, mender, shape8, down, gateLike, affected, named, caught, catchAt, why, spring, fire, burnTime, comboSay, partners, silenced, comesBack, driveFar, choice, asked, unlaid, mayStay, stayBurns, stay, burnNow, boat, sacrifice, front, step, outlook, prospect, lasts4, burnsIn, placeAt, placesAt, placeOf, placeName, coverOf, onDuty, now8, spare, kitIn, kitAt, blocksLeft, noKit, standing, placesUp, isPlace, goalOf, inPlace, fellSay, leadOf, sealed, watch, heldBack, nearSite, door, news, urgent, tell, halt, contact, missed, shorter, powerless, cutting, cutSay, whose, theirs, ownerOf, inHand, handBlock, handTrap, bestStreet, lesson, total, burned, steps, blocksOf, times,
    HOOK, signOf, newCampaign, offerPicks, offerRuns, payRuns, toWork, noWork, whole, losesWay, playsOf, playSay, playName, leavesOf, suggest, workSay, nearHome, onWay, leave, goesWith, standOn, groundNow, preview, wayOf, closeRaid, raidOf, pick, run, blocksHeld, raidSeed
  };
});
