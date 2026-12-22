// Mock S, Slow Burn (version 7): the rules. Pure and seeded: same seed and moves = same raid. The page, the bots and the tests all use this file.
// The corp's column pushes through the DMZ into your ground to one of your sites. ground.js says who holds which blocks, what each site is, and which streets a raid plays on.
(function (root, make) { if (typeof module === 'object' && module.exports) module.exports = make(require('./ground.js')); else root.SlowBurn = make(root.SlowGround); })(typeof self !== 'undefined' ? self : this, function (G) {
  'use strict';
  const { CITY, HOUSES, LOTS, FAR, YOURS, DMZ, CORP, links, far, rng, deal } = G;
  const LEVERS = Object.assign(G.LEVERS, {
    // what a raid is made of; CLOCK: the most steps before the next group comes, from START and from the second group on
    EVIDENCE: [26, 35, 47, 53], HARD_EVIDENCE: [0, 1, 2, 0], PER_CORP: 2, TROOPERS: [3, 4, 4, 4], LATE: [[1, 2], [1, 2], [1, 2], [1, 2]], RAIDS: 4, CLOCK: [10, 10],
    // what it costs: the Heat of each raid, the health a failed one takes, the share burned at each step, and the share of the loss below and in each of them; CLEAN_BACK: what a HARD raid with nothing left gives back
    HEAT: [25, 50, 75, 100], FULL: [10, 30, 60, 100], BANDS: [0.66, 0.75, 0.83, 0.92], PART: [1, 0.75, 0.5, 0.25, 0.1, 0], CLEAN_BACK: 5, STAY: 0.08,
    HQ: 100, MAX_PICKS: 4, FIRST_PICKS: 1, ROADBLOCKS: 2, HOLD: 3, CREW: 3, CREW_MAX: 4, RECRUIT: 0.5, HOLDER_BLOCKS: 1, OUTSIDE: 2, SCAVENGE: 1, DRIVES: 1, DRIVE_FAR: 4, JUMP_PICKS: 3, JUMP_WORKS: 2, LESSON: [4, 2], LESSON_TRIES: 16,
    // units and traps; BIG_CATCH: so many caught by hand and the trap stays set for one more use
    SMASH: 2, CUT: 3, COMMAND: 3, BRIDGE: 2, GAP: [0, 1, 2], AHEAD: 2, TWICE: 2, LEN: { JAM: 2, FOAM: 3, ORDERS: 3, FIRE: 3, DARK: 3 }, REACHES: { JAM: 0, FOAM: 1, ORDERS: 0, FIRE: 0, DARK: 2 }, CARD_HOLD: 3, CARD_BACK: 3, CARD_FAST: 5, BIG_CATCH: 4,
    // what RUN stops for
    WORTH_A_STOP: 3, BUNCH: 2, CROWDED: 3, LONG_HOLD: 2, LONG_SPAN: 3,
    // upgrades
    NIGHT_REACH: 6, NIGHT_LEN: 6, NIGHT_EVERY: 4, DOOR: 5, DOOR_BACK: 4, PASS: 1, STICKY: 1, BONFIRE: 1, LOOSE: 3, LOOSE_LESS: 1, MINUTE: 2, MINUTE_MORE: 1,
    // sites, two of a kind at most, each a round: roadblocks, thrown stalls, containers and streets with a crane, evidence a boat takes, traps made ready, traps for the DMZ
    SITE_MOST: 2, GARAGE: 1, PARKED: 2, MARKET: 1, THROWN: 3, FREIGHT: 2, CRANES: 3, BOAT: 2, POWER: 2, RADIO: 2,
    // lasting works: how many kinds you choose from; BURN ROOM: so many steps with a unit so near the site burn one more
    WORK_OFFERS: 3, ONE_RUN: 4, ROOM: 3, ROOM_NEAR: 3,
    // traps that spring by themselves
    COOL: 5, AUTO_FEWER: 0
  });
  const KINDS = ['JAM', 'FOAM', 'ORDERS', 'FIRE', 'DARK'], ORDER = ['FIRE', 'JAM', 'FOAM', 'DARK', 'ORDERS'];
  const steps = n => n + (n === 1 ? ' step' : ' steps'), blocksOf = n => n + (n === 1 ? ' block' : ' blocks'), times = n => n === 1 ? 'once' : n === 2 ? 'twice' : n + ' times';
  /** What each trap does: t = how long or how far; has(k): whether you carry upgrade k, which may change the rule. */
  const TRAP = {
    JAM: { name: 'JAM', say: (t, has) => has('DOOR') ? 'For ' + steps(t) + ' whoever walks into its corner is turned back ' + blocksOf(LEVERS.DOOR_BACK) + '. Holds nobody.' : 'Holds everyone on its corner for ' + steps(t) + ' and lets nobody in.' },
    FOAM: { name: 'FOAM', say: t => 'Holds everyone on its corner and the corners beside it for ' + steps(t) + '.' },
    ORDERS: { name: 'FALSE ORDERS', say: (t, has) => 'Everyone on its corner walks back ' + blocksOf(t) + (has('PASS') ? ' and takes along whoever they meet.' : '.') },
    FIRE: { name: 'CAR FIRE', say: (t, has) => 'Shuts its corner' + (has('BONFIRE') ? ' and the corners beside it' : '') + ' for ' + steps(t) + '. Spring it before they get there.' },
    DARK: { name: 'BLACKOUT', say: (t, has) => has('NIGHT') ? blocksOf(LEVERS.NIGHT_REACH) + ' round for ' + steps(t) + ': they lose every fourth step, nobody hears the commander, and the scout finds nothing.' : 'Two blocks round: half speed for ' + steps(t) + ', and the scout finds nothing.' }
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
    REWIRE: { name: 'REWIRE', say: () => 'every trap and bridge you used is ready again' }, KILL: { name: 'KILL SWITCH', say: () => 'the unit in front is out for good' }
  };
  /** The four classes of netrunner. brings: the traps each adds to the raid; blocks: roadblocks, once; copies: more of a kind the others bring. hold: what one can do while holding the site. */
  const CLASS = {
    SAPPER: { name: 'SAPPER', brings: ['FOAM', 'FIRE'], blocks: 1, hold: () => 'One more roadblock each round.' },
    GUNNER: { name: 'GUNNER', brings: ['JAM', 'JAM'], blocks: 0, hold: () => 'Moves a roadblock ' + times(LEVERS.DRIVES) + ' a round while they walk, ' + LEVERS.DRIVE_FAR + ' blocks at most.' },
    HACKER: { name: 'HACKER', brings: ['ORDERS', 'DARK'], blocks: 0, hold: () => 'One more FALSE ORDERS, and ' + (LEVERS.SCAVENGE === 1 ? 'one more piece' : LEVERS.SCAVENGE + ' more pieces') + ' in the DMZ.' },
    FIXER: { name: 'FIXER', brings: [], copies: 1, blocks: 0, hold: () => 'Once a round, a sprung trap is ready again.' }
  };
  const CLASSES = Object.keys(CLASS), SIGNS = ['MOTH', 'KITE', 'ASH', 'RELAY', 'CINDER', 'VOLT', 'HEX', 'ROOK', 'FLINT', 'NULL', 'WIRE', 'SALT', 'LATCH', 'FUSE', 'DRIFT', 'ONYX'];
  /** A roster from classes, for tests and bots. */
  const crewOf = list => list.map((k, i) => ({ sign: SIGNS[i], kind: k })), ONE_EACH = crewOf(CLASSES);
  /** The kinds of trap a roster brings, whatever the raid. */
  const kindsOf = crew => KINDS.filter(k => crew.some(q => CLASS[q.kind].brings.includes(k)));
  /** What everybody brings to one raid: [{sign, kind, traps, blocks}]. A FIXER copies a kind the others bring, by the seed. */
  function packs(crew, seed) { const r = rng(seed * 37 + 11), have = kindsOf(crew); return crew.map(q => ({ sign: q.sign, kind: q.kind, traps: CLASS[q.kind].brings.concat(deal(have.length ? have.concat(have) : ['JAM', 'JAM'], CLASS[q.kind].copies || 0, r)), blocks: CLASS[q.kind].blocks })); }
  /** What each kind of site brings to every raid while you hold it, whatever the streets; n: how many you hold, SITE_MOST at most. mark: its sign on the map. */
  const SITE = {
    FREIGHT: { name: 'FREIGHT YARD', mark: 'F', say: n => n * LEVERS.FREIGHT + ' more container' + (n * LEVERS.FREIGHT > 1 ? 's' : '') + ' each round, and a crane over ' + LEVERS.CRANES + ' streets on their way.' },
    HARBOR: { name: 'HARBOR', mark: 'H', say: n => 'A boat takes ' + n * LEVERS.BOAT + ' evidence away each time a new group comes. Bridges can be raised every round.' },
    MARKET: { name: 'MARKET', mark: 'M', say: n => (n * LEVERS.MARKET > 1 ? n * LEVERS.MARKET + ' free roadblocks' : 'A free roadblock') + ' each round, thrown up right at them while they walk. Whoever stands beside it is held ' + steps(LEVERS.THROWN) + '.' },
    POWER: { name: 'POWER STATION', mark: 'P', say: n => times(n * LEVERS.POWER).replace(/^./, x => x.toUpperCase()) + ' a round, a sprung trap is ready again.' },
    GARAGE: { name: 'GARAGE', mark: 'G', say: n => n * LEVERS.GARAGE + ' more roadblock' + (n * LEVERS.GARAGE > 1 ? 's' : '') + ' each round, ' + n * LEVERS.GARAGE + ' may move while they walk, and a truck needs ' + steps(n * LEVERS.PARKED) + ' longer for any.' },
    RADIO: { name: 'RADIO MAST', mark: 'R', say: n => n * LEVERS.RADIO + ' more trap' + (n * LEVERS.RADIO > 1 ? 's' : '') + ' each round for the DMZ. Traps there never count.' }
  };
  const SITES = Object.keys(SITE);
  /** Upgrades: two for each class, offered only while that class is in your crew. Each changes a rule, and the two of a class work together. */
  const POWER = {
    STICKY: { name: 'STICKY', cls: 'SAPPER', say: () => 'Held units also hold whoever walks into them. FOAM holds ' + LEVERS.STICKY + ' step less.' },
    BONFIRE: { name: 'BONFIRE', cls: 'SAPPER', say: () => 'CAR FIRE shuts the corners beside it too.' },
    LOOSE: { name: 'LOOSE BARRICADES', cls: 'GUNNER', say: () => 'Move a roadblock ' + times(LEVERS.LOOSE) + ' a round while they walk, ' + LEVERS.DRIVE_FAR + ' blocks at most. You get ' + LEVERS.LOOSE_LESS + ' fewer each round.' },
    DOOR: { name: 'REVOLVING DOOR', cls: 'GUNNER', say: () => 'JAM holds nobody. For ' + steps(LEVERS.DOOR) + ' it turns back whoever walks in, ' + blocksOf(LEVERS.DOOR_BACK) + '.' },
    PASS: { name: 'PASS IT ON', cls: 'HACKER', say: () => 'Units sent back take along everyone they meet. FALSE ORDERS send them ' + LEVERS.PASS + ' block less.' },
    NIGHT: { name: 'LONG NIGHT', cls: 'HACKER', say: () => 'BLACKOUT reaches ' + LEVERS.NIGHT_REACH + ' blocks for ' + steps(LEVERS.NIGHT_LEN) + ' and drowns out the commander. They lose only every fourth step.' },
    DOUBLE: { name: 'DOUBLE UP', cls: 'FIXER', say: () => 'Two different traps may stand on one corner. They spring together.' },
    MINUTE: { name: 'LAST MINUTE', cls: 'FIXER', say: () => 'Any number of held pieces while they walk, and ' + LEVERS.MINUTE_MORE + ' more roadblock each round. Planning allows only ' + LEVERS.MINUTE + '.' }
  };
  // by what each saves alone (node bal.js upgrades): the hard raid's netrun carries the better one
  const WORTH = ['LOOSE', 'DOUBLE', 'MINUTE', 'STICKY', 'BONFIRE', 'PASS', 'NIGHT', 'DOOR'];
  /** Lasting works: what you leave in the streets between raids. on: what you click. */
  const WORK = {
    DEAD: { name: 'DEAD END', on: 'street', say: () => 'A street inside your ground and the nearest one beside it are walled up for good, for trucks too.' },
    STEEL: { name: 'STEEL GATE', on: 'street', say: () => 'A street over your border and the one nearest to it stay shut. Only a truck gets it open, in ' + steps(LEVERS.STEEL) + ', every raid anew.' },
    ONEWAY: { name: 'ONE WAY', on: 'street', say: () => 'Up to ' + LEVERS.ONE_RUN + ' streets in a row can no longer be walked in the direction away from the end you click.' },
    RUBBLE: { name: 'RUBBLE', on: 'corner', say: () => 'Every street at a corner takes everybody ' + steps(LEVERS.RUBBLE) + ' longer.' },
    RIGGED: { name: 'RIGGED CORNER', on: 'corner', say: () => 'A trap of your choice stands there anew at the start of every round, good for two uses, in every raid.' },
    ROOM: { name: 'BURN ROOM', on: 'site', say: () => 'While you hold that site, every raid burns 1 more in each of the last ' + steps(LEVERS.ROOM) + ' before they are in.' }
  };
  const WORKS = Object.keys(WORK);
  const POWERS = Object.keys(POWER);
  /** Whether an upgrade belongs to a class of this roster. */
  const useful = (k, crew) => crew.some(q => q.kind === POWER[k].cls);

  /** Who comes, in marching order, with the round each joins in: by raid, kind of raid and seed only, never by what you bring. A HARD raid is the normal one with one special more. */
  function drawColumn(seed, raid, hard) {
    const r = rng(seed * 61 + raid * 17 + 5), list = [], two = deal(['TRUCK', 'BIKE'], 2, r), late = LEVERS.LATE[raid]; if (raid === 0) list.push([two[0], 1]); if (raid === 1) list.push([two[0], 0], [two[1], 1 + Math.floor(r() * 2)]);
    if (raid >= 2) { deal(SPECIAL, 3, r).forEach((k, i) => list.push([k, raid === 2 ? i : Math.max(0, i - 1)])); if (raid === 3) list.push([deal(SPECIAL, 1, r)[0], 2]); } if (hard) list.push([raid === 1 ? 'COMMANDER' : deal(['TRUCK', 'BIKE'], 1, rng(seed * 67 + 9))[0], 1]);
    const of = k => list.filter(x => x[0] === k), foot = Array.from({ length: LEVERS.TROOPERS[raid] }, () => ['TROOPER', 0]), group = k => Array.from({ length: late[k - 1] }, () => ['TROOPER', k]);
    return [['SCOUT', 0]].concat(foot.slice(0, 1), of('TRUCK'), foot.slice(1, 2), of('COMMANDER'), foot.slice(2), group(1), group(2), of('BIKE'));
  }

  // ---- the streets round one raid ----
  /** The part of the city this raid plays on, with its own corner numbers: what fits the screen round the way, SLACK extra blocks at most. zone and lane: whose each corner and street is. */
  function readMap(d) {
    const W = G.worksOf(d.lasting), shut = new Set(d.works), g = G.groundOf(G.worldOf(d.world), d.held, d.open), old = d.corners, ix = new Map(old.map((n, i) => [n, i])), nodes = old.map((n, i) => ({ i, id: 'C' + i, x: CITY.nodes[n][0], y: CITY.nodes[n][1], tunnel: -1, city: n })), edges = [];
    CITY.edges.forEach(e => { if (ix.has(e.a) && ix.has(e.b)) edges.push({ i: edges.length, a: ix.get(e.a), b: ix.get(e.b), kind: W.dead.has(e.i) ? 'dead' : shut.has(e.i) ? 'works' : e.kind, mark: e.mark, via: e.via, city: e.i }); }); const of = new Map(edges.map(e => [e.city, e.i])), list = l => [...l].filter(e => of.has(e)).map(e => of.get(e)).sort((a, b) => a - b), entry = ix.get(d.from), one = new Map(); W.one.forEach((n, e) => { if (of.has(e)) one.set(of.get(e), ix.get(n)); });
    return build(nodes, edges, { entry, exit: ix.get(d.site), lead: [entry], joins: d.joins.map(n => ix.get(n)), lines: d.lines, way: d.way, house: d.house, zone: old.map(n => g.corners[n]), lane: edges.map(e => g.streets[e.city]), gates: d.gates.map(e => of.get(e)).filter(e => e !== undefined), steel: new Set(list(W.steel)), slow: new Set(list(W.slow)), one, cranes: d.cranes || 0 });
  }
  /** Streets under a crane of the FREIGHT YARD: one for each round, in the middle of that part of the quickest way, none that would leave no way when shut. */
  function cranesOf(m, count) {
    const o = []; let n = m.entry, way = []; while (n !== m.exit) { const l = m.adj[n].find(q => m.rest[q.to] === m.rest[n] - 1); way.push(l.e); n = l.to; } const at = [m.way].concat(m.lines, 0), near = e => Math.min(m.rest[m.edges[e].a], m.rest[m.edges[e].b]), ok = e => m.lane[e] !== CORP && near(e) > 0 && !m.features.some(f => f.edges.includes(e)) && far(m.adj, m.exit, x => x === e || m.edges[x].kind === 'alley')[m.entry] < FAR;
    for (let k = 0; k < 3 && o.length < count; k++) { const l = way.filter(e => near(e) < at[k] && near(e) >= at[k + 1] && ok(e) && !o.includes(e)); if (l.length) o.push(l[Math.floor(l.length / 2)]); } return o;
  }
  /** Finishes a map from its corners and streets: tunnels, street features and the blocks to the site. The tests build small ones with it. */
  function build(nodes, edges, o) {
    const adj = links(nodes.length, edges), runs = kind => {
      const seen = new Set(), out = []; // connected runs of one kind of street: a tunnel
      edges.forEach(e0 => { if (e0.kind !== kind || seen.has(e0.i)) return; const es = [], ns = new Set(), todo = [e0]; seen.add(e0.i); while (todo.length) { const e = todo.pop(); es.push(e.i); [e.a, e.b].forEach(n => { ns.add(n); adj[n].forEach(l => { if (edges[l.e].kind === kind && !seen.has(l.e)) { seen.add(l.e); todo.push(edges[l.e]); } }); }); } out.push({ edges: es.sort((x, y) => x - y), nodes: [...ns].sort((x, y) => x - y) }); }); return out;
    };
    const tunnels = runs('tunnel'); tunnels.forEach((t, i) => t.nodes.forEach(n => { nodes[n].tunnel = i; })); const features = []; edges.forEach(e => { if (e.kind === 'bridge' || e.kind === 'overpass') features.push({ i: features.length, type: e.kind === 'bridge' ? 'BRIDGE' : 'OVERPASS', edges: [e.i] }); });
    const hops = new Map(), hop = n => { let h = hops.get(n); if (!h) { h = far(adj, n); hops.set(n, h); } return h; };
    const m = Object.assign({ nodes, edges, adj, tunnels, features, rest: far(adj, o.exit), memo: new Map(), hop, zone: nodes.map(() => YOURS), lane: edges.map(() => YOURS), gates: [], steel: new Set(), slow: new Set(), one: new Map() }, o); if (o.cranes) cranesOf(m, o.cranes).forEach(e => features.push({ i: features.length, type: 'OVERPASS', crane: true, edges: [e] })); m.odd = m.steel.size + m.slow.size + m.one.size > 0; return m;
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
   * crew: your roster; who: the one who holds the site, when that is settled; standing: what still stands from earlier raids, in city numbers; hq: what your HQ has left; auto: traps spring by themselves;
   * sites: {kind: how many}, else counted from the ground you hold. It opens with who holds the site. No cards in the first raid.
   */
  function newRaid(seed, opts) {
    const o = Object.assign({ raid: 0, hard: false, power: [], gone: [], world: Math.floor(seed / 10) || 1, crew: ONE_EACH, open: [], lasting: [], standing: { blocks: [], traps: [] }, hq: LEVERS.HQ, auto: false }, opts), r = rng(seed * 43 + 3), L = LEVERS, world = G.worldOf(o.world), held = o.held || world.start, target = o.target === undefined ? G.drawSite(world, held, seed) : o.target;
    const sites = o.sites || sitesOf(world, held), streets = G.drawStreets(world, held, o.open, o.base || G.drawBase(world, held, o.open, seed, target, { lasting: o.lasting }), o.lasting); if (!streets) throw new Error('nobody gets through: seed ' + seed); streets.cranes = sites.FREIGHT ? L.CRANES : 0;
    const s = {
      seed, raid: o.raid, hard: !!o.hard, auto: !!o.auto, hq: o.hq, power: o.power.slice(), sites, streets, crew: o.crew.slice(), packs: packs(o.crew, seed), who: null, skill: null,
      round: 0, phase: 'crew', ev: 0, start: 0, steps: 0, t: 0, due: [L.CLOCK[0], FAR], marks: [], units: [], blocks: [], traps: [], stock: { blocks: 0, traps: 0 }, kit: {}, placed: { blocks: [], traps: [] }, outside: 0, live: { block: false, trap: false },
      used: [], shut: [], drops: 1, dropped: 0, rooms: 0, closedN: {}, closedE: {}, dark: [], doors: [], fired: [], wave: 0, rearmed: false, again: 0, moved: 0, radio: 0, market: 0, thrown: [], cards: [], gone: o.gone.slice(), sacrificed: false, fast: 0, seen: {}, ghost: false, safe: false, result: null, undo: [], acts: []
    };
    if (o.raid) s.cards = deal(Object.keys(CARDS).filter(k => !s.gone.includes(k)), 3, r); const count = {}, col = drawColumn(seed, o.raid, o.hard), m = mapOf(s), lead = m.lead, q = rng(seed * 31 + 1); let g = 0, first = true;
    col.forEach((c, i) => {
      count[c[0]] = (count[c[0]] || 0) + 1; const u = { id: i, kind: c[0], no: col.filter(x => x[0] === c[0]).length > 1 ? count[c[0]] : 0, from: c[1], door: c[1] ? m.joins[c[1] - 1] : m.entry, out: false, n: -1, wait: 0, hold: 0, back: 0, turn: 0, wave: 0, trail: null, smash: null, cut: 0, over: -1, span: 0 };
      if (!c[1]) { if (!first) g += L.GAP[Math.floor(q() * L.GAP.length)]; first = false; const at = lead.length - 1 - g; if (at >= 0) { u.n = lead[at]; for (let k = 0; k <= at; k++) u.trail = { n: lead[k], p: u.trail }; } else u.wait = -at; } s.units.push(u);
    });
    s.ev = s.start = evidence(s); KINDS.forEach(k => { s.kit[k] = 0; }); s.packs.forEach(p => { p.traps.slice(0, s.auto && p.traps.length > 1 ? p.traps.length - L.AUTO_FEWER : undefined).forEach(k => { s.kit[k]++; s.stock.traps++; }); s.stock.blocks += p.blocks; });
    // your lasting works: gates of steel, corners that are rigged every raid, burn rooms
    s.rooms = L.ROOM * o.lasting.filter(q => q.kind === 'ROOM' && held.includes(q.d)).length; s.blocks = [...m.steel]; s.rig = o.lasting.filter(q => q.kind === 'RIGGED').map(x => ({ n: m.nodes.findIndex(y => y.city === x.n), kind: x.trap })).filter(x => x.n >= 0 && x.n !== m.exit && m.zone[x.n] === YOURS); rigUp(s);
    // what stands from earlier raids, as long as it leaves them a way through
    o.standing.blocks.forEach(e => { const k = m.edges.findIndex(x => x.city === e); if (k >= 0 && !noBlock(s, k)) s.blocks = s.blocks.concat(k).sort((a, b) => a - b); }); o.standing.traps.forEach(x => { const n = m.nodes.findIndex(y => y.city === x.n); if (n >= 0 && n !== m.exit && ahead(s, n) && !s.traps.some(y => y.n === n && y.rigged)) s.traps = s.traps.concat({ n, kind: x.kind, found: false, cool: 0 }).sort(byCorner); });
    s.old = { blocks: s.blocks.slice(), traps: s.traps.map(t => t.n) }; supply(s); if (o.who) guard(s, o.who); else if (!s.crew.length) s.phase = 'plan'; /* nobody left to hold it */ return s;
  }
  /** The traps of your rigged corners stand there anew, wherever nothing stands and nobody has passed. */
  function rigUp(s) { s.rig.forEach(x => { if (ahead(s, x.n) && !s.traps.some(y => y.n === x.n)) s.traps = s.traps.concat({ n: x.n, kind: x.kind, found: false, cool: 0, rigged: true }).sort(byCorner); }); }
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
    if (s.round) rigUp(s);
    const L = LEVERS, S = s.sites, had = s.stock.blocks, extra = (has(s, 'MINUTE') ? L.MINUTE_MORE : 0) + L.GARAGE * (S.GARAGE || 0); s.stock = { blocks: Math.max(had, Math.min(L.HOLD + extra, had + L.ROADBLOCKS + extra - (has(s, 'LOOSE') ? L.LOOSE_LESS : 0) + (has(s, 'SAPPER') ? L.HOLDER_BLOCKS : 0))), traps: s.stock.traps };
    s.drops += L.FREIGHT * (S.FREIGHT || 0); s.again = L.POWER * (S.POWER || 0); s.radio += L.RADIO * (S.RADIO || 0); s.market = L.MARKET * (S.MARKET || 0); if (S.HARBOR) s.used = s.used.filter(f => mapOf(s).features[f].type !== 'BRIDGE');
    Object.assign(s, { placed: { blocks: [], traps: [] }, rearmed: false, moved: 0, live: { block: false, trap: false }, undo: [] });
  }
  /** How long (or how far back) a trap works, with your upgrades. */
  function trapLen(s, k) { const L = LEVERS, p = q => s.power.includes(q); return (k === 'JAM' && p('DOOR') ? L.DOOR : k === 'FOAM' && p('STICKY') ? L.LEN.FOAM - L.STICKY : k === 'ORDERS' && p('PASS') ? L.LEN.ORDERS - L.PASS : k === 'DARK' && p('NIGHT') ? L.NIGHT_LEN : L.LEN[k]); }
  const trapSay = (s, k) => TRAP[k].say(trapLen(s, k), q => s.power.includes(q));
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
  const inDark = (s, n) => s.dark.some(z => z.area.includes(n)), slowed = (s, n) => s.dark.some(z => z.age % z.every === 0 && z.area.includes(n));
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
      if (u.hold > 0) { const l = !!loose && loose.includes(u); if (l && u.hold > 1 && ev) ev.push({ type: 'loose', u: u.id }); u.hold = l ? 0 : u.hold - 1; continue; }
      const pace = speed(cls(u)), was = u.n;
      if (u.back > 0) { let tr = u.trail; for (let k = 0; k < pace && u.back > 0; k++) { u.back--; const at = tr.n, to = tr.p ? tr.p.n : -1; if (to >= 0 && !s.closedN[to] && m.adj[at].some(x => x.to === to && !sh.includes(x.e) && !s.closedE[x.e])) tr = tr.p; } go.push([u, tr, was, true]); continue; }
      if (u.smash) { const w = Object.assign({}, u.smash, { left: u.smash.left - 1 }); u.smash = w; if (w.left <= 0) through(u); continue; }
      if (u.cut > 0) { if (--u.cut === 0) { const q = s.traps.filter(x => x.n === u.n); if (q.length) { if (ev) ev.push({ type: 'gone', n: u.n, kinds: q.map(x => x.kind) }); s.traps = s.traps.filter(x => !q.includes(x)); } } continue; }
      let n = u.n, tr = null;
      for (let k = 0; k < pace && n !== m.exit; k++) { const l = P(u).next(n, k); if (!l) continue; if (bl.includes(l.e)) { u.smash = { e: l.e, left: smashLen(s, l.e) - 1 }; if (ev) ev.push({ type: 'smash', e: l.e, u: u.id }); if (!u.smash.left) through(u); break; } if (m.slow.has(l.e) && u.over !== l.e) { u.smash = { e: l.e, left: LEVERS.RUBBLE - 1, climb: true }; if (!u.smash.left) through(u); break; } u.over = -1; n = l.to; tr = { n, p: tr || u.trail }; }
      if (tr) go.push([u, tr, was, false]);
    }
    for (const g of go) { g[0].trail = g[1]; g[0].n = g[1].n; }
    // REVOLVING DOOR: whoever walked in is turned back
    if (s.doors.length) for (const g of go) if (!g[3] && s.doors.some(z => z.area.includes(g[0].n) && !z.area.includes(g[2]))) { if (turn(s, [g[0]], LEVERS.DOOR_BACK).length && ev) ev.push({ type: 'door', n: g[0].n, u: g[0].id }); }
    // STICKY: whoever walked into somebody held is held as long
    if (up('STICKY')) for (const g of go) if (!g[3] && !g[0].back) { let h = 0; for (const u of s.units) if (!u.out && u.n === g[0].n && u.hold > h && !go.some(q => q[0] === u)) h = u.hold; if (h) hold(s, g[0], h); }
    // PASS IT ON: whoever is sent back takes along those on its corner and those it met on the street
    if (up('PASS')) for (const g of go) if (g[3]) { const a = g[0], met = s.units.filter(u => u !== a && free(u) && u.wave !== a.wave && (u.n === a.n || go.some(q => q[0] === u && !q[3] && q[2] === a.n && u.n === g[2]))); if (met.length) { const l = turn(s, met, a.turn, a.wave); if (l.length && ev) ev.push({ type: 'along', u: a.id, us: l.map(u => u.id) }); } }
    const trips = []; for (const g of go) { const u = g[0]; if (g[3] || u.back || u.n === g[2] || inDark(s, u.n)) continue; const q = s.traps.filter(x => x.n === u.n && !x.cool); if (!q.length) continue; if (u.kind === 'SCOUT') { if (!q[0].found) { s.traps = s.traps.map(x => q.includes(x) ? Object.assign({}, x, { found: true }) : x); u.cut = LEVERS.CUT; if (ev) ev.push({ type: 'found', n: u.n, kinds: q.map(x => x.kind) }); } } else if (s.auto && !trips.includes(u.n)) trips.push(u.n); }
    // BLACKOUT hides a trap from the scout, not its wire from the rest: traps that spring by themselves still do
    if (s.auto) for (const g of go) { const u = g[0]; if (!g[3] && !u.back && u.n !== g[2] && u.kind !== 'SCOUT' && !trips.includes(u.n) && s.traps.some(x => x.n === u.n && !x.cool)) trips.push(u.n); }
    if (broken.length) { s.blocks = s.blocks.filter(x => !broken.includes(x)); if (ev) broken.forEach(e => ev.push({ type: 'smashed', e })); }
    if (anyIn(s.closedN)) s.closedN = tick(s.closedN); if (anyIn(s.closedE)) s.closedE = tick(s.closedE);
    if (s.dark.length) s.dark = s.dark.map(z => Object.assign({}, z, { age: z.age + 1 })).filter(z => z.age < z.len); if (s.doors.length) s.doors = s.doors.map(z => Object.assign({}, z, { len: z.len - 1 })).filter(z => z.len > 0);
    if (s.auto && s.traps.some(x => x.cool)) s.traps = s.traps.map(x => x.cool ? Object.assign({}, x, { cool: x.cool - 1 }) : x);
    for (const n of trips) { const kinds = s.traps.filter(x => x.n === n && !x.cool).map(x => x.kind), hit = spring(s, { trap: n }); if (ev) ev.push({ type: 'sprung', n, kinds, us: hit }); }
    // the next group comes when somebody crosses the line, or when its steps are up
    if (s.round < m.lines.length && (s.t >= s.due[s.round] || s.units.some(u => !u.out && u.n >= 0 && m.rest[u.n] <= m.lines[s.round]))) { s.round++; s.due = s.due.slice(); if (s.round < m.lines.length) s.due[s.round] = s.t + LEVERS.CLOCK[s.round]; let i = 0; s.units.forEach(u => { if (!u.out && u.from === s.round) u.wait = i++; }); } enter(s);
  }
  const tick = c => { const o = {}; for (const k in c) if (c[k] > 1) o[k] = c[k] - 1; return o; };
  /** A copy for looking ahead: nothing done to it touches the raid. Lists that are always replaced, never changed in place, are shared. */
  function copy(s) { const c = Object.assign({}, s); c.units = s.units.map(u => Object.assign({}, u)); ['stock', 'kit', 'seen'].forEach(k => { c[k] = Object.assign({}, s[k]); }); ['used', 'fired', 'gone', 'acts', 'marks'].forEach(k => { c[k] = s[k].slice(); }); c.live = Object.assign({}, s.live); c.placed = { blocks: s.placed.blocks, traps: s.placed.traps }; c.undo = []; return c; }
  /** With nobody held, turned, cutting or smashing, nothing shut and no trap about to spring by itself, the rest of the raid can be read off the streets: {id: steps}, or null when it cannot. */
  function calm(s) {
    if (anyIn(s.closedN) || anyIn(s.closedE) || s.dark.length || s.doors.length) return null; const m = mapOf(s), o = {}, walks = []; let later = false;
    for (const u of s.units) { if (u.out) continue; if (u.from > s.round) { later = true; continue; } if (u.hold || u.back || u.cut || u.smash || u.over >= 0 || u.n < 0 && u.from) return null; const w = walk(s, m, u, spotOf(s, u)); if (!w) return null; const t0 = u.n < 0 ? Math.max(1, u.wait) : 0; walks.push({ t0, cross: w.cross }); o[u.id] = t0 + w.time; }
    if (!later) return o; let last = 0, due = s.due[s.round];
    // when each round begins: somebody crosses its line, or its steps are up; one round a step
    for (let r = s.round; r < m.lines.length; r++) {
      let at = Math.max(1, due - s.t); for (const w of walks) { const t = w.t0 + Math.max(1, w.cross[r]); if (t < at) at = t; } if (at <= last) at = last + 1; last = at; due = s.t + at + (LEVERS.CLOCK[r + 1] || FAR); let i = 0;
      for (const u of s.units) { if (u.out || u.from !== r + 1) continue; const w = walk(s, m, u, u.door), t = at + i++; if (!w) return null; walks.push({ t0: t, cross: w.cross }); o[u.id] = t + w.time; }
    }
    return o;
  }
  /** One unit's undisturbed walk from corner n: {time, cross: steps until each round line}; null when it meets a roadblock to smash or a trap that springs by itself. RUBBLE and the scout's cutting are counted. */
  function walk(s, m, u, n) {
    const c = cls(u), F = field(s, c), v = speed(c), key = n + (v > 1 ? FAR * 100 : 0); let w = F.ways.get(key);
    if (!w) {
      const ns = [n], es = []; let smash = false; for (let x = n; x !== m.exit;) { const l = flatNext(m, F, x); if (!l) return null; if (s.blocks.includes(l.e)) smash = true; x = l.to; ns.push(x); es.push(l.e); } const end = es.length, pos = [0]; let i = 0, climb = 0, over = false;
      while (i < end) { if (climb > 0) { if (!--climb) over = true; } else for (let k = 0; k < v && i < end; k++) { if (m.slow.has(es[i]) && !over) { climb = LEVERS.RUBBLE - 1; if (!climb) over = true; break; } over = false; i++; } pos.push(i); } w = { ns, smash, time: pos.length - 1, cross: m.lines.map(q => pos.findIndex(k => m.rest[ns[k]] <= q)), pos }; F.ways.set(key, w);
    }
    if (w.smash || s.traps.length && s.auto && s.traps.some(q => w.ns.indexOf(q.n) > 0)) return null; if (u.kind !== 'SCOUT' || !s.traps.length) return w;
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
   * What happens if this much is left: {band, cost: health in percent; up: upgrades paid; back: health back; drop: upgrades lost; gone: the one who holds the site is lost}.
   * One number for the health and one thing more at most. The loss is the same in a NORMAL and a HARD raid. After the last raid there is no upgrade to win or lose.
   */
  function fate(s, left) {
    const band = bandOf(s, left), last = s.raid >= LEVERS.RAIDS - 1, up = band === 5 ? s.hard ? 2 : 1 : band === 4 && s.hard ? 1 : 0;
    return { band, cost: costOf(s.raid, band), up: last ? 0 : up, back: s.hard && band === 5 ? LEVERS.CLEAN_BACK : 0, drop: band === 1 && s.hard && !last && s.power.length ? 1 : 0, gone: band === 0 && s.hard && (!!s.who || s.crew.length > 0) };
  }
  /** The evidence bar, from nothing left to everything: [{from, to: how much is left, share: burned, cost, say: what else}], the first for all burned. */
  function zones(s) {
    const ups = n => '+' + n + (n === 1 ? ' UPGRADE' : ' UPGRADES'), most = [0].concat(bandsOf(s).reverse(), s.start);
    return [{ from: 0, to: 0, share: 1 }].concat(most.slice(1).map((to, i) => ({ from: most[i], to, share: i < 4 ? LEVERS.BANDS[3 - i] : 0 }))).map(z => { const f = fate(s, z.to); return Object.assign(z, { cost: f.cost, band: f.band, say: [f.up ? ups(f.up) : '', f.back ? '+' + f.back + '% HEALTH' : '', f.drop ? 'UPGRADE LOST' : '', f.gone ? (s.who || 'HOLDER') + ' LOST' : ''].filter(x => x).join(', ') }); });
  }
  const save = s => { s.undo.push({ blocks: s.blocks, traps: s.traps, stock: Object.assign({}, s.stock), kit: Object.assign({}, s.kit), placed: Object.assign({}, s.placed), outside: s.outside, radio: s.radio }); };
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
  /** Why a roadblock cannot stand on street e, whoever's ground it is, or ''. */
  function noBlock(s, e) {
    const q = mapOf(s).edges[e]; if (!q) return 'No such street.'; if (q.kind === 'works') return 'This street is closed: nobody gets through.'; if (q.kind === 'dead') return 'Your DEAD END: this street is gone.'; if (s.shut.includes(e)) return 'The container shuts this street.'; if (s.blocks.includes(e)) return mapOf(s).steel.has(e) ? 'Your STEEL GATE stands here.' : 'There is a roadblock here.'; { const w = walkFrom(s), d = Math.min(w[q.a], w[q.b]); if (d < (s.phase === 'run' && s.market > 0 ? 0 : LEVERS.AHEAD)) return late(d); }
    const was = s.blocks; s.blocks = was.concat(e).sort((a, b) => a - b); const u = sealed(s); s.blocks = was; return u ? u.kind === 'TRUCK' ? 'The truck would have no way through.' : 'That seals the map. They need one way through.' : '';
  }
  /** Why a new roadblock cannot go up on street e, whose ground it is counted in, or ''. */
  const noNewBlock = (s, e) => { const m = mapOf(s); return noBlock(s, e) || noGround(s, m.lane[e]); };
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
    if (s.blocks.includes(e)) { if (run || !s.placed.blocks.includes(e)) return 'This one stays where it is.'; save(s); s.blocks = s.blocks.filter(x => x !== e); s.placed.blocks = s.placed.blocks.filter(x => x !== e); s.stock.blocks++; if (out) s.outside--; return ''; }
    const no = canBlock(s, e); if (no) return no; const e0 = run && !s.ghost ? eta(s) : 0, stall = run && s.market > 0; if (stall) { s.thrown = s.thrown.concat(e); const q = mapOf(s).edges[e]; onMap(s).forEach(u => { if ((u.n === q.a || u.n === q.b) && !u.back) { u.hold = Math.max(u.hold, LEVERS.THROWN); u.span = Math.max(u.span, u.hold); } }); } else if (run) s.live.block = true; else save(s);
    s.blocks = s.blocks.concat(e).sort((a, b) => a - b); s.placed.blocks = s.placed.blocks.concat(e); if (stall) s.market--; else s.stock.blocks--; if (out) s.outside++;
    if (run && !s.ghost) { s.acts.push({ name: stall ? 'the MARKET' : 'a held ROADBLOCK', bought: eta(s) - e0, round: s.round, step: s.steps }); settle(s); } return '';
  }
  /** The traps on corner n; two of them only with DOUBLE UP. */
  const trapsAt = (s, n) => s.traps.filter(t => t.n === n);
  /** Why a new trap cannot go on corner n, whatever else stands there, or ''. */
  const noTrap = (s, n) => { const m = mapOf(s); return !m.nodes[n] ? 'No such corner.' : n === m.exit ? 'This is the site itself.' : !ahead(s, n) ? late(walkFrom(s)[n]) : noGround(s, m.zone[n], s.sites.RADIO); };
  /** Whether a trap of this kind on corner n would be one the RADIO MAST gives: in the DMZ, any kind your crew brings. */
  const gifted = (s, n, kind) => s.radio > 0 && mapOf(s).zone[n] === DMZ && (s.kit[kind] > 0 || kindsOf(s.crew).includes(kind)), canSet = (s, n, kind) => s.kit[kind] > 0 || gifted(s, n, kind);
  /** Whether a trap of this kind may share corner n with the one that stands there. */
  const pairs = (s, n, kind) => { const l = trapsAt(s, n); return s.power.includes('DOUBLE') && l.length === 1 && l[0].kind !== kind && canSet(s, n, kind); };
  /** A trap of this kind on corner n: while you plan, or once a round one you held back. Again on a new one: take it back (planning only). */
  function trap(s, n, kind) {
    const run = s.phase === 'run', m = mapOf(s); if (s.phase !== 'plan' && !run) return 'Not now.'; const here = trapsAt(s, n), out = m.zone[n] !== YOURS;
    if (here.length && !pairs(s, n, kind)) {
      const old = here.find(t => t.kind === kind) || here.find(t => t.kind === (s.placed.traps.filter(q => q.n === n).pop() || {}).kind) || here[0], i = s.placed.traps.findIndex(x => x.n === n && x.kind === old.kind); if (run || i < 0) return 'This one stays where it is.'; save(s); if (!old.free) { s.kit[old.kind]++; s.stock.traps++; } s.traps = s.traps.filter(t => t !== old);
      if (old.free) s.radio++; else if (out && !s.sites.RADIO) s.outside--; s.placed.traps = s.placed.traps.filter((_, j) => j !== i); return '';
    }
    if (run && s.live.trap && !late1(s)) return LIVE; const free = gifted(s, n, kind);
    if (s.stock.traps < 1 && !free) return run ? 'You held no trap back.' : 'No trap left to set. Click a new one to take it back.'; const no = noTrap(s, n); if (no) return no; if (!canSet(s, n, kind)) return TRAP[kind] ? 'No ' + TRAP[kind].name + ' left.' : 'Pick a trap first.'; if (run) s.live.trap = true; else save(s);
    s.traps = s.traps.concat(Object.assign({ n, kind, found: false, cool: 0 }, free ? { free: true } : {})).sort(byCorner); s.placed.traps = s.placed.traps.concat({ n, kind }); if (free) s.radio--; else { s.kit[kind]--; s.stock.traps--; if (out && !s.sites.RADIO) s.outside++; } return '';
  }
  /** They walk again. Notes what the best roadblock of this planning buys, for the report at the end. */
  function start(s) {
    if (s.phase !== 'plan') return 'Not now.'; if (!s.ghost && s.placed.blocks.length) { const v = eta(s), was = s.blocks, l = s.placed.blocks.map(e => { s.blocks = was.filter(x => x !== e); return v - eta(s); }); s.blocks = was; s.acts.push({ name: 'a ROADBLOCK', bought: Math.max(...l), round: s.round, step: s.steps }); }
    s.phase = 'run'; s.undo = []; settle(s); return '';
  }
  /** Steps until all is burned, if nothing changes. */
  const burnTime = s => Math.max(Math.ceil(s.ev / 2), s.ev - s.fast);
  /** They are too late: nobody can be there in time any more even if nothing more is done. All burns, and the raid is over at once; the page shows them running in. */
  function settle(s) { if (s.ghost || s.phase !== 'run' || eta(s) < burnTime(s)) return false; s.safe = true; s.steps += burnTime(s); s.ev = 0; over(s); return true; }
  const drives = s => LEVERS.GARAGE * (s.sites.GARAGE || 0) + (has(s, 'GUNNER') ? LEVERS.DRIVES : 0) + (s.power.includes('LOOSE') ? LEVERS.LOOSE : 0);
  /** How many blocks street b is from street a: 1 when they meet. */
  const apart = (s, a, b) => { const m = mapOf(s), p = m.edges[a], q = m.edges[b], h = m.hop(p.a), k = m.hop(p.b); return 1 + Math.min(h[q.a], h[q.b], k[q.a], k[q.b]); };
  /** GUNNER or LOOSE BARRICADES: puts roadblock e on street to, while they walk; as far from them as any other. */
  function drive(s, e, to) {
    const most = drives(s); if (s.phase !== 'run' || !most) return 'Roadblocks stay put once they walk.'; if (s.moved >= most) return 'You have moved ' + most + ' this round.'; if (!s.blocks.includes(e)) return 'No roadblock here.'; if (mapOf(s).steel.has(e)) return 'The STEEL GATE stays where it is.'; if (s.blocks.includes(to)) return 'There is a roadblock here.'; if (!mapOf(s).edges[to]) return 'No such street.'; if (apart(s, e, to) > LEVERS.DRIVE_FAR) return 'Too far: a roadblock moves ' + LEVERS.DRIVE_FAR + ' blocks at most.';
    const was = s.blocks, out = mapOf(s).lane[e] !== YOURS && s.outside > 0 ? 1 : 0, e0 = s.ghost ? 0 : eta(s); s.blocks = was.filter(x => x !== e); s.outside -= out; const no = noNewBlock(s, to); if (no) { s.blocks = was; s.outside += out; return no; } s.blocks = s.blocks.concat(to).sort((a, b) => a - b); s.units.forEach(u => { if (u.smash && u.smash.e === e) u.smash = null; }); if (mapOf(s).lane[to] !== YOURS) s.outside++; s.moved++;
    if (!s.ghost) { s.acts.push({ name: 'a moved ROADBLOCK', bought: eta(s) - e0, round: s.round, step: s.steps }); settle(s); } return '';
  }
  /** Whether a sprung trap could be made ready again now, by the FIXER or the POWER STATION. */
  const canAgain = s => s.phase === 'run' && (has(s, 'FIXER') && !s.rearmed || s.again > 0);
  /** The corners with a sprung trap that could be made ready again. */
  const sprungAt = s => [...new Set(s.auto ? s.traps.filter(t => t.cool).map(t => t.n) : s.fired.map(t => t.n).filter(n => !s.traps.some(q => q.n === n)))].sort((a, b) => a - b);
  /** RUN may name the trap on corner n again. */
  const forget = (s, n) => Object.keys(s.seen).forEach(k => { if (new RegExp('^(in|last|shut|again|cut)' + n + '(/|$)').test(k)) delete s.seen[k]; });
  /** Makes the sprung trap on corner n ready again: the FIXER once a round, a POWER STATION as often as it gives each round. */
  function rearm(s, n) {
    if (!has(s, 'FIXER') && !s.sites.POWER) return 'This trap is sprung.'; if (!canAgain(s)) return s.phase === 'run' ? 'You have done that already.' : 'Not now.'; if (!sprungAt(s).includes(n)) return s.traps.some(t => t.n === n) ? 'It is ready already.' : 'Nothing sprung here.';
    if (s.auto) s.traps = s.traps.map(t => t.n === n ? Object.assign({}, t, { cool: 0 }) : t);
    else { const last = s.fired.filter(t => t.n === n).slice(-1)[0].at, l = s.fired.filter(t => t.n === n && t.at === last); s.traps = s.traps.concat(l.map(t => Object.assign({ n, kind: t.kind, found: false, cool: 0, again: true }, t.twice ? { twice: true } : {}))).sort(byCorner); s.fired = s.fired.filter(t => !l.includes(t)); }
    forget(s, n); if (has(s, 'FIXER') && !s.rearmed) s.rearmed = true; else s.again--; return '';
  }
  const spent = (s, f) => f.type === 'OVERPASS' ? s.dropped >= s.drops || s.shut.includes(f.edges[0]) : s.used.includes(f.i);
  /** Everything you can still spring: traps as {trap: corner}, street features as {feature: number}. */
  function ready(s) { return (s.auto ? [] : [...new Set(s.traps.map(t => t.n))].map(n => ({ trap: n }))).concat(mapOf(s).features.filter(f => !spent(s, f)).map(f => ({ feature: f.i }))); }
  /** Holds a unit t steps; a trap that throws it holds it twice as long. Returns whether that changed anything. */
  function hold(s, u, t, kind) { if (kind && UNIT[u.kind].marks[kind] === 2) t *= LEVERS.TWICE; if (t <= u.hold) return false; u.hold = t; u.span = t; return true; }
  /** Those of list that can be sent back: no truck, and nobody who hears a free commander (one who is sent back too says nothing). */
  function movable(s, list) { const com = list.filter(u => u.kind === 'COMMANDER' && !hears(s, u, list)); return list.filter(u => u.kind !== 'TRUCK' && !hears(s, u, com)); }
  /** Sends units back n blocks; whatever they were doing is dropped. wave: the order they follow, so that PASS IT ON takes nobody along twice. */
  function turn(s, list, n, wave) { const go = movable(s, list); if (!wave) wave = ++s.wave; go.forEach(u => { u.back = Math.max(n, u.back); u.turn = n; u.wave = wave; u.smash = null; u.over = -1; if (u.cut) { u.cut = 0; s.traps = s.traps.map(x => x.n === u.n ? Object.assign({}, x, { found: false }) : x); } }); return go; }
  /** The unit under a street the container would fall on: of those whose next block it is a truck, bike or commander first. */
  function crushed(s, f) { const l = under(s, f.edges[0]); return l.find(u => SPECIAL.includes(u.kind)) || l[0]; }
  /** The streets a unit walks in its next step: a bike two of them. P: the planner of its kind. */
  function strides(s, P, u) { const m = mapOf(s), o = []; let n = u.n; for (let k = 0; k < speed(cls(u)) && n !== m.exit; k++) { const l = P.next(n, k); if (!l) break; o.push(l); if (s.blocks.includes(l.e) || m.slow.has(l.e) && u.over !== l.e) break; n = l.to; } return o; }
  /** The units that walk street e in their next step, held ones too. */
  function under(s, e) { const m = mapOf(s), q = m.edges[e], h = m.hop(q.a), k = m.hop(q.b), on = onMap(s).filter(u => Math.min(h[u.n], k[u.n]) < speed(cls(u))); if (!on.length) return on; const P = plans(s); return on.filter(u => !u.back && !u.cut && (u.smash ? u.smash.e === e : strides(s, P(u), u).some(l => l.e === e))); }
  /** Would shutting this for len steps be in anyone's way? Returns '' or why not. off is said when nobody's way leads through it. only: those it works on. */
  function inWay(s, test, len, off, only) {
    const m = mapOf(s), P = plans(s); let some = false;
    for (const u of live(s)) { if (only && !only(u)) continue; const cost = field(s, cls(u)).cost, v = speed(cls(u)), late = Math.max(0, u.wait) + u.hold + 2 * u.back / v + u.cut; let n = spotOf(s, u), t = 0; while (n !== m.exit && t < 300) { const l = P(u).next(n, t); if (!l) { t++; continue; } t += cost[l.e]; n = l.to; if (test(n, l.e)) { some = true; if (t / v + late <= len) return ''; break; } } }
    return some ? 'Too early: it would be open again before they get there.' : off;
  }
  const reach = (s, t) => area(mapOf(s), t.n, t.kind === 'DARK' && s.power.includes('NIGHT') ? LEVERS.NIGHT_REACH : t.kind === 'FIRE' && s.power.includes('BONFIRE') ? LEVERS.BONFIRE : LEVERS.REACHES[t.kind]);
  /** Whether a trap works on those who walk in later, not on those who stand on it. */
  const gateLike = (s, kind) => kind === 'FIRE' || kind === 'JAM' && s.power.includes('DOOR');
  /** The units trap t would catch now. */
  function caught(s, t) { if (gateLike(s, t.kind)) return []; const a = reach(s, t), on = onMap(s).filter(u => a.includes(u.n)); return !on.length || t.kind !== 'ORDERS' ? on : movable(s, on); }
  /** The units everything on corner n would catch now, sprung together. */
  function catchAt(s, n) { const l = trapsAt(s, n); if (!l.length) return []; if (l.length === 1) return caught(s, l[0]); const c = copy(s), hit = spring(c, { trap: n }); return s.units.filter(u => hit.includes(u.id)); }
  const seals = (s, f) => { const c = copy(s); c.shut = c.shut.concat(f.edges[0]); return !!sealed(c); };
  /** Why springing x now would do nothing, or ''. */
  function why(s, x) {
    if (s.phase !== 'run') return 'Not now.'; const m = mapOf(s);
    if (x.feature !== undefined) {
      const f = m.features[x.feature]; if (!f) return 'Nothing here.'; if (f.type === 'BRIDGE') return s.used.includes(f.i) ? s.sites.HARBOR ? 'This bridge has been raised this round.' : 'This bridge has been raised once already.' : inWay(s, (n, e) => f.edges.includes(e), bridgeLen(), 'Nobody is heading for this bridge.');
      if (spent(s, f)) return s.shut.includes(f.edges[0]) ? 'The container is down here.' : 'No container left.'; const u = crushed(s, f), no = u ? '' : inWay(s, (n, e) => e === f.edges[0], FAR, 'Nobody is heading down this street.'); return no || (seals(s, f) ? 'That would leave them no way through.' : '');
    }
    const l = trapsAt(s, x.trap); if (!l.length) return 'Nothing here.'; if (s.auto) return l[0].cool ? 'Ready again in ' + steps(l[0].cool) + '.' : 'This one springs by itself when somebody walks into it.'; const no = l.map(t => whyNot(s, t)); return no.includes('') ? '' : no[0];
  }
  function whyNot(s, t) {
    const a = reach(s, t), on = onMap(s).filter(u => a.includes(u.n)), get = on.length ? caught(s, t) : on, turns = t.kind === 'JAM' && gateLike(s, t.kind);
    if (gateLike(s, t.kind) || t.kind === 'JAM' && !on.length) return inWay(s, n => a.includes(n), trapLen(s, t.kind), 'Nobody is heading through here.', turns ? u => u.kind !== 'TRUCK' && !hears(s, u) : null); if (!on.length) return a.length > 1 ? 'Nobody is in reach yet.' : 'Nobody is on this corner yet.';
    if (!get.length) return on.every(u => u.kind === 'TRUCK') ? 'The truck is too heavy to send back.' : 'They hear the commander and will not turn back. Hold it first.';
    if (t.kind === 'FOAM' && !on.some(u => (UNIT[u.kind].marks.FOAM === 2 ? LEVERS.TWICE : 1) * trapLen(s, 'FOAM') > u.hold)) return 'They are held that long already.';
    if (t.kind === 'ORDERS' && get.every(u => u.back >= trapLen(s, 'ORDERS'))) return 'They are walking back already.'; return '';
  }
  /** Springs x with no checks and no report (the bots look ahead with this). Returns the ids of the units it touched. */
  function spring(s, x) {
    const m = mapOf(s), hit = [], mark = s.fired.length, shutFor = (o, ks, t) => { const c = Object.assign({}, o); ks.forEach(k => { c[k] = Math.max(t, c[k] || 0); }); return c; }, add = u => { if (!hit.includes(u.id)) hit.push(u.id); };
    if (x.feature !== undefined) {
      const f = m.features[x.feature], e0 = f.edges[0]; s.used.push(f.i); if (f.type === 'BRIDGE') { s.closedE = shutFor(s.closedE, f.edges, bridgeLen()); return hit; }
      const u = crushed(s, f); if (u) { u.out = true; hit.push(u.id); } s.dropped++; s.shut = s.shut.concat(e0); s.blocks = s.blocks.filter(e => e !== e0); s.units.forEach(q => { if (q.smash && q.smash.e === e0) q.smash = null; if (q.over === e0) q.over = -1; }); return hit;
    }
    const l = s.traps.filter(q => q.n === x.trap && !q.cool).sort((a, b) => ORDER.indexOf(a.kind) - ORDER.indexOf(b.kind)); if (!l.length) return hit;
    if (s.auto) s.traps = s.traps.map(q => l.includes(q) ? Object.assign({}, q, { cool: LEVERS.COOL, found: false }) : q); else { const at = s.steps + '/' + mark; s.traps = s.traps.filter(q => !l.includes(q)); l.forEach(t => s.fired.push(Object.assign({ n: t.n, kind: t.kind, at }, t.twice ? { twice: true } : {}))); }
    s.units.forEach(u => { if (u.n === x.trap) u.cut = 0; });
    l.forEach(t => {
      const a = reach(s, t), L = trapLen(s, t.kind), on = caught(s, t); if (t.kind === 'JAM' && gateLike(s, 'JAM')) { s.doors = s.doors.concat({ n: t.n, area: a, len: L }); return; }
      if (t.kind === 'JAM' || t.kind === 'FIRE') s.closedN = shutFor(s.closedN, a, L); if (t.kind === 'JAM' || t.kind === 'FOAM') on.forEach(u => { if (hold(s, u, L, t.kind)) add(u); }); if (t.kind === 'ORDERS') turn(s, on, L).forEach(add);
      if (t.kind === 'DARK') { s.dark = s.dark.concat({ n: t.n, area: a, age: 0, len: L, every: s.power.includes('NIGHT') ? LEVERS.NIGHT_EVERY : 2 }); on.forEach(add); } 
    });
    // by hand on a big catch: the trap stays set for one more use, once a raid each
    const solid = l.filter(t => (t.rigged || l.some(q => q.kind !== 'DARK') && hit.length >= LEVERS.BIG_CATCH) && !t.twice); if (!s.auto && solid.length) { const more = solid; if (more.length) { s.traps = s.traps.concat(more.map(q => Object.assign({}, q, { found: false, twice: true }))).sort(byCorner); s.fired = s.fired.filter(q => !(q.n === x.trap && q.at === s.steps + '/' + mark && more.some(z => z.kind === q.kind))); forget(s, x.trap); } } return hit;
  }
  /** The raid is over with this much left. stayed: the one who held the site stayed behind and is lost, whatever the band says. */
  /** Staying behind only saves the HQ: it pays no upgrade and no HQ. */
  const STAYED = { gone: true, up: 0, back: 0 };
  function over(s, stayed) { s.phase = 'done'; s.marks.push(s.steps); s.result = Object.assign({ clean: s.ev <= 0, left: s.ev, late: s.safe, stayed: !!stayed }, fate(s, s.ev), stayed ? STAYED : {}); }
  /** What staying behind burns: a tenth of all, about one step on the bar. */
  const stayBurns = s => Math.ceil(s.start * LEVERS.STAY);
  /** STAY BEHIND: what leaving now and what staying would come to, {leave, stay}: each {left, and what fate says}. */
  const choice = s => { const left = Math.max(0, s.ev - stayBurns(s)); return { leave: Object.assign({ left: s.ev }, fate(s, s.ev)), stay: Object.assign({ left }, fate(s, left), STAYED) }; };
  /** Whether there is anything to ask: the operative would get out, staying changes what is lost, and after the last raid only if it saves the HQ. */
  function mayStay(s) { if (!s.who || s.ev <= 0) return false; const c = choice(s); if (c.leave.gone || c.stay.band === c.leave.band) return false; return s.raid < LEVERS.RAIDS - 1 || s.hq <= c.leave.cost && s.hq > c.stay.cost; }
  /** The answer when they stand at the site: yes burns STAY more and loses the operative for good. */
  function stay(s, yes) { if (s.phase !== 'stay') return 'Not now.'; if (yes) s.ev = Math.max(0, s.ev - stayBurns(s)); over(s, !!yes); return ''; }
  const named = (s, x) => x.feature !== undefined ? mapOf(s).features[x.feature].type === 'BRIDGE' ? 'RAISED BRIDGE' : 'CONTAINER' : trapsAt(s, x.trap).map(t => TRAP[t.kind].name).join(' and ');
  /**
   * What an act did. hits: everybody it touched, [{u, held, back, out, dark}] with their own numbers; lost: how much later each unit gets to the site; bought: how much later the first one does; first: who gets there first now, moved: whether that is somebody else than before.
   * The line leads with what it gained: how many lose how many steps, then who was caught.
   */
  function measure(s, act, name) {
    const a0 = arrivals(s), e0 = eta(s), f0 = front(s), us = live(s), was = us.map(u => ({ hold: u.hold, back: u.back })), z0 = s.dark.length, ids = act(), a1 = arrivals(s), e1 = eta(s), f1 = front(s), dark = s.dark.slice(z0), hits = [], lost = {};
    us.forEach((u, i) => { if (u.out) { hits.push({ u: u.id, out: true }); return; } const h = {}, deaf = u.hold > was[i].hold && !!hears(s, u); if (u.hold > was[i].hold) h.held = deaf ? 1 : u.hold; if (u.back > was[i].back) h.back = u.back; if (dark.some(z => z.area.includes(u.n))) h.dark = true; if (Object.keys(h).length) hits.push(Object.assign({ u: u.id, deaf }, h)); });
    us.forEach(u => { if (!u.out) lost[u.id] = a1[u.id] - a0[u.id]; }); const bought = e1 - e0, by = {}, moved = !!f0 && !!f1 && f0 !== f1;
    hits.forEach(h => { if (h.out) return; const l = []; if (h.held) l.push('held ' + h.held + (h.deaf ? ', then the commander calls them on' : '')); if (h.back) l.push((h.held ? 'then ' : '') + 'back ' + h.back); if (h.dark) l.push('in the dark'); const k = l.join(', '); (by[k] = by[k] || []).push(s.units[h.u]); });
    const gone = hits.filter(h => h.out).map(h => s.units[h.u]), slower = us.filter(u => !u.out && lost[u.id] > 0), n = slower.map(u => lost[u.id]), most = Math.max(...n), least = Math.min(...n), few = slower.length === 1;
    const news = [gone.length ? 'The ' + names(gone) + ' is out.' : '', slower.length ? (few ? 'The ' + unitName(slower[0]) + ' loses ' : slower.length + ' units lose ') + (least < most ? least + ' to ' : '') + steps(most) + (few || least < most ? '.' : ' each.') : gone.length ? '' : 'Nobody loses a step yet.', bought > 0 ? 'You gain ' + steps(bought) + '.' : '', moved ? 'The ' + unitName(f1) + ' is first now.' : ''].filter(x => x).join(' ');
    const line = name + '. ' + news + Object.keys(by).map(k => ' ' + names(by[k]) + ': ' + k + '.').join('');
    return { name, bought, lost, hits, hit: ids, slower: slower.map(u => u.id), first: f1 ? f1.id : -1, moved, out: gone.length ? gone[0].id : -1, news, line };
  }
  /** Springs a trap or a street feature. Returns {err} or the report. */
  function fire(s, x) {
    const e = why(s, x); if (e) return { err: e }; const name = named(s, x), kinds = x.trap === undefined ? [] : trapsAt(s, x.trap).map(t => t.kind);
    const say = kinds.map(k => k === 'FIRE' ? (s.power.includes('BONFIRE') ? 'Its corner and those beside it are shut for ' : 'Its corner is shut for ') + steps(trapLen(s, k)) + '. ' : gateLike(s, k) ? 'For ' + steps(trapLen(s, k)) + ' it turns back whoever walks in. ' : '').join('') || (name === 'CONTAINER' ? 'The street is shut. ' : name === 'RAISED BRIDGE' ? 'Shut for ' + steps(bridgeLen()) + '. ' : '');
    const r = measure(s, () => spring(s, x), name); r.kept = x.trap !== undefined && !s.auto && trapsAt(s, x.trap).length > 0; if (say) r.line += ' ' + say.trim(); if (r.kept) r.line += ' ' + (r.hit.length >= LEVERS.BIG_CATCH ? r.hit.length + ' at once: it' : 'It') + ' stays set for one more use.'; Object.assign(r, x, { kinds }); s.acts.push({ name, bought: r.bought, round: s.round, step: s.steps }); settle(s); return r;
  }
  /** Destroys one of the three cards for its effect; once a raid. */
  function sacrifice(s, k) {
    if (s.phase !== 'run') return { err: 'Only while they are on the streets.' }; if (s.sacrificed) return { err: 'One card a raid.' }; if (!s.cards.includes(k)) return { err: 'Not in your hand.' }; const bridge = f => mapOf(s).features[f].type === 'BRIDGE'; if (k === 'REWIRE' && !s.fired.length && !s.traps.some(t => t.cool) && !s.used.some(bridge)) return { err: 'You have sprung nothing yet.' };
    const r = measure(s, () => {
      const us = onMap(s); if (k === 'SPIKE') return us.map(u => { u.hold += LEVERS.CARD_HOLD; u.span = u.hold; return u.id; }); if (k === 'GHOST') return turn(s, us, LEVERS.CARD_BACK).map(u => u.id); if (k === 'KILL') { const f = front(s); if (!f) return []; f.out = true; return [f.id]; }
      if (k === 'OVERCLOCK') s.fast = LEVERS.CARD_FAST; else { s.traps = s.traps.map(t => t.cool ? Object.assign({}, t, { cool: 0 }) : t).concat(s.fired.filter((t, i) => !s.traps.some(q => q.n === t.n) && s.fired.findIndex(q => q.n === t.n) <= i && s.fired.findIndex(q => q.n === t.n && q.kind === t.kind) === i).map(t => ({ n: t.n, kind: t.kind, found: false, cool: 0, twice: true }))); s.traps = s.traps.filter((t, i) => { const l = s.traps.filter(q => q.n === t.n); return l.indexOf(t) < (s.power.includes('DOUBLE') ? 2 : 1); }).sort(byCorner); s.fired = []; s.seen = {}; s.used = s.used.filter(f => !bridge(f)); } return [];
    }, CARDS[k].name);
    if (k === 'OVERCLOCK') r.line = 'OVERCLOCK. The next ' + steps(LEVERS.CARD_FAST) + ' burn double.'; if (k === 'REWIRE') r.line = 'REWIRE. Everything you used is ready again.';
    s.sacrificed = true; s.gone.push(k); r.card = k; r.kinds = []; s.acts.push({ name: CARDS[k].name, bought: k === 'OVERCLOCK' ? LEVERS.CARD_FAST : r.bought, round: s.round, step: s.steps }); settle(s); return r;
  }
  /** The unit that would reach the site first. */
  function front(s) { const a = arrivals(s); return live(s).sort((x, y) => a[x.id] - a[y.id] || x.id - y.id)[0]; }
  /** Whether a BURN ROOM helps now: somebody is near the site and it has steps left. */
  const roomOn = s => s.rooms > 0 && s.units.some(u => !u.out && u.n >= 0 && mapOf(s).rest[u.n] <= LEVERS.ROOM_NEAR);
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
  /**
   * What there is to see now: [{key, n, x, last, say}]. A group or a special in a trap, the last chance for each of them, what would buy time, those about to walk under the container, and what opens next step with two or more waiting.
   * A key stops RUN once, or again when its n goes up. Traps that spring by themselves are never news.
   */
  function watch(s) {
    if (s.phase !== 'run') return []; let was = -1, c = null; const o = [], P = plans(s), lead = front(s), e0 = () => was < 0 ? was = eta(s) : was, buys = x => { const q = copy(s); spring(q, x); return eta(q) > e0(); }, armed = () => !!inHand(s) || !s.sacrificed && s.cards.length > 0 || canAgain(s) && sprungAt(s).length > 0 || ready(s).some(x => !why(s, x)), soon = () => { if (!c) { c = copy(s); advance(c); } return c; };
    // the street each unit takes next; none while a roadblock still stands before it
    const m = mapOf(s), on = onMap(s), next = new Map(on.map(u => [u, !u.back && !u.hold && !u.cut && !u.smash ? strides(s, P(u), u) : []])), walks = u => next.get(u).filter(l => !s.blocks.includes(l.e) && !(m.slow.has(l.e) && u.over !== l.e)), at = u => walks(u)[0] || null, first = lead && lead.n >= 0 ? at(lead) : null, special = u => SPECIAL.includes(u.kind), big = l => l.length >= LEVERS.BUNCH || l.some(special), are = l => l.length > 1 ? ' are' : ' is';
    if (!s.auto) [...new Set(s.traps.map(t => t.n))].forEach(n => {
      const x = { trap: n }; if (why(s, x)) return; const l = trapsAt(s, n), now = catchAt(s, n), T = named(s, x);
      if (on.some(u => u.n === n && u.cut === 1)) { o.push({ key: 'cut' + n, n: 1, x, last: true, say: 'Last chance: the scout cuts this ' + T + ' next step.' }); return; }
      // those who are held a while yet are no news: there is time
      if (now.some(u => u.hold < LEVERS.LONG_HOLD)) {
        const there = l[0].again ? now.filter(u => u.n === n) : []; if (!big(now) && !there.length && !buys(x)) return; // nobody who matters: walk on
        const left = soon().traps.some(q => q.n === n) ? catchAt(c, n).map(u => u.id) : [], leave = now.filter(u => !left.includes(u.id)), say = leave.length ? 'Last chance: ' + names(leave) + (leave.length > 1 ? ' leave ' : ' leaves ') + T + ' next step.' : T + ' would catch ' + names(now) + '.';
        if (there.length) o.push({ key: 'again' + n, n: 1, x, last: leave.length > 0, say: names(there) + (there.length > 1 ? ' stand' : ' stands') + ' on the ' + T + ' you made ready again.' }); else o.push({ key: 'in' + n, n: 1, x, last: leave.length > 0, say });
        if (big(leave) || leave.length && buys(x)) leave.forEach(u => o.push({ key: 'last' + n + '/' + u.id, n: 1, x, last: true, say })); now.filter(special).forEach(u => o.push({ key: 'in' + n + '/' + u.id, n: 1, x, last: leave.length > 0, say }));
      }
      if (l.some(t => t.kind === 'FIRE' || t.kind === 'JAM')) { const into = on.filter(u => { const q = at(u); return q && q.to === n && u.n !== n; }), many = into.length >= LEVERS.CROWDED; if (many || !now.length && first && into.includes(lead) && buys(x)) o.push({ key: 'shut' + n + (many ? '/' : ''), n: 1, x, last: l.some(t => gateLike(s, t.kind)), say: names(into) + are(into) + ' about to walk into your ' + T + '.' }); }
    });
    m.features.forEach(f => {
      const e = f.edges[0], box = f.type === 'OVERPASS', go = on.filter(u => walks(u).some(l => l.e === e)), x = { feature: f.i }; if (!go.length || spent(s, f)) return; const many = go.length >= LEVERS.CROWDED, who = box ? go.filter(special) : []; if (!many && !who.length && !go.includes(lead) || why(s, x) || !many && !who.length && !buys(x)) return;
      const hit = box ? crushed(s, f) : null, say = names(go) + are(go) + (box ? ' about to walk under a container.' + (hit ? ' It would hit ' + unitName(hit) + '.' : '') : ' about to cross this bridge.');
      if (who.length) who.forEach(u => o.push({ key: 'under' + e + '/' + u.id, n: 1, x, last: true, say })); else o.push({ key: 'street' + (box ? 'C' + s.round : f.i) + (many ? '/' : ''), n: 1, x, last: true, say });
    });
    // a long hold on one who matters is about to end, and there is something left to use
    const ends = on.filter(u => special(u) && u.hold === 1 && u.span >= LEVERS.LONG_SPAN && !u.back); if (!s.auto && ends.length && armed()) ends.forEach(u => o.push({ key: 'ends' + u.id, n: 1, x: { trap: u.n }, last: true, say: 'The ' + unitName(u) + ' walks free again after the next step.' }));
    // a shut corner, street or bridge opens next step with a crowd before it, and there is something left to use
    if (!s.auto && (anyIn(s.closedN) || anyIn(s.closedE)) && armed()) {
      const wait = on.filter(u => !u.back && !u.hold && !u.cut && !u.smash && u.n !== m.exit && !next.get(u).length), says = (key, x, us) => { if (us.length >= LEVERS.BUNCH) o.push({ key, n: 1, x, last: true, say: names(us) + ' wait here. It opens next step.' }); };
      Object.keys(s.closedN).forEach(n => { if (s.closedN[n] === 1) says('open' + n, { trap: +n }, wait.filter(u => m.adj[u.n].some(q => q.to === +n))); }); Object.keys(s.closedE).forEach(e => { if (s.closedE[e] === 1) says('openE' + e, { feature: m.features.findIndex(f => f.edges.includes(+e)) }, wait.filter(u => m.edges[e].a === u.n || m.edges[e].b === u.n)); });
    } return o;
  }
  /** What a roadblock held back would cost the first unit now, at the best street of the next ones on its way: {e, v, u}, or null. */
  function heldBack(s) {
    const u = front(s); if (!handBlock(s) || !u || u.n < 0 || u.back || u.hold) return null; const m = mapOf(s), r = route(s, u).slice(0, 8), e0 = eta(s); let b = null;
    for (let i = 1; i < r.length; i++) { const e = m.adj[r[i - 1]].find(l => l.to === r[i]).e; if (canBlock(s, e)) continue; const was = s.blocks; s.blocks = was.concat(e).sort((x, y) => x - y); const v = eta(s) - e0; s.blocks = was; if (!b || v > b.v) b = { e, v, u: u.id }; } return b;
  }
  /** Why RUN stops here: what is new since it was last told. tell marks it as told. */
  const news = (s, w) => (w || watch(s)).filter(w => !(s.seen[w.key] >= w.n)), tell = (s, l) => l.forEach(w => { s.seen[w.key] = w.n; });
  /** The unit that walks into the site next step while something could still be used, and what: {u, left}, or null. */
  function door(s) {
    if (s.phase !== 'run' || s.ev <= burnNow(s)) return null; const m = mapOf(s); if (!onMap(s).some(u => m.rest[u.n] <= 2)) return null; const c = copy(s), e0 = eta(s), buys = x => { const q = copy(s); spring(q, x); return eta(q) > e0; }; advance(c); const u = onMap(c).find(q => q.n === m.exit); if (!u) return null;
    const left = ready(s).filter(x => x.trap !== undefined && !why(s, x) && buys(x)).map(x => named(s, x)); if (m.features.some(f => !spent(s, f) && !why(s, { feature: f.i }) && buys({ feature: f.i }))) left.push('the street'); if (canAgain(s) && sprungAt(s).length) left.push('a trap to make ready again'); if (!s.sacrificed && s.cards.length) left.push('a card');
    return left.length ? { u: s.units.find(q => q.id === u.id), left } : null;
  }
  const handBlock = s => s.market > 0 || s.stock.blocks > 0 && (!s.live.block || late1(s)), handTrap = s => s.stock.traps > 0 && (!s.live.trap || late1(s));
  /** What you held back and can still place this round, in words. */
  const inHand = s => [handBlock(s) ? 'a roadblock' : '', handTrap(s) ? 'a trap' : ''].filter(x => x).join(' and ');
  /** After a step: what RUN stops for, told once: [{say, x}]. Empty = walk on. */
  function halt(s, ev) {
    if (s.phase !== 'run') return [];
    // someone who was held and walks up again is a new thing: what he is about to walk into is told again
    const w = watch(s); Object.keys(s.seen).forEach(k => { if (/^(shut|street\d|last|open|ends)/.test(k) && !w.some(q => q.key === k)) delete s.seen[k]; }); const l = news(s, w); tell(s, l);
    if (!s.auto) ev.forEach(e => { const T = e.kinds ? e.kinds.map(k => TRAP[k].name).join(' and ') : ''; if (e.type === 'gone') l.unshift({ key: 'gone', x: { trap: e.n }, bad: true, say: 'The scout cut your ' + T + '. It is gone.' }); if (e.type === 'found') l.unshift({ key: 'found', x: { trap: e.n }, say: 'The scout stops to cut your ' + T + '. Spring it within ' + steps(LEVERS.CUT) + ', or it is gone.' }); });
    if (!s.seen['held' + s.round]) { const b = heldBack(s); if (b && b.v >= LEVERS.WORTH_A_STOP) { s.seen['held' + s.round] = 1; l.push({ key: 'held', x: { trap: s.units[b.u].n }, say: 'A roadblock just ahead of ' + unitName(s.units[b.u]) + ' would send it the long way round. You still have one.' }); } }
    const d = door(s); if (d && s.told !== s.steps) { s.told = s.steps; l.unshift({ key: 'door', x: { trap: mapOf(s).exit }, say: unitName(d.u) + ' walks in next step. Still yours to use: ' + d.left.join(', ') + '.' }); } return l.filter((w, i) => l.findIndex(q => q.say === w.say) === i);
  }
  /** What can be sprung with something to catch or shut right now. */
  function contact(s) { const o = [], got = {}; watch(s).forEach(w => { const k = JSON.stringify(w.x); if (!got[k] && !why(s, w.x)) { got[k] = true; o.push(w.x); } }); return o; }
  /** The corners of your traps they would walk into as things stand, and no longer after change q: {street: a roadblock there, from: moved from this street} or {feature: a container or bridge there}. */
  function missed(s, q) { const c = copy(s); if (q.street !== undefined) c.blocks = s.blocks.filter(e => e !== q.from).concat(q.street).sort((a, b) => a - b); else c.shut = c.shut.concat(mapOf(s).features[q.feature].edges); const on = x => new Set([].concat(...live(x).filter(u => field(x, cls(u)).d[spotOf(x, u)] < FAR).map(u => route(x, u)))), was = on(s), now = on(c); return [...new Set(s.traps.map(t => t.n))].filter(n => was.has(n) && !now.has(n)); }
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
   * base: the streets of the next raid, start: the corp district they come from, runs: the netruns on offer, build: the kinds of work on offer}. It opens with a first upgrade. jump: start at raid 3, as if two raids and two netruns were behind you. auto: traps spring by themselves.
   */
  function newCampaign(seed, jump, auto) {
    const c = { seed, auto: !!auto, raid: 0, power: [], gone: [], hq: LEVERS.HQ, held: G.worldOf(seed).start.slice(), open: [], crew: drawCrew(seed), signs: LEVERS.CREW, hard: false, base: null, start: -1, standing: { blocks: [], traps: [] }, lasting: [], results: [], gains: LEVERS.FIRST_PICKS, build: [], builds: 0, dealt: 0, offer: [], runs: [], next: -1, phase: 'gain', s: null }; c.next = targetOf(c);
    if (jump) { for (let k = 0; k < 2; k++) { c.held = c.held.filter(d => d !== c.next); c.raid++; c.next = targetOf(c); if (k < 1) { offerRuns(c); take(c, c.runs.find(q => q.power) || c.runs[0], false); } } c.runs = []; c.base = null; c.gains = LEVERS.JUMP_PICKS; } else firstStreets(c); offerPicks(c); return c;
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
  const targetOf = c => G.drawSite(G.worldOf(c.seed), c.held, raidSeed(c.seed, c.raid));
  /** The next raid as the campaign stands. The map's preview uses the same. In raid 1 your first operative holds the site: nothing to choose before the first street. */
  const raidOf = (c, but) => newRaid(raidSeed(c.seed, c.raid), Object.assign({ raid: c.raid, hard: c.hard, power: c.power, gone: c.gone, world: c.seed, held: c.held, open: c.open, lasting: c.lasting, target: c.next, base: c.base, crew: c.crew, who: c.raid ? null : c.crew[0].sign, standing: c.standing, hq: c.hq, auto: c.auto }, but));
  function openRaid(c) { c.phase = 'raid'; c.runs = []; c.offer = []; c.s = raidOf(c); }
  /** Three upgrades you do not have, of the classes in your crew. */
  function offerPicks(c) { c.offer = deal(POWERS.filter(k => !c.power.includes(k) && useful(k, c.crew)), 3, rng(c.seed * 53 + c.raid * 11 + c.dealt++ * 3 + 7)); }
  /**
   * Where they start next, and three corp districts beside your ground: [{d, wins: districts it adds, size: blocks, back: how many of those you left clean, kind: what site it is, hard, power, recruit, base: the raid that would follow, start: the corp district that one starts from}].
   * One of them is the site they start from, when it touches your ground: take it and they start from another. The richest draws the HARD raid and carries the better upgrade, the poorest a NORMAL one; the last raid is HARD whatever you take. With a free place in the crew one of them may bring a recruit instead of an upgrade.
   */
  function offerRuns(c) {
    const L = LEVERS, r = rng(c.seed * 59 + c.raid * 23 + 11), w = G.worldOf(c.seed), b = G.drawBase(w, c.held, c.open, raidSeed(c.seed, c.raid), c.next, { offer: true, lasting: c.lasting }); c.start = b.start;
    const l = b.runs.map(({ d, base }) => { const wins = G.wins(w, c.held, c.open, d), size = n => n.reduce((a, i) => a + w.districts[i].size, 0); return { d, base, start: base.start, wins, size: size(wins), back: size(wins.slice(1)), kind: w.districts[d].kind, hard: false, power: null, recruit: null }; }), rich = l.slice().sort((a, b) => b.size - a.size || a.d - b.d), dice = rich.map(() => r()); rich.forEach((q, i) => { q.hard = c.raid === L.RAIDS - 1 || i === 0 && l.length > 1 || i > 0 && i < rich.length - 1 && dice[i] < 0.5; });
    const ups = deal(POWERS.filter(k => !c.power.includes(k) && useful(k, c.crew)), l.length, r).sort((a, b) => WORTH.indexOf(a) - WORTH.indexOf(b)), free = L.CREW_MAX - c.crew.length, some = free > 0 && (r() < L.RECRUIT || c.crew.length < 2 || ups.length < l.length) ? l[Math.floor(r() * l.length)] : null; if (some) some.recruit = { sign: signOf(c.seed, c.signs), kind: deal(CLASSES, 1, r)[0] };
    rich.slice().sort((a, b) => b.hard - a.hard).filter(q => !q.recruit).forEach(q => { q.power = ups.shift() || null; }); c.runs = l;
  }

  // ---- lasting works ----
  /** What a work q stands on, in words for sameness: a street, a corner or a district. */
  const spotOfWork = q => q.e !== undefined ? 'e' + q.e : q.n !== undefined ? 'n' + q.n : 'd' + q.d, groundNow = c => G.groundOf(G.worldOf(c.seed), c.held, c.open);
  /** The streets a work takes, from the one you click: q.all, [street] or for ONE WAY [street, the corner they cannot enter from]. A DEAD END has the nearest street running beside it, a STEEL GATE the nearest one over your border, ONE WAY runs on straight from the end you click, RUBBLE lies in every street of its corner. */
  function whole(c, q, ground) {
    if (q.all || q.e === undefined && q.kind !== 'RUBBLE') return q; const g = ground || groundNow(c), E = CITY.edges, N = CITY.nodes, own = e => g.streets[e] === YOURS, inside = e => own(e) && g.corners[E[e].a] === YOURS && g.corners[E[e].b] === YOURS && E[e].kind !== 'tunnel'; if (q.kind === 'RUBBLE') return N[q.n] ? Object.assign({}, q, { all: CITY.adj[q.n].map(l => l.e).filter(e => own(e) && E[e].kind !== 'tunnel').sort((a, b) => a - b) }) : q; if (!E[q.e]) return q;
    const on = (e, n) => { const far = E[e].a === n ? E[e].b : E[e].a, dx = N[far][0] - N[n][0], dy = N[far][1] - N[n][1]; let b = null, top = 0.6; CITY.adj[far].forEach(l => { if (l.e === e || !inside(l.e)) return; const x = N[l.to][0] - N[far][0], y = N[l.to][1] - N[far][1], v = (x * dx + y * dy) / (Math.hypot(x, y) * Math.hypot(dx, dy) || 1); if (v > top) { top = v; b = l.e; } }); return b === null ? null : [b, far]; };
    const line = (n, k) => { const l = [[q.e, n]]; while (l.length < k) { const x = on(...l[l.length - 1]); if (!x || l.some(y => y[0] === x[0])) break; l.push(x); } return l; };
    if (q.kind === 'ONEWAY') return Object.assign({}, q, { all: line(q.from, LEVERS.ONE_RUN) }); const mid = e => [(N[E[e].a][0] + N[E[e].b][0]) / 2, (N[E[e].a][1] + N[E[e].b][1]) / 2], m = mid(q.e), dir = e => { const a = N[E[e].a], b = N[E[e].b], h = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1; return [(b[0] - a[0]) / h, (b[1] - a[1]) / h]; }, d0 = dir(q.e), beside = e => { const d = dir(e), p = mid(e), x = p[0] - m[0], y = p[1] - m[1]; return Math.abs(d[0] * d0[0] + d[1] * d0[1]) > 0.8 && Math.abs(x * d0[0] + y * d0[1]) < 60 && Math.abs(x * d0[1] - y * d0[0]) > 25; }, took = new Set([].concat(...c.lasting.filter(x => x.kind === q.kind).map(x => x.all || [x.e]))); let b = -1, near = 1e9; E.forEach(e => { if (e.i === q.e || !own(e.i) || took.has(e.i) || q.kind === 'STEEL' && e.kind === 'alley' || e.kind === 'tunnel' || q.kind === 'STEEL' && (g.corners[e.a] === YOURS) === (g.corners[e.b] === YOURS) || q.kind === 'DEAD' && (!inside(e.i) || !beside(e.i))) return; const p = mid(e.i), v = Math.hypot(p[0] - m[0], p[1] - m[1]); if (v < near) { near = v; b = e.i; } }); return Object.assign({}, q, { all: b < 0 ? [q.e] : [q.e, b] });
  }
  /** Why work q cannot be built, or ''. q: {kind, e: street} (ONE WAY also from: the corner they cannot enter from), {kind: RIGGED, n: corner, trap} or {kind: ROOM, d: district}, all in city numbers. ground: whose blocks they are, when known. */
  function noWork(c, q, ground) {
    const w = WORK[q.kind]; if (!w) return 'No such work.'; if (c.lasting.some(x => spotOfWork(x) === spotOfWork(q))) return 'One of your works is there already.'; const g = ground || groundNow(c);
    if (w.on === 'site') return c.held.includes(q.d) ? '' : 'Choose a site you hold.'; if (w.on === 'corner') { const no = !CITY.nodes[q.n] || g.corners[q.n] !== YOURS ? 'Only on your own ground.' : c.held.some(d => G.worldOf(c.seed).districts[d].site === q.n) ? 'This is the site itself.' : q.kind === 'RUBBLE' || TRAP[q.trap] ? '' : 'Choose a trap.'; if (no || q.kind !== 'RUBBLE') return no; return ''; }
    const e = CITY.edges[q.e]; if (!e || g.streets[q.e] !== YOURS) return 'Only on your own ground.'; if (e.kind === 'tunnel') return 'Not in a tunnel.'; const gate = (g.corners[e.a] === YOURS) !== (g.corners[e.b] === YOURS); if (q.kind === 'STEEL' && !gate) return 'A STEEL GATE goes over your border.'; if (q.kind === 'DEAD' && gate) return 'A DEAD END goes inside your ground, not on the border.'; if (q.kind === 'STEEL' && e.kind === 'alley') return 'No truck gets into this alley: a gate here would never open.'; if (q.kind === 'ONEWAY' && q.from !== e.a && q.from !== e.b) return 'Choose the end they cannot enter from.';
    const next = c.lasting.concat(whole(c, q, g)), bases = c.runs.length ? c.runs.map(x => x.base) : c.base ? [c.base] : []; if (bases.some(b => b.works.includes(q.e))) return 'This street is closed already.'; return bases.every(b => G.cornersOf(b, next)) ? '' : 'That would leave them no way at all.';
  }
  /** Three kinds of work to choose from. */
  function offerWorks(c) { c.build = deal(WORKS, LEVERS.WORK_OFFERS, rng(c.seed * 107 + c.raid * 13 + c.lasting.length * 5 + 3)); }
  /** Leaves work q in the streets; nothing: leaves nothing. */
  function leave(c, q) { if (c.phase !== 'work') return 'Not now.'; if (q) { if (!c.build.includes(q.kind)) return 'Not on offer.'; const no = noWork(c, q); if (no) return no; c.lasting = c.lasting.concat(whole(c, Object.assign({}, q))); } c.builds--; if (c.builds > 0) offerWorks(c); else { c.build = []; if (c.runs.length) c.phase = 'map'; else openRaid(c); } return ''; }
  /** Your works on the ground held: what stays when the rest is lost. */
  function standOn(c, held, open) { const g = G.groundOf(G.worldOf(c.seed), held, open); return c.lasting.filter(q => q.d !== undefined ? held.includes(q.d) : q.n !== undefined ? g.corners[q.n] === YOURS : g.streets[q.e] === YOURS).map(q => { if (!q.all) return q; const l = q.all.filter(x => g.streets[Array.isArray(x) ? x[0] : x] === YOURS); return l.length === q.all.length ? q : Object.assign({}, q, { all: l }); }); }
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
    const s = c.s, f = s && s.result; if (c.phase !== 'raid' || !s || s.phase !== 'done') return 'Not now.'; const m = mapOf(s), t = s.streets.target; c.hq = Math.max(0, c.hq - f.cost); if (c.hq > 0) c.hq = Math.min(LEVERS.HQ, c.hq + f.back); c.held = c.held.filter(d => d !== t); if (f.clean) c.open = c.open.concat(t);
    const g = groundNow(c), here = k => m.edges.some(e => e.city === k), at = k => m.nodes.some(n => n.city === k), had = c.lasting; c.lasting = standOn(c, c.held, c.open);
    c.standing = { blocks: c.standing.blocks.filter(e => !here(e)).concat(s.blocks.filter(e => !m.steel.has(e)).map(e => m.edges[e].city)).filter(e => g.streets[e] === YOURS), traps: c.standing.traps.filter(q => !at(q.n)).concat(s.traps.filter(q => !q.rigged).map(q => ({ n: m.nodes[q.n].city, kind: q.kind }))).filter(q => g.corners[q.n] === YOURS) };
    const lost = f.drop ? c.power[c.power.length - 1] : null; if (lost) c.power = c.power.slice(0, -1); if (f.gone) c.crew = c.crew.filter(q => q.sign !== s.who);
    c.results.push(Object.assign({ raid: c.raid, heat: LEVERS.HEAT[c.raid], hard: s.hard, steps: s.steps, who: s.who, kind: s.skill, took: lost, site: t, brought: siteKind(c, t), held: blocksHeld(c), works: had.length - c.lasting.length }, f)); c.gone = s.gone.slice(); c.raid++; c.gains = f.up; c.base = null; c.runs = [];
    if (c.raid >= LEVERS.RAIDS || c.hq <= 0) { c.gains = 0; c.phase = 'end'; c.won = c.hq > 0; return ''; } c.next = targetOf(c); if (c.gains > 0) { offerPicks(c); if (c.offer.length) { c.phase = 'gain'; return ''; } } toWork(c, 1); return '';
  }
  /** After what the raid paid: the next raid is drawn, and you leave something in the streets. With no district left that fits a netrun the raid simply comes after that. */
  function toWork(c, n) { c.offer = []; c.gains = 0; offerRuns(c); if (!c.runs.length) { c.base = G.drawBase(G.worldOf(c.seed), c.held, c.open, raidSeed(c.seed, c.raid), c.next, { lasting: c.lasting }); c.start = c.base.start; c.hard = c.raid === LEVERS.RAIDS - 1; } c.builds = n; c.phase = 'work'; offerWorks(c); }
  /** Adds an upgrade; with MAX_PICKS in hand it replaces drop. Returns why not, or ''. */
  function gain(c, k, drop) { if (c.power.length >= LEVERS.MAX_PICKS) { if (!c.power.includes(drop)) return 'You carry ' + LEVERS.MAX_PICKS + '. Choose the one it replaces.'; c.power = c.power.map(x => x === drop ? k : x); } else c.power = c.power.concat(k); return ''; }
  /** Takes upgrade k, paid by a raid. No k: keep what you have. */
  function pick(c, k, drop) { if (c.phase !== 'gain') return 'Not now.'; if (k) { if (!c.offer.includes(k)) return 'Not on offer.'; const no = gain(c, k, drop); if (no) return no; } c.gains--; if (c.gains > 0) offerPicks(c); if (c.gains < 1 || !c.offer.length) { if (c.raid) toWork(c, c.results.length ? 1 : LEVERS.JUMP_WORKS); else { c.gains = 0; openRaid(c); } } return ''; }
  /** Takes netrun i of the three: its blocks and its upgrade or recruit are yours, and the raid it drew begins. drop: the upgrade that makes room; 'none' leaves the new one. */
  function run(c, i, drop) {
    if (c.phase !== 'map') return 'Not now.'; const q = c.runs[i]; if (!q) return 'Not on offer.'; if (q.power && drop !== 'none') { const no = gain(c, q.power, drop); if (no) return no; } take(c, q, false);
    Object.assign(c.results[c.results.length - 1] || {}, { won: q.d, heldThen: blocksHeld(c) }); openRaid(c); return '';
  }
  return {
    G, YOURS, DMZ, CORP, LEVERS, KINDS, TRAP, UNIT, SPECIAL, CARDS, CLASS, CLASSES, SIGNS, SITE, SITES, POWER, POWERS, WORTH, WORK, WORKS, CITY, HOUSES, LOTS, crewOf, kindsOf, packs, useful, drawColumn, readMap, build, mapOf, roundOf, area, sitesOf, siteKind,
    newRaid, guard, live, known, onMap, unitName, names, has, trapLen, trapSay, bridgeLen, cls, spotOf, field, route, planner, hears, eta, arrivals, slowArrivals, copy, advance, evidence, costOf, fate, zones, bandsOf, bandOf, ahead, walkFrom, room, noBlock, noNewBlock, noneLeft, canBlock, noTrap, gifted, canSet, trapsAt, pairs, block, trap, undo, start, settle, drives, drive, apart, canAgain, sprungAt, rearm,
    ready, spent, seals, crushed, under, strides, reach, gateLike, caught, catchAt, why, spring, fire, choice, mayStay, stayBurns, stay, roomOn, burnNow, boat, sacrifice, front, step, watch, heldBack, door, news, tell, halt, contact, missed, inHand, handBlock, handTrap, bestStreet, lesson, total, burned, steps, blocksOf, times,
    newCampaign, offerPicks, offerRuns, toWork, noWork, whole, leave, goesWith, standOn, groundNow, preview, wayOf, closeRaid, raidOf, pick, run, blocksHeld, raidSeed
  };
});
