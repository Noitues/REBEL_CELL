// Mock S, Slow Burn (version 9): the rules. Pure and seeded: same seed and moves = same raid. The page, the bots and the tests all use this file.
// The corp's column pushes through the DMZ into your ground to one of your sites. ground.js says who holds which blocks, what each site is, and which streets a raid plays on.
(function (root, make) { if (typeof module === 'object' && module.exports) module.exports = make(require('./ground.js')); else root.SlowBurn = make(root.SlowGround); })(typeof self !== 'undefined' ? self : this, function (G) {
  'use strict';
  const { CITY, HOUSES, LOTS, FAR, YOURS, DMZ, CORP, links, far, rng, deal } = G;
  const LEVERS = Object.assign(G.LEVERS, {
    // what a raid is made of; EXTRA and HARD_EXTRA: trucks and bikes more in a raid and in a HARD one; CLOCK: the most steps before the next group comes, from START and from the second group on
    EVIDENCE: [28, 38, 49, 73], HARD_EVIDENCE: [0, 1, 3, 0], PER_CORP: 2, TROOPERS: [3, 4, 4, 4], LATE: [[1, 2], [1, 2], [1, 2], [1, 2]], RAIDS: 4, CLOCK: [10, 10], EXTRA: [0, 1, 1, 1], HARD_EXTRA: [0, 2, 2, 1],
    // what it costs: the Heat of each raid, the health a failed one takes, the share burned at each step, and the share of the loss below and in each of them; CLEAN_BACK: what a HARD raid with nothing left gives back
    HEAT: [25, 50, 75, 100], FULL: [10, 30, 60, 100], BANDS: [0.66, 0.75, 0.83, 0.92], PART: [1, 0.75, 0.5, 0.25, 0.1, 0], CLEAN_BACK: 5, STAY: 0.08,
    HQ: 100, MAX_PICKS: 4, FIRST_PICKS: 1, ROADBLOCKS: 2, HOLD: 3, CREW: 3, CREW_MAX: 4, RECRUIT: 0.5, HOLDER_BLOCKS: 1, OUTSIDE: 2, SCAVENGE: 1, DRIVES: 1, DRIVE_FAR: 4, JUMP_PICKS: 3, JUMP_WORKS: 2, LESSON: [4, 2], LESSON_HELD: 4, LESSON_TRIES: 16,
    // units and traps; MORE: how many of your crew bring one more trap of their own, by raid
    SMASH: 2, CUT: 3, COMMAND: 3, BRIDGE: 2, GAP: [0, 1, 2], AHEAD: 2, TWICE: 2, LEN: { JAM: 2, FOAM: 3, ORDERS: 3, FIRE: 3, DARK: 3 }, REACHES: { JAM: 0, FOAM: 1, ORDERS: 0, FIRE: 0, DARK: 2 }, CARD_HOLD: 3, CARD_BACK: 3, CARD_FAST: 5, REWIRE: 2, MORE: [0, 0, 1, 2],
    // what RUN stops for: so many on one street or corner in reach of a FREIGHT YARD; the first unit so many blocks from the site
    BUNCH: 3, NEAR_SITE: 4,
    // upgrades: [rank I, II, III] where a rank counts. STICKY: steps FOAM holds longer; BONFIRE: steps longer; LOOSE_FAR: blocks a roadblock moves; LOOSE_HOLD: steps a moved one holds whoever stands beside it; DOOR: steps it turns, DOOR_BACK: blocks it turns them back; PASS: blocks FALSE ORDERS reach further; NIGHT: they lose every so-manieth step; TWINS: traps doubled a round; MINUTE_MORE: roadblocks more a round; MINUTE_TRAPS: traps more a raid; COOL: steps until the wired trap is set again
    RANKS: 3, NIGHT_REACH: 6, NIGHT_LEN: 10, NIGHT_EVERY: [4, 3, 2], BONFIRE_LEN: [1, 3, 5], DOOR: 6, DOOR_BACK: [7, 10, 13], PASS: [1, 3, 5], STICKY: [0, 1, 2], BONFIRE: 1, LOOSE: 3, LOOSE_FAR: 6, LOOSE_HOLD: [1, 3, 5], MINUTE: 3, MINUTE_MORE: 1, MINUTE_TRAPS: [2, 4, 6], TWINS: [1, 2, 3], COOL: [10, 8, 6],
    /**
     * The combo upgrades, one row each. A new combo that uses a state and an effect that exist is one more row here; rules, map, report, bots and tests read this table.
     * on: the piece that sets it off when it is used, a kind of trap or BOX (a container). state: what it meets there (STATE). effect: what then happens (EFFECT), with its numbers: times, and more by rank I, II, III.
     * needs: the traps the crew has to bring, one of each list. say: its one line; {more} stands for what the rank adds, not for an upgrade it cannot be carried with.
     */
    COMBO: {
      PINNED: { name: 'PINNED', on: 'JAM', state: 'SLOWED', effect: 'LONGER', times: 2, more: [0, 3, 6], needs: [['JAM'], ['DARK']], not: 'DOOR', two: 'JAM + BLACKOUT', say: 'JAM holds twice as long{more}, and stays shut as long, when it catches somebody slowed: in BLACKOUT, on a GRIDLOCK corner or in RUBBLE.' },
      STAMPEDE: { name: 'STAMPEDE', on: 'ORDERS', state: 'BLOCKED', effect: 'FURTHER', times: 2, more: [0, 3, 6], needs: [['ORDERS'], ['FIRE']], two: 'FALSE ORDERS + CAR FIRE', say: 'FALSE ORDERS send whoever is stopped by CAR FIRE back twice as far{more}, and they take along whoever they meet.' },
      CRUSH: { name: 'CRUSH', on: 'BOX', state: 'STUCK', effect: 'ALL', more: [1, 2, 3], needs: [['FOAM', 'JAM']], two: 'container + FOAM or JAM', say: 'A container takes out everybody held by FOAM or JAM on the street it hits{more}, not only one.' },
      WILDFIRE: { name: 'WILDFIRE', on: 'FIRE', state: 'FOAMED', effect: 'SPREAD', more: [2, 4, 6], needs: [['FOAM'], ['FIRE']], two: 'CAR FIRE + sprung FOAM', say: 'CAR FIRE beside sprung FOAM shuts every corner the FOAM covers and holds those in it as long as it burns{more}.' }
    },
    // sites, two of a kind at most: a round: roadblocks, thrown stalls, evidence a boat takes, traps for the DMZ; a raid: containers a FREIGHT YARD drops, within so many meters of the site; POWER: steps a trap lasts longer
    SITE_MOST: 2, GARAGE: 1, PARKED: 2, MARKET: 1, THROWN: 3, FREIGHT: 1, YARD: 600, BOAT: 2, POWER: 1, RADIO: 2,
    // a STEEL GATE: how often it opens and shuts, a raid or (GATE_ROUND) a round
    GATE_OPENS: 1, GATE_SHUTS: 1, GATE_ROUND: false,
    // lasting works: how many kinds you choose from; BURN ROOM: so many steps with a unit so near the site burn one more
    WORK_OFFERS: 3, ONE_RUN: 4, ROOM: 3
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
    ORDERS: { name: 'FALSE ORDERS', say: (t, has) => 'Everyone on its corner walks back ' + blocksOf(t) + (has('PASS') ? ' and takes along whoever they meet.' : '.') },
    FIRE: { name: 'CAR FIRE', say: (t, has) => 'Shuts its corner' + (has('BONFIRE') ? ' and the corners beside it' : '') + ' for ' + steps(t) + '. Spring it before they get there.' },
    DARK: { name: 'BLACKOUT', say: (t, has, x2) => has('NIGHT') ? blocksOf(LEVERS.NIGHT_REACH) + ' round for ' + steps(t) + ': they lose ' + (x2 ? ['', 'every second step', 'two steps of three', 'three steps of four'][has('NIGHT')] : 'every ' + TH[atRank(LEVERS.NIGHT_EVERY, has('NIGHT'))] + ' step') + ', nobody hears the commander, and the scout finds nothing.' : 'Two blocks round for ' + steps(t) + ': ' + (x2 ? 'quarter' : 'half') + ' speed, and the scout finds nothing.' }
  };
  // one line each; marks: the traps that do nothing (0) or double (2) to it
  const UNIT = {
    SCOUT: { name: 'SCOUT', say: 'Stops at a trap to cut it. Spring it within ' + steps(LEVERS.CUT) + ', or it is gone.', marks: {} }, TROOPER: { name: 'TROOPER', say: 'No tricks.', marks: {} },
    TRUCK: { name: 'RAM TRUCK', say: 'Smashes a roadblock open for all in ' + steps(LEVERS.SMASH) + '. No alleys. Never walks back. FOAM holds it twice as long.', marks: { ORDERS: 0, FOAM: 2 } },
    BIKE: { name: 'BIKE', say: '2 blocks a step. JAM and FOAM hold it twice as long.', marks: { JAM: 2, FOAM: 2 } },
    COMMANDER: { name: 'COMMANDER', say: 'While it walks free, units within ' + LEVERS.COMMAND + ' blocks of it shake off any hold after 1 step and never walk back. Hold it first; it is free again when that ends.', marks: {} }
  };
  const SPECIAL = ['TRUCK', 'BIKE', 'COMMANDER'];
  const CARDS = {
    SPIKE: { name: 'SPIKE', say: () => 'everyone on the map is held ' + steps(LEVERS.CARD_HOLD) + ', on top of any other hold' }, GHOST: { name: 'GHOST', say: () => 'everyone on the map but the truck walks back ' + blocksOf(LEVERS.CARD_BACK) }, OVERCLOCK: { name: 'OVERCLOCK', say: () => 'the next ' + steps(LEVERS.CARD_FAST) + ' burn double' },
    REWIRE: { name: 'REWIRE', say: () => 'move up to ' + LEVERS.REWIRE + ' of your ready traps to other corners' }, KILL: { name: 'KILL SWITCH', say: () => 'the unit in front is out for good' }
  };
  /** The four classes of netrunner. brings: the traps each adds to the raid; blocks: roadblocks, once; copies: more of a kind the others bring. hold: what one can do while holding the site. */
  const CLASS = {
    SAPPER: { name: 'SAPPER', brings: ['FOAM', 'FIRE'], blocks: 1, hold: () => 'One more roadblock each round.' },
    GUNNER: { name: 'GUNNER', brings: ['JAM', 'JAM'], blocks: 0, hold: () => 'Moves a roadblock ' + times(LEVERS.DRIVES) + ' a round while they walk, ' + LEVERS.DRIVE_FAR + ' blocks at most.' },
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
    GARAGE: { name: 'GARAGE', mark: 'G', say: n => n * LEVERS.GARAGE + ' more roadblock' + (n * LEVERS.GARAGE > 1 ? 's' : '') + ' each round, ' + n * LEVERS.GARAGE + ' may move while they walk, and a truck needs ' + steps(n * LEVERS.PARKED) + ' longer for any.' },
    RADIO: { name: 'RADIO MAST', mark: 'R', say: n => n * LEVERS.RADIO + ' more trap' + (n * LEVERS.RADIO > 1 ? 's' : '') + ' each round for the DMZ. Traps there never count.' }
  };
  const SITES = Object.keys(SITE);
  /**
   * Upgrades: two for each class, offered only while that class is in your crew, and some for any crew. say(n): the whole rule at rank n (I when left out); more(n): what rank II or III adds.
   * Rank I changes a rule, II and III move one number of it.
   */
  const POWER = {
    STICKY: { name: 'STICKY', cls: 'SAPPER', say: n => 'Held units also hold whoever walks into them.' + (atRank(LEVERS.STICKY, n || 1) ? ' FOAM holds ' + steps(atRank(LEVERS.STICKY, n || 1)) + ' longer.' : ''), more: n => 'FOAM holds ' + gain1(LEVERS.STICKY, n, steps) + ' longer' },
    BONFIRE: { name: 'BONFIRE', cls: 'SAPPER', say: n => 'CAR FIRE shuts the corners beside it too, ' + steps(atRank(LEVERS.BONFIRE_LEN, n || 1)) + ' longer.', more: n => 'burns ' + gain1(LEVERS.BONFIRE_LEN, n, steps) + ' longer' },
    LOOSE: { name: 'LOOSE BARRICADES', cls: 'GUNNER', say: n => 'Move a roadblock ' + times(LEVERS.LOOSE) + ' a round while they walk, ' + LEVERS.LOOSE_FAR + ' blocks at most.' + ' It goes up right at them and holds whoever stands beside it ' + steps(atRank(LEVERS.LOOSE_HOLD, n || 1)) + '.', more: n => 'it holds them ' + gain1(LEVERS.LOOSE_HOLD, n, steps) + ' longer' },
    DOOR: { name: 'REVOLVING DOOR', cls: 'GUNNER', say: n => 'JAM holds nobody. It turns back whoever stands there, and for ' + steps(LEVERS.DOOR) + ' whoever walks in, ' + blocksOf(atRank(LEVERS.DOOR_BACK, n || 1)) + '.', more: n => 'turns them back ' + gain1(LEVERS.DOOR_BACK, n, blocksOf) + ' further' },
    PASS: { name: 'PASS IT ON', cls: 'HACKER', say: n => 'Units sent back take along everyone they meet, trucks and commanders too; not those who walk into a REVOLVING DOOR.' + (atRank(LEVERS.PASS, n || 1) ? ' FALSE ORDERS: ' + blocksOf(atRank(LEVERS.PASS, n || 1)) + ' further.' : ''), more: n => 'FALSE ORDERS send ' + gain1(LEVERS.PASS, n, blocksOf) + ' further' },
    NIGHT: { name: 'LONG NIGHT', cls: 'HACKER', say: n => 'BLACKOUT reaches ' + LEVERS.NIGHT_REACH + ' blocks for ' + steps(LEVERS.NIGHT_LEN) + ' and drowns out the commander. They lose only every ' + TH[atRank(LEVERS.NIGHT_EVERY, n || 1)] + ' step.', more: n => 'they lose every ' + TH[atRank(LEVERS.NIGHT_EVERY, n)] + ' step' },
    DOUBLE: { name: 'DOUBLE UP', cls: 'FIXER', say: n => 'Each round, ' + (atRank(LEVERS.TWINS, n || 1) > 1 ? atRank(LEVERS.TWINS, n) + ' traps' : 'one trap') + ' you place ' + (atRank(LEVERS.TWINS, n || 1) > 1 ? 'are' : 'is') + ' doubled: twice as long, as far or as slow. A JAM also covers the corners beside it.', more: n => 'doubles ' + atRank(LEVERS.TWINS, n) + ' traps a round' },
    MINUTE: { name: 'LAST MINUTE', cls: 'FIXER', say: n => 'Any number of held pieces while they walk, even right at them. ' + LEVERS.MINUTE_MORE + ' more roadblock a round, ' + atRank(LEVERS.MINUTE_TRAPS, n || 1) + ' more trap' + (atRank(LEVERS.MINUTE_TRAPS, n || 1) > 1 ? 's' : '') + ' a raid. Planning allows only ' + LEVERS.MINUTE + ' roadblocks.', more: n => gain1(LEVERS.MINUTE_TRAPS, n, String) + ' more traps a raid' },
    WIRES: { name: 'TRIPWIRES', cls: null, say: n => 'Once a raid, wire one trap: it springs by itself on the first unit it would touch and is set again after ' + steps(atRank(LEVERS.COOL, n || 1)) + '. You cannot spring that one.', more: n => 'set again after ' + steps(atRank(LEVERS.COOL, n)) }
  };
  /** The combo upgrades of the table, for any crew that brings what they need. None of them does anything without the upgrade. */
  const COMBO = LEVERS.COMBO, COMBOS = Object.keys(COMBO);
  /** What a combo can do: unit: how its number reads; word: that number in the card; rank: what a rank adds to the card; tell: the report, from {us, len, corners}. The rules are in holdOf (LONGER), backOf (FURTHER), victims (ALL) and burns (SPREAD). */
  const EFFECT = {
    LONGER: { word: n => ' and ' + steps(n) + ' more', rank: n => 'holds them ' + steps(n) + ' longer', tell: (c, who) => who + ' held ' + c.len },
    FURTHER: { word: n => ' and ' + blocksOf(n) + ' more', rank: n => 'back ' + blocksOf(n) + ' further', tell: (c, who) => who + ' back ' + c.len },
    ALL: { word: n => ' and within ' + blocksOf(n) + ' of it', rank: n => 'reaches ' + blocksOf(n) + ' further', tell: (c, who) => who + ' out' },
    SPREAD: { word: n => ', ' + steps(n) + ' longer', rank: n => 'burns ' + steps(n) + ' longer', tell: (c, who) => c.corners + ' corners shut for ' + steps(c.len) + (c.us.length ? ', ' + who + ' in it' : '') }
  };
  const EFFECTS = Object.keys(EFFECT);
  COMBOS.forEach(k => { const q = COMBO[k], E = EFFECT[q.effect]; POWER[k] = { name: q.name, cls: null, combo: true, needs: q.needs, not: q.not, two: q.two, say: n => { const v = atRank(q.more, n || 1); return q.say.replace('{more}', v ? E.word(v) : ''); }, more: n => gain1(q.more, n, E.rank) }; });
  /** What rank n of a lever adds to the one before, in words. */
  function gain1(list, n, word) { return word(Math.abs(atRank(list, n) - atRank(list, n - 1))); }
  /** What a card for upgrade k shows when you would then have rank n: at I the rule, later only what the rank adds. */
  const cardOf = (k, n) => n > 1 ? ROMAN[n] + ': ' + POWER[k].more(n) + '.' : POWER[k].say(1);
  // by what each saves alone (node bal.js upgrades): the hard raid's netrun carries the better one
  const WORTH = ['CRUSH', 'WIRES', 'BONFIRE', 'NIGHT', 'STAMPEDE', 'LOOSE', 'DOUBLE', 'STICKY', 'DOOR', 'PASS', 'WILDFIRE', 'MINUTE', 'PINNED'];
  /** Lasting works: what you leave in the streets between raids. on: what you click. */
  const WORK = {
    DEAD: { name: 'DEAD END', on: 'street', say: () => 'A street inside your ground and the nearest one beside it are walled up for good, for trucks too.' },
    STEEL: { name: 'STEEL GATE', on: 'street', say: () => 'A street over your border and the one nearest to it start every raid shut. You may open it ' + times(LEVERS.GATE_OPENS) + ' and shut it ' + times(LEVERS.GATE_SHUTS) + (LEVERS.GATE_ROUND ? ' a round.' : ' a raid.') + ' A truck breaks it open in ' + steps(LEVERS.STEEL) + '.' },
    ONEWAY: { name: 'ONE WAY', on: 'street', say: () => 'Up to ' + LEVERS.ONE_RUN + ' streets in a row can no longer be walked in the direction away from the end you click.' },
    RUBBLE: { name: 'RUBBLE', on: 'corner', say: () => 'Every street at a corner takes everybody ' + steps(LEVERS.RUBBLE) + ' longer.' },
    GRID: { name: 'GRIDLOCK', on: 'offer', say: () => 'Everyone takes ' + steps(G.LEVERS.GRID_SLOW) + ' longer on each of these corners. Their way does not take that into account: lead them through.' },
    ROOM: { name: 'BURN ROOM', on: 'site', say: () => 'While you hold that site, every raid burns 1 more in each of the last ' + steps(LEVERS.ROOM) + ' before they are in.' }
  };
  const WORKS = Object.keys(WORK);
  const POWERS = Object.keys(POWER);
  /** Whether this roster can use an upgrade: it has the class, or brings the traps a combo needs. power: what you carry, for the two that exclude each other (REVOLVING DOOR leaves PINNED nobody to hold). */
  const useful = (k, crew, power) => (!POWER[k].cls || crew.some(q => q.kind === POWER[k].cls)) && (!POWER[k].needs || POWER[k].needs.every(l => l.some(t => kindsOf(crew).includes(t)))) && !(power && power.some(p => POWER[k].not === p || POWER[p].not === k));

  /** Who comes, in marching order, with the round each joins in: by raid, kind of raid and seed only, never by what you bring. A HARD raid is the normal one with HARD_EXTRA specials more. */
  function drawColumn(seed, raid, hard) {
    const r = rng(seed * 61 + raid * 17 + 5), list = [], two = deal(['TRUCK', 'BIKE'], 2, r), late = LEVERS.LATE[raid]; if (raid === 0) list.push([two[0], 1]); if (raid === 1) list.push([two[0], 0], [two[1], 1 + Math.floor(r() * 2)]);
    if (raid >= 2) { deal(SPECIAL, 3, r).forEach((k, i) => list.push([k, raid === 2 ? i : Math.max(0, i - 1)])); if (raid === 3) list.push([deal(SPECIAL, 1, r)[0], 2]); } const more = (n, q) => { for (let i = 0; i < n; i++) list.push([deal(['TRUCK', 'BIKE'], 1, q)[0], 1 + i % 2]); }; more(LEVERS.EXTRA[raid], rng(seed * 71 + 13)); if (hard) { const n = LEVERS.HARD_EXTRA[raid], q = rng(seed * 67 + 9); if (raid === 1 && n) list.push(['COMMANDER', 1]); more(raid === 1 ? n - 1 : n, q); }
    const of = k => list.filter(x => x[0] === k), foot = Array.from({ length: LEVERS.TROOPERS[raid] }, () => ['TROOPER', 0]), group = k => Array.from({ length: late[k - 1] }, () => ['TROOPER', k]);
    return [['SCOUT', 0]].concat(foot.slice(0, 1), of('TRUCK'), foot.slice(1, 2), of('COMMANDER'), foot.slice(2), group(1), group(2), of('BIKE'));
  }

  // ---- the streets round one raid ----
  /** The part of the city this raid plays on, with its own corner numbers: what fits the screen round the way, SLACK extra blocks at most. zone and lane: whose each corner and street is. */
  function readMap(d) {
    const W = G.worksOf(d.lasting), shut = new Set(d.works), g = G.groundOf(G.worldOf(d.world), d.held, d.open), old = d.corners, ix = new Map(old.map((n, i) => [n, i])), nodes = old.map((n, i) => ({ i, id: 'C' + i, x: CITY.nodes[n][0], y: CITY.nodes[n][1], tunnel: -1, city: n })), edges = [];
    CITY.edges.forEach(e => { if (ix.has(e.a) && ix.has(e.b)) edges.push({ i: edges.length, a: ix.get(e.a), b: ix.get(e.b), kind: W.dead.has(e.i) ? 'dead' : shut.has(e.i) ? 'works' : e.kind, mark: e.mark, via: e.via, city: e.i }); }); const of = new Map(edges.map(e => [e.city, e.i])), list = l => [...l].filter(e => of.has(e)).map(e => of.get(e)).sort((a, b) => a - b), entry = ix.get(d.from), one = new Map(); W.one.forEach((n, e) => { if (of.has(e)) one.set(of.get(e), ix.get(n)); });
    return build(nodes, edges, { entry, exit: ix.get(d.site), lead: [entry], joins: d.joins.map(n => ix.get(n)), lines: d.lines, way: d.way, house: d.house, zone: old.map(n => g.corners[n]), lane: edges.map(e => g.streets[e.city]), gates: d.gates.map(e => of.get(e)).filter(e => e !== undefined), steel: new Set(list(W.steel)), slow: new Set(list(W.slow)), one, jam: new Set([...W.jam].filter(n => ix.has(n)).map(n => ix.get(n)).filter(n => old[n] !== d.site).sort((a, b) => a - b)), leaves: d.lasting.filter(q => q.kind === 'STEEL').map(q => list(q.all || [q.e])).filter(l => l.length) });
  }
  /** Finishes a map from its corners and streets: tunnels, street features and the blocks to the site. The tests build small ones with it. */
  function build(nodes, edges, o) {
    const adj = links(nodes.length, edges), runs = kind => {
      const seen = new Set(), out = []; // connected runs of one kind of street: a tunnel
      edges.forEach(e0 => { if (e0.kind !== kind || seen.has(e0.i)) return; const es = [], ns = new Set(), todo = [e0]; seen.add(e0.i); while (todo.length) { const e = todo.pop(); es.push(e.i); [e.a, e.b].forEach(n => { ns.add(n); adj[n].forEach(l => { if (edges[l.e].kind === kind && !seen.has(l.e)) { seen.add(l.e); todo.push(edges[l.e]); } }); }); } out.push({ edges: es.sort((x, y) => x - y), nodes: [...ns].sort((x, y) => x - y) }); }); return out;
    };
    const tunnels = runs('tunnel'); tunnels.forEach((t, i) => t.nodes.forEach(n => { nodes[n].tunnel = i; })); const features = []; edges.forEach(e => { if (e.kind === 'bridge' || e.kind === 'overpass') features.push({ i: features.length, type: e.kind === 'bridge' ? 'BRIDGE' : 'OVERPASS', edges: [e.i] }); });
    const hops = new Map(), hop = n => { let h = hops.get(n); if (!h) { h = far(adj, n); hops.set(n, h); } return h; };
    const m = Object.assign({ nodes, edges, adj, tunnels, features, rest: far(adj, o.exit), memo: new Map(), hop, zone: nodes.map(() => YOURS), lane: edges.map(() => YOURS), gates: [], steel: new Set(), slow: new Set(), one: new Map(), jam: new Set(), leaves: [] }, o); m.odd = m.steel.size + m.slow.size + m.one.size > 0; return m;
  }
  const made = new Map(); let lastS = null, lastM = null;
  function mapFor(d) { if (d.map) return d.map; const k = JSON.stringify(d); let m = made.get(k); if (!m) { if (made.size > 40) made.clear(); m = readMap(d); made.set(k, m); } return m; }
  const mapOf = s => { if (s.streets !== lastS) { lastM = mapFor(s.streets); lastS = s.streets; } return lastM; };
  /** The corners something on corner n reaches; a tunnel is covered whole. */
  function area(m, n, r) { const N = m.nodes[n]; if (N.tunnel >= 0) return m.tunnels[N.tunnel].nodes; if (!r) return [n]; const o = [n]; let at = 0; for (let k = 0; k < r; k++) { const end = o.length; for (; at < end; at++) m.adj[o[at]].forEach(l => { if (!o.includes(l.to)) o.push(l.to); }); } return o.sort((a, b) => a - b); }
  /** The round a corner lies in by its distance to the site: 0 to 2. */
  const roundOf = (m, n) => { let k = 0; while (k < m.lines.length && m.rest[n] <= m.lines[k]) k++; return k; };

  // ---- a raid ----
  /**
   * raid: 0 to 3; hard: a HARD raid; power: your upgrades; gone: cards already burned; world, held, open: whose ground it is; target: the raided district; base: where they start, when that was drawn before;
   * crew: your roster; who: the one who holds the site, when that is settled; standing: what still stands from earlier raids, in city numbers; hq: what your HQ has left;
   * sites: {kind: how many}, else counted from the ground you hold. It opens with who holds the site. No cards in the first raid.
   */
  function newRaid(seed, opts) {
    const o = Object.assign({ raid: 0, hard: false, power: [], gone: [], world: Math.floor(seed / 10) || 1, crew: ONE_EACH, open: [], lasting: [], standing: { blocks: [], traps: [] }, hq: LEVERS.HQ }, opts), r = rng(seed * 43 + 3), L = LEVERS, world = G.worldOf(o.world), held = o.held || world.start, target = o.target === undefined ? G.drawSite(world, held, seed) : o.target;
    const sites = o.sites || sitesOf(world, held), streets = G.drawStreets(world, held, o.open, o.base || G.drawBase(world, held, o.open, seed, target, { lasting: o.lasting }), o.lasting); if (!streets) throw new Error('nobody gets through: seed ' + seed);
    const s = {
      seed, raid: o.raid, hard: !!o.hard, hq: o.hq, power: o.power.slice(), sites, streets, crew: o.crew.slice(), packs: packs(o.crew, seed, o.raid), who: null, skill: null,
      round: 0, phase: 'crew', ev: 0, start: 0, steps: 0, t: 0, due: [L.CLOCK[0], FAR], marks: [], units: [], blocks: [], traps: [], stock: { blocks: 0, traps: 0 }, kit: {}, placed: { blocks: [], traps: [] }, outside: 0, live: { block: false, trap: false },
      used: [], shut: [], drops: 1, dropped: 0, rooms: 0, closedN: {}, closedE: {}, dark: [], doors: [], fires: [], foams: [], fired: [], wave: 0, rearmed: false, wires: o.power.includes('WIRES') ? 1 : 0, yard: L.FREIGHT * (sites.FREIGHT || 0), gates: [], twin: 0, rewire: 0, moved: 0, radio: 0, market: 0, thrown: [], cards: [], combo: [], gone: o.gone.slice(), sacrificed: false, fast: 0, seen: {}, ghost: false, safe: false, result: null, undo: [], acts: []
    };
    if (o.raid) s.cards = deal(Object.keys(CARDS).filter(k => !s.gone.includes(k)), 3, r); const count = {}, col = drawColumn(seed, o.raid, o.hard), m = mapOf(s), lead = m.lead, q = rng(seed * 31 + 1); let g = 0, first = true;
    col.forEach((c, i) => {
      count[c[0]] = (count[c[0]] || 0) + 1; const u = { id: i, kind: c[0], no: col.filter(x => x[0] === c[0]).length > 1 ? count[c[0]] : 0, from: c[1], door: c[1] ? m.joins[c[1] - 1] : m.entry, out: false, n: -1, wait: 0, hold: 0, glue: false, herd: false, lone: false, back: 0, jam: 0, turn: 0, wave: 0, trail: null, smash: null, cut: 0, over: -1, span: 0 };
      if (!c[1]) { if (!first) g += L.GAP[Math.floor(q() * L.GAP.length)]; first = false; const at = lead.length - 1 - g; if (at >= 0) { u.n = lead[at]; for (let k = 0; k <= at; k++) u.trail = { n: lead[k], p: u.trail }; } else u.wait = -at; } s.units.push(u);
    });
    s.ev = s.start = evidence(s); KINDS.forEach(k => { s.kit[k] = 0; }); s.packs.forEach(p => { p.traps.forEach(k => { s.kit[k]++; s.stock.traps++; }); s.stock.blocks += p.blocks; }); if (late1(s)) { const have = kindsOf(s.crew), l = have.length ? have : ['JAM']; deal(l.concat(l, l), atRank(L.MINUTE_TRAPS, rank(s, 'MINUTE')), rng(seed * 47 + 5)).forEach(k => { s.kit[k]++; s.stock.traps++; }); }
    // your lasting works: gates of steel, shut at first, and burn rooms
    s.rooms = L.ROOM * o.lasting.filter(q => q.kind === 'ROOM' && held.includes(q.d)).length; s.blocks = [...m.steel]; s.gates = m.leaves.map(es => ({ es, open: false, opens: L.GATE_OPENS, shuts: L.GATE_SHUTS }));
    // what stands from earlier raids, as long as it leaves them a way through
    o.standing.blocks.forEach(e => { const k = m.edges.findIndex(x => x.city === e); if (k >= 0 && !noBlock(s, k)) s.blocks = s.blocks.concat(k).sort((a, b) => a - b); }); o.standing.traps.forEach(x => { const n = m.nodes.findIndex(y => y.city === x.n); if (n >= 0 && n !== m.exit && ahead(s, n)) s.traps = s.traps.concat(Object.assign({ n, kind: x.kind, found: false, cool: 0 }, x.twin ? { twin: true } : {})).sort(byCorner); });
    s.old = { blocks: s.blocks.slice(), traps: s.traps.map(t => t.n), since: o.standing.since || {} }; supply(s); if (o.who) guard(s, o.who); else if (!s.crew.length) s.phase = 'plan'; /* nobody left to hold it */ return s;
  }
  /** The kinds of site among the districts held, SITE_MOST of each at most. */
  function sitesOf(world, held) { const o = {}; held.forEach(d => { const k = world.districts[d].kind; if (k) o[k] = Math.min(LEVERS.SITE_MOST, (o[k] || 0) + 1); }); return o; }
  const byCorner = (a, b) => a.n - b.n || KINDS.indexOf(a.kind) - KINDS.indexOf(b.kind);
  /** Who holds the site, by call sign: the skill is there at once, and in a HARD raid so is the risk. */
  function guard(s, sign) {
    if (s.phase !== 'crew') return 'Not now.'; const q = s.crew.find(x => x.sign === sign); if (!q) return 'Choose who holds the site.';
    s.who = sign; s.skill = q.kind; if (q.kind === 'SAPPER') s.stock.blocks += LEVERS.HOLDER_BLOCKS; if (q.kind === 'HACKER') { s.kit.ORDERS++; s.stock.traps++; } s.phase = 'plan'; return '';
  }
  /** Still in the raid and on the streets or on their way from the first entry; later units count from the moment their round begins. */
  const live = s => s.units.filter(u => !u.out && u.from <= s.round), onMap = s => s.units.filter(u => !u.out && u.n >= 0);
  const unitName = u => UNIT[u.kind].name + (u.no ? ' ' + u.no : '');
  /** Several units in words: SCOUT, RAM TRUCK and 3 TROOPERS. */
  function names(us) { const t = us.filter(u => u.kind === 'TROOPER'), o = us.filter(u => u.kind !== 'TROOPER').map(unitName); if (t.length) o.push(t.length > 1 ? t.length + ' TROOPERS' : unitName(t[0])); return o.join(', ').replace(/, ([^,]*)$/, ' and $1'); }
  const has = (s, k) => s.power.includes(k) || s.skill === k;
  /** The units the player knows of: those of this round and the next. Who comes after that is shown when the next round begins. */
  const known = s => s.units.filter(u => !u.out && u.from <= s.round + 1);
  /** What every planning brings on top of what you still have: roadblocks, up to HOLD in hand, and what your sites give each round. The traps are there from the start, for the whole raid. */
  function supply(s) {
    const L = LEVERS, S = s.sites, had = s.stock.blocks, extra = (late1(s) ? L.MINUTE_MORE : 0) + L.GARAGE * (S.GARAGE || 0); s.stock = { blocks: Math.max(had, Math.min(L.HOLD + extra, had + L.ROADBLOCKS + extra + (has(s, 'SAPPER') ? L.HOLDER_BLOCKS : 0))), traps: s.stock.traps };
    s.radio += L.RADIO * (S.RADIO || 0); s.market = L.MARKET * (S.MARKET || 0); if (S.HARBOR) s.used = s.used.filter(f => mapOf(s).features[f].type !== 'BRIDGE');
    if (L.GATE_ROUND) s.gates = s.gates.map(g => Object.assign({}, g, { opens: L.GATE_OPENS, shuts: L.GATE_SHUTS }));
    Object.assign(s, { placed: { blocks: [], traps: [] }, twin: s.power.includes('DOUBLE') ? atRank(L.TWINS, rank(s, 'DOUBLE')) : 0, moved: 0, live: { block: false, trap: false }, undo: [] });
  }
  /** The rank you have of upgrade k, 0 to 3. */
  const rank = (s, k) => rankIn(s.power, k);
  /** The trap that springs by itself (TRIPWIRES), if you wired one. */
  const wired = s => s.traps.find(t => t.wired), cooling = s => s.traps.some(t => t.cool);
  /** How long (or how far back) a trap works, with your upgrades and POWER STATIONS. twin: doubled. */
  function trapLen(s, k, twin) { const L = LEVERS, p = q => rank(s, q), t = (k === 'JAM' && p('DOOR') ? L.DOOR : k === 'FOAM' && p('STICKY') ? L.LEN.FOAM + atRank(L.STICKY, p('STICKY')) : k === 'ORDERS' && p('PASS') ? L.LEN.ORDERS + atRank(L.PASS, p('PASS')) : k === 'DARK' && p('NIGHT') ? L.NIGHT_LEN : k === 'FIRE' && p('BONFIRE') ? L.LEN.FIRE + atRank(L.BONFIRE_LEN, p('BONFIRE')) : L.LEN[k]) + L.POWER * (s.sites.POWER || 0); return twin && k !== 'JAM' && k !== 'DARK' ? 2 * t : t; }
  const trapSay = (s, k, twin) => TRAP[k].say(trapLen(s, k, twin), q => rank(s, q), twin);
  const bridgeLen = () => LEVERS.BRIDGE;

  // ---- the way they take: always the quickest; they go round something shut for a while only if that is quicker than waiting ----
  const cls = u => u.kind === 'TRUCK' ? 'T' : u.kind === 'BIKE' ? 'B' : 'F', speed = c => c === 'B' ? 2 : 1;
  /** Blocks to the site from every corner, with nothing shut for a while; what each street costs (0 = closed to them); next[n]: the usual street from there. */
  function field(s, c) {
    const L = LEVERS, m = mapOf(s), truck = c === 'T', bike = c === 'B' && m.odd, key = (truck ? 'T' + (s.sites.GARAGE || 0) : bike ? 'B' : 'F') + s.blocks.join() + '/' + s.shut.join(), seen = m.memo.get(key); if (seen) return seen;
    const cost = new Uint8Array(m.edges.length), d = new Int16Array(m.nodes.length).fill(FAR), one = m.one.size > 0; m.edges.forEach((e, i) => { cost[i] = e.kind === 'works' || e.kind === 'dead' || truck && e.kind === 'alley' ? 0 : 1 + (m.slow.has(i) ? L.RUBBLE * (bike ? 2 : 1) : 0); }); s.blocks.forEach(e => { if (cost[e]) cost[e] = truck ? cost[e] + smashLen(s, e) : 0; }); s.shut.forEach(e => { cost[e] = 0; });
    // adj: the streets out of each corner that this kind of unit may enter there
    const adj = one ? m.adj.map((l, n) => l.some(q => m.one.get(q.e) === n) ? l.filter(q => m.one.get(q.e) !== n) : l) : m.adj;
    d[m.exit] = 0; let cur = [m.exit]; while (cur.length) { const nx = []; for (const a of cur) for (const l of m.adj[a]) { const q = cost[l.e]; if (q && d[a] + q < d[l.to] && !(one && m.one.get(l.e) === l.to)) { d[l.to] = d[a] + q; nx.push(l.to); } } cur = nx; }
    const out = { d, cost, adj, next: new Array(m.nodes.length), ways: new Map() }; if (m.memo.size > 3000) m.memo.clear(); m.memo.set(key, out); return out;
  }
  /** Steps a truck needs to open the roadblock on street e: longer when it is a gate of steel. */
  const smashLen = (s, e) => mapOf(s).steel.has(e) ? LEVERS.STEEL : LEVERS.SMASH + LEVERS.PARKED * (s.sites.GARAGE || 0);
  const flatNext = (m, F, n) => { let b = F.next[n]; if (b !== undefined) return b; b = null; let v = FAR; if (n !== m.exit) for (const l of F.adj[n]) { const q = F.cost[l.e]; if (q && F.d[l.to] + q < v) { v = F.d[l.to] + q; b = l; } } F.next[n] = b; return b; };
  /** next(n, t): the street taken from corner n, t blocks of walking from now (a bike walks 2 a step), or null to wait. at(n, t): the blocks left, waits counted. */
  function planner(s, c) {
    const m = mapOf(s), F = field(s, c), d = F.d, cost = F.cost, cn = s.closedN, ce = s.closedE, v2 = speed(c); let T = 0; for (const k in cn) if (cn[k] > T) T = cn[k]; for (const k in ce) if (ce[k] > T) T = ce[k]; T *= v2;
    if (!T) return { at: n => d[n], next: n => flatNext(m, F, n) };
    const memo = new Map(), open = (l, t) => { if (!cost[l.e]) return false; const k = v2 === 2 ? t >> 1 : t; return !((ce[l.e] || 0) > k) && !((cn[l.to] || 0) > k); };
    const look = (n, t) => { if (t >= T || n === m.exit) return d[n]; const k = n * 64 + t, seen = memo.get(k); if (seen !== undefined) return seen; let v = look(n, t + 1) + 1; for (const l of F.adj[n]) if (open(l, t)) { const q = cost[l.e], w = q + look(l.to, t + q); if (w < v) v = w; } memo.set(k, v); return v; };
    return {
      at: (n, t) => look(n, t || 0),
      // of equally quick ways: walk on along the usual one, then wait, then go round
      next: (n, t) => { t = t || 0; if (t >= T) return flatNext(m, F, n); if (n === m.exit) return null; const best = look(n, t), ok = l => open(l, t) && cost[l.e] + look(l.to, t + cost[l.e]) === best, f = flatNext(m, F, n); if (f && ok(f)) return f; if (look(n, t + 1) + 1 === best) return null; return F.adj[n].find(ok) || null; }
    };
  }
  const plans = s => { const c = {}; return u => { const t = cls(u); return c[t] || (c[t] = planner(s, t)); }; };
  const spotOf = (s, u) => u.n >= 0 ? u.n : u.door;
  /** The corners unit u would walk from here, ending at the site. */
  function route(s, u) { const p = planner(s, cls(u)), c = field(s, cls(u)).cost, m = mapOf(s), o = [spotOf(s, u)]; let t = 0, n = o[0]; while (n !== m.exit && t < 300) { const l = p.next(n, t); if (!l) { t++; continue; } t += c[l.e]; n = l.to; o.push(n); } return o; }
  function sealed(s) { return s.units.find(u => !u.out && field(s, cls(u)).d[spotOf(s, u)] >= FAR); }

  // ---- one step of the column ----
  const inDark = (s, n) => s.dark.some(z => z.area.includes(n)), slowed = (s, n) => s.dark.some(z => z.age % z.every < z.skip && z.area.includes(n));
  const free = u => !u.out && u.n >= 0 && !u.hold && !u.back, anyIn = o => { for (const k in o) return true; return false; };
  /** The free commander whose voice unit u hears, if any. */
  function hears(s, u, but) { if (u.n < 0 || s.dark.length && s.power.includes('NIGHT') && inDark(s, u.n)) return null; let h = null; return s.units.find(c => c.kind === 'COMMANDER' && c.id !== u.id && free(c) && !(but && but.includes(c)) && (h = h || mapOf(s).hop(u.n))[c.n] <= LEVERS.COMMAND) || null; }
  /** Those of a new round come in at their gate one after the other; a corner that is shut keeps them out. */
  function enter(s) { for (const u of s.units) { if (u.out || u.n >= 0 || u.from > s.round || u.wait > 0 || u.from && s.closedN[u.door]) continue; u.n = u.door; u.trail = { n: u.door, p: null }; } }
  function advance(s, ev) {
    const m = mapOf(s), P = plans(s), bl = s.blocks, sh = s.shut, go = [], broken = [], up = k => s.power.includes(k); let loose = null; s.t++;
    for (const u of s.units) if (!u.out && u.hold > 0 && u.n >= 0 && hears(s, u)) (loose = loose || []).push(u);
    // through a roadblock, or over the RUBBLE: the next step walks on
    const through = u => { const w = u.smash; u.smash = null; if (w.climb) u.over = w.e; else broken.push(w.e); };
    for (const u of s.units) {
      if (u.out || u.from > s.round) continue; if (u.n < 0) { if (u.wait > 0) u.wait--; continue; } if (u.n === m.exit || s.dark.length && slowed(s, u.n)) continue;
      if (u.hold > 0) { const l = !!loose && loose.includes(u); if (l && u.hold > 1 && ev) ev.push({ type: 'loose', u: u.id }); u.hold = l ? 0 : u.hold - 1; if (!u.hold) u.glue = false; continue; }
      if (u.jam > 0) { u.jam--; continue; } // stuck in a GRIDLOCK
      const pace = speed(cls(u)), was = u.n;
      if (u.back > 0) { let tr = u.trail; for (let k = 0; k < pace && u.back > 0; k++) { u.back--; const at = tr.n, to = tr.p ? tr.p.n : -1; if (to >= 0 && !s.closedN[to] && m.adj[at].some(x => x.to === to && !sh.includes(x.e) && !s.closedE[x.e])) { tr = tr.p; if (m.jam.has(tr.n)) break; } } go.push([u, tr, was, true]); continue; }
      if (u.smash) { const w = Object.assign({}, u.smash, { left: u.smash.left - 1 }); u.smash = w; if (w.left <= 0) through(u); continue; }
      if (u.cut > 0) { if (--u.cut === 0) { const q = s.traps.filter(x => x.n === u.n); if (q.length) { if (ev) ev.push({ type: 'gone', n: u.n, kinds: q.map(x => x.kind) }); s.traps = s.traps.filter(x => !q.includes(x)); } } continue; }
      let n = u.n, tr = null;
      for (let k = 0; k < pace && n !== m.exit; k++) { const l = P(u).next(n, k); if (!l) continue; if (bl.includes(l.e)) { u.smash = { e: l.e, left: smashLen(s, l.e) - 1 }; if (ev) ev.push({ type: 'smash', e: l.e, u: u.id }); if (!u.smash.left) through(u); break; } if (m.slow.has(l.e) && u.over !== l.e) { u.smash = { e: l.e, left: LEVERS.RUBBLE - 1, climb: true }; if (!u.smash.left) through(u); break; } u.over = -1; n = l.to; tr = { n, p: tr || u.trail }; if (m.jam.has(n)) break; }
      if (tr) go.push([u, tr, was, false]);
    }
    for (const g of go) { g[0].trail = g[1]; g[0].n = g[1].n; if (g[0].n !== g[2] && m.jam.has(g[0].n)) g[0].jam = G.LEVERS.GRID_SLOW; }
    // REVOLVING DOOR: whoever walked in is turned back
    if (s.doors.length) for (const g of go) if (!g[3] && s.doors.some(z => z.area.includes(g[0].n) && !z.area.includes(g[2]))) { if (turn(s, [g[0]], doorBack(s)).length) { g[0].lone = true; if (ev) ev.push({ type: 'door', n: g[0].n, u: g[0].id }); } }
    // STICKY: whoever walked into somebody held is held as long
    if (up('STICKY')) for (const g of go) if (!g[3] && !g[0].back) { let h = 0; for (const u of s.units) if (!u.out && u.n === g[0].n && u.hold > h && !go.some(q => q[0] === u)) h = u.hold; if (h) { hold(s, g[0], h); g[0].glue = true; } }
    // PASS IT ON: whoever is sent back takes along those on its corner and those it met on the street
    if (up('PASS') || s.units.some(u => u.herd)) for (const g of go) if (g[3] && (g[0].herd || up('PASS') && !g[0].lone)) { const a = g[0], met = s.units.filter(u => u !== a && free(u) && u.wave !== a.wave && (u.n === a.n || go.some(q => q[0] === u && !q[3] && q[2] === a.n && u.n === g[2]))); if (met.length) { const l = turn(s, met, a.turn, a.wave, true); if (a.herd) l.forEach(u => { u.herd = true; }); if (l.length && ev) ev.push({ type: 'along', u: a.id, us: l.map(u => u.id) }); } }
    for (const g of go) { const u = g[0]; if (g[3] || u.back || u.n === g[2] || inDark(s, u.n)) continue; const q = s.traps.filter(x => x.n === u.n && !x.cool); if (!q.length) continue; if (u.kind === 'SCOUT') { if (!q[0].found) { s.traps = s.traps.map(x => q.includes(x) ? Object.assign({}, x, { found: true }) : x); u.cut = LEVERS.CUT; if (ev) ev.push({ type: 'found', n: u.n, kinds: q.map(x => x.kind) }); } } }
    if (broken.length) { s.blocks = s.blocks.filter(x => !broken.includes(x)); if (ev) broken.forEach(e => ev.push({ type: 'smashed', e })); }
    if (anyIn(s.closedN)) s.closedN = tick(s.closedN); if (anyIn(s.closedE)) s.closedE = tick(s.closedE);
    if (s.dark.length) s.dark = s.dark.map(z => Object.assign({}, z, { age: z.age + 1 })).filter(z => z.age < z.len); if (s.doors.length) s.doors = s.doors.map(z => Object.assign({}, z, { len: z.len - 1 })).filter(z => z.len > 0); if (s.fires.length) s.fires = s.fires.map(z => Object.assign({}, z, { len: z.len - 1 })).filter(z => z.len > 0);
    if (cooling(s)) s.traps = s.traps.map(x => x.cool ? Object.assign({}, x, { cool: x.cool - 1 }) : x);
    // TRIPWIRES: the wired trap, when it is set, springs on the first unit it would touch
    { const t = wired(s); if (t && !t.cool && trips(s, t)) { const a0 = ev ? arrivals(calmed(s)) : null, hit = spring(s, { trap: t.n }); if (ev) { const a1 = arrivals(calmed(s)), lost = s.units.filter(u => !u.out && a1[u.id] > a0[u.id]); ev.push({ type: 'sprung', n: t.n, kinds: [t.kind], us: hit, lose: lost.length, most: Math.max(0, ...lost.map(u => a1[u.id] - a0[u.id])) }); } } }
    // the next group comes when somebody crosses the line, or when its steps are up
    if (s.round < m.lines.length && (s.t >= s.due[s.round] || s.units.some(u => !u.out && u.n >= 0 && m.rest[u.n] <= m.lines[s.round]))) { s.round++; s.due = s.due.slice(); if (s.round < m.lines.length) s.due[s.round] = s.t + LEVERS.CLOCK[s.round]; let i = 0; s.units.forEach(u => { if (!u.out && u.from === s.round) u.wait = i++; }); } enter(s);
  }
  /** The raid with its wired trap taken to be cooling: to say what one springing was worth, not the next one too. */
  const calmed = s => { const c = copy(s); c.traps = c.traps.map(t => t.wired ? Object.assign({}, t, { wired: false }) : t); return c; };
  const tick = c => { const o = {}; for (const k in c) if (c[k] > 1) o[k] = c[k] - 1; return o; };
  /** A copy for looking ahead: nothing done to it touches the raid. Lists that are always replaced, never changed in place, are shared. */
  function copy(s) { const c = { ...s }; c.units = s.units.map(u => ({ ...u })); c.stock = { ...s.stock }; c.kit = { ...s.kit }; c.seen = { ...s.seen }; ['used', 'fired', 'gone', 'acts', 'marks'].forEach(k => { c[k] = s[k].slice(); }); c.live = Object.assign({}, s.live); c.placed = { blocks: s.placed.blocks, traps: s.placed.traps }; c.undo = []; c.combo = null; return c; }
  /** With nobody held, turned, cutting or smashing, nothing shut and no trap about to spring by itself, the rest of the raid can be read off the streets: {id: steps}, or null when it cannot. */
  function calm(s) {
    if (anyIn(s.closedN) || anyIn(s.closedE) || s.dark.length || s.doors.length) return null; const m = mapOf(s), o = {}, walks = [], tw = wired(s), wires = tw ? new Set(reach(s, tw)) : null; let later = false;
    for (const u of s.units) { if (u.out) continue; if (u.from > s.round) { later = true; continue; } if (u.hold || u.back || u.cut || u.smash || u.over >= 0 || u.n < 0 && u.from) return null; const w = walk(s, m, u, spotOf(s, u), wires); if (!w) return null; const t0 = u.n < 0 ? Math.max(1, u.wait) : u.jam; walks.push({ t0, cross: w.cross, on: u.n >= 0 }); o[u.id] = t0 + w.time; }
    if (!later) return o; let last = 0, due = s.due[s.round];
    // when each round begins: somebody crosses its line, or its steps are up; one round a step
    for (let r = s.round; r < m.lines.length; r++) {
      let at = Math.max(1, due - s.t); for (const w of walks) { const t = w.on && !w.cross[r] ? 1 : w.t0 + Math.max(1, w.cross[r]); if (t < at) at = t; } if (at <= last) at = last + 1; last = at; due = s.t + at + (LEVERS.CLOCK[r + 1] || FAR); let i = 0;
      for (const u of s.units) { if (u.out || u.from !== r + 1) continue; const w = walk(s, m, u, u.door, wires), t = at + i++; if (!w) return null; walks.push({ t0: t, cross: w.cross }); o[u.id] = t + w.time; }
    }
    return o;
  }
  /** One unit's undisturbed walk from corner n: {time, cross: steps until each round line}; null when it meets a roadblock to smash or comes near a trap that springs by itself (wires: the corners those reach). RUBBLE, GRIDLOCK and the scout's cutting are counted. */
  function walk(s, m, u, n, wires) {
    const c = cls(u), F = field(s, c), v = speed(c), key = n + (v > 1 ? FAR * 100 : 0); let w = F.ways.get(key);
    if (!w) {
      const ns = [n], es = []; let smash = false; for (let x = n; x !== m.exit;) { const l = flatNext(m, F, x); if (!l) return null; if (s.blocks.includes(l.e)) smash = true; x = l.to; ns.push(x); es.push(l.e); } const end = es.length, pos = [0]; let i = 0, climb = 0, over = false, stuck = 0;
      while (i < end) { if (stuck > 0) stuck--; else if (climb > 0) { if (!--climb) over = true; } else for (let k = 0; k < v && i < end; k++) { if (m.slow.has(es[i]) && !over) { climb = LEVERS.RUBBLE - 1; if (!climb) over = true; break; } over = false; i++; if (m.jam.has(ns[i])) { stuck = G.LEVERS.GRID_SLOW; break; } } pos.push(i); } w = { ns, smash, time: pos.length - 1, cross: m.lines.map(q => pos.findIndex(k => m.rest[ns[k]] <= q)), pos }; F.ways.set(key, w);
    }
    if (w.smash || wires && w.ns.some(x => wires.has(x))) return null; if (u.kind !== 'SCOUT' || !s.traps.length) return w;
    const stops = []; w.ns.forEach((x, i) => { if (i && x !== m.exit && s.traps.some(q => q.n === x && !q.found)) stops.push(w.pos.indexOf(i)); }); if (!stops.length) return w; const late = t => LEVERS.CUT * stops.filter(q => q < t).length; return { time: w.time + late(w.time), cross: w.cross.map(t => t + late(t)) };
  }
  /** Steps until each unit reaches the site if nothing more is done. */
  function arrivals(s) {
    const o = {}, m = mapOf(s); let c = s;
    for (let t = 0; t < 250; t++) { const q = calm(c); if (q) { for (const k in q) if (o[k] === undefined) o[k] = t + q[k]; return o; } if (c === s) c = copy(s); let left = 0; c.units.forEach(u => { if (u.out || o[u.id] !== undefined) return; if (u.n === m.exit) o[u.id] = t; else left++; }); if (!left) break; advance(c); } return o;
  }
  /** Steps until the first unit reaches the site if nothing more is done. */
  function eta(s) { const m = mapOf(s); let c = s; for (let t = 0; t < 250; t++) { if (c.units.some(u => !u.out && u.n === m.exit)) return t; const q = calm(c); if (q) { let v = 250; for (const k in q) if (q[k] < v) v = q[k]; return t + v; } if (c === s) c = copy(s); advance(c); } return 250; }
  /** The same as arrivals, one step at a time (the tests hold the short cut against this). */
  function slowArrivals(s) { const m = mapOf(s), c = copy(s), o = {}; for (let t = 0; t < 250; t++) { let left = 0; c.units.forEach(u => { if (u.out || o[u.id] !== undefined) return; if (u.n === m.exit) o[u.id] = t; else left++; }); if (!left) break; advance(c); } return o; }

  // ---- moves; each returns '' when done, or the reason why not ----
  /** Evidence: more every raid and more in a HARD one, and PER_CORP for every block they walk before your border. So a block on their way that is yours leaves that much less to burn. */
  const evidence = s => LEVERS.EVIDENCE[s.raid] + (s.hard ? LEVERS.HARD_EVIDENCE[s.raid] : 0) + LEVERS.PER_CORP * s.streets.out;
  /** The most that may be left for each band, worst band first: [66%, 75%, 83%, 92% burned]. */
  const bandsOf = s => LEVERS.BANDS.map(b => Math.floor(s.start * (1 - b) + 1e-6));
  /** The band this much left falls in: 0 under 66% burned, 1 to 4, 5 all burned. */
  const bandOf = (s, left) => left <= 0 ? 5 : bandsOf(s).reduce((k, most, i) => left <= most ? i + 1 : k, 0);
  /** The health a raid costs in a band: a share of the full loss at this Heat, never nothing where it costs something. */
  const costOf = (raid, band) => LEVERS.PART[band] ? Math.max(1, Math.round(LEVERS.FULL[raid] * LEVERS.PART[band])) : 0;
  /**
   * What happens if this much is left: {band, cost: health in percent; up: upgrades paid; leaves: lasting works you may build after it; back: health back; drop: upgrades lost; gone: the one who holds the site is lost}.
   * One number for the health and one thing more at most. The loss is the same in a NORMAL and a HARD raid. After the last raid there is no upgrade to win or lose.
   */
  function fate(s, left) {
    const band = bandOf(s, left), last = s.raid >= LEVERS.RAIDS - 1, up = band === 5 ? s.hard ? 2 : 1 : band === 4 && s.hard ? 1 : 0;
    return { band, cost: costOf(s.raid, band), up: last ? 0 : up, leaves: last ? 0 : s.hard && band === 5 ? 2 : 1, back: s.hard && band === 5 ? LEVERS.CLEAN_BACK : 0, drop: band === 1 && s.hard && !last && s.power.length ? 1 : 0, gone: band === 0 && s.hard && (!!s.who || s.crew.length > 0) };
  }
  /** The evidence bar, from nothing left to everything: [{from, to: how much is left, share: burned, cost, say: what else}], the first for all burned. */
  function zones(s) {
    const ups = n => '+' + n + (n === 1 ? ' UPGRADE' : ' UPGRADES'), most = [0].concat(bandsOf(s).reverse(), s.start);
    return [{ from: 0, to: 0, share: 1 }].concat(most.slice(1).map((to, i) => ({ from: most[i], to, share: i < 4 ? LEVERS.BANDS[3 - i] : 0 }))).map(z => { const f = fate(s, z.to); return Object.assign(z, { cost: f.cost, band: f.band, say: [f.up ? ups(f.up) : '', f.leaves > 1 ? '+1 LASTING WORK' : '', f.back ? '+' + f.back + '% HEALTH' : '', f.drop ? 'UPGRADE LOST' : '', f.gone ? (s.who || 'HOLDER') + ' LOST' : ''].filter(x => x).join(', ') }); });
  }
  const save = s => { s.undo.push({ blocks: s.blocks, traps: s.traps, stock: Object.assign({}, s.stock), kit: Object.assign({}, s.kit), placed: Object.assign({}, s.placed), outside: s.outside, radio: s.radio, gates: s.gates, twin: s.twin, wires: s.wires }); };
  function undo(s) { const u = s.phase === 'plan' && s.undo.pop(); if (!u) return 'Nothing to take back.'; Object.assign(s, u); return ''; }
  /** Blocks of walking from the nearest unit on the map to every corner, as the streets stand: behind a roadblock is further away. */
  function walkFrom(s) {
    const m = mapOf(s), at = [...new Set(onMap(s).map(u => u.n))].sort((a, b) => a - b), key = 'W' + at.join() + '/' + s.blocks.join() + '/' + s.shut.join(); let d = m.memo.get(key); if (d) return d;
    const no = new Set(s.blocks.concat(s.shut)); d = far(m.adj, at, e => no.has(e)); if (m.memo.size > 3000) m.memo.clear(); m.memo.set(key, d); return d;
  }
  const ahead = (s, n) => walkFrom(s)[n] >= LEVERS.AHEAD, late = d => (d < 1 ? 'A unit stands here' : 'A unit is 1 block away') + '. Pieces go at least ' + LEVERS.AHEAD + ' blocks of walking from every unit.';
  const room = s => LEVERS.OUTSIDE + (s.skill === 'HACKER' ? LEVERS.SCAVENGE : 0) - s.outside;
  /** Why nothing may go on ground of this kind, or ''. extra: places there that do not count. */
  const noGround = (s, z, extra) => z === YOURS ? '' : z === CORP ? 'Corp ground. Pieces go on your own blocks or in the DMZ.' : room(s) < 1 && !extra ? 'No more in the DMZ: ' + (s.outside === 1 ? '1 piece' : s.outside + ' pieces') + ' a raid.' : '';
  /** How near to a unit a roadblock may go up: right at them when the MARKET throws it or with LAST MINUTE, while they walk. */
  const nearest = s => s.phase === 'run' && (s.market > 0 || late1(s)) ? 0 : LEVERS.AHEAD;
  /** Why a roadblock cannot stand on street e, whoever's ground it is, or ''. */
  function noBlock(s, e, near) {
    const q = mapOf(s).edges[e]; if (!q) return 'No such street.'; if (q.kind === 'works') return 'This street is closed: nobody gets through.'; if (q.kind === 'dead') return 'Your DEAD END: this street is gone.'; if (s.shut.includes(e)) return 'The container shuts this street.'; if (mapOf(s).steel.has(e)) return 'Your STEEL GATE stands here.'; if (s.blocks.includes(e)) return 'There is a roadblock here.'; { const w = walkFrom(s), d = Math.min(w[q.a], w[q.b]); if (d < (near === undefined ? nearest(s) : near)) return late(d); }
    const was = s.blocks; s.blocks = was.concat(e).sort((a, b) => a - b); const u = sealed(s); s.blocks = was; return u ? u.kind === 'TRUCK' ? 'The truck would have no way through.' : 'That seals the map. They need one way through.' : '';
  }
  /** Why a new roadblock cannot go up on street e, whose ground it is counted in, or ''. */
  const noNewBlock = (s, e, near) => { const m = mapOf(s); return noBlock(s, e, near) || noGround(s, m.lane[e]); };
  const LIVE = 'They walk. One held roadblock and one held trap a round can still go up.', late1 = s => s.power.includes('MINUTE');
  /** Why no roadblock may be placed on street e for want of one, or ''. */
  function noneLeft(s) {
    const run = s.phase === 'run'; if (run && s.market > 0) return ''; if (run && s.live.block && !late1(s)) return LIVE; if (!run && late1(s) && s.placed.blocks.length >= LEVERS.MINUTE) return 'LAST MINUTE: only ' + LEVERS.MINUTE + ' roadblocks while you plan. The rest while they walk.';
    return s.stock.blocks > 0 ? '' : run ? 'You held no roadblock back.' : 'No roadblock left. Click a new one to take it back.';
  }
  /** What street e says to a new roadblock now: '' when it can go up. */
  const canBlock = (s, e) => noneLeft(s) || noNewBlock(s, e);
  /** A roadblock on street e: while you plan, or, once a round, one you held back while they walk. Again on a new one: take it back (planning only). */
  function block(s, e) {
    const run = s.phase === 'run', m = mapOf(s); if (s.phase !== 'plan' && !run) return 'Not now.'; const out = m.lane[e] !== YOURS;
    if (s.blocks.includes(e) && !m.steel.has(e)) { if (run || !s.placed.blocks.includes(e)) return 'This one stays where it is.'; save(s); s.blocks = s.blocks.filter(x => x !== e); s.placed.blocks = s.placed.blocks.filter(x => x !== e); s.stock.blocks++; if (out) s.outside--; return ''; }
    const no = canBlock(s, e); if (no) return no; const e0 = run && !s.ghost ? eta(s) : 0, stall = run && s.market > 0; if (stall) { s.thrown = s.thrown.concat(e); heldAt(s, e, LEVERS.THROWN); } else if (run) s.live.block = true; else save(s);
    s.blocks = s.blocks.concat(e).sort((a, b) => a - b); s.placed.blocks = s.placed.blocks.concat(e); if (stall) s.market--; else s.stock.blocks--; if (out) s.outside++;
    if (run && !s.ghost) { s.acts.push({ name: stall ? 'the MARKET' : 'a held ROADBLOCK', bought: eta(s) - e0, round: s.round, step: s.steps }); settle(s); } return '';
  }
  /** The trap on corner n, as a list. */
  const trapsAt = (s, n) => s.traps.filter(t => t.n === n);
  /** Why a new trap cannot go on corner n, whatever else stands there, or ''. */
  const noTrap = (s, n) => { const m = mapOf(s); return !m.nodes[n] ? 'No such corner.' : n === m.exit ? 'This is the site itself.' : !ahead(s, n) ? late(walkFrom(s)[n]) : noGround(s, m.zone[n], s.sites.RADIO); };
  /** Whether a trap of this kind on corner n would be one the RADIO MAST gives: in the DMZ, any kind your crew brings. */
  const gifted = (s, n, kind) => s.radio > 0 && mapOf(s).zone[n] === DMZ && (s.kit[kind] > 0 || kindsOf(s.crew).includes(kind)), canSet = (s, n, kind) => s.kit[kind] > 0 || gifted(s, n, kind);
  /** A trap of this kind on corner n: while you plan, or once a round one you held back. Again on a new one: take it back (planning only). */
  function trap(s, n, kind) {
    const run = s.phase === 'run', m = mapOf(s); if (s.phase !== 'plan' && !run) return 'Not now.'; const here = trapsAt(s, n), out = m.zone[n] !== YOURS;
    if (here.length) {
      const old = here[0], i = s.placed.traps.findIndex(x => x.n === n); if (run || i < 0) return 'This one stays where it is.'; save(s); if (!old.free) { s.kit[old.kind]++; s.stock.traps++; } s.traps = s.traps.filter(t => t !== old); if (old.twin) s.twin++; if (old.wired) s.wires++;
      if (old.free) s.radio++; else if (out && !s.sites.RADIO) s.outside--; s.placed.traps = s.placed.traps.filter((_, j) => j !== i); return '';
    }
    if (run && s.live.trap && !late1(s)) return LIVE; const free = gifted(s, n, kind);
    if (s.stock.traps < 1 && !free) return run ? 'You held no trap back.' : 'No trap left to set. Click a new one to take it back.'; const no = noTrap(s, n); if (no) return no; if (!canSet(s, n, kind)) return TRAP[kind] ? 'No ' + TRAP[kind].name + ' left.' : 'Pick a trap first.'; if (run) s.live.trap = true; else save(s);
    s.traps = s.traps.concat(Object.assign({ n, kind, found: false, cool: 0 }, free ? { free: true } : {})).sort(byCorner); s.placed.traps = s.placed.traps.concat({ n, kind }); if (free) s.radio--; else { s.kit[kind]--; s.stock.traps--; if (out && !s.sites.RADIO) s.outside++; } return '';
  }
  /** DOUBLE UP: doubles the trap you placed on corner n this round, or takes that back while you plan. */
  function twin(s, n) {
    if (s.phase !== 'plan' && s.phase !== 'run') return 'Not now.'; if (!s.power.includes('DOUBLE')) return 'You do not have DOUBLE UP.'; const t = trapsAt(s, n)[0]; if (!t) return 'No trap here.'; if (!s.placed.traps.some(q => q.n === n)) return 'Only a trap you placed this round.';
    if (t.twin && s.phase === 'run') return 'It is doubled already.'; if (!t.twin && s.twin < 1) return 'One trap a round.'; if (s.phase === 'plan') save(s); s.twin += t.twin ? 1 : -1; s.traps = s.traps.map(q => q === t ? Object.assign({}, q, { twin: !t.twin }) : q); return '';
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
    if (g.shuts < 1) return 'You have shut it already' + often; const w = walkFrom(s), d = Math.min(...g.es.map(x => Math.min(w[m.edges[x].a], w[m.edges[x].b]))); if (d < LEVERS.AHEAD) return late(d); const was = s.blocks; s.blocks = was.concat(g.es).sort((a, b) => a - b); const u = sealed(s); s.blocks = was; return u ? 'That seals the map. They need one way through.' : '';
  }
  /** Opens or shuts the STEEL GATE on street e, both its streets at once. A street the truck broke open stays open. */
  function gate(s, e) {
    const no = noGate(s, e); if (no) return no; const g = gateAt(s, e), run = s.phase === 'run', e0 = run && !s.ghost ? eta(s) : 0; if (!run) save(s); const es = g.open ? g.es : g.es.filter(x => s.blocks.includes(x));
    s.gates = s.gates.map(q => q === g ? Object.assign({}, g, { es, open: !g.open, opens: g.opens - (g.open ? 0 : 1), shuts: g.shuts - (g.open ? 1 : 0) }) : q); s.blocks = g.open ? s.blocks.concat(es).sort((a, b) => a - b) : s.blocks.filter(x => !es.includes(x)); s.units.forEach(u => { if (u.smash && es.includes(u.smash.e)) u.smash = null; });
    if (run && !s.ghost) { s.acts.push({ name: 'the STEEL GATE', bought: eta(s) - e0, round: s.round, step: s.steps }); settle(s); } return '';
  }
  /** They walk again. Notes what the best roadblock of this planning buys, for the report at the end. */
  function start(s) {
    if (s.phase !== 'plan') return 'Not now.'; if (!s.ghost && s.placed.blocks.length) { const v = eta(s), was = s.blocks, l = s.placed.blocks.map(e => { s.blocks = was.filter(x => x !== e); return v - eta(s); }); s.blocks = was; s.acts.push({ name: 'a ROADBLOCK', bought: Math.max(...l), round: s.round, step: s.steps }); }
    if (wired(s)) s.traps = s.traps.map(t => t.wired ? Object.assign({}, t, { live: true }) : t); // from here on it stays wired
    s.phase = 'run'; s.undo = []; settle(s); return '';
  }
  /** Steps until all is burned, if nothing changes. */
  const burnTime = s => { let t = 0; while (t + Math.min(t, s.fast) + Math.min(t, s.rooms) < s.ev) t++; return t; };
  /** They are too late: nobody can be there in time any more even if nothing more is done. All burns, and the raid is over at once; the page shows them running in. */
  function settle(s) { if (s.ghost || s.phase !== 'run' || eta(s) < burnTime(s)) return false; s.safe = true; s.steps += burnTime(s); s.ev = 0; over(s); return true; }
  const drives = s => LEVERS.GARAGE * (s.sites.GARAGE || 0) + (has(s, 'GUNNER') ? LEVERS.DRIVES : 0) + (s.power.includes('LOOSE') ? LEVERS.LOOSE : 0);
  /** How many blocks a roadblock moves at most. */
  const driveFar = s => s.power.includes('LOOSE') ? LEVERS.LOOSE_FAR : LEVERS.DRIVE_FAR;
  /** How many blocks street b is from street a: 1 when they meet. */
  const apart = (s, a, b) => { const m = mapOf(s), p = m.edges[a], q = m.edges[b], h = m.hop(p.a), k = m.hop(p.b); return 1 + Math.min(h[q.a], h[q.b], k[q.a], k[q.b]); };
  /** Whoever stands at an end of street e is held n steps. */
  function heldAt(s, e, n) { const q = mapOf(s).edges[e]; onMap(s).forEach(u => { if ((u.n === q.a || u.n === q.b) && !u.back) { u.hold = Math.max(u.hold, n); u.span = Math.max(u.span, u.hold); } }); }
  /** GUNNER or LOOSE BARRICADES: puts roadblock e on street to, while they walk; as far from them as any other. */
  function drive(s, e, to) {
    const most = drives(s); if (s.phase !== 'run' || !most) return 'Roadblocks stay put once they walk.'; if (s.moved >= most) return 'You have moved ' + most + ' this round.'; if (!s.blocks.includes(e)) return 'No roadblock here.'; if (mapOf(s).steel.has(e)) return 'The STEEL GATE stays where it is.'; if (s.blocks.includes(to)) return 'There is a roadblock here.'; if (!mapOf(s).edges[to]) return 'No such street.'; if (apart(s, e, to) > driveFar(s)) return 'Too far: a roadblock moves ' + driveFar(s) + ' blocks at most.';
    const was = s.blocks, out = mapOf(s).lane[e] !== YOURS && s.outside > 0 ? 1 : 0, e0 = s.ghost ? 0 : eta(s); s.blocks = was.filter(x => x !== e); s.outside -= out; const H = s.power.includes('LOOSE') ? atRank(LEVERS.LOOSE_HOLD, rank(s, 'LOOSE')) : 0, no = noNewBlock(s, to, H ? 0 : undefined); if (no) { s.blocks = was; s.outside += out; return no; } s.blocks = s.blocks.concat(to).sort((a, b) => a - b); s.units.forEach(u => { if (u.smash && u.smash.e === e) u.smash = null; }); if (mapOf(s).lane[to] !== YOURS) s.outside++; s.moved++; if (H) heldAt(s, to, H);
    if (!s.ghost) { s.acts.push({ name: 'a moved ROADBLOCK', bought: eta(s) - e0, round: s.round, step: s.steps }); settle(s); } return '';
  }
  /** Whether a sprung trap could be made ready again now: a FIXER who holds the site, once a raid. */
  const canAgain = s => s.phase === 'run' && has(s, 'FIXER') && !s.rearmed;
  /** The corners with a sprung trap that could be made ready again. */
  const sprungAt = s => [...new Set(s.traps.filter(t => t.cool).map(t => t.n).concat(s.fired.map(t => t.n).filter(n => !s.traps.some(q => q.n === n))))].sort((a, b) => a - b);
  /** RUN may name the trap on corner n again. */
  const forget = (s, n) => { delete s.seen['t' + n]; };
  /** Makes the sprung trap on corner n ready again: the FIXER, once a raid. */
  function rearm(s, n) {
    if (!has(s, 'FIXER')) return 'This trap is sprung.'; if (!canAgain(s)) return s.phase === 'run' ? 'The FIXER has done that already this raid.' : 'Not now.'; if (!sprungAt(s).includes(n)) return s.traps.some(t => t.n === n) ? 'It is ready already.' : 'Nothing sprung here.';
    if (s.traps.some(t => t.n === n)) s.traps = s.traps.map(t => t.n === n ? Object.assign({}, t, { cool: 0 }) : t); else { const f = s.fired.filter(t => t.n === n).slice(-1)[0]; s.traps = s.traps.concat(Object.assign({ n, kind: f.kind, found: false, cool: 0 }, f.twin ? { twin: true } : {})).sort(byCorner); s.fired = s.fired.filter(t => t !== f); }
    forget(s, n); s.rearmed = true; return '';
  }
  /** REWIRE: puts the ready trap of corner n on corner to while they walk, by the rules for placing one. */
  function rewire(s, n, to) {
    if (s.phase !== 'run' || s.rewire < 1) return 'Burn the REWIRE card first.'; const t = trapsAt(s, n)[0], m = mapOf(s); if (!t) return 'No trap here.'; if (t.cool) return 'Only a trap that is ready.'; if (trapsAt(s, to).length) return 'A trap stands here already.'; const out = m.zone[n] !== YOURS && !s.sites.RADIO && s.outside > 0 ? 1 : 0; s.outside -= out; const no = noTrap(s, to); if (no) { s.outside += out; return no; }
    if (m.zone[to] !== YOURS && !s.sites.RADIO) s.outside++; s.traps = s.traps.map(q => q === t ? Object.assign({}, q, { n: to, found: false }) : q).sort(byCorner); s.units.forEach(u => { if (u.n === n) u.cut = 0; }); s.rewire--; forget(s, n); forget(s, to); return '';
  }
  const spent = (s, f) => f.type === 'OVERPASS' ? s.dropped >= s.drops || s.shut.includes(f.edges[0]) : s.used.includes(f.i);
  /** Everything you can still spring, the FREIGHT YARD apart: traps as {trap: corner}, street features as {feature: number}. */
  function ready(s) { return s.traps.filter(t => !t.wired).map(t => ({ trap: t.n })).concat(mapOf(s).features.filter(f => !spent(s, f)).map(f => ({ feature: f.i }))); }
  /** Holds a unit t steps; a trap that throws it holds it twice as long. Returns whether that changed anything. */
  function hold(s, u, t, kind) { if (kind && UNIT[u.kind].marks[kind] === 2) t *= LEVERS.TWICE; if (kind) t = holdOf(s, u, kind, t); if (kind) u.glue = true; if (t <= u.hold) return false; u.hold = t; u.span = t; return true; }
  // ---- combos: read from the table; nothing here does anything without its upgrade ----
  /** The combos you have that this piece sets off with this effect. */
  const rows = (s, on, effect) => { let o = NONE; for (const k of COMBOS) if (COMBO[k].on === on && COMBO[k].effect === effect && s.power.includes(k)) { if (o === NONE) o = []; o.push(k); } return o; }, NONE = [];
  const moreOf = (s, k) => atRank(COMBO[k].more, rank(s, k));
  /** Whether somebody on corner n of the streets is slowed there: in BLACKOUT, on a GRIDLOCK corner or in RUBBLE. */
  const slowAt = (s, n) => n >= 0 && (s.dark.length > 0 && inDark(s, n) || slowGround(s, n)), slowGround = (s, n) => { const m = mapOf(s); return m.jam.has(n) || m.slow.size > 0 && m.adj[n].some(l => m.slow.has(l.e)); };
  /** Whether CAR FIRE stops unit u: the next corner of its usual way burns. */
  function burnt(s, u) { if (!s.fires.length || u.back || u.n < 0) return false; const m = mapOf(s), l = flatNext(m, field(s, cls(u)), u.n); return !!l && s.fires.some(z => z.area.includes(l.to)); }
  /**
   * What a combo can meet. unit(s, u): the units it counts for; or pools(s, a): places it lies in or beside. traps: the traps that bring it about; ground: corners of the city that do; lies: places already there. spot: where the bots set that trap against the piece that sets the combo off: beside it or on the next corner of the way.
   */
  const STATE = {
    SLOWED: { traps: ['DARK'], spot: 'beside', unit: (s, u) => slowAt(s, u.n), ground: slowGround }, BLOCKED: { traps: ['FIRE'], spot: 'next', unit: burnt }, STUCK: { traps: ['FOAM', 'JAM'], spot: 'same', unit: (s, u) => u.hold > 0 && u.glue },
    FOAMED: { traps: ['FOAM'], spot: 'next', pools: (s, a) => { const m = mapOf(s); return s.foams.filter(z => z.area.some(n => a.includes(n) || m.adj[n].some(l => a.includes(l.to)))); }, lies: s => s.foams.map(z => z.n) }
  };
  const STATES = Object.keys(STATE);
  /** The combo of these rows that unit u is in the state for, or undefined. */
  const comboFor = (s, l, u) => l.find(k => STATE[COMBO[k].state].unit(s, u));
  /** LONGER: how long a trap of this kind holds unit u when it would hold it t steps. */
  function holdOf(s, u, kind, t) { rows(s, kind, 'LONGER').forEach(k => { if (STATE[COMBO[k].state].unit(s, u)) t = COMBO[k].times * t + moreOf(s, k); }); return t; }
  /** How long a JAM keeps its corner shut when it catches these: as long as it holds one of them by LONGER. */
  function shutLen(s, t, on) { const L = lasts(s, t); return Math.max(L, ...on.map(u => holdOf(s, u, t.kind, L))); }
  /** FURTHER: how far a trap of this kind sends unit u back when it would send it n blocks. */
  function backOf(s, u, kind, n) { rows(s, kind, 'FURTHER').forEach(k => { if (STATE[COMBO[k].state].unit(s, u)) n = COMBO[k].times * n + moreOf(s, k); }); return n; }
  /** SPREAD: the corners a trap that shuts its corner shuts, and for how long: its own, and those of the places it lies beside. {area, len, pools, by: the combo} */
  function burns(s, a, len, kind) {
    const out = { area: a, len, pools: NONE, by: null }; for (const k of rows(s, kind || 'FIRE', 'SPREAD')) { const l = STATE[COMBO[k].state].pools(s, a); if (!l.length) continue; out.by = k; out.pools = l; out.len += moreOf(s, k); out.area = [...new Set(out.area.concat(...l.map(z => z.area)))].filter(n => n !== mapOf(s).exit).sort((x, y) => x - y); } return out;
  }
  /** Those a container on street e takes out: the one it hits, and with ALL everybody in that state on the street, or a few blocks round it. */
  function victims(s, e) {
    const one = crushed(s, e), l = rows(s, 'BOX', 'ALL'); if (!l.length) return one ? [one] : []; const m = mapOf(s), q = m.edges[e], h = m.hop(q.a), k = m.hop(q.b); return onMap(s).filter(u => u === one || l.some(c => Math.min(h[u.n], k[u.n]) <= moreOf(s, c) && STATE[COMBO[c].state].unit(s, u)));
  }
  /** Notes a combo that happened, for the map and the report. */
  const happened = (s, kind, where, us, more) => { if (s.combo) s.combo.push(Object.assign({ kind, us: us.map(u => u.id) }, where, more)); };
  /** Those of list that can be sent back: no truck, and nobody who hears a free commander (one who is sent back too says nothing). */
  function movable(s, list) { const com = list.filter(u => u.kind === 'COMMANDER' && !hears(s, u, list)); return list.filter(u => u.kind !== 'TRUCK' && !hears(s, u, com)); }
  /** How many blocks a REVOLVING DOOR turns them back. */
  const doorBack = s => atRank(LEVERS.DOOR_BACK, rank(s, 'DOOR'));
  /** Sends units back n blocks; whatever they were doing is dropped. wave: the order they follow, so that PASS IT ON takes nobody along twice. all: trucks and those who hear the commander too. */
  function turn(s, list, n, wave, all) { const go = all ? list : movable(s, list); if (!wave) wave = ++s.wave; go.forEach(u => { u.herd = u.lone = false; u.back = Math.max(n, u.back); u.turn = n; u.wave = wave; u.smash = null; u.over = -1; if (u.cut) { u.cut = 0; s.traps = s.traps.map(x => x.n === u.n ? Object.assign({}, x, { found: false }) : x); } }); return go; }
  /** The unit a container on street e would hit: of those whose next block it is a truck, bike or commander first. */
  function crushed(s, e) { const l = under(s, e); return l.find(u => SPECIAL.includes(u.kind)) || l[0]; }
  /** The streets a unit walks in its next step: a bike two of them. P: the planner of its kind. */
  function strides(s, P, u) { const m = mapOf(s), o = []; let n = u.n; for (let k = 0; k < speed(cls(u)) && n !== m.exit; k++) { const l = P.next(n, k); if (!l) break; o.push(l); if (s.blocks.includes(l.e) || m.slow.has(l.e) && u.over !== l.e) break; n = l.to; if (m.jam.has(n)) break; } return o; }
  /** The units that walk street e in their next step, held ones too. */
  function under(s, e) { const m = mapOf(s), q = m.edges[e], h = m.hop(q.a), k = m.hop(q.b), on = onMap(s).filter(u => Math.min(h[u.n], k[u.n]) < speed(cls(u))); if (!on.length) return on; const P = plans(s); return on.filter(u => !u.back && !u.cut && (u.smash ? u.smash.e === e : strides(s, P(u), u).some(l => l.e === e))); }
  /** Whether anybody's way leads through street e. */
  const heading = (s, e) => { const m = mapOf(s), q = m.edges[e]; return live(s).some(u => { const w = route(s, u), i = w.indexOf(q.a); return i >= 0 && (w[i + 1] === q.b || w[i - 1] === q.b); }); };
  /** The units that walk onto one of these corners, or over this street, in the next len steps if nothing is done; stand: only those who stand there at the end of a step. Read off the raid itself, played on. */
  function walkers(s, len, at, street, stand) {
    const m = mapOf(s), ends = street === undefined ? at : [m.edges[street].a, m.edges[street].b], h = ends.map(n => m.hop(n)), near = live(s).filter(u => h.some(d => d[spotOf(s, u)] <= (len + 1) * speed(cls(u)))); if (!near.length) return [];
    const c = copy(s), got = new Set(), hit = (from, to) => street === undefined ? at.includes(to) : ends.includes(from) && ends.includes(to) && from !== to;
    for (let k = 0; k < len; k++) { const was = c.units.map(u => ({ tr: u.trail, back: u.back > 0 })); advance(c); near.forEach(u => { const q = c.units[u.id], w = was[u.id]; if (got.has(u.id) || q.out || q.trail === w.tr) return; if (stand) { if (at.includes(q.n) && q.n !== m.exit) got.add(u.id); return; } if (w.back) { for (let t = w.tr; t && t !== q.trail; t = t.p) if (t.p && hit(t.n, t.p.n)) got.add(u.id); } else for (let t = q.trail; t && t !== w.tr; t = t.p) if (hit(t.p ? t.p.n : -1, t.n)) got.add(u.id); }); } return near.filter(u => got.has(u.id));
  }
  const reach = (s, t) => area(mapOf(s), t.n, t.kind === 'DARK' && s.power.includes('NIGHT') ? LEVERS.NIGHT_REACH : t.kind === 'FIRE' && s.power.includes('BONFIRE') ? LEVERS.BONFIRE : LEVERS.REACHES[t.kind] + (t.twin && t.kind === 'JAM' ? 1 : 0)), lasts = (s, t) => trapLen(s, t.kind, t.twin);
  /** Whether a JAM turns people back (REVOLVING DOOR). */
  const doorLike = (s, kind) => kind === 'JAM' && s.power.includes('DOOR');
  /** Whether a trap works on those who walk in later. */
  const gateLike = (s, kind) => kind === 'FIRE' || doorLike(s, kind);
  /** How a BLACKOUT slows: skip of every so many steps are lost. */
  const darkOf = (s, t) => { const n = rank(s, 'NIGHT'); if (!n) return t.twin ? { every: 4, skip: 3 } : { every: 2, skip: 1 }; const every = atRank(LEVERS.NIGHT_EVERY, n); return t.twin ? every > 2 ? { every, skip: 2 } : { every: 4, skip: 3 } : { every, skip: 1 }; };
  /** Whether one more BLACKOUT would cost a step on corner n that those there already do not. */
  function darker(s, n, q, len) { const had = s.dark.filter(z => z.area.includes(n)); if (!had.length) return true; for (let k = 0; k < len; k++) if (k % q.every < q.skip && !had.some(z => z.age + k < z.len && (z.age + k) % z.every < z.skip)) return true; return false; }
  /** The units standing where trap t would catch them now: held, sent back or in the dark. */
  function caught(s, t) {
    if (t.kind === 'FIRE') { const b = burns(s, reach(s, t), lasts(s, t)); return b.pools.length ? onMap(s).filter(u => b.area.includes(u.n) && u.hold < b.len) : []; } const a = reach(s, t), on = onMap(s).filter(u => a.includes(u.n)); if (!on.length) return on; const L = lasts(s, t), twice = u => UNIT[u.kind].marks[t.kind] === 2 ? LEVERS.TWICE : 1; if (t.kind === 'ORDERS' || doorLike(s, t.kind)) return movable(s, on).filter(u => u.back < (t.kind === 'ORDERS' ? backOf(s, u, t.kind, L) : doorBack(s))); return on.filter(u => t.kind === 'DARK' ? darker(s, u.n, darkOf(s, t), L) : u.hold < holdOf(s, u, t.kind, L * twice(u)));
  }
  /**
   * The units x would do something to if it were used now; the one rule for what can be sprung, what RUN stops for and what TRIPWIRES spring on. A trap: those it catches, and those who would walk into what it shuts or into its dark. A bridge: those who would cross it meanwhile.
   * A container: those whose next block is its street (it hits one of them).
   */
  function affected(s, x) {
    const m = mapOf(s), box = e => { const l = under(s, e), v = rows(s, 'BOX', 'ALL').length ? victims(s, e) : l; return v.some(u => !l.includes(u)) ? s.units.filter(u => l.includes(u) || v.includes(u)) : l; }; if (x.yard !== undefined) return box(x.yard); if (x.feature !== undefined) { const f = m.features[x.feature]; return f.type === 'BRIDGE' ? walkers(s, bridgeLen(), null, f.edges[0]) : box(f.edges[0]); }
    const t = trapsAt(s, x.trap)[0]; if (!t) return []; const on = caught(s, t); if (t.kind === 'DARK') { const q = darkOf(s, t); let k = lasts(s, t) - 1; while (k % q.every >= q.skip) k--; const more = k > 0 ? walkers(s, k, reach(s, t), undefined, true) : []; return more.length ? s.units.filter(u => on.includes(u) || more.includes(u) && !inDark(s, u.n)) : on; } if (t.kind !== 'FIRE' && t.kind !== 'JAM') return on; const door = doorLike(s, t.kind), b = t.kind === 'FIRE' ? burns(s, reach(s, t), lasts(s, t)) : null, late = walkers(s, b ? b.len : door ? lasts(s, t) : shutLen(s, t, on), b ? b.area : reach(s, t)).filter(u => !on.includes(u) && !(door && (u.kind === 'TRUCK' || hears(s, u)))); return late.length ? s.units.filter(u => on.includes(u) || late.includes(u)) : on;
  }
  /** Whether a TRIPWIRE trap springs now: somebody it catches, or, for one that shuts its corner, somebody who walks in with the next step. */
  function trips(s, t) {
    if (!s.traps.includes(t) && !s.traps.some(q => q.n === t.n && !q.cool)) return false; if (caught(s, t).length) return true; if (t.kind !== 'FIRE' && !doorLike(s, t.kind)) return false; const a = t.kind === 'FIRE' ? burns(s, reach(s, t), 1).area : reach(s, t), m = mapOf(s), h = m.hop(t.n), near = onMap(s).filter(u => h[u.n] <= 5 && !u.hold && !u.back && !u.cut && !u.smash && !u.jam && !a.includes(u.n) && !(t.kind === 'JAM' && (u.kind === 'TRUCK' || hears(s, u)))); if (!near.length) return false; const P = plans(s); return near.some(u => strides(s, P(u), u).some(l => a.includes(l.to) && !s.blocks.includes(l.e)));
  }
  /** Whether shutting street e for good would leave somebody no way. off: with this roadblock removed. */
  const seals = (s, e, off) => { const c = copy(s); c.blocks = s.blocks.filter(x => x !== e && x !== off); c.shut = c.shut.concat(e); return !!sealed(c); };
  /** The roadblocks of which one has to go before a container may shut street e; empty when none is in the way, or none would help. */
  const openers = (s, e) => seals(s, e) ? s.blocks.filter(x => x !== e && !mapOf(s).steel.has(x) && !seals(s, e, x)) : [];
  /** Whether street e lies in reach of your FREIGHT YARD's container: its middle, YARD meters from the site at most. */
  const inYard = (s, e) => { const m = mapOf(s), q = m.edges[e], a = m.nodes[q.a], b = m.nodes[q.b], z = m.nodes[m.exit]; return Math.hypot((a.x + b.x) / 2 - z.x, (a.y + b.y) / 2 - z.y) <= LEVERS.YARD; };
  /** Why springing x now would do nothing, or ''. x: {trap: corner}, {feature: number} or {yard: street, off: the roadblock you remove for it}. */
  function why(s, x) {
    if (s.phase !== 'run') return 'Not now.'; const m = mapOf(s);
    if (x.yard !== undefined) {
      const q = m.edges[x.yard]; if (!s.sites.FREIGHT) return 'You hold no FREIGHT YARD.'; if (s.yard < 1) return 'Your FREIGHT YARD has dropped its container.'; if (!q) return 'No such street.'; if (q.kind === 'works' || q.kind === 'dead') return 'Nobody gets through here anyway.'; if (s.shut.includes(x.yard)) return 'A container shuts this street already.'; if (!inYard(s, x.yard)) return 'Out of reach of the FREIGHT YARD.'; if (!victims(s, x.yard).length && !heading(s, x.yard)) return 'Nobody is heading down this street.';
      if (!seals(s, x.yard)) return ''; const l = openers(s, x.yard); return !l.length ? 'That would leave them no way through, whatever you remove.' : l.includes(x.off) ? '' : 'Choose a roadblock to remove first, or they have no way through.';
    }
    if (x.feature !== undefined) {
      const f = m.features[x.feature]; if (!f) return 'Nothing here.'; if (f.type === 'BRIDGE') return s.used.includes(f.i) ? s.sites.HARBOR ? 'This bridge has been raised this round.' : 'This bridge has been raised once already.' : affected(s, x).length ? '' : heading(s, f.edges[0]) ? 'Too early: it would be down again before they get there.' : 'Nobody is heading for this bridge.';
      if (spent(s, f)) return s.shut.includes(f.edges[0]) ? 'The container is down here.' : 'No container left.'; return !victims(s, f.edges[0]).length && !heading(s, f.edges[0]) ? 'Nobody is heading down this street.' : seals(s, f.edges[0]) ? 'That would leave them no way through.' : '';
    }
    const t = trapsAt(s, x.trap)[0]; if (!t) return 'Nothing here.'; if (t.wired) return t.cool ? 'Set again in ' + steps(t.cool) + '.' : 'TRIPWIRES: it springs by itself.'; if (affected(s, x).length) return '';
    const a = reach(s, t), on = onMap(s).filter(u => a.includes(u.n)); if (gateLike(s, t.kind) && !on.length) return live(s).some(u => route(s, u).some(n => a.includes(n))) ? 'Too early: it would be open again before they get there.' : 'Nobody is heading through here.'; if (!on.length) return a.length > 1 ? 'Nobody is in reach yet.' : 'Nobody is on this corner yet.';
    if (t.kind === 'DARK') return 'They are in the dark already.'; if (t.kind === 'JAM' && !doorLike(s, 'JAM') || t.kind === 'FOAM') return 'They are held that long already.'; if (t.kind === 'FIRE') return 'They are past it. Nobody else walks in.'; return on.every(u => u.kind === 'TRUCK') ? 'The truck is too heavy to send back.' : on.some(u => u.kind !== 'TRUCK' && hears(s, u)) ? 'They hear the commander and will not turn back. Hold it first.' : 'They are walking back already.';
  }
  /** The units a trap on corner n would do something to now. */
  const catchAt = (s, n) => affected(s, { trap: n });
  /** A container comes down on street e: it takes out one of those about to walk it and shuts the street for good; off: the roadblock removed for it. Returns who was hit. */
  function dropOn(s, e, off) { const l = victims(s, e); if (l.length > 1) rows(s, 'BOX', 'ALL').slice(0, 1).forEach(k => happened(s, k, { e }, l)); l.forEach(u => { u.out = true; }); s.shut = s.shut.concat(e); s.blocks = s.blocks.filter(x => x !== e && x !== off); s.units.forEach(q => { if (q.smash && (q.smash.e === e || q.smash.e === off)) q.smash = null; if (q.over === e) q.over = -1; }); return l.map(u => u.id); }
  /** Springs x with no checks and no report (the bots look ahead with this). Returns the ids of the units it touched. */
  function spring(s, x) {
    const m = mapOf(s), hit = [], shutFor = (o, ks, t) => { const c = Object.assign({}, o); ks.forEach(k => { c[k] = Math.max(t, c[k] || 0); }); return c; }, add = u => { if (!hit.includes(u.id)) hit.push(u.id); };
    if (x.yard !== undefined) { s.yard--; return dropOn(s, x.yard, x.off); }
    if (x.feature !== undefined) { const f = m.features[x.feature]; s.used.push(f.i); if (f.type === 'BRIDGE') { s.closedE = shutFor(s.closedE, f.edges, bridgeLen()); return hit; } s.dropped++; return dropOn(s, f.edges[0]); }
    const t = s.traps.find(q => q.n === x.trap && !q.cool); if (!t) return hit; const a = reach(s, t), L = lasts(s, t), on = caught(s, t);
    if (t.wired) s.traps = s.traps.map(q => q === t ? Object.assign({}, q, { cool: atRank(LEVERS.COOL, rank(s, 'WIRES')), found: false, sprung: true }) : q); else { s.traps = s.traps.filter(q => q !== t); s.fired.push(Object.assign({ n: t.n, kind: t.kind }, t.twin ? { twin: true } : {})); }
    s.units.forEach(u => { if (u.n === x.trap) u.cut = 0; });
    if (doorLike(s, t.kind)) { s.doors = s.doors.concat({ n: t.n, area: a, len: L }); turn(s, on, doorBack(s)).forEach(add); return hit; }
    if (t.kind === 'FIRE') {
      const b = burns(s, a, L); s.closedN = shutFor(s.closedN, b.area, b.len); s.fires = s.fires.concat({ n: t.n, area: b.area, len: b.len });
      if (b.pools.length) { s.foams = s.foams.filter(z => !b.pools.includes(z)); on.forEach(u => { u.glue = true; if (hold(s, u, b.len)) add(u); }); happened(s, b.by, { n: t.n }, on, { len: b.len, corners: b.area.length }); }
      return hit;
    }
    if (t.kind === 'FOAM' && COMBOS.some(k => COMBO[k].state === 'FOAMED' && s.power.includes(k))) s.foams = s.foams.concat({ n: t.n, area: a });
    if (t.kind === 'JAM') s.closedN = shutFor(s.closedN, a, shutLen(s, t, on));
    if (t.kind === 'JAM' || t.kind === 'FOAM') { const l = rows(s, t.kind, 'LONGER'), by = {}; if (l.length) on.forEach(u => { const k = comboFor(s, l, u); if (k) (by[k] = by[k] || []).push(u); }); on.forEach(u => { if (hold(s, u, L, t.kind)) add(u); }); for (const k in by) happened(s, k, { n: t.n }, by[k], { len: Math.max(...by[k].map(u => u.hold)) }); }
    if (t.kind === 'ORDERS') { const c = rows(s, t.kind, 'FURTHER'), by = {}; if (c.length) on.forEach(u => { const k = comboFor(s, c, u); if (k) (by[k] = by[k] || []).push(u); }); const run = [].concat(...Object.values(by)), far = new Map(run.map(u => [u, backOf(s, u, t.kind, L)])); turn(s, on.filter(u => !run.includes(u)), L, 0, true).forEach(add); for (const k in by) { turn(s, by[k], far.get(by[k][0]), 0, true).forEach(add); by[k].forEach(u => { u.herd = true; }); happened(s, k, { n: t.n }, by[k], { len: far.get(by[k][0]) }); } }
    if (t.kind === 'DARK') { s.dark = s.dark.concat(Object.assign({ n: t.n, area: a, age: 0, len: L }, darkOf(s, t))); on.forEach(add); } return hit;
  }
  /** The raid is over with this much left. stayed: the one who held the site stayed behind and is lost, whatever the band says. */
  /** Staying behind only saves the HQ: it pays no upgrade and no HQ. */
  const STAYED = { gone: true, up: 0, leaves: 1, back: 0 };
  function over(s, stayed) { s.phase = 'done'; s.marks.push(s.steps); s.result = Object.assign({ clean: s.ev <= 0, left: s.ev, late: s.safe, stayed: !!stayed }, fate(s, s.ev), stayed ? STAYED : {}); }
  /** What staying behind burns: a tenth of all, about one step on the bar. */
  const stayBurns = s => Math.ceil(s.start * LEVERS.STAY);
  /** STAY BEHIND: what leaving now and what staying would come to, {leave, stay}: each {left, and what fate says}. */
  const choice = s => { const left = Math.max(0, s.ev - stayBurns(s)); return { leave: Object.assign({ left: s.ev }, fate(s, s.ev)), stay: Object.assign({ left }, fate(s, left), STAYED) }; };
  /** Whether there is anything to ask: the operative would get out, staying changes what is lost, and after the last raid only if it saves the HQ. */
  function mayStay(s) { if (!s.who || s.ev <= 0) return false; const c = choice(s); if (c.leave.gone || c.stay.band === c.leave.band) return false; return s.raid < LEVERS.RAIDS - 1 || s.hq <= c.leave.cost && s.hq > c.stay.cost; }
  /** The answer when they stand at the site: yes burns STAY more and loses the operative for good. */
  function stay(s, yes) { if (s.phase !== 'stay') return 'Not now.'; if (yes) s.ev = Math.max(0, s.ev - stayBurns(s)); over(s, !!yes); return ''; }
  const named = (s, x) => x.yard !== undefined ? 'FREIGHT YARD CONTAINER' : x.feature !== undefined ? mapOf(s).features[x.feature].type === 'BRIDGE' ? 'RAISED BRIDGE' : 'CONTAINER' : trapsAt(s, x.trap).map(t => TRAP[t.kind].name).join(' and ');
  /**
   * What an act did. hits: everybody it touched, [{u, held, back, out, dark}] with their own numbers; lost: how much later each unit gets to the site; bought: how much later the first one does; first: who gets there first now, moved: whether that is somebody else than before.
   * The line leads with what it gained: how many lose how many steps, then who was caught.
   */
  function measure(s, act, name) {
    const n0 = s.combo ? s.combo.length : 0, a0 = arrivals(s), e0 = eta(s), f0 = front(s), us = live(s), was = us.map(u => ({ hold: u.hold, back: u.back })), z0 = s.dark.length, ids = act(), a1 = arrivals(s), e1 = eta(s), f1 = front(s), dark = s.dark.slice(z0), hits = [], lost = {};
    us.forEach((u, i) => { if (u.out) { hits.push({ u: u.id, out: true }); return; } const h = {}, deaf = u.hold > was[i].hold && !!hears(s, u); if (u.hold > was[i].hold) h.held = deaf ? 1 : u.hold; if (u.back > was[i].back) h.back = u.back; if (dark.some(z => z.area.includes(u.n))) h.dark = true; if (Object.keys(h).length) hits.push(Object.assign({ u: u.id, deaf }, h)); });
    us.forEach(u => { if (!u.out) lost[u.id] = a1[u.id] - a0[u.id]; }); const bought = e1 - e0, by = {}, moved = !!f0 && !!f1 && f0 !== f1;
    hits.forEach(h => { if (h.out) return; const l = []; if (h.held) l.push('held ' + h.held + (h.deaf ? ', then the commander calls them on' : '')); if (h.back) l.push((h.held ? 'then ' : '') + 'back ' + h.back); if (h.dark) l.push('in the dark'); const k = l.join(', '); (by[k] = by[k] || []).push(s.units[h.u]); });
    const gone = hits.filter(h => h.out).map(h => s.units[h.u]), slower = us.filter(u => !u.out && lost[u.id] > 0), n = slower.map(u => lost[u.id]), most = Math.max(...n), least = Math.min(...n), few = slower.length === 1;
    const combos = s.combo ? s.combo.slice(n0) : []; combos.forEach(c => { c.step = s.steps; c.round = s.round; });
    const news = combos.map(comboSay).concat([gone.length ? 'The ' + names(gone) + (gone.length > 1 ? ' are out.' : ' is out.') : '', slower.length ? (few ? 'The ' + unitName(slower[0]) + ' loses ' : slower.length + ' units lose ') + (least < most ? least + ' to ' : '') + steps(most) + (few || least < most ? '.' : ' each.') : gone.length ? '' : 'Nobody loses a step yet.', bought > 0 ? 'You gain ' + steps(bought) + '.' : '', moved ? 'The ' + unitName(f1) + ' is first now.' : '']).filter(x => x).join(' ');
    const line = name + '. ' + news + Object.keys(by).map(k => ' ' + names(by[k]) + ': ' + k + '.').join('');
    return { name, bought, combos, lost, hits, hit: ids, slower: slower.map(u => u.id), first: f1 ? f1.id : -1, moved, out: gone.length ? gone[0].id : -1, news, line };
  }
  /** What a combo did, by its name: STAMPEDE: 5 units back 8. */
  function comboSay(c) { const n = c.us.length; return COMBO[c.kind].name + ': ' + EFFECT[COMBO[c.kind].effect].tell(c, n + (n === 1 ? ' unit' : ' units')) + '.'; }
  /**
   * What a trap of this kind (or 'BOX', a container) would combine with, by the combo upgrades you have: {traps: [corner], corners: slow ones, streets: under an overpass, names: the combos}. Facts about the pieces, whatever they will catch.
   */
  function partners(s, kind) {
    const m = mapOf(s), o = { traps: [], corners: [], streets: [], names: [] }, add = (k, list, l) => { if (l.length) { o.names.push(COMBO[k].name); list.push(...l); } }, stand = kinds => s.traps.filter(q => kinds.includes(q.kind)).map(q => q.n);
    for (const k of COMBOS) { if (!s.power.includes(k)) continue; const c = COMBO[k], z = STATE[c.state]; if (kind === c.on) { add(k, o.traps, stand(z.traps)); if (z.lies) add(k, o.traps, z.lies(s)); if (z.ground) add(k, o.corners, m.nodes.map(n => n.i).filter(n => n !== m.exit && z.ground(s, n))); } if (z.traps.includes(kind)) { if (c.on === 'BOX') add(k, o.streets, m.features.filter(f => f.type === 'OVERPASS' && !spent(s, f)).map(f => f.edges[0])); else add(k, o.traps, stand([c.on])); } }
    o.traps = [...new Set(o.traps)].sort((a, b) => a - b); o.names = [...new Set(o.names)]; return o;
  }
  /** The commander that makes the trap on corner n do nothing now: those who stand there, or step there next, all hear it and none would turn back. null when that is not so. */
  function silenced(s, n) {
    if (s.phase !== 'run') return null; const t = trapsAt(s, n)[0]; if (!t || t.cool || t.kind !== 'ORDERS' && !doorLike(s, t.kind)) return null; const a = reach(s, t), on = onMap(s), here = on.filter(u => a.includes(u.n) && !u.back), P = plans(s), l = (here.length ? here : on.filter(u => !u.hold && !u.back && !u.cut && !u.smash && !u.jam && strides(s, P(u), u).some(q => a.includes(q.to)))).filter(u => u.kind !== 'TRUCK');
    if (!l.length || movable(s, l).length) return null; return hears(s, l[0]);
  }
  /** Springs a trap or a street feature. Returns {err} or the report. */
  function fire(s, x) {
    const e = why(s, x); if (e) return Object.assign({ err: e }, x.yard !== undefined && /^Choose a roadblock/.test(e) ? { pick: openers(s, x.yard) } : {}); const name = named(s, x), t = x.trap === undefined ? null : trapsAt(s, x.trap)[0], box = x.yard !== undefined || name === 'CONTAINER';
    const say = !t ? box ? 'The street is shut.' : 'Shut for ' + steps(bridgeLen()) + '.' : t.kind === 'FIRE' ? (reach(s, t).length > 1 ? 'Its corner and those beside it are shut for ' : 'Its corner is shut for ') + steps(lasts(s, t)) + '.' : doorLike(s, t.kind) ? 'For ' + steps(lasts(s, t)) + ' it turns back whoever walks in.' : '';
    const q = measure(s, () => spring(s, x), name); if (say && !q.combos.some(c => EFFECT[COMBO[c.kind].effect] === EFFECT.SPREAD)) q.line += ' ' + say; Object.assign(q, x, { kinds: t ? [t.kind] : [] }); s.acts.push({ name, bought: q.bought, round: s.round, step: s.steps }); settle(s); return q;
  }
  /** Destroys one of the three cards for its effect; once a raid. */
  function sacrifice(s, k) {
    if (s.phase !== 'run') return { err: 'Only while they are on the streets.' }; if (s.sacrificed) return { err: 'One card a raid.' }; if (!s.cards.includes(k)) return { err: 'Not in your hand.' }; if (k === 'REWIRE' && !s.traps.some(t => !t.cool)) return { err: 'You have no ready trap to move.' };
    const r = measure(s, () => {
      const us = onMap(s); if (k === 'SPIKE') return us.map(u => { u.hold += LEVERS.CARD_HOLD; u.span = u.hold; return u.id; }); if (k === 'GHOST') return turn(s, us, LEVERS.CARD_BACK).map(u => u.id); if (k === 'KILL') { const f = front(s); if (!f) return []; f.out = true; return [f.id]; }
      if (k === 'OVERCLOCK') s.fast = LEVERS.CARD_FAST; else s.rewire = LEVERS.REWIRE; return [];
    }, CARDS[k].name);
    if (k === 'OVERCLOCK') r.line = 'OVERCLOCK. The next ' + steps(LEVERS.CARD_FAST) + ' burn double.'; if (k === 'REWIRE') r.line = 'REWIRE. Move up to ' + LEVERS.REWIRE + ' ready traps: click one, then its new corner.';
    s.sacrificed = true; s.gone.push(k); r.card = k; r.kinds = []; s.acts.push({ name: CARDS[k].name, bought: k === 'OVERCLOCK' ? LEVERS.CARD_FAST : r.bought, round: s.round, step: s.steps }); settle(s); return r;
  }
  /** The unit that would reach the site first. */
  function front(s) { const a = arrivals(s); return live(s).sort((x, y) => a[x.id] - a[y.id] || x.id - y.id)[0]; }
  /** Whether a BURN ROOM burns now: it has as many steps left as the first unit, or more. So it burns while they stand at the last corners, and is used up as they walk in. */
  const roomOn = s => s.rooms > 0 && onMap(s).some(u => mapOf(s).rest[u.n] <= s.rooms * 2) && eta(s) <= s.rooms;
  /** What burns in the next step. */
  const burnNow = s => (s.fast > 0 ? 2 : 1) + (roomOn(s) ? 1 : 0);
  /** What a HARBOR's boat takes when a new group comes. */
  const boat = s => LEVERS.BOAT * (s.sites.HARBOR || 0);
  /** One step: evidence burns, everyone moves. When a round begins, time stops for the next planning. Returns what happened. */
  function step(s) {
    if (s.phase !== 'run') return []; const ev = [], m = mapOf(s), was = s.round, room = roomOn(s); s.steps++; s.ev = Math.max(0, s.ev - burnNow(s)); if (room) s.rooms--; if (s.fast > 0) s.fast--;
    advance(s, ev); if (s.round > was && boat(s)) { const n = Math.min(s.ev, boat(s)); s.ev -= n; if (n) ev.push({ type: 'boat', by: n }); }
    if (s.ev <= 0) { over(s); ev.push({ type: 'clean' }); return ev; } if (onMap(s).some(u => u.n === m.exit)) { if (!s.ghost && mayStay(s)) { s.phase = 'stay'; ev.push({ type: 'stay' }); } else over(s); ev.push({ type: 'site' }); return ev; }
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
      const n = soon(), then = x.trap !== undefined && !n.traps.some(t => t.n === x.trap) ? [] : ids(affected(n, x)), bye = us.filter(u => !then.includes(u.id)), T = x.trap !== undefined ? trapsAt(s, x.trap)[0] : null, word = box ? 'hit' : !T ? 'stop' : doorLike(s, T.kind) ? 'turn back' : WORD[T.kind], cut = T && us.length && !n.traps.some(t => t.n === x.trap);
      const less = then.length < us.length, name = named(s, x), who = box ? names(victims(s, m.features[x.feature].edges[0])) : names(us), again = us.map(u => u.id); let line = null;
      // the line is made when it is read: whether it is the last chance is seen by walking on, which takes time
      o.push({ key: pieceId(x), x, us: ids(us), bye: ids(bye), less, get say() { if (line === null) line = (cut ? 'The scout cuts this ' + name + ' next step. It' : (!box && bye.length && less ? comesBack(n, x, again) ? 'Fewer next step: ' : 'Last chance: ' : '') + name) + ' would ' + word + ' ' + who + '.'; return line; } });
    });
    if (s.yard > 0) {
      const near = onMap(s).filter(u => m.adj[u.n].some(l => inYard(s, l.e))), by = new Map(), P = plans(s); near.forEach(u => { if (u.back || u.cut) return; const l = u.smash ? { e: u.smash.e } : strides(s, P(u), u)[0]; if (l && inYard(s, l.e)) by.set(l.e, (by.get(l.e) || []).concat(u)); });
      const hits = [...by].filter(([e]) => { const w = why(s, { yard: e }); return !w || /^Choose/.test(w); }).sort((a, b) => b[1].some(u => SPECIAL.includes(u.kind)) - a[1].some(u => SPECIAL.includes(u.kind)) || b[1].length - a[1].length || a[0] - b[0]); if (hits.length) { const big = Math.max(...hits.map(q => q[1].length)), us = [].concat(...hits.map(q => q[1])).filter(u => SPECIAL.includes(u.kind) || big >= LEVERS.BUNCH && hits.some(q => q[1].includes(u) && q[1].length >= LEVERS.BUNCH)), who = us.length ? crushed(s, hits[0][0]) : hits[0][1][0];
        o.push({ key: 'y', x: { yard: hits[0][0] }, us: us.length ? ids(us) : [who.id], bye: [], less: false, say: 'FREIGHT YARD CONTAINER would hit ' + (rows(s, 'BOX', 'ALL').length ? names(victims(s, hits[0][0])) : unitName(who)) + '.' }); }
    } return o;
  }
  /** Whether piece x would do something to one of these units at some later step, from raid c on, if nothing is done. */
  function comesBack(c, x, us) { c = copy(c); c.ghost = true; for (let k = 0; k < 40 && c.phase === 'run'; k++) { if (x.trap !== undefined && !c.traps.some(t => t.n === x.trap)) return false; if (affected(c, x).some(u => us.includes(u.id))) return true; if (onMap(c).some(u => u.n === mapOf(c).exit)) return false; advance(c); } return false; }
  /** Whether line w of the watch is new: more units than told, a special it did not name, or, once each time, some of them about to get away. */
  function fresh(s, w) { const t = s.seen[w.key]; if (!t) return true; const special = i => SPECIAL.includes(s.units[i].kind), lead = w.bye.length ? front(s) : null; return w.us.length > t.n || w.us.some(i => special(i) && !t.sp.includes(i)) || w.less && !t.less || w.bye.some(i => (special(i) || lead && lead.id === i) && !t.bye.includes(i)); }
  /** Raid 1's lesson: what a roadblock held back would cost the first unit now, at the best street of the next ones on its way: {e, v, u}, or null. */
  function heldBack(s) {
    const u = front(s); if (!handBlock(s) || !u || u.n < 0 || u.back || u.hold) return null; const m = mapOf(s), r = route(s, u).slice(0, 8), e0 = eta(s); let b = null;
    for (let i = 1; i < r.length; i++) { const e = m.adj[r[i - 1]].find(l => l.to === r[i]).e; if (canBlock(s, e)) continue; const c = copy(s); c.ghost = true; c.blocks = c.blocks.concat(e).sort((x, y) => x - y); const v = eta(c) - e0; if (!b || v > b.v) b = { e, v, u: u.id }; } return b;
  }
  /** Why RUN stops here: what is new since it was last told. tell marks it as told. */
  const news = (s, w) => (w || watch(s)).filter(q => fresh(s, q));
  const tell = (s, l) => l.forEach(w => { if (!w.us) return; const t = s.seen[w.key] || { n: 0, sp: [], bye: [], less: false }, more = w.us.length > t.n; s.seen[w.key] = { n: Math.max(t.n, w.us.length), sp: t.sp.concat(w.us.filter(i => !t.sp.includes(i))), bye: t.bye.concat(w.bye), less: w.less || !more && t.less }; });
  /** With the first unit NEAR_SITE blocks from the site: the roadblock tools that would still hold it up, in words. */
  function nearSite(s) {
    const u = front(s); if (!u || u.n < 0 || u.back || field(s, cls(u)).d[u.n] > LEVERS.NEAR_SITE) return []; const m = mapOf(s), r = route(s, u), es = r.slice(1).map((n, i) => m.adj[r[i]].find(l => l.to === n).e), e0 = eta(s), o = [];
    if (handBlock(s) && es.some(e => { if (canBlock(s, e)) return false; const c = copy(s); c.ghost = true; block(c, e); return eta(c) > e0; })) o.push(s.market > 0 ? 'the MARKET roadblock' : 'a held roadblock'); if (s.moved < drives(s) && s.blocks.some(b => es.some(e => { const c = copy(s); c.ghost = true; return !drive(c, b, e) && eta(c) > e0; }))) o.push('a roadblock you may move'); return o;
  }
  /** The unit that walks into the site next step while something could still be used, and what: {u, left}, or null. */
  function door(s) {
    if (s.phase !== 'run' || s.ev <= burnNow(s)) return null; const m = mapOf(s); if (!onMap(s).some(u => m.rest[u.n] <= 2)) return null; const c = copy(s), e0 = eta(s); advance(c); const u = onMap(c).find(q => q.n === m.exit); if (!u) return null;
    const left = watch(s).filter(w => { if (why(s, w.x)) return false; const q = copy(s); spring(q, w.x); return eta(q) > e0; }).map(w => named(s, w.x)); if (!s.sacrificed && s.cards.some(k => { const q = copy(s); q.ghost = true; return k === 'OVERCLOCK' || !sacrifice(q, k).err && eta(q) > e0; })) left.push('a card');
    return left.length ? { u: s.units.find(q => q.id === u.id), left } : null;
  }
  const handBlock = s => s.market > 0 || s.stock.blocks > 0 && (!s.live.block || late1(s)), handTrap = s => s.stock.traps > 0 && (!s.live.trap || late1(s));
  /** What you held back and can still place this round, in words. */
  const inHand = s => [handBlock(s) ? 'a roadblock' : '', handTrap(s) ? 'a trap' : ''].filter(x => x).join(' and ');
  /** After a step: what RUN stops for, told once: [{say, x}]. Empty = walk on. Never without something to click. */
  function halt(s) {
    if (s.phase !== 'run') return []; const w = watch(s), l = news(s, w); Object.keys(s.seen).forEach(k => { if (/^[tfy]/.test(k) && !w.some(q => q.key === k)) delete s.seen[k]; }); tell(s, l); const site = { trap: mapOf(s).exit };
    { const u = front(s), close = u && u.n >= 0 && !u.back && field(s, cls(u)).d[u.n] <= LEVERS.NEAR_SITE; if (!close) delete s.seen.near; else if (!s.seen.near) { const t = nearSite(s); if (t.length) { s.seen.near = 1; l.push({ key: 'near', x: site, say: unitName(u) + ' is ' + blocksOf(field(s, cls(u)).d[u.n]) + ' from the site. You have ' + t.join(' and ') + '.' }); } } }
    const d = door(s); if (d && s.told !== s.steps) { s.told = s.steps; l.unshift({ key: 'door', x: site, say: unitName(d.u) + ' walks in next step. You have ' + d.left.join(', ') + '.' }); } return l;
  }
  /** What can be sprung with something to catch or shut right now. */
  const contact = s => watch(s).map(w => w.x).filter(x => !why(s, x));
  /** The corners of your traps they would walk into as things stand, and no longer after change q: {street: a roadblock there, from: moved from this street} {feature: a container or bridge there} or {yard: a container on this street}. */
  function missed(s, q) { const c = copy(s); if (q.street !== undefined) c.blocks = s.blocks.filter(e => e !== q.from).concat(q.street).sort((a, b) => a - b); else c.shut = c.shut.concat(q.yard !== undefined ? q.yard : mapOf(s).features[q.feature].edges); const on = x => new Set([].concat(...live(x).filter(u => field(x, cls(u)).d[spotOf(x, u)] < FAR).map(u => route(x, u)))), was = on(s), now = on(c); return [...new Set(s.traps.map(t => t.n))].filter(n => was.has(n) && !now.has(n)); }
  const total = s => s.start, burned = s => total(s) - s.ev;

  // ---- raid 1 teaches the trick ----
  /** The street where one roadblock costs them most now: {e, v}, or null. */
  function bestStreet(s) { const u = front(s); if (!u) return null; const m = mapOf(s), r = route(s, u).slice(0, 14), was = s.blocks, e0 = eta(s); let b = null; for (let i = 1; i < r.length; i++) { const e = m.adj[r[i - 1]].find(l => l.to === r[i]).e; if (noNewBlock(s, e)) continue; s.blocks = was.concat(e).sort((x, y) => x - y); const v = eta(s) - e0; s.blocks = was; if (!b || v > b.v) b = { e, v }; } return b; }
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
   * A campaign: {held: districts you hold, open: sites lost clean, contested ground now, crew: operatives [{sign, kind}], standing: pieces on ground you kept, lasting: your works [{kind, e | n | d, from, trap}], next: the district raided next, hard: what the netrun drew,
   * base: the streets of the next raid, start: the corp district they come from, runs: the netruns on offer, build: the kinds of work on offer}. It opens with a first upgrade. jump: start at raid 3, as if two raids and two netruns were behind you. The same seed always gives the same streets.
   */
  function newCampaign(seed, jump) {
    const c = { seed, raid: 0, power: [], gone: [], hq: LEVERS.HQ, held: G.worldOf(seed).start.slice(), open: [], crew: drawCrew(seed), signs: LEVERS.CREW, hard: false, base: null, start: -1, standing: { blocks: [], traps: [] }, lasting: [], results: [], gains: LEVERS.FIRST_PICKS, build: [], builds: 0, grid: null, worksPaid: 0, dealt: 0, offer: [], runs: [], next: -1, hit: [], phase: 'gain', s: null }; c.next = targetOf(c);
    if (jump) { for (let k = 0; k < 2; k++) { c.hit.push(c.next); c.held = c.held.filter(d => d !== c.next); c.raid++; c.next = targetOf(c); offerRuns(c); if (k < 1) { payRuns(c); take(c, c.runs.find(q => q.power) || c.runs[0], false); } } c.base = null; c.gains = LEVERS.JUMP_PICKS; c.worksPaid = LEVERS.JUMP_WORKS; } else firstStreets(c); offerPicks(c); return c;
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
  const targetOf = c => G.drawSite(G.worldOf(c.seed), c.held, raidSeed(c.seed, c.raid), c.held.filter(d => !c.hit.includes(d)));
  /** The next raid as the campaign stands. The map's preview uses the same. In raid 1 your first operative holds the site: nothing to choose before the first street. */
  const raidOf = (c, but) => newRaid(raidSeed(c.seed, c.raid), Object.assign({ raid: c.raid, hard: c.hard, power: c.power, gone: c.gone, world: c.seed, held: c.held, open: c.open, lasting: c.lasting, target: c.next, base: c.base, crew: c.crew, who: c.raid ? null : c.crew[0].sign, standing: c.standing, hq: c.hq }, but));
  function openRaid(c) { c.phase = 'raid'; c.runs = []; c.offer = []; c.s = raidOf(c); }
  /** The upgrades that could be offered: {fresh: those you do not have that this crew can use, more: those you have below rank III}. */
  const canGet = c => ({ fresh: POWERS.filter(k => !c.power.includes(k) && useful(k, c.crew, c.power)), more: distinct(c.power).filter(k => rankIn(c.power, k) < LEVERS.RANKS) });
  /** n upgrades to choose from, new ones and ranks of those you have mixed: at least one of each where both exist. */
  function mixed(c, n, r) { const { fresh, more } = canGet(c), a = deal(fresh, fresh.length, r), b = deal(more, more.length, r), l = n > 1 ? a.splice(0, 1).concat(b.splice(0, 1)) : []; return deal(l.concat(deal(a.concat(b), n - l.length, r)), n, r); }
  /** Three to choose from: new upgrades and ranks. */
  function offerPicks(c) { c.offer = mixed(c, 3, rng(c.seed * 53 + c.raid * 11 + c.dealt++ * 3 + 7)); }
  /** The rank you would have of upgrade k after taking it. */
  const nextRank = (c, k) => rankIn(c.power, k) + 1;
  /**
   * Where they start next, and three corp districts beside your ground: [{d, wins: districts it adds, size: blocks, back: how many of those you left clean, kind: what site it is, hard, power, recruit, base: the raid that would follow, start: the corp district that one starts from}]. Drawn as soon as a raid is over, so that the site they start from stays what the map says until a netrun changes it.
   * One of them is the site they start from, when it touches your ground: take it and they start from another. The richest draws the HARD raid and carries the better upgrade, the poorest a NORMAL one; the last raid is HARD whatever you take. With a free place in the crew one of them may bring a recruit instead of an upgrade.
   */
  function offerRuns(c) {
    const L = LEVERS, r = rng(c.seed * 59 + c.raid * 23 + 11), w = G.worldOf(c.seed), b = G.drawBase(w, c.held, c.open, raidSeed(c.seed, c.raid), c.next, { offer: true, lasting: c.lasting }); c.start = b.start;
    const l = b.runs.map(({ d, base }) => { const wins = G.wins(w, c.held, c.open, d), size = n => n.reduce((a, i) => a + w.districts[i].size, 0); return { d, base, start: base.start, wins, size: size(wins), back: size(wins.slice(1)), kind: w.districts[d].kind, hard: false, power: null, recruit: null }; }); c.runs = l; if (!l.length) { c.base = G.drawBase(w, c.held, c.open, raidSeed(c.seed, c.raid), c.next, { lasting: c.lasting }); c.start = c.base.start; c.hard = c.raid === L.RAIDS - 1; } const rich = l.slice().sort((a, b) => b.size - a.size || a.d - b.d), dice = rich.map(() => r()); rich.forEach((q, i) => { q.hard = c.raid === L.RAIDS - 1 || i === 0 && l.length > 1 || i > 0 && i < rich.length - 1 && dice[i] < 0.5; });
  }
  /** What each netrun on offer pays: an upgrade or a rank of one, or with a free place in the crew a recruit for one of them. */
  function payRuns(c) {
    const L = LEVERS, r = rng(c.seed * 71 + c.raid * 29 + 5), l = c.runs, rich = l.slice().sort((a, b) => b.size - a.size || a.d - b.d); if (!l.length) return; l.forEach(q => { q.power = null; q.recruit = null; });
    const ups = mixed(c, l.length, r).sort((a, b) => WORTH.indexOf(a) - WORTH.indexOf(b)), free = L.CREW_MAX - c.crew.length, some = free > 0 && (r() < L.RECRUIT || c.crew.length < 2 || ups.length < l.length) ? l[Math.floor(r() * l.length)] : null; if (some) some.recruit = { sign: signOf(c.seed, c.signs), kind: deal(CLASSES, 1, r)[0] };
    rich.slice().sort((a, b) => b.hard - a.hard).filter(q => !q.recruit).forEach(q => { q.power = ups.shift() || null; });
  }

  // ---- lasting works ----
  /** What a work q stands on, in words for sameness: a street, a corner or a district. */
  const spotOfWork = q => q.e !== undefined ? 'e' + q.e : q.n !== undefined ? 'n' + q.n : 'd' + q.d, groundNow = c => G.groundOf(G.worldOf(c.seed), c.held, c.open);
  /** The streets a work takes, from the one you click: q.all, [street] or for ONE WAY [street, the corner they cannot enter from]. A DEAD END has the nearest street running beside it, a STEEL GATE the nearest one over your border, ONE WAY runs on straight from the end you click, RUBBLE lies in every street of its corner. A GRIDLOCK lies where the offer says. */
  function whole(c, q, ground) {
    if (q.kind === 'GRID') return c.grid ? { kind: 'GRID', n: c.grid[0], all: c.grid.slice() } : q; if (q.all || q.e === undefined && q.kind !== 'RUBBLE') return q; const g = ground || groundNow(c), E = CITY.edges, N = CITY.nodes, own = e => g.streets[e] === YOURS, inside = e => own(e) && g.corners[E[e].a] === YOURS && g.corners[E[e].b] === YOURS && E[e].kind !== 'tunnel'; if (q.kind === 'RUBBLE') return N[q.n] ? Object.assign({}, q, { all: CITY.adj[q.n].map(l => l.e).filter(e => own(e) && E[e].kind !== 'tunnel').sort((a, b) => a - b) }) : q; if (!E[q.e]) return q;
    const on = (e, n) => { const far = E[e].a === n ? E[e].b : E[e].a, dx = N[far][0] - N[n][0], dy = N[far][1] - N[n][1]; let b = null, top = 0.6; CITY.adj[far].forEach(l => { if (l.e === e || !inside(l.e)) return; const x = N[l.to][0] - N[far][0], y = N[l.to][1] - N[far][1], v = (x * dx + y * dy) / (Math.hypot(x, y) * Math.hypot(dx, dy) || 1); if (v > top) { top = v; b = l.e; } }); return b === null ? null : [b, far]; };
    const line = (n, k) => { const l = [[q.e, n]]; while (l.length < k) { const x = on(...l[l.length - 1]); if (!x || l.some(y => y[0] === x[0])) break; l.push(x); } return l; };
    if (q.kind === 'ONEWAY') return Object.assign({}, q, { all: line(q.from, LEVERS.ONE_RUN) }); const mid = e => [(N[E[e].a][0] + N[E[e].b][0]) / 2, (N[E[e].a][1] + N[E[e].b][1]) / 2], m = mid(q.e), dir = e => { const a = N[E[e].a], b = N[E[e].b], h = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1; return [(b[0] - a[0]) / h, (b[1] - a[1]) / h]; }, d0 = dir(q.e), beside = e => { const d = dir(e), p = mid(e), x = p[0] - m[0], y = p[1] - m[1]; return Math.abs(d[0] * d0[0] + d[1] * d0[1]) > 0.8 && Math.abs(x * d0[0] + y * d0[1]) < 60 && Math.abs(x * d0[1] - y * d0[0]) > 25; }, took = new Set([].concat(...c.lasting.filter(x => x.kind === q.kind).map(x => x.all || [x.e]))); let b = -1, near = 1e9; E.forEach(e => { if (e.i === q.e || !own(e.i) || took.has(e.i) || q.kind === 'STEEL' && e.kind === 'alley' || e.kind === 'tunnel' || q.kind === 'STEEL' && (g.corners[e.a] === YOURS) === (g.corners[e.b] === YOURS) || q.kind === 'DEAD' && (!inside(e.i) || !beside(e.i))) return; const p = mid(e.i), v = Math.hypot(p[0] - m[0], p[1] - m[1]); if (v < near) { near = v; b = e.i; } }); return Object.assign({}, q, { all: b < 0 ? [q.e] : [q.e, b] });
  }
  /** Why work q cannot be built, or ''. q: {kind, e: street} (ONE WAY also from: the corner they cannot enter from), {kind: GRID} (where the offer says) or {kind: ROOM, d: district}, all in city numbers. ground: whose blocks they are, when known. */
  function noWork(c, q, ground) {
    const w = WORK[q.kind]; if (!w) return 'No such work.'; if (q.kind === 'GRID') return c.grid ? '' : 'No place for a GRIDLOCK now.'; if (c.lasting.some(x => spotOfWork(x) === spotOfWork(q))) return 'One of your works is there already.'; const g = ground || groundNow(c);
    if (w.on === 'site') return c.held.includes(q.d) ? '' : 'Choose a site you hold.'; if (w.on === 'corner') { const no = !CITY.nodes[q.n] || g.corners[q.n] !== YOURS ? 'Only on your own ground.' : c.held.some(d => G.worldOf(c.seed).districts[d].site === q.n) ? 'This is the site itself.' : ''; return no; }
    const e = CITY.edges[q.e]; if (!e || g.streets[q.e] !== YOURS) return 'Only on your own ground.'; if (e.kind === 'tunnel') return 'Not in a tunnel.'; const gate = (g.corners[e.a] === YOURS) !== (g.corners[e.b] === YOURS); if (q.kind === 'STEEL' && !gate) return 'A STEEL GATE goes over your border.'; if (q.kind === 'DEAD' && gate) return 'A DEAD END goes inside your ground, not on the border.'; if (q.kind === 'STEEL' && e.kind === 'alley') return 'No truck gets into this alley: a gate here would never open.'; if (q.kind === 'ONEWAY' && q.from !== e.a && q.from !== e.b) return 'Choose the end they cannot enter from.';
    const next = c.lasting.concat(whole(c, q, g)), bases = c.runs.length ? c.runs.map(x => x.base) : c.base ? [c.base] : []; if (bases.some(b => b.works.includes(q.e))) return 'This street is closed already.'; return bases.every(b => G.cornersOf(b, next)) ? '' : 'That would leave them no way at all.';
  }
  /**
   * Where a GRIDLOCK would lie: GRID corners in a row on ground that stays yours when the next site is lost, on a way they could be led through, but not the one they would take: at most GRID_OFF blocks longer. null when there is no such place.
   */
  function gridSpot(c) {
    const L = G.LEVERS, w = G.worldOf(c.seed), stay = G.groundOf(w, c.held.filter(d => d !== c.next), c.open), now = groundNow(c), W = G.worksOf(c.lasting), bases = c.runs.length ? c.runs.map(q => q.base) : c.base ? [c.base] : [], sites = new Set([w.home].concat(c.held).map(d => w.districts[d].site)), count = new Map();
    const ok = n => stay.corners[n] === YOURS && !sites.has(n) && !W.jam.has(n) && CITY.adj[n].length > 2;
    // the raid that comes next, and after that those on the other sites you hold
    const later = c.held.filter(d => d !== c.next).map(d => { const l = G.startsOf(w, c.held, c.open, d, c.lasting).filter(q => q.d >= L.WAY[0] && q.d <= L.WAY[1])[0]; return l ? { site: w.districts[d].site, from: l.n, works: [], box: null } : null; }).filter(q => q);
    bases.concat(later).forEach((b, i) => {
      const adj = links(CITY.nodes.length, CITY.edges.filter(e => !b.works.includes(e.i) && !W.dead.has(e.i) && !W.steel.has(e.i))), d = far(adj, b.site), back = far(adj, b.from), way = d[b.from], main = new Set(G.down(adj, d, b.from, b.site).ns);
      CITY.nodes.forEach((_, n) => { if (!ok(n) || main.has(n) || d[n] + back[n] > way + L.GRID_OFF || d[n] < 2 || now.corners[n] !== YOURS) return; const up = G.down(adj, back, n, b.from).ns, on = G.down(adj, d, n, b.site).ns, row = [n]; if (up.some((x, k) => k && on.includes(x))) return; for (let k = 1; k < on.length && row.length < L.GRID && ok(on[k]) && !main.has(on[k]); k++) row.push(on[k]); for (let k = 1; k < up.length && row.length < L.GRID && ok(up[k]) && !main.has(up[k]); k++) row.unshift(up[k]); const key = row.slice().sort((a, b) => a - b).join(), q = count.get(key) || { row, v: 0 }; q.v += (i < bases.length ? 1 / bases.length : 1.5 / later.length) * row.length; count.set(key, q); });
    });
    const l = [...count.values()].filter(q => q.row.length >= 2).sort((a, b) => b.v - a.v || a.row[0] - b.row[0]).slice(0, 6); return l.length ? deal(l, 1, rng(c.seed * 113 + c.raid * 17 + 1))[0].row : null;
  }
  /** Three kinds of work to choose from. */
  function offerWorks(c) { c.grid = gridSpot(c); c.build = deal(WORKS.filter(k => k !== 'GRID' || c.grid), LEVERS.WORK_OFFERS, rng(c.seed * 107 + c.raid * 13 + c.lasting.length * 5 + 3)); if (!c.build.includes('GRID')) c.grid = null; }
  /** Your works that lie on their way now and no longer would with work q, for any netrun on offer: their numbers in c.lasting. The page warns before you build. */
  function losesWay(c, q) {
    if (WORK[q.kind].on === 'site') return []; const runs = c.runs.length ? c.runs.map((_, i) => i) : [], out = new Set(), on = (x, p) => (x.kind === 'GRID' ? x.all : x.kind === 'RUBBLE' ? [x.n] : []).some(n => p.way.includes(n)) || x.kind === 'ONEWAY' && x.all.some(y => p.streets.includes(y[0]));
    runs.forEach(i => { const a = preview(c, i), b = preview(c, i, q); c.lasting.forEach((x, k) => { if (on(x, a) && !on(x, b)) out.add(k); }); }); return [...out].sort((a, b) => a - b);
  }
  /** Leaves work q in the streets; nothing: leaves nothing. */
  function leave(c, q) { if (c.phase !== 'work') return 'Not now.'; if (q) { if (!c.build.includes(q.kind)) return 'Not on offer.'; const no = noWork(c, q); if (no) return no; c.lasting = c.lasting.concat(whole(c, Object.assign({}, q))); } c.builds--; if (q) c.build = c.build.filter(k => k !== q.kind); if (c.builds > 0 && c.build.length) { if (!c.build.includes('GRID')) c.grid = null; } else { c.builds = 0; c.build = []; c.grid = null; if (c.runs.length) c.phase = 'map'; else openRaid(c); } return ''; }
  /** Your works on the ground held: what stays when the rest is lost. */
  function standOn(c, held, open) { const g = G.groundOf(G.worldOf(c.seed), held, open); return c.lasting.filter(q => q.d !== undefined ? held.includes(q.d) : q.kind === 'GRID' ? q.all.some(n => g.corners[n] === YOURS) : q.n !== undefined ? g.corners[q.n] === YOURS : g.streets[q.e] === YOURS).map(q => { if (!q.all) return q; const l = q.all.filter(x => q.kind === 'GRID' ? g.corners[x] === YOURS : g.streets[Array.isArray(x) ? x[0] : x] === YOURS); return l.length === q.all.length ? q : Object.assign({}, q, { all: l }); }); }
  /** The works that go with the site they come for. */
  const goesWith = c => { const l = standOn(c, c.held.filter(d => d !== c.next), c.open).map(spotOfWork); return c.lasting.filter(q => !l.includes(spotOfWork(q))); };
  /** What a netrun changes on the map and in the crew; with power false not its upgrade. */
  function take(c, q, power) { const g = G.after(G.worldOf(c.seed), c.held, c.open, q.d); c.held = g.held; c.open = g.open; c.hard = q.hard; c.base = q.base; c.start = q.start; if (q.recruit) { c.crew = c.crew.concat(q.recruit); c.signs++; } if (power !== false && q.power) c.power = c.power.concat(q.power); }
  /** The way the first units would take in the raid after netrun i: {way: corners, streets: both in city numbers, own: how many blocks of it are yours, start: the corp district they come from}. Read from the very raid that would follow. work: also with this one built. */
  function preview(c, i, work) { const z = Object.assign({}, c, work ? { lasting: c.lasting.concat(whole(c, work)) } : {}); take(z, c.runs[i], false); return Object.assign(wayOf(raidOf(z)), { start: c.runs[i].start }); }
  function wayOf(s) { const m = mapOf(s), ns = route(s, { kind: 'TROOPER', n: m.entry, door: m.entry }), es = ns.slice(1).map((n, i) => m.adj[ns[i]].find(l => l.to === n).e); return { way: ns.map(n => m.nodes[n].city), streets: es.map(e => m.edges[e].city), own: ns.filter(n => m.zone[n] === YOURS).length - 1 }; }
  /** How many blocks you hold, your HQ's included. */
  const blocksHeld = c => { const w = G.worldOf(c.seed); return [w.home].concat(c.held).reduce((n, d) => n + w.districts[d].size, 0); }, siteKind = (c, d) => G.worldOf(c.seed).districts[d].kind;
  /**
   * Takes the finished raid into the campaign. The site is lost with everything that stands there, your works too, and with it what it brought; burned clean, its blocks are contested ground (the DMZ), otherwise the corp's. What stands on ground you keep is there next time.
   * What is left decides the rest, by the steps on the evidence bar (fate). Health 0 ends the campaign; so does living through Heat 100: then one netrun is left to win it.
   */
  function closeRaid(c) {
    const s = c.s, f = s && s.result; if (c.phase !== 'raid' || !s || s.phase !== 'done') return 'Not now.'; const m = mapOf(s), t = s.streets.target; c.hq = Math.max(0, c.hq - f.cost); if (c.hq > 0) c.hq = Math.min(LEVERS.HQ, c.hq + f.back); c.held = c.held.filter(d => d !== t); c.hit = c.hit.concat(t); if (f.clean) c.open = c.open.concat(t);
    const g = groundNow(c), here = k => m.edges.some(e => e.city === k), at = k => m.nodes.some(n => n.city === k), had = c.lasting; c.lasting = standOn(c, c.held, c.open);
    c.standing = { blocks: c.standing.blocks.filter(e => !here(e)).concat(s.blocks.filter(e => !m.steel.has(e)).map(e => m.edges[e].city)).filter(e => g.streets[e] === YOURS), traps: c.standing.traps.filter(q => !at(q.n)).concat(s.traps.filter(q => !q.sprung).map(q => Object.assign({ n: m.nodes[q.n].city, kind: q.kind }, q.twin ? { twin: true } : {}))).filter(q => g.corners[q.n] === YOURS), since: {} };
    // since: the raid each piece was placed in
    const old = s.old.since; c.standing.blocks.forEach(e => { c.standing.since['e' + e] = old['e' + e] === undefined ? c.raid : old['e' + e]; }); c.standing.traps.forEach(q => { c.standing.since['n' + q.n] = old['n' + q.n] === undefined ? c.raid : old['n' + q.n]; });
    // drop takes the newest rank; at rank I that is the upgrade itself
    const lost = f.drop ? c.power[c.power.length - 1] : null, lostRank = lost ? rankIn(c.power, lost) : 0; if (lost) c.power = c.power.slice(0, -1); if (f.gone) c.crew = c.crew.filter(q => q.sign !== s.who);
    c.results.push(Object.assign({ raid: c.raid, heat: LEVERS.HEAT[c.raid], hard: s.hard, steps: s.steps, who: s.who, kind: s.skill, took: lost, tookRank: lostRank, site: t, brought: siteKind(c, t), held: blocksHeld(c), works: had.length - c.lasting.length }, f)); c.gone = s.gone.slice(); c.raid++; c.gains = f.up; c.worksPaid = f.leaves || 1; c.base = null; c.runs = [];
    if (c.raid >= LEVERS.RAIDS || c.hq <= 0) { c.gains = 0; c.phase = 'end'; c.won = c.hq > 0; return ''; } c.next = targetOf(c); offerRuns(c); if (c.gains > 0) { offerPicks(c); if (c.offer.length) { c.phase = 'gain'; return ''; } } toWork(c); return '';
  }
  /** After what the raid paid in upgrades: what each netrun pays is drawn, and you leave something in the streets, once or, after a HARD raid with nothing left, twice. With no district left that fits a netrun the raid simply comes after that. */
  function toWork(c) { c.offer = []; c.gains = 0; payRuns(c); c.builds = c.worksPaid || 1; c.phase = 'work'; offerWorks(c); }
  /** Whether taking upgrade k asks which one to give up: a new one with MAX_PICKS in hand. */
  const mustDrop = (c, k) => !c.power.includes(k) && distinct(c.power).length >= LEVERS.MAX_PICKS;
  /** Adds an upgrade, or a rank to one you have; a new one with MAX_PICKS in hand replaces drop and all its ranks. Returns why not, or ''. */
  function gain(c, k, drop) { if (rankIn(c.power, k) >= LEVERS.RANKS) return 'It is at rank III already.'; if (mustDrop(c, k)) { if (!c.power.includes(drop)) return 'You carry ' + LEVERS.MAX_PICKS + '. Choose the one it replaces.'; c.power = c.power.filter(x => x !== drop); } c.power = c.power.concat(k); return ''; }
  /** Takes upgrade k, paid by a raid. No k: keep what you have. */
  function pick(c, k, drop) { if (c.phase !== 'gain') return 'Not now.'; if (k) { if (!c.offer.includes(k)) return 'Not on offer.'; const no = gain(c, k, drop); if (no) return no; } c.gains--; if (c.gains > 0) offerPicks(c); if (c.gains < 1 || !c.offer.length) { if (c.raid) toWork(c); else { c.gains = 0; openRaid(c); } } return ''; }
  /** Takes netrun i of the three: its blocks and its upgrade or recruit are yours, and the raid it drew begins. drop: the upgrade that makes room; 'none' leaves the new one. */
  function run(c, i, drop) {
    if (c.phase !== 'map') return 'Not now.'; const q = c.runs[i]; if (!q) return 'Not on offer.'; if (q.power && drop !== 'none') { const no = gain(c, q.power, drop); if (no) return no; } take(c, q, false);
    Object.assign(c.results[c.results.length - 1] || {}, { won: q.d, heldThen: blocksHeld(c) }); openRaid(c); return '';
  }
  return {
    G, YOURS, DMZ, CORP, LEVERS, KINDS, COMBO, COMBOS, STATE, STATES, EFFECT, EFFECTS, holdOf, backOf, burns, victims, TRAP, UNIT, SPECIAL, CARDS, CLASS, CLASSES, SIGNS, SITE, SITES, POWER, POWERS, WORTH, WORK, WORKS, CITY, HOUSES, LOTS, crewOf, kindsOf, packs, useful, drawColumn, readMap, build, mapOf, roundOf, area, sitesOf, siteKind,
    newRaid, guard, live, known, onMap, unitName, names, has, trapLen, trapSay, bridgeLen, cls, spotOf, field, route, planner, hears, eta, arrivals, slowArrivals, copy, advance, evidence, costOf, fate, zones, bandsOf, bandOf, ahead, walkFrom, room, noBlock, noNewBlock, noneLeft, canBlock, noTrap, gifted, canSet, trapsAt, block, trap, twin, wire, wired, rank, rankIn, distinct, atRank, ROMAN, cardOf, nextRank, mustDrop, canGet, gateAt, noGate, gate, rewire, lasts, undo, start, settle, drives, drive, apart, canAgain, sprungAt, rearm,
    ready, spent, seals, openers, inYard, crushed, under, strides, reach, gateLike, affected, named, caught, catchAt, why, spring, fire, burnTime, comboSay, partners, silenced, comesBack, driveFar, choice, mayStay, stayBurns, stay, roomOn, burnNow, boat, sacrifice, front, step, watch, heldBack, nearSite, door, news, tell, halt, contact, missed, inHand, handBlock, handTrap, bestStreet, lesson, total, burned, steps, blocksOf, times,
    newCampaign, offerPicks, offerRuns, payRuns, toWork, noWork, whole, gridSpot, losesWay, leave, goesWith, standOn, groundNow, preview, wayOf, closeRaid, raidOf, pick, run, blocksHeld, raidSeed
  };
});
