// Mock S, Slow Burn: the rules. Pure and seeded: same seed and moves = same raid. The page, the bots and the tests all use this file.
(function (root, make) { if (typeof module === 'object' && module.exports) module.exports = make(require('./maps.js')); else root.SlowBurn = make(root.SLOW_MAPS); })(typeof self !== 'undefined' ? self : this, function (RAW) {
  'use strict';
  const LEVERS = {
    EVIDENCE: { quiet: 74, loud: 82 }, ROADBLOCKS: 3, TRAPS: 4, KIT: 6, KIT_MAX: 2, STRETCH: 5, PRIZES: [3, 5], SMASH: 2, CUT: 3, COMMAND: 2, BRIDGE: 3, GAP: [1, 2],
    LEN: { JAM: 2, FOAM: 3, ORDERS: 3, FIRE: 4, DARK: 4 }, REACH: { JAM: 0, FOAM: 1, ORDERS: 0, FIRE: 0, DARK: 2 }, CARD_HOLD: 3, CARD_BACK: 3, CARD_FAST: 5
  };
  const KINDS = ['JAM', 'FOAM', 'ORDERS', 'FIRE', 'DARK'];
  const steps = n => n + (n === 1 ? ' step' : ' steps'), blocksOf = n => n + (n === 1 ? ' block' : ' blocks');
  const TRAP = {
    JAM: { name: 'JAM', say: t => 'Holds everyone on its corner for ' + steps(t) + ' and lets nobody in.' },
    FOAM: { name: 'FOAM', say: t => 'Holds everyone on its corner and the corners beside it for ' + steps(t) + '.' },
    ORDERS: { name: 'FALSE ORDERS', say: t => 'Everyone on its corner walks back ' + blocksOf(t) + '.' },
    FIRE: { name: 'CAR FIRE', say: t => 'Shuts its corner for ' + steps(t) + '. Spring it before they get there.' },
    DARK: { name: 'BLACKOUT', say: t => 'Two blocks round: half speed for ' + steps(t) + ', and the scout finds nothing.' }
  };
  const UNIT = {
    SCOUT: { name: 'SCOUT', say: 'Stops at a trap to cut it. Spring it within ' + steps(LEVERS.CUT) + ', or it is gone.' }, TROOPER: { name: 'TROOPER', say: 'No tricks.' },
    TRUCK: { name: 'RAM TRUCK', say: 'Smashes a roadblock in ' + steps(LEVERS.SMASH) + '; then the way is open to all. Too wide for alleys.' }, COMMANDER: { name: 'COMMANDER', say: 'Units within ' + LEVERS.COMMAND + ' blocks of it are held 1 step less.' }
  };
  // the column, in marching order, with the stage each unit joins in
  const COLUMN = [['SCOUT', 0], ['TROOPER', 0], ['TRUCK', 1], ['TROOPER', 0], ['TROOPER', 0], ['COMMANDER', 2], ['TROOPER', 0]];
  const LOANS = {
    BLOCKS: { name: 'MORE ROADBLOCKS', say: '2 more roadblocks', price: 4, stages: 1 }, HUSH: { name: 'HIDDEN TRAPS', say: 'the scout finds nothing', price: 3, stages: 1 }, FUEL: { name: 'FULL TANKS', say: 'car fires and raised bridges last 2 steps longer', price: 2, stages: 1 },
    TRAPS: { name: 'SPARE TRAP', say: '1 more trap each stage', price: 4, stages: 2 }, GLUE: { name: 'STRONG GLUE', say: 'JAM and FOAM hold 1 step longer', price: 3, stages: 2 }, STEEL: { name: 'STEEL BLOCKS', say: 'the truck cannot smash roadblocks', price: 6, stages: 2 }
  };
  const CARDS = {
    SPIKE: { name: 'SPIKE', say: () => 'everyone on the map is held ' + steps(LEVERS.CARD_HOLD) }, GHOST: { name: 'GHOST', say: () => 'everyone on the map walks back ' + blocksOf(LEVERS.CARD_BACK) }, OVERCLOCK: { name: 'OVERCLOCK', say: () => 'the next ' + steps(LEVERS.CARD_FAST) + ' burn double' },
    REWIRE: { name: 'REWIRE', say: () => 'every trap and bridge you used is ready again' }, KILL: { name: 'KILL SWITCH', say: () => 'the unit in front is out for good' }
  };

  // ---- maps ----
  function readMap(raw) {
    const ix = new Map(raw.nodes.map((n, i) => [n.id, i])), nodes = raw.nodes.map((n, i) => ({ i, id: n.id, x: n.x, y: n.y, tunnel: -1, plaza: false })), edges = raw.edges.map((e, i) => ({ i, a: ix.get(e.a), b: ix.get(e.b), kind: e.kind })), adj = nodes.map(() => []);
    edges.forEach(e => { adj[e.a].push({ e: e.i, to: e.b }); adj[e.b].push({ e: e.i, to: e.a }); }); adj.forEach(l => l.sort((x, y) => x.to - y.to || x.e - y.e));
    // connected runs of one kind of street: a tunnel, a bridge
    const runs = kind => {
      const seen = new Set(), out = [];
      edges.forEach(e0 => {
        if (e0.kind !== kind || seen.has(e0.i)) return; const es = [], ns = new Set(), todo = [e0]; seen.add(e0.i);
        while (todo.length) { const e = todo.pop(); es.push(e.i); [e.a, e.b].forEach(n => { ns.add(n); adj[n].forEach(l => { if (edges[l.e].kind === kind && !seen.has(l.e)) { seen.add(l.e); todo.push(edges[l.e]); } }); }); }
        out.push({ edges: es.sort((x, y) => x - y), nodes: [...ns].sort((x, y) => x - y) });
      }); return out;
    };
    const tunnels = runs('tunnel'); tunnels.forEach((t, i) => t.nodes.forEach(n => { nodes[n].tunnel = i; })); nodes.forEach(n => { n.plaza = adj[n.i].every(l => edges[l.e].kind === 'plaza'); });
    const features = runs('bridge').map(b => ({ type: 'BRIDGE', edges: b.edges })); edges.forEach(e => { if (e.kind === 'overpass') features.push({ type: 'OVERPASS', edges: [e.i] }); }); features.forEach((f, i) => { f.i = i; });
    const hop = nodes.map(n => { const d = nodes.map(() => 99), q = [n.i]; d[n.i] = 0; for (let k = 0; k < q.length; k++) adj[q[k]].forEach(l => { if (d[l.to] === 99) { d[l.to] = d[q[k]] + 1; q.push(l.to); } }); return d; });
    return { name: raw.name, raw, nodes, edges, adj, tunnels, features, hop, entry: ix.get(raw.entry), exit: ix.get(raw.exit), memo: new Map() };
  }
  const MAPS = RAW.map(readMap), mapOf = s => MAPS[s.stage];
  /** The corners something on corner n reaches: a tunnel is covered whole, a plaza only on the corner itself. */
  function area(m, n, r) { const N = m.nodes[n]; if (N.tunnel >= 0) return m.tunnels[N.tunnel].nodes; if (N.plaza || !r) return [n]; return m.nodes.filter(x => m.hop[n][x.i] <= r).map(x => x.i); }

  // ---- seeds ----
  function rng(seed) { let a = (seed * 2654435761) >>> 0; return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
  function deal(list, n, r) { const l = list.slice(), o = []; while (o.length < n && l.length) o.push(l.splice(Math.floor(r() * l.length), 1)[0]); return o; }

  // ---- a raid ----
  function newRaid(seed) {
    const s = { seed, stage: 0, phase: 'hack', hack: null, ev: 0, start: 0, borrowed: 0, steps: 0, stageSteps: 0, units: [], blocks: [], traps: [], used: [], shut: [], closedN: {}, closedE: {}, dark: [], kit: {}, loans: [], offer: [], learned: null, next: null, fired: [], keep: null, spare: 0, cards: [], gone: [], sacrificed: false, fast: 0, stretch: false, loot: -1, prizes: [], haul: [], taken: [], result: null, undo: [], acts: [] };
    COLUMN.forEach((c, i) => s.units.push({ id: i, kind: c[0], from: c[1], out: false, n: -1, wait: 0, hold: 0, back: 0, trail: [], smash: null, cut: 0 })); setStage(s); return s;
  }
  const live = s => s.units.filter(u => !u.out && u.from <= s.stage), onMap = s => live(s).filter(u => u.n >= 0);
  const unitName = u => UNIT[u.kind].name + (u.kind === 'TROOPER' ? ' ' + [0, 1, 0, 2, 3, 0, 4][u.id] : '');
  const owns = (s, k) => s.loans.some(l => l.k === k && l.left > 0);
  function setStage(s) {
    const r = rng(s.seed * 31 + s.stage * 7 + 1), L = LEVERS; let w = 0, bag = [];
    live(s).forEach((u, i) => { if (i) w += L.GAP[Math.floor(r() * L.GAP.length)]; Object.assign(u, { n: -1, wait: w, hold: 0, back: 0, trail: [], smash: null, cut: 0 }); }); enter(s);
    s.kit = {}; KINDS.forEach(k => { s.kit[k] = 0; }); for (let i = 0; i < L.KIT_MAX; i++) bag = bag.concat(KINDS); deal(bag, L.KIT, r).forEach(k => { s.kit[k]++; }); if (s.keep) s.kit[s.keep]++;
    s.offer = deal(Object.keys(LOANS).filter(k => !owns(s, k) && LOANS[k].stages <= 3 - s.stage && !(k === 'STEEL' && s.stage === 0)), 3, r);
    s.cards = deal(Object.keys(CARDS).filter(k => !s.gone.includes(k)), 3, r);
    s.prizes = L.PRIZES.map((n, i) => ({ need: n, got: 0, kind: i === 0 && s.stage < 2 ? 'TRAP' : 'HAUL' }));
    Object.assign(s, { stageSteps: 0, blocks: [], traps: [], used: [], shut: [], closedN: {}, closedE: {}, dark: [], fired: [], sacrificed: false, fast: 0, stretch: false, loot: -1, undo: [] });
  }
  function enter(s) { const m = mapOf(s); live(s).forEach(u => { if (u.n < 0 && u.wait <= 0) { u.n = m.entry; u.trail = [m.entry]; } }); }
  const limits = s => ({ blocks: LEVERS.ROADBLOCKS + (owns(s, 'BLOCKS') ? 2 : 0), traps: LEVERS.TRAPS + (owns(s, 'TRAPS') ? 1 : 0) + s.spare + (s.keep ? 1 : 0) });
  /** Steps a trap lasts in this stage: half when the corp has learned it, one more with STRONG GLUE, two more with FULL TANKS. */
  function trapLen(s, k) { let t = LEVERS.LEN[k]; if (s.learned === k) t = Math.ceil(t / 2); if (owns(s, 'GLUE') && (k === 'JAM' || k === 'FOAM')) t++; if (owns(s, 'FUEL') && k === 'FIRE') t += 2; return t; }
  const bridgeLen = s => LEVERS.BRIDGE + (owns(s, 'FUEL') ? 2 : 0);

  // ---- the way they take: always the quickest; they go round something shut for a while only if that is quicker than waiting ----
  /** Steps to the exit from every corner, with nothing shut for a while; and what each street costs (0 = closed to them). */
  function field(s, truck) {
    const m = mapOf(s), steel = owns(s, 'STEEL'), key = (truck ? steel ? 'S' : 'T' : 'F') + s.blocks.join() + '/' + s.shut.join(), seen = m.memo.get(key); if (seen) return seen;
    const bl = new Set(s.blocks), sh = new Set(s.shut), cost = m.edges.map(e => sh.has(e.i) || truck && e.kind === 'alley' ? 0 : bl.has(e.i) ? truck && !steel ? 1 + LEVERS.SMASH : 0 : 1), d = new Array(m.nodes.length).fill(999);
    d[m.exit] = 0; let cur = [m.exit]; while (cur.length) { const nx = []; for (const a of cur) for (const l of m.adj[a]) { const c = cost[l.e]; if (c && d[a] + c < d[l.to]) { d[l.to] = d[a] + c; nx.push(l.to); } } cur = nx; }
    const out = { d, cost }; if (m.memo.size > 20000) m.memo.clear(); m.memo.set(key, out); return out;
  }
  /** next(n, t): the street taken from corner n, t steps from now, or null to wait. at(n, t): the steps left. */
  function planner(s, truck) {
    const m = mapOf(s), F = field(s, truck), d = F.d, cost = F.cost, cn = s.closedN, ce = s.closedE; let T = 0; for (const k in cn) if (cn[k] > T) T = cn[k]; for (const k in ce) if (ce[k] > T) T = ce[k];
    const flat = n => { let b = null, v = 999; if (n !== m.exit) for (const l of m.adj[n]) { const c = cost[l.e]; if (c && d[l.to] + c < v) { v = d[l.to] + c; b = l; } } return b; };
    if (!T) return { at: n => d[n], next: flat };
    const tab = [], look = (n, t) => t >= T ? d[n] : tab[t][n], open = (l, t) => cost[l.e] && !((ce[l.e] || 0) > t) && !((cn[l.to] || 0) > t);
    for (let t = T - 1; t >= 0; t--) {
      const row = new Array(d.length);
      for (let n = 0; n < d.length; n++) { if (n === m.exit) { row[n] = 0; continue; } let v = look(n, t + 1) + 1; for (const l of m.adj[n]) if (open(l, t)) { const c = cost[l.e], w = c + look(l.to, t + c); if (w < v) v = w; } row[n] = v; }
      tab[t] = row;
    }
    return {
      at: (n, t) => look(n, t || 0),
      // of equally quick ways: walk on along the usual one, then wait, then go round
      next: (n, t) => { t = t || 0; if (t >= T) return flat(n); if (n === m.exit) return null; const best = look(n, t), ok = l => open(l, t) && cost[l.e] + look(l.to, t + cost[l.e]) === best, f = flat(n); if (f && ok(f)) return f; if (look(n, t + 1) + 1 === best) return null; return m.adj[n].find(ok) || null; }
    };
  }
  const plans = s => { const c = {}; return u => { const t = u.kind === 'TRUCK' ? 1 : 0; return c[t] || (c[t] = planner(s, !!t)); }; };
  /** The corners unit u would walk from here, ending at the exit. */
  function route(s, u) { const tr = u.kind === 'TRUCK', p = planner(s, tr), c = field(s, tr).cost, m = mapOf(s), o = [u.n >= 0 ? u.n : m.entry]; let t = 0, n = o[0]; while (n !== m.exit && t < 150) { const l = p.next(n, t); if (!l) { t++; continue; } t += c[l.e]; n = l.to; o.push(n); } return o; }
  function sealed(s) { const m = mapOf(s); return live(s).find(u => field(s, u.kind === 'TRUCK').d[u.n >= 0 ? u.n : m.entry] >= 999); }

  // ---- one step of the column ----
  const inDark = (s, n) => s.dark.some(z => z.area.includes(n)), slowed = (s, n) => s.dark.some(z => z.age % 2 === 0 && z.area.includes(n));
  function advance(s, ev) {
    const m = mapOf(s), P = plans(s), bl = new Set(s.blocks), sh = new Set(s.shut), go = [], broken = [];
    for (const u of live(s)) {
      if (u.n < 0) { u.wait--; continue; } if (u.n === m.exit || slowed(s, u.n)) continue; if (u.hold > 0) { u.hold--; continue; }
      if (u.back > 0) { u.back--; const to = u.trail[u.trail.length - 2]; if (to !== undefined && !s.closedN[to] && m.adj[u.n].some(x => x.to === to && !sh.has(x.e) && !s.closedE[x.e])) go.push([u, to, true]); continue; }
      if (u.smash) { if (--u.smash.left <= 0) { broken.push(u.smash.e); u.smash = null; } continue; }
      if (u.cut > 0) { if (--u.cut === 0) { const i = s.traps.findIndex(q => q.n === u.n); if (i >= 0) { if (ev) ev.push({ type: 'gone', n: u.n, kind: s.traps[i].kind }); s.traps.splice(i, 1); } } continue; }
      const l = P(u).next(u.n, 0); if (!l) continue;
      if (bl.has(l.e)) { u.smash = { e: l.e, left: LEVERS.SMASH - 1 }; if (ev) ev.push({ type: 'smash', e: l.e, u: u.id }); if (!u.smash.left) { broken.push(l.e); u.smash = null; } continue; }
      go.push([u, l.to, false]);
    }
    for (const g of go) { g[0].n = g[1]; if (g[2]) g[0].trail.pop(); else g[0].trail.push(g[1]); }
    if (!owns(s, 'HUSH')) for (const g of go) { const u = g[0]; if (u.kind !== 'SCOUT' || inDark(s, u.n)) continue; const q = s.traps.find(x => x.n === u.n); if (q && !q.found) { q.found = true; u.cut = LEVERS.CUT; if (ev) ev.push({ type: 'found', n: q.n, kind: q.kind }); } }
    if (broken.length) { s.blocks = s.blocks.filter(x => !broken.includes(x)); if (ev) broken.forEach(e => ev.push({ type: 'smashed', e })); }
    for (const c of [s.closedN, s.closedE]) for (const k in c) if (--c[k] <= 0) delete c[k];
    if (s.dark.length) { s.dark.forEach(z => { z.age++; }); s.dark = s.dark.filter(z => z.age < z.len); } enter(s);
  }
  /** A copy for looking ahead: nothing done to it touches the raid. */
  function copy(s) {
    const c = Object.assign({}, s); c.units = s.units.map(u => Object.assign({}, u, { trail: u.trail.slice(), smash: u.smash ? { e: u.smash.e, left: u.smash.left } : null }));
    ['kit', 'closedN', 'closedE'].forEach(k => { c[k] = Object.assign({}, s[k]); }); ['blocks', 'shut', 'used', 'fired', 'haul', 'gone', 'cards', 'taken', 'acts', 'offer'].forEach(k => { c[k] = s[k].slice(); }); ['traps', 'dark', 'prizes', 'loans'].forEach(k => { c[k] = s[k].map(x => Object.assign({}, x)); }); c.undo = []; return c;
  }
  /** Steps until the first unit reaches the exit if nothing more is sprung. */
  function eta(s) { const m = mapOf(s), c = copy(s); for (let t = 0; t < 150; t++) { if (c.units.some(u => !u.out && u.n === m.exit)) return t; advance(c); } return 150; }
  /** Steps until each unit reaches the exit if nothing more is sprung. */
  function arrivals(s) { const m = mapOf(s), c = copy(s), o = {}; for (let t = 0; t < 150; t++) { let left = 0; live(c).forEach(u => { if (o[u.id] === undefined) { if (u.n === m.exit) o[u.id] = t; else left++; } }); if (!left) break; advance(c); } return o; }

  // ---- moves; each returns '' when done, or the reason why not ----
  function hack(s, how) { if (s.phase !== 'hack') return 'Not now.'; if (!LEVERS.EVIDENCE[how]) return 'Quiet or loud.'; s.hack = how; s.ev = s.start = LEVERS.EVIDENCE[how]; if (how === 'loud') s.haul.push('LOUD'); s.phase = 'loan'; return ''; }
  function loan(s, k) { if (s.phase !== 'loan') return 'Not now.'; if (k) { if (!s.offer.includes(k)) return 'Not on offer.'; s.ev += LOANS[k].price; s.borrowed += LOANS[k].price; s.loans.push({ k, left: LOANS[k].stages }); s.taken.push(k); } s.phase = 'plan'; return ''; }
  const save = s => { s.undo.push({ blocks: s.blocks.slice(), traps: s.traps.map(t => Object.assign({}, t)) }); };
  function undo(s) { const u = s.phase === 'plan' && s.undo.pop(); if (!u) return 'Nothing to take back.'; s.blocks = u.blocks; s.traps = u.traps; return ''; }
  function block(s, e) {
    if (s.phase !== 'plan') return 'Roadblocks go up only while you plan.'; if (!mapOf(s).edges[e]) return 'No such street.';
    if (s.blocks.includes(e)) { save(s); s.blocks = s.blocks.filter(x => x !== e); return ''; }
    if (s.blocks.length >= limits(s).blocks) return 'All ' + limits(s).blocks + ' roadblocks are up. Click one to take it back.';
    const was = s.blocks; s.blocks = was.concat(e).sort((a, b) => a - b); const u = sealed(s), now = s.blocks; s.blocks = was; if (u) return u.kind === 'TRUCK' ? 'The truck would have no way through.' : 'That seals the map. They need one way through.';
    save(s); s.blocks = now; return '';
  }
  const left = (s, k) => s.kit[k] - s.traps.filter(t => t.kind === k).length;
  function trap(s, n, kind) {
    if (s.phase !== 'plan') return 'Traps are set only while you plan.'; const m = mapOf(s); if (!m.nodes[n]) return 'No such corner.';
    const i = s.traps.findIndex(t => t.n === n); if (i >= 0) { save(s); s.traps.splice(i, 1); return ''; }
    if (n === m.entry) return 'They start here.'; if (n === m.exit) return 'Too late here: this is the exit.';
    if (s.traps.length >= limits(s).traps) return 'All ' + limits(s).traps + ' traps are set. Click one to take it back.'; if (!(left(s, kind) > 0)) return TRAP[kind] ? 'No ' + TRAP[kind].name + ' left this stage.' : 'Pick a trap first.';
    save(s); s.traps.push({ n, kind, found: false }); s.traps.sort((a, b) => a.n - b.n); return '';
  }
  function start(s) { if (s.phase !== 'plan') return 'Not now.'; s.phase = 'run'; s.undo = []; return ''; }
  const spent = (s, f) => s.used.includes(f.i) || f.type === 'OVERPASS' && s.shut.length > 0;
  /** Everything that can still be sprung: traps as {trap: corner}, street features as {feature: number}. */
  function ready(s) { return s.traps.map(t => ({ trap: t.n })).concat(mapOf(s).features.filter(f => !spent(s, f)).map(f => ({ feature: f.i }))); }
  function hold(s, u, t) { const c = live(s).find(x => x.kind === 'COMMANDER' && x.n >= 0); if (c && mapOf(s).hop[c.n][u.n] <= LEVERS.COMMAND) t--; if (t <= u.hold) return false; u.hold = t; return true; }
  /** Sends a unit back n blocks; whatever it was doing is dropped. */
  function turn(s, u, n) { u.back = n; u.smash = null; if (u.cut) { u.cut = 0; const q = s.traps.find(x => x.n === u.n); if (q) q.found = false; } }
  /** The unit under a street the container would fall on: the first one whose next block it is. */
  function crushed(s, f) { const e = f.edges[0], P = plans(s); return onMap(s).find(u => !u.back && !u.cut && (u.smash ? u.smash.e : (P(u).next(u.n, 0) || {}).e) === e); }
  /** Would shutting this for len steps be in anyone's way? Returns '' or why not. far is said when nobody's way leads through it. */
  function inWay(s, test, len, far) {
    const m = mapOf(s), P = plans(s); let some = false;
    for (const u of live(s)) { const cost = field(s, u.kind === 'TRUCK').cost, late = Math.max(0, u.wait) + u.hold + 2 * u.back + u.cut; let n = u.n >= 0 ? u.n : m.entry, t = 0; while (n !== m.exit && t < 150) { const l = P(u).next(n, t); if (!l) { t++; continue; } t += cost[l.e]; n = l.to; if (test(n, l.e)) { some = true; if (t + late <= len) return ''; break; } } }
    return some ? 'Too early: it would be open again before they get there.' : far;
  }
  const reach = (s, t) => area(mapOf(s), t.n, LEVERS.REACH[t.kind]);
  /** Why springing x now would do nothing, or ''. */
  function why(s, x) {
    if (s.phase !== 'run') return 'Not now.'; const m = mapOf(s);
    if (x.feature !== undefined) {
      const f = m.features[x.feature]; if (!f) return 'Nothing here.'; if (f.type === 'BRIDGE') return s.used.includes(f.i) ? 'This bridge has been raised once already.' : inWay(s, (n, e) => f.edges.includes(e), bridgeLen(s), 'Nobody is heading for this bridge.');
      if (spent(s, f)) return 'The one container is already down.'; const c = copy(s); c.shut.push(f.edges[0]); if (sealed(c)) return 'That would leave them no way through.'; return crushed(s, f) ? '' : inWay(s, (n, e) => e === f.edges[0], 999, 'Nobody is heading down this street.');
    }
    const t = s.traps.find(q => q.n === x.trap); if (!t) return 'Nothing here.'; const a = reach(s, t), on = onMap(s).filter(u => a.includes(u.n));
    if (t.kind === 'FIRE' || t.kind === 'JAM' && !on.length) return inWay(s, n => a.includes(n), trapLen(s, t.kind), 'Nobody is heading through here.'); if (!on.length) return a.length > 1 ? 'Nobody is in reach yet.' : 'Nobody is on this corner yet.';
    if (t.kind === 'FOAM') { const c = copy(s), L = trapLen(s, 'FOAM'); if (!on.some(u => hold(c, c.units[u.id], L))) return 'They are held that long already.'; } if (t.kind === 'ORDERS' && on.every(u => u.back >= trapLen(s, 'ORDERS'))) return 'They are walking back already.'; return '';
  }
  /** Springs x with no checks and no report (the bots look ahead with this). Returns the units it touched. */
  function spring(s, x) {
    const m = mapOf(s), hit = [];
    if (x.feature !== undefined) {
      const f = m.features[x.feature], e0 = f.edges[0]; s.used.push(f.i); if (f.type === 'BRIDGE') { f.edges.forEach(e => { s.closedE[e] = Math.max(bridgeLen(s), s.closedE[e] || 0); }); return hit; }
      const u = crushed(s, f); if (u) { u.out = true; hit.push(u.id); } s.shut.push(e0); s.blocks = s.blocks.filter(e => e !== e0); s.units.forEach(q => { if (q.smash && q.smash.e === e0) q.smash = null; }); return hit;
    }
    const i = s.traps.findIndex(q => q.n === x.trap), t = s.traps[i], L = trapLen(s, t.kind), a = reach(s, t), on = onMap(s).filter(u => a.includes(u.n)); s.traps.splice(i, 1); s.fired.push(t); onMap(s).forEach(u => { if (u.n === t.n) u.cut = 0; });
    if (t.kind === 'JAM' || t.kind === 'FOAM') on.forEach(u => { if (hold(s, u, L)) hit.push(u.id); }); if (t.kind === 'ORDERS') on.forEach(u => { turn(s, u, L); hit.push(u.id); });
    if (t.kind === 'JAM' || t.kind === 'FIRE') a.forEach(n => { s.closedN[n] = Math.max(L, s.closedN[n] || 0); }); if (t.kind === 'DARK') { s.dark.push({ area: a, age: 0, len: L }); on.forEach(u => hit.push(u.id)); } return hit;
  }
  /** Would shutting x only send them another way that is just as short? */
  function detour(s, x) { const a = arrivals(s), c = copy(s), hit = spring(c, x), b = arrivals(c); return !hit.length && live(c).every(u => b[u.id] <= a[u.id]); }
  const named = (s, x) => x.feature !== undefined ? mapOf(s).features[x.feature].type === 'BRIDGE' ? 'RAISED BRIDGE' : 'CONTAINER' : TRAP[s.traps.find(q => q.n === x.trap).kind].name;
  /** What an act did: the steps each unit lost, the steps it bought, and one line that says why. */
  function measure(s, act, name) {
    const a0 = arrivals(s), e0 = eta(s), us = live(s), hit = act(), a1 = arrivals(s), e1 = eta(s), lost = {}, still = us.filter(u => !u.out); still.forEach(u => { lost[u.id] = a1[u.id] - a0[u.id]; });
    const bought = e1 - e0, most = Math.max.apply(null, [0].concat(still.map(u => lost[u.id]))), first = still.filter(u => a1[u.id] === e1).sort((a, b) => lost[a.id] - lost[b.id] || a.id - b.id)[0], on = still.filter(u => u.n >= 0), out = us.find(u => u.out);
    let line = (out ? name + ' took out ' + unitName(out) + (bought > 0 ? ' and bought ' : ', but bought ') : name + ' bought ') + (bought > 0 ? steps(bought) + '.' : 'no time.');
    if (first && bought < most && lost[first.id] < most) line += ' ' + unitName(first) + (lost[first.id] > 0 ? ' lost only ' + lost[first.id] : first.n < 0 ? ' had not arrived yet' : ' was missed') + ' and gets there first now.';
    else if (bought <= 0 && !out && most <= 0) line += hit.length ? ' They were stopped anyway.' : ' They go another way, just as short.';
    return { name, bought, lost, caught: on.filter(u => lost[u.id] > 0).map(u => u.id), missed: on.filter(u => lost[u.id] <= 0).map(u => u.id), out: out ? out.id : -1, first: first ? first.id : -1, line };
  }
  /** Springs a trap or a street feature. Returns {err} or the report. */
  function fire(s, x) { const e = why(s, x); if (e) return { err: e }; const name = named(s, x), r = measure(s, () => spring(s, x), name); Object.assign(r, x); s.acts.push({ name, bought: r.bought, stage: s.stage, step: s.steps }); return r; }
  /** Destroys one of the three cards for its effect; once a stage. */
  function sacrifice(s, k) {
    if (s.phase !== 'run') return { err: 'Only while they are on the streets.' }; if (s.sacrificed) return { err: 'One card a stage.' }; if (!s.cards.includes(k)) return { err: 'Not in your hand.' }; if (k === 'REWIRE' && !s.fired.length && !s.used.some(f => mapOf(s).features[f].type === 'BRIDGE')) return { err: 'You have sprung nothing yet.' };
    const r = measure(s, () => {
      const us = onMap(s); if (k === 'SPIKE') return us.filter(u => hold(s, u, LEVERS.CARD_HOLD)).map(u => u.id); if (k === 'GHOST') return us.map(u => { turn(s, u, LEVERS.CARD_BACK); return u.id; }); if (k === 'KILL') { const f = front(s); f.out = true; return [f.id]; }
      if (k === 'OVERCLOCK') s.fast = LEVERS.CARD_FAST; else { s.fired.forEach(t => { if (!s.traps.some(q => q.n === t.n)) s.traps.push(Object.assign({}, t, { found: false })); }); s.traps.sort((a, b) => a.n - b.n); s.used = s.used.filter(f => mapOf(s).features[f].type !== 'BRIDGE'); } return [];
    }, CARDS[k].name);
    if (k === 'OVERCLOCK') r.line = 'OVERCLOCK: the next ' + steps(LEVERS.CARD_FAST) + ' burn double.'; if (k === 'REWIRE') r.line = 'REWIRE: everything you used is ready again.';
    s.sacrificed = true; s.gone.push(k); r.card = k; s.acts.push({ name: CARDS[k].name, bought: r.bought, stage: s.stage, step: s.steps }); return r;
  }
  /** The unit that would reach the exit first. */
  function front(s) { const a = arrivals(s); return live(s).slice().sort((x, y) => a[x.id] - a[y.id] || x.id - y.id)[0]; }
  /** Switches the crew to prize i, or back to burning. */
  function loot(s, i) { if (s.phase !== 'run') return 'Not now.'; const p = s.prizes[i]; if (!p) return 'Nothing here.'; if (p.got >= p.need) return 'Already yours.'; if (!s.stretch) return 'Too early: they must be ' + LEVERS.STRETCH + ' blocks from the exit.'; s.loot = s.loot === i ? -1 : i; return ''; }
  /** One step: evidence burns (or a prize is packed), everyone moves one block. Returns what happened. */
  function step(s) {
    if (s.phase !== 'run') return []; const ev = [], m = mapOf(s); s.steps++; s.stageSteps++;
    if (s.loot >= 0) { const p = s.prizes[s.loot]; if (++p.got >= p.need) { ev.push({ type: 'prize', i: s.loot, kind: p.kind }); if (p.kind === 'HAUL') s.haul.push('STAGE ' + (s.stage + 1)); s.loot = -1; } } else s.ev = Math.max(0, s.ev - (s.fast > 0 ? 2 : 1)); if (s.fast > 0) s.fast--;
    advance(s, ev);
    if (!s.stretch) { const P = plans(s); if (onMap(s).some(u => P(u).at(u.n, 0) <= LEVERS.STRETCH)) { s.stretch = true; ev.push({ type: 'stretch' }); } }
    if (s.ev <= 0) { s.phase = 'done'; s.result = { clean: true, left: 0 }; ev.push({ type: 'clean' }); } else if (onMap(s).some(u => u.n === m.exit)) endStage(s, ev); return ev;
  }
  function endStage(s, ev) {
    ev.push({ type: 'exit' }); const kinds = s.fired.map(t => t.kind), count = k => kinds.filter(x => x === k).length; s.next = KINDS.filter(count).sort((a, b) => count(b) - count(a) || kinds.lastIndexOf(b) - kinds.lastIndexOf(a))[0] || null;
    if (s.stage === 2) { s.phase = 'done'; s.result = { clean: false, left: s.ev }; } else s.phase = 'fall';
  }
  /** Falls back to the next stage, with one trap that was not sprung (its corner) or none. */
  function fall(s, n) {
    if (s.phase !== 'fall') return 'Not now.'; let k = null; if (n !== undefined && n !== null) { const t = s.traps.find(q => q.n === n); if (!t) return 'No trap here to take along.'; k = t.kind; }
    s.keep = k; s.spare = s.prizes[0].kind === 'TRAP' && s.prizes[0].got >= s.prizes[0].need ? 1 : 0; s.learned = s.next; s.loans.forEach(l => { l.left--; }); s.stage++; setStage(s); s.phase = 'loan'; return '';
  }
  /** What is ready and has a unit in reach or one block away. RUN stops when there is any. */
  function contact(s) { const m = mapOf(s), us = onMap(s); return ready(s).filter(x => { const t = x.trap !== undefined, a = t ? reach(s, s.traps.find(q => q.n === x.trap)) : m.features[x.feature].edges.reduce((l, e) => l.concat(m.edges[e].a, m.edges[e].b), []); return us.some(u => a.some(n => m.hop[u.n][n] <= (t ? 1 : 0))) && !why(s, x); }); }
  const total = s => s.start + s.borrowed, burned = s => total(s) - s.ev;
  return { LEVERS, KINDS, TRAP, UNIT, LOANS, CARDS, MAPS, mapOf, area, reach, newRaid, live, onMap, unitName, owns, limits, trapLen, bridgeLen, route, planner, eta, arrivals, copy, advance, hack, loan, block, trap, left, undo, start, ready, spent, crushed, detour, why, spring, fire, sacrifice, front, loot, step, fall, contact, total, burned, steps, inDark };
});
