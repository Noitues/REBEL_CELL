// Mock S, Slow Burn (version 6): the rules. Pure and seeded: same seed and moves = same raid. The page, the bots and the tests all use this file.
// The corp's column pushes through the DMZ into your ground to one of your sites. ground.js says who holds which blocks, what each site is, and which streets a raid plays on.
(function (root, make) { if (typeof module === 'object' && module.exports) module.exports = make(require('./ground.js')); else root.SlowBurn = make(root.SlowGround); })(typeof self !== 'undefined' ? self : this, function (G) {
  'use strict';
  const { CITY, HOUSES, LOTS, FAR, YOURS, DMZ, CORP, links, far, rng, deal } = G;
  const LEVERS = Object.assign(G.LEVERS, {
    // what a raid is made of
    EVIDENCE: [14, 23, 34, 42], HARD_EVIDENCE: [0, 1, 1, 1], PER_CORP: 2, TROOPERS: [3, 4, 4, 3], RAIDS: 4, DUE: [9, 3],
    // what it costs: the share burned at each band, the HQ below and in each of them (NORMAL, HARD); what all burned pays
    BANDS: [0.66, 0.75, 0.83, 0.92], COST: [[8, 6, 4, 2, 1], [12, 9, 6, 4, 2]], BACK: 2, LAST_PAY: 1, STAY: 6,
    HQ: 34, NETRUN: 3, MAX_PICKS: 4, ROADBLOCKS: 2, HOLD: 3, CREW: 3, CREW_MAX: 4, RECRUIT: 0.5, HOLDER_BLOCKS: 1, OUTSIDE: 2, SCAVENGE: 1, DRIVES: 1, JUMP_PICKS: 2, LESSON: [4, 2], LESSON_TRIES: 24,
    // units and traps
    SMASH: 2, CUT: 3, COMMAND: 3, BRIDGE: 2, GAP: [0, 1, 2], AHEAD: 2, TWICE: 2, LEN: { JAM: 2, FOAM: 3, ORDERS: 3, FIRE: 3, DARK: 3 }, REACHES: { JAM: 0, FOAM: 1, ORDERS: 0, FIRE: 0, DARK: 2 }, CARD_HOLD: 3, CARD_BACK: 3, CARD_FAST: 5,
    // what RUN stops for
    WORTH_A_STOP: 3, BUNCH: 2, CROWDED: 3, LONG_HOLD: 2,
    // upgrades
    NIGHT_REACH: 6, NIGHT_LEN: 6, NIGHT_EVERY: 4, BURN: 4, DOOR: 5, DOOR_BACK: 4, PASS: 1, STICKY: 1, LOOSE: 3, LOOSE_LESS: 1, VOICE: 1, NEAR_SITE: 2, MINUTE: 2, MINUTE_MORE: 1, NOMAN: 1,
    // sites, two of a kind at most
    SITE_MOST: 2, GARAGE: 1,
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
    FIRE: { name: 'CAR FIRE', say: t => 'Shuts its corner for ' + steps(t) + '. Spring it before they get there.' },
    DARK: { name: 'BLACKOUT', say: (t, has) => has('NIGHT') ? blocksOf(LEVERS.NIGHT_REACH) + ' round: for ' + steps(t) + ' they lose every fourth step, and the scout finds nothing.' : 'Two blocks round: half speed for ' + steps(t) + ', and the scout finds nothing.' }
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
    GUNNER: { name: 'GUNNER', brings: ['JAM', 'JAM'], blocks: 0, hold: () => 'Moves a roadblock ' + times(LEVERS.DRIVES) + ' a round while they walk.' },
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
  /**
   * What each kind of site brings to every raid while you hold it; n: how many you hold, SITE_MOST at most. mark: its sign on the map. where(s): why it has nothing to do on the streets of raid s, or ''.
   */
  const SITE = {
    FREIGHT: { name: 'FREIGHT YARD', mark: 'F', say: n => (n > 1 ? n : 'One') + ' more container' + (n > 1 ? 's' : '') + ' to drop each raid.', where: s => nearFeature(s, 'OVERPASS') ? '' : 'no overpass on their streets next time' },
    HARBOR: { name: 'HARBOR', mark: 'H', say: n => 'A raised bridge stays up ' + (n > 1 ? 'three times' : 'twice') + ' as long.', where: s => nearFeature(s, 'BRIDGE') ? '' : 'no bridge on their streets next time' },
    MARKET: { name: 'MARKET', mark: 'M', say: n => (n > 1 ? n + ' roadblocks' : 'One roadblock') + ' in it cost' + (n > 1 ? '' : 's') + ' nothing, each raid.', where: s => mapOf(s).edges.some(e => s.market.streets.includes(e.i) && nearWay(s, e)) ? '' : 'not on their streets next time' },
    POWER: { name: 'POWER STATION', mark: 'P', say: n => (n > 1 ? 'Twice' : 'Once') + ' a raid, a sprung trap is ready again.', where: () => '' },
    GARAGE: { name: 'GARAGE', mark: 'G', say: n => (n > 1 ? n : 'One') + ' more roadblock' + (n > 1 ? 's' : '') + ' in round 1.', where: () => '' },
    RADIO: { name: 'RADIO MAST', mark: 'R', say: n => (n > 1 ? n + ' more traps' : 'One more trap') + ' each raid, only for the DMZ.', where: s => mapOf(s).nodes.some(n => mapOf(s).zone[n.i] === DMZ && nearCorner(s, n.i)) ? '' : 'no DMZ on their streets next time' }
  };
  const SITES = Object.keys(SITE);
  /**
   * Upgrades: each changes a rule, most of them for a price. needs(have, power): whether it can do anything, given the kinds of trap the crew brings and the upgrades you carry.
   */
  const POWER = {
    DOUBLE: { name: 'DOUBLE UP', say: () => 'Two different traps may stand on one corner. They spring together.', needs: h => h.length > 1 },
    NIGHT: { name: 'LONG NIGHT', say: () => 'BLACKOUT reaches ' + LEVERS.NIGHT_REACH + ' blocks for ' + steps(LEVERS.NIGHT_LEN) + ', but they lose only every fourth step.', needs: h => h.includes('DARK') },
    BOOBY: { name: 'BOOBY TRAP', say: () => 'A trap the scout starts to cut springs by itself.', needs: () => true },
    BURN: { name: 'BURNING BLOCKS', say: () => 'A truck that smashes a roadblock is held ' + LEVERS.BURN + '. No roadblock of yours outlasts the raid.', needs: () => true },
    DOOR: { name: 'REVOLVING DOOR', say: () => 'JAM holds nobody. For ' + steps(LEVERS.DOOR) + ' it turns back whoever walks in, ' + blocksOf(LEVERS.DOOR_BACK) + '.', needs: h => h.includes('JAM') },
    PASS: { name: 'PASS IT ON', say: () => 'Units sent back take along everyone they meet. FALSE ORDERS send them ' + LEVERS.PASS + ' block less.', needs: (h, p) => h.includes('ORDERS') || p.includes('DOOR') },
    STICKY: { name: 'STICKY', say: () => 'Held units also hold whoever walks into them. FOAM holds ' + LEVERS.STICKY + ' step less.', needs: h => h.includes('FOAM') },
    LOOSE: { name: 'LOOSE BARRICADES', say: () => 'Move a roadblock ' + times(LEVERS.LOOSE) + ' a round while they walk. You get ' + LEVERS.LOOSE_LESS + ' fewer each round.', needs: () => true },
    CHAIN: { name: 'FALSE CHAIN OF COMMAND', say: () => 'A held commander holds everyone in his voice. A free one is heard ' + LEVERS.VOICE + ' block further.', needs: (h, p) => h.includes('FOAM') || h.includes('JAM') && !p.includes('DOOR') },
    NOMAN: { name: "NO MAN'S LAND", say: () => 'Any number of pieces in the DMZ, and traps there last ' + steps(LEVERS.NOMAN) + ' longer. None within ' + LEVERS.NEAR_SITE + ' blocks of the site.', needs: () => true },
    MINUTE: { name: 'LAST MINUTE', say: () => 'Any number of held pieces while they walk, and ' + LEVERS.MINUTE_MORE + ' more roadblock each round. Planning allows only ' + LEVERS.MINUTE + '.', needs: () => true },
    CRANE: { name: 'CRANE', say: () => 'Every round the container is lifted and can drop again; its street opens. Only the first drop takes somebody out.', needs: () => true }
  };
  // by what each saves alone (node bal.js upgrades): the hard raid's netrun carries the better one
  const WORTH = ['DOUBLE', 'STICKY', 'MINUTE', 'CHAIN', 'LOOSE', 'PASS', 'BURN', 'NIGHT', 'CRANE', 'DOOR', 'NOMAN', 'BOOBY'];
  const POWERS = Object.keys(POWER);
  /** Whether an upgrade can do anything with this roster and what you carry. */
  const useful = (k, crew, power) => POWER[k].needs(kindsOf(crew), power || []);

  /** Who comes, in marching order, with the round each joins in: by raid, kind of raid and seed only, never by what you bring. A HARD raid is the normal one with one special more. */
  function drawColumn(seed, raid, hard) {
    const r = rng(seed * 61 + raid * 17 + 5), list = [], two = deal(['TRUCK', 'BIKE'], 2, r); if (raid === 0) list.push([two[0], 1]); if (raid === 1) list.push([two[0], 0], [two[1], 1 + Math.floor(r() * 2)]);
    if (raid >= 2) { deal(SPECIAL, 3, r).forEach((k, i) => list.push([k, raid === 2 ? i : Math.max(0, i - 1)])); if (raid === 3) list.push([deal(SPECIAL, 1, r)[0], 2]); } if (hard) list.push([raid === 1 ? 'COMMANDER' : deal(['TRUCK', 'BIKE'], 1, rng(seed * 67 + 9))[0], 1]);
    // the last group: two troopers in the first raids, so that round 3 has something in it
    const of = k => list.filter(x => x[0] === k), foot = Array.from({ length: LEVERS.TROOPERS[raid] }, () => ['TROOPER', 0]), last = raid === 0 ? 2 : list.some(x => x[1] === 2) ? 0 : 1;
    return [['SCOUT', 0]].concat(foot.slice(0, 1), of('TRUCK'), foot.slice(1, 2), of('COMMANDER'), foot.slice(2), Array.from({ length: last }, () => ['TROOPER', 2]), of('BIKE'));
  }

  // ---- the streets round one raid ----
  /** The part of the city this raid plays on, with its own corner numbers: what fits the screen round the way, SLACK extra blocks at most. zone and lane: whose each corner and street is. */
  function readMap(d) {
    const L = LEVERS, shut = new Set(d.works), whole = CITY.adj.map(l => l.filter(q => !shut.has(q.e))), ds = far(whole, d.site), from = d.lead[d.lead.length - 1], df = far(whole, from), keep = new Set(d.lead), g = G.groundOf(G.worldOf(d.world), d.held, d.open); ds.forEach((v, n) => { const p = CITY.nodes[n]; if (v + df[n] <= d.way + L.SLACK && p[0] >= d.box[0][0] && p[0] <= d.box[0][1] && p[1] >= d.box[1][0] && p[1] <= d.box[1][1]) keep.add(n); });
    const old = [...keep].sort((a, b) => a - b), ix = new Map(old.map((n, i) => [n, i])), nodes = old.map((n, i) => ({ i, id: 'C' + i, x: CITY.nodes[n][0], y: CITY.nodes[n][1], tunnel: -1, city: n })), edges = []; CITY.edges.forEach(e => { if (ix.has(e.a) && ix.has(e.b)) edges.push({ i: edges.length, a: ix.get(e.a), b: ix.get(e.b), kind: shut.has(e.i) ? 'works' : e.kind, mark: e.mark, via: e.via, city: e.i }); });
    return build(nodes, edges, { entry: ix.get(d.entry), exit: ix.get(d.site), lead: d.lead.map(n => ix.get(n)), joins: d.joins.map(n => ix.get(n)), lines: d.lines, way: d.way, house: d.house, zone: old.map(n => g.corners[n]), lane: edges.map(e => g.streets[e.city]), gates: d.gates.map(e => edges.findIndex(q => q.city === e)) });
  }
  /** Finishes a map from its corners and streets: tunnels, street features and the blocks to the site. The tests build small ones with it. */
  function build(nodes, edges, o) {
    const adj = links(nodes.length, edges), runs = kind => {
      const seen = new Set(), out = []; // connected runs of one kind of street: a tunnel
      edges.forEach(e0 => { if (e0.kind !== kind || seen.has(e0.i)) return; const es = [], ns = new Set(), todo = [e0]; seen.add(e0.i); while (todo.length) { const e = todo.pop(); es.push(e.i); [e.a, e.b].forEach(n => { ns.add(n); adj[n].forEach(l => { if (edges[l.e].kind === kind && !seen.has(l.e)) { seen.add(l.e); todo.push(edges[l.e]); } }); }); } out.push({ edges: es.sort((x, y) => x - y), nodes: [...ns].sort((x, y) => x - y) }); }); return out;
    };
    const tunnels = runs('tunnel'); tunnels.forEach((t, i) => t.nodes.forEach(n => { nodes[n].tunnel = i; })); const features = []; edges.forEach(e => { if (e.kind === 'bridge' || e.kind === 'overpass') features.push({ i: features.length, type: e.kind === 'bridge' ? 'BRIDGE' : 'OVERPASS', edges: [e.i] }); });
    const hops = new Map(), hop = n => { let h = hops.get(n); if (!h) { h = far(adj, n); hops.set(n, h); } return h; };
    return Object.assign({ nodes, edges, adj, tunnels, features, rest: far(adj, o.exit), memo: new Map(), hop, zone: nodes.map(() => YOURS), lane: edges.map(() => YOURS), gates: [] }, o);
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
    const o = Object.assign({ raid: 0, hard: false, power: [], gone: [], world: Math.floor(seed / 10) || 1, crew: ONE_EACH, open: [], standing: { blocks: [], traps: [] }, hq: LEVERS.HQ, auto: false }, opts), r = rng(seed * 43 + 3), L = LEVERS, world = G.worldOf(o.world), held = o.held || world.start, target = o.target === undefined ? G.drawSite(world, held, seed) : o.target;
    const s = {
      seed, raid: o.raid, hard: !!o.hard, auto: !!o.auto, hq: o.hq, power: o.power.slice(), sites: o.sites || sitesOf(world, held), streets: Object.assign(G.drawStreets(world, held, o.open, seed, target, o.base), { world: o.world }), crew: o.crew.slice(), packs: packs(o.crew, seed), who: null, skill: null,
      round: 0, phase: 'crew', ev: 0, start: 0, steps: 0, t: 0, due: [FAR, FAR], marks: [], units: [], blocks: [], traps: [], stock: { blocks: 0, traps: 0 }, kit: {}, placed: { blocks: [], traps: [] }, outside: 0, live: { block: false, trap: false },
      used: [], shut: [], drops: 1, dropped: 0, closedN: {}, closedE: {}, dark: [], doors: [], fired: [], wave: 0, rearmed: false, again: 0, moved: 0, radio: 0, market: { left: 0, streets: [], free: [] }, cards: [], gone: o.gone.slice(), sacrificed: false, fast: 0, seen: {}, ghost: false, safe: false, result: null, undo: [], acts: []
    };
    if (o.raid) s.cards = deal(Object.keys(CARDS).filter(k => !s.gone.includes(k)), 3, r); const count = {}, col = drawColumn(seed, o.raid, o.hard), m = mapOf(s), lead = m.lead, q = rng(seed * 31 + 1); let g = 0, first = true;
    col.forEach((c, i) => {
      count[c[0]] = (count[c[0]] || 0) + 1; const u = { id: i, kind: c[0], no: col.filter(x => x[0] === c[0]).length > 1 ? count[c[0]] : 0, from: c[1], door: c[1] ? m.joins[c[1] - 1] : m.entry, out: false, n: -1, wait: 0, hold: 0, back: 0, turn: 0, wave: 0, trail: null, smash: null, cut: 0 };
      if (!c[1]) { if (!first) g += L.GAP[Math.floor(q() * L.GAP.length)]; first = false; const at = lead.length - 1 - g; if (at >= 0) { u.n = lead[at]; for (let k = 0; k <= at; k++) u.trail = { n: lead[k], p: u.trail }; } else u.wait = -at; } s.units.push(u);
    });
    s.ev = s.start = evidence(s); KINDS.forEach(k => { s.kit[k] = 0; }); s.packs.forEach(p => { p.traps.slice(0, s.auto && p.traps.length > 1 ? p.traps.length - L.AUTO_FEWER : undefined).forEach(k => { s.kit[k]++; s.stock.traps++; }); s.stock.blocks += p.blocks; });
    // when a round begins at the latest, in steps: so that those who come in it can still be there in time by DUE steps
    s.due = [1, 2].map(k => { const l = s.units.filter(u => u.from === k); return l.length ? Math.max(4, s.start - L.DUE[k - 1] - Math.min(...l.map(u => Math.ceil(m.rest[u.door] / speed(cls(u)))))) : FAR; }); s.due[1] = Math.max(s.due[1], 8); s.due[0] = Math.min(s.due[0], s.due[1] - 4);
    // what the sites you hold bring
    const S = s.sites; s.drops += S.FREIGHT || 0; s.again = S.POWER || 0; s.radio = S.RADIO || 0; if (S.MARKET) { const mine = new Set([].concat(...held.filter(d => world.districts[d].kind === 'MARKET').map(d => [].concat(...world.districts[d].lots.map(k => LOTS[k].streets))))); s.market = { left: S.MARKET, streets: m.edges.filter(e => mine.has(e.city) && m.lane[e.i] === YOURS).map(e => e.i), free: [] }; }
    // what stands from earlier raids, as long as it leaves them a way through
    o.standing.blocks.forEach(e => { const k = m.edges.findIndex(x => x.city === e); if (k >= 0 && !noBlock(s, k)) s.blocks = s.blocks.concat(k).sort((a, b) => a - b); }); o.standing.traps.forEach(x => { const n = m.nodes.findIndex(y => y.city === x.n); if (n >= 0 && n !== m.exit && ahead(s, n)) s.traps = s.traps.concat({ n, kind: x.kind, found: false, cool: 0 }).sort(byCorner); });
    s.old = { blocks: s.blocks.slice(), traps: s.traps.map(t => t.n) }; supply(s); s.stock.blocks += L.GARAGE * (S.GARAGE || 0); if (o.who) guard(s, o.who); else if (!s.crew.length) s.phase = 'plan'; /* nobody left to hold it */ return s;
  }
  /** The kinds of site among the districts held, SITE_MOST of each at most. */
  function sitesOf(world, held) { const o = {}; held.forEach(d => { const k = world.districts[d].kind; if (k) o[k] = Math.min(LEVERS.SITE_MOST, (o[k] || 0) + 1); }); return o; }
  const byCorner = (a, b) => a.n - b.n || KINDS.indexOf(a.kind) - KINDS.indexOf(b.kind);
  /** Whether corner n lies on a way at most MARKET_NEAR blocks longer than their quickest. */
  const nearCorner = (s, n) => { const m = mapOf(s); return m.hop(m.lead[m.lead.length - 1])[n] + m.rest[n] <= m.way + LEVERS.MARKET_NEAR; }, nearWay = (s, e) => nearCorner(s, e.a) && nearCorner(s, e.b), nearFeature = (s, type) => { const m = mapOf(s); return m.features.some(f => f.type === type && nearWay(s, m.edges[f.edges[0]])); };
  /** Why a kind of site has nothing to do on these streets, or ''. */
  const siteIdle = (s, kind) => SITE[kind].where(s);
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
  /** What every planning brings on top of what you still have: roadblocks, up to HOLD in hand. The traps are there from the start, for the whole raid. */
  function supply(s) {
    const L = LEVERS, had = s.stock.blocks; s.stock = { blocks: Math.max(had, Math.min(L.HOLD + (has(s, 'MINUTE') ? L.MINUTE_MORE : 0), had + L.ROADBLOCKS + (has(s, 'MINUTE') ? L.MINUTE_MORE : 0) - (has(s, 'LOOSE') ? L.LOOSE_LESS : 0) + (has(s, 'SAPPER') ? L.HOLDER_BLOCKS : 0))), traps: s.stock.traps };
    Object.assign(s, { placed: { blocks: [], traps: [] }, rearmed: false, moved: 0, live: { block: false, trap: false }, undo: [] });
  }
  /** How long (or how far back) a trap works, with your upgrades. */
  function trapLen(s, k, n) { const L = LEVERS, p = q => s.power.includes(q), more = n >= 0 && p('NOMAN') && mapOf(s).zone[n] === DMZ ? L.NOMAN : 0; return more + (k === 'JAM' && p('DOOR') ? L.DOOR : k === 'FOAM' && p('STICKY') ? L.LEN.FOAM - L.STICKY : k === 'ORDERS' && p('PASS') ? L.LEN.ORDERS - L.PASS : k === 'DARK' && p('NIGHT') ? L.NIGHT_LEN : L.LEN[k]); }
  const trapSay = (s, k) => TRAP[k].say(trapLen(s, k), q => s.power.includes(q));
  const bridgeLen = s => LEVERS.BRIDGE * (1 + (s.sites.HARBOR || 0));
  /** How far a commander is heard. */
  const voice = s => LEVERS.COMMAND + (s.power.includes('CHAIN') ? LEVERS.VOICE : 0);

  // ---- the way they take: always the quickest; they go round something shut for a while only if that is quicker than waiting ----
  const cls = u => u.kind === 'TRUCK' ? 'T' : u.kind === 'BIKE' ? 'B' : 'F', speed = c => c === 'B' ? 2 : 1;
  /** Blocks to the site from every corner, with nothing shut for a while; what each street costs (0 = closed to them); next[n]: the usual street from there. */
  function field(s, c) {
    const m = mapOf(s), truck = c === 'T', key = (truck ? 'T' : 'F') + s.blocks.join() + '/' + s.shut.join(), seen = m.memo.get(key); if (seen) return seen;
    const cost = new Uint8Array(m.edges.length), d = new Int16Array(m.nodes.length).fill(FAR); m.edges.forEach((e, i) => { cost[i] = e.kind === 'works' || truck && e.kind === 'alley' ? 0 : 1; }); s.blocks.forEach(e => { if (cost[e]) cost[e] = truck ? 1 + LEVERS.SMASH : 0; }); s.shut.forEach(e => { cost[e] = 0; });
    d[m.exit] = 0; let cur = [m.exit]; while (cur.length) { const nx = []; for (const a of cur) for (const l of m.adj[a]) { const q = cost[l.e]; if (q && d[a] + q < d[l.to]) { d[l.to] = d[a] + q; nx.push(l.to); } } cur = nx; }
    const out = { d, cost, next: new Array(m.nodes.length), ways: new Map() }; if (m.memo.size > 3000) m.memo.clear(); m.memo.set(key, out); return out;
  }
  const flatNext = (m, F, n) => { let b = F.next[n]; if (b !== undefined) return b; b = null; let v = FAR; if (n !== m.exit) for (const l of m.adj[n]) { const q = F.cost[l.e]; if (q && F.d[l.to] + q < v) { v = F.d[l.to] + q; b = l; } } F.next[n] = b; return b; };
  /** next(n, t): the street taken from corner n, t blocks of walking from now (a bike walks 2 a step), or null to wait. at(n, t): the blocks left, waits counted. */
  function planner(s, c) {
    const m = mapOf(s), F = field(s, c), d = F.d, cost = F.cost, cn = s.closedN, ce = s.closedE, v2 = speed(c); let T = 0; for (const k in cn) if (cn[k] > T) T = cn[k]; for (const k in ce) if (ce[k] > T) T = ce[k]; T *= v2;
    if (!T) return { at: n => d[n], next: n => flatNext(m, F, n) };
    const memo = new Map(), open = (l, t) => { if (!cost[l.e]) return false; const k = v2 === 2 ? t >> 1 : t; return !((ce[l.e] || 0) > k) && !((cn[l.to] || 0) > k); };
    const look = (n, t) => { if (t >= T || n === m.exit) return d[n]; const k = n * 64 + t, seen = memo.get(k); if (seen !== undefined) return seen; let v = look(n, t + 1) + 1; for (const l of m.adj[n]) if (open(l, t)) { const q = cost[l.e], w = q + look(l.to, t + q); if (w < v) v = w; } memo.set(k, v); return v; };
    return {
      at: (n, t) => look(n, t || 0),
      // of equally quick ways: walk on along the usual one, then wait, then go round
      next: (n, t) => { t = t || 0; if (t >= T) return flatNext(m, F, n); if (n === m.exit) return null; const best = look(n, t), ok = l => open(l, t) && cost[l.e] + look(l.to, t + cost[l.e]) === best, f = flatNext(m, F, n); if (f && ok(f)) return f; if (look(n, t + 1) + 1 === best) return null; return m.adj[n].find(ok) || null; }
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
  function hears(s, u, but) { if (u.n < 0) return null; let h = null; const far = voice(s); return s.units.find(c => c.kind === 'COMMANDER' && c.id !== u.id && free(c) && !(but && but.includes(c)) && (h = h || mapOf(s).hop(u.n))[c.n] <= far) || null; }
  /** FALSE CHAIN OF COMMAND: those who stand still because the commander they hear is held. A free commander in earshot sets them going again. */
  function frozen(s) { if (!s.power.includes('CHAIN')) return []; const held = s.units.filter(c => c.kind === 'COMMANDER' && !c.out && c.n >= 0 && c.hold > 0); if (!held.length) return []; const m = mapOf(s), far = voice(s); return s.units.filter(u => u.kind !== 'COMMANDER' && !u.out && u.n >= 0 && u.n !== m.exit && !u.hold && held.some(c => m.hop(c.n)[u.n] <= far) && !hears(s, u)); }
  /** Later units wait in their side street until somebody on the map is at least as close to the site as they would be, or until their round is due anyway. */
  function enter(s) {
    let lead = -1;
    for (const u of s.units) {
      if (u.out || u.n >= 0 || u.from > s.round || u.wait > 0) continue;
      if (u.from) { if (s.closedN[u.door]) continue; if (s.t < s.due[u.from - 1]) { if (lead < 0) { const P = plans(s), on = onMap(s); lead = on.length ? Math.min(...on.map(q => P(q).at(q.n, 0))) : 0; } if (planner(s, cls(u)).at(u.door, 0) < lead) continue; } }
      u.n = u.door; u.trail = { n: u.door, p: null };
    }
  }
  function advance(s, ev) {
    const m = mapOf(s), P = plans(s), bl = s.blocks, sh = s.shut, go = [], broken = [], still = frozen(s), up = k => s.power.includes(k); let loose = null; s.t++;
    for (const u of s.units) if (!u.out && u.hold > 0 && u.n >= 0 && hears(s, u)) (loose = loose || []).push(u);
    const through = (u, e) => { broken.push(e); u.smash = null; if (up('BURN') && u.kind === 'TRUCK') { u.hold = LEVERS.BURN; if (ev) ev.push({ type: 'burning', u: u.id }); } };
    for (const u of s.units) {
      if (u.out || u.from > s.round) continue; if (u.n < 0) { if (u.wait > 0) u.wait--; continue; } if (u.n === m.exit || s.dark.length && slowed(s, u.n)) continue;
      if (u.hold > 0) { const l = !!loose && loose.includes(u); if (l && u.hold > 1 && ev) ev.push({ type: 'loose', u: u.id }); u.hold = l ? 0 : u.hold - 1; continue; }
      if (still.length && still.includes(u)) continue;
      const pace = speed(cls(u)), was = u.n;
      if (u.back > 0) { let tr = u.trail; for (let k = 0; k < pace && u.back > 0; k++) { u.back--; const at = tr.n, to = tr.p ? tr.p.n : -1; if (to >= 0 && !s.closedN[to] && m.adj[at].some(x => x.to === to && !sh.includes(x.e) && !s.closedE[x.e])) tr = tr.p; } go.push([u, tr, was, true]); continue; }
      if (u.smash) { const w = { e: u.smash.e, left: u.smash.left - 1 }; u.smash = w; if (w.left <= 0) through(u, w.e); continue; }
      if (u.cut > 0) { if (--u.cut === 0) { const q = s.traps.filter(x => x.n === u.n); if (q.length) { if (ev) ev.push({ type: 'gone', n: u.n, kinds: q.map(x => x.kind) }); s.traps = s.traps.filter(x => !q.includes(x)); } } continue; }
      let n = u.n, tr = null;
      for (let k = 0; k < pace && n !== m.exit; k++) { const l = P(u).next(n, k); if (!l) continue; if (bl.includes(l.e)) { u.smash = { e: l.e, left: LEVERS.SMASH - 1 }; if (ev) ev.push({ type: 'smash', e: l.e, u: u.id }); if (!u.smash.left) through(u, l.e); break; } n = l.to; tr = { n, p: tr || u.trail }; }
      if (tr) go.push([u, tr, was, false]);
    }
    for (const g of go) { g[0].trail = g[1]; g[0].n = g[1].n; }
    // REVOLVING DOOR: whoever walked in is turned back
    if (s.doors.length) for (const g of go) if (!g[3] && s.doors.some(z => z.area.includes(g[0].n) && !z.area.includes(g[2]))) { if (turn(s, [g[0]], LEVERS.DOOR_BACK).length && ev) ev.push({ type: 'door', n: g[0].n, u: g[0].id }); }
    // STICKY: whoever walked into somebody held is held as long
    if (up('STICKY')) for (const g of go) if (!g[3] && !g[0].back) { let h = 0; for (const u of s.units) if (!u.out && u.n === g[0].n && u.hold > h && !go.some(q => q[0] === u)) h = u.hold; if (h) hold(s, g[0], h); }
    // PASS IT ON: whoever is sent back takes along those on its corner and those it met on the street
    if (up('PASS')) for (const g of go) if (g[3]) { const a = g[0], met = s.units.filter(u => u !== a && free(u) && u.wave !== a.wave && (u.n === a.n || go.some(q => q[0] === u && !q[3] && q[2] === a.n && u.n === g[2]))); if (met.length) { const l = turn(s, met, a.turn, a.wave); if (l.length && ev) ev.push({ type: 'along', u: a.id, us: l.map(u => u.id) }); } }
    const trips = []; for (const g of go) { const u = g[0]; if (g[3] || u.back || u.n === g[2] || inDark(s, u.n)) continue; const q = s.traps.filter(x => x.n === u.n && !x.cool); if (!q.length) continue; if (u.kind === 'SCOUT' && !up('BOOBY')) { if (!q[0].found) { s.traps = s.traps.map(x => q.includes(x) ? Object.assign({}, x, { found: true }) : x); u.cut = LEVERS.CUT; if (ev) ev.push({ type: 'found', n: u.n, kinds: q.map(x => x.kind) }); } } else if ((s.auto || u.kind === 'SCOUT') && !trips.includes(u.n)) trips.push(u.n); }
    // BLACKOUT hides a trap from the scout, not its wire from the rest: traps that spring by themselves still do
    if (s.auto) for (const g of go) { const u = g[0]; if (!g[3] && !u.back && u.n !== g[2] && u.kind !== 'SCOUT' && !trips.includes(u.n) && s.traps.some(x => x.n === u.n && !x.cool)) trips.push(u.n); }
    if (broken.length) { s.blocks = s.blocks.filter(x => !broken.includes(x)); if (ev) broken.forEach(e => ev.push({ type: 'smashed', e })); }
    if (anyIn(s.closedN)) s.closedN = tick(s.closedN); if (anyIn(s.closedE)) s.closedE = tick(s.closedE);
    if (s.dark.length) s.dark = s.dark.map(z => Object.assign({}, z, { age: z.age + 1 })).filter(z => z.age < z.len); if (s.doors.length) s.doors = s.doors.map(z => Object.assign({}, z, { len: z.len - 1 })).filter(z => z.len > 0);
    if (s.auto && s.traps.some(x => x.cool)) s.traps = s.traps.map(x => x.cool ? Object.assign({}, x, { cool: x.cool - 1 }) : x);
    for (const n of trips) { const kinds = s.traps.filter(x => x.n === n && !x.cool).map(x => x.kind), hit = spring(s, { trap: n }); if (ev) ev.push({ type: 'sprung', n, kinds, us: hit }); }
    if (s.round < m.lines.length && (s.t >= s.due[s.round] || s.units.some(u => !u.out && u.n >= 0 && m.rest[u.n] <= m.lines[s.round]))) { s.round++; if (up('CRANE')) { s.shut = []; s.dropped = 0; s.used = s.used.filter(f => m.features[f].type === 'BRIDGE'); } let i = 0; s.units.forEach(u => { if (!u.out && u.from === s.round) u.wait = i++; }); } enter(s);
  }
  const tick = c => { const o = {}; for (const k in c) if (c[k] > 1) o[k] = c[k] - 1; return o; };
  /** A copy for looking ahead: nothing done to it touches the raid. Lists that are always replaced, never changed in place, are shared. */
  function copy(s) { const c = Object.assign({}, s); c.units = s.units.map(u => Object.assign({}, u)); ['stock', 'kit', 'seen'].forEach(k => { c[k] = Object.assign({}, s[k]); }); ['used', 'fired', 'gone', 'acts', 'marks'].forEach(k => { c[k] = s[k].slice(); }); c.live = Object.assign({}, s.live); c.placed = { blocks: s.placed.blocks, traps: s.placed.traps }; c.market = Object.assign({}, s.market); c.undo = []; return c; }
  /** With nobody held, turned, cutting or smashing, nothing shut and no trap about to spring by itself, the rest of the raid can be read off the streets: {id: steps}, or null when it cannot. */
  function calm(s) {
    if (anyIn(s.closedN) || anyIn(s.closedE) || s.dark.length || s.doors.length || s.power.includes('CRANE') && s.shut.length) return null; const m = mapOf(s), o = {}, walks = []; let later = false;
    for (const u of s.units) { if (u.out) continue; if (u.from > s.round) { later = true; continue; } if (u.hold || u.back || u.cut || u.smash || u.n < 0 && u.from) return null; const w = walk(s, m, u, spotOf(s, u)); if (!w) return null; w.t0 = u.n < 0 ? Math.max(1, u.wait) : 0; walks.push(w); o[u.id] = w.t0 + w.time; }
    if (!later) return o; let last = 0;
    // when each round begins: somebody crosses its line, or it is due; one round a step
    for (let r = s.round; r < m.lines.length; r++) {
      let at = Math.max(1, s.due[r] - s.t); for (const w of walks) { const t = w.t0 + Math.max(1, w.cross[r]); if (t < at) at = t; } if (at <= last) at = last + 1; last = at; let i = 0;
      for (const u of s.units) { if (u.out || u.from !== r + 1) continue; const w = walk(s, m, u, u.door), t = at + i++; if (!w) return null; if (s.t + t < s.due[r]) { let lead = FAR; for (const q of walks) if (q.t0 <= t) { const v = q.left(t - q.t0); if (v < lead) lead = v; } if (w.blocks < lead) return null; } w.t0 = t; walks.push(w); o[u.id] = t + w.time; }
    }
    return o;
  }
  /** One unit's undisturbed walk from corner n: {time, blocks, cross: steps until each round line, left(t): blocks left after t steps}; null when it meets a roadblock to smash or a trap that springs by itself. */
  function walk(s, m, u, n) {
    const c = cls(u), F = field(s, c), v = speed(c); let w = F.ways.get(n); if (!w) { const ns = [n]; let smash = false; for (let x = n; x !== m.exit;) { const l = flatNext(m, F, x); if (!l) return null; if (F.cost[l.e] > 1) smash = true; x = l.to; ns.push(x); } const end = ns.length - 1, first = (q, v) => { let t = 0; while (m.rest[ns[Math.min(end, v * t)]] > q) t++; return t; }; w = { ns, smash, cross: m.lines.map(q => first(q, 1)), fast: m.lines.map(q => first(q, 2)) }; F.ways.set(n, w); }
    if (w.smash) return null; const len = w.ns.length - 1, B = LEVERS.CUT; if (s.traps.length && (s.auto || u.kind === 'SCOUT' && s.power.includes('BOOBY')) && s.traps.some(q => w.ns.indexOf(q.n) > 0)) return null;
    if (u.kind !== 'SCOUT' || !s.traps.length) return { time: Math.ceil(len / v), blocks: len, cross: v > 1 ? w.fast : w.cross, left: t => Math.max(0, len - v * t) };
    const stops = []; w.ns.forEach((x, i) => { if (i && x !== m.exit && s.traps.some(q => q.n === x && !q.found)) stops.push(i); }); const late = i => B * stops.filter(q => q < i).length;
    return { time: len + late(len), blocks: len, cross: w.cross.map(i => i + late(i)), left: t => { let i = 0; while (i < len && i + 1 + late(i + 1) <= t) i++; return len - i; } };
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
  /**
   * What happens if this much is left: {band, cost: HQ; up: upgrades paid; back: HQ back; drop: upgrades lost; gone: the one who holds the site is lost}.
   * One number for the HQ and one thing more at most. After the last raid an upgrade is worth LAST_PAY HQ and there is none to lose.
   */
  function fate(s, left) {
    const band = bandOf(s, left), last = s.raid >= LEVERS.RAIDS - 1, up = band === 5 ? s.hard ? 2 : 1 : band === 4 && s.hard ? 1 : 0;
    return { band, cost: band === 5 ? 0 : LEVERS.COST[s.hard ? 1 : 0][band], up: last ? 0 : up, back: (s.hard && band === 5 ? LEVERS.BACK : 0) + (last ? up * LEVERS.LAST_PAY : 0), drop: band === 1 && s.hard && !last && s.power.length ? 1 : 0, gone: band === 0 && s.hard && (!!s.who || s.crew.length > 0) };
  }
  /** The evidence bar, from nothing left to everything: [{from, to: how much is left, share: burned, cost, say: what else}], the first for all burned. */
  function zones(s) {
    const ups = n => '+' + n + (n === 1 ? ' UPGRADE' : ' UPGRADES'), most = [0].concat(bandsOf(s).reverse(), s.start);
    return [{ from: 0, to: 0, share: 1 }].concat(most.slice(1).map((to, i) => ({ from: most[i], to, share: i < 4 ? LEVERS.BANDS[3 - i] : 0 }))).map(z => { const f = fate(s, z.to); return Object.assign(z, { cost: f.cost, band: f.band, say: [f.up ? ups(f.up) : '', f.back ? '+' + f.back + ' HQ' : '', f.drop ? 'UPGRADE LOST' : '', f.gone ? (s.who || 'HOLDER') + ' LOST' : ''].filter(x => x).join(', ') }); });
  }
  const save = s => { s.undo.push({ blocks: s.blocks, traps: s.traps, stock: Object.assign({}, s.stock), kit: Object.assign({}, s.kit), placed: Object.assign({}, s.placed), outside: s.outside, radio: s.radio, market: Object.assign({}, s.market) }); };
  function undo(s) { const u = s.phase === 'plan' && s.undo.pop(); if (!u) return 'Nothing to take back.'; Object.assign(s, u); return ''; }
  /** Blocks of walking from the nearest unit on the map to every corner, as the streets stand: behind a roadblock is further away. */
  function walkFrom(s) {
    const m = mapOf(s), at = [...new Set(onMap(s).map(u => u.n))].sort((a, b) => a - b), key = 'W' + at.join() + '/' + s.blocks.join() + '/' + s.shut.join(); let d = m.memo.get(key); if (d) return d;
    const no = new Set(s.blocks.concat(s.shut)); d = far(m.adj, at, e => no.has(e)); if (m.memo.size > 3000) m.memo.clear(); m.memo.set(key, d); return d;
  }
  const ahead = (s, n) => walkFrom(s)[n] >= LEVERS.AHEAD, late = d => (d < 1 ? 'A unit stands here' : 'A unit is 1 block away') + '. Pieces go at least ' + LEVERS.AHEAD + ' blocks of walking from every unit.';
  const noMan = s => s.power.includes('NOMAN'), room = s => noMan(s) ? FAR : LEVERS.OUTSIDE + (s.skill === 'HACKER' ? LEVERS.SCAVENGE : 0) - s.outside;
  /** Why nothing may go on ground of this kind, or ''. extra: places there that do not count. */
  const noGround = (s, z, extra) => z === YOURS ? '' : z === CORP ? 'Corp ground. Pieces go on your own blocks or in the DMZ.' : room(s) < 1 && !extra ? 'No more in the DMZ: ' + (s.outside === 1 ? '1 piece' : s.outside + ' pieces') + ' a raid.' : '';
  const tooNear = (s, d) => noMan(s) && d < LEVERS.NEAR_SITE ? "NO MAN'S LAND: nothing within " + LEVERS.NEAR_SITE + ' blocks of the site.' : '';
  /** Why a roadblock cannot stand on street e, whoever's ground it is, or ''. */
  function noBlock(s, e) {
    const q = mapOf(s).edges[e]; if (!q) return 'No such street.'; if (q.kind === 'works') return 'Closed for works: nobody gets through here.'; if (s.shut.includes(e)) return 'The container shuts this street.'; if (s.blocks.includes(e)) return 'There is a roadblock here.'; { const w = walkFrom(s), d = Math.min(w[q.a], w[q.b]); if (d < LEVERS.AHEAD) return late(d); }
    const was = s.blocks; s.blocks = was.concat(e).sort((a, b) => a - b); const u = sealed(s); s.blocks = was; return u ? u.kind === 'TRUCK' ? 'The truck would have no way through.' : 'That seals the map. They need one way through.' : '';
  }
  /** Why a new roadblock cannot go up on street e, whose ground it is counted in, or ''. */
  const noNewBlock = (s, e) => { const m = mapOf(s), q = m.edges[e]; return noBlock(s, e) || noGround(s, m.lane[e]) || tooNear(s, Math.min(m.rest[q.a], m.rest[q.b])); };
  /** Whether a roadblock on street e would be one the MARKET gives. */
  const gift = (s, e) => s.market.left > 0 && s.market.streets.includes(e);
  const LIVE = 'They walk. One held roadblock and one held trap a round can still go up.', late1 = s => s.power.includes('MINUTE');
  /** Why no roadblock may be placed on street e for want of one, or ''. */
  function noneLeft(s, e) {
    const run = s.phase === 'run'; if (run && s.live.block && !late1(s)) return LIVE; if (!run && late1(s) && s.placed.blocks.length >= LEVERS.MINUTE) return 'LAST MINUTE: only ' + LEVERS.MINUTE + ' roadblocks while you plan. The rest while they walk.';
    return s.stock.blocks > 0 || gift(s, e) ? '' : run ? 'You held no roadblock back.' : 'No roadblock left. Click a new one to take it back.';
  }
  /** What street e says to a new roadblock now: '' when it can go up. */
  const canBlock = (s, e) => noneLeft(s, e) || noNewBlock(s, e);
  /** A roadblock on street e: while you plan, or, once a round, one you held back while they walk. Again on a new one: take it back (planning only). */
  function block(s, e) {
    const run = s.phase === 'run', m = mapOf(s); if (s.phase !== 'plan' && !run) return 'Not now.'; const out = m.lane[e] !== YOURS;
    if (s.blocks.includes(e)) { if (run || !s.placed.blocks.includes(e)) return 'This one stays where it is.'; save(s); s.blocks = s.blocks.filter(x => x !== e); s.placed.blocks = s.placed.blocks.filter(x => x !== e); if (s.market.free.includes(e)) s.market = Object.assign({}, s.market, { left: s.market.left + 1, free: s.market.free.filter(x => x !== e) }); else s.stock.blocks++; if (out) s.outside--; return ''; }
    const no = canBlock(s, e); if (no) return no; const e0 = run && !s.ghost ? eta(s) : 0; if (run) s.live.block = true; else save(s);
    s.blocks = s.blocks.concat(e).sort((a, b) => a - b); s.placed.blocks = s.placed.blocks.concat(e); if (gift(s, e)) s.market = Object.assign({}, s.market, { left: s.market.left - 1, free: s.market.free.concat(e) }); else s.stock.blocks--; if (out) s.outside++;
    if (run && !s.ghost) { s.acts.push({ name: 'a held ROADBLOCK', bought: eta(s) - e0, round: s.round, step: s.steps }); settle(s); } return '';
  }
  /** The traps on corner n; two of them only with DOUBLE UP. */
  const trapsAt = (s, n) => s.traps.filter(t => t.n === n);
  /** Why a new trap cannot go on corner n, whatever else stands there, or ''. */
  const noTrap = (s, n) => { const m = mapOf(s); return !m.nodes[n] ? 'No such corner.' : n === m.exit ? 'This is the site itself.' : !ahead(s, n) ? late(walkFrom(s)[n]) : noGround(s, m.zone[n], s.radio) || tooNear(s, m.rest[n]); };
  /** Whether a trap of this kind may share corner n with the one that stands there. */
  const pairs = (s, n, kind) => { const l = trapsAt(s, n); return s.power.includes('DOUBLE') && l.length === 1 && l[0].kind !== kind && s.kit[kind] > 0; };
  /** A trap of this kind on corner n: while you plan, or once a round one you held back. Again on a new one: take it back (planning only). */
  function trap(s, n, kind) {
    const run = s.phase === 'run', m = mapOf(s); if (s.phase !== 'plan' && !run) return 'Not now.'; const here = trapsAt(s, n), out = m.zone[n] !== YOURS;
    if (here.length && !pairs(s, n, kind)) {
      const old = here.find(t => t.kind === kind) || here.find(t => t.kind === (s.placed.traps.filter(q => q.n === n).pop() || {}).kind) || here[0], i = s.placed.traps.findIndex(x => x.n === n && x.kind === old.kind); if (run || i < 0) return 'This one stays where it is.'; save(s); if (!old.free) { s.kit[old.kind]++; s.stock.traps++; } s.traps = s.traps.filter(t => t !== old);
      if (old.free) s.radio++; else if (out) s.outside--; s.placed.traps = s.placed.traps.filter((_, j) => j !== i); return '';
    }
    if (run && s.live.trap && !late1(s)) return LIVE; 
    if (s.stock.traps < 1) return run ? 'You held no trap back.' : 'No trap left to set. Click a new one to take it back.'; const no = noTrap(s, n); if (no) return no; if (!(s.kit[kind] > 0)) return TRAP[kind] ? 'No ' + TRAP[kind].name + ' left.' : 'Pick a trap first.'; if (run) s.live.trap = true; else save(s);
    const gifted = out && s.radio > 0; s.traps = s.traps.concat(Object.assign({ n, kind, found: false, cool: 0 }, gifted ? { free: true } : {})).sort(byCorner); s.placed.traps = s.placed.traps.concat({ n, kind }); if (gifted) s.radio--; else { s.kit[kind]--; s.stock.traps--; if (out) s.outside++; } return '';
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
  const drives = s => (has(s, 'GUNNER') ? LEVERS.DRIVES : 0) + (s.power.includes('LOOSE') ? LEVERS.LOOSE : 0);
  /** GUNNER or LOOSE BARRICADES: puts roadblock e on street to, while they walk; as far from them as any other. */
  function drive(s, e, to) {
    const most = drives(s); if (s.phase !== 'run' || !most) return 'Roadblocks stay put once they walk.'; if (s.moved >= most) return 'You have moved ' + most + ' this round.'; if (!s.blocks.includes(e)) return 'No roadblock here.'; if (s.blocks.includes(to)) return 'There is a roadblock here.';
    const was = s.blocks, out = mapOf(s).lane[e] !== YOURS && s.outside > 0 ? 1 : 0, e0 = s.ghost ? 0 : eta(s); s.blocks = was.filter(x => x !== e); s.outside -= out; const no = noNewBlock(s, to); if (no) { s.blocks = was; s.outside += out; return no; } s.blocks = s.blocks.concat(to).sort((a, b) => a - b); s.units.forEach(u => { if (u.smash && u.smash.e === e) u.smash = null; }); if (mapOf(s).lane[to] !== YOURS) s.outside++; s.moved++;
    if (!s.ghost) { s.acts.push({ name: 'a moved ROADBLOCK', bought: eta(s) - e0, round: s.round, step: s.steps }); settle(s); } return '';
  }
  /** Whether a sprung trap could be made ready again now, by the FIXER or the POWER STATION. */
  const canAgain = s => s.phase === 'run' && (has(s, 'FIXER') && !s.rearmed || s.again > 0);
  /** The corners with a sprung trap that could be made ready again. */
  const sprungAt = s => [...new Set(s.auto ? s.traps.filter(t => t.cool).map(t => t.n) : s.fired.map(t => t.n).filter(n => !s.traps.some(q => q.n === n)))].sort((a, b) => a - b);
  /** Makes the sprung trap on corner n ready again: the FIXER once a round, a POWER STATION once a raid. */
  function rearm(s, n) {
    if (!has(s, 'FIXER') && !s.sites.POWER) return 'This trap is sprung.'; if (!canAgain(s)) return s.phase === 'run' ? 'You have done that already.' : 'Not now.'; if (!sprungAt(s).includes(n)) return s.traps.some(t => t.n === n) ? 'It is ready already.' : 'Nothing sprung here.';
    if (s.auto) s.traps = s.traps.map(t => t.n === n ? Object.assign({}, t, { cool: 0 }) : t);
    else { const last = s.fired.filter(t => t.n === n).slice(-1)[0].at, l = s.fired.filter(t => t.n === n && t.at === last); s.traps = s.traps.concat(l.map(t => ({ n, kind: t.kind, found: false, cool: 0, again: true }))).sort(byCorner); s.fired = s.fired.filter(t => !l.includes(t)); }
    Object.keys(s.seen).forEach(k => { if (new RegExp('^(in|last|shut|again)' + n + '(/|$)').test(k)) delete s.seen[k]; }); if (has(s, 'FIXER') && !s.rearmed) s.rearmed = true; else s.again--; return '';
  }
  const crane = s => s.power.includes('CRANE'), spent = (s, f) => f.type === 'OVERPASS' ? s.dropped >= s.drops || s.shut.includes(f.edges[0]) : s.used.includes(f.i);
  /** Everything you can still spring: traps as {trap: corner}, street features as {feature: number}. */
  function ready(s) { return (s.auto ? [] : [...new Set(s.traps.map(t => t.n))].map(n => ({ trap: n }))).concat(mapOf(s).features.filter(f => !spent(s, f)).map(f => ({ feature: f.i }))); }
  /** Holds a unit t steps; a trap that throws it holds it twice as long. Returns whether that changed anything. */
  function hold(s, u, t, kind) { if (kind && UNIT[u.kind].marks[kind] === 2) t *= LEVERS.TWICE; if (t <= u.hold) return false; u.hold = t; return true; }
  /** Those of list that can be sent back: no truck, and nobody who hears a free commander (one who is sent back too says nothing). */
  function movable(s, list) { const com = list.filter(u => u.kind === 'COMMANDER' && !hears(s, u, list)); return list.filter(u => u.kind !== 'TRUCK' && !hears(s, u, com)); }
  /** Sends units back n blocks; whatever they were doing is dropped. wave: the order they follow, so that PASS IT ON takes nobody along twice. */
  function turn(s, list, n, wave) { const go = movable(s, list); if (!wave) wave = ++s.wave; go.forEach(u => { u.back = Math.max(n, u.back); u.turn = n; u.wave = wave; u.smash = null; if (u.cut) { u.cut = 0; s.traps = s.traps.map(x => x.n === u.n ? Object.assign({}, x, { found: false }) : x); } }); return go; }
  /** The unit under a street the container would fall on: of those whose next block it is a truck, bike or commander first. */
  function crushed(s, f) { if (crane(s) && s.fell) return undefined; const l = under(s, f.edges[0]); return l.find(u => SPECIAL.includes(u.kind)) || l[0]; }
  /** The units whose next block is street e, held ones too. */
  function under(s, e) { const q = mapOf(s).edges[e], on = onMap(s).filter(u => u.n === q.a || u.n === q.b); if (!on.length) return on; const P = plans(s); return on.filter(u => !u.back && !u.cut && (u.smash ? u.smash.e : (P(u).next(u.n, 0) || {}).e) === e); }
  /** Would shutting this for len steps be in anyone's way? Returns '' or why not. off is said when nobody's way leads through it. only: those it works on. */
  function inWay(s, test, len, off, only) {
    const m = mapOf(s), P = plans(s); let some = false;
    for (const u of live(s)) { if (only && !only(u)) continue; const cost = field(s, cls(u)).cost, v = speed(cls(u)), late = Math.max(0, u.wait) + u.hold + 2 * u.back / v + u.cut; let n = spotOf(s, u), t = 0; while (n !== m.exit && t < 300) { const l = P(u).next(n, t); if (!l) { t++; continue; } t += cost[l.e]; n = l.to; if (test(n, l.e)) { some = true; if (t / v + late <= len) return ''; break; } } }
    return some ? 'Too early: it would be open again before they get there.' : off;
  }
  const reach = (s, t) => area(mapOf(s), t.n, t.kind === 'DARK' && s.power.includes('NIGHT') ? LEVERS.NIGHT_REACH : LEVERS.REACHES[t.kind]);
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
      const f = m.features[x.feature]; if (!f) return 'Nothing here.'; if (f.type === 'BRIDGE') return s.used.includes(f.i) ? 'This bridge has been raised once already.' : inWay(s, (n, e) => f.edges.includes(e), bridgeLen(s), 'Nobody is heading for this bridge.');
      if (spent(s, f)) return s.shut.includes(f.edges[0]) ? 'The container is down here.' : crane(s) ? 'The container is down. It is lifted next round.' : 'No container left.'; const u = crushed(s, f), no = u ? '' : inWay(s, (n, e) => e === f.edges[0], FAR, 'Nobody is heading down this street.'); return no || (seals(s, f) ? 'That would leave them no way through.' : '');
    }
    const l = trapsAt(s, x.trap); if (!l.length) return 'Nothing here.'; if (s.auto) return l[0].cool ? 'Ready again in ' + steps(l[0].cool) + '.' : 'This one springs by itself when somebody walks into it.'; const no = l.map(t => whyNot(s, t)); return no.includes('') ? '' : no[0];
  }
  function whyNot(s, t) {
    const a = reach(s, t), on = onMap(s).filter(u => a.includes(u.n)), get = on.length ? caught(s, t) : on, turns = t.kind === 'JAM' && gateLike(s, t.kind);
    if (gateLike(s, t.kind) || t.kind === 'JAM' && !on.length) return inWay(s, n => a.includes(n), trapLen(s, t.kind, t.n), 'Nobody is heading through here.', turns ? u => u.kind !== 'TRUCK' && !hears(s, u) : null); if (!on.length) return a.length > 1 ? 'Nobody is in reach yet.' : 'Nobody is on this corner yet.';
    if (!get.length) return on.every(u => u.kind === 'TRUCK') ? 'The truck is too heavy to send back.' : 'They hear the commander and will not turn back. Hold it first.';
    if (t.kind === 'FOAM' && !on.some(u => (UNIT[u.kind].marks.FOAM === 2 ? LEVERS.TWICE : 1) * trapLen(s, 'FOAM', t.n) > u.hold)) return 'They are held that long already.';
    if (t.kind === 'ORDERS' && get.every(u => u.back >= trapLen(s, 'ORDERS', t.n))) return 'They are walking back already.'; return '';
  }
  /** Springs x with no checks and no report (the bots look ahead with this). Returns the ids of the units it touched. */
  function spring(s, x) {
    const m = mapOf(s), hit = [], shutFor = (o, ks, t) => { const c = Object.assign({}, o); ks.forEach(k => { c[k] = Math.max(t, c[k] || 0); }); return c; }, add = u => { if (!hit.includes(u.id)) hit.push(u.id); };
    if (x.feature !== undefined) {
      const f = m.features[x.feature], e0 = f.edges[0]; s.used.push(f.i); if (f.type === 'BRIDGE') { s.closedE = shutFor(s.closedE, f.edges, bridgeLen(s)); return hit; }
      const u = crushed(s, f); if (u) { u.out = true; hit.push(u.id); } s.fell = true; s.dropped++; s.shut = s.shut.concat(e0); s.blocks = s.blocks.filter(e => e !== e0); s.units.forEach(q => { if (q.smash && q.smash.e === e0) q.smash = null; }); return hit;
    }
    const l = s.traps.filter(q => q.n === x.trap && !q.cool).sort((a, b) => ORDER.indexOf(a.kind) - ORDER.indexOf(b.kind)); if (!l.length) return hit;
    if (s.auto) s.traps = s.traps.map(q => l.includes(q) ? Object.assign({}, q, { cool: LEVERS.COOL, found: false }) : q); else { const at = s.steps + '/' + s.fired.length; s.traps = s.traps.filter(q => !l.includes(q)); l.forEach(t => s.fired.push({ n: t.n, kind: t.kind, at })); }
    s.units.forEach(u => { if (u.n === x.trap) u.cut = 0; });
    l.forEach(t => {
      const a = reach(s, t), L = trapLen(s, t.kind, t.n), on = caught(s, t); if (t.kind === 'JAM' && gateLike(s, 'JAM')) { s.doors = s.doors.concat({ n: t.n, area: a, len: L }); return; }
      if (t.kind === 'JAM' || t.kind === 'FIRE') s.closedN = shutFor(s.closedN, a, L); if (t.kind === 'JAM' || t.kind === 'FOAM') on.forEach(u => { if (hold(s, u, L, t.kind)) add(u); }); if (t.kind === 'ORDERS') turn(s, on, L).forEach(add);
      if (t.kind === 'DARK') { s.dark = s.dark.concat({ n: t.n, area: a, age: 0, len: L, every: s.power.includes('NIGHT') ? LEVERS.NIGHT_EVERY : 2 }); on.forEach(add); }
    }); return hit;
  }
  /** The raid is over with this much left. stayed: the one who held the site stayed behind and is lost, whatever the band says. */
  /** Staying behind only saves the HQ: it pays no upgrade and no HQ. */
  const STAYED = { gone: true, up: 0, back: 0 };
  function over(s, stayed) { s.phase = 'done'; s.marks.push(s.steps); s.result = Object.assign({ clean: s.ev <= 0, left: s.ev, late: s.safe, stayed: !!stayed }, fate(s, s.ev), stayed ? STAYED : {}); }
  /** STAY BEHIND: what leaving now and what staying would come to, {leave, stay}: each {left, and what fate says}. */
  const choice = s => { const left = Math.max(0, s.ev - LEVERS.STAY); return { leave: Object.assign({ left: s.ev }, fate(s, s.ev)), stay: Object.assign({ left }, fate(s, left), STAYED) }; };
  /** Whether there is anything to ask: the operative would get out, staying changes what is lost, and after the last raid only if it saves the HQ. */
  function mayStay(s) { if (!s.who || s.ev <= 0) return false; const c = choice(s); if (c.leave.gone || c.stay.band === c.leave.band) return false; return s.raid < LEVERS.RAIDS - 1 || s.hq <= c.leave.cost && s.hq > c.stay.cost; }
  /** The answer when they stand at the site: yes burns STAY more and loses the operative for good. */
  function stay(s, yes) { if (s.phase !== 'stay') return 'Not now.'; if (yes) s.ev = Math.max(0, s.ev - LEVERS.STAY); over(s, !!yes); return ''; }
  const named = (s, x) => x.feature !== undefined ? mapOf(s).features[x.feature].type === 'BRIDGE' ? 'RAISED BRIDGE' : 'CONTAINER' : trapsAt(s, x.trap).map(t => TRAP[t.kind].name).join(' and ');
  /**
   * What an act did. hits: everybody it touched, [{u, held, back, out, dark}] with their own numbers; lost: how much later each unit gets to the site; bought: how much later the first one does.
   * The line names all who were hit, with their steps, then who else comes later, then what it bought.
   */
  function measure(s, act, name) {
    const a0 = arrivals(s), e0 = eta(s), us = live(s), was = us.map(u => ({ hold: u.hold, back: u.back })), z0 = s.dark.length, ids = act(), a1 = arrivals(s), e1 = eta(s), dark = s.dark.slice(z0), hits = [], lost = {};
    us.forEach((u, i) => { if (u.out) { hits.push({ u: u.id, out: true }); return; } const h = {}, deaf = u.hold > was[i].hold && !!hears(s, u); if (u.hold > was[i].hold) h.held = deaf ? 1 : u.hold; if (u.back > was[i].back) h.back = u.back; if (dark.some(z => z.area.includes(u.n))) h.dark = true; if (Object.keys(h).length) hits.push(Object.assign({ u: u.id, deaf }, h)); });
    us.forEach(u => { if (!u.out) lost[u.id] = a1[u.id] - a0[u.id]; }); const bought = e1 - e0, by = {};
    hits.forEach(h => { const l = []; if (h.out) l.push('out'); if (h.held) l.push('held ' + h.held + (h.deaf ? ', then the commander calls them on' : '')); if (h.back) l.push((h.held ? 'then ' : '') + 'back ' + h.back); if (h.dark) l.push('in the dark'); const k = l.join(', '); (by[k] = by[k] || []).push(s.units[h.u]); });
    const first = Object.keys(by).map(k => names(by[k]) + ': ' + k + '. ').join(''), rest = us.filter(u => !u.out && lost[u.id] > 0 && !hits.some(h => h.u === u.id)), late = rest.map(u => lost[u.id]), most = Math.max(...late), least = Math.min(...late);
    const line = name + '. ' + first + (rest.length ? names(rest) + (rest.length > 1 ? ' come ' : ' comes ') + (least < most ? least + ' to ' : '') + most + ' later. ' : '') + (bought > 0 ? 'You gain ' + steps(bought) + '.' : 'The first one comes no later.');
    return { name, bought, lost, hits, hit: ids, also: rest.map(u => u.id), out: (hits.find(h => h.out) || { u: -1 }).u, line };
  }
  /** Springs a trap or a street feature. Returns {err} or the report. */
  function fire(s, x) {
    const e = why(s, x); if (e) return { err: e }; const name = named(s, x), kinds = x.trap === undefined ? [] : trapsAt(s, x.trap).map(t => t.kind);
    const say = kinds.map(k => k === 'FIRE' ? 'Its corner is shut for ' + steps(trapLen(s, k, x.trap)) + '. ' : gateLike(s, k) ? 'For ' + steps(trapLen(s, k, x.trap)) + ' it turns back whoever walks in. ' : '').join('') || (name === 'CONTAINER' ? 'The street is shut. ' : name === 'RAISED BRIDGE' ? 'Shut for ' + steps(bridgeLen(s)) + '. ' : '');
    const r = measure(s, () => spring(s, x), name); if (say) r.line = r.line.replace(name + '. ', name + '. ' + say); Object.assign(r, x, { kinds }); s.acts.push({ name, bought: r.bought, round: s.round, step: s.steps }); settle(s); return r;
  }
  /** Destroys one of the three cards for its effect; once a raid. */
  function sacrifice(s, k) {
    if (s.phase !== 'run') return { err: 'Only while they are on the streets.' }; if (s.sacrificed) return { err: 'One card a raid.' }; if (!s.cards.includes(k)) return { err: 'Not in your hand.' }; const bridge = f => mapOf(s).features[f].type === 'BRIDGE'; if (k === 'REWIRE' && !s.fired.length && !s.traps.some(t => t.cool) && !s.used.some(bridge)) return { err: 'You have sprung nothing yet.' };
    const r = measure(s, () => {
      const us = onMap(s); if (k === 'SPIKE') return us.map(u => { u.hold += LEVERS.CARD_HOLD; return u.id; }); if (k === 'GHOST') return turn(s, us, LEVERS.CARD_BACK).map(u => u.id); if (k === 'KILL') { const f = front(s); if (!f) return []; f.out = true; return [f.id]; }
      if (k === 'OVERCLOCK') s.fast = LEVERS.CARD_FAST; else { s.traps = s.traps.map(t => t.cool ? Object.assign({}, t, { cool: 0 }) : t).concat(s.fired.filter((t, i) => !s.traps.some(q => q.n === t.n) && s.fired.findIndex(q => q.n === t.n) <= i && s.fired.findIndex(q => q.n === t.n && q.kind === t.kind) === i).map(t => ({ n: t.n, kind: t.kind, found: false, cool: 0 }))); s.traps = s.traps.filter((t, i) => { const l = s.traps.filter(q => q.n === t.n); return l.indexOf(t) < (s.power.includes('DOUBLE') ? 2 : 1); }).sort(byCorner); s.fired = []; s.seen = {}; s.used = s.used.filter(f => !bridge(f)); } return [];
    }, CARDS[k].name);
    if (k === 'OVERCLOCK') r.line = 'OVERCLOCK. The next ' + steps(LEVERS.CARD_FAST) + ' burn double.'; if (k === 'REWIRE') r.line = 'REWIRE. Everything you used is ready again.';
    s.sacrificed = true; s.gone.push(k); r.card = k; r.kinds = []; s.acts.push({ name: CARDS[k].name, bought: k === 'OVERCLOCK' ? LEVERS.CARD_FAST : r.bought, round: s.round, step: s.steps }); settle(s); return r;
  }
  /** The unit that would reach the site first. */
  function front(s) { const a = arrivals(s); return live(s).sort((x, y) => a[x.id] - a[y.id] || x.id - y.id)[0]; }
  /** One step: evidence burns, everyone moves. When a round begins, time stops for the next planning. Returns what happened. */
  function step(s) {
    if (s.phase !== 'run') return []; const ev = [], m = mapOf(s), was = s.round; s.steps++; s.ev = Math.max(0, s.ev - (s.fast > 0 ? 2 : 1)); if (s.fast > 0) s.fast--;
    advance(s, ev); if (s.ev <= 0) { over(s); ev.push({ type: 'clean' }); return ev; } if (onMap(s).some(u => u.n === m.exit)) { if (!s.ghost && mayStay(s)) { s.phase = 'stay'; ev.push({ type: 'stay' }); } else over(s); ev.push({ type: 'site' }); return ev; }
    if (settle(s)) { ev.push({ type: 'safe' }); return ev; } if (s.round > was && !s.ghost) { ev.push({ type: 'line', round: s.round }); s.marks.push(s.steps); supply(s); s.phase = 'plan'; } return ev;
  }

  // ---- what RUN stops for ----
  /**
   * What there is to see now: [{key, n, x, last, say}]. A group or a special in a trap, the last chance for each of them, what would buy time, those about to walk under the container, and what opens next step with two or more waiting.
   * A key stops RUN once, or again when its n goes up. Traps that spring by themselves are never news.
   */
  function watch(s) {
    if (s.phase !== 'run') return []; let was = -1, c = null; const o = [], P = plans(s), lead = front(s), e0 = () => was < 0 ? was = eta(s) : was, buys = x => { const q = copy(s); spring(q, x); return eta(q) > e0(); }, soon = () => { if (!c) { c = copy(s); advance(c); } return c; };
    // the street each unit takes next; none while a roadblock still stands before it
    const m = mapOf(s), on = onMap(s), next = new Map(on.map(u => [u, !u.back && !u.hold && !u.cut && !u.smash ? P(u).next(u.n, 0) : null])), at = u => { const l = next.get(u); return l && !s.blocks.includes(l.e) ? l : null; }, first = lead && lead.n >= 0 ? at(lead) : null, special = u => SPECIAL.includes(u.kind), big = l => l.length >= LEVERS.BUNCH || l.some(special), are = l => l.length > 1 ? ' are' : ' is';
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
      const e = f.edges[0], box = f.type === 'OVERPASS', go = on.filter(u => { const l = at(u); return l && l.e === e; }), x = { feature: f.i }; if (!go.length || spent(s, f)) return; const many = go.length >= LEVERS.CROWDED, who = box ? go.filter(special) : []; if (!many && !who.length && !go.includes(lead) || why(s, x) || !many && !who.length && !buys(x)) return;
      const hit = box ? crushed(s, f) : null, say = names(go) + are(go) + (box ? ' about to walk under a container.' + (hit ? ' It would hit ' + unitName(hit) + '.' : '') : ' about to cross this bridge.');
      if (who.length) who.forEach(u => o.push({ key: 'under' + e + '/' + u.id, n: 1, x, last: true, say })); else o.push({ key: 'street' + (box ? 'C' + s.round : f.i) + (many ? '/' : ''), n: 1, x, last: true, say });
    });
    // a shut corner, street or bridge opens next step with a crowd before it, and there is something left to use
    if (!s.auto && (anyIn(s.closedN) || anyIn(s.closedE)) && (inHand(s) || !s.sacrificed && s.cards.length || ready(s).some(x => !why(s, x)))) {
      const wait = on.filter(u => !u.back && !u.hold && !u.cut && !u.smash && u.n !== m.exit && !next.get(u)), says = (key, x, us) => { if (us.length >= LEVERS.BUNCH) o.push({ key, n: 1, x, last: true, say: names(us) + ' wait here. It opens next step.' }); };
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
    if (s.phase !== 'run' || s.ev <= (s.fast > 0 ? 2 : 1)) return null; const m = mapOf(s); if (!onMap(s).some(u => m.rest[u.n] <= 2)) return null; const c = copy(s), e0 = eta(s), buys = x => { const q = copy(s); spring(q, x); return eta(q) > e0; }; advance(c); const u = onMap(c).find(q => q.n === m.exit); if (!u) return null;
    const left = ready(s).filter(x => x.trap !== undefined && !why(s, x) && buys(x)).map(x => named(s, x)); if (m.features.some(f => !spent(s, f) && !why(s, { feature: f.i }) && buys({ feature: f.i }))) left.push('the street'); if (canAgain(s) && sprungAt(s).length) left.push('a trap to make ready again'); if (!s.sacrificed && s.cards.length) left.push('a card');
    return left.length ? { u: s.units.find(q => q.id === u.id), left } : null;
  }
  const handBlock = s => (s.stock.blocks > 0 || s.market.left > 0) && (!s.live.block || late1(s)), handTrap = s => s.stock.traps > 0 && (!s.live.trap || late1(s));
  /** What you held back and can still place this round, in words. */
  const inHand = s => [handBlock(s) ? 'a roadblock' : '', handTrap(s) ? 'a trap' : ''].filter(x => x).join(' and ');
  /** After a step: what RUN stops for, told once: [{say, x}]. Empty = walk on. */
  function halt(s, ev) {
    if (s.phase !== 'run') return [];
    // someone who was held and walks up again is a new thing: what he is about to walk into is told again
    const w = watch(s); Object.keys(s.seen).forEach(k => { if (/^(shut|street\d|last|open)/.test(k) && !w.some(q => q.key === k)) delete s.seen[k]; }); const l = news(s, w); tell(s, l);
    if (!s.auto) ev.forEach(e => { const T = e.kinds ? e.kinds.map(k => TRAP[k].name).join(' and ') : ''; if (e.type === 'gone') l.unshift({ key: 'gone', x: { trap: e.n }, bad: true, say: 'The scout cut your ' + T + '. It is gone.' }); if (e.type === 'found') l.unshift({ key: 'found', x: { trap: e.n }, say: 'The scout stops to cut your ' + T + '. Spring it within ' + steps(LEVERS.CUT) + ', or it is gone.' }); });
    if (!s.seen['held' + s.round]) { const b = heldBack(s); if (b && b.v >= LEVERS.WORTH_A_STOP) { s.seen['held' + s.round] = 1; l.push({ key: 'held', x: { trap: s.units[b.u].n }, say: 'A roadblock just ahead of ' + unitName(s.units[b.u]) + ' would send it the long way round. You still hold one.' }); } }
    const d = door(s); if (d && s.told !== s.steps) { s.told = s.steps; l.unshift({ key: 'door', x: { trap: mapOf(s).exit }, say: unitName(d.u) + ' walks in next step. Still yours to use: ' + d.left.join(', ') + '.' }); } return l.filter((w, i) => l.findIndex(q => q.say === w.say) === i);
  }
  /** What can be sprung with something to catch or shut right now. */
  function contact(s) { const o = [], got = {}; watch(s).forEach(w => { const k = JSON.stringify(w.x); if (!got[k] && !why(s, w.x)) { got[k] = true; o.push(w.x); } }); return o; }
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
   * A campaign: {held: districts you hold, open: sites lost clean, contested ground now, crew: operatives [{sign, kind}], standing: pieces on ground you kept, next: the district raided next, hard: what the netrun drew,
   * base: where they start next, runs: the netruns on offer}. jump: start at raid 3, as if two raids and two netruns were behind you. auto: traps spring by themselves.
   */
  function newCampaign(seed, jump, auto) {
    const c = { seed, auto: !!auto, raid: 0, power: [], gone: [], hq: LEVERS.HQ, held: G.worldOf(seed).start.slice(), open: [], crew: drawCrew(seed), signs: LEVERS.CREW, hard: false, base: null, standing: { blocks: [], traps: [] }, results: [], net: 0, gains: 0, dealt: 0, offer: [], runs: [], next: -1, phase: 'raid', s: null }; c.next = targetOf(c);
    if (jump) { for (let k = 0; k < 2; k++) { c.held = c.held.filter(d => d !== c.next); c.raid++; c.next = targetOf(c); offerRuns(c); if (k < 1) take(c, c.runs.find(q => q.power) || c.runs[0]); } c.runs = []; c.gains = LEVERS.JUMP_PICKS; c.phase = 'gain'; offerPicks(c); } else { firstStreets(c); openRaid(c); } return c;
  }
  /** The streets of raid 1: drawn again until the trick it teaches works on them and one roadblock costs them a real way round; else the best draw. */
  const FIRST = new Map();
  function firstStreets(c) {
    const had = FIRST.get(c.seed); if (had) { c.base = had; return; } const L = LEVERS, w = G.worldOf(c.seed); let best = null, top = -1; for (let k = 0; k < L.LESSON_TRIES; k++) { c.base = G.drawBase(w, c.held, c.open, raidSeed(c.seed, 0) + k * 100003, c.next); const s = raidOf(c), b = bestStreet(s), l = b && b.v >= L.LESSON[1] - 1 ? lesson(s) : null, v = Math.min(L.LESSON[0], l ? l.bought : 0) + Math.min(L.LESSON[1], b ? b.v : 0) - (s.streets.out < s.streets.way - s.streets.lines[0] ? 0 : 99); if (v > top) { top = v; best = c.base; } if (v >= L.LESSON[0] + L.LESSON[1]) break; } c.base = best; FIRST.set(c.seed, best);
  }
  const signOf = (seed, i) => deal(SIGNS, SIGNS.length, rng(seed * 47 + 23))[i % SIGNS.length];
  /** Three operatives: a HACKER to send them back, one who can shut a corner, and one more. So raid 1 can teach the trick. */
  function drawCrew(seed) { const r = rng(seed * 73 + 31), l = ['HACKER', deal(['SAPPER', 'GUNNER'], 1, r)[0], deal(CLASSES, 1, r)[0]]; return deal(l, LEVERS.CREW, r).map((k, i) => ({ sign: signOf(seed, i), kind: k })); }
  const targetOf = c => G.drawSite(G.worldOf(c.seed), c.held, raidSeed(c.seed, c.raid));
  /** The next raid as the campaign stands. The map's preview uses the same. In raid 1 your first operative holds the site: nothing to choose before the first street. */
  const raidOf = (c, but) => newRaid(raidSeed(c.seed, c.raid), Object.assign({ raid: c.raid, hard: c.hard, power: c.power, gone: c.gone, world: c.seed, held: c.held, open: c.open, target: c.next, base: c.base, crew: c.crew, who: c.raid ? null : c.crew[0].sign, standing: c.standing, hq: c.hq, auto: c.auto }, but));
  function openRaid(c) { c.phase = 'raid'; c.runs = []; c.offer = []; c.s = raidOf(c); }
  /** Three upgrades you do not have and that work with your roster. */
  function offerPicks(c) { c.offer = deal(POWERS.filter(k => !c.power.includes(k) && useful(k, c.crew, c.power)), 3, rng(c.seed * 53 + c.raid * 11 + c.dealt++ * 3 + 7)); }
  /**
   * Where they start next, and three corp districts beside your ground: [{d, wins: districts it adds, size: blocks, back: how many of those you left clean, kind: what site it is, hard, power, recruit}].
   * The richest draws the HARD raid and carries the better upgrade, the poorest a NORMAL one. With a free place in the crew one of them may bring a recruit instead of an upgrade.
   */
  function offerRuns(c) {
    const L = LEVERS, r = rng(c.seed * 59 + c.raid * 23 + 11), w = G.worldOf(c.seed); c.base = G.drawBase(w, c.held, c.open, raidSeed(c.seed, c.raid), c.next, true);
    const l = c.base.runs.map(d => { const wins = G.wins(w, c.held, c.open, d), size = n => n.reduce((a, i) => a + w.districts[i].size, 0); return { d, wins, size: size(wins), back: size(wins.slice(1)), kind: w.districts[d].kind, hard: false, power: null, recruit: null }; }), rich = l.slice().sort((a, b) => b.size - a.size || a.d - b.d); rich.forEach((q, i) => { q.hard = i === 0 && l.length > 1 || i > 0 && i < rich.length - 1 && r() < 0.5; });
    const free = L.CREW_MAX - c.crew.length, some = free > 0 && (r() < L.RECRUIT || c.crew.length < 2) ? l[Math.floor(r() * l.length)] : null; if (some) some.recruit = { sign: signOf(c.seed, c.signs), kind: deal(CLASSES, 1, r)[0] };
    const ups = deal(POWERS.filter(k => !c.power.includes(k) && useful(k, c.crew, c.power)), l.length, r).sort((a, b) => WORTH.indexOf(a) - WORTH.indexOf(b)); rich.slice().sort((a, b) => b.hard - a.hard).filter(q => !q.recruit).forEach(q => { q.power = ups.shift() || null; }); c.runs = l;
  }
  /** What a netrun changes on the map and in the crew; with power false not its upgrade. */
  function take(c, q, power) { const g = G.after(G.worldOf(c.seed), c.held, c.open, q.d); c.held = g.held; c.open = g.open; c.hard = q.hard; if (q.recruit) { c.crew = c.crew.concat(q.recruit); c.signs++; } if (power !== false && q.power) c.power = c.power.concat(q.power); }
  /** The way the first units would take in the raid after netrun i: {way: corners, streets: both in city numbers, own: how many blocks of it are yours, idle: why its kind of site has nothing to do there, or ''}. Read from the very raid that would follow. */
  function preview(c, i) { const z = Object.assign({}, c); take(z, c.runs[i], false); const s = raidOf(z); return Object.assign(wayOf(s), { idle: siteIdle(s, c.runs[i].kind) }); }
  function wayOf(s) { const m = mapOf(s), ns = route(s, { kind: 'TROOPER', n: m.entry, door: m.entry }), es = ns.slice(1).map((n, i) => m.adj[ns[i]].find(l => l.to === n).e); return { way: ns.map(n => m.nodes[n].city), streets: es.map(e => m.edges[e].city), own: ns.filter(n => m.zone[n] === YOURS).length - 1 }; }
  /** What your netruns cost the HQ before this raid: a stand-in for the rest of the campaign. It never takes the last of the HQ: a campaign is lost in a raid, not between two. */
  const netrun = (seed, raid) => Math.floor(rng(seed * 71 + raid * 29 + 3)() * (LEVERS.NETRUN + 1)), netCost = c => Math.max(0, Math.min(c.hq - 1, netrun(c.seed, c.raid)));
  /** How many blocks you hold, your HQ's included. */
  const blocksHeld = c => { const w = G.worldOf(c.seed); return [w.home].concat(c.held).reduce((n, d) => n + w.districts[d].size, 0); }, siteKind = (c, d) => G.worldOf(c.seed).districts[d].kind;
  /**
   * Takes the finished raid into the campaign. The site is lost with everything that stands there, and with it what it brought; burned clean, its blocks are contested ground (the DMZ), otherwise the corp's. What stands on ground you keep is there next time.
   * What is left decides the rest, by the bands on the evidence bar (fate). HQ 0 ends the campaign.
   */
  function closeRaid(c) {
    const s = c.s, f = s && s.result; if (c.phase !== 'raid' || !s || s.phase !== 'done') return 'Not now.'; const m = mapOf(s), t = s.streets.target; c.hq = Math.max(0, c.hq - f.cost); if (c.hq > 0) c.hq = Math.min(Math.max(c.hq, LEVERS.HQ), c.hq + f.back); c.held = c.held.filter(d => d !== t); if (f.clean) c.open = c.open.concat(t);
    const g = G.groundOf(G.worldOf(c.seed), c.held, c.open), here = k => m.edges.some(e => e.city === k), at = k => m.nodes.some(n => n.city === k);
    c.standing = { blocks: s.power.includes('BURN') ? [] : c.standing.blocks.filter(e => !here(e)).concat(s.blocks.map(e => m.edges[e].city)).filter(e => g.streets[e] === YOURS), traps: c.standing.traps.filter(q => !at(q.n)).concat(s.traps.map(q => ({ n: m.nodes[q.n].city, kind: q.kind }))).filter(q => g.corners[q.n] === YOURS) };
    const lost = f.drop ? c.power[c.power.length - 1] : null; if (lost) c.power = c.power.slice(0, -1); if (f.gone) c.crew = c.crew.filter(q => q.sign !== s.who);
    c.results.push(Object.assign({ raid: c.raid, hard: s.hard, net: 0, steps: s.steps, who: s.who, kind: s.skill, took: lost, site: t, brought: siteKind(c, t), held: blocksHeld(c) }, f)); c.gone = s.gone.slice(); c.raid++; c.gains = f.up; c.net = 0; c.base = null;
    if (c.raid >= LEVERS.RAIDS || c.hq <= 0) { c.gains = 0; c.phase = 'end'; return ''; } c.next = targetOf(c); if (c.gains > 0) { c.phase = 'gain'; offerPicks(c); if (c.offer.length) return ''; } toMap(c); return '';
  }
  /** With no district left that fits a netrun the next raid simply comes. */
  function toMap(c) { c.offer = []; c.gains = 0; c.phase = 'map'; offerRuns(c); if (!c.runs.length) openRaid(c); }
  /** Adds an upgrade; with MAX_PICKS in hand it replaces drop. Returns why not, or ''. */
  function gain(c, k, drop) { if (c.power.length >= LEVERS.MAX_PICKS) { if (!c.power.includes(drop)) return 'You carry ' + LEVERS.MAX_PICKS + '. Choose the one it replaces.'; c.power = c.power.map(x => x === drop ? k : x); } else c.power = c.power.concat(k); return ''; }
  /** Takes upgrade k, paid by a raid. No k: keep what you have. */
  function pick(c, k, drop) { if (c.phase !== 'gain') return 'Not now.'; if (k) { if (!c.offer.includes(k)) return 'Not on offer.'; const no = gain(c, k, drop); if (no) return no; } c.gains--; if (c.gains > 0) offerPicks(c); if (c.gains < 1 || !c.offer.length) toMap(c); return ''; }
  /** Takes netrun i of the three: its blocks and its upgrade or recruit are yours, what the netruns cost comes off the HQ, and the raid it drew begins. drop: the upgrade that makes room; 'none' leaves the new one. */
  function run(c, i, drop) {
    if (c.phase !== 'map') return 'Not now.'; const q = c.runs[i]; if (!q) return 'Not on offer.'; if (q.power && drop !== 'none') { const no = gain(c, q.power, drop); if (no) return no; } take(c, q, false); c.net = netCost(c); // the same whichever you take
    c.hq -= c.net; Object.assign(c.results[c.results.length - 1] || {}, { net: c.net, won: q.d, heldThen: blocksHeld(c) }); openRaid(c); return '';
  }
  return {
    G, YOURS, DMZ, CORP, LEVERS, KINDS, TRAP, UNIT, SPECIAL, CARDS, CLASS, CLASSES, SIGNS, SITE, SITES, POWER, POWERS, WORTH, CITY, HOUSES, LOTS, crewOf, kindsOf, packs, useful, drawColumn, readMap, build, mapOf, roundOf, area, sitesOf, siteIdle, siteKind,
    newRaid, guard, live, known, onMap, unitName, names, has, trapLen, trapSay, bridgeLen, cls, spotOf, field, route, planner, hears, frozen, eta, arrivals, slowArrivals, copy, advance, evidence, fate, zones, bandsOf, bandOf, ahead, walkFrom, room, noBlock, noNewBlock, noneLeft, canBlock, gift, noTrap, trapsAt, pairs, block, trap, undo, start, settle, drives, drive, canAgain, sprungAt, rearm,
    ready, spent, seals, crushed, under, reach, gateLike, caught, catchAt, why, spring, fire, choice, mayStay, stay, sacrifice, front, step, watch, heldBack, door, news, tell, halt, contact, inHand, handBlock, handTrap, bestStreet, lesson, total, burned, steps, blocksOf, times,
    newCampaign, offerPicks, offerRuns, toMap, preview, wayOf, netrun, netCost, closeRaid, raidOf, pick, run, blocksHeld, raidSeed
  };
});
