// Mock S, Slow Burn (version 2): the rules. Pure and seeded: same seed and moves = same raid. The page, the bots and the tests all use this file.
(function (root, make) { if (typeof module === 'object' && module.exports) module.exports = make(require('./maps.js')); else root.SlowBurn = make(root.SLOW_MAPS); })(typeof self !== 'undefined' ? self : this, function (RAW) {
  'use strict';
  const LEVERS = {
    EVIDENCE: [61, 62, 64, 65], LOUD: 8, HQ: 60, RAIDS: 4, TROOPERS: [4, 3, 3, 3], ROADBLOCKS: 3, TRAPS: 3, KIT: 6, KIT_MAX: 2, STRETCH: 5, PRIZES: [3, 5], SMASH: 2, CUT: 3, COMMAND: 3, BRIDGE: 2, GAP: [0, 1, 2],
    WAY: [9, 13], LEAD: [2, 4], LEFT: 6, WORKS: [1, 3], OTHER_WAY: 4, SHARED: 0.4,
    LEN: { JAM: 3, FOAM: 4, ORDERS: 3, FIRE: 3, DARK: 4 }, REACH: { JAM: 0, FOAM: 1, ORDERS: 0, FIRE: 0, DARK: 2 }, CARD_HOLD: 3, CARD_BACK: 3, CARD_FAST: 5,
    ORDERS2: 2, FIRE2: 3, DARK2: 2, TWICE: 2, CROWD: 4, CROWD_LEN: 1, CHAIN: 3, CHAIN_LEN: 1, NOWAY: 3, FURNACE: 5, FURNACE_EV: 1, JUMP_PICKS: 2, BUNCH: 3
  };
  const KINDS = ['JAM', 'FOAM', 'ORDERS', 'FIRE', 'DARK'];
  const steps = n => n + (n === 1 ? ' step' : ' steps'), blocksOf = n => n + (n === 1 ? ' block' : ' blocks');
  /** What each trap does: t = how long or how far, two = rank II. */
  const TRAP = {
    JAM: { name: 'JAM', say: (t, two) => (two ? 'Holds everyone on its corner and the corners beside it for ' : 'Holds everyone on its corner for ') + steps(t) + ' and lets nobody in.' },
    FOAM: { name: 'FOAM', say: (t, two) => 'Holds everyone on its corner and the corners beside it for ' + steps(t) + (two ? '. The next to walk in are held too.' : '.') },
    ORDERS: { name: 'FALSE ORDERS', say: (t, two) => 'Everyone on its corner walks back ' + blocksOf(t) + (two ? ', even if they hear the commander.' : '.') },
    FIRE: { name: 'CAR FIRE', say: (t, two) => 'Shuts its corner for ' + steps(t) + (two ? ' and sends those beside it ' + blocksOf(LEVERS.FIRE2) + ' back.' : '. Spring it before they get there.') },
    DARK: { name: 'BLACKOUT', say: (t, two) => 'Two blocks round: half speed for ' + steps(t) + (two ? '. The scout finds nothing there all stage.' : ', and the scout finds nothing.') }
  };
  // one line each; marks: the traps that do nothing (0) or double (2) to it
  const UNIT = {
    SCOUT: { name: 'SCOUT', say: 'Stops at a trap to cut it. Spring it within ' + steps(LEVERS.CUT) + ', or it is gone.', marks: {} }, TROOPER: { name: 'TROOPER', say: 'No tricks.', marks: {} },
    TRUCK: { name: 'RAM TRUCK', say: 'Smashes a roadblock open for all in ' + steps(LEVERS.SMASH) + '. No alleys. Never walks back. FOAM holds it twice as long.', marks: { ORDERS: 0, FOAM: 2 } },
    BIKE: { name: 'BIKE', say: 'Comes last, 2 blocks a step. JAM and FOAM hold it twice as long.', marks: { JAM: 2, FOAM: 2 } },
    COMMANDER: { name: 'COMMANDER', say: 'While it walks free, units within ' + LEVERS.COMMAND + ' blocks of it shake off any hold after 1 step and never walk back. Hold it first; it is free again when that ends.', marks: {} }
  };
  const SPECIAL = ['TRUCK', 'BIKE', 'COMMANDER'];
  const LOANS = {
    BLOCKS: { name: 'MORE ROADBLOCKS', say: '2 more roadblocks', price: 4, stages: 1 }, FUEL: { name: 'FULL TANKS', say: 'car fires and raised bridges last 2 steps longer', price: 2, stages: 1 }, GLUE: { name: 'STRONG GLUE', say: 'JAM and FOAM hold 1 step longer', price: 2, stages: 1 },
    TRAPS: { name: 'SPARE TRAP', say: '1 more trap each stage', price: 4, stages: 2 }, STEEL: { name: 'STEEL BLOCKS', say: 'the truck cannot smash roadblocks', price: 4, stages: 2 }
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
    DARK2: { kind: 'TRAP', trap: 'DARK', name: 'BLACKOUT II', say: () => 'Slows ' + steps(LEVERS.DARK2) + ' longer, and hides traps there all stage.' },
    WELDER: { kind: 'CREW', name: 'WELDER', say: () => 'One more roadblock each stage.' },
    DRIVER: { kind: 'CREW', name: 'DRIVER', say: () => 'Once a stage, move a roadblock during the raid.' },
    TINKER: { kind: 'CREW', name: 'TINKER', say: () => 'Once a stage, make a sprung trap ready again.' },
    PACKER: { kind: 'CREW', name: 'PACKER', say: () => 'Packs prizes twice as fast.' },
    CROWD: { kind: 'GEAR', name: 'CROWD CONTROL', say: () => 'A trap that catches ' + LEVERS.CROWD + ' or more works ' + LEVERS.CROWD_LEN + ' longer.' },
    LONER: { kind: 'GEAR', name: 'LONE TARGET', say: () => 'A trap that catches exactly one works twice as long.' },
    CHAIN: { kind: 'GEAR', name: 'CHAIN REACTION', say: () => 'A trap sprung within ' + steps(LEVERS.CHAIN) + ' of the last works ' + LEVERS.CHAIN_LEN + ' longer.' },
    NOWAY: { kind: 'GEAR', name: 'DEAD END', say: () => 'While a corner or bridge is shut, units sent back go ' + LEVERS.NOWAY + ' blocks further.' },
    FURNACE: { kind: 'GEAR', name: 'FURNACE', say: () => 'A trap that catches ' + LEVERS.FURNACE + ' or more burns ' + LEVERS.FURNACE_EV + ' extra evidence.' }
  };
  const POWERS = Object.keys(POWER), KIND_NAME = { TRAP: 'BETTER TRAP', CREW: 'CREW', GEAR: 'GEAR' };

  // ---- maps ----
  const BASES = RAW.map(raw => { const ix = new Map(raw.nodes.map((n, i) => [n.id, i])); return { raw, nodes: raw.nodes, edges: raw.edges.map((e, i) => ({ i, a: ix.get(e.a), b: ix.get(e.b), kind: e.kind })) }; });
  const links = (count, edges) => { const adj = Array.from({ length: count }, () => []); edges.forEach(e => { if (e.kind === 'works') return; adj[e.a].push({ e: e.i, to: e.b }); adj[e.b].push({ e: e.i, to: e.a }); }); adj.forEach(l => l.sort((x, y) => x.to - y.to || x.e - y.e)); return adj; };
  const far = (adj, from, no) => { const d = adj.map(() => 99), q = [from]; d[from] = 0; for (let k = 0; k < q.length; k++) adj[q[k]].forEach(l => { if (d[l.to] === 99 && !(no && no(l.e))) { d[l.to] = d[q[k]] + 1; q.push(l.to); } }); return d; };
  /** The map of one stage as drawn from the seed: {w: window, entry, exit, lead: corners already walked, works: closed streets, fx, fy: mirrored}. */
  function readMap(d) {
    const base = BASES[d.w], raw = base.raw, f = raw.frame, turn = p => [d.fx ? f[0] + f[2] - p[0] : p[0], d.fy ? f[1] + f[3] - p[1] : p[1]], shut = new Set(d.works), edges = base.edges.map(e => shut.has(e.i) ? Object.assign({}, e, { kind: 'works' }) : e), nodes = base.nodes.map((n, i) => { const p = turn([n.x, n.y]); return { i, id: n.id, x: p[0], y: p[1], tunnel: -1 }; }), adj = links(nodes.length, edges);
    // connected runs of one kind of street: a tunnel, a bridge
    const runs = kind => {
      const seen = new Set(), out = [];
      edges.forEach(e0 => {
        if (e0.kind !== kind || seen.has(e0.i)) return; const es = [], ns = new Set(), todo = [e0]; seen.add(e0.i);
        while (todo.length) { const e = todo.pop(); es.push(e.i); [e.a, e.b].forEach(n => { ns.add(n); adj[n].forEach(l => { if (edges[l.e].kind === kind && !seen.has(l.e)) { seen.add(l.e); todo.push(edges[l.e]); } }); }); }
        out.push({ edges: es.sort((x, y) => x - y), nodes: [...ns].sort((x, y) => x - y) });
      }); return out;
    };
    const tunnels = runs('tunnel'); tunnels.forEach((t, i) => t.nodes.forEach(n => { nodes[n].tunnel = i; }));
    const features = runs('bridge').map(b => ({ type: 'BRIDGE', edges: b.edges })); edges.forEach(e => { if (e.kind === 'overpass') features.push({ type: 'OVERPASS', edges: [e.i] }); }); features.forEach((q, i) => { q.i = i; });
    return { name: raw.name, raw, turn, nodes, edges, adj, tunnels, features, hop: nodes.map(n => far(adj, n.i)), entry: d.entry, exit: d.exit, lead: d.lead, memo: new Map() };
  }
  const made = new Map();
  function mapFor(d) { const k = JSON.stringify(d); let m = made.get(k); if (!m) { if (made.size > 60) made.clear(); m = readMap(d); made.set(k, m); } return m; }
  let lastS = null, lastM = null; const mapOf = s => { const d = s.streets[s.stage]; if (d !== lastS) { lastS = d; lastM = mapFor(d); } return lastM; };
  /** The corners something on corner n reaches; a tunnel is covered whole. */
  function area(m, n, r) { const N = m.nodes[n]; if (N.tunnel >= 0) return m.tunnels[N.tunnel].nodes; if (!r) return [n]; return m.nodes.filter(x => m.hop[n][x.i] <= r).map(x => x.i); }

  // ---- seeds ----
  function rng(seed) { let a = (seed * 2654435761) >>> 0; return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
  function deal(list, n, r) { const l = list.slice(), o = []; while (o.length < n && l.length) o.push(l.splice(Math.floor(r() * l.length), 1)[0]); return o; }
  const between = (q, r) => q[0] + Math.floor(r() * (q[1] - q[0] + 1));
  /** One stage's streets: entry, exit and streets closed for works, kept only when there is a real choice of ways and a street feature in play. */
  function drawStage(w, r) {
    const base = BASES[w], f = base.raw.frame, L = LEVERS, wide = f[2] - f[0], high = f[3] - f[1];
    const rim = base.nodes.map((n, i) => i).filter(i => { const n = base.nodes[i]; return Math.min(n.x - f[0], f[2] - n.x) < 0.2 * wide || Math.min(n.y - f[1], f[3] - n.y) < 0.2 * high; });
    const plain = base.edges.filter(e => ['street', 'avenue', 'alley'].includes(e.kind)).map(e => e.i), marks = base.edges.filter(e => ['bridge', 'overpass', 'tunnel'].includes(e.kind)), shown = marks.length ? marks : base.edges.filter(e => e.kind === 'alley');
    for (;;) {
      const works = deal(plain, between(L.WORKS, r), r).sort((a, b) => a - b), entry = rim[Math.floor(r() * rim.length)], exit = rim[Math.floor(r() * rim.length)], walk = between(L.LEAD, r), fx = r() < 0.5, fy = r() < 0.5;
      const edges = base.edges.map(e => works.includes(e.i) ? { i: e.i, a: e.a, b: e.b, kind: 'works' } : e), adj = links(base.nodes.length, edges), d = far(adj, exit), down = n => adj[n].find(q => d[q.to] === d[n] - 1);
      if (d[entry] < L.WAY[0] || d[entry] > L.WAY[1] || d[entry] - walk < L.LEFT) continue;
      const lead = [entry]; let alley = false; while (lead.length <= walk) { const l = down(lead[lead.length - 1]); if (edges[l.e].kind === 'alley') alley = true; lead.push(l.to); } if (alley) continue;
      const from = lead[walk], rest = d[from], back = far(adj, from); if (far(adj, exit, e => edges[e].kind === 'alley')[from] > rest + L.OTHER_WAY) continue;
      if (!shown.some(e => edges[e.i].kind !== 'works' && Math.min(back[e.a] + d[e.b], back[e.b] + d[e.a]) + 1 <= rest + 2)) continue;
      // a second way: the cheapest when the streets of the first cost three times as much
      const first = new Set(); for (let n = from; n !== exit;) { const l = down(n); first.add(l.e); n = l.to; }
      const c = adj.map(() => 999), via = adj.map(() => null), todo = new Set([from]); c[from] = 0;
      while (todo.size) { let b = -1; todo.forEach(x => { if (b < 0 || c[x] < c[b] || c[x] === c[b] && x < b) b = x; }); todo.delete(b); adj[b].forEach(l => { const v = c[b] + (first.has(l.e) ? 3 : 1); if (v < c[l.to]) { c[l.to] = v; via[l.to] = { e: l.e, n: b }; todo.add(l.to); } }); }
      let same = 0, len = 0; for (let x = exit; x !== from; x = via[x].n) { len++; if (first.has(via[x].e)) same++; } if (len > rest + L.OTHER_WAY || same > L.SHARED * first.size) continue;
      return { w, entry, exit, lead, works, fx, fy };
    }
  }
  function drawStreets(seed) { const r = rng(seed * 97 + 13); return deal([0, 1, 2], 3, r).map(w => drawStage(w, r)); }
  /** Who comes, in marching order, with the stage each joins in: by raid number and seed only, never by what you bring. */
  function drawColumn(seed, raid) {
    const r = rng(seed * 61 + raid * 17 + 5), list = [], two = deal(['TRUCK', 'BIKE'], 2, r); if (raid === 0) list.push([two[0], 1]); if (raid === 1) list.push([two[0], 0], [two[1], 1]);
    if (raid >= 2) { deal(SPECIAL, 3, r).forEach((k, i) => list.push([k, i < raid - 1 ? 0 : 1])); if (raid === 3) list.push([deal(SPECIAL, 1, r)[0], 1]); }
    const of = k => list.filter(x => x[0] === k), foot = Array.from({ length: LEVERS.TROOPERS[raid] }, () => ['TROOPER', 0]);
    return [['SCOUT', 0]].concat(foot.slice(0, 1), of('TRUCK'), foot.slice(1, 2), of('COMMANDER'), foot.slice(2), of('BIKE'));
  }

  // ---- a raid ----
  /** raid: 0 to 3; power: what you bring; gone: cards already burned. */
  function newRaid(seed, opts) {
    const o = Object.assign({ raid: 0, power: [], gone: [] }, opts), r = rng(seed * 43 + 3), s = { seed, raid: o.raid, power: o.power.slice(), streets: drawStreets(seed), stage: 0, phase: 'hack', hack: null, ev: 0, start: 0, borrowed: 0, steps: 0, stageSteps: 0, extra: 0, units: [], blocks: [], traps: [], used: [], shut: [], closedN: {}, closedE: {}, dark: [], hidden: [], foam: [], kit: {}, loans: [], offer: [], fired: [], last: -9, rearmed: false, moved: false, keep: null, spare: 0, cards: [], gone: o.gone.slice(), sacrificed: false, fast: 0, stretch: false, seen: {}, loot: -1, prizes: [], haul: [], taken: [], result: null, undo: [], acts: [] };
    s.cards = deal(Object.keys(CARDS).filter(k => !s.gone.includes(k)), 3, r); const count = {}, col = drawColumn(seed, o.raid);
    col.forEach((c, i) => { count[c[0]] = (count[c[0]] || 0) + 1; s.units.push({ id: i, kind: c[0], no: col.filter(x => x[0] === c[0]).length > 1 ? count[c[0]] : 0, from: c[1], out: false, n: -1, wait: 0, hold: 0, back: 0, trail: [], smash: null, cut: 0 }); }); setStage(s); return s;
  }
  const live = s => s.units.filter(u => !u.out && u.from <= s.stage), onMap = s => live(s).filter(u => u.n >= 0);
  const unitName = u => UNIT[u.kind].name + (u.no ? ' ' + u.no : '');
  /** Several units in words: SCOUT, RAM TRUCK and 3 TROOPERS. */
  function names(us) { const t = us.filter(u => u.kind === 'TROOPER'), o = us.filter(u => u.kind !== 'TROOPER').map(unitName); if (t.length) o.push(t.length > 1 ? t.length + ' TROOPERS' : unitName(t[0])); return o.join(', ').replace(/, ([^,]*)$/, ' and $1'); }
  const owns = (s, k) => s.loans.some(l => l.k === k && l.left > 0), has = (s, k) => s.power.includes(k);
  function setStage(s) {
    const r = rng(s.seed * 31 + s.stage * 7 + 1), L = LEVERS, lead = mapOf(s).lead; let g = 0, bag = [];
    live(s).forEach((u, i) => { if (i) g += L.GAP[Math.floor(r() * L.GAP.length)]; const at = lead.length - 1 - g; Object.assign(u, { n: at >= 0 ? lead[at] : -1, wait: at >= 0 ? 0 : -at, hold: 0, back: 0, trail: at >= 0 ? lead.slice(0, at + 1) : [], smash: null, cut: 0 }); });
    s.kit = {}; KINDS.forEach(k => { s.kit[k] = 0; }); for (let i = 0; i < L.KIT_MAX; i++) bag = bag.concat(KINDS); deal(bag, L.KIT, r).forEach(k => { s.kit[k]++; }); if (s.keep) s.kit[s.keep]++;
    s.offer = deal(Object.keys(LOANS).filter(k => !owns(s, k) && LOANS[k].stages <= 3 - s.stage && !(k === 'STEEL' && !live(s).some(u => u.kind === 'TRUCK'))), 3, r);
    s.prizes = L.PRIZES.map((n, i) => ({ need: n, got: 0, kind: i === 0 && s.stage < 2 ? 'TRAP' : 'HAUL' }));
    Object.assign(s, { stageSteps: 0, extra: 0, blocks: [], traps: [], used: [], shut: [], closedN: {}, closedE: {}, dark: [], hidden: [], foam: [], fired: [], last: -9, rearmed: false, moved: false, stretch: false, seen: {}, loot: -1, undo: [] });
  }
  function enter(s) { const m = mapOf(s); live(s).forEach(u => { if (u.n < 0 && u.wait <= 0) { u.n = m.entry; u.trail = [m.entry]; } }); }
  const limits = s => ({ blocks: LEVERS.ROADBLOCKS + (owns(s, 'BLOCKS') ? 2 : 0) + (has(s, 'WELDER') ? 1 : 0), traps: LEVERS.TRAPS + (owns(s, 'TRAPS') ? 1 : 0) + s.spare + (s.keep ? 1 : 0) });
  /** How long (or how far back) a trap works, before gear. */
  function trapLen(s, k) {
    const L = LEVERS; let t = L.LEN[k]; if (owns(s, 'GLUE') && (k === 'JAM' || k === 'FOAM')) t++; if (owns(s, 'FUEL') && k === 'FIRE') t += 2;
    if (k === 'ORDERS' && has(s, 'ORDERS2')) t += L.ORDERS2; if (k === 'DARK' && has(s, 'DARK2')) t += L.DARK2; return t;
  }
  const bridgeLen = s => LEVERS.BRIDGE + (owns(s, 'FUEL') ? 2 : 0);

  // ---- the way they take: always the quickest; they go round something shut for a while only if that is quicker than waiting ----
  const cls = u => u.kind === 'TRUCK' ? 'T' : u.kind === 'BIKE' ? 'B' : 'F', speed = c => c === 'B' ? 2 : 1;
  /** Blocks to the exit from every corner, with nothing shut for a while; and what each street costs (0 = closed to them). */
  function field(s, c) {
    const m = mapOf(s), truck = c === 'T', steel = owns(s, 'STEEL'), key = (truck ? steel ? 'S' : 'T' : 'F') + s.blocks.join() + '/' + s.shut.join(), seen = m.memo.get(key); if (seen) return seen;
    const bl = new Set(s.blocks), sh = new Set(s.shut), cost = m.edges.map(e => e.kind === 'works' || sh.has(e.i) || truck && e.kind === 'alley' ? 0 : bl.has(e.i) ? truck && !steel ? 1 + LEVERS.SMASH : 0 : 1), d = new Array(m.nodes.length).fill(999);
    d[m.exit] = 0; let cur = [m.exit]; while (cur.length) { const nx = []; for (const a of cur) for (const l of m.adj[a]) { const q = cost[l.e]; if (q && d[a] + q < d[l.to]) { d[l.to] = d[a] + q; nx.push(l.to); } } cur = nx; }
    const out = { d, cost }; if (m.memo.size > 6000) m.memo.clear(); m.memo.set(key, out); return out;
  }
  /** next(n, t): the street taken from corner n, t blocks of walking from now (a bike walks 2 a step), or null to wait. at(n, t): the blocks left, waits counted. */
  function planner(s, c) {
    const m = mapOf(s), F = field(s, c), d = F.d, cost = F.cost, cn = s.closedN, ce = s.closedE, v2 = speed(c); let T = 0; for (const k in cn) if (cn[k] > T) T = cn[k]; for (const k in ce) if (ce[k] > T) T = ce[k]; T *= v2;
    const flat = n => { let b = null, v = 999; if (n !== m.exit) for (const l of m.adj[n]) { const q = cost[l.e]; if (q && d[l.to] + q < v) { v = d[l.to] + q; b = l; } } return b; };
    if (!T) return { at: n => d[n], next: flat };
    const tab = [], look = (n, t) => t >= T ? d[n] : tab[t][n], open = (l, t) => { if (!cost[l.e]) return false; const k = v2 === 2 ? t >> 1 : t; return !((ce[l.e] || 0) > k) && !((cn[l.to] || 0) > k); };
    for (let t = T - 1; t >= 0; t--) {
      const row = new Array(d.length);
      for (let n = 0; n < d.length; n++) { if (n === m.exit) { row[n] = 0; continue; } let v = look(n, t + 1) + 1; for (const l of m.adj[n]) if (open(l, t)) { const q = cost[l.e], w = q + look(l.to, t + q); if (w < v) v = w; } row[n] = v; }
      tab[t] = row;
    }
    return {
      at: (n, t) => look(n, t || 0),
      // of equally quick ways: walk on along the usual one, then wait, then go round
      next: (n, t) => { t = t || 0; if (t >= T) return flat(n); if (n === m.exit) return null; const best = look(n, t), ok = l => open(l, t) && cost[l.e] + look(l.to, t + cost[l.e]) === best, f = flat(n); if (f && ok(f)) return f; if (look(n, t + 1) + 1 === best) return null; return m.adj[n].find(ok) || null; }
    };
  }
  const plans = s => { const c = {}; return u => { const t = cls(u); return c[t] || (c[t] = planner(s, t)); }; };
  /** The corners unit u would walk from here, ending at the exit. */
  function route(s, u) { const p = planner(s, cls(u)), c = field(s, cls(u)).cost, m = mapOf(s), o = [u.n >= 0 ? u.n : m.entry]; let t = 0, n = o[0]; while (n !== m.exit && t < 300) { const l = p.next(n, t); if (!l) { t++; continue; } t += c[l.e]; n = l.to; o.push(n); } return o; }
  function sealed(s) { const m = mapOf(s); return live(s).find(u => field(s, cls(u)).d[u.n >= 0 ? u.n : m.entry] >= 999); }

  // ---- one step of the column ----
  const inDark = (s, n) => s.hidden.includes(n) || s.dark.some(z => z.area.includes(n)), slowed = (s, n) => s.dark.some(z => z.age % 2 === 0 && z.area.includes(n));
  const free = u => !u.out && u.n >= 0 && !u.hold && !u.back;
  /** The free commander whose voice unit u hears, if any. */
  function hears(s, u, but) { const m = mapOf(s); return u.n < 0 ? null : s.units.find(c => c.kind === 'COMMANDER' && c.id !== u.id && c.from <= s.stage && free(c) && !(but && but.includes(c)) && m.hop[c.n][u.n] <= LEVERS.COMMAND) || null; }
  function advance(s, ev) {
    const m = mapOf(s), P = plans(s), bl = new Set(s.blocks), sh = new Set(s.shut), go = [], broken = [], us = live(s), loose = us.filter(u => u.hold > 0 && hears(s, u));
    for (const u of us) {
      if (u.n < 0) { u.wait--; continue; } if (u.n === m.exit || slowed(s, u.n)) continue;
      if (u.hold > 0) { const l = loose.includes(u); if (l && u.hold > 1 && ev) ev.push({ type: 'loose', u: u.id }); u.hold = l ? 0 : u.hold - 1; continue; }
      const pace = speed(cls(u)), was = u.n;
      if (u.back > 0) { const tr = u.trail.slice(); for (let k = 0; k < pace && u.back > 0; k++) { u.back--; const at = tr[tr.length - 1], to = tr[tr.length - 2]; if (to !== undefined && !s.closedN[to] && m.adj[at].some(x => x.to === to && !sh.has(x.e) && !s.closedE[x.e])) tr.pop(); } go.push([u, tr, was, true]); continue; }
      if (u.smash) { if (--u.smash.left <= 0) { broken.push(u.smash.e); u.smash = null; } continue; }
      if (u.cut > 0) { if (--u.cut === 0) { const i = s.traps.findIndex(q => q.n === u.n); if (i >= 0) { if (ev) ev.push({ type: 'gone', n: u.n, kind: s.traps[i].kind }); s.traps.splice(i, 1); } } continue; }
      let n = u.n, tr = null;
      for (let k = 0; k < pace && n !== m.exit; k++) { const l = P(u).next(n, k); if (!l) continue; if (bl.has(l.e)) { u.smash = { e: l.e, left: LEVERS.SMASH - 1 }; if (ev) ev.push({ type: 'smash', e: l.e, u: u.id }); if (!u.smash.left) { broken.push(l.e); u.smash = null; } break; } n = l.to; (tr = tr || u.trail.slice()).push(n); }
      if (tr) go.push([u, tr, was, false]);
    }
    for (const g of go) { g[0].trail = g[1]; g[0].n = g[1][g[1].length - 1]; }
    for (const g of go) { const u = g[0]; if (u.kind !== 'SCOUT' || u.n === g[2] || inDark(s, u.n)) continue; const q = s.traps.find(x => x.n === u.n); if (q && !q.found) { q.found = true; u.cut = LEVERS.CUT; if (ev) ev.push({ type: 'found', n: q.n, kind: q.kind }); } }
    if (s.foam.length) s.foam = s.foam.filter(z => { const into = go.filter(g => !z.area.includes(g[2]) && z.area.includes(g[0].n) && !g[3]).map(g => g[0]); if (!into.length) return true; into.forEach(u => hold(s, u, z.len, 'FOAM')); if (ev) ev.push({ type: 'foam', n: z.n, us: into.map(u => u.id) }); return false; });
    if (broken.length) { s.blocks = s.blocks.filter(x => !broken.includes(x)); if (ev) broken.forEach(e => ev.push({ type: 'smashed', e })); }
    for (const c of [s.closedN, s.closedE]) for (const k in c) if (--c[k] <= 0) delete c[k];
    if (s.dark.length) { s.dark = s.dark.map(z => Object.assign({}, z, { age: z.age + 1 })).filter(z => z.age < z.len); } enter(s);
  }
  /** A copy for looking ahead: nothing done to it touches the raid. */
  function copy(s) {
    const c = Object.assign({}, s); c.units = s.units.map(u => Object.assign({}, u, { smash: u.smash ? { e: u.smash.e, left: u.smash.left } : null }));
    ['kit', 'closedN', 'closedE', 'seen'].forEach(k => { c[k] = Object.assign({}, s[k]); }); ['blocks', 'shut', 'used', 'fired', 'haul', 'gone', 'cards', 'taken', 'acts', 'offer', 'hidden', 'foam', 'dark'].forEach(k => { c[k] = s[k].slice(); }); ['traps', 'prizes', 'loans'].forEach(k => { c[k] = s[k].map(x => Object.assign({}, x)); }); c.undo = []; return c;
  }
  /** Steps until the first unit reaches the exit if nothing more is sprung. */
  function eta(s) { const m = mapOf(s), c = copy(s); for (let t = 0; t < 200; t++) { if (c.units.some(u => !u.out && u.n === m.exit)) return t; advance(c); } return 200; }
  /** Steps until each unit reaches the exit if nothing more is sprung. */
  function arrivals(s) { const m = mapOf(s), c = copy(s), o = {}; for (let t = 0; t < 200; t++) { let left = 0; live(c).forEach(u => { if (o[u.id] === undefined) { if (u.n === m.exit) o[u.id] = t; else left++; } }); if (!left) break; advance(c); } return o; }

  // ---- moves; each returns '' when done, or the reason why not ----
  const evidence = (s, how) => LEVERS.EVIDENCE[s.raid] + (how === 'loud' ? LEVERS.LOUD : 0);
  function hack(s, how) { if (s.phase !== 'hack') return 'Not now.'; if (how !== 'quiet' && how !== 'loud') return 'Quiet or loud.'; s.hack = how; s.ev = s.start = evidence(s, how); if (how === 'loud') s.haul.push('LOUD'); s.phase = 'loan'; return ''; }
  function loan(s, k) { if (s.phase !== 'loan') return 'Not now.'; if (k) { if (!s.offer.includes(k)) return 'Not on offer.'; s.ev += LOANS[k].price; s.borrowed += LOANS[k].price; s.loans.push({ k, left: LOANS[k].stages }); s.taken.push(k); } s.phase = 'plan'; return ''; }
  const save = s => { s.undo.push({ blocks: s.blocks.slice(), traps: s.traps.map(t => Object.assign({}, t)) }); };
  function undo(s) { const u = s.phase === 'plan' && s.undo.pop(); if (!u) return 'Nothing to take back.'; s.blocks = u.blocks; s.traps = u.traps; return ''; }
  /** Why a roadblock cannot stand on street e, or ''. */
  function noBlock(s, e) {
    const q = mapOf(s).edges[e]; if (!q) return 'No such street.'; if (q.kind === 'works') return 'Closed for works: nobody gets through here.'; if (s.shut.includes(e)) return 'The container shuts this street.';
    const was = s.blocks; s.blocks = was.concat(e).sort((a, b) => a - b); const u = sealed(s); s.blocks = was; return u ? u.kind === 'TRUCK' ? 'The truck would have no way through.' : 'That seals the map. They need one way through.' : '';
  }
  function block(s, e) {
    if (s.phase !== 'plan') return 'Roadblocks go up only while you plan.'; if (s.blocks.includes(e)) { save(s); s.blocks = s.blocks.filter(x => x !== e); return ''; }
    if (s.blocks.length >= limits(s).blocks) return 'All ' + limits(s).blocks + ' roadblocks are up. Click one to take it back.'; const no = noBlock(s, e); if (no) return no; save(s); s.blocks = s.blocks.concat(e).sort((a, b) => a - b); return '';
  }
  const left = (s, k) => s.kit[k] - s.traps.filter(t => t.kind === k).length;
  function trap(s, n, kind) {
    if (s.phase !== 'plan') return 'Traps are set only while you plan.'; const m = mapOf(s); if (!m.nodes[n]) return 'No such corner.';
    const i = s.traps.findIndex(t => t.n === n); if (i >= 0) { save(s); s.traps.splice(i, 1); return ''; }
    if (m.lead.includes(n)) return 'Too late here: they hold this corner.'; if (n === m.exit) return 'Too late here: this is their way out.';
    if (s.traps.length >= limits(s).traps) return 'All ' + limits(s).traps + ' traps are set. Click one to take it back.'; if (!(left(s, kind) > 0)) return TRAP[kind] ? 'No ' + TRAP[kind].name + ' left this stage.' : 'Pick a trap first.';
    save(s); s.traps.push({ n, kind, found: false }); s.traps.sort((a, b) => a.n - b.n); return '';
  }
  function start(s) { if (s.phase !== 'plan') return 'Not now.'; s.phase = 'run'; s.undo = []; return ''; }
  /** DRIVER: puts roadblock e on street to, once a stage, while they walk. */
  function drive(s, e, to) {
    if (s.phase !== 'run' || !has(s, 'DRIVER')) return 'Roadblocks stay put once they walk.'; if (s.moved) return 'Your driver has moved one this stage.'; if (!s.blocks.includes(e)) return 'No roadblock here.'; if (s.blocks.includes(to)) return 'There is a roadblock here.';
    const was = s.blocks; s.blocks = was.filter(x => x !== e); const no = noBlock(s, to); if (no) { s.blocks = was; return no; } s.blocks = s.blocks.concat(to).sort((a, b) => a - b); s.units.forEach(u => { if (u.smash && u.smash.e === e) u.smash = null; }); s.moved = true; return '';
  }
  /** TINKER: makes the sprung trap on corner n ready again, once a stage. */
  function rearm(s, n) {
    if (s.phase !== 'run' || !has(s, 'TINKER')) return 'This trap is sprung.'; if (s.rearmed) return 'Your tinker has done one this stage.'; const i = s.fired.findIndex(t => t.n === n); if (i < 0) return 'Nothing sprung here.'; if (s.traps.some(t => t.n === n)) return 'It is ready already.';
    s.traps = s.traps.concat({ n, kind: s.fired[i].kind, found: false }).sort((a, b) => a.n - b.n); s.fired.splice(i, 1); ['in' + n, 'last' + n, 'shut' + n].forEach(k => { delete s.seen[k]; }); s.rearmed = true; return '';
  }
  const spent = (s, f) => s.used.includes(f.i) || f.type === 'OVERPASS' && s.shut.length > 0;
  /** Everything that can still be sprung: traps as {trap: corner}, street features as {feature: number}. */
  function ready(s) { return s.traps.map(t => ({ trap: t.n })).concat(mapOf(s).features.filter(f => !spent(s, f)).map(f => ({ feature: f.i }))); }
  /** Holds a unit t steps; a trap that throws it holds it twice as long. Returns whether that changed anything. */
  function hold(s, u, t, kind) { if (kind && UNIT[u.kind].marks[kind] === 2) t *= LEVERS.TWICE; if (t <= u.hold) return false; u.hold = t; return true; }
  /** Those of list that can be sent back: no truck, and nobody who hears a free commander (one who is sent back too says nothing). deaf: they follow better orders, so he does not matter. */
  function movable(s, list, deaf) { if (deaf) return list.filter(u => u.kind !== 'TRUCK'); const com = list.filter(u => u.kind === 'COMMANDER' && !hears(s, u, list)); return list.filter(u => u.kind !== 'TRUCK' && !hears(s, u, com)); }
  const anyShut = s => Object.keys(s.closedN).length + Object.keys(s.closedE).length > 0;
  /** Sends units back n blocks; whatever they were doing is dropped. */
  function turn(s, list, n, deaf) { const go = movable(s, list, deaf); if (has(s, 'NOWAY') && anyShut(s)) n += LEVERS.NOWAY; go.forEach(u => { u.back = Math.max(n, u.back); u.smash = null; if (u.cut) { u.cut = 0; const q = s.traps.find(x => x.n === u.n); if (q) q.found = false; } }); return go; }
  /** The unit under a street the container would fall on: the first one whose next block it is. */
  function crushed(s, f) { const e = f.edges[0], P = plans(s); return onMap(s).find(u => !u.back && !u.cut && (u.smash ? u.smash.e : (P(u).next(u.n, 0) || {}).e) === e); }
  /** Would shutting this for len steps be in anyone's way? Returns '' or why not. off is said when nobody's way leads through it. */
  function inWay(s, test, len, off) {
    const m = mapOf(s), P = plans(s); let some = false;
    for (const u of live(s)) { const cost = field(s, cls(u)).cost, v = speed(cls(u)), late = Math.max(0, u.wait) + u.hold + 2 * u.back / v + u.cut; let n = u.n >= 0 ? u.n : m.entry, t = 0; while (n !== m.exit && t < 300) { const l = P(u).next(n, t); if (!l) { t++; continue; } t += cost[l.e]; n = l.to; if (test(n, l.e)) { some = true; if (t / v + late <= len) return ''; break; } } }
    return some ? 'Too early: it would be open again before they get there.' : off;
  }
  const reach = (s, t) => area(mapOf(s), t.n, t.kind === 'JAM' && has(s, 'JAM2') ? 1 : LEVERS.REACH[t.kind]);
  /** Where a trap catches units: its reach, or for CAR FIRE II the corners beside it. */
  function grip(s, t) { const a = reach(s, t); return t.kind !== 'FIRE' ? a : has(s, 'FIRE2') ? area(mapOf(s), t.n, 1).filter(n => !a.includes(n)) : []; }
  /** The units a trap would catch now. */
  function caught(s, t) { const a = grip(s, t), on = onMap(s).filter(u => a.includes(u.n)); return t.kind === 'ORDERS' || t.kind === 'FIRE' ? movable(s, on, t.kind === 'ORDERS' && has(s, 'ORDERS2')) : on; }
  const seals = (s, f) => { const c = copy(s); c.shut.push(f.edges[0]); return !!sealed(c); };
  /** Why springing x now would do nothing, or ''. */
  function why(s, x) {
    if (s.phase !== 'run') return 'Not now.'; const m = mapOf(s);
    if (x.feature !== undefined) {
      const f = m.features[x.feature]; if (!f) return 'Nothing here.'; if (f.type === 'BRIDGE') return s.used.includes(f.i) ? 'This bridge has been raised once already.' : inWay(s, (n, e) => f.edges.includes(e), bridgeLen(s), 'Nobody is heading for this bridge.');
      if (spent(s, f)) return 'The one container is already down.'; return seals(s, f) ? 'That would leave them no way through.' : crushed(s, f) ? '' : inWay(s, (n, e) => e === f.edges[0], 999, 'Nobody is heading down this street.');
    }
    const t = s.traps.find(q => q.n === x.trap); if (!t) return 'Nothing here.'; const a = grip(s, t), on = onMap(s).filter(u => a.includes(u.n)), get = caught(s, t);
    if (t.kind === 'FIRE' && !get.length || t.kind === 'JAM' && !on.length) return inWay(s, n => reach(s, t).includes(n), trapLen(s, t.kind), 'Nobody is heading through here.'); if (!on.length) return a.length > 1 ? 'Nobody is in reach yet.' : 'Nobody is on this corner yet.';
    if (!get.length) return on.every(u => u.kind === 'TRUCK') ? 'The truck is too heavy to send back.' : 'They hear the commander and will not turn back. Hold it first.';
    if (t.kind === 'FOAM') { const c = copy(s), L = power(s, t).len; if (!on.some(u => hold(c, c.units[u.id], L, 'FOAM'))) return 'They are held that long already.'; }
    if (t.kind === 'ORDERS' && get.every(u => u.back >= trapLen(s, 'ORDERS'))) return 'They are walking back already.'; return '';
  }
  /** How long trap t works if sprung now, with the gear that has a hand in it. */
  function power(s, t) {
    const n = caught(s, t).length, gear = []; let len = trapLen(s, t.kind); if (has(s, 'CROWD') && n >= LEVERS.CROWD) { len += LEVERS.CROWD_LEN; gear.push('CROWD'); } if (has(s, 'CHAIN') && s.steps - s.last <= LEVERS.CHAIN) { len += LEVERS.CHAIN_LEN; gear.push('CHAIN'); } if (has(s, 'LONER') && n === 1) { len *= 2; gear.push('LONER'); }
    if (has(s, 'FURNACE') && n >= LEVERS.FURNACE) gear.push('FURNACE'); return { n, len, gear };
  }
  /** Springs x with no checks and no report (the bots look ahead with this). Returns the units it touched. */
  function spring(s, x) {
    const m = mapOf(s), hit = [];
    if (x.feature !== undefined) {
      const f = m.features[x.feature], e0 = f.edges[0]; s.used.push(f.i); if (f.type === 'BRIDGE') { f.edges.forEach(e => { s.closedE[e] = Math.max(bridgeLen(s), s.closedE[e] || 0); }); return hit; }
      const u = crushed(s, f); if (u) { u.out = true; hit.push(u.id); } s.shut.push(e0); s.blocks = s.blocks.filter(e => e !== e0); s.units.forEach(q => { if (q.smash && q.smash.e === e0) q.smash = null; }); return hit;
    }
    const i = s.traps.findIndex(q => q.n === x.trap), t = s.traps[i], a = reach(s, t), on = caught(s, t), p = power(s, t), L = p.len; s.traps.splice(i, 1); s.fired.push({ n: t.n, kind: t.kind }); s.last = s.steps; onMap(s).forEach(u => { if (u.n === t.n) u.cut = 0; });
    if (t.kind === 'JAM' || t.kind === 'FIRE') a.forEach(n => { s.closedN[n] = Math.max(L, s.closedN[n] || 0); });
    if (t.kind === 'JAM' || t.kind === 'FOAM') on.forEach(u => { if (hold(s, u, L, t.kind)) hit.push(u.id); }); if (t.kind === 'ORDERS') turn(s, on, L, has(s, 'ORDERS2')).forEach(u => hit.push(u.id)); if (t.kind === 'FIRE') turn(s, on, LEVERS.FIRE2).forEach(u => hit.push(u.id));
    if (t.kind === 'FOAM' && has(s, 'FOAM2')) s.foam.push({ n: t.n, area: a, len: L }); if (t.kind === 'DARK') { s.dark.push({ n: t.n, area: a, age: 0, len: L }); if (has(s, 'DARK2')) s.hidden = s.hidden.concat(a); on.forEach(u => hit.push(u.id)); }
    if (p.gear.includes('FURNACE')) { const q = Math.min(s.ev, LEVERS.FURNACE_EV); s.ev -= q; s.extra += q; if (s.ev <= 0) vanish(s); } return hit;
  }
  function vanish(s) { s.phase = 'done'; s.result = { clean: true, left: 0 }; }
  /** Would shutting x only send them another way that is just as short? */
  function detour(s, x) { const a = arrivals(s), c = copy(s), hit = spring(c, x), b = arrivals(c); return !hit.length && live(c).every(u => b[u.id] <= a[u.id]); }
  const named = (s, x) => x.feature !== undefined ? mapOf(s).features[x.feature].type === 'BRIDGE' ? 'RAISED BRIDGE' : 'CONTAINER' : TRAP[s.traps.find(q => q.n === x.trap).kind].name;
  /** What an act did: the steps each unit lost, the steps it bought, and one line that says why. */
  function measure(s, act, name) {
    const a0 = arrivals(s), e0 = eta(s), us = live(s), hit = act(), a1 = arrivals(s), e1 = eta(s), lost = {}, still = us.filter(u => !u.out); still.forEach(u => { lost[u.id] = a1[u.id] - a0[u.id]; });
    const long = a => { const l = still.map(u => a[u.id]); return l.length ? Math.max(...l) - Math.min(...l) : 0; }, was = long(a0), now = long(a1), bought = e1 - e0, most = Math.max(0, ...still.map(u => lost[u.id])), on = still.filter(u => u.n >= 0), out = us.find(u => u.out), shorter = was - now > 1 && still.length > 1;
    const first = still.filter(u => a1[u.id] === e1).sort((a, b) => lost[a.id] - lost[b.id] || a.id - b.id)[0];
    let line = out ? name + ' took out ' + unitName(out) + (bought > 0 ? ' and bought ' + steps(bought) : '') + '.' : bought > 0 ? name + ' bought ' + steps(bought) + '.' : '';
    if (first && bought < most && lost[first.id] < most) line += (line ? ' ' : name + ': ') + unitName(first) + (lost[first.id] > 0 ? ' lost only ' + lost[first.id] : first.n < 0 ? ' had not arrived yet' : !hit.includes(first.id) ? ' was not caught' : hears(s, first) ? ' heard the commander and shook it off' : ' was stopped already') + ' and is first now.';
    if (shorter && 2 * bought < most) line += (line ? ' The' : name + ': the') + ' rest catch up: column ' + now + ' long, was ' + was + '.'; if (!line) line = name + (hit.length ? ': they were stopped anyway.' : ': they go another way, just as short.');
    return { name, bought, lost, hit, caught: on.filter(u => lost[u.id] > 0).map(u => u.id), missed: on.filter(u => lost[u.id] <= 0).map(u => u.id), out: out ? out.id : -1, first: first ? first.id : -1, shorter, line };
  }
  /** Springs a trap or a street feature. Returns {err} or the report; gear names the picks that had a hand in it. */
  function fire(s, x) {
    const e = why(s, x); if (e) return { err: e }; const name = named(s, x), t = x.trap !== undefined ? s.traps.find(q => q.n === x.trap) : null, gear = t ? power(s, t).gear : [], r = measure(s, () => spring(s, x), name);
    if (t && (t.kind === 'ORDERS' || t.kind === 'FIRE') && has(s, 'NOWAY') && anyShut(s) && s.units.some(u => u.back)) gear.push('NOWAY'); Object.assign(r, x, { gear }); s.acts.push({ name, bought: r.bought, stage: s.stage, step: s.steps }); return r;
  }
  /** Destroys one of the three cards for its effect; once a raid. */
  function sacrifice(s, k) {
    if (s.phase !== 'run') return { err: 'Only while they are on the streets.' }; if (s.sacrificed) return { err: 'One card a raid.' }; if (!s.cards.includes(k)) return { err: 'Not in your hand.' }; if (k === 'REWIRE' && !s.fired.length && !s.used.some(f => mapOf(s).features[f].type === 'BRIDGE')) return { err: 'You have sprung nothing yet.' };
    const r = measure(s, () => {
      const us = onMap(s); if (k === 'SPIKE') return us.map(u => { u.hold += LEVERS.CARD_HOLD; return u.id; }); if (k === 'GHOST') return turn(s, us, LEVERS.CARD_BACK).map(u => u.id); if (k === 'KILL') { const f = front(s); f.out = true; return [f.id]; }
      if (k === 'OVERCLOCK') s.fast = LEVERS.CARD_FAST; else { s.fired.forEach(t => { if (!s.traps.some(q => q.n === t.n)) s.traps.push(Object.assign({}, t, { found: false })); }); s.fired = []; s.seen = {}; s.traps.sort((a, b) => a.n - b.n); s.used = s.used.filter(f => mapOf(s).features[f].type !== 'BRIDGE'); } return [];
    }, CARDS[k].name);
    if (k === 'OVERCLOCK') r.line = 'OVERCLOCK: the next ' + steps(LEVERS.CARD_FAST) + ' burn double.'; if (k === 'REWIRE') r.line = 'REWIRE: everything you used is ready again.';
    s.sacrificed = true; s.gone.push(k); r.card = k; r.gear = []; s.acts.push({ name: CARDS[k].name, bought: r.bought, stage: s.stage, step: s.steps }); return r;
  }
  /** The unit that would reach the exit first. */
  function front(s) { const a = arrivals(s); return live(s).slice().sort((x, y) => a[x.id] - a[y.id] || x.id - y.id)[0]; }
  /** Switches the crew to prize i, or back to burning. */
  function loot(s, i) { if (s.phase !== 'run') return 'Not now.'; const p = s.prizes[i]; if (!p) return 'Nothing here.'; if (p.got >= p.need) return 'Already yours.'; if (!s.stretch) return 'Too early: they must be ' + LEVERS.STRETCH + ' blocks from the end.'; s.loot = s.loot === i ? -1 : i; return ''; }
  /** One step: evidence burns (or a prize is packed), everyone moves. Returns what happened. */
  function step(s) {
    if (s.phase !== 'run') return []; const ev = [], m = mapOf(s); s.steps++; s.stageSteps++;
    if (s.loot >= 0) { const p = s.prizes[s.loot]; p.got = Math.min(p.need, p.got + (has(s, 'PACKER') ? 2 : 1)); if (p.got >= p.need) { ev.push({ type: 'prize', i: s.loot, kind: p.kind }); if (p.kind === 'HAUL') s.haul.push('STAGE ' + (s.stage + 1)); s.loot = -1; } } else s.ev = Math.max(0, s.ev - (s.fast > 0 ? 2 : 1)); if (s.fast > 0) s.fast--;
    advance(s, ev);
    if (!s.stretch) { const P = plans(s); if (onMap(s).some(u => P(u).at(u.n, 0) <= LEVERS.STRETCH)) { s.stretch = true; ev.push({ type: 'stretch' }); } }
    if (s.ev <= 0) { vanish(s); ev.push({ type: 'clean' }); } else if (onMap(s).some(u => u.n === m.exit)) { ev.push({ type: 'exit' }); if (s.stage === 2) { s.phase = 'done'; s.result = { clean: false, left: s.ev }; } else s.phase = 'fall'; } return ev;
  }
  /** Falls back to the next stage, with one trap that was not sprung (its corner) or none. */
  function fall(s, n) {
    if (s.phase !== 'fall') return 'Not now.'; let k = null; if (n !== undefined && n !== null) { const t = s.traps.find(q => q.n === n); if (!t) return 'No trap here to take along.'; k = t.kind; }
    s.keep = k; s.spare = s.prizes[0].kind === 'TRAP' && s.prizes[0].got >= s.prizes[0].need ? 1 : 0; s.loans.forEach(l => { l.left--; }); s.stage++; setStage(s); s.phase = 'loan'; return '';
  }

  // ---- what RUN stops for ----
  /** What there is to see now: [{key, n, x, last, say}]. Only what would buy time, or would catch a bunch. A key stops RUN once, or again when its n goes up. */
  function watch(s) {
    if (s.phase !== 'run') return []; const o = [], P = plans(s), c = copy(s), lead = front(s), e0 = eta(s), buys = x => { const q = copy(s); spring(q, x); return eta(q) > e0; }; advance(c); const to = lead && lead.n >= 0 && !lead.back && !lead.hold && !lead.cut ? P(lead).next(lead.n, 0) : null, next = to && !s.blocks.includes(to.e) ? to : null; // not while a roadblock still stands before him
    s.traps.forEach(t => {
      const x = { trap: t.n }; if (why(s, x)) return; const now = caught(s, t), T = TRAP[t.kind].name;
      if (onMap(s).some(u => u.n === t.n && u.cut === 1)) { o.push({ key: 'cut' + t.n, n: 1, x, last: true, say: 'Last chance: the scout cuts this ' + T + ' next step.' }); return; }
      if (now.length) {
        if (now.length < LEVERS.BUNCH && !buys(x)) return; // nobody who matters: walk on
        const after = c.traps.some(q => q.n === t.n) ? caught(c, t).map(u => u.id) : [], leave = now.filter(u => !after.includes(u.id)), say = leave.length ? 'Last chance: ' + names(leave) + (leave.length > 1 ? ' leave ' : ' leaves ') + T + ' next step.' : T + ' would catch ' + names(now) + '.';
        o.push({ key: 'in' + t.n, n: now.length, x, last: leave.length > 0, say }); if (leave.length) o.push({ key: 'last' + t.n, n: 1, x, last: true, say }); now.filter(u => SPECIAL.includes(u.kind)).forEach(u => o.push({ key: 'in' + t.n + '/' + u.id, n: 1, x, last: leave.length > 0, say }));
      } else if ((t.kind === 'FIRE' || t.kind === 'JAM') && next && reach(s, t).includes(next.to) && buys(x)) o.push({ key: 'shut' + t.n, n: 1, x, last: t.kind === 'FIRE', say: unitName(lead) + ' is about to walk into your ' + T + '.' });
    });
    if (next) mapOf(s).features.forEach(f => { if (f.edges.includes(next.e) && !spent(s, f) && !why(s, { feature: f.i }) && buys({ feature: f.i })) o.push({ key: 'street' + f.i, n: 1, x: { feature: f.i }, last: true, say: unitName(lead) + (f.type === 'BRIDGE' ? ' is about to cross this bridge.' : ' is about to walk under the container.') }); });
    return o;
  }
  /** Why RUN stops here: what is new since it was last told. tell marks it as told. */
  const news = (s, w) => (w || watch(s)).filter(w => !(s.seen[w.key] >= w.n)), tell = (s, l) => l.forEach(w => { s.seen[w.key] = w.n; });
  /** The unit that walks out next step while something could still be used, and what: {u, left}, or null. */
  function door(s) {
    if (s.phase !== 'run' || s.loot < 0 && s.ev <= (s.fast > 0 ? 2 : 1)) return null; const m = mapOf(s), c = copy(s), e0 = eta(s), buys = x => { const q = copy(s); spring(q, x); return eta(q) > e0; }; advance(c); const u = onMap(c).find(q => q.n === m.exit); if (!u) return null;
    const left = s.traps.filter(t => !why(s, { trap: t.n }) && buys({ trap: t.n })).map(t => TRAP[t.kind].name); if (m.features.some(f => !spent(s, f) && !why(s, { feature: f.i }) && buys({ feature: f.i }))) left.push('the street'); if (has(s, 'DRIVER') && !s.moved && s.blocks.length) left.push('DRIVER'); if (has(s, 'TINKER') && !s.rearmed && s.fired.length) left.push('TINKER'); if (!s.sacrificed && s.cards.length) left.push('a card');
    return left.length ? { u: s.units.find(q => q.id === u.id), left } : null;
  }
  /** After a step: what RUN stops for, told once: [{say, x}]. Empty = walk on. */
  function halt(s, ev) {
    // someone who was held and walks up again is a new thing: what he is about to walk into is told again
    const w = watch(s); Object.keys(s.seen).forEach(k => { if (/^(shut|street|last)/.test(k) && !w.some(q => q.key === k)) delete s.seen[k]; }); const l = news(s, w); tell(s, l); if (s.phase !== 'run') return []; ev.forEach(e => { const T = e.kind && TRAP[e.kind] ? TRAP[e.kind].name : ''; if (e.type === 'gone') l.unshift({ key: 'gone', x: { trap: e.n }, bad: true, say: 'The scout cut your ' + T + '. It is gone.' }); if (e.type === 'found') l.unshift({ key: 'found', x: { trap: e.n }, say: 'The scout stops to cut your ' + T + '. Spring it within ' + steps(LEVERS.CUT) + ', or it is gone.' }); if (e.type === 'stretch') l.push({ key: 'stretch', say: 'Last stretch: click a prize to pack it. While you pack, nothing burns.' }); }); const d = door(s); if (d && s.told !== s.steps) { s.told = s.steps; l.unshift({ key: 'door', x: { trap: mapOf(s).exit }, say: unitName(d.u) + ' is through next step. Still yours to use: ' + d.left.join(', ') + '.' }); } return l.filter((w, i) => l.findIndex(q => q.say === w.say) === i);
  }
  /** What can be sprung with something to catch or shut right now. */
  function contact(s) { const o = [], got = {}; watch(s).forEach(w => { const k = JSON.stringify(w.x); if (!got[k]) { got[k] = true; o.push(w.x); } }); return o; }
  const total = s => s.start + s.borrowed, burned = s => total(s) - s.ev;

  // ---- four raids in a row ----
  const raidSeed = (seed, raid) => seed * 10 + raid;
  /** jump: start at raid 3 with the picks you would have had, chosen in a row. */
  function newCampaign(seed, jump) { const c = { seed, raid: jump ? 2 : 0, power: [], gone: [], hq: LEVERS.HQ, results: [], picks: jump ? 2 * LEVERS.JUMP_PICKS : 0, offer: [], phase: 'raid', s: null }; if (jump) { c.phase = 'pick'; offerPicks(c); } else c.s = newRaid(raidSeed(seed, 0), { raid: 0 }); return c; }
  /** One better trap, one crew, one gear; what you own is never offered. */
  function offerPicks(c) { const r = rng(c.seed * 53 + c.raid * 11 + c.power.length * 3 + 7), not = POWERS.filter(k => !c.power.includes(k)), o = []; ['TRAP', 'CREW', 'GEAR'].forEach(q => { const k = deal(not.filter(x => POWER[x].kind === q), 1, r)[0]; if (k) o.push(k); }); while (o.length < 3 && o.length < not.length) o.push(deal(not.filter(x => !o.includes(x)), 1, r)[0]); c.offer = o; }
  /** Takes the finished raid into the campaign: what is left hurts the HQ; one pick, and one more for every prize. */
  function closeRaid(c) {
    const s = c.s; if (c.phase !== 'raid' || !s || s.phase !== 'done') return 'Not now.'; c.results.push({ raid: c.raid, clean: s.result.clean, left: s.ev, steps: s.steps, prizes: s.haul.length }); c.hq = Math.max(0, c.hq - s.ev); c.gone = s.gone.slice(); c.raid++; c.picks = 1 + s.haul.length;
    if (c.raid >= LEVERS.RAIDS) { c.picks = 0; c.phase = 'end'; return ''; } c.phase = 'pick'; offerPicks(c); return '';
  }
  function pick(c, k) { if (c.phase !== 'pick') return 'Not now.'; if (!c.offer.includes(k)) return 'Not on offer.'; c.power.push(k); c.picks--; if (c.picks > 0 && c.power.length < POWERS.length) offerPicks(c); else { c.picks = 0; c.offer = []; c.phase = 'raid'; c.s = newRaid(raidSeed(c.seed, c.raid), { raid: c.raid, power: c.power, gone: c.gone }); } return ''; }
  const coming = c => drawColumn(raidSeed(c.seed, c.raid), c.raid);
  return { LEVERS, KINDS, TRAP, UNIT, SPECIAL, LOANS, CARDS, POWER, POWERS, KIND_NAME, BASES, drawStreets, drawColumn, readMap, mapOf, area, reach, grip, caught, power, newRaid, live, onMap, unitName, names, owns, has, limits, trapLen, bridgeLen, cls, route, planner, hears, eta, arrivals, copy, advance, evidence, hack, loan, noBlock, block, trap, left, undo, start, drive, rearm, ready, spent, seals, crushed, detour, why, spring, fire, sacrifice, front, loot, step, fall, watch, door, news, tell, halt, contact, total, burned, steps, inDark, newCampaign, offerPicks, closeRaid, pick, coming, raidSeed };
});
