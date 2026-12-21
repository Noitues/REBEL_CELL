// Mock S, Slow Burn (version 5): the rules. Pure and seeded: same seed and moves = same raid. The page, the bots and the tests all use this file.
// The corp's column pushes through the DMZ into your ground to one of your sites. ground.js says who holds which blocks and which streets a raid plays on.
(function (root, make) { if (typeof module === 'object' && module.exports) module.exports = make(require('./ground.js')); else root.SlowBurn = make(root.SlowGround); })(typeof self !== 'undefined' ? self : this, function (G) {
  'use strict';
  const { CITY, HOUSES, LOTS, FAR, YOURS, DMZ, CORP, links, far, rng, deal } = G;
  const LEVERS = Object.assign(G.LEVERS, {
    EVIDENCE: [12, 23, 29, 34], HARD_EVIDENCE: [0, 3, 4, 4], HQ: 30, PER_HQ: 2, PER_CORP: 2, MOST_HQ: [5, 6], NETRUN: 3, RAIDS: 4, MAX_PICKS: 5, TROOPERS: [4, 5, 5, 6], HARD_FOOT: 1, ROADBLOCKS: 2, HOLD: 3,
    CREW: 3, CREW_MAX: 4, RECRUIT: 0.5, HOLDER_BLOCKS: 1, QUARTER: 4, HALF: 2, BACK: 2,
    OUTSIDE: 2, SCAVENGE: 1, LAST_PAY: 1, DRIVES: 1, SMASH: 2, CUT: 3, COMMAND: 3, BRIDGE: 2, GAP: [0, 1, 2], AHEAD: 2, WORTH_A_STOP: 3,
    LEN: { JAM: 2, FOAM: 3, ORDERS: 3, FIRE: 3, DARK: 3 }, REACHES: { JAM: 0, FOAM: 1, ORDERS: 0, FIRE: 0, DARK: 2 }, CARD_HOLD: 3, CARD_BACK: 3, CARD_FAST: 5,
    ORDERS2: 3, FIRE2: 4, DARK2: 2, TWICE: 2, CROWD: 4, CROWD_LEN: 1, CHAIN: 4, CHAIN_LEN: 1, NOWAY: 4, FURNACE: 6, FURNACE_EV: 1, JUMP_PICKS: 2, BUNCH: 2, CROWDED: 3
  });
  const KINDS = ['JAM', 'FOAM', 'ORDERS', 'FIRE', 'DARK'];
  const steps = n => n + (n === 1 ? ' step' : ' steps'), blocksOf = n => n + (n === 1 ? ' block' : ' blocks');
  /** What each trap does: t = how long or how far, two = rank II. */
  const TRAP = {
    JAM: { name: 'JAM', say: (t, two) => (two ? 'Holds everyone on its corner and the corners beside it for ' : 'Holds everyone on its corner for ') + steps(t) + ' and lets nobody in.' },
    FOAM: { name: 'FOAM', say: (t, two) => 'Holds everyone on its corner and the corners beside it for ' + steps(t) + (two ? '. The next to walk in are held too.' : '.') },
    ORDERS: { name: 'FALSE ORDERS', say: (t, two) => 'Everyone on its corner walks back ' + blocksOf(t) + (two ? ', even if they hear the commander.' : '.') },
    FIRE: { name: 'CAR FIRE', say: (t, two) => 'Shuts its corner for ' + steps(t) + (two ? ' and sends those beside it ' + blocksOf(LEVERS.FIRE2) + ' back.' : '. Spring it before they get there.') },
    DARK: { name: 'BLACKOUT', say: (t, two) => 'Two blocks round: half speed for ' + steps(t) + (two ? '. The scout finds nothing there for the rest of the raid.' : ', and the scout finds nothing.') }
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
    GUNNER: { name: 'GUNNER', brings: ['JAM', 'JAM'], blocks: 0, hold: () => 'Moves a roadblock ' + (LEVERS.DRIVES === 1 ? 'once' : LEVERS.DRIVES + ' times') + ' a round while they walk.' },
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
  /** Upgrades: better traps, and gear that links traps. */
  const POWER = {
    JAM2: { kind: 'TRAP', trap: 'JAM', name: 'JAM II', say: () => 'JAM also covers the corners beside it.' },
    FOAM2: { kind: 'TRAP', trap: 'FOAM', name: 'FOAM II', say: () => 'The next to walk into sprung FOAM are held too.' },
    ORDERS2: { kind: 'TRAP', trap: 'ORDERS', name: 'FALSE ORDERS II', say: () => 'Sends them ' + (LEVERS.LEN.ORDERS + LEVERS.ORDERS2) + ' blocks back, even if they hear the commander.' },
    FIRE2: { kind: 'TRAP', trap: 'FIRE', name: 'CAR FIRE II', say: () => 'Also sends those beside it ' + LEVERS.FIRE2 + ' blocks back.' },
    DARK2: { kind: 'TRAP', trap: 'DARK', name: 'BLACKOUT II', say: () => 'Slows ' + steps(LEVERS.DARK2) + ' longer, and hides traps there for the rest of the raid.' },
    CROWD: { kind: 'GEAR', name: 'CROWD CONTROL', say: () => 'A trap that catches ' + LEVERS.CROWD + ' or more works ' + LEVERS.CROWD_LEN + ' longer.' },
    LONER: { kind: 'GEAR', name: 'LONE TARGET', say: () => 'A trap that catches exactly one works twice as long.' },
    CHAIN: { kind: 'GEAR', name: 'CHAIN REACTION', say: () => 'A trap sprung within ' + steps(LEVERS.CHAIN) + ' of the last works ' + LEVERS.CHAIN_LEN + ' longer.' },
    NOWAY: { kind: 'GEAR', name: 'DEAD END', say: () => 'While a corner or bridge is shut, units sent back go ' + LEVERS.NOWAY + ' blocks further.' },
    FURNACE: { kind: 'GEAR', name: 'FURNACE', say: () => 'A trap that catches ' + LEVERS.FURNACE + ' or more burns ' + LEVERS.FURNACE_EV + ' extra evidence.' }
  };
  // by what each saves alone (node bal.js upgrades): the hard raid's netrun carries the better one
  const WORTH = ['FURNACE', 'JAM2', 'FOAM2', 'LONER', 'ORDERS2', 'CHAIN', 'CROWD', 'DARK2', 'FIRE2', 'NOWAY'];
  /** Whether an upgrade can do anything with this roster: a better trap needs somebody who brings that trap, DEAD END somebody who sends units back. */
  const useful = (k, crew) => { const have = kindsOf(crew); return POWER[k].trap ? have.includes(POWER[k].trap) : k !== 'NOWAY' || have.includes('ORDERS'); };
  const POWERS = Object.keys(POWER), KIND_NAME = { TRAP: 'BETTER TRAP', GEAR: 'GEAR' };

  /** Who comes, in marching order, with the round each joins in: by raid, kind of raid and seed only, never by what you bring. A HARD raid is the normal one with more in it. more: units the last raid drew. */
  function drawColumn(seed, raid, hard, more) {
    const r = rng(seed * 61 + raid * 17 + 5), list = [], two = deal(['TRUCK', 'BIKE'], 2, r); if (raid === 0) list.push([two[0], 1]); if (raid === 1) list.push([two[0], 0], [two[1], 1 + Math.floor(r() * 2)]);
    if (raid >= 2) { deal(SPECIAL, 3, r).forEach((k, i) => list.push([k, raid === 2 ? i : Math.max(0, i - 1)])); if (raid === 3) list.push([deal(SPECIAL, 1, r)[0], 2]); } if (hard) list.push([raid === 1 ? 'COMMANDER' : deal(['TRUCK', 'BIKE'], 1, rng(seed * 67 + 9))[0], 1]);
    const of = k => list.filter(x => x[0] === k), foot = Array.from({ length: LEVERS.TROOPERS[raid] + (hard ? LEVERS.HARD_FOOT : 0) + (more || 0) }, () => ['TROOPER', 0]), last = raid ? 0 : 2;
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
   * raid: 0 to 3; hard: a HARD raid; more: extra units; power: your upgrades; gone: cards already burned; world, held, open: whose ground it is; target: the raided district; base: where they start, when that was drawn before;
   * crew: your roster; who: the one who holds the site, when that is settled; standing: what still stands from earlier raids, in city numbers.
   * It opens with who holds the site. No cards in the first raid.
   */
  function newRaid(seed, opts) {
    const o = Object.assign({ raid: 0, hard: false, more: 0, power: [], gone: [], world: Math.floor(seed / 10) || 1, crew: ONE_EACH, open: [], standing: { blocks: [], traps: [] } }, opts), r = rng(seed * 43 + 3), L = LEVERS, world = G.worldOf(o.world), held = o.held || world.start, target = o.target === undefined ? G.drawSite(world, held, seed) : o.target;
    const s = { seed, raid: o.raid, hard: !!o.hard, power: o.power.slice(), streets: Object.assign(G.drawStreets(world, held, o.open, seed, target, o.base), { world: o.world }), crew: o.crew.slice(), packs: packs(o.crew, seed), who: null, skill: null, round: 0, phase: 'crew', ev: 0, start: 0, steps: 0, marks: [], extra: 0, units: [], blocks: [], traps: [], stock: { blocks: 0, traps: 0 }, kit: {}, placed: { blocks: [], traps: [] }, outside: 0, live: { block: false, trap: false }, used: [], shut: [], closedN: {}, closedE: {}, dark: [], hidden: [], foam: [], fired: [], last: -9, rearmed: false, moved: 0, cards: [], gone: o.gone.slice(), sacrificed: false, fast: 0, seen: {}, ghost: false, safe: false, result: null, undo: [], acts: [] };
    if (o.raid) s.cards = deal(Object.keys(CARDS).filter(k => !s.gone.includes(k)), 3, r); const count = {}, col = drawColumn(seed, o.raid, o.hard, o.more), m = mapOf(s), lead = m.lead, q = rng(seed * 31 + 1); let g = 0, first = true;
    col.forEach((c, i) => {
      count[c[0]] = (count[c[0]] || 0) + 1; const u = { id: i, kind: c[0], no: col.filter(x => x[0] === c[0]).length > 1 ? count[c[0]] : 0, from: c[1], door: c[1] ? m.joins[c[1] - 1] : m.entry, out: false, n: -1, wait: 0, hold: 0, back: 0, trail: null, smash: null, cut: 0 };
      if (!c[1]) { if (!first) g += L.GAP[Math.floor(q() * L.GAP.length)]; first = false; const at = lead.length - 1 - g; if (at >= 0) { u.n = lead[at]; for (let k = 0; k <= at; k++) u.trail = { n: lead[k], p: u.trail }; } else u.wait = -at; } s.units.push(u);
    });
    s.ev = s.start = evidence(s); KINDS.forEach(k => { s.kit[k] = 0; }); s.packs.forEach(p => { p.traps.forEach(k => { s.kit[k]++; s.stock.traps++; }); s.stock.blocks += p.blocks; });
    // what stands from earlier raids, as long as it leaves them a way through
    o.standing.blocks.forEach(e => { const k = m.edges.findIndex(x => x.city === e); if (k >= 0 && !noBlock(s, k)) s.blocks = s.blocks.concat(k).sort((a, b) => a - b); }); o.standing.traps.forEach(x => { const n = m.nodes.findIndex(y => y.city === x.n); if (n >= 0 && n !== m.exit && ahead(s, n)) s.traps = s.traps.concat({ n, kind: x.kind, found: false }).sort((a, b) => a.n - b.n); });
    s.old = { blocks: s.blocks.slice(), traps: s.traps.map(t => t.n) }; supply(s); if (o.who) guard(s, o.who); return s;
  }
  /** Who holds the site, by call sign: the skill is there at once, and in a HARD raid so is the risk. */
  function guard(s, sign) {
    if (s.phase !== 'crew') return 'Not now.'; const q = s.crew.find(x => x.sign === sign); if (!q) return 'Choose who holds the site.';
    s.who = sign; s.skill = q.kind; if (q.kind === 'SAPPER') s.stock.blocks = Math.min(LEVERS.HOLD, s.stock.blocks + LEVERS.HOLDER_BLOCKS); if (q.kind === 'HACKER') { s.kit.ORDERS++; s.stock.traps++; } s.phase = 'plan'; return '';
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
    const L = LEVERS; s.stock = { blocks: Math.min(L.HOLD, s.stock.blocks + L.ROADBLOCKS + (has(s, 'SAPPER') ? L.HOLDER_BLOCKS : 0)), traps: s.stock.traps };
    Object.assign(s, { placed: { blocks: [], traps: [] }, rearmed: false, moved: 0, live: { block: false, trap: false }, undo: [] });
  }
  /** How long (or how far back) a trap works, before gear. */
  function trapLen(s, k) { const L = LEVERS; let t = L.LEN[k]; if (k === 'ORDERS' && has(s, 'ORDERS2')) t += L.ORDERS2; if (k === 'DARK' && has(s, 'DARK2')) t += L.DARK2; return t; }
  const bridgeLen = () => LEVERS.BRIDGE;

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
  const inDark = (s, n) => s.hidden.includes(n) || s.dark.some(z => z.area.includes(n)), slowed = (s, n) => s.dark.some(z => z.age % 2 === 0 && z.area.includes(n));
  const free = u => !u.out && u.n >= 0 && !u.hold && !u.back, anyIn = o => { for (const k in o) return true; return false; };
  /** The free commander whose voice unit u hears, if any. */
  function hears(s, u, but) { if (u.n < 0) return null; let h = null; return s.units.find(c => c.kind === 'COMMANDER' && c.id !== u.id && free(c) && !(but && but.includes(c)) && (h = h || mapOf(s).hop(u.n))[c.n] <= LEVERS.COMMAND) || null; }
  /** Later units wait in their side street until somebody on the map is at least as close to the site as they would be. */
  function enter(s) {
    let lead = -1;
    for (const u of s.units) {
      if (u.out || u.n >= 0 || u.from > s.round || u.wait > 0) continue;
      if (u.from) { if (s.closedN[u.door]) continue; if (lead < 0) { const P = plans(s), on = onMap(s); lead = on.length ? Math.min(...on.map(q => P(q).at(q.n, 0))) : 0; } if (planner(s, cls(u)).at(u.door, 0) < lead) continue; }
      u.n = u.door; u.trail = { n: u.door, p: null };
    }
  }
  function advance(s, ev) {
    const m = mapOf(s), P = plans(s), bl = s.blocks, sh = s.shut, go = [], broken = []; let loose = null;
    for (const u of s.units) if (!u.out && u.hold > 0 && u.n >= 0 && hears(s, u)) (loose = loose || []).push(u);
    for (const u of s.units) {
      if (u.out || u.from > s.round) continue; if (u.n < 0) { if (u.wait > 0) u.wait--; continue; } if (u.n === m.exit || s.dark.length && slowed(s, u.n)) continue;
      if (u.hold > 0) { const l = !!loose && loose.includes(u); if (l && u.hold > 1 && ev) ev.push({ type: 'loose', u: u.id }); u.hold = l ? 0 : u.hold - 1; continue; }
      const pace = speed(cls(u)), was = u.n;
      if (u.back > 0) { let tr = u.trail; for (let k = 0; k < pace && u.back > 0; k++) { u.back--; const at = tr.n, to = tr.p ? tr.p.n : -1; if (to >= 0 && !s.closedN[to] && m.adj[at].some(x => x.to === to && !sh.includes(x.e) && !s.closedE[x.e])) tr = tr.p; } go.push([u, tr, was, true]); continue; }
      if (u.smash) { const w = { e: u.smash.e, left: u.smash.left - 1 }; u.smash = w; if (w.left <= 0) { broken.push(w.e); u.smash = null; } continue; }
      if (u.cut > 0) { if (--u.cut === 0) { const q = s.traps.find(x => x.n === u.n); if (q) { if (ev) ev.push({ type: 'gone', n: u.n, kind: q.kind }); s.traps = s.traps.filter(x => x !== q); } } continue; }
      let n = u.n, tr = null;
      for (let k = 0; k < pace && n !== m.exit; k++) { const l = P(u).next(n, k); if (!l) continue; if (bl.includes(l.e)) { u.smash = { e: l.e, left: LEVERS.SMASH - 1 }; if (ev) ev.push({ type: 'smash', e: l.e, u: u.id }); if (!u.smash.left) { broken.push(l.e); u.smash = null; } break; } n = l.to; tr = { n, p: tr || u.trail }; }
      if (tr) go.push([u, tr, was, false]);
    }
    for (const g of go) { g[0].trail = g[1]; g[0].n = g[1].n; }
    for (const g of go) { const u = g[0]; if (u.kind !== 'SCOUT' || u.n === g[2] || inDark(s, u.n)) continue; const q = s.traps.find(x => x.n === u.n); if (q && !q.found) { s.traps = s.traps.map(x => x === q ? Object.assign({}, x, { found: true }) : x); u.cut = LEVERS.CUT; if (ev) ev.push({ type: 'found', n: q.n, kind: q.kind }); } }
    if (s.foam.length) s.foam = s.foam.filter(z => { const into = go.filter(g => !z.area.includes(g[2]) && z.area.includes(g[0].n) && !g[3]).map(g => g[0]); if (!into.length) return true; into.forEach(u => hold(s, u, z.len, 'FOAM')); if (ev) ev.push({ type: 'foam', n: z.n, us: into.map(u => u.id) }); return false; });
    if (broken.length) { s.blocks = s.blocks.filter(x => !broken.includes(x)); if (ev) broken.forEach(e => ev.push({ type: 'smashed', e })); }
    if (anyIn(s.closedN)) s.closedN = tick(s.closedN); if (anyIn(s.closedE)) s.closedE = tick(s.closedE);
    if (s.dark.length) s.dark = s.dark.map(z => Object.assign({}, z, { age: z.age + 1 })).filter(z => z.age < z.len);
    if (s.round < m.lines.length && s.units.some(u => !u.out && u.n >= 0 && m.rest[u.n] <= m.lines[s.round])) { s.round++; let i = 0; s.units.forEach(u => { if (!u.out && u.from === s.round) u.wait = i++; }); } enter(s);
  }
  const tick = c => { const o = {}; for (const k in c) if (c[k] > 1) o[k] = c[k] - 1; return o; };
  /** A copy for looking ahead: nothing done to it touches the raid. Lists that are always replaced, never changed in place, are shared. */
  function copy(s) { const c = Object.assign({}, s); c.units = s.units.map(u => Object.assign({}, u)); ['stock', 'kit', 'seen'].forEach(k => { c[k] = Object.assign({}, s[k]); }); ['used', 'fired', 'gone', 'acts', 'marks'].forEach(k => { c[k] = s[k].slice(); }); c.live = Object.assign({}, s.live); c.placed = { blocks: s.placed.blocks, traps: s.placed.traps }; c.undo = []; return c; }
  /** With nobody held, turned, cutting or smashing and nothing shut, the rest of the raid can be read off the streets: {id: steps}, or null when it cannot. */
  function calm(s) {
    if (anyIn(s.closedN) || anyIn(s.closedE) || s.dark.length || s.foam.length) return null; const m = mapOf(s), o = {}, walks = []; let later = false;
    for (const u of s.units) { if (u.out) continue; if (u.from > s.round) { later = true; continue; } if (u.hold || u.back || u.cut || u.smash || u.n < 0 && u.from) return null; const w = walk(s, m, u, spotOf(s, u)); if (!w) return null; w.t0 = u.n < 0 ? Math.max(1, u.wait) : 0; walks.push(w); o[u.id] = w.t0 + w.time; }
    if (!later) return o; if (!walks.length) return null;
    // when each round line is crossed; a newcomer who would have to wait then is left to the slow way
    for (let r = s.round; r < m.lines.length; r++) {
      let at = FAR; for (const w of walks) { const t = w.t0 + w.cross[r]; if (t < at) at = t; } const now = walks.slice(); let i = 0;
      for (const u of s.units) { if (u.out || u.from !== r + 1) continue; if (i++) return null; const w = walk(s, m, u, u.door); if (!w) return null; let lead = FAR; for (const q of now) if (q.t0 <= at) { const v = q.left(at - q.t0); if (v < lead) lead = v; } if (w.blocks < lead) return null; w.t0 = at; walks.push(w); o[u.id] = at + w.time; }
    }
    return o;
  }
  /** One unit's undisturbed walk from corner n: {time, blocks, cross: steps until each round line, left(t): blocks left after t steps}; null when it meets a roadblock to smash. */
  function walk(s, m, u, n) {
    const c = cls(u), F = field(s, c), v = speed(c); let w = F.ways.get(n); if (!w) { const ns = [n]; let smash = false; for (let x = n; x !== m.exit;) { const l = flatNext(m, F, x); if (!l) return null; if (F.cost[l.e] > 1) smash = true; x = l.to; ns.push(x); } w = { ns, smash, cross: m.lines.map(q => ns.findIndex(x => m.rest[x] <= q)) }; F.ways.set(n, w); }
    if (w.smash) return null; const len = w.ns.length - 1, B = LEVERS.CUT; if (u.kind !== 'SCOUT' || !s.traps.length) return { time: Math.ceil(len / v), blocks: len, cross: w.cross.map(i => Math.ceil(i / v)), left: t => Math.max(0, len - v * t) };
    const stops = []; w.ns.forEach((x, i) => { if (i && x !== m.exit && s.traps.some(q => q.n === x && !q.found) && !s.hidden.includes(x)) stops.push(i); }); const late = i => B * stops.filter(q => q < i).length;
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
  /** What evidence left at the end costs the HQ. */
  const hqCost = (ev, hard) => Math.min(LEVERS.MOST_HQ[hard ? 1 : 0], Math.ceil(ev / LEVERS.PER_HQ));
  /** The marks on the evidence bar: more than half left, more than a quarter. */
  const marksOf = s => [Math.floor(s.start / LEVERS.HALF), Math.floor(s.start / LEVERS.QUARTER)], tierOf = (s, left) => { const [h, q] = marksOf(s); return left <= 0 ? 0 : left <= q ? 1 : left <= h ? 2 : 3; };
  /**
   * What happens if this much is left: {tier: 0 nothing, 1 up to a quarter, 2 more, 3 more than half; cost: HQ; up: upgrades paid; back: HQ back; fee: HQ more for the next netrun; more: units more next raid; drop: upgrades lost; gone: the holder is lost}.
   * Penalties stack downward. After the last raid there is no next one: there an upgrade is worth LAST_PAY HQ and a small penalty 1 HQ.
   */
  function fate(s, left) {
    const t = tierOf(s, left), last = s.raid >= LEVERS.RAIDS - 1, up = (s.hard ? [2, 1, 0, 0] : [1, 0, 0, 0])[t], o = { tier: t, cost: hqCost(left, s.hard), up: last ? 0 : up, back: (s.hard && !t ? LEVERS.BACK : 0) + (last ? up * LEVERS.LAST_PAY : 0), fee: 0, more: 0, drop: 0, gone: false };
    if (t > 1) { if (last || s.hard && !s.power.length) o.cost++; else if (s.hard) o.drop = 1; else o.fee = 1; } if (t > 2) { if (s.hard) o.gone = true; if (last) o.cost++; else if (!s.hard) o.more = 1; } return o;
  }
  /** What each part of the evidence bar means, from nothing left upward: [{from, to, say}], the first for all burned. Every part adds to the one before it. */
  function zones(s) {
    const [h, q] = marksOf(s), last = s.raid >= LEVERS.RAIDS - 1, hq = n => '+' + n + ' HQ', ups = n => '+' + n + (n === 1 ? ' UPGRADE' : ' UPGRADES'), f0 = fate(s, 0), f1 = fate(s, 1);
    const z = [{ from: 0, to: 0, say: [f0.up ? ups(f0.up) : '', f0.back ? hq(f0.back) : ''].filter(x => x).join(', ') }, { from: 0, to: q, say: f1.up ? ups(1) : f1.back ? f1.back + ' HQ BACK' : 'NOTHING MORE' },
      { from: q, to: h, say: last || s.hard && !s.power.length ? '1 HQ MORE' : s.hard ? 'UPGRADE LOST' : 'NETRUN +1 HQ' }, { from: h, to: s.start, say: s.hard ? (s.who || 'HOLDER') + ' LOST' + (last ? ', 1 HQ MORE' : '') : last ? 'AND 1 HQ MORE' : '+1 UNIT NEXT RAID' }]; z.forEach(q => { q.hq = q.to ? [hqCost(q.from + 1, s.hard), hqCost(q.to, s.hard)] : [0, 0]; }); return z; // hq: what the first and the last block of that part cost, without what `say` adds
  }
  const save = s => { s.undo.push({ blocks: s.blocks, traps: s.traps, stock: Object.assign({}, s.stock), kit: Object.assign({}, s.kit), placed: Object.assign({}, s.placed), outside: s.outside }); };
  function undo(s) { const u = s.phase === 'plan' && s.undo.pop(); if (!u) return 'Nothing to take back.'; Object.assign(s, u); return ''; }
  /** Blocks of walking from the nearest unit on the map to every corner, as the streets stand: behind a roadblock is further away. */
  function walkFrom(s) {
    const m = mapOf(s), at = [...new Set(onMap(s).map(u => u.n))].sort((a, b) => a - b), key = 'W' + at.join() + '/' + s.blocks.join() + '/' + s.shut.join(); let d = m.memo.get(key); if (d) return d;
    const no = new Set(s.blocks.concat(s.shut)); d = far(m.adj, at, e => no.has(e)); if (m.memo.size > 3000) m.memo.clear(); m.memo.set(key, d); return d;
  }
  const ahead = (s, n) => walkFrom(s)[n] >= LEVERS.AHEAD, late = d => (d < 1 ? 'A unit stands here' : 'A unit is 1 block away') + '. Pieces go at least ' + LEVERS.AHEAD + ' blocks of walking from every unit.';
  const room = s => LEVERS.OUTSIDE + (s.skill === 'HACKER' ? LEVERS.SCAVENGE : 0) - s.outside;
  /** Why nothing may go on ground of this kind, or ''. */
  const noGround = (s, z) => z === YOURS ? '' : z === CORP ? 'Corp ground. Pieces go on your own blocks or in the DMZ.' : room(s) < 1 ? 'No more in the DMZ: ' + (s.outside === 1 ? '1 piece' : s.outside + ' pieces') + ' a raid.' : '';
  /** Why a roadblock cannot stand on street e, whoever's ground it is, or ''. */
  function noBlock(s, e) {
    const q = mapOf(s).edges[e]; if (!q) return 'No such street.'; if (q.kind === 'works') return 'Closed for works: nobody gets through here.'; if (s.shut.includes(e)) return 'The container shuts this street.'; if (s.blocks.includes(e)) return 'There is a roadblock here.'; { const w = walkFrom(s), d = Math.min(w[q.a], w[q.b]); if (d < LEVERS.AHEAD) return late(d); }
    const was = s.blocks; s.blocks = was.concat(e).sort((a, b) => a - b); const u = sealed(s); s.blocks = was; return u ? u.kind === 'TRUCK' ? 'The truck would have no way through.' : 'That seals the map. They need one way through.' : '';
  }
  /** Why a new roadblock cannot go up on street e, whose ground it is counted in, or ''. */
  const noNewBlock = (s, e) => noBlock(s, e) || noGround(s, mapOf(s).lane[e]);
  const LIVE = 'They walk. One held roadblock and one held trap a round can still go up.';
  /** A roadblock on street e: while you plan, or, once a round, one you held back while they walk. Again on a new one: take it back (planning only). */
  function block(s, e) {
    const run = s.phase === 'run', m = mapOf(s); if (s.phase !== 'plan' && !run) return 'Not now.';
    if (s.blocks.includes(e)) { if (run || !s.placed.blocks.includes(e)) return 'This one stays where it is.'; save(s); s.blocks = s.blocks.filter(x => x !== e); s.placed.blocks = s.placed.blocks.filter(x => x !== e); s.stock.blocks++; if (m.lane[e] !== YOURS) s.outside--; return ''; }
    if (run && s.live.block) return LIVE; if (s.stock.blocks < 1) return run ? 'You held no roadblock back.' : 'No roadblock left. Click a new one to take it back.'; const no = noNewBlock(s, e); if (no) return no; if (run) s.live.block = true; else save(s);
    s.blocks = s.blocks.concat(e).sort((a, b) => a - b); s.placed.blocks = s.placed.blocks.concat(e); s.stock.blocks--; if (m.lane[e] !== YOURS) s.outside++; return '';
  }
  /** Why a new trap cannot go on corner n, or ''. */
  const noTrap = (s, n) => { const m = mapOf(s); return !m.nodes[n] ? 'No such corner.' : n === m.exit ? 'This is the site itself.' : !ahead(s, n) ? late(walkFrom(s)[n]) : noGround(s, m.zone[n]); };
  function trap(s, n, kind) {
    const run = s.phase === 'run', m = mapOf(s); if (s.phase !== 'plan' && !run) return 'Not now.'; const old = s.traps.find(t => t.n === n);
    if (old) { if (run || !s.placed.traps.includes(n)) return 'This one stays where it is.'; save(s); s.kit[old.kind]++; s.stock.traps++; s.traps = s.traps.filter(t => t !== old); s.placed.traps = s.placed.traps.filter(x => x !== n); if (m.zone[n] !== YOURS) s.outside--; return ''; }
    if (run && s.live.trap) return LIVE; if (s.stock.traps < 1) return run ? 'You held no trap back.' : 'No trap left to set. Click a new one to take it back.'; const no = noTrap(s, n); if (no) return no; if (!(s.kit[kind] > 0)) return TRAP[kind] ? 'No ' + TRAP[kind].name + ' left.' : 'Pick a trap first.'; if (run) s.live.trap = true; else save(s);
    s.traps = s.traps.concat({ n, kind, found: false }).sort((a, b) => a.n - b.n); s.kit[kind]--; s.stock.traps--; s.placed.traps = s.placed.traps.concat(n); if (m.zone[n] !== YOURS) s.outside++; return '';
  }
  function start(s) { if (s.phase !== 'plan') return 'Not now.'; s.phase = 'run'; s.undo = []; settle(s); return ''; }
  /** Nobody can be there in time any more, even if nothing more is done: the rest burns without another planning. */
  function settle(s) { if (!s.safe && !s.ghost && s.phase === 'run') s.safe = eta(s) >= Math.max(Math.ceil(s.ev / 2), s.ev - s.fast); return s.safe; }
  /** GUNNER: puts roadblock e on street to, while they walk; as far from them as any other. */
  function drive(s, e, to) {
    if (s.phase !== 'run' || !has(s, 'GUNNER')) return 'Roadblocks stay put once they walk.'; if (s.moved >= LEVERS.DRIVES) return s.who + ' has moved ' + (LEVERS.DRIVES === 1 ? 'one' : LEVERS.DRIVES) + ' this round.'; if (!s.blocks.includes(e)) return 'No roadblock here.'; if (s.blocks.includes(to)) return 'There is a roadblock here.';
    const was = s.blocks, out = mapOf(s).lane[e] !== YOURS && s.outside > 0 ? 1 : 0; s.blocks = was.filter(x => x !== e); s.outside -= out; const no = noNewBlock(s, to); if (no) { s.blocks = was; s.outside += out; return no; } s.blocks = s.blocks.concat(to).sort((a, b) => a - b); s.units.forEach(u => { if (u.smash && u.smash.e === e) u.smash = null; }); if (mapOf(s).lane[to] !== YOURS) s.outside++; s.moved++; return '';
  }
  /** FIXER: makes the sprung trap on corner n ready again, once a round. */
  function rearm(s, n) {
    if (s.phase !== 'run' || !has(s, 'FIXER')) return 'This trap is sprung.'; if (s.rearmed) return s.who + ' has done one this round.'; const i = s.fired.findIndex(t => t.n === n); if (i < 0) return 'Nothing sprung here.'; if (s.traps.some(t => t.n === n)) return 'It is ready already.';
    s.traps = s.traps.concat({ n, kind: s.fired[i].kind, found: false, again: true }).sort((a, b) => a.n - b.n); s.fired.splice(i, 1); Object.keys(s.seen).forEach(k => { if (new RegExp('^(in|last|shut|again)' + n + '(/|$)').test(k)) delete s.seen[k]; }); s.rearmed = true; return '';
  }
  const spent = (s, f) => s.used.includes(f.i) || f.type === 'OVERPASS' && s.shut.length > 0;
  /** Everything that can still be sprung: traps as {trap: corner}, street features as {feature: number}. */
  function ready(s) { return s.traps.map(t => ({ trap: t.n })).concat(mapOf(s).features.filter(f => !spent(s, f)).map(f => ({ feature: f.i }))); }
  /** Holds a unit t steps; a trap that throws it holds it twice as long. Returns whether that changed anything. */
  function hold(s, u, t, kind) { if (kind && UNIT[u.kind].marks[kind] === 2) t *= LEVERS.TWICE; if (t <= u.hold) return false; u.hold = t; return true; }
  /** Those of list that can be sent back: no truck, and nobody who hears a free commander (one who is sent back too says nothing). deaf: they follow better orders, so he does not matter. */
  function movable(s, list, deaf) { if (deaf) return list.filter(u => u.kind !== 'TRUCK'); const com = list.filter(u => u.kind === 'COMMANDER' && !hears(s, u, list)); return list.filter(u => u.kind !== 'TRUCK' && !hears(s, u, com)); }
  const anyShut = s => anyIn(s.closedN) || anyIn(s.closedE);
  /** Sends units back n blocks; whatever they were doing is dropped. */
  function turn(s, list, n, deaf) { const go = movable(s, list, deaf); if (has(s, 'NOWAY') && anyShut(s)) n += LEVERS.NOWAY; go.forEach(u => { u.back = Math.max(n, u.back); u.smash = null; if (u.cut) { u.cut = 0; s.traps = s.traps.map(x => x.n === u.n ? Object.assign({}, x, { found: false }) : x); } }); return go; }
  /** The unit under a street the container would fall on: the first one whose next block it is. */
  function crushed(s, f) { const e = f.edges[0], q = mapOf(s).edges[e], on = onMap(s).filter(u => u.n === q.a || u.n === q.b); if (!on.length) return undefined; const P = plans(s); return on.find(u => !u.back && !u.cut && (u.smash ? u.smash.e : (P(u).next(u.n, 0) || {}).e) === e); }
  /** Would shutting this for len steps be in anyone's way? Returns '' or why not. off is said when nobody's way leads through it. */
  function inWay(s, test, len, off) {
    const m = mapOf(s), P = plans(s); let some = false;
    for (const u of live(s)) { const cost = field(s, cls(u)).cost, v = speed(cls(u)), late = Math.max(0, u.wait) + u.hold + 2 * u.back / v + u.cut; let n = spotOf(s, u), t = 0; while (n !== m.exit && t < 300) { const l = P(u).next(n, t); if (!l) { t++; continue; } t += cost[l.e]; n = l.to; if (test(n, l.e)) { some = true; if (t / v + late <= len) return ''; break; } } }
    return some ? 'Too early: it would be open again before they get there.' : off;
  }
  const reach = (s, t) => area(mapOf(s), t.n, t.kind === 'JAM' && has(s, 'JAM2') ? 1 : LEVERS.REACHES[t.kind]);
  /** Where a trap catches units: its reach, or for CAR FIRE II the corners beside it. */
  function grip(s, t) { const a = reach(s, t); return t.kind !== 'FIRE' ? a : has(s, 'FIRE2') ? area(mapOf(s), t.n, 1).filter(n => !a.includes(n)) : []; }
  /** The units a trap would catch now. */
  function caught(s, t) { const a = grip(s, t), on = onMap(s).filter(u => a.includes(u.n)); return !on.length ? on : t.kind === 'ORDERS' || t.kind === 'FIRE' ? movable(s, on, t.kind === 'ORDERS' && has(s, 'ORDERS2')) : on; }
  const seals = (s, f) => { const c = copy(s); c.shut = c.shut.concat(f.edges[0]); return !!sealed(c); };
  /** Why springing x now would do nothing, or ''. */
  function why(s, x) {
    if (s.phase !== 'run') return 'Not now.'; const m = mapOf(s);
    if (x.feature !== undefined) {
      const f = m.features[x.feature]; if (!f) return 'Nothing here.'; if (f.type === 'BRIDGE') return s.used.includes(f.i) ? 'This bridge has been raised once already.' : inWay(s, (n, e) => f.edges.includes(e), bridgeLen(s), 'Nobody is heading for this bridge.');
      if (spent(s, f)) return 'The one container is already down.'; const u = crushed(s, f), no = u ? '' : inWay(s, (n, e) => e === f.edges[0], FAR, 'Nobody is heading down this street.'); return no || (seals(s, f) ? 'That would leave them no way through.' : '');
    }
    const t = s.traps.find(q => q.n === x.trap); if (!t) return 'Nothing here.'; const a = grip(s, t), on = onMap(s).filter(u => a.includes(u.n)), get = on.length ? caught(s, t) : on;
    if (t.kind === 'FIRE' && !get.length || t.kind === 'JAM' && !on.length) { const z = reach(s, t); return inWay(s, n => z.includes(n), trapLen(s, t.kind), 'Nobody is heading through here.'); } if (!on.length) return a.length > 1 ? 'Nobody is in reach yet.' : 'Nobody is on this corner yet.';
    if (!get.length) return on.every(u => u.kind === 'TRUCK') ? 'The truck is too heavy to send back.' : 'They hear the commander and will not turn back. Hold it first.';
    if (t.kind === 'FOAM') { const L = power(s, t).len; if (!on.some(u => (UNIT[u.kind].marks.FOAM === 2 ? LEVERS.TWICE : 1) * L > u.hold)) return 'They are held that long already.'; }
    if (t.kind === 'ORDERS' && get.every(u => u.back >= trapLen(s, 'ORDERS'))) return 'They are walking back already.'; return '';
  }
  /** How long trap t works if sprung now, with the gear that has a hand in it. */
  function power(s, t) {
    const n = caught(s, t).length, gear = []; let len = trapLen(s, t.kind); if (has(s, 'CROWD') && n >= LEVERS.CROWD) { len += LEVERS.CROWD_LEN; gear.push('CROWD'); } if (has(s, 'CHAIN') && s.steps - s.last <= LEVERS.CHAIN) { len += LEVERS.CHAIN_LEN; gear.push('CHAIN'); } if (has(s, 'LONER') && n === 1) { len *= 2; gear.push('LONER'); }
    if (has(s, 'FURNACE') && n >= LEVERS.FURNACE) gear.push('FURNACE'); return { n, len, gear };
  }
  /** Springs x with no checks and no report (the bots look ahead with this). Returns the units it touched. */
  function spring(s, x) {
    const m = mapOf(s), hit = [], shutFor = (o, ks, t) => { const c = Object.assign({}, o); ks.forEach(k => { c[k] = Math.max(t, c[k] || 0); }); return c; };
    if (x.feature !== undefined) {
      const f = m.features[x.feature], e0 = f.edges[0]; s.used.push(f.i); if (f.type === 'BRIDGE') { s.closedE = shutFor(s.closedE, f.edges, bridgeLen(s)); return hit; }
      const u = crushed(s, f); if (u) { u.out = true; hit.push(u.id); } s.shut = s.shut.concat(e0); s.blocks = s.blocks.filter(e => e !== e0); s.units.forEach(q => { if (q.smash && q.smash.e === e0) q.smash = null; }); return hit;
    }
    const t = s.traps.find(q => q.n === x.trap), a = reach(s, t), on = caught(s, t), p = power(s, t), L = p.len; s.traps = s.traps.filter(q => q !== t); s.fired.push({ n: t.n, kind: t.kind }); s.last = s.steps; s.units.forEach(u => { if (u.n === t.n) u.cut = 0; });
    if (t.kind === 'JAM' || t.kind === 'FIRE') s.closedN = shutFor(s.closedN, a, L);
    if (t.kind === 'JAM' || t.kind === 'FOAM') on.forEach(u => { if (hold(s, u, L, t.kind)) hit.push(u.id); }); if (t.kind === 'ORDERS') turn(s, on, L, has(s, 'ORDERS2')).forEach(u => hit.push(u.id)); if (t.kind === 'FIRE') turn(s, on, LEVERS.FIRE2).forEach(u => hit.push(u.id));
    if (t.kind === 'FOAM' && has(s, 'FOAM2')) s.foam = s.foam.concat({ n: t.n, area: a, len: L }); if (t.kind === 'DARK') { s.dark = s.dark.concat({ n: t.n, area: a, age: 0, len: L }); if (has(s, 'DARK2')) s.hidden = s.hidden.concat(a); on.forEach(u => hit.push(u.id)); }
    if (p.gear.includes('FURNACE')) { const q = Math.min(s.ev, LEVERS.FURNACE_EV); s.ev -= q; s.extra += q; if (s.ev <= 0) vanish(s); } return hit;
  }
  const over = (s, clean) => { s.phase = 'done'; s.marks.push(s.steps); s.result = Object.assign({ clean, left: s.ev }, fate(s, s.ev)); };
  /** Everything burned before they came: the raid is over. */
  const vanish = s => over(s, true);
  /** Would shutting x only send them another way that is just as short? */
  function detour(s, x) { const a = arrivals(s), c = copy(s), hit = spring(c, x), b = arrivals(c); return !hit.length && live(c).every(u => b[u.id] <= a[u.id]); }
  const named = (s, x) => x.feature !== undefined ? mapOf(s).features[x.feature].type === 'BRIDGE' ? 'RAISED BRIDGE' : 'CONTAINER' : TRAP[s.traps.find(q => q.n === x.trap).kind].name;
  const DID = { JAM: 'Held', FOAM: 'Held', SPIKE: 'Held', 'FALSE ORDERS': 'Sent back', GHOST: 'Sent back', BLACKOUT: 'Slowed' };
  /** What an act did: the steps each unit lost, the steps it bought, and one line that says so. A trap that misses the first still says whom it stopped. */
  function measure(s, act, name) {
    const a0 = arrivals(s), e0 = eta(s), us = live(s), hit = act(), a1 = arrivals(s), e1 = eta(s), lost = {}, still = us.filter(u => !u.out); still.forEach(u => { lost[u.id] = a1[u.id] - a0[u.id]; });
    const long = a => { const l = still.map(u => a[u.id]); return l.length ? Math.max(...l) - Math.min(...l) : 0; }, was = long(a0), now = long(a1), bought = e1 - e0, on = still.filter(u => u.n >= 0), out = us.find(u => u.out), shorter = was - now > 1 && still.length > 1, cost = on.filter(u => lost[u.id] > 0), past = on.filter(u => lost[u.id] <= 0), first = still.filter(u => a1[u.id] === e1).sort((a, b) => lost[a.id] - lost[b.id] || a.id - b.id)[0];
    // it speaks for everybody it touched: who was stopped, who walks on, and what the first one lost
    const did = (DID[name] || 'Delayed') + ' ' + names(cost) + '.', walks = past.length ? ' ' + names(past) + (past.length === 1 ? ' walks on.' : ' walk on.') : '';
    let line = name + ': ' + (out ? 'took out ' + unitName(out) + '.' : '') + (cost.length ? (out ? ' ' : '') + did + walks : ''); if (bought > 0) line += (/: $/.test(line) ? '' : ' ') + 'The first one loses ' + steps(bought) + '.';
    if (cost.length && first && lost[first.id] >= 0 && hit.includes(first.id) && hears(s, first)) line += ' ' + unitName(first) + ' hears the commander and shakes it off.'; else if (shorter && bought <= 0 && cost.length) line += ' The column is ' + now + ' long now, was ' + was + '.'; if (/: $/.test(line)) line = name + (hit.length ? ': they were stopped already.' : ': they go another way, just as short.');
    return { name, bought, lost, hit, caught: cost.map(u => u.id), missed: past.map(u => u.id), out: out ? out.id : -1, first: first ? first.id : -1, shorter, line };
  }
  /** Springs a trap or a street feature. Returns {err} or the report; gear names the picks that had a hand in it. */
  function fire(s, x) {
    const e = why(s, x); if (e) return { err: e }; const name = named(s, x), t = x.trap !== undefined ? s.traps.find(q => q.n === x.trap) : null, gear = t ? power(s, t).gear : [], r = measure(s, () => spring(s, x), name);
    if (t && (t.kind === 'ORDERS' || t.kind === 'FIRE') && has(s, 'NOWAY') && anyShut(s) && s.units.some(u => u.back)) gear.push('NOWAY'); Object.assign(r, x, { gear }); s.acts.push({ name, bought: r.bought, round: s.round, step: s.steps }); return r;
  }
  /** Destroys one of the three cards for its effect; once a raid. */
  function sacrifice(s, k) {
    if (s.phase !== 'run') return { err: 'Only while they are on the streets.' }; if (s.sacrificed) return { err: 'One card a raid.' }; if (!s.cards.includes(k)) return { err: 'Not in your hand.' }; if (k === 'REWIRE' && !s.fired.length && !s.used.some(f => mapOf(s).features[f].type === 'BRIDGE')) return { err: 'You have sprung nothing yet.' };
    const r = measure(s, () => {
      const us = onMap(s); if (k === 'SPIKE') return us.map(u => { u.hold += LEVERS.CARD_HOLD; return u.id; }); if (k === 'GHOST') return turn(s, us, LEVERS.CARD_BACK).map(u => u.id); if (k === 'KILL') { const f = front(s); if (!f) return []; f.out = true; return [f.id]; }
      if (k === 'OVERCLOCK') s.fast = LEVERS.CARD_FAST; else { s.traps = s.traps.concat(s.fired.filter((t, i) => !s.traps.some(q => q.n === t.n) && s.fired.findIndex(q => q.n === t.n) === i).map(t => Object.assign({}, t, { found: false }))).sort((a, b) => a.n - b.n); s.fired = []; s.seen = {}; s.used = s.used.filter(f => mapOf(s).features[f].type !== 'BRIDGE'); } return [];
    }, CARDS[k].name);
    if (k === 'OVERCLOCK') r.line = 'OVERCLOCK: the next ' + steps(LEVERS.CARD_FAST) + ' burn double.'; if (k === 'REWIRE') r.line = 'REWIRE: everything you used is ready again.';
    s.sacrificed = true; s.gone.push(k); r.card = k; r.gear = []; s.acts.push({ name: CARDS[k].name, bought: r.bought, round: s.round, step: s.steps }); return r;
  }
  /** The unit that would reach the site first. */
  function front(s) { const a = arrivals(s); return live(s).sort((x, y) => a[x.id] - a[y.id] || x.id - y.id)[0]; }
  /** One step: evidence burns, everyone moves. When the first unit crosses a round line, time stops for the next planning. Returns what happened. */
  function step(s) {
    if (s.phase !== 'run') return []; const ev = [], m = mapOf(s), was = s.round, inside = u => u.n >= 0 && m.zone[u.n] === YOURS, before = s.units.some(inside); s.steps++; s.ev = Math.max(0, s.ev - (s.fast > 0 ? 2 : 1)); if (s.fast > 0) s.fast--;
    advance(s, ev); if (s.ev <= 0) { vanish(s); ev.push({ type: 'clean' }); return ev; } if (onMap(s).some(u => u.n === m.exit)) { over(s, false); ev.push({ type: 'site' }); return ev; }
    if (!before && s.units.some(u => !u.out && inside(u))) ev.push({ type: 'gate', u: s.units.find(u => !u.out && inside(u)).id });
    if (!s.safe && settle(s)) ev.push({ type: 'safe' }); if (s.round > was && !s.ghost) { ev.push({ type: 'line', round: s.round }); s.marks.push(s.steps); if (!s.safe) { supply(s); s.phase = 'plan'; } } return ev;
  }

  // ---- what RUN stops for ----
  /**
   * What there is to see now: [{key, n, x, last, say}]. What would buy time, a group or a special in a trap, and the last chance for each of them. A key stops RUN once, or again when its n goes up.
   */
  function watch(s) {
    if (s.phase !== 'run') return []; let was = -1, c = null; const o = [], P = plans(s), lead = front(s), e0 = () => was < 0 ? was = eta(s) : was, buys = x => { const q = copy(s); spring(q, x); return eta(q) > e0(); }, soon = () => { if (!c) { c = copy(s); advance(c); } return c; };
    // the street each unit takes next; none while a roadblock still stands before it
    const on = onMap(s), step = new Map(on.map(u => [u, !u.back && !u.hold && !u.cut && !u.smash ? P(u).next(u.n, 0) : null])), at = u => { const l = step.get(u); return l && !s.blocks.includes(l.e) ? l : null; }, next = lead && lead.n >= 0 ? at(lead) : null, big = l => l.length >= LEVERS.BUNCH || l.some(u => SPECIAL.includes(u.kind));
    s.traps.forEach(t => {
      const x = { trap: t.n }; if (why(s, x)) return; const now = caught(s, t), T = TRAP[t.kind].name;
      if (on.some(u => u.n === t.n && u.cut === 1)) { o.push({ key: 'cut' + t.n, n: 1, x, last: true, say: 'Last chance: the scout cuts this ' + T + ' next step.' }); return; }
      if (now.length) {
        const there = t.again ? now.filter(u => u.n === t.n) : []; if (!big(now) && !there.length && !buys(x)) return; // nobody who matters: walk on
        const left = soon().traps.some(q => q.n === t.n) ? caught(c, t).map(u => u.id) : [], leave = now.filter(u => !left.includes(u.id)), say = leave.length ? 'Last chance: ' + names(leave) + (leave.length > 1 ? ' leave ' : ' leaves ') + T + ' next step.' : T + ' would catch ' + names(now) + '.';
        if (there.length) o.push({ key: 'again' + t.n, n: 1, x, last: leave.length > 0, say: names(there) + (there.length > 1 ? ' stand' : ' stands') + ' on the ' + T + ' you made ready again.' }); else o.push({ key: 'in' + t.n, n: 1, x, last: leave.length > 0, say });
        if (big(leave) || leave.length && buys(x)) leave.forEach(u => o.push({ key: 'last' + t.n + '/' + u.id, n: 1, x, last: true, say })); now.filter(u => SPECIAL.includes(u.kind)).forEach(u => o.push({ key: 'in' + t.n + '/' + u.id, n: 1, x, last: leave.length > 0, say }));
      }
      if (t.kind === 'FIRE' || t.kind === 'JAM') { const z = reach(s, t), into = on.filter(u => { const l = at(u); return l && z.includes(l.to) && !z.includes(u.n); }), many = into.length >= LEVERS.CROWDED; if (many || !now.length && next && into.includes(lead) && buys(x)) o.push({ key: 'shut' + t.n + (many ? '/' : ''), n: 1, x, last: t.kind === 'FIRE', say: names(into) + (into.length > 1 ? ' are' : ' is') + ' about to walk into your ' + T + '.' }); }
    });
    mapOf(s).features.forEach(f => { const under = on.filter(u => { const l = at(u); return l && f.edges.includes(l.e); }), many = under.length >= LEVERS.CROWDED, x = { feature: f.i }; if (!under.length || !many && !under.includes(lead) || spent(s, f) || why(s, x) || !many && !buys(x)) return; o.push({ key: 'street' + (f.type === 'BRIDGE' ? f.i : 'C' + s.round) + (many ? '/' : ''), n: 1, x, last: true, say: names(under) + (under.length > 1 ? ' are' : ' is') + (f.type === 'BRIDGE' ? ' about to cross this bridge.' : ' about to walk under the container.') }); });
    return o;
  }
  /** What a roadblock held back would cost the first unit now, at the best street of the next ones on its way: {e, v, u}, or null. */
  function heldBack(s) {
    const u = front(s); if (s.stock.blocks < 1 || s.live.block || !u || u.n < 0 || u.back || u.hold) return null; const m = mapOf(s), r = route(s, u).slice(0, 8), e0 = eta(s); let b = null;
    for (let i = 1; i < r.length; i++) { const e = m.adj[r[i - 1]].find(l => l.to === r[i]).e; if (noNewBlock(s, e)) continue; const was = s.blocks; s.blocks = was.concat(e).sort((x, y) => x - y); const v = eta(s) - e0; s.blocks = was; if (!b || v > b.v) b = { e, v, u: u.id }; } return b;
  }
  /** Why RUN stops here: what is new since it was last told. tell marks it as told. */
  const news = (s, w) => (w || watch(s)).filter(w => !(s.seen[w.key] >= w.n)), tell = (s, l) => l.forEach(w => { s.seen[w.key] = w.n; });
  /** The unit that walks into the site next step while something could still be used, and what: {u, left}, or null. */
  function door(s) {
    if (s.phase !== 'run' || s.ev <= (s.fast > 0 ? 2 : 1)) return null; const m = mapOf(s); if (!onMap(s).some(u => m.rest[u.n] <= 2)) return null; const c = copy(s), e0 = eta(s), buys = x => { const q = copy(s); spring(q, x); return eta(q) > e0; }; advance(c); const u = onMap(c).find(q => q.n === m.exit); if (!u) return null;
    const left = s.traps.filter(t => !why(s, { trap: t.n }) && buys({ trap: t.n })).map(t => TRAP[t.kind].name); if (m.features.some(f => !spent(s, f) && !why(s, { feature: f.i }) && buys({ feature: f.i }))) left.push('the street'); if (has(s, 'FIXER') && !s.rearmed && s.fired.length) left.push(s.who); if (!s.sacrificed && s.cards.length) left.push('a card');
    return left.length ? { u: s.units.find(q => q.id === u.id), left } : null;
  }
  /** What you held back and can still place this round, in words. */
  const inHand = s => [s.stock.blocks > 0 && !s.live.block ? 'a roadblock' : '', s.stock.traps > 0 && !s.live.trap ? 'a trap' : ''].filter(x => x).join(' and ');
  /** After a step: what RUN stops for, told once: [{say, x}]. Empty = walk on. */
  function halt(s, ev) {
    if (s.safe) return []; // they are too late: nothing left to decide
    // someone who was held and walks up again is a new thing: what he is about to walk into is told again
    const w = watch(s); Object.keys(s.seen).forEach(k => { if (/^(shut|street\d|last)/.test(k) && !w.some(q => q.key === k)) delete s.seen[k]; }); const l = news(s, w); tell(s, l); if (s.phase !== 'run') return [];
    ev.forEach(e => { const T = e.kind && TRAP[e.kind] ? TRAP[e.kind].name : ''; if (e.type === 'gone') l.unshift({ key: 'gone', x: { trap: e.n }, bad: true, say: 'The scout cut your ' + T + '. It is gone.' }); if (e.type === 'found') l.unshift({ key: 'found', x: { trap: e.n }, say: 'The scout stops to cut your ' + T + '. Spring it within ' + steps(LEVERS.CUT) + ', or it is gone.' }); if (e.type === 'gate' && !s.seen.gate && inHand(s)) { s.seen.gate = 1; l.push({ key: 'gate', x: { trap: s.units[e.u].n }, say: unitName(s.units[e.u]) + ' is on your ground. You still hold ' + inHand(s) + '.' }); } });
    if (s.phase === 'run' && !s.seen['held' + s.round]) { const b = heldBack(s); if (b && b.v >= LEVERS.WORTH_A_STOP) { s.seen['held' + s.round] = 1; l.push({ key: 'held', x: { trap: s.units[b.u].n }, say: 'A roadblock just ahead of ' + unitName(s.units[b.u]) + ' would send it the long way round. You still hold one.' }); } }
    const d = door(s); if (d && s.told !== s.steps) { s.told = s.steps; l.unshift({ key: 'door', x: { trap: mapOf(s).exit }, say: unitName(d.u) + ' walks in next step. Still yours to use: ' + d.left.join(', ') + '.' }); } return l.filter((w, i) => l.findIndex(q => q.say === w.say) === i);
  }
  /** What can be sprung with something to catch or shut right now. */
  function contact(s) { const o = [], got = {}; watch(s).forEach(w => { const k = JSON.stringify(w.x); if (!got[k]) { got[k] = true; o.push(w.x); } }); return o; }
  const total = s => s.start, burned = s => total(s) - s.ev;

  // ---- four raids in a row, one HQ, one map ----
  const raidSeed = (seed, raid) => seed * 10 + raid;
  /**
   * A campaign: {held: districts you hold, open: sites lost clean, contested ground now, crew: operatives [{sign, kind}], standing: pieces on ground you kept, next: the district raided next, hard: what the netrun drew,
   * more, fee: what the last raid left you with, base: where they start next, runs: the netruns on offer}. jump: start at raid 3, as if two raids and two netruns were behind you.
   */
  function newCampaign(seed, jump) {
    const c = { seed, raid: 0, power: [], gone: [], hq: LEVERS.HQ, held: G.worldOf(seed).start.slice(), open: [], crew: drawCrew(seed), signs: LEVERS.CREW, hard: false, more: 0, fee: 0, base: null, standing: { blocks: [], traps: [] }, results: [], net: 0, gains: 0, dealt: 0, offer: [], runs: [], next: -1, phase: 'raid', s: null }; c.next = targetOf(c);
    if (jump) { for (let k = 0; k < 2; k++) { c.held = c.held.filter(d => d !== c.next); c.raid++; c.next = targetOf(c); offerRuns(c); if (k < 1) take(c, c.runs.find(q => q.power) || c.runs[0]); } c.runs = []; c.gains = LEVERS.JUMP_PICKS; c.phase = 'gain'; offerPicks(c); } else openRaid(c); return c;
  }
  const signOf = (seed, i) => deal(SIGNS, SIGNS.length, rng(seed * 47 + 23))[i % SIGNS.length];
  /** Three operatives of at least two classes. */
  function drawCrew(seed) { const r = rng(seed * 73 + 31), l = deal(CLASSES, 2, r); while (l.length < LEVERS.CREW) l.push(deal(CLASSES, 1, r)[0]); return l.map((k, i) => ({ sign: signOf(seed, i), kind: k })); }
  const targetOf = c => G.drawSite(G.worldOf(c.seed), c.held, raidSeed(c.seed, c.raid));
  /** The next raid as the campaign stands. The map's preview uses the same. In raid 1 your first operative holds the site: nothing to choose before the first street. */
  const raidOf = c => newRaid(raidSeed(c.seed, c.raid), { raid: c.raid, hard: c.hard, more: c.more, power: c.power, gone: c.gone, world: c.seed, held: c.held, open: c.open, target: c.next, base: c.base, crew: c.crew, who: c.raid ? null : c.crew[0].sign, standing: c.standing });
  function openRaid(c) { c.phase = 'raid'; c.runs = []; c.offer = []; c.s = raidOf(c); c.more = 0; }
  /** Three upgrades you do not have and that work with your roster: one better trap, one gear, one more. */
  function offerPicks(c) { const r = rng(c.seed * 53 + c.raid * 11 + c.dealt++ * 3 + 7), not = POWERS.filter(k => !c.power.includes(k) && useful(k, c.crew)), o = []; ['TRAP', 'GEAR'].forEach(q => { const k = deal(not.filter(x => POWER[x].kind === q), 1, r)[0]; if (k) o.push(k); }); while (o.length < 3 && o.length < not.length) o.push(deal(not.filter(x => !o.includes(x)), 1, r)[0]); c.offer = o; }
  /**
   * Where they start next, and three corp districts beside your ground: [{d, wins: districts it adds, size: blocks, back: how many of those you left clean, hard, power, recruit}].
   * The richest draws the HARD raid and carries the better upgrade, the poorest a NORMAL one. With a free place in the crew one of them may bring a recruit instead of an upgrade.
   */
  function offerRuns(c) {
    const L = LEVERS, r = rng(c.seed * 59 + c.raid * 23 + 11), w = G.worldOf(c.seed); c.base = G.drawBase(w, c.held, c.open, raidSeed(c.seed, c.raid), c.next, true);
    const l = c.base.runs.map(d => { const wins = G.wins(w, c.held, c.open, d), size = n => n.reduce((a, i) => a + w.districts[i].size, 0); return { d, wins, size: size(wins), back: size(wins.slice(1)), hard: false, power: null, recruit: null }; }), rich = l.slice().sort((a, b) => b.size - a.size || a.d - b.d); rich.forEach((q, i) => { q.hard = i === 0 && l.length > 1 || i > 0 && i < rich.length - 1 && r() < 0.5; });
    const free = L.CREW_MAX - c.crew.length, some = free > 0 && r() < L.RECRUIT ? l[Math.floor(r() * l.length)] : null; if (some) some.recruit = { sign: signOf(c.seed, c.signs), kind: deal(CLASSES, 1, r)[0] };
    const ups = deal(POWERS.filter(k => !c.power.includes(k) && useful(k, c.crew)), l.length, r).sort((a, b) => WORTH.indexOf(a) - WORTH.indexOf(b)); rich.slice().sort((a, b) => b.hard - a.hard).filter(q => !q.recruit).forEach(q => { q.power = ups.shift() || null; }); c.runs = l;
  }
  /** What a netrun changes on the map and in the crew; with power false not its upgrade. */
  function take(c, q, power) { const g = G.after(G.worldOf(c.seed), c.held, c.open, q.d); c.held = g.held; c.open = g.open; c.hard = q.hard; if (q.recruit) { c.crew = c.crew.concat(q.recruit); c.signs++; } if (power !== false && q.power) c.power = c.power.concat(q.power); }
  /** The way the first units would take in the raid after netrun i: {way: corners, streets: both in city numbers, own: how many blocks of it are yours}. Read from the very raid that would follow. */
  function preview(c, i) { const z = Object.assign({}, c); take(z, c.runs[i], false); return wayOf(raidOf(z)); }
  function wayOf(s) { const m = mapOf(s), ns = route(s, { kind: 'TROOPER', n: m.entry, door: m.entry }), es = ns.slice(1).map((n, i) => m.adj[ns[i]].find(l => l.to === n).e); return { way: ns.map(n => m.nodes[n].city), streets: es.map(e => m.edges[e].city), own: ns.filter(n => m.zone[n] === YOURS).length - 1 }; }
  /** What your netruns cost the HQ before this raid: a stand-in for the rest of the campaign. */
  const netrun = (seed, raid) => Math.floor(rng(seed * 71 + raid * 29 + 3)() * (LEVERS.NETRUN + 1));
  /** How many blocks you hold, your HQ's included. */
  const blocksHeld = c => { const w = G.worldOf(c.seed); return [w.home].concat(c.held).reduce((n, d) => n + w.districts[d].size, 0); };
  /**
   * Takes the finished raid into the campaign. The site is lost with everything that stands there; burned clean, its blocks are contested ground (the DMZ), otherwise the corp's. What stands on ground you keep is there next time.
   * What is left decides the rest, by the marks on the evidence bar (fate). HQ 0 ends the campaign.
   */
  function closeRaid(c) {
    const s = c.s, f = s && s.result; if (c.phase !== 'raid' || !s || s.phase !== 'done') return 'Not now.'; const m = mapOf(s), t = s.streets.target; c.hq = Math.max(0, c.hq - f.cost); if (c.hq > 0) c.hq = Math.min(Math.max(c.hq, LEVERS.HQ), c.hq + f.back); c.held = c.held.filter(d => d !== t); if (f.clean) c.open = c.open.concat(t);
    const g = G.groundOf(G.worldOf(c.seed), c.held, c.open), here = k => m.edges.some(e => e.city === k), at = k => m.nodes.some(n => n.city === k); c.standing = { blocks: c.standing.blocks.filter(e => !here(e)).concat(s.blocks.map(e => m.edges[e].city)).filter(e => g.streets[e] === YOURS), traps: c.standing.traps.filter(q => !at(q.n)).concat(s.traps.map(q => ({ n: m.nodes[q.n].city, kind: q.kind }))).filter(q => g.corners[q.n] === YOURS) };
    const lost = f.drop ? c.power[c.power.length - 1] : null; if (lost) c.power = c.power.slice(0, -1); if (f.gone) c.crew = c.crew.filter(q => q.sign !== s.who); c.more = f.more; c.fee = f.fee;
    c.results.push(Object.assign({ raid: c.raid, hard: s.hard, net: 0, steps: s.steps, who: s.who, kind: s.skill, took: lost, site: t, held: blocksHeld(c) }, f)); c.gone = s.gone.slice(); c.raid++; c.gains = f.up; c.net = 0; c.base = null;
    if (c.raid >= LEVERS.RAIDS || c.hq <= 0) { c.gains = 0; c.phase = 'end'; return ''; } c.next = targetOf(c); if (c.gains > 0) { c.phase = 'gain'; offerPicks(c); if (c.offer.length) return ''; } toMap(c); return '';
  }
  function toMap(c) { c.offer = []; c.gains = 0; c.phase = 'map'; offerRuns(c); }
  /** Adds an upgrade; with MAX_PICKS in hand it replaces drop. Returns why not, or ''. */
  function gain(c, k, drop) { if (c.power.length >= LEVERS.MAX_PICKS) { if (!c.power.includes(drop)) return 'You carry ' + LEVERS.MAX_PICKS + '. Choose the one it replaces.'; c.power = c.power.map(x => x === drop ? k : x); } else c.power = c.power.concat(k); return ''; }
  /** Takes upgrade k, paid by a raid. No k: keep what you have. */
  function pick(c, k, drop) { if (c.phase !== 'gain') return 'Not now.'; if (k) { if (!c.offer.includes(k)) return 'Not on offer.'; const no = gain(c, k, drop); if (no) return no; } c.gains--; if (c.gains > 0) offerPicks(c); if (c.gains < 1 || !c.offer.length) toMap(c); return ''; }
  /** Takes netrun i of the three: its blocks and its upgrade or recruit are yours, what the netruns cost comes off the HQ, and the raid it drew begins. drop: the upgrade that makes room; 'none' leaves the new one. */
  function run(c, i, drop) {
    if (c.phase !== 'map') return 'Not now.'; const q = c.runs[i]; if (!q) return 'Not on offer.'; if (q.power && drop !== 'none') { const no = gain(c, q.power, drop); if (no) return no; } take(c, q, false); c.net = Math.min(c.hq, netrun(c.seed, c.raid) + c.fee); // the same whichever you take
     c.fee = 0; c.hq -= c.net; Object.assign(c.results[c.results.length - 1] || {}, { net: c.net, won: q.d, heldThen: blocksHeld(c) });
    if (c.hq <= 0) { c.phase = 'end'; return ''; } openRaid(c); return '';
  }
  return { G, YOURS, DMZ, CORP, CLASS, CLASSES, SIGNS, crewOf, kindsOf, packs, useful, WORTH, known, guard, fate, zones, marksOf, tierOf, settle, heldBack, preview, wayOf, noNewBlock, noTrap, room, inHand, run, blocksHeld, offerRuns, toMap, LEVERS, KINDS, TRAP, UNIT, SPECIAL, CARDS, POWER, POWERS, KIND_NAME, CITY, HOUSES, LOTS, drawColumn, readMap, build, mapOf, roundOf, area, reach, grip, caught, power, newRaid, live, onMap, unitName, names, has, trapLen, bridgeLen, cls, spotOf, field, route, planner, hears, eta, arrivals, slowArrivals, copy, advance, evidence, hqCost, ahead, walkFrom, noBlock, block, trap, undo, start, drive, rearm, ready, spent, seals, crushed, detour, why, spring, fire, sacrifice, front, step, watch, door, news, tell, halt, contact, total, burned, steps, blocksOf, inDark, newCampaign, offerPicks, netrun, netCost: c => Math.min(c.hq, netrun(c.seed, c.raid) + c.fee), closeRaid, pick, raidSeed };
});
