// Mock S, Slow Burn (version 3): the rules. Pure and seeded: same seed and moves = same raid. The page, the bots and the tests all use this file.
// One raid is one long run through the real city. Rounds only split it for the camera and the supplies: nothing on the streets resets between them.
(function (root, make) { if (typeof module === 'object' && module.exports) module.exports = make(require('./maps.js')); else root.SlowBurn = make(root.SLOW_MAPS); })(typeof self !== 'undefined' ? self : this, function (RAW) {
  'use strict';
  const LEVERS = {
    EVIDENCE: [8, 9, 14, 24], LOUD: 4, HQ: 30, PER_HQ: 2, MOST_HQ: 10, NETRUN: 3, RAIDS: 4, MAX_PICKS: 5, TROOPERS: [4, 3, 3, 3], ROADBLOCKS: 3, TRAPS: 3, KIT: 4, KIT_MAX: 2, KINDS_A_RAID: 4,
    STRETCH: 5, PRIZES: [['TRAP', 3], ['PICK', 5]], SMASH: 2, CUT: 3, COMMAND: 3, BRIDGE: 2, GAP: [0, 1, 2], AHEAD: 2,
    WAY: [32, 38], ROUNDS: 3, LEAD: [2, 4], WORKS: [4, 8], OTHER_WAY: 4, SHARED: 0.4, FEATURES: 2, SLACK: 12, JOIN_BACK: [1, 3], JOIN_OFF: [3, 7], SITE_NEAR: 90, SITE_SIZE: [350, 4000], BUILT: 0.85,
    LEN: { JAM: 2, FOAM: 3, ORDERS: 3, FIRE: 3, DARK: 3 }, REACH: { JAM: 0, FOAM: 1, ORDERS: 0, FIRE: 0, DARK: 2 }, CARD_HOLD: 3, CARD_BACK: 3, CARD_FAST: 5,
    ORDERS2: 2, FIRE2: 3, DARK2: 2, TWICE: 2, CROWD: 4, CROWD_LEN: 1, CHAIN: 3, CHAIN_LEN: 1, NOWAY: 3, FURNACE: 5, FURNACE_EV: 1, JUMP_PICKS: 2, BUNCH: 3
  };
  const KINDS = ['JAM', 'FOAM', 'ORDERS', 'FIRE', 'DARK'], FAR = 999;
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
  const LOANS = {
    BLOCKS: { name: 'MORE ROADBLOCKS', say: '2 more roadblocks now', price: 4, rounds: 1 }, FUEL: { name: 'FULL TANKS', say: 'car fires and raised bridges last 2 steps longer this round', price: 2, rounds: 1 }, GLUE: { name: 'STRONG GLUE', say: 'JAM and FOAM hold 1 step longer this round', price: 2, rounds: 1 },
    TRAPS: { name: 'SPARE TRAP', say: '1 more trap now and 1 more next round', price: 4, rounds: 2 }, STEEL: { name: 'STEEL BLOCKS', say: 'the truck cannot smash roadblocks this round and the next', price: 4, rounds: 2 }
  };
  const CARDS = {
    SPIKE: { name: 'SPIKE', say: () => 'everyone on the map is held ' + steps(LEVERS.CARD_HOLD) + ', on top of any other hold' }, GHOST: { name: 'GHOST', say: () => 'everyone on the map but the truck walks back ' + blocksOf(LEVERS.CARD_BACK) }, OVERCLOCK: { name: 'OVERCLOCK', say: () => 'the next ' + steps(LEVERS.CARD_FAST) + ' burn double' },
    REWIRE: { name: 'REWIRE', say: () => 'every trap and bridge you used is ready again' }, KILL: { name: 'KILL SWITCH', say: () => 'the unit in front is out for good' }
  };
  /** What you bring from the campaign: better traps, crew, and gear that links traps. */
  const POWER = {
    JAM2: { kind: 'TRAP', trap: 'JAM', name: 'JAM II', say: () => 'JAM also covers the corners beside it.' },
    FOAM2: { kind: 'TRAP', trap: 'FOAM', name: 'FOAM II', say: () => 'The next to walk into sprung FOAM are held too.' },
    ORDERS2: { kind: 'TRAP', trap: 'ORDERS', name: 'FALSE ORDERS II', say: () => 'Sends them ' + (LEVERS.LEN.ORDERS + LEVERS.ORDERS2) + ' blocks back, even if they hear the commander.' },
    FIRE2: { kind: 'TRAP', trap: 'FIRE', name: 'CAR FIRE II', say: () => 'Also sends those beside it ' + LEVERS.FIRE2 + ' blocks back.' },
    DARK2: { kind: 'TRAP', trap: 'DARK', name: 'BLACKOUT II', say: () => 'Slows ' + steps(LEVERS.DARK2) + ' longer, and hides traps there for the rest of the raid.' },
    WELDER: { kind: 'CREW', name: 'WELDER', say: () => 'One more roadblock each round.' },
    DRIVER: { kind: 'CREW', name: 'DRIVER', say: () => 'Once a round, move a roadblock while they walk, to a street at least ' + LEVERS.AHEAD + ' blocks ahead of them.' },
    TINKER: { kind: 'CREW', name: 'TINKER', say: () => 'Once a round, make a sprung trap ready again.' },
    PACKER: { kind: 'CREW', name: 'PACKER', say: () => 'Packs prizes twice as fast.' },
    CROWD: { kind: 'GEAR', name: 'CROWD CONTROL', say: () => 'A trap that catches ' + LEVERS.CROWD + ' or more works ' + LEVERS.CROWD_LEN + ' longer.' },
    LONER: { kind: 'GEAR', name: 'LONE TARGET', say: () => 'A trap that catches exactly one works twice as long.' },
    CHAIN: { kind: 'GEAR', name: 'CHAIN REACTION', say: () => 'A trap sprung within ' + steps(LEVERS.CHAIN) + ' of the last works ' + LEVERS.CHAIN_LEN + ' longer.' },
    NOWAY: { kind: 'GEAR', name: 'DEAD END', say: () => 'While a corner or bridge is shut, units sent back go ' + LEVERS.NOWAY + ' blocks further.' },
    FURNACE: { kind: 'GEAR', name: 'FURNACE', say: () => 'A trap that catches ' + LEVERS.FURNACE + ' or more burns ' + LEVERS.FURNACE_EV + ' extra evidence.' }
  };
  const POWERS = Object.keys(POWER), KIND_NAME = { TRAP: 'BETTER TRAP', CREW: 'CREW', GEAR: 'GEAR' };

  // ---- the city ----
  const CITY = { nodes: [], edges: RAW.edges.map((e, i) => ({ i, a: e[0], b: e[1], kind: RAW.kinds[e[2]], mark: e[3] || null, via: e.slice(4) })), buildings: RAW.buildings, river: RAW.river, decks: RAW.decks };
  for (let i = 0; i < RAW.nodes.length; i += 2) CITY.nodes.push([RAW.nodes[i], RAW.nodes[i + 1]]);
  const links = (count, edges) => { const adj = Array.from({ length: count }, () => []); edges.forEach(e => { if (e.kind === 'works') return; adj[e.a].push({ e: e.i, to: e.b }); adj[e.b].push({ e: e.i, to: e.a }); }); adj.forEach(l => l.sort((x, y) => x.to - y.to || x.e - y.e)); return adj; };
  const far = (adj, from, no, max) => { const d = new Int16Array(adj.length).fill(FAR), q = [from]; d[from] = 0; for (let k = 0; k < q.length; k++) { const n = q[k]; if (max && d[n] >= max) break; for (const l of adj[n]) if (d[l.to] === FAR && !(no && no(l.e))) { d[l.to] = d[n] + 1; q.push(l.to); } } return d; };
  CITY.adj = links(CITY.nodes.length, CITY.edges);
  /** Where the middle of a building is, and which corners stand among buildings; found once. */
  const HOUSES = (() => {
    const mid = CITY.buildings.map(b => { let x = 0, y = 0, a = 0; const n = (b.length - 1) / 2; for (let i = 0; i < n; i++) { const p = 1 + 2 * i, q = 1 + 2 * ((i + 1) % n); x += b[p]; y += b[p + 1]; a += b[p] * b[q + 1] - b[q] * b[p + 1]; } return { x: x / n, y: y / n, size: Math.abs(a / 2) }; }), grid = new Map(); mid.forEach((m, i) => { const k = Math.floor(m.x / 100) * 1000 + Math.floor(m.y / 100); if (!grid.has(k)) grid.set(k, []); grid.get(k).push(i); });
    const around = (x, y, r) => { const o = []; for (let gx = Math.floor((x - r) / 100); gx <= Math.floor((x + r) / 100); gx++) for (let gy = Math.floor((y - r) / 100); gy <= Math.floor((y + r) / 100); gy++) (grid.get(gx * 1000 + gy) || []).forEach(i => { if (Math.hypot(mid[i].x - x, mid[i].y - y) <= r) o.push(i); }); return o; };
    return { mid, around, built: CITY.nodes.map(p => around(p[0], p[1], 130).length >= 2) };
  })();

  // ---- seeds ----
  function rng(seed) { let a = (seed * 2654435761) >>> 0; return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
  function deal(list, n, r) { const l = list.slice(), o = []; while (o.length < n && l.length) o.push(l.splice(Math.floor(r() * l.length), 1)[0]); return o; }
  const between = (q, r) => q[0] + Math.floor(r() * (q[1] - q[0] + 1));
  /** The quickest way from a to b over adj (d: blocks to b): corners and streets. */
  function down(adj, d, a, b) { const ns = [a], es = []; while (ns[ns.length - 1] !== b) { const n = ns[ns.length - 1], l = adj[n].find(q => d[q.to] === d[n] - 1); ns.push(l.to); es.push(l.e); } return { ns, es }; }
  /** A second way from a to b: the cheapest when the streets of the first cost three times as much. Returns {len, same: streets shared}. */
  function second(adj, first, a, b) {
    const c = new Map([[a, 0]]), via = new Map(), done = new Set(), todo = [[a]], used = new Set(first);
    for (let v = 0; v < todo.length; v++) for (const n of todo[v] || []) {
      if (done.has(n) || c.get(n) !== v) continue; done.add(n);
      if (n === b) { let len = 0, same = 0; for (let x = b; x !== a; x = via.get(x).n) { len++; if (used.has(via.get(x).e)) same++; } return { len, same }; }
      if (v < 60) for (const l of adj[n]) { const w = v + (used.has(l.e) ? 3 : 1); if (!(c.get(l.to) <= w)) { c.set(l.to, w); via.set(l.to, { e: l.e, n }); (todo[w] = todo[w] || []).push(l.to); } }
    }
    return { len: FAR, same: FAR };
  }
  /**
   * The streets of one raid, all numbers in the whole city: {house: the building that is the site, site, entry, lead: corners already walked, way: blocks to walk,
   * lines: how far from the site the rounds end, joins: where later units come in, works}. Drawn again until there is a real second way in every round.
   */
  function drawStreets(seed) {
    const r = rng(seed * 97 + 13), L = LEVERS, A = CITY.adj, count = CITY.nodes.length;
    for (;;) {
      const house = Math.floor(r() * CITY.buildings.length), h = HOUSES.mid[house]; if (h.size < L.SITE_SIZE[0] || h.size > L.SITE_SIZE[1]) continue;
      let site = -1, near = L.SITE_NEAR; CITY.nodes.forEach((p, i) => { const q = Math.hypot(p[0] - h.x, p[1] - h.y); if (q < near && A[i].length > 2) { near = q; site = i; } }); if (site < 0) continue;
      const way = between(L.WAY, r), walk = between(L.LEAD, r), d0 = far(A, site, null, way + walk + 1), ends = []; d0.forEach((v, i) => { if (v === way + walk) ends.push(i); }); if (!ends.length) continue;
      const entry = ends[Math.floor(r() * ends.length)], b0 = far(A, entry, null, way + walk + 4), plain = CITY.edges.filter(e => (e.kind === 'street' || e.kind === 'avenue' || e.kind === 'alley') && Math.min(b0[e.a] + d0[e.b], b0[e.b] + d0[e.a]) + 1 <= way + walk + 3).map(e => e.i), works = deal(plain, between(L.WORKS, r), r).sort((x, y) => x - y), shut = new Set(works);
      const adj = A.map((l, i) => b0[i] < FAR ? l.filter(q => !shut.has(q.e)) : l), d = far(adj, site); if (d[entry] !== way + walk) continue;
      const all = down(adj, d, entry, site), lead = all.ns.slice(0, walk + 1), from = lead[walk], main = { ns: all.ns.slice(walk), es: all.es.slice(walk) }; if (all.es.slice(0, walk).some(e => CITY.edges[e].kind === 'alley') || main.ns.filter(n => HOUSES.built[n]).length < L.BUILT * main.ns.length) continue;
      if (far(adj, site, e => CITY.edges[e].kind === 'alley')[from] > way + L.OTHER_WAY) continue; // the truck takes no alleys
      const lines = []; for (let k = 1; k < L.ROUNDS; k++) lines.push(Math.round(way * (L.ROUNDS - k) / L.ROUNDS)); const cuts = [way].concat(lines, 0);
      if (!cuts.slice(1).every((c, k) => { const a = main.ns[way - cuts[k]], b = main.ns[way - c], len = cuts[k] - c, q = second(adj, main.es.slice(way - cuts[k], way - c), a, b); return q.len <= len + L.OTHER_WAY && q.same <= L.SHARED * len; })) continue;
      const back = far(adj, from), marks = CITY.edges.filter(e => (e.kind === 'bridge' || e.kind === 'overpass' || e.kind === 'tunnel') && Math.min(back[e.a] + d[e.b], back[e.b] + d[e.a]) + 1 <= way + 4), tunnels = marks.filter(e => e.kind === 'tunnel').length; if (marks.length - tunnels + (tunnels ? 1 : 0) < L.FEATURES) continue;
      // later units come out of a side street just behind each round line
      const joins = lines.map(c => { const on = main.ns[way - c], off = far(adj, on, null, L.JOIN_OFF[1] + 1), ok = []; for (let n = 0; n < count; n++) if (off[n] >= L.JOIN_OFF[0] && off[n] <= L.JOIN_OFF[1] && d[n] >= c + L.JOIN_BACK[0] && d[n] <= c + L.JOIN_BACK[1] && back[n] + d[n] <= way + L.SLACK - 2 && !main.ns.includes(n) && adj[n].some(q => CITY.edges[q.e].kind !== 'alley' && d[q.to] < d[n])) ok.push(n); return ok.length ? ok[Math.floor(r() * ok.length)] : -1; }); if (joins.includes(-1)) continue;
      return { seed, house, site, entry, lead, way, lines, joins, works };
    }
  }
  /** Who comes, in marching order, with the round each joins in: by raid number and seed only, never by what you bring. */
  function drawColumn(seed, raid) {
    const r = rng(seed * 61 + raid * 17 + 5), list = [], two = deal(['TRUCK', 'BIKE'], 2, r); if (raid === 0) list.push([two[0], 1]); if (raid === 1) list.push([two[0], 0], [two[1], 1 + Math.floor(r() * 2)]);
    if (raid >= 2) { deal(SPECIAL, 3, r).forEach((k, i) => list.push([k, raid === 2 ? i : Math.max(0, i - 1)])); if (raid === 3) list.push([deal(SPECIAL, 1, r)[0], 2]); }
    const of = k => list.filter(x => x[0] === k), foot = Array.from({ length: LEVERS.TROOPERS[raid] }, () => ['TROOPER', 0]);
    return [['SCOUT', 0]].concat(foot.slice(0, 1), of('TRUCK'), foot.slice(1, 2), of('COMMANDER'), foot.slice(2), of('BIKE'));
  }

  // ---- the streets round one raid ----
  /** The part of the city this raid can reach, with its own corner numbers. Corners farther off than SLACK extra blocks are left out. */
  function readMap(d) {
    const L = LEVERS, shut = new Set(d.works), whole = CITY.adj.map(l => l.filter(q => !shut.has(q.e))), ds = far(whole, d.site), from = d.lead[d.lead.length - 1], df = far(whole, from), keep = new Set(d.lead); ds.forEach((v, n) => { if (v + df[n] <= d.way + L.SLACK) keep.add(n); });
    const old = [...keep].sort((a, b) => a - b), ix = new Map(old.map((n, i) => [n, i])), nodes = old.map((n, i) => ({ i, id: 'C' + i, x: CITY.nodes[n][0], y: CITY.nodes[n][1], tunnel: -1 })), edges = []; CITY.edges.forEach(e => { if (ix.has(e.a) && ix.has(e.b)) edges.push({ i: edges.length, a: ix.get(e.a), b: ix.get(e.b), kind: shut.has(e.i) ? 'works' : e.kind, mark: e.mark, via: e.via, city: e.i }); });
    return build(nodes, edges, { entry: ix.get(d.entry), exit: ix.get(d.site), lead: d.lead.map(n => ix.get(n)), joins: d.joins.map(n => ix.get(n)), lines: d.lines, way: d.way, house: d.house });
  }
  /** Finishes a map from its corners and streets: tunnels, street features and the blocks to the site. The tests build small ones with it. */
  function build(nodes, edges, o) {
    const adj = links(nodes.length, edges), runs = kind => {
      const seen = new Set(), out = []; // connected runs of one kind of street: a tunnel
      edges.forEach(e0 => { if (e0.kind !== kind || seen.has(e0.i)) return; const es = [], ns = new Set(), todo = [e0]; seen.add(e0.i); while (todo.length) { const e = todo.pop(); es.push(e.i); [e.a, e.b].forEach(n => { ns.add(n); adj[n].forEach(l => { if (edges[l.e].kind === kind && !seen.has(l.e)) { seen.add(l.e); todo.push(edges[l.e]); } }); }); } out.push({ edges: es.sort((x, y) => x - y), nodes: [...ns].sort((x, y) => x - y) }); }); return out;
    };
    const tunnels = runs('tunnel'); tunnels.forEach((t, i) => t.nodes.forEach(n => { nodes[n].tunnel = i; })); const features = []; edges.forEach(e => { if (e.kind === 'bridge' || e.kind === 'overpass') features.push({ i: features.length, type: e.kind === 'bridge' ? 'BRIDGE' : 'OVERPASS', edges: [e.i] }); });
    const hops = new Map(), hop = n => { let h = hops.get(n); if (!h) { h = far(adj, n); hops.set(n, h); } return h; };
    return Object.assign({ nodes, edges, adj, tunnels, features, rest: far(adj, o.exit), memo: new Map(), hop }, o);
  }
  const made = new Map(); let lastS = null, lastM = null;
  function mapFor(d) { if (d.map) return d.map; const k = JSON.stringify(d); let m = made.get(k); if (!m) { if (made.size > 40) made.clear(); m = readMap(d); made.set(k, m); } return m; }
  const mapOf = s => { if (s.streets !== lastS) { lastM = mapFor(s.streets); lastS = s.streets; } return lastM; };
  /** The corners something on corner n reaches; a tunnel is covered whole. */
  function area(m, n, r) { const N = m.nodes[n]; if (N.tunnel >= 0) return m.tunnels[N.tunnel].nodes; if (!r) return [n]; const o = [n]; let at = 0; for (let k = 0; k < r; k++) { const end = o.length; for (; at < end; at++) m.adj[o[at]].forEach(l => { if (!o.includes(l.to)) o.push(l.to); }); } return o.sort((a, b) => a - b); }
  /** The round a corner lies in by its distance to the site: 0 to 2. */
  const roundOf = (m, n) => { let k = 0; while (k < m.lines.length && m.rest[n] <= m.lines[k]) k++; return k; };

  // ---- a raid ----
  /** raid: 0 to 3; power: what you bring; gone: cards already burned. The first raid opens on the map: no hacking choice, no loans, no cards. */
  function newRaid(seed, opts) {
    const o = Object.assign({ raid: 0, power: [], gone: [] }, opts), r = rng(seed * 43 + 3), L = LEVERS, s = { seed, raid: o.raid, power: o.power.slice(), streets: drawStreets(seed), round: 0, phase: o.raid ? 'hack' : 'plan', hack: 'quiet', ev: 0, start: 0, borrowed: 0, steps: 0, marks: [], extra: 0, units: [], blocks: [], traps: [], stock: { blocks: 0, traps: 0 }, kinds: [], kit: {}, placed: { blocks: [], traps: [] }, used: [], shut: [], closedN: {}, closedE: {}, dark: [], hidden: [], foam: [], loans: [], offer: [], fired: [], last: -9, rearmed: false, moved: false, cards: [], gone: o.gone.slice(), sacrificed: false, fast: 0, stretch: false, seen: {}, loot: -1, prizes: [], haul: [], spare: 0, taken: [], ghost: false, result: null, undo: [], acts: [] };
    if (o.raid) s.cards = deal(Object.keys(CARDS).filter(k => !s.gone.includes(k)), 3, r); const count = {}, col = drawColumn(seed, o.raid), m = mapOf(s), lead = m.lead, q = rng(seed * 31 + 1); let g = 0, first = true;
    col.forEach((c, i) => {
      count[c[0]] = (count[c[0]] || 0) + 1; const u = { id: i, kind: c[0], no: col.filter(x => x[0] === c[0]).length > 1 ? count[c[0]] : 0, from: c[1], door: c[1] ? m.joins[c[1] - 1] : m.entry, out: false, n: -1, wait: 0, hold: 0, back: 0, trail: null, smash: null, cut: 0 };
      if (!c[1]) { if (!first) g += L.GAP[Math.floor(q() * L.GAP.length)]; first = false; const at = lead.length - 1 - g; if (at >= 0) { u.n = lead[at]; for (let k = 0; k <= at; k++) u.trail = { n: lead[k], p: u.trail }; } else u.wait = -at; } s.units.push(u);
    });
    s.ev = s.start = evidence(s, 'quiet'); KINDS.forEach(k => { s.kit[k] = 0; }); s.kinds = deal(KINDS, L.KINDS_A_RAID, rng(seed * 37 + 11)).sort((a, b) => KINDS.indexOf(a) - KINDS.indexOf(b)); supply(s); return s;
  }
  /** Still in the raid and on the streets or on their way from the first entry; later units count from the moment their round begins. */
  const live = s => s.units.filter(u => !u.out && u.from <= s.round), onMap = s => s.units.filter(u => !u.out && u.n >= 0);
  const unitName = u => UNIT[u.kind].name + (u.no ? ' ' + u.no : '');
  /** Several units in words: SCOUT, RAM TRUCK and 3 TROOPERS. */
  function names(us) { const t = us.filter(u => u.kind === 'TROOPER'), o = us.filter(u => u.kind !== 'TROOPER').map(unitName); if (t.length) o.push(t.length > 1 ? t.length + ' TROOPERS' : unitName(t[0])); return o.join(', ').replace(/, ([^,]*)$/, ' and $1'); }
  const owns = (s, k) => s.loans.some(l => l.k === k && l.left > 0), has = (s, k) => s.power.includes(k);
  /** What every planning brings on top of what you still have: 3 roadblocks and 3 traps, with a few kinds to choose from. */
  function supply(s) {
    const r = rng(s.seed * 31 + s.round * 7 + 1), L = LEVERS; let bag = []; s.stock = { blocks: s.stock.blocks + L.ROADBLOCKS + (has(s, 'WELDER') ? 1 : 0), traps: s.stock.traps + L.TRAPS + (owns(s, 'TRAPS') ? 1 : 0) + s.spare }; s.spare = 0;
    for (let i = 0; i < L.KIT_MAX; i++) bag = bag.concat(s.kinds); s.kit = Object.assign({}, s.kit); deal(bag, L.KIT, r).forEach(k => { s.kit[k]++; });
    s.offer = s.raid ? deal(Object.keys(LOANS).filter(k => !owns(s, k) && LOANS[k].rounds <= L.ROUNDS - s.round && !(k === 'STEEL' && !s.units.some(u => !u.out && u.kind === 'TRUCK'))), 3, r) : [];
    s.prizes = L.PRIZES.filter(p => p[0] !== 'TRAP' || s.round < L.ROUNDS - 1).map(p => ({ kind: p[0], need: p[1], got: 0 })); Object.assign(s, { placed: { blocks: [], traps: [] }, rearmed: false, moved: false, stretch: false, loot: -1, undo: [] });
  }
  /** How long (or how far back) a trap works, before gear. */
  function trapLen(s, k) {
    const L = LEVERS; let t = L.LEN[k]; if (owns(s, 'GLUE') && (k === 'JAM' || k === 'FOAM')) t++; if (owns(s, 'FUEL') && k === 'FIRE') t += 2;
    if (k === 'ORDERS' && has(s, 'ORDERS2')) t += L.ORDERS2; if (k === 'DARK' && has(s, 'DARK2')) t += L.DARK2; return t;
  }
  const bridgeLen = s => LEVERS.BRIDGE + (owns(s, 'FUEL') ? 2 : 0);

  // ---- the way they take: always the quickest; they go round something shut for a while only if that is quicker than waiting ----
  const cls = u => u.kind === 'TRUCK' ? 'T' : u.kind === 'BIKE' ? 'B' : 'F', speed = c => c === 'B' ? 2 : 1;
  /** Blocks to the site from every corner, with nothing shut for a while; what each street costs (0 = closed to them); next[n]: the usual street from there. */
  function field(s, c) {
    const m = mapOf(s), truck = c === 'T', steel = truck && owns(s, 'STEEL'), key = (truck ? steel ? 'S' : 'T' : 'F') + s.blocks.join() + '/' + s.shut.join(), seen = m.memo.get(key); if (seen) return seen;
    const cost = new Uint8Array(m.edges.length), d = new Int16Array(m.nodes.length).fill(FAR); m.edges.forEach((e, i) => { cost[i] = e.kind === 'works' || truck && e.kind === 'alley' ? 0 : 1; }); s.blocks.forEach(e => { if (cost[e]) cost[e] = truck && !steel ? 1 + LEVERS.SMASH : 0; }); s.shut.forEach(e => { cost[e] = 0; });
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
  function copy(s) { const c = Object.assign({}, s); c.units = s.units.map(u => Object.assign({}, u)); ['stock', 'kit', 'seen'].forEach(k => { c[k] = Object.assign({}, s[k]); }); ['used', 'fired', 'haul', 'gone', 'taken', 'acts', 'marks'].forEach(k => { c[k] = s[k].slice(); }); ['prizes', 'loans'].forEach(k => { c[k] = s[k].map(x => Object.assign({}, x)); }); c.placed = { blocks: s.placed.blocks, traps: s.placed.traps }; c.undo = []; return c; }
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
  /** Evidence follows the length of the way, so a long way is not a gift. */
  const evidence = (s, how) => s.streets.way + LEVERS.EVIDENCE[s.raid] + (how === 'loud' ? LEVERS.LOUD : 0);
  /** What evidence left at the end costs the HQ. */
  const hqCost = ev => Math.min(LEVERS.MOST_HQ, Math.ceil(ev / LEVERS.PER_HQ));
  function hack(s, how) { if (s.phase !== 'hack') return 'Not now.'; if (how !== 'quiet' && how !== 'loud') return 'Quiet or loud.'; s.hack = how; s.ev = s.start = evidence(s, how); if (how === 'loud') s.haul.push('LOUD'); s.phase = 'loan'; return ''; }
  function loan(s, k) {
    if (s.phase !== 'loan') return 'Not now.'; if (k) { if (!s.offer.includes(k)) return 'Not on offer.'; s.ev += LOANS[k].price; s.borrowed += LOANS[k].price; s.loans.push({ k, left: LOANS[k].rounds }); s.taken.push(k); if (k === 'BLOCKS') s.stock.blocks += 2; if (k === 'TRAPS') s.stock.traps++; } s.phase = 'plan'; return '';
  }
  const save = s => { s.undo.push({ blocks: s.blocks, traps: s.traps, stock: Object.assign({}, s.stock), kit: Object.assign({}, s.kit), placed: Object.assign({}, s.placed) }); };
  function undo(s) { const u = s.phase === 'plan' && s.undo.pop(); if (!u) return 'Nothing to take back.'; Object.assign(s, u); return ''; }
  /** How close to the site (in blocks on foot) a corner must be so that it lies AHEAD blocks ahead of every unit on the map. */
  function limit(s) { const d = field(s, 'F').d; let v = FAR; for (const u of s.units) if (!u.out && u.n >= 0 && d[u.n] < v) v = d[u.n]; return v - LEVERS.AHEAD; }
  const ahead = (s, n) => field(s, 'F').d[n] <= limit(s), LATE = 'Too late here: at least ' + LEVERS.AHEAD + ' blocks ahead of every unit.';
  /** Why a roadblock cannot go up on street e now, or ''. */
  function noBlock(s, e) {
    const q = mapOf(s).edges[e]; if (!q) return 'No such street.'; if (q.kind === 'works') return 'Closed for works: nobody gets through here.'; if (s.shut.includes(e)) return 'The container shuts this street.'; if (s.blocks.includes(e)) return 'There is a roadblock here.'; if (!ahead(s, q.a) || !ahead(s, q.b)) return LATE;
    const was = s.blocks; s.blocks = was.concat(e).sort((a, b) => a - b); const u = sealed(s); s.blocks = was; return u ? u.kind === 'TRUCK' ? 'The truck would have no way through.' : 'That seals the map. They need one way through.' : '';
  }
  function block(s, e) {
    if (s.phase !== 'plan') return 'Roadblocks go up only while you plan.';
    if (s.blocks.includes(e)) { if (!s.placed.blocks.includes(e)) return 'This one stays where it is.'; save(s); s.blocks = s.blocks.filter(x => x !== e); s.placed.blocks = s.placed.blocks.filter(x => x !== e); s.stock.blocks++; return ''; }
    if (s.stock.blocks < 1) return 'No roadblock left. Click a new one to take it back.'; const no = noBlock(s, e); if (no) return no; save(s); s.blocks = s.blocks.concat(e).sort((a, b) => a - b); s.placed.blocks = s.placed.blocks.concat(e); s.stock.blocks--; return '';
  }
  function trap(s, n, kind) {
    if (s.phase !== 'plan') return 'Traps are set only while you plan.'; const m = mapOf(s); if (!m.nodes[n]) return 'No such corner.'; const old = s.traps.find(t => t.n === n);
    if (old) { if (!s.placed.traps.includes(n)) return 'This one stays where it is.'; save(s); s.kit[old.kind]++; s.stock.traps++; s.traps = s.traps.filter(t => t !== old); s.placed.traps = s.placed.traps.filter(x => x !== n); return ''; }
    if (n === m.exit) return 'Too late here: this is the site.'; if (!ahead(s, n)) return LATE; if (s.stock.traps < 1) return 'No trap left to set. Click a new one to take it back.'; if (!(s.kit[kind] > 0)) return TRAP[kind] ? 'No ' + TRAP[kind].name + ' left.' : 'Pick a trap first.';
    save(s); s.traps = s.traps.concat({ n, kind, found: false }).sort((a, b) => a.n - b.n); s.kit[kind]--; s.stock.traps--; s.placed.traps = s.placed.traps.concat(n); return '';
  }
  function start(s) { if (s.phase !== 'plan') return 'Not now.'; s.phase = 'run'; s.undo = []; return ''; }
  /** DRIVER: puts roadblock e on street to, once a round, while they walk; as far ahead of them as any other. */
  function drive(s, e, to) {
    if (s.phase !== 'run' || !has(s, 'DRIVER')) return 'Roadblocks stay put once they walk.'; if (s.moved) return 'Your driver has moved one this round.'; if (!s.blocks.includes(e)) return 'No roadblock here.'; if (s.blocks.includes(to)) return 'There is a roadblock here.';
    const was = s.blocks, q = mapOf(s).edges[to], late = !q || !ahead(s, q.a) || !ahead(s, q.b); s.blocks = was.filter(x => x !== e); const no = q && late ? LATE : noBlock(s, to); if (no) { s.blocks = was; return no; } s.blocks = s.blocks.concat(to).sort((a, b) => a - b); s.units.forEach(u => { if (u.smash && u.smash.e === e) u.smash = null; }); s.moved = true; return '';
  }
  /** TINKER: makes the sprung trap on corner n ready again, once a round. */
  function rearm(s, n) {
    if (s.phase !== 'run' || !has(s, 'TINKER')) return 'This trap is sprung.'; if (s.rearmed) return 'Your tinker has done one this round.'; const i = s.fired.findIndex(t => t.n === n); if (i < 0) return 'Nothing sprung here.'; if (s.traps.some(t => t.n === n)) return 'It is ready already.';
    s.traps = s.traps.concat({ n, kind: s.fired[i].kind, found: false }).sort((a, b) => a.n - b.n); s.fired.splice(i, 1); ['in' + n, 'last' + n, 'shut' + n].forEach(k => { delete s.seen[k]; }); s.rearmed = true; return '';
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
  const reach = (s, t) => area(mapOf(s), t.n, t.kind === 'JAM' && has(s, 'JAM2') ? 1 : LEVERS.REACH[t.kind]);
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
  /** Everything burned before they came: the raid is over, and the crew has time for every pick prize that was still to come. */
  function vanish(s) { let free = 0; s.prizes.forEach(p => { if (p.kind === 'PICK' && p.got < p.need) { p.got = p.need; free++; } }); free += LEVERS.ROUNDS - 1 - s.round; for (let i = 0; i < free; i++) s.haul.push('FREE'); s.phase = 'done'; s.marks.push(s.steps); s.result = { clean: true, left: 0, cost: 0, free }; }
  /** Would shutting x only send them another way that is just as short? */
  function detour(s, x) { const a = arrivals(s), c = copy(s), hit = spring(c, x), b = arrivals(c); return !hit.length && live(c).every(u => b[u.id] <= a[u.id]); }
  const named = (s, x) => x.feature !== undefined ? mapOf(s).features[x.feature].type === 'BRIDGE' ? 'RAISED BRIDGE' : 'CONTAINER' : TRAP[s.traps.find(q => q.n === x.trap).kind].name;
  const DID = { JAM: 'Held', FOAM: 'Held', SPIKE: 'Held', 'FALSE ORDERS': 'Sent back', GHOST: 'Sent back', BLACKOUT: 'Slowed' };
  /** What an act did: the steps each unit lost, the steps it bought, and one line that says so. A trap that misses the first still says whom it stopped. */
  function measure(s, act, name) {
    const a0 = arrivals(s), e0 = eta(s), us = live(s), hit = act(), a1 = arrivals(s), e1 = eta(s), lost = {}, still = us.filter(u => !u.out); still.forEach(u => { lost[u.id] = a1[u.id] - a0[u.id]; });
    const long = a => { const l = still.map(u => a[u.id]); return l.length ? Math.max(...l) - Math.min(...l) : 0; }, was = long(a0), now = long(a1), bought = e1 - e0, on = still.filter(u => u.n >= 0), out = us.find(u => u.out), shorter = was - now > 1 && still.length > 1, cost = on.filter(u => lost[u.id] > 0), past = on.filter(u => lost[u.id] <= 0), first = still.filter(u => a1[u.id] === e1).sort((a, b) => lost[a.id] - lost[b.id] || a.id - b.id)[0];
    const did = (DID[name] || 'Delayed') + ' ' + (cost.length === 1 ? 'the ' + unitName(cost[0]) : cost.length) + '.', walks = past.length === 1 ? ' The ' + unitName(past[0]) + ' walks on alone.' : past.length && past.length < 4 ? ' ' + names(past) + ' walk on.' : past.length ? ' ' + past.length + ' walk on.' : '';
    let line = out ? name + ' took out ' + unitName(out) + (bought > 0 ? ' and bought ' + steps(bought) : '') + '.' : bought > 0 ? name + ' bought ' + steps(bought) + '.' : ''; if (bought <= 0 && cost.length) line += (line ? ' ' : '') + did + walks; else if (bought > 0 && first && cost.length && past.includes(first)) line += walks;
    if (bought > 0 && first && lost[first.id] > 0 && hit.includes(first.id) && hears(s, first)) line += ' ' + unitName(first) + ' heard the commander and shook it off.'; if (shorter && bought <= 0 && cost.length) line += ' The column is ' + now + ' long now, was ' + was + '.'; if (!line) line = name + (hit.length ? ': they were stopped already.' : ': they go another way, just as short.');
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
  /** Switches the crew to prize i, or back to burning. */
  function loot(s, i) { if (s.phase !== 'run') return 'Not now.'; const p = s.prizes[i]; if (!p) return 'Nothing here.'; if (p.got >= p.need) return 'Already yours.'; if (!s.stretch) return 'Too early: they must be ' + LEVERS.STRETCH + ' blocks from ' + (s.round < LEVERS.ROUNDS - 1 ? 'the round line.' : 'the site.'); s.loot = s.loot === i ? -1 : i; return ''; }
  /** What packing prize i still costs: steps in which nothing burns, and the HQ that much evidence is worth if it is still there at the end. */
  function priceOf(s, i) { const p = s.prizes[i], n = Math.ceil((p.need - p.got) / (has(s, 'PACKER') ? 2 : 1)); return { steps: n, hq: hqCost(s.ev + n) - hqCost(s.ev) || Math.ceil(n / LEVERS.PER_HQ) }; }
  const near = s => { const m = mapOf(s), q = s.round < m.lines.length ? m.lines[s.round] : 0; return onMap(s).some(u => m.rest[u.n] - q <= LEVERS.STRETCH); };
  /** One step: evidence burns (or a prize is packed), everyone moves. When the first unit crosses a round line, time stops for the next planning. Returns what happened. */
  function step(s) {
    if (s.phase !== 'run') return []; const ev = [], m = mapOf(s), was = s.round; s.steps++;
    if (s.loot >= 0) { const p = s.prizes[s.loot]; p.got = Math.min(p.need, p.got + (has(s, 'PACKER') ? 2 : 1)); if (p.got >= p.need) { ev.push({ type: 'prize', i: s.loot, kind: p.kind }); if (p.kind === 'PICK') s.haul.push('ROUND ' + (s.round + 1)); else s.spare++; s.loot = -1; } } else s.ev = Math.max(0, s.ev - (s.fast > 0 ? 2 : 1)); if (s.fast > 0) s.fast--;
    advance(s, ev);
    if (s.ev <= 0) { vanish(s); ev.push({ type: 'clean' }); return ev; } if (onMap(s).some(u => u.n === m.exit)) { s.phase = 'done'; s.marks.push(s.steps); s.result = { clean: false, left: s.ev, cost: hqCost(s.ev), free: 0 }; ev.push({ type: 'site' }); return ev; }
    if (s.round > was && !s.ghost) { ev.push({ type: 'line', round: s.round }); s.marks.push(s.steps); s.loans.forEach(l => { l.left--; }); supply(s); s.phase = s.raid ? 'loan' : 'plan'; return ev; }
    if (!s.stretch && near(s)) { s.stretch = true; ev.push({ type: 'stretch' }); } return ev;
  }

  // ---- what RUN stops for ----
  /** What there is to see now: [{key, n, x, last, say}]. Only what would buy time, or would catch a bunch. A key stops RUN once, or again when its n goes up. */
  function watch(s) {
    if (s.phase !== 'run') return []; let was = -1, c = null; const o = [], P = plans(s), lead = front(s), e0 = () => was < 0 ? was = eta(s) : was, buys = x => { const q = copy(s); spring(q, x); return eta(q) > e0(); }, soon = () => { if (!c) { c = copy(s); advance(c); } return c; };
    const to = lead && lead.n >= 0 && !lead.back && !lead.hold && !lead.cut ? P(lead).next(lead.n, 0) : null, next = to && !s.blocks.includes(to.e) ? to : null; // not while a roadblock still stands before him
    s.traps.forEach(t => {
      const x = { trap: t.n }; if (why(s, x)) return; const now = caught(s, t), T = TRAP[t.kind].name;
      if (onMap(s).some(u => u.n === t.n && u.cut === 1)) { o.push({ key: 'cut' + t.n, n: 1, x, last: true, say: 'Last chance: the scout cuts this ' + T + ' next step.' }); return; }
      if (now.length) {
        if (now.length < LEVERS.BUNCH && !buys(x)) return; // nobody who matters: walk on
        const after = soon().traps.some(q => q.n === t.n) ? caught(c, t).map(u => u.id) : [], leave = now.filter(u => !after.includes(u.id)), say = leave.length ? 'Last chance: ' + names(leave) + (leave.length > 1 ? ' leave ' : ' leaves ') + T + ' next step.' : T + ' would catch ' + names(now) + '.';
        o.push({ key: 'in' + t.n, n: now.length, x, last: leave.length > 0, say }); if (leave.length) o.push({ key: 'last' + t.n, n: 1, x, last: true, say }); now.filter(u => SPECIAL.includes(u.kind)).forEach(u => o.push({ key: 'in' + t.n + '/' + u.id, n: 1, x, last: leave.length > 0, say }));
      } else if ((t.kind === 'FIRE' || t.kind === 'JAM') && next && reach(s, t).includes(next.to) && buys(x)) o.push({ key: 'shut' + t.n, n: 1, x, last: t.kind === 'FIRE', say: unitName(lead) + ' is about to walk into your ' + T + '.' });
    });
    if (next) mapOf(s).features.forEach(f => { if (f.edges.includes(next.e) && !spent(s, f) && !why(s, { feature: f.i }) && buys({ feature: f.i })) o.push({ key: 'street' + f.i, n: 1, x: { feature: f.i }, last: true, say: unitName(lead) + (f.type === 'BRIDGE' ? ' is about to cross this bridge.' : ' is about to walk under the container.') }); });
    return o;
  }
  /** Why RUN stops here: what is new since it was last told. tell marks it as told. */
  const news = (s, w) => (w || watch(s)).filter(w => !(s.seen[w.key] >= w.n)), tell = (s, l) => l.forEach(w => { s.seen[w.key] = w.n; });
  /** The unit that walks into the site next step while something could still be used, and what: {u, left}, or null. */
  function door(s) {
    if (s.phase !== 'run' || s.loot < 0 && s.ev <= (s.fast > 0 ? 2 : 1)) return null; const m = mapOf(s); if (!onMap(s).some(u => m.rest[u.n] <= 2)) return null; const c = copy(s), e0 = eta(s), buys = x => { const q = copy(s); spring(q, x); return eta(q) > e0; }; advance(c); const u = onMap(c).find(q => q.n === m.exit); if (!u) return null;
    const left = s.traps.filter(t => !why(s, { trap: t.n }) && buys({ trap: t.n })).map(t => TRAP[t.kind].name); if (m.features.some(f => !spent(s, f) && !why(s, { feature: f.i }) && buys({ feature: f.i }))) left.push('the street'); if (has(s, 'TINKER') && !s.rearmed && s.fired.length) left.push('TINKER'); if (!s.sacrificed && s.cards.length) left.push('a card');
    return left.length ? { u: s.units.find(q => q.id === u.id), left } : null;
  }
  /** After a step: what RUN stops for, told once: [{say, x}]. Empty = walk on. */
  function halt(s, ev) {
    // someone who was held and walks up again is a new thing: what he is about to walk into is told again
    const w = watch(s); Object.keys(s.seen).forEach(k => { if (/^(shut|street|last)/.test(k) && !w.some(q => q.key === k)) delete s.seen[k]; }); const l = news(s, w); tell(s, l); if (s.phase !== 'run') return [];
    ev.forEach(e => { const T = e.kind && TRAP[e.kind] ? TRAP[e.kind].name : ''; if (e.type === 'gone') l.unshift({ key: 'gone', x: { trap: e.n }, bad: true, say: 'The scout cut your ' + T + '. It is gone.' }); if (e.type === 'found') l.unshift({ key: 'found', x: { trap: e.n }, say: 'The scout stops to cut your ' + T + '. Spring it within ' + steps(LEVERS.CUT) + ', or it is gone.' }); if (e.type === 'stretch') l.push({ key: 'stretch', say: 'Prizes are in reach until they ' + (s.round < LEVERS.ROUNDS - 1 ? 'cross the line' : 'walk in') + '. While you pack one, nothing burns.' }); });
    const d = door(s); if (d && s.told !== s.steps) { s.told = s.steps; l.unshift({ key: 'door', x: { trap: mapOf(s).exit }, say: unitName(d.u) + ' walks in next step. Still yours to use: ' + d.left.join(', ') + '.' }); } return l.filter((w, i) => l.findIndex(q => q.say === w.say) === i);
  }
  /** What can be sprung with something to catch or shut right now. */
  function contact(s) { const o = [], got = {}; watch(s).forEach(w => { const k = JSON.stringify(w.x); if (!got[k]) { got[k] = true; o.push(w.x); } }); return o; }
  const total = s => s.start + s.borrowed, burned = s => total(s) - s.ev;

  // ---- four raids in a row, one HQ ----
  const raidSeed = (seed, raid) => seed * 10 + raid;
  /** jump: start at raid 3 with the picks you would have had, chosen in a row. */
  function newCampaign(seed, jump) { const c = { seed, raid: jump ? 2 : 0, power: [], gone: [], hq: LEVERS.HQ, results: [], net: 0, picks: jump ? 2 * LEVERS.JUMP_PICKS : 0, dealt: 0, offer: [], phase: 'raid', s: null }; if (jump) { c.phase = 'pick'; offerPicks(c); } else c.s = newRaid(raidSeed(seed, 0), { raid: 0 }); return c; }
  /** One better trap, one crew, one gear, whatever you have built so far; what you own is not offered. */
  function offerPicks(c) { const r = rng(c.seed * 53 + c.raid * 11 + c.dealt++ * 3 + 7), not = POWERS.filter(k => !c.power.includes(k)), o = []; ['TRAP', 'CREW', 'GEAR'].forEach(q => { const k = deal(not.filter(x => POWER[x].kind === q), 1, r)[0]; if (k) o.push(k); }); while (o.length < 3 && o.length < not.length) o.push(deal(not.filter(x => !o.includes(x)), 1, r)[0]); c.offer = o; }
  /** What your netruns cost the HQ before this raid: a stand-in for the rest of the campaign. */
  const netrun = (seed, raid) => Math.floor(rng(seed * 71 + raid * 29 + 3)() * (LEVERS.NETRUN + 1));
  /** Takes the finished raid into the campaign: what is left costs HQ, then the netruns do; one pick, and one more for every prize. HQ 0 ends it. */
  function closeRaid(c) {
    const s = c.s; if (c.phase !== 'raid' || !s || s.phase !== 'done') return 'Not now.'; const cost = hqCost(s.ev); c.hq = Math.max(0, c.hq - cost); c.results.push({ raid: c.raid, clean: s.result.clean, left: s.ev, cost, net: 0, steps: s.steps, prizes: s.haul.length }); c.gone = s.gone.slice(); c.raid++; c.picks = 1 + s.haul.length; c.net = 0;
    if (c.hq > 0 && c.raid < LEVERS.RAIDS) { c.net = Math.min(c.hq, netrun(c.seed, c.raid)); c.hq -= c.net; c.results[c.results.length - 1].net = c.net; } if (c.raid >= LEVERS.RAIDS || c.hq <= 0) { c.picks = 0; c.phase = 'end'; return ''; } c.phase = 'pick'; offerPicks(c); return '';
  }
  /** Takes pick k; with MAX_PICKS in hand it replaces drop. No k: keep what you have. */
  function pick(c, k, drop) {
    if (c.phase !== 'pick') return 'Not now.'; if (k) { if (!c.offer.includes(k)) return 'Not on offer.'; if (c.power.length >= LEVERS.MAX_PICKS) { if (!c.power.includes(drop)) return 'You carry ' + LEVERS.MAX_PICKS + '. Choose the one it replaces.'; c.power = c.power.map(x => x === drop ? k : x); } else c.power = c.power.concat(k); }
    c.picks--; if (c.picks > 0) offerPicks(c); else { c.picks = 0; c.offer = []; c.phase = 'raid'; c.s = newRaid(raidSeed(c.seed, c.raid), { raid: c.raid, power: c.power, gone: c.gone }); } return '';
  }
  const coming = c => drawColumn(raidSeed(c.seed, c.raid), c.raid);
  return { LEVERS, KINDS, TRAP, UNIT, SPECIAL, LOANS, CARDS, POWER, POWERS, KIND_NAME, CITY, HOUSES, drawStreets, drawColumn, readMap, build, mapOf, roundOf, area, reach, grip, caught, power, newRaid, live, onMap, unitName, names, owns, has, trapLen, bridgeLen, cls, spotOf, field, route, planner, hears, eta, arrivals, slowArrivals, copy, advance, evidence, hqCost, hack, loan, ahead, limit, noBlock, block, trap, undo, start, drive, rearm, ready, spent, seals, crushed, detour, why, spring, fire, sacrifice, front, loot, priceOf, step, watch, door, news, tell, halt, contact, total, burned, steps, blocksOf, inDark, newCampaign, offerPicks, netrun, closeRaid, pick, coming, raidSeed };
});
